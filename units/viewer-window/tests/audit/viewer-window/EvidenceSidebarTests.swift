import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract
import MarkdownViewContract

// Requirement 12 (12.12: the Evidence and Tasks sections' place in the sidebar) and Requirement 15 (15.1, 15.11: the index the
// section lists, and when it is read). The evidence reader is `FakeEvidence`.

private let clearFiles = EvidenceSample.files
private let plainFiles = ["README.md", "docs/a.md"]

// clear-clause: viewer-window#12.12
@Test("viewer-window#12.12: in a CLEAR project the sidebar offers Files, Evidence, Tasks, Search in that order, and going to a folder without Evidence goes back to Files")
func evSidebarOffersEvidence() async {
    let h = await FullHarness.evidenceProject()
    #expect(h.model.sidebarModes == [.files, .evidence, .tasks, .search], "clause 12.12: a folder listing clear/rules.md: expected sidebarModes [.files, .evidence, .tasks, .search], got \(h.model.sidebarModes)")
    #expect(h.model.sidebarMode == .files, "clause 12.12: expected the window to stay on Files until Evidence is chosen, got \(h.model.sidebarMode)")
    h.model.sidebarMode = .evidence
    #expect(h.model.sidebarMode == .evidence, "clause 12.12: expected .evidence after choosing it, got \(h.model.sidebarMode)")
    await h.openFolder(url("/tmp/Q"), files: plainFiles)
    #expect(h.model.sidebarModes == [.files, .search], "clause 12.12: a folder not listing clear/rules.md: expected sidebarModes [.files, .search], got \(h.model.sidebarModes)")
    #expect(h.model.sidebarMode == .files, "clause 12.12: showing Evidence, opening a folder without it: expected .files, got \(h.model.sidebarMode)")
}

// clear-clause: viewer-window#12.12
@Test("viewer-window#12.12: showing Tasks, opening a folder that has no Tasks section goes back to Files, and opening a CLEAR project stays on Tasks")
func evSidebarTasksGoesBack() async {
    let h = await FullHarness.evidenceProject()
    h.model.sidebarMode = .tasks
    #expect(h.model.sidebarMode == .tasks, "clause 12.12: expected .tasks after choosing it, got \(h.model.sidebarMode)")
    await h.openFolder(url("/tmp/R"), files: clearFiles)
    #expect(h.model.sidebarMode == .tasks, "clause 12.12: showing Tasks, opening another CLEAR project: expected .tasks, got \(h.model.sidebarMode)")
    await h.openFolder(url("/tmp/Q"), files: plainFiles)
    #expect(h.model.sidebarModes == [.files, .search], "clause 12.12: a folder not listing clear/rules.md: expected sidebarModes [.files, .search], got \(h.model.sidebarModes)")
    #expect(h.model.sidebarMode == .files, "clause 12.12: showing Tasks, opening a folder without it: expected .files, got \(h.model.sidebarMode)")
}

// clear-clause: viewer-window#12.12
@Test("viewer-window#12.12: opening a single file while showing Evidence or Tasks goes back to Files")
func evSidebarSingleFileGoesBack() async {
    for shown in [ViewerSidebarMode.evidence, .tasks] {
        let h = await FullHarness.evidenceProject()
        h.model.sidebarMode = shown
        let note = url("/tmp/N/notes.md")
        h.scanner.gate.set(note, .success(TreeOracle.singleFileTree(folder: url("/tmp/N"), fileName: "notes.md")))
        await h.model.open([note]).value
        #expect(h.model.sidebarModes == [.files, .search], "clause 12.12: a single file: expected sidebarModes [.files, .search], got \(h.model.sidebarModes)")
        #expect(h.model.sidebarMode == .files, "clause 12.12: showing \(shown), opening a single file: expected .files, got \(h.model.sidebarMode)")
    }
}

