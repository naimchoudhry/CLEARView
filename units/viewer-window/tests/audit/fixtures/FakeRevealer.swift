import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract

/// A revealer under the test's control: records each URL it is asked to reveal, in order.
final class FakeRevealer: ViewerFileRevealing {
    private(set) var revealed: [URL] = []

    func reveal(_ url: URL) {
        revealed.append(url)
    }
}

/// A model wired to a fake scanner, reader, watcher, editor, searcher and revealer (viewer-window#5.13).
final class RevealHarness {
    let scanner = FakeScanner()
    let reader = FakeReader()
    let watcher = FakeWatcher()
    let editor = FakeEditor()
    let searcher = FakeSearcher()
    let revealer = FakeRevealer()
    let model: any ViewerModeling

    init() {
        model = ViewerWindowUnit.makeModel(scanner: scanner, reader: reader, watcher: watcher, editor: editor,
                                           searcher: searcher, revealer: revealer)
    }

    @discardableResult
    func openFolder(_ root: URL = url("/tmp/P"), files: [String]) async -> ProjectTree {
        let tree = TreeOracle.folderTree(root: root, name: root.lastPathComponent, files: files)
        scanner.gate.set(root, .success(tree))
        await model.open([root]).value
        return tree
    }

    /// Opens the single file `name` in `folder`.
    func openFile(in folder: URL, named name: String) async {
        let file = folder.appendingPathComponent(name)
        scanner.gate.set(file, .success(TreeOracle.singleFileTree(folder: folder, fileName: name)))
        await model.open([file]).value
    }

    /// The paths the revealer was asked for, after checking each is a file URL.
    var revealedPaths: [String] { revealer.revealed.map(\.path) }

    var tabsText: String { FullHarness.text(of: model) }

    /// The model's observable state that showInFinder must not change.
    var snapshot: String { "tabs \(tabsText), selection \(describe(model.selection)), expanded \(model.expandedFolders.sorted())" }
}
