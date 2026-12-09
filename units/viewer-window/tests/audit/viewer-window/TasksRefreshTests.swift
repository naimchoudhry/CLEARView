import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract

// Requirement 16, clauses 16.6 (when the list is brought up to date), 16.9 (Refresh) and 16.10 (allowing a project). The
// clear runner is `FakeClear`: it runs no program. The evidence reader keeps giving the list it was given after a refresh,
// so a list that was out of date stays so, as 16.6 says a list read after a refresh isn't refreshed again.

private let todoFile = url(FullHarness.todoPath)
private let todo = ["todo"]

private func outOfDate(_ tasks: [EvidenceTask] = TaskSample.sampleList.tasks) -> EvidenceTaskList {
    TaskSample.list(tasks, outOfDate: true)
}

private func upToDate(_ tasks: [EvidenceTask] = TaskSample.sampleList.tasks) -> EvidenceTaskList {
    TaskSample.list(tasks, outOfDate: false)
}

/// Waits for `count` runs to have ended and the list to have been read `reads` times.
@MainActor
private func settle(_ h: FullHarness, runs: Int, reads: Int, clause: String) async {
    _ = await waitUntil(clause: clause, "\(runs) run(s) ended and \(reads) reading(s) of the list; \(h.clear.finishedCount) run(s) ended (\(h.clear.arguments)), \(h.evidence.taskReadings) reading(s)") {
        h.clear.finishedCount >= runs && h.evidence.taskReadings >= reads
    }
}

/// Lets anything unexpected happen: the model gets `milliseconds`.
@MainActor
private func quiet(_ milliseconds: Int = 150) async { try? await Task.sleep(for: .milliseconds(milliseconds)) }

// MARK: 16.6

// clear-clause: viewer-window#16.6
@Test("viewer-window#16.6: example: choosing Tasks with a list that is out of date, in an allowed project, runs todo once and reads the list again after it, and a report of clear/todo.json then runs nothing")
func refreshOnChoosing() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(outOfDate()), clear: clear)
    h.model.sidebarMode = .tasks
    await settle(h, runs: 1, reads: 2, clause: "16.6")
    await quiet()
    #expect(clear.arguments == [todo], "clause 16.6: expected the runner to have run [todo] once, got \(clear.arguments)")
    #expect(clear.runs.map(\.folder) == ["/tmp/P"], "clause 16.6: expected the run in /tmp/P, got \(clear.runs.map(\.folder))")
    #expect(h.events.all == ["read", "start: todo", "end: todo", "read"], "clause 16.6: expected the list read, todo run, then the list read again, got \(h.events.all)")
    #expect(h.evidence.taskReadings == 2, "clause 16.6: expected 2 readings, got \(h.evidence.taskReadings)")
    #expect(h.model.tasks == .read(outOfDate()), "clause 16.6: expected the list shown as read, got \(describe(h.model.tasks))")
    // The file the run wrote is reported: the list is read again, and nothing else runs.
    #expect(await h.waitWatchingTodo(true, clause: "16.6"), "clause 16.6: expected the model to watch \(FullHarness.todoPath)")
    h.watcher.report(todoFile)
    await settle(h, runs: 1, reads: 3, clause: "16.6")
    await quiet()
    #expect(clear.arguments == [todo], "clause 16.6: after the watcher reported clear/todo.json: expected no other run, got \(clear.arguments)")
    #expect(h.evidence.taskReadings == 3, "clause 16.6: after the watcher reported clear/todo.json: expected 3 readings, got \(h.evidence.taskReadings)")
}

