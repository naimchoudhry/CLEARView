// clear-implements: viewer-window#5.9
// clear-implements: viewer-window#14.1
// clear-implements: viewer-window#14.2
// clear-implements: viewer-window#14.4
// clear-implements: viewer-window#14.5
// clear-implements: viewer-window#14.6
import Foundation
import MarkdownViewContract
import ProjectFilesContract
import ViewerWindowContract

/// CLEAR's own kinds of folder, chosen by the folder's path and then by its name (5.9). `clear/deltas` is a kind of
/// its own only for what it is for (14.5): its symbol is any `deltas` folder's.
enum ViewerFolderKind {
    case clear, roles, processDeltas, docs, specs, policies, spec, deltas, findings, notes

    private static let byPath: [String: ViewerFolderKind] = [
        "clear": .clear, "clear/roles": .roles, "clear/deltas": .processDeltas, "docs": .docs, "specs": .specs,
        "specs/policies": .policies,
    ]

    /// The kind of the folder at `relativePath` in a CLEAR project, or nil for a folder of no kind of CLEAR's.
    static func of(_ relativePath: String) -> ViewerFolderKind? {
        if let kind = byPath[relativePath] { return kind }
        let names = relativePath.split(separator: "/").map(String.init)
        // A spec: a folder in `specs`, or in `specs/policies`.
        if names.first == "specs" && (names.count == 2 || (names.count == 3 && names[1] == "policies")) {
            return .spec
        }
        switch names.last {
        case "deltas": return .deltas
        case "findings": return .findings
        case let name? where name.lowercased().hasSuffix("notes"): return .notes
        default: return nil
        }
    }

    var symbol: String {
        switch self {
        case .clear: "checkmark.seal"
        case .roles: "person.2"
        case .docs: "book.closed"
        case .specs: "square.stack.3d.up"
        case .policies: "shield"
        case .spec: "list.bullet.clipboard"
        case .processDeltas, .deltas: "triangle"
        case .findings: "text.magnifyingglass"
        case .notes: "note.text"
        }
    }

    /// What the folder is for, as its page says (14.5). The wording is content; each says what the folder holds and
    /// how it changes.
    var purpose: String {
        switch self {
        case .clear:
            "This project is built under CLEAR: each feature is a spec of numbered clauses, every change to a clause "
                + "is recorded in a delta, and independent auditors check the code against the clauses. This folder "
                + "holds the process itself: `rules.md`, which every agent but the auditors follows, each role's "
                + "instructions in `roles`, and the facts and settings they all rely on. Only a person changes it, "
                + "through a process delta in `clear/deltas`."
        case .roles:
            "One file for each role in the process, such as the drafter, who writes the clauses, the builder, who "
                + "writes the code, and the auditors, who write the evidence and review each change. An auditor "
                + "follows only its role file, so that it judges the code by the clauses alone."
        case .processDeltas:
            "The changes to the process itself, one file each: to its rules, its roles and its tools. A person makes "
                + "them, and the process owner approves each one."
        case .docs:
            "Documentation for people. In CLEAR it is derived: it follows the specs and the code, and changes in the "
                + "same change as the feature it describes."
        case .specs:
            "The specs, one folder for each feature. Each holds the feature's numbered clauses in `requirements.md`, "
                + "every change to them in `deltas`, and the auditors' reviews in `findings`. The clauses are the "
                + "source of truth: the code is checked against them. `policies` holds the specs every unit keeps."
        case .policies:
            "Policies: specs that every unit keeps, such as what a rendered page may never do. Each is a folder like "
                + "any other spec's."
        case .spec:
            "A spec: one feature's numbered clauses in `requirements.md`, the source of truth for what its code does, "
                + "with every change to them in `deltas` and the auditors' reviews of those changes in `findings`."
        case .deltas:
            "Every change to this spec's clauses, one file per change: why it was made, which clauses it adds, "
                + "supersedes or retires, and the questions it leaves for the owner. A clause changes only through a "
                + "delta, so these files are the spec's history."
        case .findings:
            "The backward auditor's reviews of changes to this spec, one file per review, never edited afterwards. "
                + "Each flags what a change does that no clause asks for, and asks the owner open questions, which "
                + "the change's delta answers."
        case .notes:
            "Notes kept while the work was done, such as briefs and reports. They aren't clauses, evidence or docs, "
                + "so nothing checks them against the code."
        }
    }
}

