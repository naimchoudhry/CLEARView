// clear-implements: viewer-window#15.9
import AppKit
import ViewerWindowContract

/// Xcode, wherever macOS knows it's installed, found by its bundle identifier: it opens evidence files (15.9).
final class XcodeEditor: ViewerFileEditing {
    static let bundleIdentifier = "com.apple.dt.Xcode"

    var isAvailable: Bool {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: Self.bundleIdentifier) != nil
    }

    /// macOS hands the files to Xcode in one request, as Finder does when a file is opened with an app.
    func edit(_ urls: [URL]) async throws {
        guard let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: Self.bundleIdentifier) else {
            throw XcodeNotInstalled()
        }
        _ = try await NSWorkspace.shared.open(urls, withApplicationAt: app,
                                              configuration: NSWorkspace.OpenConfiguration())
    }
}

/// Xcode was installed when the button was shown, and isn't now.
nonisolated struct XcodeNotInstalled: LocalizedError {
    var errorDescription: String? { "Xcode isn't installed." }
}
