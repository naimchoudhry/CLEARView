import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import MarkdownViewContract

/// A model wired to a fake scanner, reader, watcher and editor (viewer-window, CV-2).
final class WatchHarness {
    let scanner = FakeScanner()
    let reader = FakeReader()
    let watcher = FakeWatcher()
    let editor: FakeEditor
    let model: any ViewerModeling

    init(markdownStudioInstalled: Bool = true) {
        editor = FakeEditor(isAvailable: markdownStudioInstalled)
        model = ViewerWindowUnit.makeModel(scanner: scanner, reader: reader, watcher: watcher, editor: editor)
    }

    /// Makes the scanner answer for `root` with a folder tree of the given listed file paths.
    @discardableResult
    func stage(folder root: URL, name: String? = nil, files: [String]) -> ProjectTree {
        let tree = TreeOracle.folderTree(root: root, name: name ?? root.lastPathComponent, files: files)
        scanner.gate.set(root, .success(tree))
        return tree
    }

    /// Opens a folder staged with `files`, and waits for the open to finish.
    @discardableResult
    func openFolder(_ root: URL, name: String? = nil, files: [String]) async -> ProjectTree {
        let tree = stage(folder: root, name: name, files: files)
        await model.open([root]).value
        return tree
    }

    func document(_ text: String, _ path: String) -> ViewerDetail {
        .document(MarkdownDocument(text: text, relativePath: path))
    }
}

/// Waits until the model watches `file` (a sequence for it hasn't ended), then yields a report for it.
@MainActor
func reportChange(_ h: WatchHarness, _ file: URL, clause: String) async {
    guard await waitUntil(clause: clause, "the model watches \(file.path) (a sequence from changes(of:) that hasn't ended)", {
        h.watcher.liveCount(file) > 0
    }) else { return }
    h.watcher.report(file)
}

/// Waits until exactly `paths` are watched (each has a sequence that hasn't ended, and no others do).
@MainActor
func waitForWatched(_ h: WatchHarness, _ paths: Set<String>, clause: String) async -> Bool {
    await waitUntil(clause: clause, "the model watches exactly \(paths.sorted()); it watches \(h.watcher.watchedPaths.sorted())", {
        h.watcher.watchedPaths == paths
    })
}

/// Lets the model run for `seconds`, for checks that something does not happen.
@MainActor
func settle(_ seconds: Double = 0.4) async {
    try? await Task.sleep(for: .seconds(seconds))
}
