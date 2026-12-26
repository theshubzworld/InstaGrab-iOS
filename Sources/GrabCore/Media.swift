import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct GrabError: LocalizedError {
    public let errorDescription: String?
    public init(_ text: String) { errorDescription = text }
}

public enum Input {
    // A share token is not a post ID. Resolve it at Instagram before contacting a provider.
    public static func shortLink(_ text: String) -> URL? {
        let pattern = "(?i)(?:^|[\\s<(])(?:https?://)?(?:www\\.|m\\.)?instagram\\.com/(share/(?:reels?/|p/)?[a-z0-9_-]{3,128})(?=[/?#\\s>),.!]|$)"
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: 1), in: text) else { return nil }
        return URL(string: "https://www.instagram.com/\(text[range])/")
    }

    public static func accepts(_ text: String) -> Bool {
        (try? code(text)) != nil || shortLink(text) != nil
    }

    public static func code(_ text: String) throws -> String {
        let pattern = "(?i)(?:^|[\\s<(])(?:https?://)?(?:www\\.|m\\.)?instagram\\.com/(?!share/)(?:[a-z0-9._]{1,30}/)?(?:p|reels?|tv)/([a-z0-9_-]{3,64})(?=[/?#\\s>),.!]|$)"
        let regex = try NSRegularExpression(pattern: pattern)
        guard let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: 1), in: text) else {
            throw GrabError("Paste an Instagram Reel or post link.")
        }
        return String(text[range])
    }

    public static func handle(_ value: String) throws -> String {
        var name = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.hasPrefix("@") { name.removeFirst() }
        guard name.range(of: "^[a-zA-Z0-9._]{1,30}$", options: .regularExpression) != nil else {
            throw GrabError("Enter an Instagram username such as @theshubzworld.")
        }
        return name
    }

    static func media(_ value: Any?) -> URL? {
        guard let s = value as? String, let url = URL(string: s),
              url.scheme == "https", let host = url.host?.lowercased(),
              url.user == nil, url.password == nil, url.port == nil || url.port == 443,
              ["cdninstagram.com", "fbcdn.net", "instagram.com"].contains(where: {
                  host == $0 || host.hasSuffix("." + $0)
              }) else { return nil }
        return url
    }
}

public struct Slide: Identifiable {
    public let id: Int
    public let video: Bool
    public let source: URL
    public let preview: URL?
    public let width: Int
    public let height: Int
    public var quality: String { width > 0 && height > 0 ? "\(width) × \(height)" : (video ? "Video" : "Photo") }
}

public struct Post: Identifiable {
    public let id: String
    public let owner: String
    public let caption: String
    public let slides: [Slide]
    public var link: String { "https://www.instagram.com/p/\(id)/" }
    public let cover: URL?
}

public struct Page {
    public let posts: [Post]
    public let cursor: String?
}

enum Payload {
    typealias Object = [String: Any]

    static func best(_ raw: Any?) -> Object? {
        let rows = (raw as? [Object]) ?? ((raw as? Object)?["candidates"] as? [Object]) ?? []
        func pixels(_ row: Object) -> Double {
            ((row["width"] as? NSNumber)?.doubleValue ?? 0) * ((row["height"] as? NSNumber)?.doubleValue ?? 0)
        }
        return rows.filter { Input.media($0["url"]) != nil }.max { pixels($0) < pixels($1) }
    }

    static func slide(_ row: Object, index: Int) -> Slide? {
        let videoVersion = best(row["video_versions"])
        let imageVersion = best(row["image_versions"] ?? row["image_versions2"])
        let videoURL = Input.media(videoVersion?["url"]) ?? Input.media(row["video_url"]) ?? Input.media(row["videoUrl"])
        let photo = Input.media(imageVersion?["url"]) ?? Input.media(row["displayUrl"]) ?? Input.media(row["display_url"])
        let generic = Input.media(row["url"])
        let type = String(describing: row["media_type"] ?? row["type"] ?? "")
        let video = videoURL != nil || (row["isVideo"] as? Bool == true) || (row["is_video"] as? Bool == true)
            || type == "2" || type.lowercased().contains("video") || generic?.pathExtension.lowercased() == "mp4"
        let thumbnail = Input.media(row["thumbnail"]) ?? Input.media(row["thumbnail_url"]) ?? photo
        let resource = video ? (videoURL ?? generic) : (photo ?? generic ?? thumbnail)
        guard let url = resource else { return nil }
        if video && ["jpg","jpeg","webp","png"].contains(url.pathExtension.lowercased()) { return nil }
        let dimensions = (video ? videoVersion : imageVersion) ?? (row["dimensions"] as? Object) ?? row
        return Slide(id: index, video: video, source: url, preview: thumbnail ?? (video ? nil : url),
                     width: dimensions["width"] as? Int ?? 0, height: dimensions["height"] as? Int ?? 0)
    }

    static func parse(_ item: Object, code: String?) throws -> Post {
        guard let id = (item["code"] as? String) ?? (item["shortcode"] as? String) ?? code ?? (item["id"] as? String),
              id.range(of: "^[a-zA-Z0-9_-]{3,64}$", options: .regularExpression) != nil,
              code == nil || id == code else { throw GrabError("The response didn’t match this post.") }
        let user = (item["user"] as? Object) ?? (item["owner"] as? Object)
        let owner = (user?["username"] as? String) ?? (item["owner"] as? String) ?? ""
        let caption = (item["caption_text"] as? String) ?? (item["caption"] as? String)
            ?? ((item["caption"] as? Object)?["text"] as? String) ?? ""
        let resources = (item["resources"] as? [Object]) ?? []
        let children = resources.isEmpty ? ((item["carousel_media"] as? [Object]) ?? []) : resources
        if children.isEmpty && item["media_type"] as? Int == 8 {
            throw GrabError("The provider returned only the album cover. Try again later.")
        }
        let rows = children.isEmpty ? [item] : children
        let slides = rows.enumerated().compactMap { slide($0.element, index: $0.offset) }
        guard slides.count == rows.count else {
            throw GrabError("Some media is unavailable. Try the original public post.")
        }
        return Post(id: id, owner: owner, caption: caption, slides: slides,
                    cover: Input.media(item["thumbnail"]) ?? Input.media(item["thumbnail_url"]) ?? slides.first?.preview)
    }

    static func post(_ root: Object, code: String) throws -> Post {
        let item = (root["data"] as? Object) ?? root
        return try parse(item, code: code)
    }

    static func page(_ root: Object) throws -> Page {
        let body = (root["data"] as? Object) ?? root
        guard let rows = body["items"] as? [Object] else {
            throw GrabError("No public posts returned. Check the username.")
        }
        let posts = rows.compactMap { try? parse($0, code: nil) }
        if posts.isEmpty && !rows.isEmpty { throw GrabError("No usable media was returned.") }
        let cursor = (root["pagination_token"] as? String) ?? (body["pagination_token"] as? String)
        return Page(posts: posts, cursor: cursor?.isEmpty == true ? nil : cursor)
    }
}
