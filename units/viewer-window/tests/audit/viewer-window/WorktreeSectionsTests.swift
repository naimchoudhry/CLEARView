import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract

// Requirement 12 (12.15: the sections also in a linked worktree that shows its main checkout's) and Requirement 18, clauses
// 18.6 (the main checkout's Evidence and Tasks), 18.7 (the line that starts them) and 18.8 (for reading only). `/tmp/W` is the
// linked worktree, `/tmp/P` its main checkout; `WorktreeSample.reader()` gives each its own index and tasks list.

private let plainFiles = ["README.md"]
private let sections: [ViewerSidebarMode] = [.files, .evidence, .tasks, .search]
private let noSections: [ViewerSidebarMode] = [.files, .search]

/// `/tmp/W` open listing `files`, with the worktrees read.
@MainActor
private func openW(_ evidence: FakeEvidence, files: [String] = plainFiles, clear: FakeClear? = nil, clause: String) async -> FullHarness? {
    let h = FullHarness(evidence: evidence, clear: clear)
    await h.openFolder(url("/tmp/W"), files: files)
    guard await h.waitWorktreeQuestions(1, clause: clause) else { return nil }
    await h.waitUntilAnswered(clause: clause)
    return h
}

extension FullHarness {
    /// Waits until every question about worktrees has been answered and the model has acted on it.
    @MainActor
    func waitUntilAnswered(clause: String) async {
        _ = await waitUntil(clause: clause, "every worktree question answered; \(evidence.worktreeAnswers) of \(evidence.worktreeQuestions.count)") {
            evidence.worktreeAnswers >= evidence.worktreeQuestions.count
        }
        await settleBriefly(50)
    }
}

// MARK: 12.15

// clear-clause: viewer-window#12.15
@Test("viewer-window#12.15: example: in a linked worktree that isn't a CLEAR project, whose main checkout is one, the sidebar offers Evidence and Tasks; when the main checkout stops being one it goes back to Files",
      .timeLimit(.minutes(1)))
func sectionsWorktreeOffersAndLeaves() async {
    let evidence = WorktreeSample.reader()
    guard let h = await openW(evidence, clause: "12.15") else { return }
    #expect(await waitUntil(clause: "12.15", "sidebarModes became \(sections); they are \(h.model.sidebarModes)") { h.model.sidebarModes == sections },
            "clause 12.15: opening /tmp/W: expected sidebarModes \(sections), got \(h.model.sidebarModes)")
    h.model.sidebarMode = .tasks
    #expect(h.model.sidebarMode == .tasks, "clause 12.15: expected .tasks after choosing it, got \(h.model.sidebarMode)")
    evidence.setWorktrees(WorktreeSample.checkoutList(mainIsCLEAR: false), for: "/tmp/W")
    await h.model.windowDidBecomeKey().value
    #expect(h.model.sidebarModes == noSections, "clause 12.15: /tmp/P no longer a CLEAR project: expected sidebarModes \(noSections), got \(h.model.sidebarModes)")
    #expect(h.model.sidebarMode == .files, "clause 12.15: expected the window back on Files, got \(h.model.sidebarMode)")
}

// clear-clause: viewer-window#12.15
@Test("viewer-window#12.15: showing Evidence from the main checkout, the window goes back to Files when it stops showing its main checkout's",
      .timeLimit(.minutes(1)))
func sectionsWorktreeLeavesFromEvidence() async {
    let evidence = WorktreeSample.reader()
    guard let h = await openW(evidence, clause: "12.15") else { return }
    h.model.sidebarMode = .evidence
    #expect(h.model.sidebarMode == .evidence, "clause 12.15: expected .evidence after choosing it, got \(h.model.sidebarMode)")
    evidence.setWorktrees([], for: "/tmp/W")
    await h.model.windowDidBecomeKey().value
    #expect(h.model.sidebarModes == noSections && h.model.sidebarMode == .files, "clause 12.15: no worktrees any more: expected [.files, .search] on .files, got \(h.model.sidebarModes) on \(h.model.sidebarMode)")
}

