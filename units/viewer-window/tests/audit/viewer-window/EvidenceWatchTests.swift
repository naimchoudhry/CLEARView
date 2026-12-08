import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract
import MarkdownViewContract

// Requirement 15, clause 15.16: the current tab's evidence file's page is watched, as a listed file is (5.8). What
// the page does with its scroll position (markdown-view#1.9) is for a hand check: the fake page can't show it.

private let testPath = EvidenceSample.testFile
private let oraclePath = EvidenceSample.oracleFile

private func cantRead(_ text: String) -> ViewerDetail {
    .message(ViewerMessage(title: "Can't Read “ATests.swift”", text: text, offersOpenButton: false))
}

/// What a change to a shown evidence file must leave as it was.
private struct Kept: Equatable {
    let tabPaths: [String?]
    let tabIDs: [ViewerTab.ID]
    let current: Int?
    let mode: ViewerSidebarMode
    let expandedEvidence: Set<String>
    let expandedFolders: Set<String>
    let findBar: ViewerFindBar
    let evidence: ViewerEvidence
    let selection: String?
}

@MainActor
private func kept(_ h: FullHarness) -> Kept {
    Kept(tabPaths: h.model.tabs.map(\.relativePath), tabIDs: h.model.tabs.map(\.id), current: h.model.currentTabID, mode: h.model.sidebarMode,
         expandedEvidence: h.model.expandedEvidence, expandedFolders: h.model.expandedFolders, findBar: h.model.findBar,
         evidence: h.model.evidence, selection: h.model.selection)
}

/// A CLEAR project with Evidence chosen, the reader giving "one" for the test file, and that test shown from `rows`
/// opened first.
@MainActor
private func shownTest() async -> (FullHarness, FakeEvidence) {
    let evidence = EvidenceSample.reader()
    evidence.setFile(testPath, .success(EvidenceSample.file(text: "one")))
    let h = await FullHarness.evidenceProject(evidence: evidence)
    await h.chooseEvidence(clause: "15.16")
    h.model.setEvidenceRow("a", expanded: true)
    h.model.setEvidenceRow("a#1.1", expanded: true)
    await h.model.showEvidence(.test(EvidenceSample.t1)).value
    return (h, evidence)
}

@MainActor
private func waitDetail(_ h: FullHarness, _ expected: ViewerDetail, _ what: String) async {
    _ = await waitUntil(clause: "15.16", "detail became \(what); it is \(describe(h.model.detail))") { h.model.detail == expected }
}

// clear-clause: viewer-window#15.16
@Test("viewer-window#15.16: example: the shown evidence file is watched, and a report for it reads it again and shows its new text, leaving tabs, sidebar and rows")
func evWatchChangedFile() async {
    let (h, evidence) = await shownTest()
    let file = h.fileURL(testPath)
    #expect(h.model.detail == .evidenceFile(EvidenceSample.file(text: "one")), "clause 15.16: instrument fault: expected \"one\" shown, got \(describe(h.model.detail))")
    #expect(await h.waitWatched(["/tmp/P/\(testPath)"], clause: "15.16"), "clause 15.16: expected the model to watch /tmp/P/\(testPath) only, got \(h.watcher.watchedPaths.sorted())")
    let before = kept(h)
    let reads = evidence.fileReadings(testPath)
    evidence.setFile(testPath, .success(EvidenceSample.file(text: "two")))
    h.watcher.report(file)
    let expected = ViewerDetail.evidenceFile(EvidenceSample.file(text: "two"))
    await waitDetail(h, expected, "the evidence file with \"two\"")
    #expect(h.model.detail == expected, "clause 15.16: expected .evidenceFile with \"two\", got \(describe(h.model.detail))")
    #expect(evidence.fileReadings(testPath) == reads + 1, "clause 15.16: expected the reader asked for \(testPath) once more (\(reads + 1) readings), got \(evidence.fileReadings(testPath))")
    #expect(kept(h) == before, "clause 15.16: expected the tabs, sidebarMode, expandedEvidence, find bar and rows as they were \(describe(before)), got \(describe(kept(h)))")
    #expect(h.tabsText == "[\(testPath)*]", "clause 15.16: expected the tabs [\(testPath)*], got \(h.tabsText)")
}