// clear-clause: viewer-window#16.6
@Test("viewer-window#16.6: example: a list that isn't out of date, or a runner that doesn't allow the folder, runs nothing and asks nothing")
func refreshNotWhenUpToDateOrNotAllowed() async {
    let fresh = FakeClear(allowing: ["/tmp/P"])
    let a = await FullHarness.tasksProject(evidence: TaskSample.reader(upToDate()), clear: fresh)
    await a.chooseTasks(clause: "16.6")
    await a.model.windowDidBecomeKey().value
    await quiet()
    #expect(fresh.arguments.isEmpty, "clause 16.6: a list that isn't out of date: expected no run, got \(fresh.arguments)")

    let notAllowed = FakeClear()
    let b = await FullHarness.tasksProject(evidence: TaskSample.reader(outOfDate()), clear: notAllowed)
    await b.chooseTasks(clause: "16.6")
    await b.model.windowDidBecomeKey().value
    await quiet()
    #expect(notAllowed.arguments.isEmpty, "clause 16.6: a runner that doesn't allow /tmp/P: expected no run, got \(notAllowed.arguments)")
    #expect(b.model.clearPermissionQuestion == nil, "clause 16.6: Must not refresh the list of a project that isn't allowed but for a click: expected no question, got \(describe(b.model.clearPermissionQuestion as Any))")
    #expect(notAllowed.allowCalls.isEmpty, "clause 16.6: expected the project's permission not changed, got \(notAllowed.allowCalls)")
    #expect(b.evidence.taskReadings == 2, "clause 16.6: expected the two readings the two events make, got \(b.evidence.taskReadings)")
}

// clear-clause: viewer-window#16.6
@Test("viewer-window#16.6: a project with no list yet is brought up to date too, in an allowed project")
func refreshWhenNoList() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    let evidence = TaskSample.reader(nil)
    let h = await FullHarness.tasksProject(evidence: evidence, clear: clear)
    h.model.sidebarMode = .tasks
    await settle(h, runs: 1, reads: 2, clause: "16.6")
    #expect(clear.arguments == [todo], "clause 16.6: no list: expected the runner to run [todo], got \(clear.arguments)")
    #expect(h.events.all == ["read", "start: todo", "end: todo", "read"], "clause 16.6: no list: expected read, todo, read, got \(h.events.all)")
}

// clear-clause: viewer-window#16.6
@Test("viewer-window#16.6: the window becoming key while Tasks is shown reads the list, runs todo when it is out of date, and its task finishes once the list has been read again; a list read after a refresh isn't refreshed again")
func refreshOnBecomingKey() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(outOfDate()), clear: clear)
    h.model.sidebarMode = .tasks
    await settle(h, runs: 1, reads: 2, clause: "16.6")
    await quiet()
    #expect(clear.runCount == 1, "clause 16.6: instrument fault: expected one run after choosing Tasks, got \(clear.runCount)")
    let key = h.model.windowDidBecomeKey()
    #expect(await finishes(key, clause: "16.6", "windowDidBecomeKey() with an out of date list and an allowed project"), "clause 16.6: windowDidBecomeKey() never finished")
    #expect(clear.arguments == [todo, todo], "clause 16.6: becoming key: expected one more run of [todo], got \(clear.arguments)")
    #expect(h.evidence.taskReadings == 4, "clause 16.6: becoming key: expected the list read, and read again after the run (4 readings in all), got \(h.evidence.taskReadings)")
    #expect(h.events.suffix(4) == ["read", "start: todo", "end: todo", "read"], "clause 16.6: becoming key: expected a reading, a run, then a reading, got \(h.events.all)")
    await quiet()
    #expect(clear.runCount == 2, "clause 16.6: expected nothing else to run, got \(clear.arguments)")
}

// clear-clause: viewer-window#16.6
@Test("viewer-window#16.6: opening a CLEAR project in a window whose sidebar shows Tasks reads its list and runs todo in that project when the list is out of date")
func refreshOnOpeningProject() async {
    let clear = FakeClear(allowing: ["/tmp/P", "/tmp/R"])
    let evidence = TaskSample.reader(upToDate())
    let h = await FullHarness.tasksProject(evidence: evidence, clear: clear)
    await h.chooseTasks(clause: "16.6")
    let before = h.evidence.taskReadings
    evidence.setTasks(outOfDate())
    await h.openFolder(url("/tmp/R"), files: TaskSample.files)
    await settle(h, runs: 1, reads: before + 2, clause: "16.6")
    await quiet()
    #expect(clear.runs.map(\.folder) == ["/tmp/R"], "clause 16.6: expected one run, in /tmp/R, got \(clear.runs)")
    #expect(clear.arguments == [todo], "clause 16.6: expected [todo], got \(clear.arguments)")
    #expect(h.evidence.taskFolders.last == "/tmp/R", "clause 16.6: expected the list read again for /tmp/R, got \(h.evidence.taskFolders)")
}

