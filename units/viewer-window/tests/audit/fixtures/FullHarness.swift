import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import MarkdownViewContract

/// A model wired to a fake scanner, reader, watcher, editor and searcher (viewer-window, CV-5), with the fake pages
/// handed to its tabs.
final class FullHarness {
    let scanner = FakeScanner()
    let reader = FakeReader()
    let watcher = FakeWatcher()
    let editor: FakeEditor
    let searcher = FakeSearcher()
    /// The evidence reader and the Xcode editor the model was made with (viewer-window, CV-11); a harness made without
    /// `evidence` has a model made with the shorter `makeModel`, and these are never asked.
    let evidence: FakeEvidence
    let xcode: FakeEditor
    let revealer = FakeRevealer()
    /// The clear runner the model was made with (viewer-window, CV-12), if the harness was given one; otherwise the model
    /// has the runner that allows no folder, and this one is never asked.
    let clear: FakeClear
    /// What the evidence reader and the clear runner did, in order, when the harness was given a clear runner.
    let events = EventLog()
    /// What the evidence reader (its readings of the tasks list) and the clear runner (every run, `capabilities` included)
    /// did, in order (viewer-window#16.17); `events` has the runs that aren't `capabilities`.
    let allEvents = EventLog()
    let model: any ViewerModeling
    var pages: [ViewerTab.ID: FakePage] = [:]
    private(set) var tree: ProjectTree?

    init(markdownStudioInstalled: Bool = true, evidence: FakeEvidence? = nil, xcodeInstalled: Bool = true,
         clear: FakeClear? = nil) {
        editor = FakeEditor(isAvailable: markdownStudioInstalled)
        xcode = FakeEditor(isAvailable: xcodeInstalled)
        self.evidence = evidence ?? FakeEvidence()
        self.clear = clear ?? FakeClear()
        self.evidence.log(to: events)
        self.clear.log(to: events)
        self.evidence.log(to: allEvents)
        self.clear.logEverything(to: allEvents)
        if let evidence, let clear {
            model = ViewerWindowUnit.makeModel(scanner: scanner, reader: reader, watcher: watcher, editor: editor,
                                               searcher: searcher, revealer: revealer, evidence: evidence, clear: clear,
                                               xcode: xcode)
        } else if let evidence {
            model = ViewerWindowUnit.makeModel(scanner: scanner, reader: reader, watcher: watcher, editor: editor,
                                               searcher: searcher, revealer: revealer, evidence: evidence, xcode: xcode)
        } else {
            model = ViewerWindowUnit.makeModel(scanner: scanner, reader: reader, watcher: watcher, editor: editor,
                                               searcher: searcher)
        }
    }

    // MARK: Trees

    @discardableResult
    func stage(folder root: URL = url("/tmp/P"), name: String? = nil, files: [String]) -> ProjectTree {
        let tree = TreeOracle.folderTree(root: root, name: name ?? root.lastPathComponent, files: files)
        scanner.gate.set(root, .success(tree))
        self.tree = tree
        return tree
    }

    @discardableResult
    func openFolder(_ root: URL = url("/tmp/P"), name: String? = nil, files: [String]) async -> ProjectTree {
        let tree = stage(folder: root, name: name, files: files)
        await model.open([root]).value
        return tree
    }

    func fileURL(_ path: String) -> URL { (tree?.root ?? url("/tmp/P")).appendingPathComponent(path) }

    func file(_ path: String) -> ProjectFile {
        TreeOracle.allFiles(tree?.items ?? []).first { $0.relativePath == path }
            ?? ProjectFile(name: (path as NSString).lastPathComponent, relativePath: path, url: fileURL(path))
    }

    /// The document the reader's default answer gives for a listed file.
    func document(_ path: String, text: String? = nil) -> ViewerDetail {
        .document(MarkdownDocument(text: text ?? "text of \(fileURL(path).path)", relativePath: path))
    }

    func readCount(_ path: String) -> Int { reader.gate.callCount(fileURL(path)) }

    // MARK: Tabs

    /// "[a.md, b.md*]": the tabs' files in the tab bar's order, `*` marking the current tab, `-` a tab with no file.
    var tabsText: String { Self.text(of: model) }

    static func text(of model: any ViewerModeling) -> String {
        "[" + model.tabs.map { ($0.relativePath ?? "-") + ($0.id == model.currentTabID ? "*" : "") }.joined(separator: ", ") + "]"
    }

