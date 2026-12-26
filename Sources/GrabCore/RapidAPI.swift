import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

// The API key is attached only to requests built for this fixed HTTPS origin.
enum RapidAPI {
    static let host = "instagram-scraper-api2.p.rapidapi.com"

    static func requireKey(_ key: String) throws -> String {
        let value = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { throw GrabError("Add your RapidAPI key in InstaGrab Settings.") }
        guard !value.contains(where: { $0.isWhitespace || $0.isNewline }) else {
            throw GrabError("Check your RapidAPI key for spaces or line breaks.")
        }
        return value
    }

    static func post(_ code: String, key: String) throws -> URLRequest {
        try request("v1/post_info", items: [URLQueryItem(name: "code_or_id_or_url", value: code)], key: key)
    }

    static func profile(_ name: String, reels: Bool, cursor: String?, key: String) throws -> URLRequest {
        var items = [URLQueryItem(name: "username_or_id_or_url", value: name)]
        if let cursor, !cursor.isEmpty {
            items.append(URLQueryItem(name: "pagination_token", value: cursor))
        }
        return try request(reels ? "v1.1/reels" : "v1.1/posts", items: items, key: key)
    }

    private static func request(_ endpoint: String, items: [URLQueryItem], key: String) throws -> URLRequest {
        let token = try requireKey(key)
        var parts = URLComponents()
        parts.scheme = "https"
        parts.host = host
        parts.path = "/" + endpoint
        parts.queryItems = items
        parts.percentEncodedQuery = parts.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        guard let url = parts.url else { throw GrabError("Invalid API request.") }
        var request = URLRequest(url: url, timeoutInterval: 18)
        request.httpShouldHandleCookies = false
        request.setValue(host, forHTTPHeaderField: "X-RapidAPI-Host")
        request.setValue(token, forHTTPHeaderField: "X-RapidAPI-Key")
        return request
    }
}
