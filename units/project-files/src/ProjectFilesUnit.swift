// clear-implements: project-files#1.1
import Foundation
import ProjectFilesContract

/// The project-files unit: scans what the user opens, reads its files, watches them for changes and searches them.
/// The makers only hand out the scanner, reader, watcher and searcher; the clauses those implement are tagged in their
/// own files.
public enum ProjectFilesUnit: ProjectFilesEntryPoint {
    public static func makeScanner() -> any ProjectScanning {
        ProjectScanner()
    }

    public static func makeReader() -> any ProjectFileReading {
        ProjectFileReader()
    }

    public static func makeWatcher() -> any ProjectFileWatching {
        ProjectFileWatcher()
    }

    public static func makeSearcher() -> any ProjectSearching {
        ProjectSearcher()
    }

    public static func isMarkdownFileName(_ name: String) -> Bool {
        MarkdownFileName.matches(name)
    }
}

/// `.md` or `.markdown` in any letter case, after at least one other character.
nonisolated enum MarkdownFileName {
    static func matches(_ name: String) -> Bool {
        [".md", ".markdown"].contains { ext in
            name.count > ext.count && name.suffix(ext.count).lowercased() == ext
        }
    }
}