// clear-clause: viewer-window#12.15
@Test("viewer-window#12.15: showing the main checkout's Evidence or Tasks, opening a folder or a single file that has none goes back to Files",
      .timeLimit(.minutes(1)))
func sectionsWorktreeOpeningOther() async {
    for shown in [ViewerSidebarMode.evidence, .tasks] {
        let evidence = WorktreeSample.reader()
        guard let h = await openW(evidence, clause: "12.15") else { return }
        h.model.sidebarMode = shown
        await h.openFolder(url("/tmp/Q"), files: plainFiles)
        #expect(h.model.sidebarModes == noSections && h.model.sidebarMode == .files, "clause 12.15: showing \(shown), opening /tmp/Q: expected [.files, .search] on .files, got \(h.model.sidebarModes) on \(h.model.sidebarMode)")
        #expect(h.model.sectionsCheckout == nil, "clause 12.15: /tmp/Q open: expected sectionsCheckout nil, got \(describe(h.model.sectionsCheckout?.folder.path))")
        guard let h2 = await openW(WorktreeSample.reader(), clause: "12.15") else { return }
        h2.model.sidebarMode = shown
        let note = url("/tmp/N/notes.md")
        h2.scanner.gate.set(note, .success(TreeOracle.singleFileTree(folder: url("/tmp/N"), fileName: "notes.md")))
        await h2.model.open([note]).value
        #expect(h2.model.sidebarModes == noSections && h2.model.sidebarMode == .files, "clause 12.15: showing \(shown), opening a single file: expected [.files, .search] on .files, got \(h2.model.sidebarModes) on \(h2.model.sidebarMode)")
    }
}

// clear-clause: viewer-window#12.15
@Test("viewer-window#12.15: must not: offer Evidence or Tasks in a worktree whose tree lacks clear/rules.md while its main checkout isn't a CLEAR project, or before the worktrees were read",
      .timeLimit(.minutes(1)))
func sectionsWorktreeNotOffered() async {
    // Before the reader answers.
    let held = WorktreeSample.reader()
    held.holdWorktrees(for: "/tmp/W")
    let early = FullHarness(evidence: held)
    await early.openFolder(url("/tmp/W"), files: plainFiles)
    guard await early.waitWorktreeQuestions(1, clause: "12.15") else { return }
    #expect(early.model.sidebarModes == noSections, "clause 12.15: before the worktrees are read: expected [.files, .search], got \(early.model.sidebarModes)")
    early.model.sidebarMode = .evidence
    #expect(early.model.sidebarMode == .files, "clause 12.15: before the worktrees are read, choosing Evidence: expected .files as it was, got \(early.model.sidebarMode)")
    held.releaseWorktrees(for: "/tmp/W")
    // The main checkout isn't a CLEAR project.
    let evidence = WorktreeSample.reader(list: WorktreeSample.checkoutList(mainIsCLEAR: false))
    guard let h = await openW(evidence, clause: "12.15") else { return }
    #expect(h.model.sidebarModes == noSections, "clause 12.15: the main checkout not a CLEAR project: expected [.files, .search], got \(h.model.sidebarModes)")
    h.model.sidebarMode = .evidence
    #expect(h.model.sidebarMode == .files, "clause 12.15: choosing Evidence: expected .files as it was, got \(h.model.sidebarMode)")
    h.model.sidebarMode = .tasks
    #expect(h.model.sidebarMode == .files, "clause 12.15: choosing Tasks: expected .files as it was, got \(h.model.sidebarMode)")
    #expect(evidence.indexReadings == 0 && evidence.taskReadings == 0, "clause 12.15: expected no index or list read, read the index \(evidence.indexReadings) and the list \(evidence.taskReadings) time(s)")
}

// MARK: 18.6

