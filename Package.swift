// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "InstaGrab",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "GrabCore", targets: ["GrabCore"]),
        .library(name: "InstaGrabApp", targets: ["InstaGrabApp"]),
        .library(name: "InstaGrabShare", targets: ["InstaGrabShare"])
    ],
    targets: [
        .target(name: "GrabCore"),
        .target(name: "InstaGrabApp", dependencies: ["GrabCore"]),
        .target(name: "InstaGrabShare", dependencies: ["GrabCore"])
    ],
    swiftLanguageModes: [.v5]
)
