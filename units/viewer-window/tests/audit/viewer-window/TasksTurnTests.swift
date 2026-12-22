import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract

// Requirement 16, clauses 16.23 and 16.27: a refresh joins only another of its own window's, and the refresh that follows an action's
// run is part of that action's turn, put off to the last action's turn while another action waits. The runner is `FakeClear`, which runs no program. Nothing here waits a fixed time: each
// wait is on what the fakes recorded (a run began, a task finished), with a generous limit, and the end of a test is a
// sentinel refresh, which the runner's order puts after every turn that was asked for before it.

private let todo = ["todo"]
private let gate = TaskSample.gateTask
private let check = TaskSample.checkTask
private let approve = TaskSample.approve
private let pass = TaskSample.pass
private let passNote = "ok"
private let generous = 30.0

/// An allowed project with the Tasks section chosen, the list (not out of date) read, and nothing run.
@MainActor
private func project(_ clear: FakeClear) async -> FullHarness {
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(TaskSample.actionList), clear: clear)
    await h.chooseTasks(clause: "16.23")
    return h
}

@MainActor
private func waitRuns(_ clear: FakeClear, _ count: Int, _ what: String) async {
    _ = await waitUntil(clause: "16.23", "\(what): at least \(count) run(s) began; runs \(clear.arguments)", timeout: generous) { clear.runCount >= count }
}

@MainActor
private func done(_ task: Task<Void, Never>, _ what: String) async -> Bool {
    let flag = Flag()
    Task { await task.value; flag.value = true }
    return await waitUntil(clause: "16.23", "the task never finished: \(what)", timeout: generous, { flag.value })
}

// MARK: Example 1: two windows

// clear-clause: viewer-window#16.23
@Test("viewer-window#16.23: example: two models opened on /tmp/P sharing a clear runner that allows it, refreshTasks() on each before either run ends: the runner ran [todo] twice, once for each")
func twoModelsRefreshEachOwn() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    let list = TaskSample.list(TaskSample.sampleList.tasks, outOfDate: false)
    let a = await FullHarness.tasksProject(evidence: TaskSample.reader(list), clear: clear)
    let b = await FullHarness.tasksProject(evidence: TaskSample.reader(list), clear: clear)
    await a.chooseTasks(clause: "16.23")
    await b.chooseTasks(clause: "16.23")
    #expect(clear.arguments.isEmpty, "clause 16.23: instrument fault: expected nothing to have run before the refreshes, got \(clear.arguments)")
    let readsA = a.evidence.taskReadings, readsB = b.evidence.taskReadings
    clear.hold("todo")
    let first = a.model.refreshTasks()
    await waitRuns(clear, 1, "the first window's refresh")
    let second = b.model.refreshTasks()
    // The second window's refresh must run on its own while the first's run is still held, not join it.
    await waitRuns(clear, 2, "the second window's refresh, asked for while the first window's run is under way")
    #expect(clear.arguments == [todo, todo], "clause 16.23: expected [todo] to run once for each window before either run ends, got \(clear.arguments)")
    #expect(clear.runs.map(\.folder) == ["/tmp/P", "/tmp/P"], "clause 16.23: expected both runs in /tmp/P, got \(clear.runs.map(\.folder))")
    clear.releaseAll()
    #expect(await done(first, "the first window's refreshTasks()"), "clause 16.23: the first window's refresh never finished")
    #expect(await done(second, "the second window's refreshTasks()"), "clause 16.23: the second window's refresh never finished")
    #expect(clear.arguments == [todo, todo], "clause 16.23: expected [todo] twice in all, once for each window, got \(clear.arguments)")
    #expect(a.evidence.taskReadings == readsA + 1 && b.evidence.taskReadings == readsB + 1,
            "clause 16.23: expected each window to read its list once more, got \(a.evidence.taskReadings - readsA) and \(b.evidence.taskReadings - readsB) more")
    #expect(!a.model.isRefreshingTasks && !b.model.isRefreshingTasks, "clause 16.23: expected neither window to be refreshing at the end, got \(a.model.isRefreshingTasks) and \(b.model.isRefreshingTasks)")
}

