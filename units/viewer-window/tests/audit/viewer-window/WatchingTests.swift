import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import MarkdownViewContract

// Requirement 5, clause 5.8: the selected file is watched.

// clear-clause: viewer-window#5.8
@Test("viewer-window#5.8: a report for the selected file reads it again and shows it, leaving selection and sidebar")
func watchReportShowsNewText() async {
    let h = WatchHarness()
    let a = url("/tmp/P/a.md")
    h.reader.gate.set(a, .success("one"))
    await h.openFolder(url("/tmp/P"), files: ["a.md", "b.md", "specs/c.md"])
    h.model.setFolder("specs", expanded: true)
    let stateBefore = h.model.state
    let foldersBefore = h.model.expandedFolders
    #expect(h.model.detail == h.document("one", "a.md"), "clause 5.8: instrument fault: expected \"one\" shown, got \(describe(h.model.detail))")
    h.reader.gate.set(a, .success("two"))
    await reportChange(h, a, clause: "5.8")
    let expected = h.document("two", "a.md")
    _ = await waitUntil(clause: "5.8", "detail became \(describe(expected)); it is \(describe(h.model.detail))") { h.model.detail == expected }
    #expect(h.model.detail == expected, "clause 5.8: expected \(describe(expected)), got \(describe(h.model.detail))")
    #expect(h.model.selection == "a.md", "clause 5.8: expected selection a.md, got \(describe(h.model.selection))")
    #expect(h.model.state == stateBefore, "clause 5.8: expected the sidebar's tree unchanged, got \(describe(h.model.state))")
    #expect(h.model.expandedFolders == foldersBefore, "clause 5.8: expected folders \(foldersBefore), got \(h.model.expandedFolders)")
}

// clear-clause: viewer-window#5.8
@Test("viewer-window#5.8: a report when the file can't be read shows the message, and a later report shows it again")
func watchReportUnreadableThenBack() async {
    let h = WatchHarness()
    let a = url("/tmp/P/a.md")
    h.reader.gate.set(a, .success("one"))
    await h.openFolder(url("/tmp/P"), files: ["a.md", "b.md"])
    h.reader.gate.set(a, .failure(.notFound))
    await reportChange(h, a, clause: "5.8")
    let message = ViewerDetail.message(ViewerOracle.cantReadNotFound("a.md"))
    _ = await waitUntil(clause: "5.8", "detail became the message Can't Read “a.md”; it is \(describe(h.model.detail))") { h.model.detail == message }
    #expect(h.model.detail == message, "clause 5.8: expected \(describe(message)), got \(describe(h.model.detail))")
    h.reader.gate.set(a, .success("back"))
    await reportChange(h, a, clause: "5.8")
    let back = h.document("back", "a.md")
    _ = await waitUntil(clause: "5.8", "detail became \"back\"; it is \(describe(h.model.detail))") { h.model.detail == back }
    #expect(h.model.detail == back, "clause 5.8: expected \(describe(back)), got \(describe(h.model.detail))")
    #expect(h.model.selection == "a.md", "clause 5.8: expected selection a.md, got \(describe(h.model.selection))")
}

// clear-clause: viewer-window#5.8
@Test("viewer-window#5.8: the model watches the selected file only, and nothing while nothing is selected")
func watchesSelectedFileOnly() async {
    let h = WatchHarness()
    let root = url("/tmp/P")
    let readme = ProjectFile(name: "README.md", relativePath: "README.md", url: url("/tmp/P/README.md"))
    let b = ProjectFile(name: "b.md", relativePath: "b.md", url: url("/tmp/P/b.md"))
    h.scanner.gate.set(root, .success(ProjectTree(kind: .folder, root: root, name: "P", items: [.file(readme), .file(b)], firstFile: readme)))
    await h.model.open([root]).value
    #expect(await waitForWatched(h, ["/tmp/P/README.md"], clause: "5.8"), "clause 5.8: expected to watch only /tmp/P/README.md, got \(h.watcher.watchedPaths.sorted())")
    await h.model.select("b.md").value
    #expect(await waitForWatched(h, ["/tmp/P/b.md"], clause: "5.8"), "clause 5.8: expected to watch only /tmp/P/b.md after selecting it, got \(h.watcher.watchedPaths.sorted())")
    #expect(h.watcher.liveCount(readme.url) == 0, "clause 5.8: expected README.md no longer watched, \(h.watcher.liveCount(readme.url)) sequence(s) still running")
    #expect(h.watcher.endedCount(readme.url) == h.watcher.callCount(readme.url), "clause 5.8: expected every sequence for README.md ended, \(h.watcher.endedCount(readme.url)) of \(h.watcher.callCount(readme.url)) ended")
    await h.model.select(nil).value
    #expect(await waitForWatched(h, [], clause: "5.8"), "clause 5.8: expected to watch nothing after selecting nil, got \(h.watcher.watchedPaths.sorted())")
}

