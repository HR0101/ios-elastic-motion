// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "ElasticMotion",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "ElasticMotion",
            targets: ["ElasticMotion"]
        ),
        .library(
            name: "ElasticMotionCore",
            targets: ["ElasticMotionCore"]
        ),
        .library(
            name: "ElasticMotionFoundation",
            targets: ["ElasticMotionFoundation"]
        ),
        .library(
            name: "ElasticUI",
            targets: ["ElasticUI"]
        ),
        .library(
            name: "ElasticMotionFX",
            targets: ["ElasticMotionFX"]
        ),
        .library(
            name: "ElasticTextFlow",
            targets: ["ElasticTextFlow"]
        )
    ],
    targets: [
        .target(
            name: "ElasticMotionCore",
            path: "Sources/ElasticMotionCore"
        ),
        .target(
            name: "ElasticMotionFoundation",
            dependencies: ["ElasticMotionCore"],
            path: "Sources/ElasticMotionFoundation",
            resources: [
                .process("Resources/PrivacyInfo.xcprivacy")
            ]
        ),
        .target(
            name: "ElasticUI",
            dependencies: ["ElasticMotionCore", "ElasticMotionFoundation"],
            path: "Sources/ElasticUI"
        ),
        .target(
            name: "ElasticMotionFX",
            dependencies: ["ElasticMotionCore", "ElasticMotionFoundation", "ElasticUI"],
            path: "Sources/ElasticMotionFX",
            resources: [
                .process("Shaders/ElasticShaders.metal")
            ]
        ),
        .target(
            name: "ElasticTextFlow",
            dependencies: ["ElasticMotionCore", "ElasticMotionFoundation", "ElasticUI"],
            path: "Sources/ElasticTextFlow"
        ),
        .target(
            name: "ElasticMotion",
            dependencies: [
                "ElasticMotionCore",
                "ElasticMotionFoundation",
                "ElasticUI",
                "ElasticMotionFX",
                "ElasticTextFlow"
            ],
            path: "Sources/ElasticMotion"
        ),
        .testTarget(
            name: "ElasticMotionTests",
            dependencies: ["ElasticMotionCore"],
            path: "Tests/ElasticMotionTests"
        ),
        .testTarget(
            name: "ElasticTextFlowTests",
            dependencies: ["ElasticTextFlow"],
            path: "Tests/ElasticTextFlowTests"
        )
    ]
)
