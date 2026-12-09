// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Lumus",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "LumusCore"),
        .executableTarget(name: "Lumus", dependencies: ["LumusCore"]),
        .executableTarget(name: "LumusAgent", dependencies: ["LumusCore"]),
        .executableTarget(name: "LumusMenu", dependencies: ["LumusCore"]),
        .executableTarget(name: "lumusctl", dependencies: ["LumusCore"]),
        .testTarget(name: "LumusCoreTests", dependencies: ["LumusCore"]),
    ],
    swiftLanguageModes: [.v6],
)
