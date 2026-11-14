// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "LLMContextBuilder",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        .executableTarget(
            name: "LLMContextBuilder",
            path: "Sources/LLMContextBuilder"
        ),
        .testTarget(
            name: "LLMContextBuilderTests",
            dependencies: ["LLMContextBuilder"],
            path: "Tests/LLMContextBuilderTests"
        ),
    ]
)
