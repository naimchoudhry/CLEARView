import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract

// Requirement 6, clause 6.4: the subtitle starts with the label of what the opened folder has checked out. The cases where the
// reader gives no worktrees are in TitleAndAppTests.swift (6.3's tests, now citing 6.4).

private let files = ["README.md", "specs/a/requirements.md"]

private func projectOn(_ head: EvidenceWorktreeHead, others: [EvidenceWorktree] = [], clause: String = "6.4") async -> (FullHarness, FakeEvidence)? {
    let evidence = FakeEvidence()
    let list = others + [WorktreeSample.worktree("/tmp/P", head, main: others.isEmpty, askedAbout: true)]
    evidence.setWorktrees(list, for: "/tmp/P")
    let h = FullHarness(evidence: evidence)
    await h.openFolder(url("/tmp/P"), files: files)
    guard await h.waitWorktrees(list, clause: clause) else { return nil }
    return (h, evidence)
}

@MainActor
private func expectSubtitle(_ h: FullHarness, _ expected: String, _ what: String, sourceLocation: SourceLocation = #_sourceLocation) async {
    _ = await waitUntil(clause: "6.4", "\(what): the subtitle became \(expected.debugDescription); it is \(h.model.windowSubtitle.debugDescription)",
                        { h.model.windowSubtitle == expected }, sourceLocation: sourceLocation)
    #expect(h.model.windowSubtitle == expected, "clause 6.4: \(what): expected \(expected.debugDescription), got \(h.model.windowSubtitle.debugDescription)", sourceLocation: sourceLocation)
}

// clear-clause: viewer-window#6.4
@Test("viewer-window#6.4: example: on the branch fix the subtitle is the label, then the selection's path, or the label alone with nothing selected",
      .timeLimit(.minutes(1)))
func subtitleBranch() async {
    guard let (h, _) = await projectOn(.branch("fix")) else { return }
    await h.model.select("specs/a/requirements.md").value
    await expectSubtitle(h, "fix — specs/a/requirements.md", "selection specs/a/requirements.md")
    await h.model.select("specs/a").value
    await expectSubtitle(h, "fix — specs/a", "selection specs/a")
    await h.model.select(nil).value
    await expectSubtitle(h, "fix", "nothing selected")
}

// clear-clause: viewer-window#6.4
@Test("viewer-window#6.4: example: a branch with a slash, and a commit, as labelled by 18.2, then the selection's path",
      .timeLimit(.minutes(1)))
func subtitleBranchWithSlashAndCommit() async {
    guard let (h, evidence) = await projectOn(.branch("claude/tidy-1a2b")) else { return }
    await h.model.select("README.md").value
    await expectSubtitle(h, "claude/tidy-1a2b — README.md", "on the branch claude/tidy-1a2b")
    evidence.setWorktrees([WorktreeSample.worktree("/tmp/P", .detached("1a2b3c4"), main: true, askedAbout: true)], for: "/tmp/P")
    await h.model.windowDidBecomeKey().value
    await expectSubtitle(h, "detached at 1a2b3c4 — README.md", "on the commit 1a2b3c4")
}

// clear-clause: viewer-window#6.4
@Test("viewer-window#6.4: example: with the folder asked about's checkout unknown the subtitle is the selection's path alone, and \"\" with nothing selected",
      .timeLimit(.minutes(1)))
func subtitleUnknownCheckout() async {
    let other = WorktreeSample.worktree("/tmp/P-other", .branch("other"))
    guard let (h, _) = await projectOn(.unknown, others: [other]) else { return }
    await h.model.select("specs/a/requirements.md").value
    await expectSubtitle(h, "specs/a/requirements.md", "unknown checkout, selection specs/a/requirements.md")
    await h.model.select("specs/a").value
    await expectSubtitle(h, "specs/a", "unknown checkout, selection specs/a")
    await h.model.select(nil).value
    await expectSubtitle(h, "", "unknown checkout, nothing selected")
}

// clear-clause: viewer-window#6.4
@Test("viewer-window#6.4: example: a folder for which the reader gives no worktrees has the selection's path alone as its subtitle",
      .timeLimit(.minutes(1)))
