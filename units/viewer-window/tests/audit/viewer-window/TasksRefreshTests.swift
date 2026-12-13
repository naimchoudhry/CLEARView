import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract

// Requirement 16, clauses 16.16 (when the list is brought up to date), 16.9 (Refresh) and 16.10 (allowing a project). The
// clear runner is `FakeClear`: it runs no program. The evidence reader keeps giving the list it was given after a refresh,
// so a list that was out of date stays so, as 16.16 says a list read after a refresh isn't refreshed again.

private let todoFile = url(FullHarness.todoPath)
private let todo = ["todo"]

private func outOfDate(_ tasks: [EvidenceTask] = TaskSample.sampleList.tasks) -> EvidenceTaskList {
    TaskSample.list(tasks, outOfDate: true)
}

private func upToDate(_ tasks: [EvidenceTask] = TaskSample.sampleList.tasks) -> EvidenceTaskList {
    TaskSample.list(tasks, outOfDate: false)
}

/// Waits for `count` runs to have ended, the list to have been read `reads` times, and no refresh to run or wait. A
/// reading is counted as it begins, and the refresh lasts until it has ended (16.9).
@MainActor
private func settle(_ h: FullHarness, runs: Int, reads: Int, clause: String) async {
    _ = await waitUntil(clause: clause, "\(runs) run(s) ended and \(reads) reading(s) of the list; \(h.clear.finishedCount) run(s) ended (\(h.clear.arguments)), \(h.evidence.taskReadings) reading(s)") {
        h.clear.finishedCount >= runs && h.evidence.taskReadings >= reads && !h.model.isRefreshingTasks
    }
}

/// Lets anything unexpected happen: the model gets `milliseconds`.
@MainActor
private func quiet(_ milliseconds: Int = 150) async { try? await Task.sleep(for: .milliseconds(milliseconds)) }

// MARK: 16.16

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: example: choosing Tasks with a list that is out of date, in an allowed project, runs todo once and reads the list again after it, and a report of clear/todo.json then runs nothing")
func refreshOnChoosing() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(outOfDate()), clear: clear)
    h.model.sidebarMode = .tasks
    await settle(h, runs: 1, reads: 2, clause: "16.16")
    await quiet()
    #expect(clear.arguments == [todo], "clause 16.16: expected the runner to have run [todo] once, got \(clear.arguments)")
    #expect(clear.runs.map(\.folder) == ["/tmp/P"], "clause 16.16: expected the run in /tmp/P, got \(clear.runs.map(\.folder))")
    #expect(h.events.all == ["read", "start: todo", "end: todo", "read"], "clause 16.16: expected the list read, todo run, then the list read again, got \(h.events.all)")
    #expect(h.evidence.taskReadings == 2, "clause 16.16: expected 2 readings, got \(h.evidence.taskReadings)")
    #expect(h.model.tasks == .read(outOfDate()), "clause 16.16: expected the list shown as read, got \(describe(h.model.tasks))")
    // The file the run wrote is reported: the list is read again, and nothing else runs.
    #expect(await h.waitWatchingTodo(true, clause: "16.16"), "clause 16.16: expected the model to watch \(FullHarness.todoPath)")
    h.watcher.report(todoFile)
    await settle(h, runs: 1, reads: 3, clause: "16.16")
    await quiet()
    #expect(clear.arguments == [todo], "clause 16.16: after the watcher reported clear/todo.json: expected no other run, got \(clear.arguments)")
    #expect(h.evidence.taskReadings == 3, "clause 16.16: after the watcher reported clear/todo.json: expected 3 readings, got \(h.evidence.taskReadings)")
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: example: a list that isn't out of date, or a runner that doesn't allow the folder, runs nothing and asks nothing")
func refreshNotWhenUpToDateOrNotAllowed() async {
    let fresh = FakeClear(allowing: ["/tmp/P"])
    let a = await FullHarness.tasksProject(evidence: TaskSample.reader(upToDate()), clear: fresh)
    await a.chooseTasks(clause: "16.16")
    await a.model.windowDidBecomeKey().value
    await quiet()
    #expect(fresh.arguments.isEmpty, "clause 16.16: a list that isn't out of date: expected no run, got \(fresh.arguments)")

    let notAllowed = FakeClear()
    let b = await FullHarness.tasksProject(evidence: TaskSample.reader(outOfDate()), clear: notAllowed)
    await b.chooseTasks(clause: "16.16")
    await b.model.windowDidBecomeKey().value
    await quiet()
    #expect(notAllowed.arguments.isEmpty, "clause 16.16: a runner that doesn't allow /tmp/P: expected no run, got \(notAllowed.arguments)")
    #expect(b.model.clearPermissionQuestion == nil, "clause 16.16: Must not refresh the list of a project that isn't allowed but for a click: expected no question, got \(describe(b.model.clearPermissionQuestion as Any))")
    #expect(notAllowed.allowCalls.isEmpty, "clause 16.16: expected the project's permission not changed, got \(notAllowed.allowCalls)")
    #expect(b.evidence.taskReadings == 2, "clause 16.16: expected the two readings the two events make, got \(b.evidence.taskReadings)")
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: a project with no list yet is brought up to date too, in an allowed project")
func refreshWhenNoList() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    let evidence = TaskSample.reader(nil)
    let h = await FullHarness.tasksProject(evidence: evidence, clear: clear)
    h.model.sidebarMode = .tasks
    await settle(h, runs: 1, reads: 2, clause: "16.16")
    #expect(clear.arguments == [todo], "clause 16.16: no list: expected the runner to run [todo], got \(clear.arguments)")
    #expect(h.events.all == ["read", "start: todo", "end: todo", "read"], "clause 16.16: no list: expected read, todo, read, got \(h.events.all)")
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: the window becoming key while Tasks is shown reads the list, runs todo when it is out of date, and its task finishes once the list has been read again; a list read after a refresh isn't refreshed again")
func refreshOnBecomingKey() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(outOfDate()), clear: clear)
    h.model.sidebarMode = .tasks
    await settle(h, runs: 1, reads: 2, clause: "16.16")
    await quiet()
    #expect(clear.runCount == 1, "clause 16.16: instrument fault: expected one run after choosing Tasks, got \(clear.runCount)")
    let key = h.model.windowDidBecomeKey()
    #expect(await finishes(key, clause: "16.16", "windowDidBecomeKey() with an out of date list and an allowed project"), "clause 16.16: windowDidBecomeKey() never finished")
    #expect(clear.arguments == [todo, todo], "clause 16.16: becoming key: expected one more run of [todo], got \(clear.arguments)")
    #expect(h.evidence.taskReadings == 4, "clause 16.16: becoming key: expected the list read, and read again after the run (4 readings in all), got \(h.evidence.taskReadings)")
    #expect(h.events.suffix(4) == ["read", "start: todo", "end: todo", "read"], "clause 16.16: becoming key: expected a reading, a run, then a reading, got \(h.events.all)")
    await quiet()
    #expect(clear.runCount == 2, "clause 16.16: expected nothing else to run, got \(clear.arguments)")
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: opening a CLEAR project in a window whose sidebar shows Tasks reads its list and runs todo in that project when the list is out of date")
func refreshOnOpeningProject() async {
    let clear = FakeClear(allowing: ["/tmp/P", "/tmp/R"])
    let evidence = TaskSample.reader(upToDate())
    let h = await FullHarness.tasksProject(evidence: evidence, clear: clear)
    await h.chooseTasks(clause: "16.16")
    let before = h.evidence.taskReadings
    evidence.setTasks(outOfDate())
    await h.openFolder(url("/tmp/R"), files: TaskSample.files)
    await settle(h, runs: 1, reads: before + 2, clause: "16.16")
    await quiet()
    #expect(clear.runs.map(\.folder) == ["/tmp/R"], "clause 16.16: expected one run, in /tmp/R, got \(clear.runs)")
    #expect(clear.arguments == [todo], "clause 16.16: expected [todo], got \(clear.arguments)")
    #expect(h.evidence.taskFolders.last == "/tmp/R", "clause 16.16: expected the list read again for /tmp/R, got \(h.evidence.taskFolders)")
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: a refresh that already runs isn't asked for again by becoming key or by a report of the file")
func refreshNotWhileRunning() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.hold("todo")
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(outOfDate()), clear: clear)
    h.model.sidebarMode = .tasks
    _ = await waitUntil(clause: "16.16", "the first refresh began; runs \(clear.arguments)") { clear.runCount >= 1 }
    #expect(await finishes(h.model.windowDidBecomeKey(), clause: "16.16", "windowDidBecomeKey() while a refresh runs"), "clause 16.16: windowDidBecomeKey() never finished while a refresh runs")
    await quiet()
    #expect(clear.runCount == 1, "clause 16.16: becoming key while a refresh runs: expected no second run, got \(clear.arguments)")
    clear.releaseAll()
    await settle(h, runs: 1, reads: 3, clause: "16.16")
    await quiet()
    #expect(clear.arguments == [todo], "clause 16.16: once released: expected one run in all, got \(clear.arguments)")
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: Must not: while the sidebar shows Files, Search or Evidence, nothing is refreshed, even for a list that is out of date or missing")
func refreshMustNotElsewhere() async {
    for list in [outOfDate(), nil] {
        let clear = FakeClear(allowing: ["/tmp/P"])
        let h = await FullHarness.tasksProject(evidence: TaskSample.reader(list), clear: clear)
        for mode in [ViewerSidebarMode.files, .search, .evidence] {
            h.model.sidebarMode = mode
            await h.model.windowDidBecomeKey().value
        }
        await quiet()
        #expect(clear.arguments.isEmpty, "clause 16.16: list \(describe(list as Any)): expected no run while Files, Search and Evidence were shown, got \(clear.arguments)")
        #expect(h.evidence.taskReadings == 0, "clause 16.16: expected no reading of the list, got \(h.evidence.taskReadings)")
        // After Tasks was shown and left, the same.
        h.model.sidebarMode = .tasks
        await settle(h, runs: 1, reads: 2, clause: "16.16")
        h.model.sidebarMode = .evidence
        let runs = clear.runCount
        await h.model.windowDidBecomeKey().value
        await quiet()
        #expect(clear.runCount == runs, "clause 16.16: Evidence chosen after Tasks: expected no more runs than \(runs), got \(clear.arguments)")
    }
}

