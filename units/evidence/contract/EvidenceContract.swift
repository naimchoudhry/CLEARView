// clear-contract: evidence
import Foundation

// What CLEARView reads about a CLEAR project's audit evidence (evidence): each spec's clauses and the audit tests
// tagged with them, the newest report and Gate 2 approval on `clear-records`, and the evidence fingerprint; the
// list of what remains to be done that `clear/bin/clear todo` writes; and the checkouts of the opened folder's git
// repository.

/// A CLEAR project's evidence index (evidence, Requirements 1–3).
nonisolated public struct EvidenceIndex: Hashable, Sendable {
    /// Every spec, in name order (evidence#1.1).
    public let specs: [EvidenceSpec]
    /// Whether the records on `clear-records` were read (evidence#2.1, #2.2).
    public let records: EvidenceRecords

    public init(specs: [EvidenceSpec], records: EvidenceRecords) {
        self.specs = specs
        self.records = records
    }
}

/// Whether the records on the `clear-records` branch were read (evidence#2.1, #2.2).
nonisolated public enum EvidenceRecords: Hashable, Sendable {
    case read
    /// The opened folder holds no `.git`.
    case noRepository
    /// The repository has no `clear-records` branch.
    case noRecordsBranch
    /// The branch's files couldn't be read, for the reason given.
    case unreadable(String)
}

/// One spec (evidence#1.1).
nonisolated public struct EvidenceSpec: Hashable, Sendable, Identifiable {
    public var id: String { name }
    /// The spec's folder's name, such as `viewer-window`.
    public let name: String
    /// Its `requirements.md`, such as `specs/viewer-window/requirements.md`.
    public let requirementsPath: String
    public let tier: Int
    public let units: [String]
    /// Its live clauses, in the order its `requirements.md` gives them.
    public let clauses: [EvidenceClause]
    /// Its newest report on the branch, or nil (evidence#2.3).
    public let report: EvidenceReport?
    /// The evidence fingerprint of the files as they are (evidence#3.1).
    public let evidenceFingerprint: String
    /// Its newest Gate 2 approval, and whether it is current (evidence#2.4, #3.2).
    public let gate2: EvidenceGate2

    public init(name: String, requirementsPath: String, tier: Int, units: [String], clauses: [EvidenceClause],
                report: EvidenceReport?, evidenceFingerprint: String, gate2: EvidenceGate2) {
        self.name = name
        self.requirementsPath = requirementsPath
        self.tier = tier
        self.units = units
        self.clauses = clauses
        self.report = report
        self.evidenceFingerprint = evidenceFingerprint
        self.gate2 = gate2
    }
}

/// A live clause (evidence#1.1), with its tests (evidence#1.2) and its result in the spec's report (evidence#2.3).
nonisolated public struct EvidenceClause: Hashable, Sendable, Identifiable {
    /// Its ID, such as "5.14".
    public let id: String
    /// The text after the ID, with the lines that wrap it, up to its first sub-item, joined by single spaces.
    public let statement: String
    /// The audit tests tagged with it, in the order of their files' paths, then of their lines.
    public let tests: [EvidenceTest]
    /// Its result in the spec's report, or nil when the spec has no report or the report doesn't list it.
    public let result: EvidenceResult?

    public init(id: String, statement: String, tests: [EvidenceTest], result: EvidenceResult?) {
        self.id = id
        self.statement = statement
        self.tests = tests
        self.result = result
    }
}

/// An audit test (evidence#1.2, #1.3).
nonisolated public struct EvidenceTest: Hashable, Sendable, Identifiable {
    /// Its file and its tag's line, which together name it in the project.
    public var id: String { "\(file):\(line)" }
    /// The `@Test` string, with its backslash escapes read.
    public let name: String
    /// Its file, such as `units/viewer-window/tests/audit/viewer-window/ListKeyboardTests.swift`.
    public let file: String
    /// Its `clear-clause:` tag's line, counted from 1.
    public let line: Int
    /// The name after the first `func ` in the 8 lines after its tag, or nil.
    public let function: String?
    /// The names on its `clear-needs:` line, such as "app".
    public let needs: Set<String>
    public let isDisabled: Bool
    /// The first line of the comment just above its tag, or nil.
    public let comment: String?
    /// For a disabled test, what a person checks on the built product: the rest of its
    /// `.disabled("NOT RUN: needs <needs>: <steps>")` string, or nil (evidence#1.5).
    public let steps: String?

    public init(name: String, file: String, line: Int, function: String?, needs: Set<String>, isDisabled: Bool,
                comment: String?, steps: String? = nil) {
        self.name = name
        self.file = file
        self.line = line
        self.function = function
        self.needs = needs
        self.isDisabled = isDisabled
        self.comment = comment
        self.steps = steps
    }
}

