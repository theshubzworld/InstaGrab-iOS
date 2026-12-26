import Foundation
import ImageIO
import UniformTypeIdentifiers

public enum Stage: String, Codable {
    case downloading = "Downloading", ready = "In Library", saved = "Saved to Photos", failed = "Failed"
}

public struct Entry: Codable, Identifiable {
    public let id: String
    public let postID: String
    public let index: Int
    public let video: Bool
    public let owner: String
    public let date: Date
    let attempt: String
    public var bytes: Int64?
    public var stage: Stage
    public var detail: String
    public var progress: Double?
    public var fileName: String?
    public var autoSave: Bool
    public var file: URL? { fileName.map { Library.folder.appendingPathComponent($0) } }
    public var link: String { "https://www.instagram.com/p/\(postID)/" }
}

public enum Library {
    static let folder: URL = {
        let fm = FileManager.default
        let base = Shared.group.flatMap { fm.containerURL(forSecurityApplicationGroupIdentifier: $0) }
            ?? fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        var path = base.appendingPathComponent("Downloads", isDirectory: true)
        try? fm.createDirectory(at: path, withIntermediateDirectories: true)
        var flags = URLResourceValues()
        flags.isExcludedFromBackup = true
        try? path.setResourceValues(flags)
        return path
    }()
    private static func record(_ id: String) -> URL { folder.appendingPathComponent(id + ".json") }
    public static func read(_ id: String) -> Entry? {
        guard id.range(of: "^[a-zA-Z0-9_-]{3,64}_[0-9]+$", options: .regularExpression) != nil else { return nil }
        guard let data = try? Data(contentsOf: record(id)) else { return nil }
        return try? JSONDecoder().decode(Entry.self, from: data)
    }
    public static func all() -> [Entry] {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension == "json" }
            .compactMap { read($0.deletingPathExtension().lastPathComponent) }
            .sorted { $0.date > $1.date }
    }
    public static func write(_ entry: Entry, initial: Bool = false) throws {
        let data = try JSONEncoder().encode(entry)
        try data.write(to: record(entry.id), options: initial ? .withoutOverwriting : .atomic)
    }
    public static func remove(_ entry: Entry) throws {
        guard entry.stage != .downloading else { throw GrabError("Wait for the transfer to finish.") }
        if let url = entry.file, FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
        try FileManager.default.removeItem(at: record(entry.id))
    }
}