// clear-clause: viewer-window#5.8
@Test("viewer-window#5.8: opening another folder stops watching the file of the one before")
func openingStopsWatching() async {
    let h = WatchHarness()
    await h.openFolder(url("/tmp/A"), files: ["a.md"])
    let a = url("/tmp/A/a.md")
    #expect(await waitForWatched(h, ["/tmp/A/a.md"], clause: "5.8"), "clause 5.8: instrument fault: expected to watch /tmp/A/a.md, got \(h.watcher.watchedPaths.sorted())")
    await h.openFolder(url("/tmp/B"), files: ["x.md"])
    _ = await waitUntil(clause: "5.8", "the model stopped watching /tmp/A/a.md; \(h.watcher.liveCount(a)) sequence(s) still running") { h.watcher.liveCount(a) == 0 }
    #expect(h.watcher.liveCount(a) == 0, "clause 5.8: expected /tmp/A/a.md no longer watched, got \(h.watcher.liveCount(a)) running sequence(s)")
    #expect(h.watcher.watchedPaths.isDisjoint(with: ["/tmp/A/a.md"]), "clause 5.8: expected /tmp/A/a.md not watched, got \(h.watcher.watchedPaths.sorted())")
}

// clear-clause: viewer-window#5.8
@Test("viewer-window#5.8: a report for a file selected before the shown one does not read it again or change detail")
func staleReportIgnored() async {
    let h = WatchHarness()
    let a = url("/tmp/P/a.md"), b = url("/tmp/P/b.md")
    await h.openFolder(url("/tmp/P"), files: ["a.md", "b.md"])
    h.reader.gate.set(b, .success("B"))
    await h.model.select("b.md").value
    _ = await waitForWatched(h, ["/tmp/P/b.md"], clause: "5.8")
    let readsOfA = h.reader.gate.callCount(a)
    h.watcher.report(a)
    await settle()
    #expect(h.reader.gate.callCount(a) == readsOfA, "clause 5.8: expected the reader not asked for a.md again (\(readsOfA) calls), got \(h.reader.gate.callCount(a))")
    #expect(h.model.detail == h.document("B", "b.md"), "clause 5.8: expected \"B\" shown, got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#5.8
@Test("viewer-window#5.8: must not watch, read or show a file no longer selected, or watch while nothing is selected")
func mustNotWatchUnselected() async {
    let h = WatchHarness()
    let a = url("/tmp/P/a.md"), b = url("/tmp/P/b.md")
    // Nothing open: nothing watched.
    await settle(0.1)
    #expect(h.watcher.calls.isEmpty, "clause 5.8: expected nothing watched while nothing is open, got \(h.watcher.calls)")
    // A folder with no Markdown files: nothing selected, nothing watched.
    await h.openFolder(url("/tmp/Empty"), files: [])
    await settle(0.1)
    #expect(h.watcher.calls.isEmpty, "clause 5.8: expected nothing watched while nothing is selected, got \(h.watcher.calls)")
    // While a folder loads, with a file shown before: the old file isn't watched.
    await h.openFolder(url("/tmp/P"), files: ["a.md", "b.md"])
    _ = await waitForWatched(h, ["/tmp/P/a.md"], clause: "5.8")
    h.stage(folder: url("/tmp/Q"), files: ["q.md"])
    h.scanner.gate.hold(url("/tmp/Q"))
    let opening = h.model.open([url("/tmp/Q")])
    _ = await waitUntil(clause: "5.8", "the model stopped watching /tmp/P/a.md while /tmp/Q loads; it watches \(h.watcher.watchedPaths.sorted())") { h.watcher.watchedPaths.isEmpty }
    #expect(h.watcher.watchedPaths.isEmpty, "clause 5.8: expected nothing watched while loading, got \(h.watcher.watchedPaths.sorted())")
    h.scanner.gate.release(url("/tmp/Q"))
    await opening.value
    // Back to P: select b, then nothing; a report for either afterwards changes nothing.
    await h.openFolder(url("/tmp/P"), files: ["a.md", "b.md"])
    await h.model.select("b.md").value
    await h.model.select(nil).value
    _ = await waitForWatched(h, [], clause: "5.8")
    let readsOfA = h.reader.gate.callCount(a), readsOfB = h.reader.gate.callCount(b)
    let detail = h.model.detail
    h.watcher.report(a)
    h.watcher.report(b)
    await settle()
    #expect(h.watcher.watchedPaths.isEmpty, "clause 5.8: expected nothing watched while nothing is selected, got \(h.watcher.watchedPaths.sorted())")
    #expect(h.reader.gate.callCount(a) == readsOfA && h.reader.gate.callCount(b) == readsOfB,
            "clause 5.8: expected no read after a report for an unselected file; a.md \(readsOfA) -> \(h.reader.gate.callCount(a)), b.md \(readsOfB) -> \(h.reader.gate.callCount(b))")
    #expect(h.model.detail == detail && h.model.detail == .message(ViewerOracle.noFileSelected), "clause 5.8: expected the No File Selected message unchanged, got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#5.8
// clear-needs: app
@Test("viewer-window#5.8: a change saved to the shown file by another app shows within 2 seconds, scrolled where it was",
      .disabled("NOT RUN: needs app: with a Markdown file shown in CLEARView and scrolled down, save a change to that file from another app (such as Markdown Studio); the new text shows within 2 seconds and the page stays scrolled where it was (markdown-view#1.9)"))
func watchInRunningApp() {}