/// A spec's newest report on the branch (evidence#2.3).
nonisolated public struct EvidenceReport: Hashable, Sendable {
    /// Its `verdict`, as written, such as "PASS".
    public let verdict: String
    /// Its `written_at`, as written, such as "2026-12-08T11:17:38Z".
    public let writtenAt: String

    public init(verdict: String, writtenAt: String) {
        self.verdict = verdict
        self.writtenAt = writtenAt
    }
}

/// A clause's result in a report (evidence#2.3).
nonisolated public struct EvidenceResult: Hashable, Sendable {
    public let outcome: EvidenceOutcome
    /// The report's `notes` for the clause, such as "checked by hand by Sam on 2026-12-08 (needs app)".
    public let notes: String
    /// How the clause's check on the built product stands, from its row's `product_check`, or nil when the row holds
    /// none (evidence#2.5).
    public let productCheck: EvidenceProductCheck?

    public init(outcome: EvidenceOutcome, notes: String, productCheck: EvidenceProductCheck? = nil) {
        self.outcome = outcome
        self.notes = notes
        self.productCheck = productCheck
    }
}

/// How a clause's check on the built product stands, as a report's `product_check` says (evidence#2.5).
nonisolated public struct EvidenceProductCheck: Hashable, Sendable {
    /// Who checked it, from `by`, or nil for no one.
    public let checkedBy: EvidenceChecker?
    /// Whom it waits for, from `waits`, or nil for no one.
    public let waitsFor: EvidenceChecker?
    /// The file that holds the auditor's observation of it, such as `specs/a/observed/1.5-11.md`, or nil.
    public let observation: String?

    public init(checkedBy: EvidenceChecker?, waitsFor: EvidenceChecker?, observation: String?) {
        self.checkedBy = checkedBy
        self.waitsFor = waitsFor
        self.observation = observation
    }
}

/// Who checks a clause on the built product (evidence#2.5).
nonisolated public enum EvidenceChecker: Hashable, Sendable {
    /// "person": a person, by hand.
    case person
    /// "auditor": the auditor, by observing it.
    case auditor
    /// Any other word, as written.
    case other(String)
}

/// A clause's `result` in a report (evidence#2.3).
nonisolated public enum EvidenceOutcome: Hashable, Sendable {
    case pass
    case fail
    case notRun
    case backlog
    /// Any other result, as written.
    case other(String)
}

/// A Gate 2 approval on the branch (evidence#2.4).
nonisolated public struct EvidenceApproval: Hashable, Sendable {
    /// The ticket it approves, such as "CV-10".
    public let ticket: String
    /// Who gave it, as the record names them.
    public let by: String
    /// When, as written, such as "2026-12-08T11:02:25Z".
    public let at: String
    /// The evidence fingerprint it records.
    public let evidenceFingerprint: String

    public init(ticket: String, by: String, at: String, evidenceFingerprint: String) {
        self.ticket = ticket
        self.by = by
        self.at = at
        self.evidenceFingerprint = evidenceFingerprint
    }
}

/// A spec's Gate 2 approval, and whether it still matches the evidence (evidence#2.4, #3.2).
nonisolated public enum EvidenceGate2: Hashable, Sendable {
    /// A Tier 3 spec, for which Gate 2 doesn't apply.
    case notApplicable
    /// No Gate 2 approval on the branch, or no records read.
    case none
    /// The newest approval records the spec's evidence fingerprint.
    case current(EvidenceApproval)
    /// The evidence has changed since the newest approval.
    case lapsed(EvidenceApproval)
}

