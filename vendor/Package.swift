// swift-tools-version: 6.2
// Third-party code copied in unmodified (see clear/dependencies.yaml). Nobody edits these files in place.
import PackageDescription

let package = Package(
    name: "vendor",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "MarkdownStudioScripts", targets: ["MarkdownStudioScripts"]),
    ],
    targets: [
        .target(name: "MarkdownStudioScripts", path: "MarkdownStudioScripts", resources: [.copy("Resources")]),
    ]
)
