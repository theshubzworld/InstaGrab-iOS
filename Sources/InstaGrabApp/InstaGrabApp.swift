import SwiftUI
import Photos
import GrabCore

@MainActor
final class Downloads: ObservableObject {
    static let shared = Downloads()
    @Published var entries: [Entry] = []
    @Published var message: String?
    @Published var exporting = Set<String>()
    private var scanning = false

    func reload() { entries = Library.all() }

    func grab(_ post: Post, ids: Set<Int>) async {
        do {
            let count = try Transfers.standard.enqueue(post, indices: ids)
            reload()
            message = count > 0 ? "\(count) queued in Library." : "Already downloaded or queued."
            if count > 0 && Shared.photos && PHPhotoLibrary.authorizationStatus(for: .addOnly) == .notDetermined {
                _ = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
            }
        } catch { message = error.localizedDescription }
    }

    func refresh(ask: Bool) async {
        guard !scanning else { return }
        scanning = true
        defer { scanning = false }
        reload()
        let pending = entries.filter { $0.stage == .ready && $0.autoSave }
        guard !pending.isEmpty else { return }
        var status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        if status == .notDetermined && ask {
            status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        }
        guard status != .notDetermined else { return }
        for entry in pending { await export(entry, manual: false) }
        reload()
    }

    func export(_ row: Entry, manual: Bool) async {
        guard !exporting.contains(row.id), var entry = Library.read(row.id),
              entry.stage == .ready, let file = entry.file else { return }
        exporting.insert(entry.id)
        defer { exporting.remove(entry.id) }
        entry.autoSave = false
        let video = entry.video
        do {
            var status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
            if manual && status == .notDetermined {
                status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
            }
            guard status == .authorized || status == .limited else {
                throw GrabError("Allow adding to Photos in iPhone Settings, or export the file here.")
            }
            try await PHPhotoLibrary.shared().performChanges {
                let request = PHAssetCreationRequest.forAsset()
                request.addResource(with: video ? .video : .photo, fileURL: file, options: nil)
            }
            entry.stage = .saved
            entry.detail = ""
        } catch { entry.detail = error.localizedDescription }
        do { try Library.write(entry) } catch { message = error.localizedDescription }
        reload()
    }

    func retry(_ row: Entry) async {
        do {
            let post = try await Client.post(row.link)
            guard post.slides.contains(where: { $0.id == row.index && $0.video == row.video }) else {
                throw GrabError("The post has changed. Review the slides before saving.")
            }
            _ = try Transfers.standard.enqueue(post, indices: [row.index], retry: true)
            reload()
        } catch { message = error.localizedDescription }
    }
}

final class GrabAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, handleEventsForBackgroundURLSession identifier: String,
                     completionHandler: @escaping () -> Void) {
        let transfer = identifier == Transfers.shareID ? Transfers.share : Transfers.standard
        transfer.reconnect {
            Task { @MainActor in
                await Downloads.shared.refresh(ask: false)
                completionHandler()
            }
        }
    }
}

@main
struct InstaGrabApp: App {
    @UIApplicationDelegateAdaptor(GrabAppDelegate.self) var delegate
    @StateObject private var downloads = Downloads.shared
    @Environment(\.scenePhase) private var phase
    @State private var history = TabHistory()
    private var tab: Binding<Int> {
        Binding(get: { history.current }, set: { history.select($0) })
    }

    var body: some Scene {
        WindowGroup {
            TabView(selection: tab) {
                Home(tab: tab).tabItem { Label("Home", systemImage: "house.fill") }.tag(0)
                Explore(back: { history.back() }).tabItem { Label("Explore", systemImage: "magnifyingglass") }.tag(1)
                CollectionView(back: { history.back() }).tabItem { Label("Library", systemImage: "square.stack.fill") }
                    .badge(downloads.entries.filter { $0.stage == .downloading }.count).tag(2)
                SettingsView(back: { history.back() }).tabItem { Label("Settings", systemImage: "gearshape.fill") }.tag(3)
            }
            .environmentObject(downloads)
            .tint(Style.accent).preferredColorScheme(.dark)
            .task(id: phase) {
                guard phase == .active else { return }
                Transfers.standard.resumeMainSession()
                while !Task.isCancelled {
                    await downloads.refresh(ask: true)
                    let busy = downloads.entries.contains { $0.stage == .downloading }
                    try? await Task.sleep(for: .seconds(busy ? 1 : 5))
                }
            }
        }
    }
}

struct Notice: View {
    let text: String
    var body: some View {
        Label(text, systemImage: "info.circle")
            .font(.subheadline).foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14).background(Style.panel, in: RoundedRectangle(cornerRadius: 14))
    }
}

struct BackButton: View {
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: "chevron.backward").fontWeight(.semibold)
                Text("Back")
            }
            .frame(minWidth: 60, minHeight: 44)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("Back")
    }
}
