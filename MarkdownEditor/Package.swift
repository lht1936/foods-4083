// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MarkdownEditor",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "MarkdownEditor", targets: ["MarkdownEditor"])
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "MarkdownEditor",
            dependencies: [],
            path: "Sources/MarkdownEditor",
            resources: [.copy("Resources")],
            linkerSettings: [
                .linkedFramework("SwiftUI"),
                .linkedFramework("AppKit"),
                .linkedFramework("WebKit"),
                .linkedFramework("PDFKit")
            ]
        )
    ]
)
