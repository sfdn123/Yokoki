// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Yokoki",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "Yokoki",
            path: "Yokoki",
            resources: [
                .process("Resources/Assets.xcassets")
            ]
        )
    ]
)