/// What a folder is for, on its page: one paragraph for each of CLEAR's kinds of folder, in a CLEAR project only
/// (14.5).
enum ViewerFolderPurpose {
    static func of(_ relativePath: String, isCLEARProject: Bool) -> String? {
        isCLEARProject ? ViewerFolderKind.of(relativePath)?.purpose : nil
    }
}

/// Makes a folder's page: reads each of its files for its summary, and for each folder in it the file its line comes
/// from (14.1, 14.4). `read` gives a file's text, or nil when it can't be read.
enum ViewerFolderPageMaker {
    static func page(of folder: ProjectFolder, isCLEARProject: Bool,
                     read: (ProjectFile) async -> String?) async -> ViewerFolderPage {
        var entries: [ViewerFolderEntry] = []
        for item in folder.items {
            switch item {
            case .file(let file):
                let summary = await read(file).map(ViewerFileSummary.of) ?? ""
                entries.append(ViewerFolderEntry(name: file.name, relativePath: file.relativePath, isFolder: false,
                                                 summary: summary))
            case .folder(let inner):
                let line = await line(of: inner, isCLEARProject: isCLEARProject, read: read)
                entries.append(ViewerFolderEntry(name: inner.name, relativePath: inner.relativePath, isFolder: true,
                                                 summary: line))
            }
        }
        return ViewerFolderPage(relativePath: folder.relativePath,
                                purpose: ViewerFolderPurpose.of(folder.relativePath, isCLEARProject: isCLEARProject),
                                entries: entries)
    }

    /// A folder's line on the page of the folder holding it: a spec's `requirements.md` summary, in a CLEAR project;
    /// else its README's summary; else, in a CLEAR project, the first sentence of what it is for; else what it holds.
    /// A summary that is empty, or whose file can't be read, gives way to the next.
    static func line(of folder: ProjectFolder, isCLEARProject: Bool,
                     read: (ProjectFile) async -> String?) async -> String {
        let files = folder.items.compactMap { item in
            if case .file(let file) = item { file } else { nil }
        }
        if isCLEARProject, ViewerFolderKind.of(folder.relativePath) == .spec,
           let requirements = files.first(where: { $0.name == "requirements.md" }),
           let summary = await read(requirements).map(ViewerFileSummary.of), !summary.isEmpty {
            return summary
        }
        if let readme = files.first(where: { ["readme.md", "readme.markdown"].contains($0.name.lowercased()) }),
           let summary = await read(readme).map(ViewerFileSummary.of), !summary.isEmpty {
            return summary
        }
        if let purpose = ViewerFolderPurpose.of(folder.relativePath, isCLEARProject: isCLEARProject) {
            return ViewerFileSummary.firstSentence(ofInline: purpose)
        }
        return counted(files: files.count, folders: folder.items.count - files.count)
    }

    /// "1 file", "3 folders", "2 files and 1 folder".
    static func counted(files: Int, folders: Int) -> String {
        let parts = [(files, "file"), (folders, "folder")].filter { $0.0 > 0 }.map { count, noun in
            "\(count) \(noun)\(count == 1 ? "" : "s")"
        }
        return parts.joined(separator: " and ")
    }
}

/// A folder's page as a Markdown document, shown as any document is: placed in the folder, so that its links resolve
/// from there (14.2).
enum ViewerFolderPageMarkdown {
    static let documentName = "folder-page"

    static func document(for page: ViewerFolderPage) -> MarkdownDocument {
        var text = "# " + ViewerMarkdownEscaping.plain(page.relativePath) + "\n"
        if let purpose = page.purpose {
            text += "\n" + ViewerMarkdownEscaping.keepingCodeSpans(purpose) + "\n"
        }
        let files = page.entries.filter { !$0.isFolder }
        let folders = page.entries.filter(\.isFolder)
        if !files.isEmpty {
            text += "\n## Files\n\n" + files.map(item).joined()
        }
        if !folders.isEmpty {
            text += "\n## Folders\n\n" + folders.map(item).joined()
        }
        return MarkdownDocument(text: text, relativePath: page.relativePath + "/" + documentName)
    }