// clear-clause: viewer-window#16.23
@Test("viewer-window#16.23: a refresh in one window joins none that waits in another: with the second window's own refresh waiting behind its action, the first window's refresh still runs its own todo")
func refreshDoesNotJoinWaitingRefreshOfAnotherWindow() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    let list = TaskSample.actionList
    let a = await FullHarness.tasksProject(evidence: TaskSample.reader(list), clear: clear)
    let b = await FullHarness.tasksProject(evidence: TaskSample.reader(list), clear: clear)
    await a.chooseTasks(clause: "16.23")
    await b.chooseTasks(clause: "16.23")
    clear.hold("approve")
    // Window B: an action running and a refresh waiting behind it. Window A: a refresh asked for meanwhile.
    let action = b.model.perform(approve, of: gate, note: nil)
    await waitRuns(clear, 1, "the second window's action")
    let waiting = b.model.refreshTasks()
    let other = a.model.refreshTasks()
    await waitRuns(clear, 2, "the first window's refresh, asked for while the second window's refresh waits behind its action")
    #expect(clear.arguments == [TaskSample.approveArguments, todo], "clause 16.23: expected the first window's refresh to run its own todo at once, got \(clear.arguments)")
    clear.releaseAll()
    #expect(await done(other, "the first window's refresh"), "clause 16.23: the first window's refresh never finished")
    #expect(await done(action, "the second window's action"), "clause 16.23: the second window's action never finished")
    #expect(await done(waiting, "the second window's refresh"), "clause 16.23: the second window's refresh never finished")
    let sentinel = b.model.refreshTasks()
    #expect(await done(sentinel, "the second window's last refresh"), "clause 16.23: the last refresh never finished")
    let sorted = clear.arguments.map { $0 == todo ? "todo" : $0.first ?? "" }
    // Window A: todo. Window B: approve, its own todo, then the refresh that waited (todo), then the sentinel (todo).
    #expect(sorted.filter { $0 == "todo" }.count == 4 && sorted.filter { $0 == "approve" }.count == 1,
            "clause 16.23: expected the action once and todo four times (one for the first window, the action's own, the one that waited, the last), got \(clear.arguments)")
}

// MARK: Example 2: one window, an action and refreshes

// clear-clause: viewer-window#16.23
@Test("viewer-window#16.23: example: perform of an approve action, then refreshTasks() before its run ends: the runner ran the action's arguments, then [todo], then [todo] again")
func refreshAfterActionRunsInItsOwnTurn() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.hold("approve")
    let h = await project(clear)
    let action = h.model.perform(approve, of: gate, note: nil)
    await waitRuns(clear, 1, "the action")
    let refresh = h.model.refreshTasks()
    clear.releaseAll()
    #expect(await done(action, "the action"), "clause 16.23: the action never finished")
    #expect(await done(refresh, "the refresh asked for while the action ran"), "clause 16.23: the refresh never finished")
    let sentinel = h.model.refreshTasks()
    #expect(await done(sentinel, "the sentinel refresh"), "clause 16.23: the sentinel refresh never finished")
    #expect(clear.arguments == [TaskSample.approveArguments, todo, todo, todo],
            "clause 16.23: expected the action, its own refresh, the refresh asked for meanwhile in a turn of its own, and the sentinel's (four runs in all), got \(clear.arguments)")
    #expect(clear.maxActive == 1, "clause 16.23: expected one clear at a time in one window, got \(clear.maxActive) at once")
}

// clear-clause: viewer-window#16.23
@Test("viewer-window#16.23: example: perform of an approve action, then refreshTasks() twice before its run ends: the runner ran the action's arguments, then [todo] twice in all, the two refreshes joined")
func twoRefreshesAfterActionJoinEachOther() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.hold("approve")
    let h = await project(clear)
    let action = h.model.perform(approve, of: gate, note: nil)
    await waitRuns(clear, 1, "the action")
    let first = h.model.refreshTasks()
    let second = h.model.refreshTasks()
    clear.releaseAll()
    #expect(await done(action, "the action"), "clause 16.23: the action never finished")
    #expect(await done(first, "the first refresh"), "clause 16.23: the first refresh never finished")
    #expect(await done(second, "the second refresh"), "clause 16.23: the second refresh never finished")
    let sentinel = h.model.refreshTasks()
    #expect(await done(sentinel, "the sentinel refresh"), "clause 16.23: the sentinel refresh never finished")
    // The action's own refresh, then the one the two clicks share, then the sentinel's.
    #expect(clear.arguments == [TaskSample.approveArguments, todo, todo, todo],
            "clause 16.23: expected the action, its own refresh, one refresh for the two clicks, and the sentinel's, got \(clear.arguments)")
    #expect(!h.model.isRefreshingTasks, "clause 16.23: expected no refresh under way at the end, got isRefreshingTasks true")
}

