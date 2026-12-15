import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract

// Requirement 18, clauses 18.1 (the worktrees the window holds) and 18.2 (how a worktree is named). The evidence reader is
// `FakeEvidence`, which gives chosen worktrees per folder, can hold an answer back, and records what it is asked.

private let list = WorktreeSample.pList
private let listWithFix = WorktreeSample.pListWithFix
private let clearFiles = EvidenceSample.files

private func randomWorktree(_ rng: inout SplitMix64, _ n: Int) -> EvidenceWorktree {
    let name = EvidenceSample.randomWord(&rng, letters: "abcdefghijklmnopqrstuvwxyz éü-_ 0123456789")
    let head = WorktreeSample.heads.randomElement(using: &rng)!
    return WorktreeSample.worktree("/tmp/\(name)\(n)", head, main: n == 0, askedAbout: n == 0,
                                   missing: Bool.random(using: &rng), clear: Bool.random(using: &rng))
}

private func randomWorktrees(_ rng: inout SplitMix64) -> [EvidenceWorktree] {
    (0..<Int.random(in: 0...5, using: &rng)).map { randomWorktree(&rng, $0) }
}

// MARK: 18.1

// clear-clause: viewer-window#18.1
@Test("viewer-window#18.1: example: opening a folder asks for its worktrees once and holds them; each time the window becomes the key window they are read again, and what was read stays until then",
      .timeLimit(.minutes(1)))
func wtOpenAndKey() async {
    let evidence = FakeEvidence()
    evidence.setWorktrees(list, for: "/tmp/P")
    let h = FullHarness(evidence: evidence)
    await h.openFolder(url("/tmp/P"), files: ["README.md"])
    guard await h.waitWorktrees(list, clause: "18.1") else { return }
    #expect(evidence.worktreeQuestions == ["/tmp/P"], "clause 18.1: opening /tmp/P: expected the reader asked once, for /tmp/P; got \(evidence.worktreeQuestions)")
    guard await finishes(h.model.windowDidBecomeKey(), clause: "18.1", "windowDidBecomeKey()") else { return }
    #expect(evidence.worktreeQuestions == ["/tmp/P", "/tmp/P"], "clause 18.1: windowDidBecomeKey(): expected the reader asked twice, got \(evidence.worktreeQuestions)")
    evidence.setWorktrees(listWithFix, for: "/tmp/P")
    #expect(h.model.worktrees == list, "clause 18.1: before the window becomes key again: expected worktrees to hold what was read last \(list.map(\.folder.path)), got \(h.model.worktrees.map(\.folder.path))")
    guard await finishes(h.model.windowDidBecomeKey(), clause: "18.1", "windowDidBecomeKey()") else { return }
    #expect(h.model.worktrees == listWithFix, "clause 18.1: after the reader gave /tmp/P-fix too: expected \(listWithFix.map(\.folder.path)), got \(h.model.worktrees.map(\.folder.path))")
}

// clear-clause: viewer-window#18.1
@Test("viewer-window#18.1: the worktrees are read when the window becomes the key window whatever the sidebar shows",
      .timeLimit(.minutes(1)))
func wtKeyWhateverSidebarShows() async {
    let evidence = EvidenceSample.reader()
    evidence.setWorktrees(list, for: "/tmp/P")
    let h = FullHarness(evidence: evidence)
    await h.openFolder(url("/tmp/P"), files: clearFiles)
    guard await h.waitWorktrees(list, clause: "18.1") else { return }
    var expected = list
    for mode in [ViewerSidebarMode.files, .search, .evidence, .tasks] {
        h.model.sidebarMode = mode
        #expect(h.model.sidebarMode == mode, "instrument fault: expected the sidebar to show \(mode), got \(h.model.sidebarMode)")
        expected = expected.count == list.count ? listWithFix : list
        evidence.setWorktrees(expected, for: "/tmp/P")
        guard await finishes(h.model.windowDidBecomeKey(), clause: "18.1", "windowDidBecomeKey() with the sidebar on \(mode)") else { return }
        #expect(h.model.worktrees == expected, "clause 18.1: the sidebar showing \(mode): expected worktrees \(expected.map(\.folder.path)), got \(h.model.worktrees.map(\.folder.path))")
    }
}

// clear-clause: viewer-window#18.1
@Test("viewer-window#18.1: example: opening another folder whose scan is held back leaves no worktrees, and a returning scan with none given leaves none",
      .timeLimit(.minutes(1)))
