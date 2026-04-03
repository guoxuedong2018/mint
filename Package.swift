// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MenuBarAssistant",
    platforms: [
        .macOS(.v13)
    ],
    dependencies: [
        .package(url: "https://github.com/gonzalezreal/swift-markdown-ui", from: "2.4.1")
    ],
    targets: [
        .executableTarget(
            name: "MenuBarAssistant",
            dependencies: [
                .product(name: "MarkdownUI", package: "swift-markdown-ui")
            ],
            path: "MenuBarAssistant",
            exclude: ["Info.plist", "MenuBarAssistant.entitlements"],
            resources: [
                .process("Resources/Assets.xcassets")
            ]
        )
    ]
)
