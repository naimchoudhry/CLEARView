import Foundation
import Testing
import ViewerWindowContract
import EvidenceContract

/// Synthetic worktrees for Requirement 18's tests, written as the clauses write them: a folder with what it has checked out.
nonisolated enum WorktreeSample {
    static func worktree(_ path: String, _ head: EvidenceWorktreeHead, main: Bool = false, askedAbout: Bool = false,
                         missing: Bool = false, clear: Bool = false) -> EvidenceWorktree {
        EvidenceWorktree(folder: URL(fileURLWithPath: path), isMain: main, head: head, isAskedAbout: askedAbout,
                         isMissing: missing, isCLEARProject: clear)
    }

    /// 18.1's first list: `/tmp/P`, the main checkout and the folder asked about, on `develop`, and a linked worktree.
    static let p = worktree("/tmp/P", .branch("develop"), main: true, askedAbout: true)
    static let w1 = worktree("/tmp/P/.claude/worktrees/w1", .branch("clear-batch-3"))
    static let pList = [p, w1]
    static let pFix = worktree("/tmp/P-fix", .branch("fix"))
    static let pListWithFix = [p, w1, pFix]

    /// 18.6's list for `/tmp/W`: the main checkout `/tmp/P`, a CLEAR project, and `/tmp/W`, the folder asked about.
    static func checkoutList(mainIsCLEAR: Bool = true, main: Bool = true) -> [EvidenceWorktree] {
        var list: [EvidenceWorktree] = []
        if main { list.append(worktree("/tmp/P", .branch("develop"), main: true, clear: mainIsCLEAR)) }
        list.append(worktree("/tmp/W", .branch("fix"), askedAbout: true))
        return list
    }
    static var mainCheckout: EvidenceWorktree { worktree("/tmp/P", .branch("develop"), main: true, clear: true) }

    /// A spec index with only the spec `a` (18.6's Example), and a list with one task.
    static let indexOfP = EvidenceIndex(specs: [EvidenceSample.specA], records: .read)
    static let indexOfW = EvidenceIndex(specs: [EvidenceSample.specB], records: .read)
    static let listOfP = TaskSample.list([TaskSample.p1])
    static let listOfW = TaskSample.list([TaskSample.a1])

    /// A reader for 18.6: `/tmp/W` gives `list`, `/tmp/P` the index with spec `a` and the list with one task, `/tmp/W` another.
    static func reader(list: [EvidenceWorktree] = checkoutList(), outOfDate: Bool = false) -> FakeEvidence {
        let reader = FakeEvidence()
        reader.setWorktrees(list, for: "/tmp/W")
        reader.setIndex(indexOfP, for: "/tmp/P")
        reader.setIndex(indexOfW, for: "/tmp/W")
        let tasks = outOfDate ? TaskSample.list([TaskSample.p1], outOfDate: true) : listOfP
        reader.setTasks(tasks, for: "/tmp/P")
        reader.setTasks(listOfW, for: "/tmp/W")
        reader.setFile(EvidenceSample.testFile, .success(EvidenceSample.file()))
        return reader
    }

    static let heads: [EvidenceWorktreeHead] = [.branch("clear-batch-3"), .branch("claude/tidy-1a2b"), .detached("1a2b3c4"), .unknown]
}

/// 18.2 written from the clause alone, for the checks of the label and the title.
nonisolated enum WorktreeOracle {
    static func label(_ head: EvidenceWorktreeHead) -> String {
        switch head {
        case .branch(let name): name
        case .detached(let commit): "detached at " + commit
        case .unknown: ""
        }
    }

    static func title(_ worktree: EvidenceWorktree) -> String {
        var title = worktree.folder.lastPathComponent
        let label = label(worktree.head)
        if !label.isEmpty { title += " — " + label }
        if worktree.isMissing { title += " (missing)" }
        return title
    }
}

extension FullHarness {
    /// A harness reading `evidence`, in which `root` is open listing `files`, and the worktrees have been read.
    @MainActor
    static func worktreeProject(root: String = "/tmp/P", files: [String] = ["README.md"], evidence: FakeEvidence,
                                clear: FakeClear? = nil, clause: String) async -> FullHarness {
        let h = FullHarness(evidence: evidence, clear: clear)
        await h.openFolder(url(root), files: files)
        _ = await h.waitWorktreeQuestions(1, clause: clause)
        return h
    }

    /// Waits until the evidence reader was asked for worktrees `count` times.
    @MainActor
    @discardableResult
    func waitWorktreeQuestions(_ count: Int, clause: String) async -> Bool {
        await waitUntil(clause: clause, "the evidence reader was asked for worktrees \(count) time(s); asked \(evidence.worktreeQuestions)") {
            evidence.worktreeQuestions.count >= count
        }
    }

    /// Waits until the model holds `expected`.
    @MainActor
    @discardableResult
    func waitWorktrees(_ expected: [EvidenceWorktree], clause: String) async -> Bool {
        await waitUntil(clause: clause, "the model holds the worktrees \(expected.map(\.folder.path)); it holds \(model.worktrees.map(\.folder.path))") {
            model.worktrees == expected
        }
    }

    /// Waits until `sectionsCheckout` is `expected`.
    @MainActor
    @discardableResult
    func waitSectionsCheckout(_ expected: EvidenceWorktree?, clause: String) async -> Bool {
        await waitUntil(clause: clause, "sectionsCheckout became \(describe(expected?.folder.path)); it is \(describe(model.sectionsCheckout?.folder.path))") {
            model.sectionsCheckout == expected
        }
    }
}

/// Lets anything unexpected happen: the model gets `milliseconds`.
@MainActor
func settleBriefly(_ milliseconds: Int = 150) async { try? await Task.sleep(for: .milliseconds(milliseconds)) }