func wtOtherFolderLoading() async {
    let evidence = FakeEvidence()
    evidence.setWorktrees(list, for: "/tmp/P")
    let h = FullHarness(evidence: evidence)
    await h.openFolder(url("/tmp/P"), files: ["README.md"])
    guard await h.waitWorktrees(list, clause: "18.1") else { return }
    let q = url("/tmp/Q")
    h.stage(folder: q, files: ["README.md"])
    h.scanner.gate.hold(q)
    let opening = h.model.open([q])
    await h.waitScanned(q, clause: "18.1")
    #expect(h.model.worktrees.isEmpty, "clause 18.1: /tmp/Q loading: expected worktrees [], got \(h.model.worktrees.map(\.folder.path))")
    h.scanner.gate.release(q)
    await opening.value
    guard await h.waitWorktreeQuestions(2, clause: "18.1") else { return }
    await settleBriefly()
    #expect(h.model.worktrees.isEmpty, "clause 18.1: /tmp/Q opened, the reader giving none: expected worktrees [], got \(h.model.worktrees.map(\.folder.path))")
}

// clear-clause: viewer-window#18.1
@Test("viewer-window#18.1: must not: one folder's worktrees are held once another folder is opened or loading",
      .timeLimit(.minutes(1)))
func wtNeverAnotherFoldersWorktrees() async {
    let evidence = FakeEvidence()
    evidence.setWorktrees(list, for: "/tmp/P")
    let other = [WorktreeSample.worktree("/tmp/Q", .branch("main"), main: true, askedAbout: true)]
    evidence.setWorktrees(other, for: "/tmp/Q")
    let h = FullHarness(evidence: evidence)
    await h.openFolder(url("/tmp/P"), files: ["README.md"])
    guard await h.waitWorktrees(list, clause: "18.1") else { return }
    let q = url("/tmp/Q")
    h.stage(folder: q, files: ["README.md"])
    h.scanner.gate.hold(q)
    let opening = h.model.open([q])
    await h.waitScanned(q, clause: "18.1")
    #expect(h.model.worktrees.isEmpty, "clause 18.1: /tmp/Q loading: expected /tmp/P's worktrees dropped, got \(h.model.worktrees.map(\.folder.path))")
    await h.model.windowDidBecomeKey().value
    #expect(h.model.worktrees.isEmpty, "clause 18.1: /tmp/Q loading, the window becoming key: expected worktrees [], got \(h.model.worktrees.map(\.folder.path))")
    h.scanner.gate.release(q)
    await opening.value
    guard await h.waitWorktrees(other, clause: "18.1") else { return }
    #expect(!h.model.worktrees.contains { $0.folder.path.hasPrefix("/tmp/P") }, "clause 18.1: /tmp/Q open: expected none of /tmp/P's worktrees, got \(h.model.worktrees.map(\.folder.path))")
}

// clear-clause: viewer-window#18.1
@Test("viewer-window#18.1: example: a new model, a model whose open failed, and one with a single file open hold no worktrees, and windowDidBecomeKey() asks the reader for none",
      .timeLimit(.minutes(1)))
func wtNoFolderOpen() async {
    let fresh = FakeEvidence()
    let h = FullHarness(evidence: fresh)
    #expect(h.model.worktrees.isEmpty, "clause 18.1: a new model: expected worktrees [], got \(h.model.worktrees.map(\.folder.path))")
    await h.model.windowDidBecomeKey().value
    #expect(fresh.worktreeQuestions.isEmpty, "clause 18.1: a new model, windowDidBecomeKey(): expected the reader asked for none, asked \(fresh.worktreeQuestions)")

    let failedReader = FakeEvidence()
    failedReader.setWorktrees(list, for: "/tmp/Gone")
    let f = FullHarness(evidence: failedReader)
    let gone = url("/tmp/Gone")
    f.scanner.gate.set(gone, .failure(.notFound))
    await f.model.open([gone]).value
    await f.model.windowDidBecomeKey().value
    await settleBriefly()
    #expect(f.model.worktrees.isEmpty, "clause 18.1: a failed open: expected worktrees [], got \(f.model.worktrees.map(\.folder.path))")
    #expect(failedReader.worktreeQuestions.isEmpty, "clause 18.1: a failed open, windowDidBecomeKey(): expected the reader asked for none, asked \(failedReader.worktreeQuestions)")

    let singleReader = FakeEvidence()
    singleReader.setWorktrees(list, for: "/tmp/P")
    let s = FullHarness(evidence: singleReader)
    let note = url("/tmp/P/notes.md")
    s.scanner.gate.set(note, .success(TreeOracle.singleFileTree(folder: url("/tmp/P"), fileName: "notes.md")))
    await s.model.open([note]).value
    await s.model.windowDidBecomeKey().value
    await settleBriefly()
    #expect(s.model.worktrees.isEmpty, "clause 18.1: a single file open: expected worktrees [], got \(s.model.worktrees.map(\.folder.path))")
    #expect(singleReader.worktreeQuestions.isEmpty, "clause 18.1: a single file open, windowDidBecomeKey(): expected the reader asked for none, asked \(singleReader.worktreeQuestions)")
}

