import SwiftUI
import UIKit
import UniformTypeIdentifiers
import GrabCore

@objc(GrabShareController)
public final class GrabShareController: UIViewController {
    private var lookup: Task<Void, Never>?

    public override func viewDidLoad() {
        super.viewDidLoad()
        preferredContentSize = CGSize(width: 380, height: 470)
        let state = ShareState()
        let host = UIHostingController(rootView: SharePanel(model: state) { [weak self] in
            self?.close()
        })
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
        let items = extensionContext?.inputItems as? [NSExtensionItem] ?? []
        lookup = Task {
            do {
                guard Shared.group != nil else { throw GrabError("Shared storage is missing. Paste the link in InstaGrab.") }
                guard let text = await self.sharedLink(items) else {
                    throw GrabError("No original post link was shared. Open the Reel, copy its link and paste it in InstaGrab.")
                }
                let post = try await Client.post(text)
                try Task.checkCancellation()
                state.post = post
                if Shared.quick && post.slides.count == 1 {
                    state.enqueue([post.slides[0].id])
                    if state.queued { self.close() }
                }
            } catch {
                state.message = error.localizedDescription
            }
        }
    }

    private func sharedLink(_ items: [NSExtensionItem]) async -> String? {
        for item in items {
            for provider in item.attachments ?? [] {
                for type in [UTType.url, .plainText, .text] where provider.hasItemConformingToTypeIdentifier(type.identifier) {
                    let text: String? = await withCheckedContinuation { continuation in
                        provider.loadItem(forTypeIdentifier: type.identifier, options: nil) { raw, _ in
                            let string = (raw as? URL)?.absoluteString ?? (raw as? String)
                                ?? (raw as? Data).flatMap { String(data: $0, encoding: .utf8) }
                            continuation.resume(returning: string)
                        }
                    }
                    if let text, Input.accepts(text) { return text }
                }
            }
            if let text = item.attributedContentText?.string, Input.accepts(text) { return text }
        }
        return nil
    }

    private func close() {
        lookup?.cancel()
        extensionContext?.completeRequest(returningItems: nil, completionHandler: nil)
    }
}

@MainActor private final class ShareState: ObservableObject {
    @Published var post: Post?
    @Published var message = ""
    @Published var queued = false

    func enqueue(_ ids: Set<Int>) {
        guard let post else { return }
        do {
            let count = try Transfers.share.enqueue(post, indices: ids)
            queued = true
            message = count == 0 ? "Already in Library or downloading." :
                "\(count) queued. Check Library in InstaGrab for progress."
        } catch { message = error.localizedDescription }
    }
}

private struct SharePanel: View {
    @ObservedObject var model: ShareState
    let close: () -> Void
    var body: some View {
        VStack(spacing: 18) {
            HStack {
                HStack(spacing: 8) {
                    BrandLogo(size: 28)
                    Text("InstaGrab").font(.headline)
                }
                Spacer()
                Button(model.queued ? "Done" : "Close", action: close).fontWeight(.semibold)
            }
            ScrollView {
                if let post = model.post, !model.queued {
                    GrabCore.Preview(post: post, compact: true) { model.enqueue($0) }
                } else if model.message.isEmpty {
                    ProgressView("Looking up post…").padding(.top, 60)
                }
                if !model.message.isEmpty {
                    Label(model.message, systemImage: model.queued ? "checkmark.circle.fill" : "exclamationmark.triangle")
                        .padding(.vertical, 18)
                }
            }
        }.padding(20).background(Style.ink.ignoresSafeArea()).tint(Style.accent).preferredColorScheme(.dark)
    }
}