// clear-clause: viewer-window#15.16
@Test("viewer-window#15.16: example: a report when the file can't be read shows Can't Read with the reason, and a later report shows it again")
func evWatchUnreadableThenBack() async {
    let (h, evidence) = await shownTest()
    let file = h.fileURL(testPath)
    #expect(await h.waitWatched(["/tmp/P/\(testPath)"], clause: "15.16"), "clause 15.16: expected the model to watch /tmp/P/\(testPath), got \(h.watcher.watchedPaths.sorted())")
    evidence.setFile(testPath, .failure(.unreadable("Gone")))
    h.watcher.report(file)
    await waitDetail(h, cantRead("Gone"), "the message Can't Read “ATests.swift” with the text Gone")
    #expect(h.model.detail == cantRead("Gone"), "clause 15.16: expected the message Can't Read “ATests.swift” with the text Gone, got \(describe(h.model.detail))")
    #expect(h.tabsText == "[\(testPath)*]", "clause 15.16: expected the tab to keep the file's path, got \(h.tabsText)")
    // The same tab still watches the file (the clause's example: the next report shows it again).
    #expect(await h.waitWatched(["/tmp/P/\(testPath)"], clause: "15.16"), "clause 15.16: expected the model to still watch /tmp/P/\(testPath) after it couldn't be read, got \(h.watcher.watchedPaths.sorted())")
    evidence.setFile(testPath, .success(EvidenceSample.file(text: "back")))
    h.watcher.report(file)
    let back = ViewerDetail.evidenceFile(EvidenceSample.file(text: "back"))
    await waitDetail(h, back, "the evidence file with \"back\"")
    #expect(h.model.detail == back, "clause 15.16: expected .evidenceFile with \"back\", got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#15.16
@Test("viewer-window#15.16: example: selecting README.md in the same tab stops watching the evidence file and watches README.md")
func evWatchStopsOnSelect() async {
    let (h, _) = await shownTest()
    let file = h.fileURL(testPath)
    #expect(await h.waitWatched(["/tmp/P/\(testPath)"], clause: "15.16"), "clause 15.16: instrument fault: expected to watch /tmp/P/\(testPath), got \(h.watcher.watchedPaths.sorted())")
    await h.model.select("README.md").value
    #expect(await h.waitWatched(["/tmp/P/README.md"], clause: "15.16"), "clause 15.16: expected the model to watch only /tmp/P/README.md, got \(h.watcher.watchedPaths.sorted())")
    #expect(h.watcher.liveCount(file) == 0, "clause 15.16: expected \(testPath) no longer watched, \(h.watcher.liveCount(file)) sequence(s) still running")
    #expect(h.watcher.endedCount(file) == h.watcher.callCount(file), "clause 15.16: expected every sequence for \(testPath) ended, \(h.watcher.endedCount(file)) of \(h.watcher.callCount(file)) ended")
}

// clear-clause: viewer-window#15.16
@Test("viewer-window#15.16: must not: a tab that isn't current isn't watched, and a report for a file the current tab doesn't show reads nothing again")
func evWatchOnlyCurrentTab() async {
    let (h, evidence) = await shownTest()
    let file = h.fileURL(testPath)
    #expect(await h.waitWatched(["/tmp/P/\(testPath)"], clause: "15.16"), "clause 15.16: instrument fault: expected to watch /tmp/P/\(testPath), got \(h.watcher.watchedPaths.sorted())")
    // A report for another file while the evidence file is shown.
    let all = evidence.fileCalls.count
    let shown = h.model.detail
    for other in [oraclePath, "README.md", "units/u/tests/audit/a/BTests.swift"] {
        let reached = h.watcher.report(h.fileURL(other))
        #expect(reached == 0, "clause 15.16: expected nothing watching \(other) while \(testPath) is shown, but \(reached) sequence(s) got its report")
    }
    await settle()
    #expect(evidence.fileCalls.count == all && h.model.detail == shown, "clause 15.16: expected no reading and no change for reports about other files, the reader was asked \(evidence.fileCalls.count - all) more time(s), detail \(describe(h.model.detail))")

    // A tab behind the current one.
    await h.model.newTab().value
    await h.model.select("README.md").value
    #expect(h.tabsText == "[\(testPath), README.md*]", "instrument fault: expected the tabs [\(testPath), README.md*], got \(h.tabsText)")
    #expect(await h.waitWatched(["/tmp/P/README.md"], clause: "15.16"), "clause 15.16: expected only the current tab's file /tmp/P/README.md watched, got \(h.watcher.watchedPaths.sorted())")
    let readsBefore = evidence.fileReadings(testPath)
    #expect(h.watcher.report(file) == 0, "clause 15.16: expected nothing watching the evidence file in a tab that isn't current")
    await settle()
    #expect(evidence.fileReadings(testPath) == readsBefore, "clause 15.16: expected no reading of \(testPath) for a report while its tab isn't current, got \(evidence.fileReadings(testPath) - readsBefore) more")

    // Coming back to it watches it again.
    await h.model.selectTab(h.tabID(0)).value
    #expect(await h.waitWatched(["/tmp/P/\(testPath)"], clause: "15.16"), "clause 15.16: expected the model to watch /tmp/P/\(testPath) once its tab is current again, got \(h.watcher.watchedPaths.sorted())")
}

// clear-clause: viewer-window#15.16
@Test("viewer-window#15.16: a page reached by a Uses link is the one watched, not the page it was reached from")
func evWatchFollowsLink() async {
    let (h, _) = await shownTest()
    await h.model.openLinkedFile(oraclePath).value
    #expect(await h.waitWatched(["/tmp/P/\(oraclePath)"], clause: "15.16"), "clause 15.16: expected only /tmp/P/\(oraclePath) watched after following the link, got \(h.watcher.watchedPaths.sorted())")
}

// clear-clause: viewer-window#15.16
@Test("viewer-window#15.16: property: after any run of showing, selecting and switching tabs, the model watches exactly the current tab's file")
func evWatchProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 1516)
    let (h, _) = await shownTest()
    for step in 0..<100 {
        let action = Int.random(in: 0..<7, using: &rng)
        let label: String
        switch action {
        case 0: label = "showEvidence(t1)"; await h.model.showEvidence(.test(EvidenceSample.t1)).value
        case 1: label = "showEvidence(t3)"; await h.model.showEvidence(.test(EvidenceSample.t3)).value
        case 2: label = "openEvidenceInNewTab(t2)"; await h.model.openEvidenceInNewTab(.test(EvidenceSample.t2)).value
        case 3: label = "select(README.md)"; await h.model.select("README.md").value
        case 4: label = "newTab()"; await h.model.newTab().value
        case 5: label = "selectTab"; await h.model.selectTab(h.model.tabs.randomElement(using: &rng)!.id).value
        default: label = "closeTab"
            if h.model.tabs.count > 1 { await h.model.closeTab(h.model.tabs.randomElement(using: &rng)!.id).value }
        }
        let currentFile = h.model.tabs.first { $0.id == h.model.currentTabID }?.relativePath
        let expected: Set<String> = currentFile.map { ["/tmp/P/\($0)"] } ?? []
        _ = await waitUntil(clause: "15.16", "step \(step) (\(label)): the model watches exactly \(expected.sorted()); it watches \(h.watcher.watchedPaths.sorted()) \(seedNote(rng))") {
            h.watcher.watchedPaths == expected
        }
        #expect(h.watcher.watchedPaths == expected, "clause 15.16: step \(step) (\(label)), tabs \(h.tabsText): expected exactly \(expected.sorted()) watched, got \(h.watcher.watchedPaths.sorted()) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#15.16
// clear-needs: app
@Test("viewer-window#15.16: in the running app a change saved to a test's file in Xcode shows within 2 seconds, scrolled where it was",
      .disabled("NOT RUN: needs app: with a test's file shown, scroll down, save a change to that file in Xcode: the change shows within 2 seconds and the page stays scrolled where it was"))
func evWatchInRunningApp() {}