// clear-clause: viewer-window#18.6
@Test("viewer-window#18.6: example: /tmp/W, a linked worktree whose tree lists only README.md, shows its main checkout /tmp/P's Evidence and Tasks, and the reader is asked for no index or list of /tmp/W",
      .timeLimit(.minutes(1)))
func checkoutShown() async {
    let evidence = WorktreeSample.reader()
    guard let h = await openW(evidence, clause: "18.6") else { return }
    guard await h.waitSectionsCheckout(WorktreeSample.mainCheckout, clause: "18.6") else { return }
    h.model.sidebarMode = .evidence
    #expect(await waitUntil(clause: "18.6", "evidence became /tmp/P's index; it is \(describe(h.model.evidence))") { h.model.evidence == .read(WorktreeSample.indexOfP) },
            "clause 18.6: Evidence: expected /tmp/P's index, got \(describe(h.model.evidence))")
    h.model.sidebarMode = .tasks
    #expect(await h.waitTasks(.read(WorktreeSample.listOfP), clause: "18.6"), "clause 18.6: Tasks: expected /tmp/P's list, got \(describe(h.model.tasks))")
    #expect(!evidence.indexWasRead(of: "/tmp/W"), "clause 18.6: expected the reader asked for no index of /tmp/W, asked for \(evidence.indexFolders)")
    #expect(!evidence.tasksWereRead(of: "/tmp/W"), "clause 18.6: expected the reader asked for no list of /tmp/W, asked for \(evidence.taskFolders)")
}

// clear-clause: viewer-window#18.6
@Test("viewer-window#18.6: the main checkout's index and list are read as an opened project's are: again when Evidence or Tasks is chosen and when the window becomes key, from the main checkout's folder",
      .timeLimit(.minutes(1)))
func checkoutReadAsOpenedProjects() async {
    let evidence = WorktreeSample.reader()
    guard let h = await openW(evidence, clause: "18.6") else { return }
    h.model.sidebarMode = .evidence
    guard await h.waitIndexReadings(1, clause: "18.6") else { return }
    await h.model.windowDidBecomeKey().value
    #expect(evidence.indexFolders == ["/tmp/P", "/tmp/P"], "clause 18.6: Evidence shown, the window becoming key: expected the index read twice, for /tmp/P; got \(evidence.indexFolders)")
    h.model.sidebarMode = .tasks
    guard await h.waitTaskReadings(1, clause: "18.6") else { return }
    await h.model.windowDidBecomeKey().value
    #expect(evidence.taskFolders == ["/tmp/P", "/tmp/P"], "clause 18.6: Tasks shown, the window becoming key: expected the list read twice, for /tmp/P; got \(evidence.taskFolders)")
}

// clear-clause: viewer-window#18.6
@Test("viewer-window#18.6: example: with /tmp/W's tree listing clear/rules.md, sectionsCheckout is nil and Evidence lists the index the reader gives for /tmp/W",
      .timeLimit(.minutes(1)))
func checkoutOwnProjectShowsOwn() async {
    let evidence = WorktreeSample.reader()
    guard let h = await openW(evidence, files: EvidenceSample.files, clause: "18.6") else { return }
    #expect(h.model.sectionsCheckout == nil, "clause 18.6: /tmp/W's tree lists clear/rules.md: expected sectionsCheckout nil, got \(describe(h.model.sectionsCheckout?.folder.path))")
    h.model.sidebarMode = .evidence
    #expect(await waitUntil(clause: "18.6", "evidence became /tmp/W's index; it is \(describe(h.model.evidence))") { h.model.evidence == .read(WorktreeSample.indexOfW) },
            "clause 18.6: Evidence: expected /tmp/W's index, got \(describe(h.model.evidence))")
    #expect(!evidence.indexWasRead(of: "/tmp/P"), "clause 18.6: must not show the main checkout's: expected no index read of /tmp/P, read for \(evidence.indexFolders)")
}

// clear-clause: viewer-window#18.6
@Test("viewer-window#18.6: must not: show another linked worktree's Evidence and Tasks, even one that is a CLEAR project",
      .timeLimit(.minutes(1)))
