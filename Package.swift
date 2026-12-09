// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Wallflow",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "WallflowCore"),
        .executableTarget(name: "Wallflow", dependencies: ["WallflowCore"]),
        .executableTarget(name: "WallflowAgent", dependencies: ["WallflowCore"]),
        .executableTarget(name: "wallflowctl", dependencies: ["WallflowCore"]),
        .testTarget(name: "WallflowCoreTests", dependencies: ["WallflowCore"]),
    ],
    swiftLanguageModes: [.v6],
)