// clear-clause: viewer-window#18.1
@Test("viewer-window#18.1: must not: ask about a single file's folder",
      .timeLimit(.minutes(1)))
func wtNeverAskAboutSingleFilesFolder() async {
    let evidence = FakeEvidence()
    evidence.setWorktrees(list, for: "/tmp/P")
    let h = FullHarness(evidence: evidence)
    let note = url("/tmp/P/notes.md")
    h.scanner.gate.set(note, .success(TreeOracle.singleFileTree(folder: url("/tmp/P"), fileName: "notes.md")))
    await h.model.open([note]).value
    await settleBriefly()
    await h.model.windowDidBecomeKey().value
    await settleBriefly()
    #expect(!evidence.worktreeQuestions.contains("/tmp/P"), "clause 18.1: a single file /tmp/P/notes.md open: expected no question about /tmp/P, asked \(evidence.worktreeQuestions)")
    #expect(h.model.worktrees.isEmpty, "clause 18.1: a single file open, the reader giving /tmp/P's worktrees: expected worktrees [], got \(h.model.worktrees.map(\.folder.path))")
}

// clear-clause: viewer-window#18.1
@Test("viewer-window#18.1: must not: run a program to learn the worktrees",
      .timeLimit(.minutes(1)))
func wtNeverRunsProgram() async {
    let evidence = FakeEvidence()
    evidence.setWorktrees(list, for: "/tmp/P")
    let clear = FakeClear(allowing: ["/tmp/P"])
    let h = FullHarness(evidence: evidence, clear: clear)
    await h.openFolder(url("/tmp/P"), files: clearFiles)
    guard await h.waitWorktrees(list, clause: "18.1") else { return }
    await h.model.windowDidBecomeKey().value
    await settleBriefly()
    #expect(clear.everyRun.isEmpty, "clause 18.1: reading worktrees in an allowed project: expected the runner to run nothing, got \(clear.everyArguments)")
}

// clear-clause: viewer-window#18.1
@Test("viewer-window#18.1: example: opening /tmp/A with the reader's answer held back, then /tmp/B: once both answers have come, worktrees is what the reader gave for /tmp/B",
      .timeLimit(.minutes(1)))
func wtLateAnswerOfEarlierFolder() async {
    let evidence = FakeEvidence()
    let ofA = [WorktreeSample.worktree("/tmp/A", .branch("a-branch"), main: true, askedAbout: true)]
    let ofB = [WorktreeSample.worktree("/tmp/B", .branch("b-branch"), main: true, askedAbout: true),
               WorktreeSample.worktree("/tmp/B-fix", .branch("fix"))]
    evidence.setWorktrees(ofA, for: "/tmp/A")
    evidence.setWorktrees(ofB, for: "/tmp/B")
    evidence.holdWorktrees(for: "/tmp/A")
    let h = FullHarness(evidence: evidence)
    await h.openFolder(url("/tmp/A"), files: ["README.md"])
    guard await h.waitWorktreeQuestions(1, clause: "18.1") else { return }
    await h.openFolder(url("/tmp/B"), files: ["README.md"])
    guard await h.waitWorktrees(ofB, clause: "18.1") else { return }
    evidence.releaseWorktrees(for: "/tmp/A")
    let answered = await waitUntil(clause: "18.1", "both answers came; answered \(evidence.worktreeAnswers) of \(evidence.worktreeQuestions)") {
        evidence.worktreeAnswers >= 2
    }
    guard answered else { return }
    await settleBriefly()
    #expect(h.model.worktrees == ofB, "clause 18.1: /tmp/A's answer coming after /tmp/B opened: expected /tmp/B's worktrees \(ofB.map(\.folder.path)), got \(h.model.worktrees.map(\.folder.path))")
}

// clear-clause: viewer-window#18.1
@Test("viewer-window#18.1: property: the window holds exactly what the reader last gave for the opened folder, after an open and after each time it becomes key",
      .timeLimit(.minutes(1)))
func wtHeldProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 1801)
    for round in 0..<100 {
        let first = randomWorktrees(&rng), second = randomWorktrees(&rng)
        let evidence = FakeEvidence()
        evidence.setWorktrees(first, for: "/tmp/P")
        let h = FullHarness(evidence: evidence)
        await h.openFolder(url("/tmp/P"), files: ["README.md"])
        guard await h.waitWorktreeQuestions(1, clause: "18.1") else { return }
        guard await h.waitWorktrees(first, clause: "18.1") else { Issue.record("round \(round) \(seedNote(rng))"); return }
        evidence.setWorktrees(second, for: "/tmp/P")
        #expect(h.model.worktrees == first, "clause 18.1: round \(round): before becoming key: expected \(first.map(\.folder.path)), got \(h.model.worktrees.map(\.folder.path)) \(seedNote(rng))")
        await h.model.windowDidBecomeKey().value
        #expect(h.model.worktrees == second, "clause 18.1: round \(round): after becoming key: expected \(second.map(\.folder.path)), got \(h.model.worktrees.map(\.folder.path)) \(seedNote(rng))")
    }
}

// MARK: 18.2

// clear-clause: viewer-window#18.2
@Test("viewer-window#18.2: example: the labels of a branch, a branch with a slash, a commit and an unknown head",
      .timeLimit(.minutes(1)))
func wtLabels() {
    let cases: [(EvidenceWorktreeHead, String)] = [(.branch("clear-batch-3"), "clear-batch-3"),
                                                   (.branch("claude/tidy-1a2b"), "claude/tidy-1a2b"),
                                                   (.detached("1a2b3c4"), "detached at 1a2b3c4"), (.unknown, "")]
    for (head, expected) in cases {
        let actual = ViewerWindowUnit.worktreeLabel(head)
        #expect(actual == expected, "clause 18.2: the label of \(head): expected \(expected.debugDescription), got \(actual.debugDescription)")
    }
}

// clear-clause: viewer-window#18.2
@Test("viewer-window#18.2: example: the titles of a main checkout, a hidden linked worktree, a detached one with a space in its name, an unknown one and a missing one",
      .timeLimit(.minutes(1)))
func wtTitles() {
    let cases: [(EvidenceWorktree, String)] = [
        (WorktreeSample.worktree("/tmp/days", .branch("develop"), main: true), "days — develop"),
        (WorktreeSample.worktree("/tmp/days/.claude/worktrees/project-rewrite-traced-2ce0ca", .branch("clear-batch-3")),
         "project-rewrite-traced-2ce0ca — clear-batch-3"),
        (WorktreeSample.worktree("/tmp/My Fix", .detached("1a2b3c4")), "My Fix — detached at 1a2b3c4"),
        (WorktreeSample.worktree("/tmp/W", .unknown), "W"),
        (WorktreeSample.worktree("/tmp/P-fix", .branch("fix"), missing: true), "P-fix — fix (missing)")]
    for (worktree, expected) in cases {
        let actual = ViewerWindowUnit.worktreeTitle(worktree)
        #expect(actual == expected, "clause 18.2: the title of \(worktree.folder.path) (\(worktree.head), missing \(worktree.isMissing)): expected \(expected.debugDescription), got \(actual.debugDescription)")
    }
}

// clear-clause: viewer-window#18.2
@Test("viewer-window#18.2: a missing worktree whose head is unknown is titled with its folder's name and then (missing)",
      .timeLimit(.minutes(1)))
func wtTitleMissingUnknown() {
    let worktree = WorktreeSample.worktree("/tmp/Gone", .unknown, missing: true)
    let actual = ViewerWindowUnit.worktreeTitle(worktree)
    #expect(actual == "Gone (missing)", "clause 18.2: a missing worktree with no label: expected \"Gone (missing)\", got \(actual.debugDescription)")
}

// clear-clause: viewer-window#18.2
@Test("viewer-window#18.2: property: label and title agree with the clause's wording for generated folders, heads and missing flags",
      .timeLimit(.minutes(1)))
func wtNamingProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 1802)
    for round in 0..<200 {
        let worktree = randomWorktree(&rng, Int.random(in: 0...3, using: &rng))
        let label = ViewerWindowUnit.worktreeLabel(worktree.head)
        #expect(label == WorktreeOracle.label(worktree.head), "clause 18.2: round \(round): the label of \(worktree.head): expected \(WorktreeOracle.label(worktree.head).debugDescription), got \(label.debugDescription) \(seedNote(rng))")
        let title = ViewerWindowUnit.worktreeTitle(worktree)
        #expect(title == WorktreeOracle.title(worktree), "clause 18.2: round \(round): the title of \(worktree.folder.path), \(worktree.head), missing \(worktree.isMissing): expected \(WorktreeOracle.title(worktree).debugDescription), got \(title.debugDescription) \(seedNote(rng))")
    }
}