// clear-clause: viewer-window#16.6
@Test("viewer-window#16.6: a refresh that already runs isn't asked for again by becoming key or by a report of the file")
func refreshNotWhileRunning() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.hold("todo")
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(outOfDate()), clear: clear)
    h.model.sidebarMode = .tasks
    _ = await waitUntil(clause: "16.6", "the first refresh began; runs \(clear.arguments)") { clear.runCount >= 1 }
    #expect(await finishes(h.model.windowDidBecomeKey(), clause: "16.6", "windowDidBecomeKey() while a refresh runs"), "clause 16.6: windowDidBecomeKey() never finished while a refresh runs")
    await quiet()
    #expect(clear.runCount == 1, "clause 16.6: becoming key while a refresh runs: expected no second run, got \(clear.arguments)")
    clear.releaseAll()
    await settle(h, runs: 1, reads: 3, clause: "16.6")
    await quiet()
    #expect(clear.arguments == [todo], "clause 16.6: once released: expected one run in all, got \(clear.arguments)")
}

// clear-clause: viewer-window#16.6
@Test("viewer-window#16.6: Must not: while the sidebar shows Files, Search or Evidence, nothing is refreshed, even for a list that is out of date or missing")
func refreshMustNotElsewhere() async {
    for list in [outOfDate(), nil] {
        let clear = FakeClear(allowing: ["/tmp/P"])
        let h = await FullHarness.tasksProject(evidence: TaskSample.reader(list), clear: clear)
        for mode in [ViewerSidebarMode.files, .search, .evidence] {
            h.model.sidebarMode = mode
            await h.model.windowDidBecomeKey().value
        }
        await quiet()
        #expect(clear.arguments.isEmpty, "clause 16.6: list \(describe(list as Any)): expected no run while Files, Search and Evidence were shown, got \(clear.arguments)")
        #expect(h.evidence.taskReadings == 0, "clause 16.6: expected no reading of the list, got \(h.evidence.taskReadings)")
        // After Tasks was shown and left, the same.
        h.model.sidebarMode = .tasks
        await settle(h, runs: 1, reads: 2, clause: "16.6")
        h.model.sidebarMode = .evidence
        let runs = clear.runCount
        await h.model.windowDidBecomeKey().value
        await quiet()
        #expect(clear.runCount == runs, "clause 16.6: Evidence chosen after Tasks: expected no more runs than \(runs), got \(clear.arguments)")
    }
}

/// What 16.6 says should happen, simulated: the readings and the runs a list of `steps` causes.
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

// clear-clause: viewer-window#16.6
@Test("viewer-window#16.6: property: any run of choosing sections, becoming key and reports reads the list and runs todo exactly when the clause says")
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
                    _ = await h.waitWatchingTodo(true, clause: "16.6")
                    h.watcher.report(todoFile)
                    reads += 1
                }
            }
            await settle(h, runs: runs, reads: reads, clause: "16.6")
        }
        await quiet(30)
        #expect(clear.runCount == runs, "clause 16.6: round \(round): \(kind == 0 ? "no list" : kind == 1 ? "out of date" : "up to date"), \(allowed ? "allowed" : "not allowed"), after \(trace): expected \(runs) run(s), got \(clear.arguments) \(seedNote(rng))")
        #expect(h.evidence.taskReadings == reads, "clause 16.6: round \(round): after \(trace): expected \(reads) reading(s), got \(h.evidence.taskReadings) \(seedNote(rng))")
        #expect(clear.runs.allSatisfy { $0.arguments == todo && $0.allowedWhenAsked }, "clause 16.6: round \(round): expected only allowed runs of [todo], got \(clear.runs) \(seedNote(rng))")
    }
}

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
      .disabled("NOT RUN: needs app: in an allowed demo CLEAR project with no clear/todo.json, choose Tasks: the line reads \"No list yet\" (or the list is refreshed at once, 16.6); click Refresh: the line reads \"Updating…\" with a progress indicator in place of the button, then the list shows; make clear/bin/clear fail (for example exit 1 after printing a line): an alert titled \"Couldn't refresh the Tasks list\" shows that line"))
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