    /// A list item: the entry's name as a link, then, under it, its line.
    private static func item(_ entry: ViewerFolderEntry) -> String {
        let name = entry.isFolder ? entry.name + "/" : entry.name
        let address = "./" + percentEncoded(entry.name) + (entry.isFolder ? "/" : "")
        var item = "- [" + ViewerMarkdownEscaping.plain(name) + "](" + address + ")"
        if !entry.summary.isEmpty {
            item += "\\\n  " + ViewerMarkdownEscaping.keepingCodeSpans(entry.summary)
        }
        return item + "\n"
    }

    /// Every character but ASCII letters, digits, `-`, `.`, `_` and `~` percent-encoded, so that no name can end the
    /// address or be read as a scheme (markdown-view#4.1).
    private static func percentEncoded(_ name: String) -> String {
        let unreserved = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        return name.addingPercentEncoding(withAllowedCharacters: unreserved) ?? name
    }
}

/// Writes text into the page's Markdown so that it shows as written.
enum ViewerMarkdownEscaping {
    /// The characters that could start Markdown inside a line.
    private static let special: Set<Character> = ["\\", "`", "*", "_", "[", "]", "<", ">", "&", "~", "|", "#"]

    /// Plain text: a backslash before each special character, and before the `:` of each `http://` and `https://` and
    /// the `.` of each `www.`, which the renderer would otherwise make a link of.
    static func plain(_ text: String) -> String {
        var escaped = ""
        for character in text {
            if special.contains(character) { escaped.append("\\") }
            escaped.append(character)
        }
        return escaped
            .replacingOccurrences(of: "http://", with: "http\\://")
            .replacingOccurrences(of: "https://", with: "https\\://")
            .replacingOccurrences(of: "www.", with: "www\\.")
    }

    /// Text whose code spans are written as in Markdown, and a backtick outside them with a backslash before it (14.6):
    /// the code spans and escaped backticks stay as they are, and the rest is escaped as plain text. A run of
    /// backticks with no run of the same length after it is plain text. The text is placed at the start of a line, so
    /// a character there that would start a list or a heading is escaped too.
    static func keepingCodeSpans(_ text: String) -> String {
        let characters = Array(text)
        var escaped = ""
        var plainRun = ""
        var index = 0
        while index < characters.count {
            if characters[index] == "\\", index + 1 < characters.count, characters[index + 1] == "`" {
                escaped += plain(plainRun) + "\\`"
                plainRun = ""
                index += 2
                continue
            }
            guard characters[index] == "`" else {
                plainRun.append(characters[index])
                index += 1
                continue
            }
            let fenceLength = backtickRun(characters, at: index)
            if let close = closingRun(characters, length: fenceLength, after: index + fenceLength) {
                escaped += plain(plainRun) + String(characters[index..<(close + fenceLength)])
                plainRun = ""
                index = close + fenceLength
            } else {
                plainRun += String(repeating: "`", count: fenceLength)
                index += fenceLength
            }
        }
        escaped += plain(plainRun)
        return escapingLineStart(escaped)
    }

    private static func backtickRun(_ characters: [Character], at index: Int) -> Int {
        var end = index
        while end < characters.count, characters[end] == "`" { end += 1 }
        return end - index
    }

    /// Where the next run of exactly `length` backticks starts, from `start` on.
    private static func closingRun(_ characters: [Character], length: Int, after start: Int) -> Int? {
        var index = start
        while index < characters.count {
            if characters[index] == "`" {
                let run = backtickRun(characters, at: index)
                if run == length { return index }
                index += run
            } else {
                index += 1
            }
        }
        return nil
    }

    /// A `-`, `+` or `=` at the start, or the `.` or `)` after digits there, would start a list or a heading.
    private static func escapingLineStart(_ text: String) -> String {
        guard let first = text.first else { return text }
        if "-+=".contains(first) { return "\\" + text }
        let digits = text.prefix { $0.isASCII && $0.isNumber }
        if !digits.isEmpty, let after = text.dropFirst(digits.count).first, after == "." || after == ")" {
            return digits + "\\" + text.dropFirst(digits.count)
        }
        return text
    }
}