/// What 16.16 says should happen, simulated: the readings and the runs a list of `steps` causes.
private enum Step: CustomStringConvertible {
    case choose(ViewerSidebarMode), key, report
    var description: String {
        switch self {
        case .choose(let mode): "choose \(mode)"
        case .key: "key"
        case .report: "report"
        }
    }
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: property: any run of choosing sections, becoming key and reports reads the list and runs todo exactly when the clause says")
func refreshProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 16600)
    let modes: [ViewerSidebarMode] = [.files, .search, .evidence, .tasks]
    for round in 0..<100 {
        let kind = Int.random(in: 0..<3, using: &rng)   // 0: none, 1: out of date, 2: up to date
        let list: EvidenceTaskList? = kind == 0 ? nil : TaskSample.list(TaskSample.sampleList.tasks, outOfDate: kind == 1)
        let allowed = Bool.random(using: &rng)
        let clear = FakeClear(allowing: allowed ? ["/tmp/P"] : [])
        let h = await FullHarness.tasksProject(evidence: TaskSample.reader(list), clear: clear)
        let refreshes = allowed && kind != 2
        var mode = ViewerSidebarMode.files
        var reads = 0, runs = 0
        var trace: [Step] = []
        for _ in 0..<8 {
            switch Int.random(in: 0..<3, using: &rng) {
            case 0:
                let next = modes.randomElement(using: &rng)!
                trace.append(.choose(next))
                if next == mode { continue }
                h.model.sidebarMode = next
                mode = next
                if next == .tasks { reads += 1; if refreshes { runs += 1; reads += 1 } }
            case 1:
                trace.append(.key)
                await h.model.windowDidBecomeKey().value
                if mode == .tasks { reads += 1; if refreshes { runs += 1; reads += 1 } }
            default:
                trace.append(.report)
                if mode == .tasks {
                    _ = await h.waitWatchingTodo(true, clause: "16.16")
                    h.watcher.report(todoFile)
                    reads += 1
                }
            }
            await settle(h, runs: runs, reads: reads, clause: "16.16")
        }
        await quiet(30)
        #expect(clear.runCount == runs, "clause 16.16: round \(round): \(kind == 0 ? "no list" : kind == 1 ? "out of date" : "up to date"), \(allowed ? "allowed" : "not allowed"), after \(trace): expected \(runs) run(s), got \(clear.arguments) \(seedNote(rng))")
        #expect(h.evidence.taskReadings == reads, "clause 16.16: round \(round): after \(trace): expected \(reads) reading(s), got \(h.evidence.taskReadings) \(seedNote(rng))")
        #expect(clear.runs.allSatisfy { $0.arguments == todo && $0.allowedWhenAsked }, "clause 16.16: round \(round): expected only allowed runs of [todo], got \(clear.runs) \(seedNote(rng))")
    }
}

// MARK: 16.16, what CV-14 adds: the git repository, and the stop after an alert

