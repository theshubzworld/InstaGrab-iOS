import SwiftUI
import UIKit
import AVFoundation
import ImageIO
import GrabCore

extension Entry {
    var creator: String { owner.isEmpty ? postID : "@\(owner)" }
    var sizeText: String? { bytes.map { ByteCountFormatter.string(fromByteCount: $0, countStyle: .file) } }
    var artworkID: String { "\(id)-\(date.timeIntervalSinceReferenceDate)-\(fileName ?? "")" }
    var canRetry: Bool {
        stage == .failed || (stage == .downloading && Date().timeIntervalSince(date) > 3600)
    }
}

// Keep only scaled images in memory. Nothing is written beside the downloaded originals.
private final class Poster: @unchecked Sendable {
    let image: CGImage
    let duration: String?
    init(_ image: CGImage, duration: String? = nil) {
        self.image = image
        self.duration = duration
    }
}

private actor ArtworkStore {
    static let shared = ArtworkStore()
    private let cache = NSCache<NSString, Poster>()
    private var slots = 2
    private var waiting: [CheckedContinuation<Void, Never>] = []

    init() {
        cache.totalCostLimit = 32 * 1024 * 1024
        cache.countLimit = 100
    }

    private func acquire() async {
        if slots > 0 { slots -= 1; return }
        await withCheckedContinuation { waiting.append($0) }
    }

    private func release() {
        if waiting.isEmpty { slots += 1 }
        else { waiting.removeFirst().resume() }
    }

    func poster(for entry: Entry) async -> Poster? {
        guard let url = entry.file, url.isFileURL, !Task.isCancelled else { return nil }
        let key = entry.artworkID as NSString
        if let item = cache.object(forKey: key) { return item }
        await acquire()
        defer { release() }
        guard !Task.isCancelled else { return nil }
        if let item = cache.object(forKey: key) { return item }
        let result: Poster?
        if entry.video {
            result = await frame(url)
        } else {
            result = sampledPhoto(url, pixels: 560).map { Poster($0) }
        }
        if let result {
            cache.setObject(result, forKey: key, cost: result.image.bytesPerRow * result.image.height)
        }
        return result
    }

    private func frame(_ url: URL) async -> Poster? {
        let asset = AVURLAsset(url: url)
        let duration = try? await asset.load(.duration)
        let seconds = duration?.seconds ?? 0
        let known = seconds.isFinite && seconds > 0 && seconds < 864000
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 560, height: 560)
        let point = CMTime(seconds: known ? min(1, seconds * 0.15) : 0, preferredTimescale: 600)
        guard !Task.isCancelled else { return nil }
        var sample = try? await generator.image(at: point)
        if sample == nil && !Task.isCancelled { sample = try? await generator.image(at: .zero) }
        guard let frame = sample?.image else { return nil }
        guard known else { return Poster(frame) }
        let total = max(1, Int(seconds.rounded()))
        let label = total >= 3600
            ? String(format: "%d:%02d:%02d", total / 3600, (total / 60) % 60, total % 60)
            : String(format: "%d:%02d", total / 60, total % 60)
        return Poster(frame, duration: label)
    }

    private func sampledPhoto(_ url: URL, pixels: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: pixels
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    func largePhoto(_ url: URL) -> CGImage? {
        guard url.isFileURL, !Task.isCancelled else { return nil }
        return sampledPhoto(url, pixels: 3072)
    }
}

struct LibraryArt: View {
    let entry: Entry
    var showDuration = false
    @State private var poster: Poster?
    @State private var ready = false
    var body: some View {
        Rectangle().fill(Style.panel)
            .overlay {
                if let poster {
                    Image(decorative: poster.image, scale: 1, orientation: .up)
                        .resizable().scaledToFill()
                } else if ready || entry.file == nil {
                    Image(systemName: entry.video ? "film" : "photo")
                        .font(.title3).foregroundStyle(Style.accent)
                } else { ProgressView().controlSize(.small) }
            }
            .clipped()
            .overlay(alignment: .topLeading) {
                if showDuration && entry.video {
                    HStack(spacing: 4) {
                        Image(systemName: "play.fill").font(.system(size: 9))
                        if let length = poster?.duration { Text(length).monospacedDigit() }
                    }
                    .font(.caption2.bold()).foregroundStyle(.white)
                    .padding(.horizontal, 7).padding(.vertical, 5)
                    .background(.black.opacity(0.66), in: Capsule()).padding(7)
                }
            }
            .accessibilityHidden(true)
            .onDisappear { poster = nil }
            .task(id: entry.artworkID) {
                poster = nil
                ready = false
                let result = await ArtworkStore.shared.poster(for: entry)
                guard !Task.isCancelled else { return }
                poster = result
                ready = true
            }
    }
}

struct SavedPhoto: View {
    let url: URL
    @State private var picture: CGImage?
    @State private var failed = false
    var body: some View {
        Group {
            if let picture { ZoomPhoto(image: picture) }
            else if failed { Text("Unable to preview this photo.").foregroundStyle(.secondary) }
            else { ProgressView() }
        }
        .task(id: url) {
            let result = await ArtworkStore.shared.largePhoto(url)
            guard !Task.isCancelled else { return }
            picture = result
            failed = result == nil
        }
    }
}

private struct ZoomPhoto: UIViewRepresentable {
    let image: CGImage
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> UIScrollView {
        let scroll = UIScrollView()
        scroll.delegate = context.coordinator
        scroll.maximumZoomScale = 5
        scroll.showsVerticalScrollIndicator = false
        scroll.showsHorizontalScrollIndicator = false
        scroll.contentInsetAdjustmentBehavior = .never
        let photo = context.coordinator.photo
        photo.image = UIImage(cgImage: image)
        photo.contentMode = .scaleAspectFit
        photo.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(photo)
        NSLayoutConstraint.activate([
            photo.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
            photo.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor),
            photo.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            photo.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            photo.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            photo.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor)
        ])
        let doubleTap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.zoom(_:)))
        doubleTap.numberOfTapsRequired = 2
        scroll.addGestureRecognizer(doubleTap)
        return scroll
    }
    func updateUIView(_ scroll: UIScrollView, context: Context) {}
    final class Coordinator: NSObject, UIScrollViewDelegate {
        let photo = UIImageView()
        func viewForZooming(in scrollView: UIScrollView) -> UIView? { photo }
        @objc func zoom(_ tap: UITapGestureRecognizer) {
            guard let scroll = tap.view as? UIScrollView else { return }
            if scroll.zoomScale > 1 { scroll.setZoomScale(1, animated: true); return }
            let point = tap.location(in: photo)
            let size = CGSize(width: scroll.bounds.width / 2.5, height: scroll.bounds.height / 2.5)
            scroll.zoom(to: CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2,
                                   width: size.width, height: size.height), animated: true)
        }
    }
}
