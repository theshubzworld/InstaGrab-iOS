import SwiftUI
import QuickLook
import GrabCore

struct EntryLabel: View {
    let entry: Entry
    var body: some View {
        HStack(spacing: 12) {
            LibraryArt(entry: entry)
                .frame(width: 54, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 6) {
                Text(entry.creator).font(.subheadline.bold()).lineLimit(1)
                if entry.stage == .downloading, let progress = entry.progress {
                    ProgressView(value: progress)
                } else {
                    Label(entry.stage.rawValue, systemImage: entry.video ? "video.fill" : "photo.fill")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 5) {
                Text(entry.date, style: .date)
                Text(entry.sizeText ?? "Item \(entry.index + 1)").bold()
            }.foregroundStyle(.secondary).font(.caption2)
        }.contentShape(Rectangle())
    }
}

private enum Kind: String, CaseIterable {
    case all = "All", videos = "Videos", photos = "Photos"
    func accepts(_ entry: Entry) -> Bool {
        self == .all || (self == .videos ? entry.video : !entry.video)
    }
}

struct CollectionView: View {
    let back: () -> Void
    @EnvironmentObject private var downloads: Downloads
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var preview: GallerySelection?
    @State private var original: URL?
    @State private var removal: Entry?
    @State private var filter = ""
    @State private var kind = Kind.all
    @State private var onlyStars = false
    @AppStorage("libraryList") private var list = false
    @AppStorage("stars") private var stars = ""

    private var favourites: Binding<Set<String>> {
        Binding(get: { Set(stars.split(separator: ",").map(String.init)) },
                set: { stars = $0.sorted().joined(separator: ",") })
    }

    private func toggle(_ id: String) {
        var ids = favourites.wrappedValue
        if ids.contains(id) { ids.remove(id) } else { ids.insert(id) }
        favourites.wrappedValue = ids
    }