private let refreshFailedTitle = "Couldn't refresh the Tasks list"

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: example: with a reader that says the folder holds no git repository, choosing Tasks and becoming key give .noRepository, read the list 0 times, run nothing and ask nothing, with a runner that allows the folder and with one that doesn't")
func repositoryNoneExample() async {
    for allowed in [true, false] {
        let clear = FakeClear(allowing: allowed ? ["/tmp/P"] : [])
        let evidence = TaskSample.reader(outOfDate())
        evidence.setHoldsRepository(false)
        let h = await FullHarness.tasksProject(evidence: evidence, clear: clear)
        await h.chooseTasks(clause: "16.16")
        await h.model.windowDidBecomeKey().value
        await quiet()
        let context = allowed ? "a runner that allows /tmp/P" : "a runner that doesn't allow /tmp/P"
        #expect(h.model.tasks == .noRepository, "clause 16.16: \(context): expected .noRepository, got \(describe(h.model.tasks))")
        #expect(evidence.taskReadings == 0, "clause 16.16: \(context): expected the list read 0 times, got \(evidence.taskReadings)")
        #expect(clear.arguments.isEmpty, "clause 16.16: \(context): expected nothing to run, got \(clear.arguments)")
        #expect(h.model.clearPermissionQuestion == nil, "clause 16.16: \(context): expected no question, got \(describe(h.model.clearPermissionQuestion as Any))")
        #expect(h.model.alert == nil, "clause 16.16: \(context): expected no alert, got \(describe(h.model.alert as Any))")
    }
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: Must not: in a folder that holds no git repository, no list is read, nothing runs and no question is asked, whatever list the reader holds, for opening the folder and the sidebar's other events")
func repositoryNoneMustNot() async {
    for list in [nil, outOfDate(), upToDate()] as [EvidenceTaskList?] {
        let clear = FakeClear(allowing: ["/tmp/P", "/tmp/R"])
        let evidence = TaskSample.reader(list)
        evidence.setHoldsRepository(false)
        let h = await FullHarness.tasksProject(evidence: evidence, clear: clear)
        await h.chooseTasks(clause: "16.16")
        await h.openFolder(url("/tmp/R"), files: TaskSample.files)
        await h.waitTasks(.noRepository, clause: "16.16")
        h.model.sidebarMode = .files
        h.model.sidebarMode = .tasks
        await h.model.windowDidBecomeKey().value
        await quiet()
        let context = "list \(describe(list as Any)), after choosing, opening /tmp/R, leaving and choosing Tasks, and becoming key"
        #expect(evidence.taskReadings == 0, "clause 16.16: \(context): expected the list never read, got \(evidence.taskReadings) reading(s) for \(evidence.taskFolders)")
        #expect(clear.arguments.isEmpty, "clause 16.16: \(context): expected nothing to run, got \(clear.arguments)")
        #expect(h.model.clearPermissionQuestion == nil, "clause 16.16: \(context): expected no question, got \(describe(h.model.clearPermissionQuestion as Any))")
        #expect(h.model.tasks == .noRepository, "clause 16.16: \(context): expected .noRepository, got \(describe(h.model.tasks))")
    }
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: the Viewer asks the reader about the opened folder before it reads the list, on choosing Tasks, on becoming key, on a report of the watcher and on opening a project in a window showing Tasks")
func repositoryAskedBeforeReading() async {
    let evidence = TaskSample.reader(upToDate())
    let h = await FullHarness.tasksProject(evidence: evidence)
    #expect(evidence.repositoryQuestions.isEmpty, "clause 16.16: instrument fault: expected no question before Tasks is chosen, got \(evidence.repositoryQuestions)")
    await h.chooseTasks(clause: "16.16")
    #expect(evidence.repositoryQuestions == ["/tmp/P"], "clause 16.16: choosing Tasks: expected one question, about /tmp/P, got \(evidence.repositoryQuestions)")
    #expect(evidence.taskReadingsAtQuestions == [0], "clause 16.16: choosing Tasks: expected the question asked before any reading of the list, with readings begun at the time \(evidence.taskReadingsAtQuestions)")
    await h.model.windowDidBecomeKey().value
    #expect(evidence.repositoryQuestions == ["/tmp/P", "/tmp/P"], "clause 16.16: becoming key: expected a second question, got \(evidence.repositoryQuestions)")
    #expect(evidence.taskReadingsAtQuestions == [0, 1], "clause 16.16: becoming key: expected the question asked after 1 reading and before the 2nd, with readings begun at the time \(evidence.taskReadingsAtQuestions)")
    // A report of the watcher asks before it reads, in the same way.
    #expect(await h.waitWatchingTodo(true, clause: "16.16"), "clause 16.16: expected the model to watch \(FullHarness.todoPath)")
    h.watcher.report(url(FullHarness.todoPath))
    await h.waitTaskReadings(3, clause: "16.16")
    #expect(evidence.repositoryQuestions == ["/tmp/P", "/tmp/P", "/tmp/P"], "clause 16.16: the watcher reported clear/todo.json: expected a third question, got \(evidence.repositoryQuestions)")
    #expect(evidence.taskReadingsAtQuestions == [0, 1, 2], "clause 16.16: the watcher reported clear/todo.json: expected the question asked after 2 readings and before the 3rd, with readings begun at the time \(evidence.taskReadingsAtQuestions)")
    let before = evidence.taskReadings
    await h.openFolder(url("/tmp/R"), files: TaskSample.files)
    await h.waitTaskReadings(before + 1, clause: "16.16")
    #expect(evidence.repositoryQuestions.last == "/tmp/R", "clause 16.16: opening /tmp/R in a window showing Tasks: expected a question about /tmp/R, got \(evidence.repositoryQuestions)")
    #expect(evidence.taskReadingsAtQuestions.last == before, "clause 16.16: opening /tmp/R: expected the question asked before the reading (after \(before) readings), with readings begun at the time \(evidence.taskReadingsAtQuestions)")
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: WHILE: when the watcher reports clear/todo.json and the reader says the folder holds no git repository, the list is not read, nothing runs and no question is asked, with a runner that allows the folder and with one that doesn't")
func watcherReportNoRepository() async {
    for allowed in [true, false] {
        let clear = FakeClear(allowing: allowed ? ["/tmp/P"] : [])
        let evidence = TaskSample.reader(upToDate())
        let h = await FullHarness.tasksProject(evidence: evidence, clear: clear)
        await h.chooseTasks(clause: "16.16")
        let context = allowed ? "a runner that allows /tmp/P" : "a runner that doesn't allow /tmp/P"
        #expect(h.model.tasks == .read(upToDate()), "clause 16.16: \(context): instrument fault: expected the list read, got \(describe(h.model.tasks))")
        #expect(await h.waitWatchingTodo(true, clause: "16.16"), "clause 16.16: \(context): expected the model to watch \(FullHarness.todoPath)")
        evidence.setHoldsRepository(false)
        let reads = evidence.taskReadings
        let questions = evidence.repositoryQuestions.count
        h.watcher.report(url(FullHarness.todoPath))
        await h.waitTasks(.noRepository, clause: "16.16")
        await quiet()
        #expect(evidence.repositoryQuestions.count == questions + 1, "clause 16.16: \(context): expected one question about the folder for the report, got \(evidence.repositoryQuestions.count - questions)")
        #expect(evidence.taskReadings == reads, "clause 16.16: \(context): expected the list not read again (\(reads) readings), got \(evidence.taskReadings)")
        #expect(clear.arguments.isEmpty, "clause 16.16: \(context): expected nothing to run, got \(clear.arguments)")
        #expect(h.model.clearPermissionQuestion == nil, "clause 16.16: \(context): expected no question, got \(describe(h.model.clearPermissionQuestion as Any))")
        // A second report, with the reader still saying no, asks again and reads nothing.
        h.watcher.report(url(FullHarness.todoPath))
        _ = await waitUntil(clause: "16.16", "a second question about the folder; \(evidence.repositoryQuestions.count) asked, expected \(questions + 2)") {
            evidence.repositoryQuestions.count >= questions + 2
        }
        await quiet()
        #expect(evidence.taskReadings == reads, "clause 16.16: \(context): second report: expected the list not read again (\(reads) readings), got \(evidence.taskReadings)")
        #expect(clear.arguments.isEmpty, "clause 16.16: \(context): second report: expected nothing to run, got \(clear.arguments)")
        #expect(h.model.tasks == .noRepository, "clause 16.16: \(context): second report: expected .noRepository, got \(describe(h.model.tasks))")
    }
}

@MainActor
private func noRepositoryProject(allowed: Bool, list: EvidenceTaskList? = TaskSample.actionList) async -> (FullHarness, FakeClear, FakeEvidence) {
    let clear = FakeClear(allowing: allowed ? ["/tmp/P"] : [])
    let evidence = TaskSample.reader(list)
    evidence.setHoldsRepository(false)
    let h = await FullHarness.tasksProject(evidence: evidence, clear: clear)
    await h.chooseTasks(clause: "16.16")
    return (h, clear, evidence)
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: example: after the reader has said the folder holds no git repository, refreshTasks() runs nothing and asks nothing, with a runner that allows the folder and with one that doesn't")
func refreshAfterNoRepository() async {
    for allowed in [true, false] {
        let (h, clear, evidence) = await noRepositoryProject(allowed: allowed)
        let context = allowed ? "a runner that allows /tmp/P" : "a runner that doesn't allow /tmp/P"
        #expect(h.model.tasks == .noRepository, "clause 16.16: \(context): instrument fault: expected .noRepository, got \(describe(h.model.tasks))")
        #expect(await finishes(h.model.refreshTasks(), clause: "16.16", "refreshTasks() with no git repository"), "clause 16.16: \(context): refreshTasks() never finished")
        await quiet()
        #expect(clear.arguments.isEmpty, "clause 16.16: \(context): refreshTasks(): expected nothing to run, got \(clear.arguments)")
        #expect(h.model.clearPermissionQuestion == nil, "clause 16.16: \(context): refreshTasks(): expected no question, got \(describe(h.model.clearPermissionQuestion as Any))")
        #expect(evidence.taskReadings == 0, "clause 16.16: \(context): refreshTasks(): expected the list not read, got \(evidence.taskReadings) reading(s)")
        #expect(h.model.alert == nil, "clause 16.16: \(context): refreshTasks(): expected no alert, got \(describe(h.model.alert as Any))")
    }
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: example: after the reader has said the folder holds no git repository, perform of a task's action runs nothing and asks nothing, with a runner that allows the folder and with one that doesn't")
func performAfterNoRepository() async {
    let actions: [(EvidenceTaskAction, EvidenceTask, String?)] = [
        (TaskSample.approve, TaskSample.gateTask, nil), (TaskSample.pass, TaskSample.checkTask, "Looks right"),
        (TaskSample.sign, TaskSample.signTask, nil), (TaskSample.run, TaskSample.reportTask, nil),
    ]
    for allowed in [true, false] {
        let (h, clear, evidence) = await noRepositoryProject(allowed: allowed)
        let context = allowed ? "a runner that allows /tmp/P" : "a runner that doesn't allow /tmp/P"
        for (action, task, note) in actions {
            #expect(await finishes(h.model.perform(action, of: task, note: note), clause: "16.16", "perform of \(action.arguments) with no git repository"), "clause 16.16: \(context): perform of \(action.arguments) never finished")
            await quiet(50)
            #expect(clear.arguments.isEmpty, "clause 16.16: \(context): perform of \(action.arguments): expected nothing to run, got \(clear.arguments)")
            #expect(h.model.clearPermissionQuestion == nil, "clause 16.16: \(context): perform of \(action.arguments): expected no question, got \(describe(h.model.clearPermissionQuestion as Any))")
            #expect(h.model.runningTask == nil && h.model.waitingTasks.isEmpty, "clause 16.16: \(context): perform of \(action.arguments): expected no running or waiting task, got \(describe(h.model.runningTask as Any)), \(h.model.waitingTasks)")
            #expect(h.model.alert == nil, "clause 16.16: \(context): perform of \(action.arguments): expected no alert, got \(describe(h.model.alert as Any))")
        }
        #expect(evidence.taskReadings == 0, "clause 16.16: \(context): after the actions: expected the list not read, got \(evidence.taskReadings) reading(s)")
    }
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: Must not: in a folder the reader last said holds no git repository, a click (refreshTasks) or an action (perform) runs nothing, asks nothing and reads nothing, whether the project is allowed or isn't, whatever list the reader holds")
func clickAndActionMustNotInNoRepository() async {
    for list in [nil, outOfDate(), upToDate(TaskSample.actionList.tasks)] as [EvidenceTaskList?] {
        for allowed in [true, false] {
            let (h, clear, evidence) = await noRepositoryProject(allowed: allowed, list: list)
            let context = "list \(describe(list as Any)), \(allowed ? "allowed" : "not allowed")"
            await h.model.refreshTasks().value
            await h.model.perform(TaskSample.approve, of: TaskSample.gateTask, note: nil).value
            await h.model.windowDidBecomeKey().value
            await quiet()
            #expect(clear.runCount == 0, "clause 16.16: \(context): expected no run, got \(clear.arguments)")
            #expect(h.model.clearPermissionQuestion == nil, "clause 16.16: \(context): expected no question, got \(describe(h.model.clearPermissionQuestion as Any))")
            #expect(evidence.taskReadings == 0, "clause 16.16: \(context): expected no reading, got \(evidence.taskReadings)")
            #expect(h.model.tasks == .noRepository, "clause 16.16: \(context): expected .noRepository, got \(describe(h.model.tasks))")
        }
    }
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: each time it is asked the Viewer follows the reader's answer: a repository that appears gives the list when the window becomes key, and one that goes gives .noRepository")
func repositoryAnswerFollowed() async {
    let evidence = TaskSample.reader(upToDate())
    evidence.setHoldsRepository(false)
    let h = await FullHarness.tasksProject(evidence: evidence)
    await h.chooseTasks(clause: "16.16")
    #expect(h.model.tasks == .noRepository, "clause 16.16: instrument fault: expected .noRepository, got \(describe(h.model.tasks))")
    evidence.setHoldsRepository(true)
    await h.model.windowDidBecomeKey().value
    await h.waitTasks(.read(upToDate()), clause: "16.16")
    #expect(h.model.tasks == .read(upToDate()), "clause 16.16: the folder now holds a repository, window became key: expected the list, got \(describe(h.model.tasks))")
    evidence.setHoldsRepository(false)
    let reads = evidence.taskReadings
    await h.model.windowDidBecomeKey().value
    await h.waitTasks(.noRepository, clause: "16.16")
    #expect(h.model.tasks == .noRepository, "clause 16.16: the folder no longer holds a repository, window became key: expected .noRepository, got \(describe(h.model.tasks))")
    #expect(evidence.taskReadings == reads, "clause 16.16: the folder no longer holds a repository: expected no more readings than \(reads), got \(evidence.taskReadings)")
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: example: a refresh that ends with the alert is not repeated by becoming key; refreshTasks() runs it again; after a run that succeeds, becoming key refreshes an out of date list again")
func refreshStopsAfterAlert() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setRun(status: 1, output: "boom", forFirstArgument: "todo")
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(nil), clear: clear)
    h.model.sidebarMode = .tasks
    await settle(h, runs: 1, reads: 2, clause: "16.16")
    await quiet()
    #expect(clear.runCount == 1, "clause 16.16: choosing Tasks with no list: expected [todo] run once, got \(clear.arguments)")
    #expect(h.model.alert?.title == refreshFailedTitle, "clause 16.16: expected the alert titled \"\(refreshFailedTitle)\", got \(describe(h.model.alert as Any))")
    for round in 1...3 {
        h.model.alert = nil
        #expect(await finishes(h.model.windowDidBecomeKey(), clause: "16.16", "windowDidBecomeKey() after the alert"), "clause 16.16: windowDidBecomeKey() never finished")
        await quiet()
        #expect(clear.runCount == 1, "clause 16.16: becoming key (time \(round)) after the alert was closed: expected still 1 run, got \(clear.arguments)")
        #expect(h.model.alert == nil, "clause 16.16: becoming key (time \(round)) after the alert was closed: expected no alert, got \(describe(h.model.alert as Any))")
    }
    #expect(await finishes(h.model.refreshTasks(), clause: "16.16", "refreshTasks() after the alert"), "clause 16.16: refreshTasks() never finished")
    #expect(clear.runCount == 2, "clause 16.16: refreshTasks() after the alert: expected 2 runs, got \(clear.arguments)")
    #expect(h.model.alert?.title == refreshFailedTitle, "clause 16.16: refreshTasks() failing again: expected the alert again, got \(describe(h.model.alert as Any))")
    clear.setRun(status: 0, output: "", forFirstArgument: "todo")
    h.evidence.setTasks(outOfDate())
    #expect(await finishes(h.model.refreshTasks(), clause: "16.16", "refreshTasks() that succeeds"), "clause 16.16: refreshTasks() never finished")
    #expect(clear.runCount == 3, "clause 16.16: refreshTasks() with a run that exits with 0: expected 3 runs, got \(clear.arguments)")
    #expect(await finishes(h.model.windowDidBecomeKey(), clause: "16.16", "windowDidBecomeKey() after a refresh succeeded"), "clause 16.16: windowDidBecomeKey() never finished")
    await settle(h, runs: 4, reads: h.evidence.taskReadings, clause: "16.16")
    #expect(clear.runCount == 4, "clause 16.16: becoming key with an out of date list after a refresh succeeded: expected 4 runs, got \(clear.arguments)")
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: Must not: once a refresh has ended with the alert, choosing Tasks again, becoming key and reports of the file refresh nothing; opening a folder in the window refreshes again")
func refreshStoppedUntilFolderOpened() async {
    let clear = FakeClear(allowing: ["/tmp/P", "/tmp/R"])
    clear.setRun(status: 1, output: "boom", forFirstArgument: "todo")
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(outOfDate()), clear: clear)
    h.model.sidebarMode = .tasks
    await settle(h, runs: 1, reads: 2, clause: "16.16")
    #expect(h.model.alert?.title == refreshFailedTitle, "clause 16.16: instrument fault: expected the alert, got \(describe(h.model.alert as Any))")
    h.model.alert = nil
    h.model.sidebarMode = .files
    h.model.sidebarMode = .tasks
    await h.model.windowDidBecomeKey().value
    #expect(await h.waitWatchingTodo(true, clause: "16.16"), "clause 16.16: expected the model to watch \(FullHarness.todoPath)")
    h.watcher.report(todoFile)
    await quiet()
    #expect(clear.runCount == 1, "clause 16.16: after the alert: choosing Tasks again, becoming key and a report of the file: expected still 1 run, got \(clear.arguments)")
    #expect(h.model.alert == nil, "clause 16.16: after the alert: expected no new alert, got \(describe(h.model.alert as Any))")
    // A folder opened in the window starts refreshing again, here and, after its own failure, there again.
    await h.openFolder(url("/tmp/R"), files: TaskSample.files)
    await settle(h, runs: 2, reads: 0, clause: "16.16")
    #expect(clear.runs.map(\.folder) == ["/tmp/P", "/tmp/R"], "clause 16.16: opening /tmp/R in the window: expected a run there, got \(clear.runs.map(\.folder))")
    await quiet()
    h.model.alert = nil
    await h.model.windowDidBecomeKey().value
    await quiet()
    #expect(clear.runCount == 2, "clause 16.16: after the second alert: becoming key: expected still 2 runs, got \(clear.arguments)")
    await h.openFolder(url("/tmp/P"), files: TaskSample.files)
    await settle(h, runs: 3, reads: 0, clause: "16.16")
    #expect(clear.runs.map(\.folder) == ["/tmp/P", "/tmp/R", "/tmp/P"], "clause 16.16: opening /tmp/P in the window again: expected a run there, got \(clear.runs.map(\.folder))")
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: Must not: whatever made the refresh fail, a runner that throws or a run that exits with a status, becoming key refreshes nothing until a click or an action")
func refreshStoppedWhateverFailed() async {
    let failures: [(String, Result<EvidenceClearRun, EvidenceError>)] = [
        ("no clear/bin/clear", .failure(.noClearCommand)),
        ("couldn't run", .failure(.couldNotRun("Exec format error"))),
        ("exit 127", .success(EvidenceClearRun(status: 127, output: "")))]
    for (name, result) in failures {
        let clear = FakeClear(allowing: ["/tmp/P"])
        clear.setResult(result, forFirstArgument: "todo")
        let h = await FullHarness.tasksProject(evidence: TaskSample.reader(outOfDate()), clear: clear)
        h.model.sidebarMode = .tasks
        await settle(h, runs: 1, reads: 2, clause: "16.16")
        await quiet()
        #expect(h.model.alert?.title == refreshFailedTitle, "clause 16.16: \(name): instrument fault: expected the alert, got \(describe(h.model.alert as Any))")
        h.model.alert = nil
        await h.model.windowDidBecomeKey().value
        await quiet()
        #expect(clear.runCount == 1, "clause 16.16: \(name): becoming key after the alert: expected still 1 run, got \(clear.arguments)")
        #expect(h.model.alert == nil, "clause 16.16: \(name): becoming key after the alert: expected no alert, got \(describe(h.model.alert as Any))")
    }
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: after the alert, an action refreshes the list as 16.13 says, and once that refresh succeeds becoming key refreshes an out of date list again")
func refreshResumesAfterAction() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setRun(status: 1, output: "boom", forFirstArgument: "todo")
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(TaskSample.list([TaskSample.reportTask], outOfDate: true)), clear: clear)
    h.model.sidebarMode = .tasks
    await settle(h, runs: 1, reads: 2, clause: "16.16")
    h.model.alert = nil
    await h.model.windowDidBecomeKey().value
    await quiet()
    #expect(clear.runCount == 1, "clause 16.16: instrument fault: expected the stop after the alert, got \(clear.arguments)")
    clear.setRun(status: 0, output: "", forFirstArgument: "todo")
    #expect(await finishes(h.model.perform(TaskSample.run, of: TaskSample.reportTask, note: nil), clause: "16.16", "perform(run)"), "clause 16.16: perform never finished")
    #expect(clear.arguments == [todo, ["report", "--spec", "a"], todo], "clause 16.16: an action after the alert: expected the action, then a refresh with [todo] that succeeds, got \(clear.arguments)")
    #expect(await finishes(h.model.windowDidBecomeKey(), clause: "16.16", "windowDidBecomeKey() after the action's refresh succeeded"), "clause 16.16: windowDidBecomeKey() never finished")
    await settle(h, runs: 4, reads: 0, clause: "16.16")
    #expect(clear.arguments == [todo, ["report", "--spec", "a"], todo, todo], "clause 16.16: becoming key, out of date, once a refresh succeeded: expected one more [todo], got \(clear.arguments)")
}

// clear-clause: viewer-window#16.16
// clear-needs: app
@Test("viewer-window#16.16: in the running app, in an allowed clone whose clear/bin/clear isn't executable, choosing Tasks shows the alert once; after OK it doesn't come back, coming back to the window runs nothing, and clicking Refresh shows it again",
      .disabled("NOT RUN: needs app: in an allowed clone of a demo CLEAR project (with its .git) whose clear/bin/clear was made not executable (chmod -x), choose Tasks: the alert \"Couldn't refresh the Tasks list\" shows once; click OK: it doesn't come back; click another app and then back to the window several times: no alert shows and no \"Updating…\" shows; click Refresh: the alert shows again; restore the permission (chmod +x) and click Refresh: the list shows; then open the same folder again in the window (or another project): choosing Tasks refreshes an out of date list again without a click"))
func refreshStopsInRunningApp() {}

// clear-clause: viewer-window#16.16
// clear-needs: app
@Test("viewer-window#16.16: in the running app, in a copy of a demo CLEAR project with no .git, choosing Tasks and coming back to the window show no alert, no Updating… and no question",
      .disabled("NOT RUN: needs app: open a copy of a demo CLEAR project with its .git removed (allowed or not) and choose Tasks: the line reads \"No git repository\"; click another app and then the window several times: no alert, no \"Updating…\" and no sheet \"Run this project's clear command?\" ever shows (the model's questions to the reader and runner are tested in this file)"))
func refreshNoRepositoryInRunningApp() {}

// MARK: 16.9

// clear-clause: viewer-window#16.9
@Test("viewer-window#16.9: example: refreshTasks in an allowed project runs todo in the folder once, and then the list was read")
func refreshExample() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(upToDate()), clear: clear)
    await h.chooseTasks(clause: "16.9")
    let reads = h.evidence.taskReadings
    let task = h.model.refreshTasks()
    #expect(await finishes(task, clause: "16.9", "refreshTasks()"), "clause 16.9: refreshTasks() never finished")
    #expect(clear.arguments == [todo], "clause 16.9: expected the runner to run [todo] once, got \(clear.arguments)")
    #expect(clear.runs.map(\.folder) == ["/tmp/P"], "clause 16.9: expected the run in /tmp/P, got \(clear.runs.map(\.folder))")
    #expect(h.evidence.taskReadings == reads + 1, "clause 16.9: expected the list read once more (\(reads + 1) in all), got \(h.evidence.taskReadings)")
    #expect(h.events.suffix(3) == ["start: todo", "end: todo", "read"], "clause 16.9: expected the run, then a reading, got \(h.events.all)")
    #expect(h.model.alert == nil, "clause 16.9: expected no alert after a run that succeeded, got \(describe(h.model.alert as Any))")
    #expect(!h.model.isRefreshingTasks, "clause 16.9: expected isRefreshingTasks false once the list has been read, got true")
}

// clear-clause: viewer-window#16.9
@Test("viewer-window#16.9: isRefreshingTasks is true from the click until the list has been read, whether the run or the reading is under way")
func refreshingFlag() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    let evidence = TaskSample.reader(upToDate())
    let h = await FullHarness.tasksProject(evidence: evidence, clear: clear)
    await h.chooseTasks(clause: "16.9")
    #expect(!h.model.isRefreshingTasks, "clause 16.9: instrument fault: expected isRefreshingTasks false before the click, got true")
    clear.hold("todo")
    let task = h.model.refreshTasks()
    #expect(h.model.isRefreshingTasks, "clause 16.9: expected isRefreshingTasks true from the click, got false")
    _ = await waitUntil(clause: "16.9", "the run began; runs \(clear.arguments)") { clear.runCount >= 1 }
    #expect(h.model.isRefreshingTasks, "clause 16.9: while the run is under way: expected isRefreshingTasks true, got false")
    let reads = evidence.taskReadings
    evidence.holdTasks()
    clear.releaseAll()
    await h.waitTaskReadings(reads + 1, clause: "16.9")
    #expect(h.model.isRefreshingTasks, "clause 16.9: after the run ended and while the list is being read: expected isRefreshingTasks true, got false")
    evidence.releaseTasks()
    #expect(await finishes(task, clause: "16.9", "refreshTasks() once the list has been read"), "clause 16.9: refreshTasks() never finished")
    #expect(!h.model.isRefreshingTasks, "clause 16.9: once the list has been read: expected isRefreshingTasks false, got true")
}

private func numbered(_ count: Int) -> String { (1...count).map { "line \($0)" }.joined(separator: "\n") }

private func refreshFailure(_ clear: FakeClear) async -> FullHarness {
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(upToDate()), clear: clear)
    await h.chooseTasks(clause: "16.9")
    _ = await finishes(h.model.refreshTasks(), clause: "16.9", "refreshTasks() of a run that doesn't succeed")
    return h
}

// clear-clause: viewer-window#16.9
@Test("viewer-window#16.9: example: a run that exits with 1 and 30 lines of output shows the alert Couldn't refresh the Tasks list with the last 20 lines")
func refreshFailureExample() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setRun(status: 1, output: numbered(30), forFirstArgument: "todo")
    let h = await refreshFailure(clear)
    let expected = (11...30).map { "line \($0)" }.joined(separator: "\n")
    #expect(h.model.alert?.title == "Couldn't refresh the Tasks list", "clause 16.9: expected the alert titled \"Couldn't refresh the Tasks list\", got \(describe(h.model.alert as Any))")
    #expect(h.model.alert?.text == expected, "clause 16.9: expected the text \"line 11\" to \"line 30\", one per line, got \(describe(h.model.alert?.text as Any))")
    #expect(!h.model.isRefreshingTasks, "clause 16.9: expected isRefreshingTasks false once the refresh failed, got true")
}

// clear-clause: viewer-window#16.9
@Test("viewer-window#16.9: example: a runner that throws noClearCommand gives the alert, saying that the project has no clear/bin/clear; one that couldn't start it gives its reason")
func refreshFailureWhyNotRun() async {
    let none = FakeClear(allowing: ["/tmp/P"])
    none.setError(.noClearCommand, forFirstArgument: "todo")
    let a = await refreshFailure(none)
    #expect(a.model.alert?.title == "Couldn't refresh the Tasks list", "clause 16.9: .noClearCommand: expected the alert titled \"Couldn't refresh the Tasks list\", got \(describe(a.model.alert as Any))")
    #expect(a.model.alert?.text.contains("clear/bin/clear") == true, "clause 16.9: .noClearCommand: expected the text to say that the project has no clear/bin/clear, got \(describe(a.model.alert?.text as Any))")
    #expect(a.model.alert?.text.lowercased().contains("no ") == true || a.model.alert?.text.lowercased().contains("n't") == true || a.model.alert?.text.lowercased().contains("not") == true, "clause 16.9: .noClearCommand: expected the text to say that there is none, got \(describe(a.model.alert?.text as Any))")

    let couldNot = FakeClear(allowing: ["/tmp/P"])
    couldNot.setError(.couldNotRun("Exec format error"), forFirstArgument: "todo")
    let b = await refreshFailure(couldNot)
    #expect(b.model.alert?.title == "Couldn't refresh the Tasks list", "clause 16.9: .couldNotRun: expected the alert titled \"Couldn't refresh the Tasks list\", got \(describe(b.model.alert as Any))")
    #expect(b.model.alert?.text.contains("Exec format error") == true, "clause 16.9: .couldNotRun(\"Exec format error\"): expected the text to hold the reason, got \(describe(b.model.alert?.text as Any))")
}

// clear-clause: viewer-window#16.9
@Test("viewer-window#16.9: the alert's text is all the output when it has 20 lines or fewer, and the last 20 when it has 21")
func refreshFailureBoundary() async {
    for count in [1, 19, 20, 21] {
        let clear = FakeClear(allowing: ["/tmp/P"])
        clear.setRun(status: 2, output: numbered(count), forFirstArgument: "todo")
        let h = await refreshFailure(clear)
        let expected = (max(1, count - 19)...count).map { "line \($0)" }.joined(separator: "\n")
        #expect(h.model.alert?.text == expected, "clause 16.9: \(count) line(s) of output, exit 2: expected the text \(describe(expected)), got \(describe(h.model.alert?.text as Any))")
    }
}

// clear-clause: viewer-window#16.9
@Test("viewer-window#16.9: property: for any status other than 0 and any output, the alert's text is its last 20 lines")
func refreshFailureProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 1690)
    for round in 0..<100 {
        let lines = (0..<Int.random(in: 1...45, using: &rng)).map { n in "\(n) " + EvidenceSample.randomWord(&rng) }
        let output = lines.joined(separator: "\n")
        let status = Int32.random(in: 1...255, using: &rng)
        let clear = FakeClear(allowing: ["/tmp/P"])
        clear.setRun(status: status, output: output, forFirstArgument: "todo")
        let h = await refreshFailure(clear)
        #expect(h.model.alert?.title == "Couldn't refresh the Tasks list", "clause 16.9: round \(round): exit \(status): expected the alert titled \"Couldn't refresh the Tasks list\", got \(describe(h.model.alert?.title as Any)) \(seedNote(rng))")
        #expect(h.model.alert?.text == TaskActionOracle.lastLines(output), "clause 16.9: round \(round): \(lines.count) line(s), exit \(status): expected the last 20 lines, got \(describe(h.model.alert?.text as Any)) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#16.9
// clear-needs: app
@Test("viewer-window#16.9: in the running app, in an allowed demo CLEAR project with no list yet, clicking Refresh shows Updating… and then the list",
      .disabled("NOT RUN: needs app: in an allowed demo CLEAR project with no clear/todo.json, choose Tasks: the line reads \"No list yet\" (or the list is refreshed at once, 16.16); click Refresh: the line reads \"Updating…\" with a progress indicator in place of the button, then the list shows; make clear/bin/clear fail (for example exit 1 after printing a line): an alert titled \"Couldn't refresh the Tasks list\" shows that line"))
func refreshInRunningApp() {}

// MARK: 16.10

private func unallowed() async -> FullHarness {
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(upToDate(TaskSample.actionList.tasks)), clear: FakeClear())
    await h.chooseTasks(clause: "16.10")
    return h
}