/// An evidence file: its text, and the oracle and fixture files it uses (evidence#4.1).
nonisolated public struct EvidenceFile: Hashable, Sendable {
    /// Such as `units/viewer-window/tests/audit/viewer-window/ListKeyboardTests.swift`.
    public let path: String
    public let text: String
    /// The files in its `oracles` and `fixtures` folders that declare a name its text uses, in path order.
    public let uses: [String]

    public init(path: String, text: String, uses: [String]) {
        self.path = path
        self.text = text
        self.uses = uses
    }
}

/// The list of what remains to be done that `clear/bin/clear todo` writes to `clear/todo.json` (evidence,
/// Requirement 6).
nonisolated public struct EvidenceTaskList: Hashable, Sendable {
    /// Its `written_at`, as written, such as "2026-12-08T21:04:05Z".
    public let writtenAt: String
    /// Its tasks, in the file's order (evidence#6.5).
    public let tasks: [EvidenceTask]
    /// Whether the files or branches it was worked out from have changed since it was written (evidence#6.2).
    public let isOutOfDate: Bool

    public init(writtenAt: String, tasks: [EvidenceTask], isOutOfDate: Bool) {
        self.writtenAt = writtenAt
        self.tasks = tasks
        self.isOutOfDate = isOutOfDate
    }
}

/// One task of the list (evidence#6.5).
nonisolated public struct EvidenceTask: Hashable, Sendable, Identifiable {
    /// Its `id`, which no other task of the list has, such as "gate1 CV-12 viewer-window product".
    public let id: String
    /// Who it waits on: its `for`.
    public let waitsOn: EvidenceTaskOwner
    public let kind: EvidenceTaskKind
    /// What it is, such as "Gate 1 for CV-12 (viewer-window), as product".
    public let what: String
    /// What it names, without its kind, such as "CV-12 (viewer-window), as product", or nil.
    public let subject: String?
    /// Why it is outstanding, such as "No Gate 1 approval as product".
    public let why: String
    /// The spec it belongs to, such as "viewer-window", or nil.
    public let spec: String?
    /// The ticket it belongs to, such as "CV-12", or nil.
    public let ticket: String?
    /// The clause it is about, such as "16.1", or nil.
    public let clause: String?
    /// The file it is about, relative to the opened folder, such as `specs/viewer-window/deltas/CV-12-supersede.md`,
    /// or nil.
    public let path: String?
    /// The command that clears it, such as "clear/bin/clear approve CV-12 --spec viewer-window --as product
    /// --gate 1", or nil.
    public let command: String?
    /// The ways to carry it out by running `clear/bin/clear`, in the list's order (evidence#6.6).
    public let actions: [EvidenceTaskAction]

    public init(id: String, waitsOn: EvidenceTaskOwner, kind: EvidenceTaskKind, what: String, subject: String? = nil,
                why: String, spec: String?, ticket: String?, clause: String?, path: String?, command: String?,
                actions: [EvidenceTaskAction] = []) {
        self.id = id
        self.waitsOn = waitsOn
        self.kind = kind
        self.what = what
        self.subject = subject
        self.why = why
        self.spec = spec
        self.ticket = ticket
        self.clause = clause
        self.path = path
        self.command = command
        self.actions = actions
    }
}

/// Who a task waits on: its `for` (evidence#6.5).
nonisolated public enum EvidenceTaskOwner: Hashable, Sendable {
    /// "person": the person, who approves, checks by hand and signs.
    case person
    /// "agent": an agent, who reports, answers findings and writes evidence.
    case agent
}

/// A task's `kind` (evidence#6.5).
nonisolated public enum EvidenceTaskKind: Hashable, Sendable {
    /// "gate1": a Gate 1 approval.
    case gate1
    /// "gate2": a Gate 2 approval.
    case gate2
    /// "handcheck": a hand check.
    case handCheck
    /// "process": a process delta to sign.
    case processDelta
    /// "report": a spec's report.
    case report
    /// "observe": an observation the auditor makes on the built product.
    case observe
    /// "findings": a backward check's findings to answer.
    case findings
    /// "backlog": a clause with no evidence.
    case backlog
    /// Any other kind, as written.
    case other(String)
}

