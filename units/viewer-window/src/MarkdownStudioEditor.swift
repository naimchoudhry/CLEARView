// clear-implements: viewer-window#8.2
// clear-implements: viewer-window#8.3
// clear-implements: viewer-window#8.4
// clear-implements: viewer-window#8.6
// clear-implements: viewer-window#8.7
import AppKit
import ViewerWindowContract

/// Markdown Studio, wherever macOS knows it's installed, found by its bundle identifier.
final class MarkdownStudioEditor: ViewerFileEditing {
    /// Markdown Studio 2.0's bundle identifier, still a placeholder.
    static let bundleIdentifier = "com.example.MarkdownStudio"

    var isAvailable: Bool {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: Self.bundleIdentifier) != nil
    }

    /// macOS hands the files to Markdown Studio in one request, as Finder does when several files are opened with an
    /// app, and with them access to each file from Markdown Studio's own sandbox.
    func edit(_ urls: [URL]) async throws {
        guard let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: Self.bundleIdentifier) else {
            throw MarkdownStudioNotInstalled()
        }
        _ = try await NSWorkspace.shared.open(urls, withApplicationAt: app,
                                              configuration: NSWorkspace.OpenConfiguration())
    }
}

/// Markdown Studio was installed when the button or menu item was shown, and isn't now.
nonisolated struct MarkdownStudioNotInstalled: LocalizedError {
    var errorDescription: String? { "Markdown Studio isn't installed." }
}