// clear-clause: viewer-window#12.12
@Test("viewer-window#12.12: choosing Evidence or Tasks leaves the tree, the tabs and the open folders as they were")
func evSidebarChooseLeavesState() async {
    let h = await FullHarness.evidenceProject()
    await h.model.select("specs/a/requirements.md").value
    h.model.setFolder("specs", expanded: true)
    let state = h.model.state, tabs = h.model.tabs, folders = h.model.expandedFolders
    for mode in [ViewerSidebarMode.evidence, .tasks] {
        h.model.sidebarMode = mode
        #expect(h.model.sidebarMode == mode, "clause 12.12: expected \(mode), got \(h.model.sidebarMode)")
        #expect(h.model.state == state, "clause 12.12: choosing \(mode): expected the tree unchanged, got \(describe(h.model.state))")
        #expect(h.model.tabs == tabs, "clause 12.12: choosing \(mode): expected the tabs unchanged, got \(describe(h.model.tabs))")
        #expect(h.model.expandedFolders == folders, "clause 12.12: choosing \(mode): expected folders \(folders.sorted()), got \(h.model.expandedFolders.sorted())")
    }
}

// clear-clause: viewer-window#12.12
@Test("viewer-window#12.12: must not offer Evidence or Tasks while the opened tree doesn't list clear/rules.md, and choosing either changes nothing")
func evSidebarMustNotOffer() async {
    // A folder that doesn't list clear/rules.md, whatever else it lists.
    let h = FullHarness(evidence: EvidenceSample.reader())
    #expect(h.model.sidebarModes == [.files, .search], "clause 12.12: nothing open: expected [.files, .search], got \(h.model.sidebarModes)")
    h.model.sidebarMode = .evidence
    #expect(h.model.sidebarMode == .files, "clause 12.12: nothing open, choosing Evidence: expected .files as it was, got \(h.model.sidebarMode)")
    h.model.sidebarMode = .tasks
    #expect(h.model.sidebarMode == .files, "clause 12.12: nothing open, choosing Tasks: expected .files as it was, got \(h.model.sidebarMode)")
    await h.openFolder(url("/tmp/P"), files: ["README.md", "clear/rule.md", "docs/clear/rules.md", "rules.md", "specs/clear.md"])
    #expect(h.model.sidebarModes == [.files, .search], "clause 12.12: a folder not listing clear/rules.md: expected [.files, .search], got \(h.model.sidebarModes)")
    h.model.sidebarMode = .evidence
    #expect(h.model.sidebarMode == .files, "clause 12.12: choosing Evidence: expected .files as it was, got \(h.model.sidebarMode)")
    h.model.sidebarMode = .tasks
    #expect(h.model.sidebarMode == .files, "clause 12.12: choosing Tasks: expected .files as it was, got \(h.model.sidebarMode)")
    h.model.sidebarMode = .search
    h.model.sidebarMode = .evidence
    #expect(h.model.sidebarMode == .search, "clause 12.12: on Search, choosing Evidence: expected .search as it was, got \(h.model.sidebarMode)")
    h.model.sidebarMode = .tasks
    #expect(h.model.sidebarMode == .search, "clause 12.12: on Search, choosing Tasks: expected .search as it was, got \(h.model.sidebarMode)")
    #expect(h.evidence.indexReadings == 0, "clause 12.12: expected the evidence not read for a tree without clear/rules.md, read \(h.evidence.indexReadings) time(s)")
    #expect(h.evidence.taskReadings == 0, "clause 12.12: expected the tasks list not read for a tree without clear/rules.md, read \(h.evidence.taskReadings) time(s)")
    // A single file.
    let note = url("/tmp/N/notes.md")
    h.scanner.gate.set(note, .success(TreeOracle.singleFileTree(folder: url("/tmp/N"), fileName: "notes.md")))
    await h.model.open([note]).value
    h.model.sidebarMode = .files
    h.model.sidebarMode = .evidence
    h.model.sidebarMode = .tasks
    #expect(h.model.sidebarModes == [.files, .search] && h.model.sidebarMode == .files, "clause 12.12: a single file: expected [.files, .search] on .files, got \(h.model.sidebarModes) on \(h.model.sidebarMode)")
    // Loading, and a failed open.
    let slow = url("/tmp/Slow")
    h.stage(folder: slow, files: clearFiles)
    h.scanner.gate.hold(slow)
    let opening = h.model.open([slow])
    await h.waitScanned(slow, clause: "12.12")
    #expect(h.model.sidebarModes == [.files, .search], "clause 12.12: while a folder loads: expected [.files, .search], got \(h.model.sidebarModes)")
    h.scanner.gate.release(slow)
    await opening.value
    let locked = url("/tmp/Locked")
    h.scanner.gate.set(locked, .failure(.unreadable))
    await h.model.open([locked]).value
    #expect(h.model.sidebarModes == [.files, .search], "clause 12.12: after a failed open: expected [.files, .search], got \(h.model.sidebarModes)")
}

