// clear-implements: project-files#1.1
import Foundation
import ProjectFilesContract

/// The project-files unit: scans what the user opens and reads its files.
public enum ProjectFilesUnit: ProjectFilesEntryPoint {
    public static func makeScanner() -> any ProjectScanning {
        ProjectScanner()
    }

    public static func makeReader() -> any ProjectFileReading {
        ProjectFileReader()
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