// clear-clause: viewer-window#16.10
@Test("viewer-window#16.10: example: refreshTasks in a project that isn't allowed asks about P and runs nothing; Allow allows /tmp/P and runs todo; the question goes")
func allowExample() async {
    let h = await unallowed()
    h.model.refreshTasks()
    _ = await waitUntil(clause: "16.10", "the question was asked; it is \(describe(h.model.clearPermissionQuestion as Any))") { h.model.clearPermissionQuestion != nil }
    #expect(h.model.clearPermissionQuestion == "P", "clause 16.10: expected the question about \"P\", got \(describe(h.model.clearPermissionQuestion as Any))")
    await quiet()
    #expect(h.clear.arguments.isEmpty, "clause 16.10: expected nothing to run before the answer, got \(h.clear.arguments)")
    #expect(h.clear.allowCalls.isEmpty, "clause 16.10: expected the project's permission not changed before the answer, got \(h.clear.allowCalls)")

    let answer = h.model.answerClearPermissionQuestion(allow: true)
    #expect(await finishes(answer, clause: "16.10", "answerClearPermissionQuestion(allow: true)"), "clause 16.10: the answer never finished")
    #expect(h.clear.allowCalls == [.init(allowed: true, folder: "/tmp/P")], "clause 16.10: expected the runner told to allow /tmp/P, got \(h.clear.allowCalls)")
    #expect(h.clear.isAllowed(url("/tmp/P")), "clause 16.10: expected /tmp/P allowed, it isn't")
    #expect(h.clear.arguments == [todo], "clause 16.10: expected [todo] to have run, got \(h.clear.arguments)")
    #expect(h.clear.runs.first?.allowedWhenAsked == true, "clause 16.10: expected the project allowed by the time it ran, it wasn't")
    #expect(h.events.suffix(3) == ["start: todo", "end: todo", "read"], "clause 16.10: expected the run, then the list read again, got \(h.events.all)")
    #expect(h.model.clearPermissionQuestion == nil, "clause 16.10: expected no question after Allow, got \(describe(h.model.clearPermissionQuestion as Any))")
    #expect(h.model.isClearAllowed, "clause 16.10: expected isClearAllowed true after Allow, got false")
}