func subtitleReaderGivesNone() async {
    let h = FullHarness(evidence: FakeEvidence())
    await h.openFolder(url("/tmp/P"), files: files)
    guard await h.waitWorktreeQuestions(1, clause: "6.4") else { return }
    await settleBriefly()
    await h.model.select("specs/a/requirements.md").value
    await expectSubtitle(h, "specs/a/requirements.md", "no worktrees, selection specs/a/requirements.md")
    await h.model.select("specs/a").value
    await expectSubtitle(h, "specs/a", "no worktrees, selection specs/a")
    await h.model.select(nil).value
    await expectSubtitle(h, "", "no worktrees, nothing selected")
}

// clear-clause: viewer-window#6.4
@Test("viewer-window#6.4: example: a single-file tree, or nothing open, has no subtitle even when the reader has worktrees for the folder",
      .timeLimit(.minutes(1)))
func subtitleSingleFileOrNothing() async {
    let evidence = FakeEvidence()
    evidence.setWorktrees([WorktreeSample.worktree("/tmp/P", .branch("fix"), main: true, askedAbout: true)], for: "/tmp/P")
    let h = FullHarness(evidence: evidence)
    #expect(h.model.windowSubtitle == "", "clause 6.4: nothing open: expected \"\", got \(h.model.windowSubtitle.debugDescription)")
    let note = url("/tmp/P/notes.md")
    h.scanner.gate.set(note, .success(TreeOracle.singleFileTree(folder: url("/tmp/P"), fileName: "notes.md")))
    await h.model.open([note]).value
    await h.model.windowDidBecomeKey().value
    await settleBriefly()
    #expect(h.model.windowSubtitle == "", "clause 6.4: a single file: expected \"\", got \(h.model.windowSubtitle.debugDescription)")
}

// clear-clause: viewer-window#6.4
@Test("viewer-window#6.4: the label is that of the folder asked about, not of the main checkout or another worktree",
      .timeLimit(.minutes(1)))
func subtitleLabelOfFolderAskedAbout() async {
    let main = WorktreeSample.worktree("/tmp/Main", .branch("develop"), main: true)
    let other = WorktreeSample.worktree("/tmp/P-other", .branch("other"))
    guard let (h, _) = await projectOn(.branch("fix"), others: [main, other]) else { return }
    await h.model.select("README.md").value
    await expectSubtitle(h, "fix — README.md", "the folder asked about on fix, the main checkout on develop")
}

// clear-clause: viewer-window#6.4
@Test("viewer-window#6.4: must not: no subtitle after a failed open, even with worktrees read for an earlier folder",
      .timeLimit(.minutes(1)))
func subtitleNothingAfterFailedOpen() async {
    guard let (h, _) = await projectOn(.branch("fix")) else { return }
    await h.model.select("README.md").value
    let gone = url("/tmp/Gone")
    h.scanner.gate.set(gone, .failure(.notFound))
    await h.model.open([gone]).value
    await h.model.windowDidBecomeKey().value
    await expectSubtitle(h, "", "after a failed open")
}

// clear-clause: viewer-window#6.4
@Test("viewer-window#6.4: property: the subtitle is the label, then the path, joined by \" — \" when both are there",
      .timeLimit(.minutes(1)))
func subtitleProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 640)
    let heads: [EvidenceWorktreeHead] = WorktreeSample.heads + [.branch("refs/remotes/origin/main")]
    for round in 0..<100 {
        let head = heads.randomElement(using: &rng)!
        guard let (h, _) = await projectOn(head) else { return }
        let listed = ["README.md", "specs/a/requirements.md", "specs/a", "specs"]
        let pick: String? = Bool.random(using: &rng) ? nil : listed.randomElement(using: &rng)
        await h.model.select(pick).value
        let label = WorktreeOracle.label(head)
        let expected = [label, pick ?? ""].filter { !$0.isEmpty }.joined(separator: " — ")
        await expectSubtitle(h, expected, "round \(round), head \(head), selected \(describe(pick)) \(seedNote(rng))")
    }
}
