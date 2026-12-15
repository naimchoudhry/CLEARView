import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract

// Requirement 6, clause 6.5: the window's title. The cases with no worktrees, a single file, loading, nothing open and a failed
// open are in TitleAndAppTests.swift. `Harness` there has no evidence reader; here the model reads `FakeEvidence`.

private let days = "/tmp/days"
private let linked = "/tmp/days/.claude/worktrees/agents-9fed56"
private let readmeOnly = ["README.md"]
private let clearFiles = ["README.md", "clear/rules.md"]

private func main(clear: Bool) -> EvidenceWorktree { WorktreeSample.worktree(days, .branch("develop"), main: true, clear: clear) }
private func linkedAsked(_ path: String = linked) -> EvidenceWorktree { WorktreeSample.worktree(path, .branch("agents"), askedAbout: true) }

/// 6.5 written from the clause alone.
private func expectedTitle(treeName: String, folder: String, listsRules: Bool, worktrees: [EvidenceWorktree]) -> String {
    let asked = worktrees.first { $0.isAskedAbout }
    let main = worktrees.first { $0.isMain }
    if let asked, !asked.isMain, let main, listsRules || main.isCLEARProject { return main.folder.lastPathComponent }
    if listsRules { return (folder as NSString).lastPathComponent }
    return treeName
}

@MainActor
private func open(_ folder: String, name: String = "README", files: [String], worktrees: [EvidenceWorktree], held: Bool = false) async -> (FullHarness, FakeEvidence) {
    let evidence = FakeEvidence()
    evidence.setWorktrees(worktrees, for: folder)
    if held { evidence.holdWorktrees(for: folder) }
    let h = FullHarness(evidence: evidence)
    await h.openFolder(url(folder), name: name, files: files)
    return (h, evidence)
}

@MainActor
private func expectTitle(_ h: FullHarness, _ expected: String, _ what: String, sourceLocation: SourceLocation = #_sourceLocation) async {
    _ = await waitUntil(clause: "6.5", "\(what): the title became \(expected.debugDescription); it is \(h.model.windowTitle.debugDescription)",
                        { h.model.windowTitle == expected }, sourceLocation: sourceLocation)
    #expect(h.model.windowTitle == expected, "clause 6.5: \(what): expected \(expected.debugDescription), got \(h.model.windowTitle.debugDescription)", sourceLocation: sourceLocation)
}

// clear-clause: viewer-window#6.5
@Test("viewer-window#6.5: example: /tmp/days listing clear/rules.md, its tree named README, is titled days with no worktrees and as the main checkout asked about",
      .timeLimit(.minutes(1)))
func titleClearProject() async {
    let (none, noneReader) = await open(days, files: clearFiles, worktrees: [])
    guard await none.waitWorktreeQuestions(1, clause: "6.5") else { return }
    _ = noneReader
    await expectTitle(none, "days", "no worktrees")
    let (asMain, _) = await open(days, files: clearFiles, worktrees: [WorktreeSample.worktree(days, .branch("develop"), main: true, askedAbout: true, clear: true)])
    guard await asMain.waitWorktreeQuestions(1, clause: "6.5") else { return }
    await asMain.waitUntilAnswered(clause: "6.5")
    await expectTitle(asMain, "days", "the main checkout and the folder asked about")
}

// clear-clause: viewer-window#6.5
@Test("viewer-window#6.5: example: a linked worktree listing only README.md, whose main checkout is a CLEAR project, is titled README until the worktrees are read and days once they are",
      .timeLimit(.minutes(1)))
func titleLinkedWorktreeOfClearProject() async {
    let (h, evidence) = await open(linked, files: readmeOnly, worktrees: [main(clear: true), linkedAsked()], held: true)
    guard await h.waitWorktreeQuestions(1, clause: "6.5") else { return }
    #expect(h.model.windowTitle == "README", "clause 6.5: before the worktrees are read: expected \"README\", got \(h.model.windowTitle.debugDescription)")
    evidence.releaseWorktrees(for: linked)
    await expectTitle(h, "days", "once the worktrees are read")
}

// clear-clause: viewer-window#6.5
@Test("viewer-window#6.5: example: a linked worktree listing only README.md whose main checkout isn't a CLEAR project is titled README",
      .timeLimit(.minutes(1)))
func titleLinkedWorktreeOfPlainProject() async {
    let (h, _) = await open(linked, files: readmeOnly, worktrees: [main(clear: false), linkedAsked()])
    guard await h.waitWorktreeQuestions(1, clause: "6.5") else { return }
    await h.waitUntilAnswered(clause: "6.5")
    await expectTitle(h, "README", "the main checkout not a CLEAR project")
}

// clear-clause: viewer-window#6.5
@Test("viewer-window#6.5: example: a linked worktree whose tree lists clear/rules.md is titled days when the main checkout isn't a CLEAR project, and agents-9fed56 when the reader gives no main checkout",
      .timeLimit(.minutes(1)))
func titleLinkedWorktreeListingRules() async {
    let (h, _) = await open(linked, files: clearFiles, worktrees: [main(clear: false), linkedAsked()])
    guard await h.waitWorktreeQuestions(1, clause: "6.5") else { return }
    await h.waitUntilAnswered(clause: "6.5")
    await expectTitle(h, "days", "the tree listing clear/rules.md, the main checkout not a CLEAR project")
    let (bare, _) = await open(linked, files: clearFiles, worktrees: [linkedAsked()])
    guard await bare.waitWorktreeQuestions(1, clause: "6.5") else { return }
    await bare.waitUntilAnswered(clause: "6.5")
    await expectTitle(bare, "agents-9fed56", "the tree listing clear/rules.md, no main checkout")
}

