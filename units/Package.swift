// swift-tools-version: 6.2
// The units of CLEARView, one folder per feature (see clear/rules.md). Each unit has a contract target, one
// implementation target and an audit (evidence) target. Implementations import other units' contracts only; the app
// (app/) wires implementations together.
import PackageDescription

let settings: [SwiftSetting] = [
    .defaultIsolation(MainActor.self),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
]

let package = Package(
    name: "CLEARViewUnits",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "CLEARViewUnits", targets: ["ProjectFiles", "Evidence", "MarkdownView", "ViewerWindow", "ViewOptions", "Help"]),
    ],
    dependencies: [
        .package(path: "../vendor"),
    ],
    targets: [
    .target(name: "ProjectFilesContract", dependencies: [], path: "project-files/contract", swiftSettings: settings),
    .target(name: "ProjectFiles", dependencies: ["ProjectFilesContract"], path: "project-files/src", swiftSettings: settings),
    .testTarget(name: "ProjectFilesAudit", dependencies: ["ProjectFilesContract", "ProjectFiles"], path: "project-files/tests/audit", swiftSettings: settings),
    .target(name: "EvidenceContract", dependencies: [], path: "evidence/contract", swiftSettings: settings),
    .target(name: "Evidence", dependencies: ["EvidenceContract"], path: "evidence/src", swiftSettings: settings),
    .testTarget(name: "EvidenceAudit", dependencies: ["EvidenceContract", "Evidence"], path: "evidence/tests/audit", swiftSettings: settings),
    .target(name: "MarkdownViewContract", dependencies: [], path: "markdown-view/contract", swiftSettings: settings),
    .target(name: "MarkdownView", dependencies: ["MarkdownViewContract", .product(name: "MarkdownStudioScripts", package: "vendor")], path: "markdown-view/src", resources: [.process("Resources")], swiftSettings: settings),
    .testTarget(name: "MarkdownViewAudit", dependencies: ["MarkdownViewContract", "MarkdownView"], path: "markdown-view/tests/audit", swiftSettings: settings),
    .target(name: "ViewerWindowContract", dependencies: ["EvidenceContract", "MarkdownViewContract", "ProjectFilesContract"], path: "viewer-window/contract", swiftSettings: settings),
    .target(name: "ViewerWindow", dependencies: ["ViewerWindowContract", "EvidenceContract", "MarkdownViewContract", "ProjectFilesContract"], path: "viewer-window/src", swiftSettings: settings),
    .testTarget(name: "ViewerWindowAudit", dependencies: ["ViewerWindowContract", "ViewerWindow", "EvidenceContract", "MarkdownViewContract", "ProjectFilesContract"], path: "viewer-window/tests/audit", swiftSettings: settings),
    .target(name: "ViewOptionsContract", dependencies: [], path: "view-options/contract", swiftSettings: settings),
    .target(name: "ViewOptions", dependencies: ["ViewOptionsContract"], path: "view-options/src", swiftSettings: settings),
    .testTarget(name: "ViewOptionsAudit", dependencies: ["ViewOptionsContract", "ViewOptions"], path: "view-options/tests/audit", swiftSettings: settings),
    .target(name: "HelpContract", dependencies: [], path: "help/contract", swiftSettings: settings),
    .target(name: "Help", dependencies: ["HelpContract"], path: "help/src", swiftSettings: settings),
    .testTarget(name: "HelpAudit", dependencies: ["HelpContract", "Help"], path: "help/tests/audit", swiftSettings: settings),
    ]
)
