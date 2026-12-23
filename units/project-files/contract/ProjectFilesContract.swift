// clear-contract: project-files
import Foundation

// What a folder or file opened in CLEARView holds: its Markdown files, in the order the sidebar lists them, and the
// project's name (project-files). Values only; the scanner and reader in `src/` produce them.

/// Whether a tree came from a folder or from one Markdown file (project-files#3.1, #3.2).
nonisolated public enum ProjectKind: Hashable, Sendable {
    case folder
    case singleFile
}

/// A listed file: a Markdown file, or any file of the CLEAR folder (project-files#2.13).
nonisolated public struct ProjectFile: Hashable, Sendable, Identifiable {
    /// The name as the file system spells it, such as `requirements.md` (project-files#2.7).
    public let name: String
    /// The path from the tree's root, with `/` between names, such as `specs/a/requirements.md` (project-files#2.7).
    public let relativePath: String
    /// The tree's root URL, as given, with `relativePath` appended (project-files#2.7).
    public let url: URL

    public var id: String { relativePath }

    public init(name: String, relativePath: String, url: URL) {
        self.name = name
        self.relativePath = relativePath
        self.url = url
    }
}

/// A listed folder and what it holds, files first, then folders (project-files#2.15).
nonisolated public struct ProjectFolder: Hashable, Sendable, Identifiable {
    public let name: String
    /// The path from the tree's root, with `/` between names, such as `specs/a`.
    public let relativePath: String
    public let items: [ProjectItem]

    public var id: String { relativePath }

    public init(name: String, relativePath: String, items: [ProjectItem]) {
        self.name = name
        self.relativePath = relativePath
        self.items = items
    }
}

/// One row of the tree.
nonisolated public enum ProjectItem: Hashable, Sendable, Identifiable {
    case file(ProjectFile)
    case folder(ProjectFolder)

    public var id: String {
        switch self {
        case .file(let file): file.relativePath
        case .folder(let folder): folder.relativePath
        }
    }
}

/// What a scan found.
nonisolated public struct ProjectTree: Hashable, Sendable {
    public let kind: ProjectKind
    /// The scanned folder's URL, as given; for a single file, the URL of the folder holding it (project-files#3.2).
    public let root: URL
    /// The project's name (project-files, Requirement 4).
    public let name: String
    /// The top level, in list order (project-files#2.15).
    public let items: [ProjectItem]
    /// The first Markdown file in list order, if any (project-files#2.16).
    public let firstFile: ProjectFile?

    public init(kind: ProjectKind, root: URL, name: String, items: [ProjectItem], firstFile: ProjectFile?) {
        self.kind = kind
        self.root = root
        self.name = name
        self.items = items
        self.firstFile = firstFile
    }
}

nonisolated public enum ProjectFilesError: Error, Hashable, Sendable {
    /// Nothing exists at the URL (project-files#3.4, #5.3).
    case notFound
    /// It exists but can't be read (project-files#3.4, #5.3).
    case unreadable
    /// A file that isn't a Markdown file was given to scan (project-files#3.3).
    case notMarkdown
    /// The scanning task was cancelled (project-files#2.11).
    case cancelled
}

/// Scans what the user opened. Scanning runs off the main actor.
nonisolated public protocol ProjectScanning: Sendable {
    /// A folder gives a folder tree (project-files, Requirements 2–4); a Markdown file gives a single-file tree
    /// (project-files#3.2, #4.3).
    func scan(_ url: URL) async throws(ProjectFilesError) -> ProjectTree
}

/// Reads a Markdown file's text as it is on disk now (project-files, Requirement 5). Reading runs off the main actor.
nonisolated public protocol ProjectFileReading: Sendable {
    func read(_ url: URL) async throws(ProjectFilesError) -> String
}

/// Tells when a file changes on disk (project-files, Requirement 6). Watching runs off the main actor.
nonisolated public protocol ProjectFileWatching: Sendable {
    /// One element for each change to the file at `url` made after this returns, until the task iterating it is
    /// cancelled, which ends it (project-files#6.1–#6.3). It watches the path: a file moved into its place is
    /// watched from then on.
    func changes(of url: URL) -> AsyncStream<Void>
}

/// Where a match may sit among the words around it (project-files#8.3).
nonisolated public enum ProjectSearchMode: String, CaseIterable, Hashable, Sendable {
    case contains
    case startsWith
    case wholeWord
    case endsWith
}

/// What to search the files for, and how to match it (project-files, Requirement 8).
nonisolated public struct ProjectSearchQuery: Hashable, Sendable {
    public var text: String
    /// Off: letter case is ignored (project-files#8.2).
    public var matchCase: Bool
    /// On: `text` is an ICU regular expression (project-files#8.4); off: it is matched as written (#8.2).
    public var usesRegularExpression: Bool
    public var mode: ProjectSearchMode

    public init(text: String, matchCase: Bool = false, usesRegularExpression: Bool = false,
                mode: ProjectSearchMode = .contains) {
        self.text = text
        self.matchCase = matchCase
        self.usesRegularExpression = usesRegularExpression
        self.mode = mode
    }
}

/// A line of a file that holds at least one match (project-files#8.1).
nonisolated public struct ProjectSearchLine: Hashable, Sendable {
    /// The line's number in its file, counting from 1.
    public let number: Int
    /// The line's text, without its line break.
    public let text: String
    /// Each match in `text`, in order, as a range of UTF-16 offsets into it.
    public let matches: [Range<Int>]

    public init(number: Int, text: String, matches: [Range<Int>]) {
        self.number = number
        self.text = text
        self.matches = matches
    }
}

/// A file that holds at least one match, and its lines that do (project-files#8.1).
nonisolated public struct ProjectSearchFileResult: Hashable, Sendable, Identifiable {
    public let file: ProjectFile
    /// In order, each holding at least one match.
    public let lines: [ProjectSearchLine]

    public var id: String { file.relativePath }

    public init(file: ProjectFile, lines: [ProjectSearchLine]) {
        self.file = file
        self.lines = lines
    }
}

nonisolated public enum ProjectSearchError: Error, Hashable, Sendable {
    /// Regular Expression is on and the text isn't a valid ICU regular expression (project-files#8.4).
    case invalidPattern
    /// The searching task was cancelled (project-files#8.8), also while a line was being matched (#8.11).
    case cancelled
    /// Regular Expression is on and matching one line went on for 5 seconds without finishing, so the search was
    /// stopped (project-files#8.10).
    case tooSlow
}

/// Searches the text of files (project-files, Requirement 8). Searching runs off the main actor.
nonisolated public protocol ProjectSearching: Sendable {
    /// Reads each file now, as the reader does, and returns the files with matches in the order given.
    func search(_ query: ProjectSearchQuery, in files: [ProjectFile]) async throws(ProjectSearchError)
        -> [ProjectSearchFileResult]
}

/// The entry point the evidence and `app/` call: `public enum ProjectFilesUnit: ProjectFilesEntryPoint` in `src/`.
public protocol ProjectFilesEntryPoint {
    static func makeScanner() -> any ProjectScanning
    static func makeReader() -> any ProjectFileReading
    static func makeWatcher() -> any ProjectFileWatching
    /// Searches files' text (project-files, Requirement 8).
    static func makeSearcher() -> any ProjectSearching
    /// Whether a file name is a Markdown file's name (project-files#1.1).
    static func isMarkdownFileName(_ name: String) -> Bool
}
