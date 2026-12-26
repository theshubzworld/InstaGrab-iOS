import SwiftUI
import AVKit
import GrabCore

// Freeze the order at open time so a finishing transfer cannot move the current page.
struct GallerySelection: Identifiable {
    let id: String
    let entries: [Entry]
}

struct Gallery: View {
    let entries: [Entry]
    @Binding var favourites: Set<String>
    @EnvironmentObject private var downloads: Downloads
    @Environment(\.dismiss) private var dismiss
    @State private var position: Int

    init(selection: GallerySelection, favourites: Binding<Set<String>>) {
        entries = selection.entries
        _favourites = favourites
        _position = State(initialValue: selection.entries.firstIndex { $0.id == selection.id } ?? 0)
    }

    private var current: Entry {
        let snapshot = entries[position]
        return downloads.entries.first { $0.id == snapshot.id } ?? snapshot
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            TabView(selection: $position) {
                ForEach(entries.indices, id: \.self) { index in
                    let entry = entries[index]
                    ZStack {
                        Color.black
                        if let url = entry.file, position == index {
                            if entry.video { SavedVideo(url: url).id(entry.id) }
                            else { SavedPhoto(url: url).id(entry.id) }
                        } else {
                            LibraryArt(entry: entry).opacity(0.6)
                        }
                    }.tag(index)
                }
            }.tabViewStyle(.page(indexDisplayMode: .never))
            if entries.count > 1 { strip }
            if !current.detail.isEmpty {
                Text(current.detail).font(.caption).foregroundStyle(.secondary).padding(.horizontal)
            }
            actions
        }
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark).tint(Style.accent)
    }

    private var header: some View {
        HStack(spacing: 8) {
            BackButton { dismiss() }
            Spacer(minLength: 0)
            VStack(spacing: 3) {
                Text(current.creator).font(.subheadline.bold()).lineLimit(1)
                Text("\(position + 1) of \(entries.count)").font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Button {
                let id = current.id
                if favourites.contains(id) { favourites.remove(id) } else { favourites.insert(id) }
            } label: {
                Image(systemName: favourites.contains(current.id) ? "star.fill" : "star")
                    .foregroundStyle(favourites.contains(current.id) ? Color.yellow : Color.white)
                    .frame(width: 62, height: 44)
            }.accessibilityLabel(favourites.contains(current.id) ? "Remove favourite" : "Add favourite")
        }.padding(.horizontal, 10).padding(.vertical, 4)
    }

    private var strip: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 6) {
                    ForEach(entries.indices, id: \.self) { index in
                        Button { position = index } label: {
                            LibraryArt(entry: entries[index])
                                .frame(width: 41, height: 52)
                                .clipShape(RoundedRectangle(cornerRadius: 7))
                                .opacity(position == index ? 1 : 0.62)
                                .overlay(RoundedRectangle(cornerRadius: 7)
                                    .stroke(position == index ? Style.accent : Color.clear, lineWidth: 2))
                        }
                        .buttonStyle(.plain).id(index)
                        .accessibilityLabel("Item \(index + 1), \(entries[index].creator)")
                        .accessibilityAddTraits(position == index ? .isSelected : [])
                    }
                }.padding(.horizontal, 16)
            }
            .frame(height: 64)
            .onAppear { proxy.scrollTo(position, anchor: .center) }
            .onChange(of: position) { _, index in
                withAnimation(.easeOut(duration: 0.2)) { proxy.scrollTo(index, anchor: .center) }
            }
        }
    }

    private var actions: some View {
        let item = current
        let details: [String?] = [item.video ? "Video" : "Photo", item.sizeText, "Item \(item.index + 1)"]
        let metadata = details.compactMap { $0 }
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.date, style: .date).font(.subheadline.bold())
                Text(metadata.joined(separator: " · "))
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.75)
            }
            Spacer(minLength: 0)
            if downloads.exporting.contains(item.id) {
                ProgressView().frame(width: 44, height: 44)
            } else if item.stage == .ready {
                Button { Task { await downloads.export(item, manual: true) } } label: {
                    Image(systemName: "square.and.arrow.down").frame(width: 44, height: 44)
                }.accessibilityLabel("Save to Photos")
            } else if item.stage == .saved {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    .frame(width: 44, height: 44).accessibilityLabel("Saved to Photos")
            }
            if let url = item.file {
                ShareLink(item: url) {
                    Image(systemName: "square.and.arrow.up").frame(width: 44, height: 44)
                }.accessibilityLabel("Share or save to Files")
            }
        }.padding(.horizontal, 16).padding(.vertical, 6)
    }
}

private struct SavedVideo: View {
    let url: URL
    @State private var player: AVPlayer?
    @Environment(\.scenePhase) private var phase
    var body: some View {
        VideoPlayer(player: player)
            .onAppear { player = AVPlayer(url: url) }
            .onChange(of: phase) { _, value in if value != .active { player?.pause() } }
            .onDisappear {
                player?.pause()
                player?.replaceCurrentItem(with: nil)
                player = nil
            }
    }
}
