import Foundation
import Security

public enum Shared {
    // xtool may prefix the App Group with its signing team.
    public static let group = ["group.XTL-PG9D4D3985.instagrab.shubz.shared", "group.instagrab.shubz.shared"]
        .first { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) != nil }
    public static let defaults = group.flatMap { UserDefaults(suiteName: $0) } ?? .standard
    public static var quick: Bool {
        get { defaults.bool(forKey: "quick") }
        set { defaults.set(newValue, forKey: "quick") }
    }
    public static var photos: Bool {
        get { defaults.object(forKey: "photos") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "photos") }
    }
    private static var query: [String: Any] {
        var q: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                kSecAttrService as String: "com.shubzworld.instagrab",
                                kSecAttrAccount as String: RapidAPI.host]
        if let group { q[kSecAttrAccessGroup as String] = group }
        return q
    }
    public static func key() throws -> String {
        var q = query
        q[kSecReturnData as String] = true
        var value: CFTypeRef?
        let result = SecItemCopyMatching(q as CFDictionary, &value)
        if result == errSecItemNotFound { return "" }
        guard result == errSecSuccess, let data = value as? Data else {
            throw GrabError("Couldn’t access Keychain. Unlock the phone and check App Group signing.")
        }
        return String(decoding: data, as: UTF8.self)
    }
    public static func saveKey(_ text: String) throws {
        if !text.isEmpty { _ = try RapidAPI.requireKey(text) }
        var q = query
        let status: OSStatus
        if text.isEmpty {
            status = SecItemDelete(q as CFDictionary)
            if status == errSecItemNotFound { return }
        } else {
            let attrs: [String: Any] = [kSecValueData as String: Data(text.utf8),
                kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
            let result = SecItemUpdate(q as CFDictionary, attrs as CFDictionary)
            if result == errSecItemNotFound {
                q.merge(attrs) { _, new in new }
                status = SecItemAdd(q as CFDictionary, nil)
            } else { status = result }
        }
        guard status == errSecSuccess else { throw GrabError("Couldn’t update Keychain (\(status)).") }
    }
}

// A RapidAPI header must never follow a redirect to a different origin.
private final class NoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

public enum Client {
    static let session = URLSession(configuration: .ephemeral, delegate: NoRedirect(), delegateQueue: nil)

    static func fetch(_ request: URLRequest) async throws -> Payload.Object {
        let (data, raw) = try await session.data(for: request)
        let status = (raw as? HTTPURLResponse)?.statusCode ?? 0
        switch status {
        case 200...299: break
        case 401,403: throw GrabError("Access denied. Check your API key and subscription.")
        case 404: throw GrabError("Post or profile unavailable. Check that it’s public.")
        case 429: throw GrabError("Request limit reached. Try again later.")
        case 300...399: throw GrabError("RapidAPI redirected the request. Your key was not forwarded.")
        default: throw GrabError("The service returned HTTP \(status). Try again later.")
        }
        guard let root = try JSONSerialization.jsonObject(with: data) as? Payload.Object else {
            throw GrabError("Unexpected provider response.")
        }
        return root
    }

    private static func resolve(_ text: String) async throws -> String {
        if let id = try? Input.code(text) { return id }
        guard var link = Input.shortLink(text) else { throw GrabError("Paste an Instagram Reel or post link.") }
        for _ in 0..<3 {
            // The session refuses automatic redirects. Never send the API key here.
            var request = URLRequest(url: link, timeoutInterval: 7)
            request.httpShouldHandleCookies = false
            let (_, raw) = try await session.data(for: request)
            guard let http = raw as? HTTPURLResponse, (300...399).contains(http.statusCode),
                  let location = http.value(forHTTPHeaderField: "Location"),
                  let target = URL(string: location, relativeTo: link)?.absoluteURL,
                  target.scheme == "https", let host = target.host?.lowercased(),
                  ["instagram.com", "www.instagram.com", "m.instagram.com"].contains(host),
                  target.user == nil, target.password == nil else { break }
            if let id = try? Input.code(target.absoluteString) { return id }
            guard let next = Input.shortLink(target.absoluteString), next != link else { break }
            link = next
        }
        throw GrabError("Couldn’t expand this share link. Open it and copy the original /reel/ or /p/ link.")
    }

    public static func post(_ text: String) async throws -> Post {
        let key = try RapidAPI.requireKey(Shared.key())
        let id = try await resolve(text)
        let root = try await fetch(RapidAPI.post(id, key: key))
        return try Payload.post(root, code: id)
    }

    public static func profile(_ input: String, reels: Bool, cursor: String?) async throws -> Page {
        let name = try Input.handle(input)
        let request = try RapidAPI.profile(name, reels: reels, cursor: cursor, key: Shared.key())
        let root = try await fetch(request)
        return try Payload.page(root)
    }
}