    var body: some View {
        let marked = favourites.wrappedValue
        let query = filter.trimmingCharacters(in: .whitespacesAndNewlines)
        let results = downloads.entries.filter {
            kind.accepts($0) && (!onlyStars || marked.contains($0.id)) &&
            (query.isEmpty || ("@" + $0.owner + " " + $0.postID).localizedCaseInsensitiveContains(query))
        }
        let media = results.filter { $0.fileName != nil }
        let pending = results.filter { $0.fileName == nil }
        return NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Picker("Media type", selection: $kind) {
                        ForEach(Kind.allCases, id: \.self) { value in Text(value.rawValue).tag(value) }
                    }.pickerStyle(.segmented)
                    if let message = downloads.message {
                        Button { downloads.message = nil } label: {
                            HStack {
                                Text(message).multilineTextAlignment(.leading)
                                Spacer()
                                Image(systemName: "xmark")
                            }.font(.footnote).padding(12).background(Style.panel, in: RoundedRectangle(cornerRadius: 12))
                        }.buttonStyle(.plain)
                    }
                    if !pending.isEmpty {
                        LazyVStack(spacing: 8) {
                            ForEach(pending) { entry in transfer(entry) }
                        }
                    }
                    if results.isEmpty {
                        empty
                    } else if !media.isEmpty {
                        items(media, marked: marked)
                    }
                }.padding(.horizontal, 14).padding(.vertical, 10)
            }
            .background(Style.ink.ignoresSafeArea())
            .navigationTitle("Library").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { BackButton(action: back) }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { onlyStars.toggle() } label: {
                        Image(systemName: onlyStars ? "star.fill" : "star")
                            .foregroundStyle(onlyStars ? Color.yellow : Style.accent)
                    }.accessibilityLabel(onlyStars ? "Show all items" : "Show favourites")
                    Button { list.toggle() } label: {
                        Image(systemName: list ? "square.grid.3x3" : "list.bullet")
                    }.accessibilityLabel(list ? "Grid view" : "List view")
                }
            }
            .searchable(text: $filter, prompt: "Creator or post ID")
            .refreshable { await downloads.refresh(ask: true) }
            .quickLookPreview($original)
            .fullScreenCover(item: $preview) { selection in
                Gallery(selection: selection, favourites: favourites)
                    .environmentObject(downloads)
            }
            .confirmationDialog("Remove from InstaGrab? Copies in Photos will stay.",
                isPresented: Binding(get: { removal != nil }, set: { if !$0 { removal = nil } }),
                titleVisibility: .visible, presenting: removal) { item in
                Button("Remove from Library", role: .destructive) {
                    guard !downloads.exporting.contains(item.id) else { return }
                    do {
                        try Library.remove(item)
                        if marked.contains(item.id) { toggle(item.id) }
                        downloads.reload()
                    } catch { downloads.message = error.localizedDescription }
                }
            }
        }
    }

    @ViewBuilder private func items(_ media: [Entry], marked: Set<String>) -> some View {
        if list {
            LazyVStack(spacing: 8) {
                ForEach(media) { item in
                    HStack(spacing: 6) {
                        Button { open(item, media) } label: { EntryLabel(entry: item) }.buttonStyle(.plain)
                        if marked.contains(item.id) { Image(systemName: "star.fill").font(.caption).foregroundStyle(.yellow) }
                        menu(item, starred: marked.contains(item.id))
                    }.padding(10).background(Style.panel, in: RoundedRectangle(cornerRadius: 15))
                    if !item.detail.isEmpty {
                        Text(item.detail).font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
        } else {
            let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: textSize.isAccessibilitySize ? 2 : 3)
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(media) { item in
                    let starred = marked.contains(item.id)
                    Button { open(item, media) } label: {
                        LibraryArt(entry: item, showDuration: true)
                            .aspectRatio(0.74, contentMode: .fit)
                            .overlay(alignment: .bottomLeading) {
                                LinearGradient(colors: [.clear, .black.opacity(0.84)],
                                               startPoint: .top, endPoint: .bottom).frame(height: 54)
                                HStack(spacing: 4) {
                                    if starred { Image(systemName: "star.fill").foregroundStyle(.yellow) }
                                    if !item.detail.isEmpty {
                                        Image(systemName: "exclamationmark.circle.fill").foregroundStyle(.orange)
                                    }
                                    Text(item.creator).lineLimit(1)
                                }.font(.caption2.bold()).foregroundStyle(.white).padding(8)
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(item.video ? "Video" : "Photo") by \(item.creator), item \(item.index + 1)")
                    .overlay(alignment: .topTrailing) { menu(item, starred: starred) }
                }
            }
        }
    }

    private func open(_ item: Entry, _ media: [Entry]) {
        guard let file = item.file, FileManager.default.fileExists(atPath: file.path) else {
            downloads.message = "File missing. Remove the entry and download the post again."
            return
        }
        preview = GallerySelection(id: item.id, entries: media)
    }

    private func menu(_ entry: Entry, starred: Bool) -> some View {
        Menu {
            if let file = entry.file {
                Button { toggle(entry.id) } label: {
                    Label(starred ? "Remove favourite" : "Add favourite", systemImage: starred ? "star.slash" : "star")
                }
                Button { original = file } label: {
                    Label("Open original", systemImage: "arrow.up.left.and.arrow.down.right")
                }
                ShareLink(item: file) { Label("Share or save to Files", systemImage: "square.and.arrow.up") }
                if entry.stage == .ready {
                    Button { Task { await downloads.export(entry, manual: true) } } label: {
                        Label("Save to Photos", systemImage: "square.and.arrow.down")
                    }.disabled(downloads.exporting.contains(entry.id))
                }
            }
            if let url = URL(string: entry.link) {
                Link(destination: url) { Label("Original post", systemImage: "link") }
            }
            if entry.stage != .downloading {
                Divider()
                Button(role: .destructive) { removal = entry } label: {
                    Label("Remove from Library", systemImage: "trash")
                }.disabled(downloads.exporting.contains(entry.id))
            }
        } label: {
            Image(systemName: "ellipsis").font(.subheadline.bold()).foregroundStyle(.white)
                .frame(width: 28, height: 28).background(.black.opacity(0.62), in: Circle())
                .frame(width: 44, height: 44).contentShape(Rectangle())
        }.accessibilityLabel("Options for \(entry.creator)")
    }

    private func transfer(_ entry: Entry) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                EntryLabel(entry: entry)
                menu(entry, starred: false)
            }
            if !entry.detail.isEmpty { Text(entry.detail).font(.footnote).foregroundStyle(.secondary) }
            if entry.canRetry {
                Button("Retry") { Task { await downloads.retry(entry) } }.font(.subheadline.bold())
            }
        }.padding(10).background(Style.panel, in: RoundedRectangle(cornerRadius: 14))
    }

    private var empty: some View {
        let filtered = !filter.isEmpty || onlyStars || kind != .all
        return ContentUnavailableView {
            Label(filtered ? "No matches" : "No downloads", systemImage: filtered ? "magnifyingglass" : "photo.on.rectangle")
        } description: {
            Text(filtered ? "Try a different filter or creator." : "Your photos and videos will appear here.")
        } actions: {
            if filtered {
                Button("Clear filters") { filter = ""; kind = .all; onlyStars = false }
            }
        }.padding(.top, 36)
    }
}