// clear-clause: viewer-window#6.5
@Test("viewer-window#6.5: example: a folder tree named Markdown Studio that doesn't list clear/rules.md, with the reader giving no worktrees, is titled Markdown Studio",
      .timeLimit(.minutes(1)))
func titlePlainFolderWithReader() async {
    let (h, _) = await open("/tmp/P", name: "Markdown Studio", files: ["README.md", "specs/a/requirements.md"], worktrees: [])
    guard await h.waitWorktreeQuestions(1, clause: "6.5") else { return }
    await h.waitUntilAnswered(clause: "6.5")
    await expectTitle(h, "Markdown Studio", "no clear/rules.md, no worktrees")
}

// clear-clause: viewer-window#6.5
@Test("viewer-window#6.5: a single file, loading, nothing open and a failed open keep their titles when the reader has worktrees for the folder",
      .timeLimit(.minutes(1)))
func titleOtherStatesWithReader() async {
    let evidence = FakeEvidence()
    evidence.setWorktrees([main(clear: true), linkedAsked("/tmp/P")], for: "/tmp/P")
    let h = FullHarness(evidence: evidence)
    #expect(h.model.windowTitle == "CLEARView", "clause 6.5: a new model: expected \"CLEARView\", got \(h.model.windowTitle)")
    let q = url("/tmp/P")
    h.stage(folder: q, name: "README", files: clearFiles)
    h.scanner.gate.hold(q)
    let opening = h.model.open([q])
    await h.waitScanned(q, clause: "6.5")
    #expect(h.model.windowTitle == "P", "clause 6.5: loading /tmp/P: expected \"P\", got \(h.model.windowTitle)")
    h.scanner.gate.release(q)
    await opening.value
    let note = url("/tmp/P/notes.md")
    h.scanner.gate.set(note, .success(TreeOracle.singleFileTree(folder: url("/tmp/P"), fileName: "notes.md")))
    await h.model.open([note]).value
    await h.model.windowDidBecomeKey().value
    await settleBriefly()
    #expect(h.model.windowTitle == "notes.md", "clause 6.5: a single file: expected \"notes.md\", got \(h.model.windowTitle)")
    let gone = url("/tmp/Gone")
    h.scanner.gate.set(gone, .failure(.notFound))
    await h.model.open([gone]).value
    await h.model.windowDidBecomeKey().value
    #expect(h.model.windowTitle == "CLEARView", "clause 6.5: a failed open: expected \"CLEARView\", got \(h.model.windowTitle)")
}

// clear-clause: viewer-window#6.5
@Test("viewer-window#6.5: must not: a CLEAR project, or a linked worktree of one, is titled with its README's heading or its Xcode project's name",
      .timeLimit(.minutes(1)))
func titleNeverReadmeOrXcodeName() async {
    for name in ["README", "MyApp", "Some Heading"] {
        let (project, _) = await open(days, name: name, files: clearFiles, worktrees: [])
        guard await project.waitWorktreeQuestions(1, clause: "6.5") else { return }
        await project.waitUntilAnswered(clause: "6.5")
        #expect(project.model.windowTitle != name, "clause 6.5: a CLEAR project whose tree is named \(name): expected a title other than the tree's name, got \(project.model.windowTitle)")
        let (tree, _) = await open(linked, name: name, files: readmeOnly, worktrees: [main(clear: true), linkedAsked()])
        guard await tree.waitWorktreeQuestions(1, clause: "6.5") else { return }
        await tree.waitUntilAnswered(clause: "6.5")
        await expectTitle(tree, "days", "a worktree of a CLEAR project whose tree is named \(name)")
    }
}

// clear-clause: viewer-window#6.5
@Test("viewer-window#6.5: a worktree's title follows the worktrees read again when the window becomes the key window",
      .timeLimit(.minutes(1)))
func titleFollowsWorktreesWhenKey() async {
    let (h, evidence) = await open(linked, files: readmeOnly, worktrees: [main(clear: true), linkedAsked()])
    await expectTitle(h, "days", "worktrees read at the open")
    evidence.setWorktrees([main(clear: false), linkedAsked()], for: linked)
    await h.model.windowDidBecomeKey().value
    await expectTitle(h, "README", "the main checkout no longer a CLEAR project")
}

// clear-clause: viewer-window#6.5
@Test("viewer-window#6.5: property: the title is the first that applies of the main checkout's folder name, the opened folder's own name and the tree's name",
      .timeLimit(.minutes(1)))
func titleProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 650)
    for round in 0..<100 {
        let folder = Bool.random(using: &rng) ? days : linked
        let listsRules = Bool.random(using: &rng)
        let treeName = ["README", "MyApp", "Notes"].randomElement(using: &rng)!
        let mainClear = Bool.random(using: &rng)
        let worktrees: [EvidenceWorktree]
        switch Int.random(in: 0...3, using: &rng) {
        case 0: worktrees = []
        case 1: worktrees = [WorktreeSample.worktree(folder, .branch("x"), main: true, askedAbout: true, clear: listsRules)]
        case 2: worktrees = [main(clear: mainClear), linkedAsked(folder)]
        default: worktrees = [linkedAsked(folder)]
        }
        let (h, _) = await open(folder, name: treeName, files: listsRules ? clearFiles : readmeOnly, worktrees: worktrees)
        guard await h.waitWorktreeQuestions(1, clause: "6.5") else { return }
        await h.waitUntilAnswered(clause: "6.5")
        let expected = expectedTitle(treeName: treeName, folder: folder, listsRules: listsRules, worktrees: worktrees)
        await expectTitle(h, expected, "round \(round), folder \(folder), rules \(listsRules), worktrees \(worktrees.map(\.folder.path)) \(seedNote(rng))")
    }
}