// clear-clause: viewer-window#16.23
@Test("viewer-window#16.23: a refresh asked for while the action's own refresh runs (after its run ended) joins it no more than one asked for during the action's run: it runs in a turn of its own")
func refreshDuringActionsOwnRefreshDoesNotJoin() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.hold("todo")
    let h = await project(clear)
    let action = h.model.perform(approve, of: gate, note: nil)
    await waitRuns(clear, 2, "the action's own refresh, held")
    #expect(clear.arguments == [TaskSample.approveArguments, todo], "clause 16.23: instrument fault: expected the action and its held refresh, got \(clear.arguments)")
    let refresh = h.model.refreshTasks()
    clear.releaseAll()
    #expect(await done(action, "the action"), "clause 16.23: the action never finished")
    #expect(await done(refresh, "the refresh asked for during the action's own refresh"), "clause 16.23: the refresh never finished")
    let sentinel = h.model.refreshTasks()
    #expect(await done(sentinel, "the sentinel refresh"), "clause 16.23: the sentinel refresh never finished")
    #expect(clear.arguments == [TaskSample.approveArguments, todo, todo, todo],
            "clause 16.23: expected the action, its refresh, a refresh of its own for the click made during it, and the sentinel's, got \(clear.arguments)")
}

// clear-clause: viewer-window#16.23
@Test("viewer-window#16.23: a refresh asked for while two actions run and wait runs in a turn of its own after both, and joins the refresh that follows the last action (16.27)")
func refreshAfterTwoActions() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.holdEverything()
    let h = await project(clear)
    let first = h.model.perform(approve, of: gate, note: nil)
    await waitRuns(clear, 1, "the first action")
    let second = h.model.perform(pass, of: check, note: passNote)
    let refresh = h.model.refreshTasks()
    clear.releaseAll()
    for (what, task) in [("the first action", first), ("the second action", second), ("the refresh", refresh)] {
        #expect(await done(task, what), "clause 16.23: \(what) never finished")
    }
    let sentinel = h.model.refreshTasks()
    #expect(await done(sentinel, "the sentinel refresh"), "clause 16.23: the sentinel refresh never finished")
    // 16.27: the first action's refresh is put off, as the second waits; the second's turn ends with the refresh.
    #expect(clear.arguments == [TaskSample.approveArguments, TaskSample.passArguments + [passNote], todo, todo, todo],
            "clause 16.23 and 16.27: expected the two actions, one refresh in the second's turn, the click's refresh in a turn of its own, then the sentinel's, got \(clear.arguments)")
}

// MARK: Property

// clear-clause: viewer-window#16.23
@Test("viewer-window#16.23: property: over 100 generated orders of refreshes and actions asked for while the first run is held, the runner ran exactly what the clauses give: each action, one refresh after the last of them, and one refresh for the refreshes that join")
func turnsProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 16231)
    let clear = FakeClear(allowing: ["/tmp/P"])
    let h = await project(clear)
    let kinds: [RefreshTurnOracle.Op] = [.refresh, .refresh, .approve, .pass]
    for round in 0..<100 {
        var ops: [RefreshTurnOracle.Op] = []
        for _ in 0..<Int.random(in: 1...7, using: &rng) {
            var candidate = ops + [kinds.randomElement(using: &rng)!]
            if !RefreshTurnOracle.isUnambiguous(candidate) { candidate = ops + [Bool.random(using: &rng) ? .approve : .pass] }
            ops = candidate
        }
        let expected = RefreshTurnOracle.runs(ops, approve: TaskSample.approveArguments, pass: TaskSample.passArguments + [passNote]) + [todo]
        let before = clear.runCount
        clear.holdEverything()
        var tasks: [Task<Void, Never>] = []
        func ask(_ op: RefreshTurnOracle.Op) {
            switch op {
            case .refresh: tasks.append(h.model.refreshTasks())
            case .approve: tasks.append(h.model.perform(approve, of: gate, note: nil))
            case .pass: tasks.append(h.model.perform(pass, of: check, note: passNote))
            }
        }
        ask(ops[0])
        await waitRuns(clear, before + 1, "round \(round): \(ops): the first run")
        for op in ops.dropFirst() { ask(op) }
        clear.releaseAll()
        for (n, task) in tasks.enumerated() {
            #expect(await done(task, "round \(round): \(ops): task \(n + 1)"), "clause 16.23: round \(round): \(ops): task \(n + 1) never finished \(seedNote(rng))")
        }
        let sentinel = h.model.refreshTasks()
        #expect(await done(sentinel, "round \(round): the sentinel refresh"), "clause 16.23: round \(round): the sentinel refresh never finished \(seedNote(rng))")
        let actual = Array(clear.arguments.dropFirst(before))
        #expect(actual == expected, "clause 16.23: round \(round): asked \(ops): expected the runs \(expected), got \(actual) \(seedNote(rng))")
        #expect(clear.maxActive == 1, "clause 16.23: round \(round): expected one clear at a time, got \(clear.maxActive) at once \(seedNote(rng))")
        if actual != expected { break }
    }
}