    func tabID(_ index: Int) -> ViewerTab.ID { model.tabs[index].id }

    /// Opens `/tmp/P` listing `files`, then makes the tabs `paths` (nil: a tab showing no file) with the tab at
    /// `current` current; the first tab is the first of `paths`. Records an instrument fault if it doesn't get them.
    func openTabs(files: [String], _ paths: [String?], current: Int, root: URL = url("/tmp/P")) async {
        await openFolder(root, files: files)
        await model.select(paths[0]).value
        for path in paths.dropFirst() {
            await model.newTab().value
            await model.select(path).value
        }
        if current != paths.count - 1 { await model.selectTab(tabID(current)).value }
        let expected = "[" + paths.enumerated().map { ($1 ?? "-") + ($0 == current ? "*" : "") }.joined(separator: ", ") + "]"
        #expect(tabsText == expected, "instrument fault: expected the tabs \(expected), got \(tabsText)")
    }

    // MARK: Pages

    /// Hands a fake page to the tab. `wired` pages report their results to the model as the real page does.
    @discardableResult
    func attachPage(inTab id: ViewerTab.ID, wired: Bool = true, matches: Int = 0, current: Int? = 0) async -> FakePage {
        let page = FakePage()
        page.matches(matches, current: current)
        if wired {
            let model = self.model
            page.onResult = { model.pageDidFind($0, inTab: id) }
        }
        pages[id] = page
        await model.pageDidLoad(page, inTab: id).value
        return page
    }

    @discardableResult
    func attachPageToCurrentTab(wired: Bool = true, matches: Int = 0, current: Int? = 0) async -> FakePage {
        await attachPage(inTab: model.currentTabID!, wired: wired, matches: matches, current: current)
    }

    var currentPage: FakePage { pages[model.currentTabID!]! }

    // MARK: Search results

    /// A result for a listed file with one line per entry: its number and how many matches it holds.
    func result(_ path: String, lines: [(number: Int, matches: Int)]) -> ProjectSearchFileResult {
        ProjectSearchFileResult(file: file(path), lines: lines.map { line in
            ProjectSearchLine(number: line.number, text: "cat " + String(repeating: "cat ", count: max(0, line.matches - 1)),
                              matches: (0..<line.matches).map { ($0 * 4)..<($0 * 4 + 3) })
        })
    }

    // MARK: Waiting

    func waitScanned(_ root: URL, clause: String, count: Int = 1) async {
        _ = await waitUntil(clause: clause, "the scanner was asked for \(root.path) \(count) time(s)") {
            scanner.gate.callCount(root) >= count
        }
    }

    func waitRead(_ path: String, clause: String, count: Int = 1) async {
        _ = await waitUntil(clause: clause, "the reader was asked for \(fileURL(path).path) \(count) time(s)") {
            reader.gate.callCount(fileURL(path)) >= count
        }
    }

    func waitSearched(_ count: Int, clause: String) async {
        _ = await waitUntil(clause: clause, "the searcher was asked \(count) time(s); asked \(searcher.calls.count)") {
            searcher.calls.count >= count
        }
    }

    @discardableResult
    func waitWatched(_ paths: Set<String>, clause: String) async -> Bool {
        await waitUntil(clause: clause, "the model watches exactly \(paths.sorted()); it watches \(watcher.watchedPaths.sorted())") {
            watcher.watchedPaths == paths
        }
    }
}

/// A flag a test task sets.
final class Flag { var value = false }

/// Waits for a task to finish, or fails with a message naming the clause and what never finished.
@MainActor
func finishes(_ task: Task<Void, Never>, clause: String, _ what: String,
              sourceLocation: SourceLocation = #_sourceLocation) async -> Bool {
    let flag = Flag()
    Task { await task.value; flag.value = true }
    return await waitUntil(clause: clause, "the task never finished: \(what)", { flag.value }, sourceLocation: sourceLocation)
}

/// The default find bar: hidden, empty, Wrap Around on, no result (viewer-window#13.1).
let defaultFindBar = ViewerFindBar(isShown: false, search: MarkdownFindSearch(query: ""), wrapsAround: true, result: .none)

func findSearch(_ query: String, matchCase: Bool = false, regex: Bool = false,
                mode: MarkdownFindMode = .contains) -> MarkdownFindSearch {
    MarkdownFindSearch(query: query, matchCase: matchCase, usesRegularExpression: regex, mode: mode)
}
