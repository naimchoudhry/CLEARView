import Foundation
import ViewerWindowContract
import MarkdownViewContract
import ProjectFilesContract

/// What the window should say, written from the clauses' texts.
nonisolated enum ViewerOracle {
    static let noFolderOpen = ViewerMessage(title: "No Folder Open", text: "Choose a folder or a Markdown file to view.",
                                            offersOpenButton: true)
    static let noFileSelected = ViewerMessage(title: "No File Selected", text: "Select a file in the sidebar.",
                                              offersOpenButton: false)

    static func noMarkdownFiles(folderName: String) -> ViewerMessage {
        ViewerMessage(title: "No Markdown Files", text: "\(folderName) has no .md or .markdown files.", offersOpenButton: true)
    }

    static func opening(_ url: URL) -> ViewerMessage {
        ViewerMessage(title: "Opening “\(url.lastPathComponent)”…", text: "", offersOpenButton: false)
    }

    static func cantOpen(_ url: URL, _ error: ProjectFilesError) -> ViewerMessage {
        let text: String
        switch error {
        case .unreadable: text = "CLEARView doesn't have permission to read it."
        case .notFound: text = "It no longer exists."
        case .notMarkdown: text = "It isn't a folder or a Markdown file."
        case .cancelled: text = "Opening it was cancelled."
        }
        return ViewerMessage(title: "Can't Open “\(url.lastPathComponent)”", text: text, offersOpenButton: true)
    }

    static func cantReadNotFound(_ name: String) -> ViewerMessage {
        ViewerMessage(title: "Can't Read “\(name)”", text: "It may have been moved or deleted since the folder was opened.",
                      offersOpenButton: false)
    }

    static func cantReadUnreadable(_ name: String) -> ViewerMessage {
        ViewerMessage(title: "Can't Read “\(name)”", text: "CLEARView doesn't have permission to read it.",
                      offersOpenButton: false)
    }

    /// 5.2 as a plain set: closing a folder removes only that folder; opening adds only that folder.
    static func setFolder(_ set: Set<String>, _ path: String, expanded: Bool) -> Set<String> {
        var copy = set
        if expanded { copy.insert(path) } else { copy.remove(path) }
        return copy
    }
}

/// Random trees for the property tests.
nonisolated enum TreeGenerator {
    /// 1 to 8 distinct file paths, up to three folders deep, from a small alphabet so that folders are shared. Folder
    /// names never end in `.md`, so no name is both a file and a folder.
    static func randomFiles(_ rng: inout SplitMix64) -> [String] {
        let folderNames = ["a", "b", "c", "specs", "clear", "x1", "x10", "x2"]
        let fileNames = ["README.md", "a.md", "b.markdown", "Z.md", "r2.md", "r10.md"]
        var paths: [String] = []
        let count = Int.random(in: 1...8, using: &rng)
        for _ in 0..<count {
            let depth = Int.random(in: 0...3, using: &rng)
            var parts: [String] = []
            for _ in 0..<depth { parts.append(folderNames.randomElement(using: &rng)!) }
            parts.append(fileNames.randomElement(using: &rng)!)
            let path = parts.joined(separator: "/")
            if !paths.contains(path) { paths.append(path) }
        }
        return paths
    }
}
