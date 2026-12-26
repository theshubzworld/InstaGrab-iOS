import SwiftUI
import GrabCore

struct Home: View {
    @Binding var tab: Int
    @EnvironmentObject private var library: Downloads
    @State private var link = ""
    @State private var post: Post?
    @State private var busy = false
    @State private var error = ""
    @State private var setup = false
    @FocusState private var editing: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    HStack(spacing: 10) {
                        BrandLogo(size: 46)
                        Text("InstaGrab").font(.system(.title, design: .rounded, weight: .bold))
                        Spacer()
                        Button { tab = 3 } label: {
                            Label(setup ? "Add key" : "RapidAPI", systemImage: "key.fill")
                                .font(.caption.bold()).padding(9).background(Style.panel, in: Capsule())
                        }
                    }
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Grab a post").font(.title2.bold())
                        HStack(spacing: 9) {
                            Image(systemName: "link").foregroundStyle(Style.accent)
                            TextField("Paste Instagram link", text: $link)
                                .focused($editing).keyboardType(.URL).textInputAutocapitalization(.never)
                                .autocorrectionDisabled().submitLabel(.go).onSubmit(lookup)
                            if !link.isEmpty {
                                Button { link = ""; post = nil; error = ""; library.message = nil } label: {
                                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                                }.accessibilityLabel("Clear link")
                            } else {
                                PasteButton(payloadType: String.self) { strings in
                                    link = strings.first ?? ""
                                    lookup()
                                }.buttonBorderShape(.capsule).labelStyle(.iconOnly)
                            }
                        }.padding(.horizontal, 14).frame(minHeight: 54)
                            .background(Style.ink, in: RoundedRectangle(cornerRadius: 15)).disabled(busy)
                        Button(action: lookup) {
                            if busy { ProgressView().tint(.white) }
                            else { Label("Preview media", systemImage: "arrow.right") }
                        }.buttonStyle(GrabButton()).disabled(busy)
                    }.padding(18).background(Style.panel, in: RoundedRectangle(cornerRadius: 24))
                        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Style.accent.opacity(0.23)))
                    if setup {
                        Button { tab = 3 } label: {
                            Label("Add your RapidAPI key in Settings", systemImage: "slider.horizontal.3")
                        }.font(.subheadline.bold())
                    }
                    if !error.isEmpty { Notice(text: error) }
                    if let post {
                        GrabCore.Preview(post: post) { ids in Task { await library.grab(post, ids: ids) } }.id(post.id)
                        if let message = library.message {
                            Button { tab = 2 } label: { Notice(text: message) }.buttonStyle(.plain)
                        }
                    } else if !busy {
                        if !library.entries.isEmpty {
                            HStack {
                                Text("Recent").font(.headline)
                                Spacer()
                                Button("View library") { tab = 2 }.font(.subheadline.bold())
                            }
                            ForEach(library.entries.prefix(3)) { entry in
                                Button { tab = 2 } label: { EntryLabel(entry: entry) }.buttonStyle(.plain)
                            }
                        } else {
                            VStack(alignment: .leading, spacing: 12) {
                                Label("Save from Instagram", systemImage: "square.and.arrow.up")
                                    .font(.headline)
                                Text("Open a Reel or post and choose Share, then More. Select InstaGrab in the iPhone share sheet.")
                                    .font(.subheadline).foregroundStyle(.secondary)
                                Button("Set up Quick Grab") { tab = 3 }.font(.subheadline.bold())
                            }.padding(18).frame(maxWidth: .infinity, alignment: .leading)
                                .background(Style.panel, in: RoundedRectangle(cornerRadius: 20))
                        }
                    }
                    Text("Save only media you own or have permission to download.")
                        .foregroundStyle(.secondary).font(.footnote)
                }.padding(20)
            }
            .toolbar {
                if post != nil || !error.isEmpty {
                    ToolbarItem(placement: .topBarLeading) {
                        BackButton {
                            editing = false
                            post = nil
                            error = ""
                            library.message = nil
                        }
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Style.ink.ignoresSafeArea())
            .onAppear {
                setup = ((try? Shared.key()) ?? "").isEmpty
            }
            .onChange(of: link) { _, _ in
                if !busy { post = nil; error = ""; library.message = nil }
            }
        }
    }

    private func lookup() {
        guard !busy else { return }
        editing = false
        let text = link
        busy = true
        error = ""
        post = nil
        library.message = nil
        Task {
            defer { busy = false }
            do { post = try await Client.post(text) }
            catch { self.error = error.localizedDescription }
        }
    }
}