// clear-clause: viewer-window#12.12
@Test("viewer-window#12.12: property: Evidence and Tasks are offered exactly while the opened tree lists clear/rules.md")
func evSidebarProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 1211)
    for round in 0..<100 {
        let h = FullHarness(evidence: EvidenceSample.reader())
        var files = TreeGenerator.randomFiles(&rng)
        let listsRules = Bool.random(using: &rng)
        if listsRules { files.append("clear/rules.md") }
        await h.openFolder(files: files)
        let expected: [ViewerSidebarMode] = listsRules ? [.files, .evidence, .tasks, .search] : [.files, .search]
        #expect(h.model.sidebarModes == expected, "clause 12.12: round \(round), files \(files): expected \(expected), got \(h.model.sidebarModes) \(seedNote(rng))")
        h.model.sidebarMode = .evidence
        let wanted: ViewerSidebarMode = listsRules ? .evidence : .files
        #expect(h.model.sidebarMode == wanted, "clause 12.12: round \(round), files \(files): choosing Evidence: expected \(wanted), got \(h.model.sidebarMode) \(seedNote(rng))")
        h.model.sidebarMode = .tasks
        let wantedTasks: ViewerSidebarMode = listsRules ? .tasks : .files
        #expect(h.model.sidebarMode == wantedTasks, "clause 12.12: round \(round), files \(files): choosing Tasks: expected \(wantedTasks), got \(h.model.sidebarMode) \(seedNote(rng))")
    }
}

// MARK: 15.1

// clear-clause: viewer-window#15.1
@Test("viewer-window#15.1: choosing Evidence reads and lists the index, every row closed, and opening rows leaves the open folders as they were")
func evListShowsIndex() async {
    let h = await FullHarness.evidenceProject()
    #expect(h.model.evidence == .notRead, "clause 15.1: instrument fault: expected .notRead before Evidence is chosen, got \(describe(h.model.evidence))")
    h.model.setFolder("specs", expanded: true)
    let folders = h.model.expandedFolders
    h.model.sidebarMode = .evidence
    _ = await waitUntil(clause: "15.1", "evidence is .read; it is \(describe(h.model.evidence))") { h.model.evidence == .read(EvidenceSample.index) }
    #expect(h.model.evidence == .read(EvidenceSample.index), "clause 15.1: expected .read(the reader's index), got \(describe(h.model.evidence))")
    #expect(h.model.expandedEvidence == [], "clause 15.1: expected every row closed, got \(h.model.expandedEvidence.sorted())")
    #expect(h.evidence.indexFolders == ["/tmp/P"], "clause 15.1: expected the index read once, for /tmp/P, got \(h.evidence.indexFolders)")
    h.model.setEvidenceRow("a", expanded: true)
    h.model.setEvidenceRow("a#1.1", expanded: true)
    #expect(h.model.expandedEvidence == ["a", "a#1.1"], "clause 15.1: expected {a, a#1.1} open, got \(h.model.expandedEvidence.sorted())")
    #expect(h.model.expandedFolders == folders, "clause 15.1: expected expandedFolders as it was \(folders.sorted()), got \(h.model.expandedFolders.sorted())")
}