// clear-clause: viewer-window#16.10
@Test("viewer-window#16.10: example: answering the question with Cancel runs nothing, doesn't allow /tmp/P, and clears the question")
func allowDenied() async {
    let h = await unallowed()
    h.model.refreshTasks()
    _ = await waitUntil(clause: "16.10", "the question was asked") { h.model.clearPermissionQuestion != nil }
    let answer = h.model.answerClearPermissionQuestion(allow: false)
    #expect(await finishes(answer, clause: "16.10", "answerClearPermissionQuestion(allow: false)"), "clause 16.10: the answer never finished")
    await quiet()
    #expect(h.clear.arguments.isEmpty, "clause 16.10: Cancel: expected nothing to run, got \(h.clear.arguments)")
    #expect(!h.clear.isAllowed(url("/tmp/P")), "clause 16.10: Cancel: expected /tmp/P not allowed, it is")
    #expect(!h.clear.allowCalls.contains { $0.allowed }, "clause 16.10: Cancel: expected the runner never told to allow anything, got \(h.clear.allowCalls)")
    #expect(h.model.clearPermissionQuestion == nil, "clause 16.10: Cancel: expected no question, got \(describe(h.model.clearPermissionQuestion as Any))")
    #expect(!h.model.isClearAllowed, "clause 16.10: Cancel: expected isClearAllowed false, got true")
    // The next click asks again.
    h.model.refreshTasks()
    _ = await waitUntil(clause: "16.10", "the question was asked again after Cancel") { h.model.clearPermissionQuestion != nil }
    #expect(h.model.clearPermissionQuestion == "P", "clause 16.10: a click after Cancel: expected the question about \"P\" again, got \(describe(h.model.clearPermissionQuestion as Any))")
}

