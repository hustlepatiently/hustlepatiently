// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "LocationWorkTracker",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "LocationWorkTracker", targets: ["LocationWorkTracker"])
    ],
    targets: [
        .target(
            name: "LocationWorkTracker",
            path: "LocationWorkTracker",
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "LocationWorkTrackerTests",
            dependencies: ["LocationWorkTracker"],
            path: "LocationWorkTrackerTests"
        )
    ]
)