func checkoutNeverAnotherLinked() async {
    let other = WorktreeSample.worktree("/tmp/X", .branch("x"), clear: true)
    // With a main checkout that is a CLEAR project, it is the main checkout's that shows.
    let withMain = WorktreeSample.reader(list: WorktreeSample.checkoutList() + [other])
    guard let h = await openW(withMain, clause: "18.6") else { return }
    #expect(h.model.sectionsCheckout == WorktreeSample.mainCheckout, "clause 18.6: expected the main checkout /tmp/P, got \(describe(h.model.sectionsCheckout?.folder.path))")
    // With no main checkout, nothing shows.
    let bare = WorktreeSample.reader(list: [WorktreeSample.worktree("/tmp/W", .branch("fix"), askedAbout: true), other])
    guard let g = await openW(bare, clause: "18.6") else { return }
    #expect(g.model.sectionsCheckout == nil, "clause 18.6: no main checkout, another worktree a CLEAR project: expected sectionsCheckout nil, got \(describe(g.model.sectionsCheckout?.folder.path))")
    #expect(g.model.sidebarModes == noSections, "clause 18.6: no main checkout, another worktree a CLEAR project: expected [.files, .search], got \(g.model.sidebarModes)")
}

// clear-clause: viewer-window#18.6
@Test("viewer-window#18.6: must not: ask the reader for the index or the list of the opened folder while its main checkout's show",
      .timeLimit(.minutes(1)))
func checkoutNeverAsksOpenedFolder() async {
    let evidence = WorktreeSample.reader()
    guard let h = await openW(evidence, clause: "18.6") else { return }
    for mode in [ViewerSidebarMode.evidence, .tasks, .files, .evidence, .tasks] {
        h.model.sidebarMode = mode
        await h.model.windowDidBecomeKey().value
    }
    await settleBriefly()
    #expect(!evidence.indexWasRead(of: "/tmp/W") && !evidence.tasksWereRead(of: "/tmp/W"),
            "clause 18.6: expected no reading for /tmp/W, got indexes \(evidence.indexFolders) and lists \(evidence.taskFolders)")
}

// clear-clause: viewer-window#18.6
@Test("viewer-window#18.6: example: sectionsCheckout is nil and sidebarModes is [.files, .search] for the main checkout itself, for a main checkout that isn't a CLEAR project, for no main checkout, and for no worktrees",
      .timeLimit(.minutes(1)))
func checkoutNilCases() async {
    let cases: [(String, [EvidenceWorktree], String)] = [
        ("/tmp/P itself open, its tree not listing clear/rules.md",
         [WorktreeSample.worktree("/tmp/P", .branch("develop"), main: true, askedAbout: true, clear: true)], "/tmp/P"),
        ("/tmp/W open, the reader giving /tmp/P as not a CLEAR project", WorktreeSample.checkoutList(mainIsCLEAR: false), "/tmp/W"),
        ("/tmp/W open, the reader giving no main checkout", WorktreeSample.checkoutList(main: false), "/tmp/W"),
        ("/tmp/W open, the reader giving no worktrees", [], "/tmp/W")]
    for (what, list, folder) in cases {
        let evidence = WorktreeSample.reader()
        evidence.setWorktrees(list, for: folder)
        let h = FullHarness(evidence: evidence)
        await h.openFolder(url(folder), files: plainFiles)
        guard await h.waitWorktreeQuestions(1, clause: "18.6") else { return }
        await h.waitUntilAnswered(clause: "18.6")
        guard await h.waitWorktrees(list, clause: "18.6") else { return }
        #expect(h.model.sectionsCheckout == nil, "clause 18.6: \(what): expected sectionsCheckout nil, got \(describe(h.model.sectionsCheckout?.folder.path))")
        #expect(h.model.sidebarModes == noSections, "clause 18.6: \(what): expected sidebarModes \(noSections), got \(h.model.sidebarModes)")
    }
}