/// One way to carry out a task: what `clear/bin/clear` is run with (evidence#6.6, #7.2).
nonisolated public struct EvidenceTaskAction: Hashable, Sendable {
    /// Its `action`.
    public let kind: EvidenceTaskActionKind
    /// Its `args`: the arguments `clear/bin/clear` takes to carry it out, such as ["approve", "CV-12", "--spec",
    /// "viewer-window", "--as", "spec", "--gate", "1"].
    public let arguments: [String]
    /// Its `note`: the text the person's note starts as, which goes after the arguments; nil when it takes no note.
    public let note: String?
    /// Its `times`: true when the action takes `--shown` and `--answered` after the note, the times, in UTC, its
    /// clause was put in front of the person and they answered; false when the file doesn't hold `"times": true`.
    public let times: Bool

    public init(kind: EvidenceTaskActionKind, arguments: [String], note: String?, times: Bool = false) {
        self.kind = kind
        self.arguments = arguments
        self.note = note
        self.times = times
    }
}

/// An action's `action` (evidence#6.6).
nonisolated public enum EvidenceTaskActionKind: Hashable, Sendable {
    /// "approve": records the approval a gate1 or gate2 task waits for.
    case approve
    /// "pass": records a hand check that passed.
    case pass
    /// "fail": records a hand check that failed.
    case fail
    /// "renew": renews, with one record, the lapsed hand checks that a backward check's finding clears.
    case renew
    /// "sign": signs a process delta.
    case sign
    /// "run": runs a spec's evidence and records its report.
    case run
    /// Any other action, as written.
    case other(String)
}

/// What a run of a project's `clear/bin/clear` gave (evidence#7.2).
nonisolated public struct EvidenceClearRun: Hashable, Sendable {
    /// Its exit status: 0 when it succeeded, 128 plus the signal's number when a signal ended it, and 255 when how it
    /// ended can't be learned (evidence#7.2).
    public let status: Int32
    /// What it wrote to its standard output and standard error together, in the order written.
    public let output: String

    public init(status: Int32, output: String) {
        self.status = status
        self.output = output
    }
}

/// Why the evidence or the remaining tasks list couldn't be read, or `clear/bin/clear` didn't run to its end
/// (evidence#1.1, #4.1, #6.1, #6.6, #7.2, #7.3).
nonisolated public enum EvidenceError: Error, Hashable, Sendable {
    /// The folder holds no `clear/rules.md`.
    case notACLEARProject
    /// The path isn't under a `units/<unit>/tests/audit/` folder.
    case notAnEvidenceFile
    /// A file couldn't be read, or `clear/todo.json` isn't a list as evidence#6.5 and #6.6 read one, for the reason
    /// given.
    case unreadable(String)
    /// The person doesn't allow the folder's `clear/bin/clear` to run, so nothing ran (evidence#7.1, #7.2).
    case notAllowed
    /// The folder holds no `clear/bin/clear` file, or it, `clear` or `clear/bin` is a link, so nothing ran
    /// (evidence#7.2).
    case noClearCommand
    /// `clear/bin/clear` couldn't be started, for the reason given (evidence#7.2).
    case couldNotRun(String)
    /// The run was stopped before it ended, because the task that asked for it was cancelled (evidence#7.3).
    case stopped
}

/// What a project's command says it can do, as `clear/bin/clear capabilities` prints it (evidence#8.1).
nonisolated public enum EvidenceCapabilities: Hashable, Sendable {
    /// The subcommands it lists, each as written, in their order, such as "todo" or "worktree auditor".
    case lists([String])
    /// It lists nothing: `capabilities` didn't succeed, as in a command from before CLEAR 0.5.
    case listsNothing
    /// What it printed can't be read, and why.
    case unreadable(String)
}

