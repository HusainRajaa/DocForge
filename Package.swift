// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DocForge",
    defaultLocalization: "en",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "DocForge",
            targets: ["DocForge"]
        ),
        .library(
            name: "DocForgeKit",
            targets: ["DocForgeKit"]
        ),
        .executable(
            name: "DocForgeTestRunner",
            targets: ["DocForgeTestRunner"]
        )
    ],
    dependencies: [],
    targets: [
        .target(
            name: "DocForgeKit",
            dependencies: [],
            path: "Sources/DocForgeKit"
        ),
        .executableTarget(
            name: "DocForge",
            dependencies: ["DocForgeKit"],
            path: "Sources/DocForgeApp"
        ),
        .executableTarget(
            name: "DocForgeTestRunner",
            dependencies: ["DocForgeKit"],
            path: "Tests/DocForgeTestRunner"
        )
    ]
)