// clear-clause: viewer-window#16.10
@Test("viewer-window#16.10: example: with an allowed project isClearAllowed is true, and setClearAllowed(false) makes the runner stop allowing it; setClearAllowed(true) allows it again")
func allowedFlag() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    let h = await FullHarness.tasksProject(clear: clear)
    #expect(h.model.isClearAllowed, "clause 16.10: expected isClearAllowed true for a project the runner allows, got false")
    h.model.setClearAllowed(false)
    #expect(!clear.isAllowed(url("/tmp/P")), "clause 16.10: after setClearAllowed(false): expected the runner not to allow /tmp/P, it does")
    #expect(!h.model.isClearAllowed, "clause 16.10: after setClearAllowed(false): expected isClearAllowed false, got true")
    #expect(clear.allowCalls == [.init(allowed: false, folder: "/tmp/P")], "clause 16.10: expected the runner told once to stop allowing /tmp/P, got \(clear.allowCalls)")
    h.model.setClearAllowed(true)
    #expect(clear.isAllowed(url("/tmp/P")) && h.model.isClearAllowed, "clause 16.10: after setClearAllowed(true): expected /tmp/P allowed, it isn't")
    // Not allowing it makes the next click ask again.
    h.model.setClearAllowed(false)
    h.model.refreshTasks()
    _ = await waitUntil(clause: "16.10", "the question was asked after Don't Run This Project's clear") { h.model.clearPermissionQuestion != nil }
    #expect(clear.arguments.isEmpty, "clause 16.10: expected nothing to run after the project was no longer allowed, got \(clear.arguments)")
}