// clear-clause: viewer-window#15.1
@Test("viewer-window#15.1: a row closes alone, and which rows are open is kept while the window stays open")
func evListRowsKept() async {
    let h = await FullHarness.evidenceProject()
    await h.chooseEvidence(clause: "15.1")
    h.model.setEvidenceRow("a", expanded: true)
    h.model.setEvidenceRow("a#1.1", expanded: true)
    h.model.setEvidenceRow("b", expanded: true)
    h.model.setEvidenceRow("a", expanded: false)
    #expect(h.model.expandedEvidence == ["a#1.1", "b"], "clause 15.1: closing a spec: expected {a#1.1, b}, got \(h.model.expandedEvidence.sorted())")
    h.model.setEvidenceRow("a", expanded: true)
    h.model.sidebarMode = .files
    h.model.sidebarMode = .search
    h.model.sidebarMode = .evidence
    await h.waitIndexReadings(2, clause: "15.1")
    await h.model.windowDidBecomeKey().value
    #expect(h.model.expandedEvidence == ["a", "a#1.1", "b"], "clause 15.1: after leaving Evidence, coming back and a second reading: expected {a, a#1.1, b} still open, got \(h.model.expandedEvidence.sorted())")
    await h.model.select("README.md").value
    await h.model.newTab().value
    #expect(h.model.expandedEvidence == ["a", "a#1.1", "b"], "clause 15.1: after showing a file and a new tab: expected the rows as they were, got \(h.model.expandedEvidence.sorted())")
}