// MARK: 18.7

// clear-clause: viewer-window#18.7
@Test("viewer-window#18.7: the Open button opens the main checkout in a new window, as choosing a worktree does (18.4)",
      .timeLimit(.minutes(1)))
func openButtonOpensMainCheckout() async {
    let w = WindowsHarness()
    w.prepare = { $0.stage(folder: url("/tmp/P"), files: EvidenceSample.files) }
    w.makeHarness = { FullHarness(evidence: WorktreeSample.reader()) }
    w.windows.appDidFinishLaunching()
    let front = w.windows.modelForNewWindow()
    guard let h = w.harness(front) else { return }
    await h.openFolder(url("/tmp/W"), files: plainFiles)
    w.windows.activate(front)
    guard await h.waitSectionsCheckout(WorktreeSample.mainCheckout, clause: "18.7"), let checkout = front.sectionsCheckout else { return }
    guard await finishes(w.windows.openWorktree(checkout), clause: "18.7", "openWorktree(sectionsCheckout)") else { return }
    #expect(w.windows.models.count == 2, "clause 18.7: expected a new window for the main checkout, models hold \(w.windows.models.count)")
    guard w.windows.models.count == 2 else { return }
    let opened = w.windows.models[1]
    guard case .open(let tree) = opened.state else {
        Issue.record("clause 18.7: expected the new window to show /tmp/P open, got \(describe(opened.state))")
        return
    }
    #expect(tree.root == url("/tmp/P"), "clause 18.7: expected /tmp/P in the new window, got root \(tree.root.path)")
    #expect(front.state == h.model.state && (front.sectionsCheckout == WorktreeSample.mainCheckout), "clause 18.7: expected the worktree's window unchanged")
    #expect(opened.sectionsCheckout == nil, "clause 18.7: expected the new window to show no main checkout's sections, got \(describe(opened.sectionsCheckout?.folder.path))")
}

// clear-clause: viewer-window#18.7
// clear-needs: app
@Test("viewer-window#18.7: while the window shows its main checkout's Evidence and Tasks, each section starts with a line, \"From \" and the main checkout's title, in the secondary colour and cut in its middle when it doesn't fit, and at its end an Open button with the help tag \"Open \" and the folder's path; with no main checkout's sections the sections show no such line",
      .disabled("NOT RUN: needs app: clone a demo CLEAR project, make a linked worktree from a commit before the project had clear/rules.md (`git worktree add <folder> <older commit>`) and open that worktree. Choose Evidence, then Tasks: each starts with a line reading \"From \", the main checkout's folder name, \" — \" and its branch, in grey; make the sidebar narrow: a long title is cut in its middle (an ellipsis between its start and end); at the end of the line an Open button, whose help tag reads \"Open \" and the main checkout's folder path. Open a folder that is a CLEAR project itself: its Evidence and Tasks start with no such line"))
func fromLine() {}

// clear-clause: viewer-window#18.7
// clear-needs: app
@Test("viewer-window#18.7: must not: the line is a row of a list: it can't be selected, and the arrow keys pass over it",
      .disabled("NOT RUN: needs app: in the worktree of 18.7's check, with the Evidence list focused, press the Up and Down arrow keys over the list's first and last rows: the line \"From …\" is never selected or highlighted and the keys move only between the list's rows; the same in Tasks; clicking the line's text selects nothing"))
func fromLineNotARow() {}

// clear-clause: viewer-window#18.7
// clear-needs: app
@Test("viewer-window#18.7: example: in the running app, a worktree made before the project had clear/rules.md shows four symbols in the pill, \"From …\" lines with an Open button, and Open opens the clone; a worktree of the newest commit shows its own with no line",
      .disabled("NOT RUN: needs app: with a clone of a demo CLEAR project open in a linked worktree made from a commit before the project had clear/rules.md, the sidebar's pill holds four symbols; Evidence and Tasks each start with \"From \", the clone's folder's name, \" — \" and its branch, in grey, with an Open button, above the clone's specs and tasks; Open opens the clone in a new window, which shows no such line. A worktree made from the clone's newest commit shows its own Evidence and Tasks, with no such line"))
