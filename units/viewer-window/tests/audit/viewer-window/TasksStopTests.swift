import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract

// Requirement 16, clause 16.16's CV-14 words, third round: a reader that says the folder holds no git repository stops what
// runs and drops what waits and 16.10's question; a refresh that is stopped neither starts nor lifts the stop on automatic
// refreshes; a refresh an action makes is a refresh like any other. The clear runner is `FakeClear`: it runs no program.

private let todo = ["todo"]
private let refreshFailedTitle = "Couldn't refresh the Tasks list"

private func outOfDate(_ tasks: [EvidenceTask] = TaskSample.sampleList.tasks) -> EvidenceTaskList {
    TaskSample.list(tasks, outOfDate: true)
}

@MainActor
private func quiet(_ milliseconds: Int = 150) async { try? await Task.sleep(for: .milliseconds(milliseconds)) }

/// Waits until the runner has begun `count` runs.
@MainActor
private func waitRuns(_ clear: FakeClear, _ count: Int, clause: String) async {
    _ = await waitUntil(clause: clause, "\(count) run(s) began; runs \(clear.arguments)") { clear.runCount >= count }
}

/// Waits until the runner's runs with these indexes ended as stopped.
@MainActor
private func waitStopped(_ clear: FakeClear, _ indexes: [Int], clause: String) async {
    _ = await waitUntil(clause: clause, "runs \(indexes) ended stopped; stopped runs \(clear.stoppedRuns)") { clear.stoppedRuns == indexes }
}

