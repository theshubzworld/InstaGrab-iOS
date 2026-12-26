import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

func check(_ value: Bool, _ label: String) {
    if !value { fatalError("Failed: \(label)") }
    print("PASS \(label)")
}

let parsed = try Input.code("Watch this! https://www.instagram.com/reel/Abc_-12/?igsh=discard")
check(parsed == "Abc_-12", "Extract from shared text and strip tracking")
let named = try Input.code("https://instagram.com/theshubzworld/p/Post-12/")
check(named == "Post-12", "Creator prefix")
check(Input.shortLink("https://instagram.com/share/reel/abc123/?igsh=x")?.absoluteString ==
      "https://www.instagram.com/share/reel/abc123/", "Resolve share token separately")
for bad in ["https://evilinstagram.com/reel/Abc/", "https://example.com/instagram.com/p/Abc/",
            "instagram.com/share/reel/short/", "https://instagram.com/creator/", "https://instagram.com/p/"] {
    check((try? Input.code(bad)) == nil, "Reject \(bad)")
}
check((try? Input.handle("@theshubzworld")) == "theshubzworld", "Username")
let token = "sample-only"
let lookup = try RapidAPI.post("Reel_123", key: token)
check(lookup.url?.absoluteString == "https://instagram-scraper-api2.p.rapidapi.com/v1/post_info?code_or_id_or_url=Reel_123", "Direct lookup")
check(lookup.value(forHTTPHeaderField: "X-RapidAPI-Key") == token &&
      lookup.value(forHTTPHeaderField: "X-RapidAPI-Host") == RapidAPI.host, "Key in header")
check((try? RapidAPI.post("Reel_123", key: "  ")) == nil, "Require RapidAPI key")
for reels in [false, true] {
    let request = try RapidAPI.profile("creator", reels: reels, cursor: "a+b&c", key: token)
    check(request.url?.path == (reels ? "/v1.1/reels" : "/v1.1/posts"), "Direct profile lookup")
    check(request.url?.absoluteString.contains("pagination_token=a%2Bb%26c") == true, "Cursor encoding")
}
check(Input.media("https://evilcdninstagram.com/file.mp4") == nil, "CDN boundary")
check(Input.media("https://cdninstagram.com@evil.test/file.mp4") == nil, "CDN user info")
let data = try Data(contentsOf: URL(fileURLWithPath: "Tests/responses.json"))
let fixtures = try JSONSerialization.jsonObject(with: data) as! [String: [String: Any]]
let reel = try Payload.post(fixtures["reel"]!, code: "Reel_123")
check(reel.slides.count == 1 && reel.slides[0].video && reel.owner == "creator", "Direct video")
check(reel.slides[0].source.absoluteString == "https://video.cdninstagram.com/v.mp4?x=A+B&y=2", "Keep CDN URL intact")
let album = try Payload.post(fixtures["mixed"]!, code: "Album_12")
check(album.slides.map(\.video) == [false,true] && album.slides[1].id == 1, "Album order and types")
for name in ["feed","clips"] {
    let page = try Payload.page(fixtures[name]!)
    check(page.cursor == "next" && page.posts[0].id == "Reel_123", name)
}
let variants: [Payload.Object] = [
    ["url": "https://s.fbcdn.net/low.mp4", "width": 320, "height": 480],
    ["url": "https://s.fbcdn.net/high.mp4", "width": 1080, "height": 1920]
]
let direct = try Payload.post(["data": ["code":"Clip_123", "video_versions":variants] as Payload.Object],
                              code: "Clip_123")
check(direct.slides.first?.source.lastPathComponent == "high.mp4", "Largest direct video variant")
let broken: Payload.Object = ["isVideo":true,"thumbnail":"https://s.fbcdn.net/preview.jpg"]
check((try? Payload.post(broken, code: "Test_1")) == nil, "Do not save thumbnail as video")

var path = TabHistory()
path.back()
check(path.current == 0, "Home stays at root")
path.select(1)
path.select(2)
path.select(3)
path.back()
check(path.current == 2, "Settings returns to Library")
path.back()
check(path.current == 1, "Library returns to Explore")
path.select(2)
path.select(1)
path.back()
check(path.current == 0, "Revisiting a tab avoids navigation loops")
path.select(3)
path.select(0)
path.back()
check(path.current == 0, "Selecting Home resets history")