func fromLineExample() {}

// MARK: 18.8

/// `/tmp/W` open, the main checkout's Tasks shown and read; `clear` allows `allowed`.
@MainActor
private func readingOnly(allowed: [String] = [], outOfDate: Bool = false, clause: String = "18.8") async -> FullHarness? {
    let evidence = WorktreeSample.reader(outOfDate: outOfDate)
    let clear = FakeClear(allowing: allowed)
    guard let h = await openW(evidence, clear: clear, clause: clause) else { return nil }
    guard await h.waitSectionsCheckout(WorktreeSample.mainCheckout, clause: clause) else { return nil }
    guard await h.chooseTasks(clause: clause) else { return nil }
    return h
}

private let task = WorktreeSample.listOfP.tasks[0]

// clear-clause: viewer-window#18.8
@Test("viewer-window#18.8: example: showEvidence, showTask, refreshTasks() and checkClearCapabilities() leave the tabs as they were, run nothing and ask nothing; windowDidBecomeKey() with the list out of date and both projects allowed reads the list again and still runs nothing",
      .timeLimit(.minutes(1)))
func readingOnlyExample() async {
    guard let h = await readingOnly(allowed: ["/tmp/P", "/tmp/W"], outOfDate: true) else { return }
    let clear = h.clear
    let tabs = h.model.tabs, detail = h.model.detail
    #expect(clear.everyRun.isEmpty, "clause 18.8: choosing Tasks with the list out of date and both allowed: expected nothing run, got \(clear.everyArguments)")
    guard await finishes(h.model.showEvidence(.spec("a")), clause: "18.8", "showEvidence") else { return }
    guard await finishes(h.model.showTask(task), clause: "18.8", "showTask") else { return }
    guard await finishes(h.model.refreshTasks(), clause: "18.8", "refreshTasks()") else { return }
    guard await finishes(h.model.checkClearCapabilities(), clause: "18.8", "checkClearCapabilities()") else { return }
    #expect(h.model.tabs == tabs && h.model.detail == detail, "clause 18.8: expected the tabs as they were (\(describe(tabs))), got \(describe(h.model.tabs))")
    #expect(clear.everyRun.isEmpty, "clause 18.8: expected the runner to have run nothing, got \(clear.everyArguments)")
    #expect(h.model.clearPermissionQuestion == nil, "clause 18.8: expected no permission question, got \(describe(h.model.clearPermissionQuestion))")
    let readings = h.evidence.taskReadings
    guard await finishes(h.model.windowDidBecomeKey(), clause: "18.8", "windowDidBecomeKey()") else { return }
    #expect(h.evidence.taskReadings == readings + 1, "clause 18.8: windowDidBecomeKey() with the list out of date: expected the list read again (\(readings + 1) readings), got \(h.evidence.taskReadings)")
    #expect(h.evidence.taskFolders.allSatisfy { $0 == "/tmp/P" }, "clause 18.8: expected every reading for /tmp/P, got \(h.evidence.taskFolders)")
    #expect(clear.everyRun.isEmpty, "clause 18.8: windowDidBecomeKey(): expected the runner to have run nothing, got \(clear.everyArguments)")
}

// clear-clause: viewer-window#18.8
@Test("viewer-window#18.8: rows of the Evidence list open and close as elsewhere",
      .timeLimit(.minutes(1)))
