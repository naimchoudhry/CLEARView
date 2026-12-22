import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract

/// Synthetic remaining-tasks lists for the Tasks section's tests (viewer-window, Requirement 16), over the specs `a` and
/// `b` of `EvidenceSample`.
nonisolated enum TaskSample {
    static let deltaPath = "specs/a/deltas/CV-1-add.md"
    static let gate1Command = "clear/bin/clear approve CV-1 --spec a --as spec --gate 1"
    static let writtenAt = "2026-12-08T21:04:05Z"

    /// A CLEAR project's listed files: `EvidenceSample.files` and a delta of spec `a`.
    static let files = EvidenceSample.files + [deltaPath]

    static func task(_ id: String, _ owner: EvidenceTaskOwner = .person, _ kind: EvidenceTaskKind = .gate1,
                     what: String? = nil, subject: String? = nil, why: String? = nil, spec: String? = nil, ticket: String? = nil,
                     clause: String? = nil, path: String? = nil, command: String? = nil,
                     actions: [EvidenceTaskAction] = []) -> EvidenceTask {
        EvidenceTask(id: id, waitsOn: owner, kind: kind, what: what ?? "what of \(id)", subject: subject, why: why ?? "why of \(id)",
                     spec: spec, ticket: ticket, clause: clause, path: path, command: command, actions: actions)
    }

    /// A Gate 1 task for the person, with a spec, a ticket, a path the tree lists and a command.
    static let p1 = task("p1", .person, .gate1, spec: "a", ticket: "CV-1", path: deltaPath, command: gate1Command)
    /// A report task for an agent: a spec only.
    static let a1 = task("a1", .agent, .report, spec: "a")
    /// A hand check for the person: a spec and a clause.
    static let p2 = task("p2", .person, .handCheck, spec: "b", clause: "2.1", command: "clear/bin/clear handcheck b 2.1")

    // The actions and tasks of 16.26 and 16.27's Examples.
    static let approveArguments = ["approve", "CV-1", "--spec", "a", "--as", "spec", "--gate", "1"]
    static let approve = EvidenceTaskAction(kind: .approve, arguments: approveArguments, note: nil)
    static let passArguments = ["handcheck", "a#1.1", "--result", "pass", "--note"]
    static let pass = EvidenceTaskAction(kind: .pass, arguments: passArguments, note: "Checked by hand in the running app")
    static let failArguments = ["handcheck", "a#1.1", "--result", "fail", "--note"]
    static let fail = EvidenceTaskAction(kind: .fail, arguments: failArguments, note: "")
    static let renewArguments = ["renew", "a", "--finding", "specs/a/findings/CV-1.md"]
    static let renew = EvidenceTaskAction(kind: .renew, arguments: renewArguments, note: nil)
    /// The pass action with times (evidence#6.6).
    static let timedPass = EvidenceTaskAction(kind: .pass, arguments: passArguments, note: "Checked by hand in the running app", times: true)
    static let sign = EvidenceTaskAction(kind: .sign, arguments: ["sign", "PROC-9"], note: nil)
    static let run = EvidenceTaskAction(kind: .run, arguments: ["report", "--spec", "a"], note: nil)

    /// "gate1 CV-1 a spec", with its approve action.
    static let gateTask = task("gate1 CV-1 a spec", .person, .gate1, what: "Gate 1 for CV-1 (a), as spec", spec: "a", ticket: "CV-1",
                               command: gate1Command, actions: [approve])
    /// A hand check with the actions pass and fail.
    static let checkTask = task("handcheck a 1.1", .person, .handCheck, what: "Hand check a#1.1", spec: "a", clause: "1.1",
                                actions: [pass, fail])
    /// A report task with its run action, and a process delta's task with its sign action.
    static let reportTask = task("report a", .agent, .report, what: "Report for a", spec: "a", actions: [run])
    static let signTask = task("process PROC-9", .person, .processDelta, what: "Sign PROC-9", actions: [sign])
    /// A list holding the tasks above, not out of date.
    static let actionList = list([gateTask, checkTask, reportTask, signTask])

    static func list(_ tasks: [EvidenceTask], outOfDate: Bool = false, writtenAt: String = TaskSample.writtenAt) -> EvidenceTaskList {
        EvidenceTaskList(writtenAt: writtenAt, tasks: tasks, isOutOfDate: outOfDate)
    }

    /// p1, a1, p2: the order of 16.20's first Example.
    static let sampleList = list([p1, a1, p2])

    /// A reader giving `list` and the sample index and files.
    static func reader(_ list: EvidenceTaskList? = TaskSample.sampleList) -> FakeEvidence {
        let reader = EvidenceSample.reader()
        reader.setTasks(list)
        return reader
    }

    /// Subjects a task may hold, white space only ones among them.
    static let subjectPool = ["", " ", "   ", "\t", "\n", " \t\n ", "CV-1 (a), as spec", " CV-2 ", "a"]

    static let kindWords = ["gate1", "gate2", "handcheck", "process", "report", "observe", "findings", "backlog"]

    static func randomTask(_ rng: inout SplitMix64, _ n: Int) -> EvidenceTask {
        let kinds: [EvidenceTaskKind] = [.gate1, .gate2, .handCheck, .processDelta, .report, .observe, .findings, .backlog,
                                         .other("lint" + EvidenceSample.randomWord(&rng))]
        func maybe(_ values: [String]) -> String? { Bool.random(using: &rng) ? values.randomElement(using: &rng) : nil }
        return task("t\(n) " + EvidenceSample.randomWord(&rng), Bool.random(using: &rng) ? .person : .agent,
                    kinds.randomElement(using: &rng)!,
                    what: "what " + EvidenceSample.randomWord(&rng), subject: maybe(subjectPool + ["subject " + EvidenceSample.randomWord(&rng)]),
                    why: "why " + EvidenceSample.randomWord(&rng),
                    spec: maybe(["a", "b"]), ticket: maybe(["CV-1", "CV-2"]), clause: maybe(["1.1", "2.1", "2.2"]),
                    path: maybe([deltaPath, "README.md", "specs/a/gone.md", "specs/a/requirements.md", "nowhere/x.md"]),
                    command: maybe(["clear/bin/clear todo", gate1Command]))
    }

    static func randomList(_ rng: inout SplitMix64) -> EvidenceTaskList {
        list((0..<Int.random(in: 0...8, using: &rng)).map { randomTask(&rng, $0) }, outOfDate: Bool.random(using: &rng),
             writtenAt: String(format: "2026-%02d-%02dT%02d:00:00Z", Int.random(in: 1...12, using: &rng),
                               Int.random(in: 1...28, using: &rng), Int.random(in: 0...23, using: &rng)))
    }
}

