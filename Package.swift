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
        )
    ],
    targets: [
        .target(
            name: "ElasticMotionCore",
            path: "Sources/ElasticMotionCore"
        ),
        .target(
            name: "ElasticMotion",
            dependencies: ["ElasticMotionCore"],
            path: "Sources/ElasticMotion"
        ),
        .testTarget(
            name: "ElasticMotionTests",
            dependencies: ["ElasticMotionCore"],
            path: "Tests/ElasticMotionTests"
        )
    ]
)