func readingOnlyRowsOpenAndClose() async {
    let evidence = WorktreeSample.reader()
    guard let h = await openW(evidence, clause: "18.8"), await h.waitSectionsCheckout(WorktreeSample.mainCheckout, clause: "18.8") else { return }
    h.model.sidebarMode = .evidence
    guard await waitUntil(clause: "18.8", "evidence read", { h.model.evidence == .read(WorktreeSample.indexOfP) }) else { return }
    h.model.setEvidenceRow("a", expanded: true)
    #expect(h.model.expandedEvidence.contains("a"), "clause 18.8: opening a's row: expected it in expandedEvidence, got \(h.model.expandedEvidence.sorted())")
    h.model.setEvidenceRow("a#1.1", expanded: true)
    #expect(h.model.expandedEvidence.contains("a#1.1"), "clause 18.8: opening a#1.1's row: expected it in expandedEvidence, got \(h.model.expandedEvidence.sorted())")
    h.model.setEvidenceRow("a#1.1", expanded: false)
    h.model.setEvidenceRow("a", expanded: false)
    #expect(h.model.expandedEvidence.isEmpty, "clause 18.8: closing both rows: expected none open, got \(h.model.expandedEvidence.sorted())")
}

// clear-clause: viewer-window#18.8
@Test("viewer-window#18.8: choosing a row of the Evidence list, by a click, a ⌘-click or a double-click, shows nothing in a tab and reads no document of the main checkout",
      .timeLimit(.minutes(1)))
func readingOnlyEvidenceRowsShowNothing() async {
    let evidence = WorktreeSample.reader()
    guard let h = await openW(evidence, clause: "18.8"), await h.waitSectionsCheckout(WorktreeSample.mainCheckout, clause: "18.8") else { return }
    h.model.sidebarMode = .evidence
    guard await waitUntil(clause: "18.8", "evidence read", { h.model.evidence == .read(WorktreeSample.indexOfP) }) else { return }
    let tabs = h.model.tabs, detail = h.model.detail, reads = h.reader.gate.calls
    let test = EvidenceSample.t2
    let rows: [ViewerEvidenceRow] = [.spec("a"), .clause(spec: "a", id: "1.1"), .test(test)]
    for row in rows {
        guard await finishes(h.model.showEvidence(row), clause: "18.8", "showEvidence(\(row))"),
              await finishes(h.model.openEvidenceInNewTab(row), clause: "18.8", "openEvidenceInNewTab(\(row))"),
              await finishes(h.model.openEvidenceInNewTabFromDoubleClick(row), clause: "18.8", "openEvidenceInNewTabFromDoubleClick(\(row))") else { return }
        #expect(h.model.tabs == tabs && h.model.detail == detail, "clause 18.8: row \(row): expected the tabs as they were (\(describe(tabs))), got \(describe(h.model.tabs))")
    }
    #expect(h.evidence.fileCalls.isEmpty, "clause 18.8: expected no evidence file read, read \(h.evidence.fileCalls)")
    #expect(h.reader.gate.calls == reads, "clause 18.8: expected no document read of the worktree's folder or the main checkout's, got \(h.reader.gate.calls) after \(reads)")
}

// clear-clause: viewer-window#18.8
@Test("viewer-window#18.8: choosing a task, by a click, a ⌘-click or a double-click, or showing an observation, shows nothing in a tab",
      .timeLimit(.minutes(1)))
func readingOnlyTasksShowNothing() async {
    guard let h = await readingOnly() else { return }
    let tabs = h.model.tabs, detail = h.model.detail, reads = h.reader.gate.calls
    guard await finishes(h.model.showTask(task), clause: "18.8", "showTask"),
          await finishes(h.model.openTaskInNewTab(task), clause: "18.8", "openTaskInNewTab"),
          await finishes(h.model.openTaskInNewTabFromDoubleClick(task), clause: "18.8", "openTaskInNewTabFromDoubleClick"),
          await finishes(h.model.showObservation("1.1", in: "specs/a/observations.md"), clause: "18.8", "showObservation"),
          await finishes(h.model.openObservationInNewTab("1.1", in: "specs/a/observations.md"), clause: "18.8", "openObservationInNewTab") else { return }
    #expect(h.model.tabs == tabs && h.model.detail == detail, "clause 18.8: expected the tabs as they were (\(describe(tabs))), got \(describe(h.model.tabs))")
    #expect(h.evidence.fileCalls.isEmpty, "clause 18.8: expected no evidence file read, read \(h.evidence.fileCalls)")
    #expect(h.reader.gate.calls == reads, "clause 18.8: expected no document read, got \(h.reader.gate.calls) after \(reads)")
}