/// Helpers for the Tasks section's tests (viewer-window, Requirement 16).
extension FullHarness {
    /// A harness whose model reads `evidence`, with `/tmp/P` open listing `TaskSample.files`.
    @MainActor
    static func tasksProject(evidence: FakeEvidence = TaskSample.reader(), clear: FakeClear? = nil) async -> FullHarness {
        await evidenceProject(files: TaskSample.files, evidence: evidence, clear: clear)
    }

    /// Waits until the evidence reader was asked for the tasks list `count` times.
    @MainActor
    @discardableResult
    func waitTaskReadings(_ count: Int, clause: String) async -> Bool {
        await waitUntil(clause: clause, "the evidence reader was asked for the tasks list \(count) time(s); asked \(evidence.taskReadings)") {
            evidence.taskReadings >= count
        }
    }

    /// Chooses the Tasks section and waits until the model shows a list (or its absence, or why it couldn't be read).
    @MainActor
    @discardableResult
    func chooseTasks(clause: String) async -> Bool {
        model.sidebarMode = .tasks
        return await waitUntil(clause: clause, "the sidebar shows Tasks with a list read; tasks is \(describe(model.tasks)), mode \(model.sidebarMode)") {
            switch model.tasks {
            case .notRead, .reading: false
            default: model.sidebarMode == .tasks
            }
        }
    }

    /// Waits until `tasks` is `expected`.
    @MainActor
    @discardableResult
    func waitTasks(_ expected: ViewerTasks, clause: String) async -> Bool {
        await waitUntil(clause: clause, "tasks became \(describe(expected)); it is \(describe(model.tasks))") { model.tasks == expected }
    }

    static var todoPath: String { "/tmp/P/clear/todo.json" }

    /// Waits until the model watches `clear/todo.json` of the folder at `root` (or, for `false`, no longer does).
    @MainActor
    @discardableResult
    func waitWatchingTodo(_ watching: Bool, root: String = "/tmp/P", clause: String) async -> Bool {
        let file = url(root + "/clear/todo.json")
        return await waitUntil(clause: clause, "the model \(watching ? "watches" : "no longer watches") \(file.path); it watches \(watcher.watchedPaths.sorted())") {
            (watcher.liveCount(file) > 0) == watching
        }
    }
}