// clear-clause: viewer-window#16.10
@Test("viewer-window#16.10: a model made without a clear runner allows no folder: isClearAllowed is false and a click asks")
func noRunnerAllowsNothing() async {
    let h = await FullHarness.tasksProject()
    #expect(!h.model.isClearAllowed, "clause 16.10: a model made without a clear runner: expected isClearAllowed false, got true")
    h.model.refreshTasks()
    _ = await waitUntil(clause: "16.10", "the question was asked") { h.model.clearPermissionQuestion != nil }
    #expect(h.model.clearPermissionQuestion == "P", "clause 16.10: expected the question about \"P\", got \(describe(h.model.clearPermissionQuestion as Any))")
}

// clear-clause: viewer-window#16.10
@Test("viewer-window#16.10: a confirmed action in a project that isn't allowed asks first, runs nothing, and after Allow runs the action, then todo")
func allowForAction() async {
    let h = await unallowed()
    h.model.perform(TaskSample.approve, of: TaskSample.gateTask, note: nil)
    _ = await waitUntil(clause: "16.10", "the question was asked; it is \(describe(h.model.clearPermissionQuestion as Any))") { h.model.clearPermissionQuestion != nil }
    #expect(h.model.clearPermissionQuestion == "P", "clause 16.10: expected the question about \"P\", got \(describe(h.model.clearPermissionQuestion as Any))")
    await quiet()
    #expect(h.clear.arguments.isEmpty, "clause 16.10: expected nothing to run before the answer, got \(h.clear.arguments)")
    #expect(await finishes(h.model.answerClearPermissionQuestion(allow: true), clause: "16.10", "answerClearPermissionQuestion(allow: true)"), "clause 16.10: the answer never finished")
    #expect(h.clear.arguments == [TaskSample.approveArguments, todo], "clause 16.10: expected the action, then [todo], got \(h.clear.arguments)")
    #expect(h.model.clearPermissionQuestion == nil, "clause 16.10: expected no question after Allow, got \(describe(h.model.clearPermissionQuestion as Any))")

    let denied = await unallowed()
    denied.model.perform(TaskSample.approve, of: TaskSample.gateTask, note: nil)
    _ = await waitUntil(clause: "16.10", "the question was asked") { denied.model.clearPermissionQuestion != nil }
    await denied.model.answerClearPermissionQuestion(allow: false).value
    await quiet()
    #expect(denied.clear.arguments.isEmpty, "clause 16.10: Cancel: expected the action not to run, got \(denied.clear.arguments)")
    #expect(denied.model.runningTask == nil && denied.model.waitingTasks.isEmpty, "clause 16.10: Cancel: expected no task running or waiting, got \(describe(denied.model.runningTask as Any)), \(denied.model.waitingTasks)")
}