// clear-clause: viewer-window#18.8
@Test("viewer-window#18.8: the model runs no clear/bin/clear there, for a click on a task's action, a refresh, by itself or to check what the command offers, and asks to allow none",
      .timeLimit(.minutes(1)))
func readingOnlyRunsNothing() async {
    for allowed in [[String](), ["/tmp/P", "/tmp/W"]] {
        guard let h = await readingOnly(allowed: allowed, outOfDate: true) else { return }
        let action = TaskSample.approve
        guard await finishes(h.model.perform(action, of: task, note: nil), clause: "18.8", "perform"),
              await finishes(h.model.refreshTasks(), clause: "18.8", "refreshTasks()"),
              await finishes(h.model.checkClearCapabilities(), clause: "18.8", "checkClearCapabilities()") else { return }
        await settleBriefly()
        #expect(h.clear.everyRun.isEmpty, "clause 18.8: allowed \(allowed): expected nothing run, got \(h.clear.everyArguments)")
        #expect(h.model.clearPermissionQuestion == nil, "clause 18.8: allowed \(allowed): expected no permission question, got \(describe(h.model.clearPermissionQuestion))")
        #expect(h.model.runningTask == nil && h.model.waitingTasks.isEmpty && !h.model.isRefreshingTasks, "clause 18.8: allowed \(allowed): expected nothing running or waiting, got running \(describe(h.model.runningTask)), waiting \(h.model.waitingTasks), refreshing \(h.model.isRefreshingTasks)")
    }
}

// clear-clause: viewer-window#18.8
@Test("viewer-window#18.8: must not: run the main checkout's clear/bin/clear from the worktree's window, whatever the sidebar shows and whenever the window becomes key",
      .timeLimit(.minutes(1)))
func readingOnlyNeverRunsMainsCommand() async {
    guard let h = await readingOnly(allowed: ["/tmp/P", "/tmp/W"], outOfDate: true) else { return }
    for mode in [ViewerSidebarMode.evidence, .files, .search, .tasks] {
        h.model.sidebarMode = mode
        await h.model.windowDidBecomeKey().value
    }
    await settleBriefly()
    #expect(h.clear.everyRun.isEmpty, "clause 18.8: expected no run in /tmp/P or /tmp/W, got \(h.clear.everyRun.map { "\($0.folder): \($0.arguments)" })")
}

// clear-clause: viewer-window#18.8
// clear-needs: app
@Test("viewer-window#18.8: the Tasks section shows its line saying how current the list is without the Refresh button; no task has buttons that carry it out or show its observation, or a shortcut menu; where there is no list it says \"Open the main checkout to list what remains to be done\"",
      .disabled("NOT RUN: needs app: in 18.7's worktree, choose Tasks: the line saying how current the list is has no Refresh button; the tasks show no Approve, Pass, Fail, Run, Sign, Stop or Observed buttons, only the button that copies a command; a right-click on a task shows no shortcut menu. For a main checkout that has no clear/todo.json (delete it in a throwaway clone and come back to the window), the Tasks section says \"Open the main checkout to list what remains to be done\""))
func readingOnlyTasksLook() {}

// clear-clause: viewer-window#18.8
// clear-needs: app
@Test("viewer-window#18.8: example: in the running app, in 18.7's worktree, clicking a spec, a clause, a test and a task changes nothing in the tab, and in the clone's own window each of them works as before",
      .disabled("NOT RUN: needs app: in 18.7's worktree, click a spec, a clause, a test and a task: the tab shows what it showed before; the Tasks section shows how current the list is with no Refresh button, and its tasks show no buttons but the one that copies a command; in the clone's own window, opened with Open, each of them works as before"))
func readingOnlyExampleByHand() {}
