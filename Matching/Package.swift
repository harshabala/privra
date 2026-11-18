// swift-tools-version: 6.0
// Local matcher only. No network. The app target cannot compile on Command
// Line Tools because SwiftData macros are missing, so this package stands
// alone until Xcode can build Privra.

import PackageDescription

let package = Package(
    name: "PrivraMatching",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "PrivraMatching", targets: ["PrivraMatching"])
    ],
    targets: [
        .target(name: "PrivraMatching"),
        .testTarget(name: "PrivraMatchingTests", dependencies: ["PrivraMatching"])
    ]
)
