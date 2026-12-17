// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "KidsArt",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(name: "KidsArtCore", targets: ["KidsArtCore"]),
        .library(name: "ProceduralBrushes", targets: ["ProceduralBrushes"]),
        .library(name: "StampKit", targets: ["StampKit"]),
        .library(name: "CanvasEngine", targets: ["CanvasEngine"]),
        .library(name: "StudioTimeline", targets: ["StudioTimeline"]),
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
            name: "ProceduralBrushes",
            dependencies: ["KidsArtCore"],
            path: "Packages/ProceduralBrushes/Sources"
        ),
        .target(
            name: "StampKit",
            dependencies: ["KidsArtCore"],
            path: "Packages/StampKit/Sources"
        ),
        .target(
            name: "CanvasEngine",
            dependencies: ["KidsArtCore", "ProceduralBrushes", "StampKit"],
            path: "Packages/CanvasEngine/Sources",
            resources: [
                .copy("Shaders")
            ]
        ),
        .target(
            name: "StudioTimeline",
            dependencies: ["KidsArtCore", "ProceduralBrushes", "StampKit"],
            path: "Packages/StudioTimeline/Sources"
        ),
        .target(
            name: "AudioEngine",
            dependencies: ["KidsArtCore"],
            path: "Packages/AudioEngine/Sources"
        ),
        .target(
            name: "KidsArtUI",
            dependencies: [
                "KidsArtCore",
                "ProceduralBrushes",
                "StampKit",
                "CanvasEngine",
                "StudioTimeline",
                "AudioEngine"
            ],
            path: "Packages/KidsArtUI/Sources"
        ),
        .executableTarget(
            name: "KidsArtApp",
            dependencies: [
                "KidsArtCore",
                "ProceduralBrushes",
                "StampKit",
                "CanvasEngine",
                "StudioTimeline",
                "AudioEngine",
                "KidsArtUI"
            ],
            path: "App"
        ),
        .testTarget(
            name: "KidsArtCoreTests",
            dependencies: ["KidsArtCore"],
            path: "Tests/KidsArtCoreTests"
        ),
        .testTarget(
            name: "ProceduralBrushesTests",
            dependencies: ["KidsArtCore", "ProceduralBrushes"],
            path: "Tests/ProceduralBrushesTests"
        ),
        .testTarget(
            name: "StampKitTests",
            dependencies: ["KidsArtCore", "StampKit"],
            path: "Tests/StampKitTests"
        ),
        .testTarget(
            name: "CanvasEngineTests",
            dependencies: ["KidsArtCore", "ProceduralBrushes", "StampKit", "CanvasEngine"],
            path: "Tests/CanvasEngineTests"
        ),
        .testTarget(
            name: "StudioTimelineTests",
            dependencies: ["KidsArtCore", "ProceduralBrushes", "StampKit", "StudioTimeline"],
            path: "Tests/StudioTimelineTests"
        ),
        .testTarget(
            name: "AudioEngineTests",
            dependencies: ["KidsArtCore", "AudioEngine"],
            path: "Tests/AudioEngineTests"
        )
    ]
)
