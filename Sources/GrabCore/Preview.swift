import SwiftUI

public enum Style {
    public static let accent = Color(red: 0.68, green: 0.56, blue: 1)
    public static let ink = Color(red: 0.055, green: 0.05, blue: 0.076)
    public static let panel = Color(red: 0.11, green: 0.105, blue: 0.145)
    public static let gradient = LinearGradient(colors: [Color(red: 0.44, green: 0.26, blue: 0.92),
        Color(red: 0.81, green: 0.22, blue: 0.53)], startPoint: .topLeading, endPoint: .bottomTrailing)
}

public struct GrabButton: ButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 51)
            .background(Style.gradient, in: RoundedRectangle(cornerRadius: 16))
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

public struct Art: View {
    let url: URL?
    let video: Bool
    public init(_ url: URL?, video: Bool) { self.url = url; self.video = video }
    public var body: some View {
        Rectangle().fill(Style.panel).overlay {
            AsyncImage(url: url) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFill()
                } else if url != nil && phase.error == nil {
                    ProgressView()
                } else {
                    Image(systemName: video ? "film" : "photo").font(.title2).foregroundStyle(.secondary)
                }
            }
        }.clipped()
    }
}

public struct Preview: View {
    let post: Post
    let compact: Bool
    let save: (Set<Int>) -> Void
    @State private var selection: Set<Int>
    @State private var expanded = false

    public init(post: Post, compact: Bool = false, save: @escaping (Set<Int>) -> Void) {
        self.post = post
        self.compact = compact
        self.save = save
        _selection = State(initialValue: Set(post.slides.map(\.id)))
    }

    private var allSelected: Bool { selection.count == post.slides.count }
    private var single: Bool { post.slides.count == 1 }
    private var action: String {
        if single { return post.slides[0].video ? "Download video" : "Download photo" }
        return "Download \(selection.count) of \(post.slides.count)"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label(post.owner.isEmpty ? "Instagram" : "@\(post.owner)", systemImage: "person.crop.circle")
                    .font(.headline).lineLimit(1)
                Spacer()
                if !single {
                    Button(allSelected ? "Clear all" : "Select all") {
                        selection = allSelected ? [] : Set(post.slides.map(\.id))
                    }.font(.subheadline.bold())
                } else {
                    Text(post.slides[0].quality).font(.caption).foregroundStyle(.secondary)
                }
            }
            if single {
                let item = post.slides[0]
                Art(item.preview ?? post.cover, video: item.video)
                    .frame(height: compact ? 138 : 260)
                    .overlay(alignment: .bottomLeading) {
                        Label(item.video ? "Video" : "Photo", systemImage: item.video ? "video.fill" : "photo.fill")
                            .font(.caption.bold()).padding(9).background(.black.opacity(0.76), in: Capsule()).padding(10)
                    }.clipShape(RoundedRectangle(cornerRadius: 18))
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 9) {
                        ForEach(post.slides) { slide in
                            let selected = selection.contains(slide.id)
                            Button {
                                if selected { selection.remove(slide.id) } else { selection.insert(slide.id) }
                            } label: {
                                Art(slide.preview, video: slide.video)
                                    .frame(width: compact ? 94 : 126, height: compact ? 128 : 172)
                                    .opacity(selected ? 1 : 0.5)
                                    .overlay(alignment: .topTrailing) {
                                        Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                            .symbolRenderingMode(.palette).foregroundStyle(.white, Style.accent)
                                            .font(.title2).background(.black.opacity(0.5), in: Circle()).padding(7)
                                    }
                                    .overlay(alignment: .bottomLeading) {
                                        Label("\(slide.id + 1)", systemImage: slide.video ? "video.fill" : "photo.fill")
                                            .font(.caption.bold()).padding(6).background(.black.opacity(0.64), in: Capsule()).padding(7)
                                    }
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                            }.buttonStyle(.plain).accessibilityLabel("Item \(slide.id + 1), \(selected ? "selected" : "unselected")")
                        }
                    }
                }
            }
            Button { save(selection) } label: {
                Label(action, systemImage: "arrow.down.to.line")
            }.buttonStyle(GrabButton()).disabled(selection.isEmpty).opacity(selection.isEmpty ? 0.4 : 1)
            if !post.caption.isEmpty && !compact {
                Text(post.caption).font(.subheadline).lineLimit(expanded ? nil : 3).textSelection(.enabled)
                HStack {
                    Button(expanded ? "Show less" : "Read caption") { expanded.toggle() }
                    Spacer()
                    ShareLink(item: post.caption) { Label("Share caption", systemImage: "square.and.arrow.up") }
                }.font(.footnote.bold())
            }
        }
    }
}