/// Waits until no refresh runs or waits. A click before then would join the running refresh (16.9), and becoming key
/// would refresh nothing (16.16). A refresh lasts until the list has been read (16.9); no clause says its alert shows
/// only then, or that a stopped one has ended by any given time, so neither an alert nor a sleep stands for this.
@MainActor
private func waitRefreshEnded(_ h: FullHarness, clause: String) async {
    _ = await waitUntil(clause: clause, "no refresh runs or waits; isRefreshingTasks is \(h.model.isRefreshingTasks)") { !h.model.isRefreshingTasks }
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: example: a question 16.10 asked while the reader said there was a repository is withdrawn once the reader says there is none and the window becomes key, and Allow then runs nothing")
func repositoryGoneWithdrawsQuestion() async {
    let evidence = TaskSample.reader(TaskSample.list(TaskSample.sampleList.tasks, outOfDate: false))
    let h = await FullHarness.tasksProject(evidence: evidence, clear: FakeClear())
    await h.chooseTasks(clause: "16.16")
    h.model.refreshTasks()
    _ = await waitUntil(clause: "16.16", "the question was asked; it is \(describe(h.model.clearPermissionQuestion as Any))") { h.model.clearPermissionQuestion != nil }
    #expect(h.model.clearPermissionQuestion == "P", "clause 16.16: instrument fault: expected the question about \"P\", got \(describe(h.model.clearPermissionQuestion as Any))")
    evidence.setHoldsRepository(false)
    #expect(await finishes(h.model.windowDidBecomeKey(), clause: "16.16", "windowDidBecomeKey() once the reader says there is no repository"), "clause 16.16: windowDidBecomeKey() never finished")
    _ = await waitUntil(clause: "16.16", "the question was withdrawn; it is \(describe(h.model.clearPermissionQuestion as Any))") { h.model.clearPermissionQuestion == nil }
    #expect(h.model.clearPermissionQuestion == nil, "clause 16.16: the reader says there is no git repository, window became key: expected no question, got \(describe(h.model.clearPermissionQuestion as Any))")
    #expect(h.model.tasks == .noRepository, "clause 16.16: expected .noRepository, got \(describe(h.model.tasks))")
    #expect(await finishes(h.model.answerClearPermissionQuestion(allow: true), clause: "16.16", "answerClearPermissionQuestion(allow: true)"), "clause 16.16: the answer never finished")
    await quiet()
    #expect(h.clear.arguments.isEmpty, "clause 16.16: Allow after the question was withdrawn: expected nothing ran, got \(h.clear.arguments)")
    #expect(h.model.alert == nil, "clause 16.16: expected no alert, got \(describe(h.model.alert as Any))")
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: example: with a runner that allows the folder and holds its runs, a refresh that runs and an action that waits after it: once the reader says there is no repository and the window becomes key, the refresh's run ends stopped with no alert, and the action never runs")
func repositoryGoneStopsRunAndQueue() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    let evidence = TaskSample.reader(TaskSample.list(TaskSample.actionList.tasks, outOfDate: false))
    let h = await FullHarness.tasksProject(evidence: evidence, clear: clear)
    await h.chooseTasks(clause: "16.16")
    clear.hold("todo")
    let refresh = h.model.refreshTasks()
    await waitRuns(clear, 1, clause: "16.16")
    let action = h.model.perform(TaskSample.approve, of: TaskSample.gateTask, note: nil)
    _ = await waitUntil(clause: "16.16", "the action waits; waitingTasks is \(h.model.waitingTasks)") { h.model.waitingTasks == [TaskSample.gateTask.id] }
    evidence.setHoldsRepository(false)
    #expect(await finishes(h.model.windowDidBecomeKey(), clause: "16.16", "windowDidBecomeKey() once the reader says there is no repository"), "clause 16.16: windowDidBecomeKey() never finished")
    await waitStopped(clear, [0], clause: "16.16")
    #expect(await finishes(refresh, clause: "16.16", "the refresh"), "clause 16.16: the refresh never finished")
    #expect(await finishes(action, clause: "16.16", "the action"), "clause 16.16: the action never finished")
    await quiet(300)
    #expect(clear.stoppedRuns == [0], "clause 16.16: expected the refresh's run to end stopped, the runs that stopped: \(clear.stoppedRuns)")
    #expect(h.model.alert == nil, "clause 16.16: expected no alert, got \(describe(h.model.alert as Any))")
    #expect(clear.arguments == [todo], "clause 16.16: expected the action never to run, got \(clear.arguments)")
    #expect(h.model.waitingTasks.isEmpty, "clause 16.16: expected waitingTasks empty, got \(h.model.waitingTasks)")
    #expect(h.model.runningTask == nil, "clause 16.16: expected runningTask nil, got \(describe(h.model.runningTask as Any))")
    #expect(clear.activeCount == 0, "clause 16.16: expected no run under way, got \(clear.activeCount)")
    #expect(!h.model.isRefreshingTasks, "clause 16.16: expected no refresh under way, got isRefreshingTasks true")
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: a refresh stopped by Don't Run This Project's clear, with no earlier alert, doesn't start the stop: once the project is allowed again, becoming key with an out of date list refreshes")
func stoppedRefreshStartsNoStop() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(outOfDate()), clear: clear)
    clear.hold("todo")
    h.model.sidebarMode = .tasks
    await waitRuns(clear, 1, clause: "16.16")
    h.model.setClearAllowed(false)
    await waitStopped(clear, [0], clause: "16.16")
    await waitRefreshEnded(h, clause: "16.16")
    await quiet()
    #expect(h.model.alert == nil, "clause 16.16: instrument fault: expected the stopped refresh to show no alert, got \(describe(h.model.alert as Any))")
    h.model.setClearAllowed(true)
    clear.releaseAll()
    #expect(await finishes(h.model.windowDidBecomeKey(), clause: "16.16", "windowDidBecomeKey() after the project was allowed again"), "clause 16.16: windowDidBecomeKey() never finished")
    await waitRuns(clear, 2, clause: "16.16")
    await quiet()
    #expect(clear.arguments == [todo, todo], "clause 16.16: a refresh that was stopped starts no stop: expected becoming key to run [todo] again, got \(clear.arguments)")
    #expect(h.model.alert == nil, "clause 16.16: expected no alert, got \(describe(h.model.alert as Any))")
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: Must not: after an earlier alert, a click's refresh stopped by Don't Run This Project's clear doesn't lift the stop: once the project is allowed again, becoming key with an out of date list refreshes nothing")
func stoppedRefreshLiftsNoStop() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setRun(status: 1, output: "boom", forFirstArgument: "todo")
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(outOfDate()), clear: clear)
    h.model.sidebarMode = .tasks
    await waitRuns(clear, 1, clause: "16.16")
    _ = await waitUntil(clause: "16.16", "the alert shows; it is \(describe(h.model.alert as Any))") { h.model.alert?.title == refreshFailedTitle }
    #expect(h.model.alert?.title == refreshFailedTitle, "clause 16.16: instrument fault: expected the alert, got \(describe(h.model.alert as Any))")
    await waitRefreshEnded(h, clause: "16.16")
    h.model.alert = nil
    clear.hold("todo")
    h.model.refreshTasks()
    await waitRuns(clear, 2, clause: "16.16")
    h.model.setClearAllowed(false)
    await waitStopped(clear, [1], clause: "16.16")
    await waitRefreshEnded(h, clause: "16.16")
    await quiet()
    h.model.setClearAllowed(true)
    clear.releaseAll()
    #expect(await finishes(h.model.windowDidBecomeKey(), clause: "16.16", "windowDidBecomeKey() after the project was allowed again"), "clause 16.16: windowDidBecomeKey() never finished")
    await quiet(300)
    #expect(clear.runCount == 2, "clause 16.16: a refresh that was stopped lifts no stop: expected becoming key to run nothing more than 2 runs, got \(clear.arguments)")
    #expect(h.model.alert == nil, "clause 16.16: expected no alert, got \(describe(h.model.alert as Any))")
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: when the refresh an action makes ends with the alert, becoming key with an out of date list refreshes nothing until a refresh succeeds")
func actionRefreshFailureStopsAutomaticRefresh() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    let list = TaskSample.list([TaskSample.reportTask], outOfDate: true)
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(list), clear: clear)
    h.model.sidebarMode = .tasks
    _ = await waitUntil(clause: "16.16", "the first refresh ended; runs \(clear.arguments)") { clear.finishedCount >= 1 && h.evidence.taskReadings >= 2 }
    await quiet()
    #expect(clear.arguments == [todo], "clause 16.16: instrument fault: expected the first refresh to have run, got \(clear.arguments)")
    clear.setRun(status: 1, output: "boom", forFirstArgument: "todo")
    #expect(await finishes(h.model.perform(TaskSample.run, of: TaskSample.reportTask, note: nil), clause: "16.16", "perform(run)"), "clause 16.16: perform never finished")
    #expect(clear.arguments == [todo, ["report", "--spec", "a"], todo], "clause 16.16: expected the action, then its refresh, got \(clear.arguments)")
    #expect(h.model.alert?.title == refreshFailedTitle, "clause 16.16: the action's refresh ended with 16.9's alert: expected the alert titled \"\(refreshFailedTitle)\", got \(describe(h.model.alert as Any))")
    h.model.alert = nil
    #expect(await finishes(h.model.windowDidBecomeKey(), clause: "16.16", "windowDidBecomeKey() after the alert"), "clause 16.16: windowDidBecomeKey() never finished")
    await quiet(300)
    #expect(clear.runCount == 3, "clause 16.16: becoming key with an out of date list after the action's refresh failed: expected still 3 runs, got \(clear.arguments)")
    #expect(h.model.alert == nil, "clause 16.16: expected no alert, got \(describe(h.model.alert as Any))")
    // Until a refresh succeeds.
    clear.setRun(status: 0, output: "", forFirstArgument: "todo")
    #expect(await finishes(h.model.refreshTasks(), clause: "16.16", "refreshTasks() that succeeds"), "clause 16.16: refreshTasks() never finished")
    #expect(clear.runCount == 4, "clause 16.16: refreshTasks() with a run that exits with 0: expected 4 runs, got \(clear.arguments)")
    #expect(await finishes(h.model.windowDidBecomeKey(), clause: "16.16", "windowDidBecomeKey() after a refresh succeeded"), "clause 16.16: windowDidBecomeKey() never finished")
    await waitRuns(clear, 5, clause: "16.16")
    #expect(clear.runCount == 5, "clause 16.16: becoming key with an out of date list once a refresh succeeded: expected 5 runs, got \(clear.arguments)")
}
