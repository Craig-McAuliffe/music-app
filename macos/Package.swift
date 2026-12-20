// swift-tools-version:5.10
// macOS app. Apple frameworks only (SwiftUI, AVFoundation, MediaPlayer):
// no package dependencies, so building downloads nothing.
import PackageDescription

let package = Package(
    name: "Player",
    platforms: [.macOS(.v14)],
    targets: [
        // Mirrors the Kotlin `core` module used by Android, type for type.
        .target(name: "PlayerCore"),
        .executableTarget(name: "Player", dependencies: ["PlayerCore"]),
        .testTarget(name: "PlayerCoreTests", dependencies: ["PlayerCore"]),
    ]
)
