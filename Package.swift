// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "KidsArt",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(name: "KidsArtCore", targets: ["KidsArtCore"]),
        .library(name: "CanvasEngine", targets: ["CanvasEngine"]),
        .library(name: "AudioEngine", targets: ["AudioEngine"]),
        .library(name: "KidsArtUI", targets: ["KidsArtUI"]),
        .executable(name: "KidsArtApp", targets: ["KidsArtApp"])
    ],
    targets: [
        .target(
            name: "KidsArtCore",
            path: "Packages/KidsArtCore/Sources"
        ),
        .target(
            name: "CanvasEngine",
            dependencies: ["KidsArtCore"],
            path: "Packages/CanvasEngine/Sources",
            resources: [
                .copy("Shaders")
            ]
        ),
        .target(
            name: "AudioEngine",
            dependencies: ["KidsArtCore"],
            path: "Packages/AudioEngine/Sources"
        ),
        .target(
            name: "KidsArtUI",
            dependencies: ["KidsArtCore", "CanvasEngine", "AudioEngine"],
            path: "Packages/KidsArtUI/Sources"
        ),
        .executableTarget(
            name: "KidsArtApp",
            dependencies: ["KidsArtCore", "CanvasEngine", "AudioEngine", "KidsArtUI"],
            path: "App"
        ),
        .testTarget(
            name: "KidsArtCoreTests",
            dependencies: ["KidsArtCore"],
            path: "Tests/KidsArtCoreTests"
        ),
        .testTarget(
            name: "CanvasEngineTests",
            dependencies: ["KidsArtCore", "CanvasEngine"],
            path: "Tests/CanvasEngineTests"
        ),
        .testTarget(
            name: "AudioEngineTests",
            dependencies: ["KidsArtCore", "AudioEngine"],
            path: "Tests/AudioEngineTests"
        )
    ]
)