struct Explore: View {
    let back: () -> Void
    @EnvironmentObject private var library: Downloads
    @State private var username = ""
    @State private var reels = false
    @State private var posts: [Post] = []
    @State private var cursor: String?
    @State private var selected: Post?
    @State private var busy = false
    @State private var status = ""
    @FocusState private var keyboard: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    HStack {
                        TextField("@username", text: $username).autocorrectionDisabled()
                            .textInputAutocapitalization(.never).focused($keyboard).submitLabel(.search)
                            .onSubmit { search(more: false) }
                        Button { search(more: false) } label: {
                            Image(systemName: "arrow.right.circle.fill").font(.title)
                        }.accessibilityLabel("Search")
                    }.padding(14).background(Style.panel, in: RoundedRectangle(cornerRadius: 15)).disabled(busy)
                    Picker("Content", selection: $reels) {
                        Text("Posts").tag(false)
                        Text("Reels").tag(true)
                    }.pickerStyle(.segmented).disabled(busy)
                    if !status.isEmpty { Notice(text: status) }
                    if posts.isEmpty && !busy && status.isEmpty {
                        ContentUnavailableView("Find public posts", systemImage: "person.crop.square",
                            description: Text("Enter a username to browse photos, Reels and carousels."))
                    }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                        ForEach(posts) { post in
                            Button { library.message = nil; selected = post } label: {
                                Art(post.cover, video: post.slides[0].video).aspectRatio(0.78, contentMode: .fit)
                                    .overlay(alignment: .topTrailing) {
                                        Image(systemName: post.slides.count > 1 ? "square.on.square.fill" :
                                                (post.slides[0].video ? "video.fill" : "photo.fill"))
                                            .font(.caption).padding(8).shadow(radius: 2)
                                    }.clipShape(RoundedRectangle(cornerRadius: 12))
                            }.buttonStyle(.plain).accessibilityLabel("Open post from \(post.owner)")
                        }
                    }
                    if busy { ProgressView() }
                    else if cursor != nil { Button("Load more") { search(more: true) }.buttonStyle(.bordered) }
                }.padding(16)
            }.background(Style.ink.ignoresSafeArea()).navigationTitle("Explore")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .topBarLeading) { BackButton { keyboard = false; back() } } }
                .onChange(of: username) { _, _ in posts = []; cursor = nil; status = "" }
                .onChange(of: reels) { _, _ in
                    if !username.isEmpty { search(more: false) }
                }
                .sheet(item: $selected) { post in
                    NavigationStack {
                        ScrollView {
                            VStack(spacing: 14) {
                                GrabCore.Preview(post: post) { ids in Task { await library.grab(post, ids: ids) } }
                                if let message = library.message { Notice(text: message) }
                            }.padding()
                        }
                        .navigationTitle("Preview").navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .topBarLeading) { BackButton { selected = nil } }
                        }
                    }.presentationDetents([.medium, .large])
                }
        }
    }

    private func search(more: Bool) {
        guard !busy else { return }
        keyboard = false
        busy = true
        status = ""
        if !more { posts = []; cursor = nil }
        Task {
            defer { busy = false }
            do {
                let result = try await Client.profile(username, reels: reels, cursor: cursor)
                var known = Set(posts.map(\.id))
                posts += result.posts.filter { known.insert($0.id).inserted }
                cursor = result.cursor == cursor ? nil : result.cursor
                if posts.isEmpty { status = "No public media available." }
            } catch { status = error.localizedDescription }
        }
    }
}