/// One checkout of a git repository: its main checkout, or a linked worktree made with `git worktree add`
/// (evidence#9.1).
nonisolated public struct EvidenceWorktree: Hashable, Sendable, Identifiable {
    /// Its folder's path, which no other worktree of the list has.
    public var id: String { folder.path }
    /// The checkout's folder, as git's files give it.
    public let folder: URL
    /// Whether it is the repository's main checkout, not a linked worktree.
    public let isMain: Bool
    /// What it has checked out (evidence#9.2).
    public let head: EvidenceWorktreeHead
    /// Whether it is the folder that was asked about.
    public let isAskedAbout: Bool
    /// Whether nothing is where git has its folder, as after the folder was removed without `git worktree remove`.
    public let isMissing: Bool
    /// Whether its folder is a CLEAR project, holding the file `clear/rules.md`; a missing one isn't (evidence#9.3).
    public let isCLEARProject: Bool

    public init(folder: URL, isMain: Bool, head: EvidenceWorktreeHead, isAskedAbout: Bool, isMissing: Bool,
                isCLEARProject: Bool) {
        self.folder = folder
        self.isMain = isMain
        self.head = head
        self.isAskedAbout = isAskedAbout
        self.isMissing = isMissing
        self.isCLEARProject = isCLEARProject
    }
}

/// What a worktree has checked out, from its `HEAD` file (evidence#9.2).
nonisolated public enum EvidenceWorktreeHead: Hashable, Sendable {
    /// A branch, named without `refs/heads/`, such as "clear-batch-3"; or any other ref, named in full.
    case branch(String)
    /// No branch: a commit, named by its first 7 digits, such as "1a2b3c4".
    case detached(String)
    /// Its `HEAD` is missing, or reads as neither.
    case unknown
}

/// Reads a CLEAR project's evidence, only reading files: it runs no program and writes nothing (evidence#5.1).
nonisolated public protocol EvidenceReading: Sendable {
    /// The evidence index of the CLEAR project at `folder` (evidence, Requirements 1–3).
    func index(of folder: URL) async throws(EvidenceError) -> EvidenceIndex
    /// The evidence file at `relativePath` in `folder` (evidence#4.1).
    func file(_ relativePath: String, in folder: URL) async throws(EvidenceError) -> EvidenceFile
    /// The remaining tasks list of the CLEAR project at `folder`, and whether it is out of date, or nil when the
    /// project holds no `clear/todo.json` (evidence, Requirement 6).
    func tasks(of folder: URL) async throws(EvidenceError) -> EvidenceTaskList?
    /// Whether `folder` holds `.git`, as a folder or as a file: where it doesn't, `clear/bin/clear` can't run
    /// (evidence#6.4).
    func holdsRepository(_ folder: URL) async -> Bool
    /// What a run of `clear/bin/clear capabilities` that ended with `status` and printed `output` says the command
    /// can do (evidence#8.1).
    func capabilities(status: Int32, output: String) -> EvidenceCapabilities
    /// The checkouts of the repository whose `.git` is in `folder`: its main checkout, then its linked worktrees,
    /// each with what it has checked out; none when `folder` holds no `.git` (evidence, Requirement 9).
    func worktrees(of folder: URL) async -> [EvidenceWorktree]
}

/// Runs a CLEAR project's own `clear/bin/clear`, only in the folders the person allows. It is the only part of
/// CLEARView that runs a program (evidence, Requirement 7).
nonisolated public protocol EvidenceClearRunning: Sendable {
    /// Whether the person allows `folder`'s `clear/bin/clear` to run (evidence#7.1).
    func isAllowed(_ folder: URL) -> Bool
    /// Allows `folder`, or stops allowing it, kept in the runner's user defaults (evidence#7.1).
    func setAllowed(_ allowed: Bool, for folder: URL)
    /// Runs `folder`'s `clear/bin/clear` with `arguments`, and gives what it did. Cancelling the calling task stops
    /// it (evidence#7.2, #7.3).
    func run(_ arguments: [String], in folder: URL) async throws(EvidenceError) -> EvidenceClearRun
}

/// The entry point the evidence and `app/` call: `public enum EvidenceUnit: EvidenceEntryPoint` in `src/`.
public protocol EvidenceEntryPoint {
    /// The reader of evidence files, of the `clear-records` branch, of the remaining tasks list, of what the
    /// command can do and of the repository's worktrees (evidence, Requirements 1–6, 8 and 9).
    static func makeReader() -> any EvidenceReading
    /// The runner of CLEAR projects' own `clear/bin/clear`, which keeps the folders the person allows in `defaults`
    /// (evidence, Requirement 7).
    static func makeClearRunner(defaults: UserDefaults) -> any EvidenceClearRunning
}
