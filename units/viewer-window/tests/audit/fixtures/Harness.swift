import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import MarkdownViewContract

/// A model wired to a fake scanner and reader.
final class Harness {
    let scanner = FakeScanner()
    let reader = FakeReader()
    let model: any ViewerModeling

    init() {
        model = ViewerWindowUnit.makeModel(scanner: scanner, reader: reader)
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

    func selectedDocument() -> MarkdownDocument? {
        if case .document(let document) = model.detail { return document }
        return nil
    }
}

func url(_ path: String) -> URL { URL(fileURLWithPath: path) }

/// Polls `condition` (on the main actor) until it holds or `timeout` seconds pass. On time-out records an issue naming
/// the clause and what never happened.
@MainActor
func waitUntil(clause: String, _ what: String, timeout: Double = 5, _ condition: () -> Bool,
               sourceLocation: SourceLocation = #_sourceLocation) async -> Bool {
    let deadline = Date().addingTimeInterval(timeout)
    while Date() < deadline {
        if condition() { return true }
        try? await Task.sleep(for: .milliseconds(5))
    }
    if condition() { return true }
    Issue.record("clause \(clause): never happened within \(timeout) s: \(what)", sourceLocation: sourceLocation)
    return false
}

@MainActor
func waitForScan(_ h: Harness, _ root: URL, clause: String, count: Int = 1) async {
    _ = await waitUntil(clause: clause, "the scanner was asked for \(root.path) \(count) time(s)") {
        h.scanner.gate.callCount(root) >= count
    }
}

@MainActor
func waitForRead(_ h: Harness, _ file: URL, clause: String, count: Int = 1) async {
    _ = await waitUntil(clause: clause, "the reader was asked for \(file.path) \(count) time(s)") {
        h.reader.gate.callCount(file) >= count
    }
}

func describe(_ value: some Any) -> String { String(describing: value) }

/// Prints the seed so a failing property run can be repeated with `CLEAR_SEED`.
func seedNote(_ rng: SplitMix64) -> String { "(CLEAR_SEED=\(rng.seed))" }