// clear-clause: viewer-window#16.10
@Test("viewer-window#16.10: property: whatever the clicks and answers, no run is asked for while the project isn't allowed")
func allowProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 16100)
    for round in 0..<100 {
        let clear = FakeClear(allowing: Bool.random(using: &rng) ? ["/tmp/P"] : [])
        let h = await FullHarness.tasksProject(evidence: TaskSample.reader(upToDate(TaskSample.actionList.tasks)), clear: clear)
        await h.chooseTasks(clause: "16.10")
        var trace: [String] = []
        for _ in 0..<6 {
            switch Int.random(in: 0..<6, using: &rng) {
            case 0: trace.append("refresh"); h.model.refreshTasks()
            case 1: trace.append("perform"); h.model.perform(TaskSample.approve, of: TaskSample.gateTask, note: nil)
            case 2:
                trace.append("allow")
                if h.model.clearPermissionQuestion != nil { await h.model.answerClearPermissionQuestion(allow: true).value }
            case 3:
                trace.append("cancel")
                if h.model.clearPermissionQuestion != nil { await h.model.answerClearPermissionQuestion(allow: false).value }
            case 4: trace.append("don't run"); h.model.setClearAllowed(false)
            default: trace.append("key"); await h.model.windowDidBecomeKey().value
            }
            await quiet(15)
        }
        #expect(clear.runs.allSatisfy { $0.allowedWhenAsked }, "clause 16.10: round \(round): after \(trace): expected every run asked for while the project was allowed, got \(clear.runs) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#16.10
// clear-needs: app
@Test("viewer-window#16.10: in the running app the first Refresh in a demo CLEAR project asks in a sheet, Allow is remembered after quitting, and Don't Run This Project's clear takes it back",
      .disabled("NOT RUN: needs app (contract gap: the sheet's title, text and buttons are the view's; the model gives only the folder's name): in a demo CLEAR project not yet allowed, click Refresh: a sheet titled \"Run this project's clear command?\" shows \"CLEARView runs clear/bin/clear in <the folder's name> to bring the Tasks list up to date and to carry out the tasks you check off. It's a script in the project, so allow it only for a project you trust.\", with the buttons Cancel, the default (Return doesn't allow it), and Allow; Cancel runs nothing; click Refresh again and Allow: the list is refreshed; quit and open the app again: Refresh doesn't ask; choose Don't Run This Project's clear in the shortcut menu of the line above the groups (shown only while the project is allowed): Refresh asks again"))
func allowInRunningApp() {}