public final class Transfers: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    public static let standard = Transfers(identifier: "com.shubzworld.instagrab.main")
    public static let shareID = "com.shubzworld.instagrab.share.transfers"
    public static let share = Transfers(identifier: shareID)
    private let identifier: String
    private let queue = OperationQueue()
    private let lock = NSLock()
    private var current: URLSession?
    private var finish: (() -> Void)?
    private var ticks: [String: Date] = [:]

    private init(identifier: String) {
        self.identifier = identifier
        super.init()
        queue.maxConcurrentOperationCount = 1
    }

    private func session() -> URLSession {
        lock.lock()
        defer { lock.unlock() }
        if let current { return current }
        let config = URLSessionConfiguration.background(withIdentifier: identifier)
        config.sharedContainerIdentifier = Shared.group
        config.sessionSendsLaunchEvents = true
        config.isDiscretionary = false
        config.httpMaximumConnectionsPerHost = 3
        config.timeoutIntervalForResource = 3600
        config.httpShouldSetCookies = false
        let result = URLSession(configuration: config, delegate: self, delegateQueue: queue)
        current = result
        return result
    }

    public func reconnect(completion: @escaping () -> Void) {
        lock.lock()
        finish = completion
        lock.unlock()
        _ = session()
    }

    public func resumeMainSession() {
        if identifier != Self.shareID { _ = session() }
    }

    // A late callback from an expired transfer must not overwrite a newer retry.
    private func active(_ task: URLSessionTask) -> Entry? {
        guard let parts = task.taskDescription?.split(separator: ":"), parts.count == 2,
              let entry = Library.read(String(parts[0])), entry.attempt == String(parts[1]),
              entry.stage == .downloading else { return nil }
        return entry
    }

    public func enqueue(_ post: Post, indices: Set<Int>, retry: Bool = false) throws -> Int {
        if identifier == Self.shareID && Shared.group == nil {
            throw GrabError("App Group unavailable. Open the main app and paste the link instead.")
        }
        var added = 0
        for slide in post.slides where indices.contains(slide.id) {
            let id = "\(post.id)_\(slide.id)"
            let old = Library.read(id)
            if let old, old.stage != .failed && !(retry && old.stage == .downloading) { continue }
            var request = URLRequest(url: slide.source)
            request.setValue("https://www.instagram.com/", forHTTPHeaderField: "Referer")
            let entry = Entry(id: id, postID: post.id, index: slide.id, video: slide.video, owner: post.owner,
                              date: Date(), attempt: UUID().uuidString, bytes: nil,
                              stage: .downloading, detail: "", progress: nil, fileName: nil,
                              autoSave: Shared.photos)
            try Library.write(entry, initial: old == nil)
            let task = session().downloadTask(with: request)
            task.taskDescription = id + ":" + entry.attempt
            task.resume()
            added += 1
        }
        return added
    }

    public func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                           didWriteData bytesWritten: Int64, totalBytesWritten: Int64,
                           totalBytesExpectedToWrite: Int64) {
        guard let id = downloadTask.taskDescription, totalBytesExpectedToWrite > 0,
              Date().timeIntervalSince(ticks[id] ?? .distantPast) > 0.6,
              var entry = active(downloadTask) else { return }
        ticks[id] = Date()
        entry.bytes = totalBytesExpectedToWrite
        entry.progress = min(1, Double(totalBytesWritten) / Double(totalBytesExpectedToWrite))
        try? Library.write(entry)
    }

    private func fileExtension(_ url: URL, video: Bool) throws -> String {
        if video {
            let file = try FileHandle(forReadingFrom: url)
            defer { try? file.close() }
            let head = try file.read(upToCount: 12) ?? Data()
            guard head.count == 12, String(decoding: head[4..<8], as: UTF8.self) == "ftyp" else {
                throw GrabError("The provider didn’t return an MP4. Retry to refresh the link.")
            }
            return "mp4"
        }
        guard let image = CGImageSourceCreateWithURL(url as CFURL, nil),
              CGImageSourceGetCount(image) > 0, let name = CGImageSourceGetType(image),
              let type = UTType(name as String), type.conforms(to: .image),
              let ext = type.preferredFilenameExtension else {
            throw GrabError("This file isn’t a supported image.")
        }
        return ext
    }

    public func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                           didFinishDownloadingTo location: URL) {
        guard var entry = active(downloadTask) else { return }
        do {
            guard let response = downloadTask.response as? HTTPURLResponse, response.statusCode == 200 else {
                throw GrabError("Download unavailable. Retry to get a new link.")
            }
            let ext = try fileExtension(location, video: entry.video)
            let name = entry.id + "." + ext
            if let size = try location.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                entry.bytes = Int64(size)
            }
            let destination = Library.folder.appendingPathComponent(name)
            try FileManager.default.moveItem(at: location, to: destination)
            entry.fileName = name
            entry.stage = .ready
            entry.progress = nil
            do { try Library.write(entry) }
            catch { try? FileManager.default.removeItem(at: destination); throw error }
        } catch {
            entry.stage = .failed
            entry.fileName = nil
            entry.detail = error.localizedDescription
            try? Library.write(entry)
        }
    }

    public func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let id = task.taskDescription else { return }
        ticks.removeValue(forKey: id)
        guard let error, var entry = active(task) else { return }
        entry.stage = .failed
        entry.detail = error.localizedDescription
        try? Library.write(entry)
    }

    public func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        lock.lock()
        let handler = finish
        finish = nil
        if identifier == Self.shareID && handler != nil {
            current = nil
            session.finishTasksAndInvalidate()
        }
        lock.unlock()
        DispatchQueue.main.async { handler?() }
    }
}