// clear-clause: viewer-window#15.1
@Test("viewer-window#15.1: property: any run of opening and closing rows agrees with a plain set, apart from the open folders")
func evListRowsProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 151)
    let ids = ["a", "b", "a#1.1", "b#2.1", "b#2.2", "nope"]
    for round in 0..<100 {
        let h = await FullHarness.evidenceProject()
        await h.chooseEvidence(clause: "15.1")
        h.model.setFolder("specs", expanded: true)
        let folders = h.model.expandedFolders
        var expected: Set<String> = []
        var trace: [String] = []
        for _ in 0..<12 {
            let id = ids.randomElement(using: &rng)!, expanded = Bool.random(using: &rng)
            trace.append("\(id)=\(expanded)")
            h.model.setEvidenceRow(id, expanded: expanded)
            expected = ViewerOracle.setFolder(expected, id, expanded: expanded)
        }
        #expect(h.model.expandedEvidence == expected, "clause 15.1: round \(round): after \(trace): expected \(expected.sorted()), got \(h.model.expandedEvidence.sorted()) \(seedNote(rng))")
        #expect(h.model.expandedFolders == folders, "clause 15.1: round \(round): expected expandedFolders \(folders.sorted()), got \(h.model.expandedFolders.sorted()) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#15.1
@Test("viewer-window#15.1: property: whatever index the reader gives, the section shows it as read")
func evListIndexProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 1510)
    for round in 0..<100 {
        let index = EvidenceSample.randomIndex(&rng)
        let h = await FullHarness.evidenceProject(evidence: EvidenceSample.reader(index: index))
        await h.chooseEvidence(clause: "15.1")
        #expect(h.model.evidence == .read(index), "clause 15.1: round \(round): expected .read(the reader's index, specs \(index.specs.map(\.name))), got \(describe(h.model.evidence)) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#15.1
@Test("viewer-window#15.1: while the index is read for the first time the section shows that it is reading")
func evListReading() async {
    let evidence = EvidenceSample.reader()
    evidence.holdIndex()
    let h = await FullHarness.evidenceProject(evidence: evidence)
    h.model.sidebarMode = .evidence
    await h.waitIndexReadings(1, clause: "15.1")
    #expect(h.model.evidence == .reading, "clause 15.1: while the first reading is held: expected .reading, got \(describe(h.model.evidence))")
    evidence.releaseIndex()
    _ = await waitUntil(clause: "15.1", "evidence is .read once the reading is released; it is \(describe(h.model.evidence))") { h.model.evidence == .read(EvidenceSample.index) }
    #expect(h.model.evidence == .read(EvidenceSample.index), "clause 15.1: once released: expected .read(the index), got \(describe(h.model.evidence))")
}

// clear-clause: viewer-window#15.1
@Test("viewer-window#15.1: when the index can't be read the section says why")
func evListFailed() async {
    let evidence = EvidenceSample.reader()
    evidence.setIndex(.failure(.unreadable("Permission denied")))
    let h = await FullHarness.evidenceProject(evidence: evidence)
    h.model.sidebarMode = .evidence
    _ = await waitUntil(clause: "15.1", "evidence is .failed; it is \(describe(h.model.evidence))") {
        if case .failed = h.model.evidence { return true }
        return false
    }
    guard case .failed(let message) = h.model.evidence else {
        Issue.record("clause 15.1: expected .failed, got \(describe(h.model.evidence))")
        return
    }
    #expect((message.title + "\n" + message.text).contains("Permission denied"), "clause 15.1: expected a message holding \"Permission denied\", got \(describe(message))")
}

// clear-clause: viewer-window#15.1
// clear-needs: app
@Test("viewer-window#15.1: in the running app the CLEARView project's specs list, and viewer-window's clauses and 5.14's five tests open",
      .disabled("NOT RUN: needs app: with the CLEARView project open, choose Evidence: it lists evidence, help, markdown-view, project-files, view-options, viewer-window and web-content-safety, every row closed; open viewer-window: its clauses show from 1.1; open its 5.14: its five tests show"))
func evListInRunningApp() {}

// MARK: 15.11

// clear-clause: viewer-window#15.11
@Test("viewer-window#15.11: the index is read when Evidence is chosen and when the window becomes key while it shows Evidence, not otherwise")
func evReadAgain() async {
    let h = await FullHarness.evidenceProject()
    #expect(h.evidence.indexReadings == 0, "clause 15.11: instrument fault: expected no reading before Evidence is chosen, got \(h.evidence.indexReadings)")
    await h.model.windowDidBecomeKey().value
    #expect(h.evidence.indexReadings == 0, "clause 15.11: the window became key while showing Files: expected still 0 readings, got \(h.evidence.indexReadings)")
    h.model.sidebarMode = .evidence
    await h.waitIndexReadings(1, clause: "15.11")
    #expect(h.evidence.indexReadings == 1, "clause 15.11: choosing Evidence: expected 1 reading, got \(h.evidence.indexReadings)")
    await h.model.windowDidBecomeKey().value
    #expect(h.evidence.indexReadings == 2, "clause 15.11: the window became key while showing Evidence: expected 2 readings, got \(h.evidence.indexReadings)")
    h.model.sidebarMode = .files
    await h.model.windowDidBecomeKey().value
    #expect(h.evidence.indexReadings == 2, "clause 15.11: Files chosen, then the window became key: expected still 2 readings, got \(h.evidence.indexReadings)")
    h.model.sidebarMode = .search
    await h.model.windowDidBecomeKey().value
    #expect(h.evidence.indexReadings == 2, "clause 15.11: Search chosen, then the window became key: expected still 2 readings, got \(h.evidence.indexReadings)")
    h.model.sidebarMode = .evidence
    await h.waitIndexReadings(3, clause: "15.11")
    #expect(h.evidence.indexReadings == 3, "clause 15.11: choosing Evidence again: expected 3 readings, got \(h.evidence.indexReadings)")
}

// clear-clause: viewer-window#15.11
@Test("viewer-window#15.11: until the index is read again the section shows what it read last, and then the new index")
func evReadAgainShowsLast() async {
    let evidence = EvidenceSample.reader()
    let h = await FullHarness.evidenceProject(evidence: evidence)
    await h.chooseEvidence(clause: "15.11")
    #expect(h.model.evidence == .read(EvidenceSample.index), "clause 15.11: instrument fault: expected the first index read, got \(describe(h.model.evidence))")
    let newer = EvidenceIndex(specs: [EvidenceSample.specB], records: .read)
    evidence.setIndex(newer)
    evidence.holdIndex()
    let again = h.model.windowDidBecomeKey()
    await h.waitIndexReadings(2, clause: "15.11")
    #expect(h.model.evidence == .read(EvidenceSample.index), "clause 15.11: while the second reading is held: expected the index read last, got \(describe(h.model.evidence))")
    evidence.releaseIndex()
    await again.value
    #expect(h.model.evidence == .read(newer), "clause 15.11: once the second reading is in: expected the new index, got \(describe(h.model.evidence))")
}

// clear-clause: viewer-window#15.11
// clear-needs: app
@Test("viewer-window#15.11: in the running app a test added in another app shows under its clause once the window is in front again",
      .disabled("NOT RUN: needs app: with Evidence shown for a demo CLEAR project, add a test that cites a clause to its tests in another app (Xcode), then come back to the CLEARView window: the test shows under that clause"))
func evReadAgainInRunningApp() {}
