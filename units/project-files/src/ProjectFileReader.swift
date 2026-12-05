// clear-implements: project-files#5.1
// clear-implements: project-files#5.2
// clear-implements: project-files#5.3
// clear-implements: project-files#7.1
import Foundation
import ProjectFilesContract

/// Reads a Markdown file's text as it is on disk at that moment.
nonisolated struct ProjectFileReader: ProjectFileReading {
    func read(_ url: URL) async throws(ProjectFilesError) -> String {
        try await Self.readOffTheMainActor(url)
    }

    @concurrent private static func readOffTheMainActor(_ url: URL) async throws(ProjectFilesError) -> String {
        do {
            return FileText.decode(try Data(contentsOf: url))
        } catch {
            throw FileText.reason(for: error, at: url)
        }
    }
}

nonisolated enum FileText {
    /// UTF-8, with each maximal invalid sequence made one U+FFFD, and without a leading byte-order mark.
    static func decode(_ data: Data) -> String {
        var text = String(decoding: data, as: UTF8.self)
        if text.unicodeScalars.first == "\u{FEFF}" {
            text.unicodeScalars.removeFirst()
        }
        return text
    }

    static func reason(for error: any Error, at url: URL) -> ProjectFilesError {
        if let code = (error as? CocoaError)?.code, code == .fileReadNoSuchFile || code == .fileNoSuchFile {
            return .notFound
        }
        return FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) ? .unreadable : .notFound
    }
}
