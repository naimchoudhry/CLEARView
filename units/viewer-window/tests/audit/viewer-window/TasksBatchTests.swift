import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract

// Requirement 16, clause 16.27 (CV-25): while another action of the window waits as an action's run ends, the refresh after
// it is put off to the last action's turn, and a task whose action succeeded meanwhile is held in `finishedTasks`. The
// runner is `FakeClear`: it runs no program; a held run waits for the test (`release(at:)`), and ends with `.stopped` when
// its task is cancelled. `capabilities` runs (16.17) are not among `arguments`.

private let todo = ["todo"]

private func handCheck(_ n: Int) -> (task: EvidenceTask, action: EvidenceTaskAction) {
    let action = EvidenceTaskAction(kind: .pass, arguments: ["handcheck", "a#\(n)", "--result", "pass", "--note"], note: "Checked by hand")
    return (TaskSample.task("handcheck a \(n)", .person, .handCheck, what: "Hand check a#\(n)", spec: "a", clause: "\(n)", actions: [action]), action)
}

private func gate(_ n: Int) -> (task: EvidenceTask, action: EvidenceTaskAction) {
    let action = EvidenceTaskAction(kind: .approve, arguments: ["approve", "CV-\(n)", "--spec", "a", "--as", "spec", "--gate", "1"], note: nil)
    return (TaskSample.task("gate1 CV-\(n) a spec", .person, .gate1, what: "Gate 1 for CV-\(n)", spec: "a", ticket: "CV-\(n)", actions: [action]), action)
}

/// An allowed project with the Tasks section chosen, the list of `tasks` (not out of date) read, and nothing run.
@MainActor
private func project(_ clear: FakeClear, _ tasks: [EvidenceTask]) async -> FullHarness {
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(TaskSample.list(tasks)), clear: clear)
    await h.chooseTasks(clause: "16.27")
    return h
}

@MainActor
private func waitRuns(_ clear: FakeClear, _ count: Int, _ what: String) async {
    _ = await waitUntil(clause: "16.27", "\(what): at least \(count) run(s) began; runs \(clear.arguments)", timeout: 30) { clear.runCount >= count }
}

@MainActor
private func quiet(_ milliseconds: Int = 150) async { try? await Task.sleep(for: .milliseconds(milliseconds)) }

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: example: the pass actions of three hand checks A, B and C confirmed while A's runs: the runner ran A's arguments, B's, C's, then [todo] once; while C's runs finishedTasks holds A and B; once the list has been read it is empty")
func threeHandChecksOneRefresh() async {
    let (a, pa) = handCheck(1), (b, pb) = handCheck(2), (c, pc) = handCheck(3)
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.hold("handcheck")
    let h = await project(clear, [a, b, c])
    let reads = h.evidence.taskReadings
    let first = h.model.perform(pa, of: a, note: "n")
    await waitRuns(clear, 1, "A's run")
    let second = h.model.perform(pb, of: b, note: "n")
    let third = h.model.perform(pc, of: c, note: "n")
    _ = await waitUntil(clause: "16.27", "B and C wait; waitingTasks is \(h.model.waitingTasks)") { h.model.waitingTasks == [b.id, c.id] }
    clear.release(at: 0)
    await waitRuns(clear, 2, "B's run")
    clear.release(at: 1)
    await waitRuns(clear, 3, "C's run")
    _ = await waitUntil(clause: "16.27", "A and B finished while C runs; finishedTasks is \(h.model.finishedTasks)") { h.model.finishedTasks == [a.id, b.id] }
    #expect(h.model.finishedTasks == [a.id, b.id], "clause 16.27: while C's run is under way: expected finishedTasks to hold A and B, got \(h.model.finishedTasks)")
    #expect(h.model.runningTask == c.id, "clause 16.27: expected runningTask C \"\(c.id)\", got \(describe(h.model.runningTask as Any))")
    #expect(clear.arguments == [pa.arguments + ["n"], pb.arguments + ["n"], pc.arguments + ["n"]], "clause 16.27: expected no [todo] before C's run ends, got \(clear.arguments)")
    #expect(h.evidence.taskReadings == reads, "clause 16.27: expected the list not read before the last action's turn ends, got \(h.evidence.taskReadings - reads) more reading(s)")
    clear.releaseAll()
    for (what, task) in [("A", first), ("B", second), ("C", third)] { #expect(await finishes(task, clause: "16.27", "perform of \(what)"), "clause 16.27: perform of \(what) never finished") }
    #expect(clear.arguments == [pa.arguments + ["n"], pb.arguments + ["n"], pc.arguments + ["n"], todo], "clause 16.27: expected A, B, C, then [todo] once, got \(clear.arguments)")
    #expect(h.evidence.taskReadings == reads + 1, "clause 16.27: expected the list read once, got \(h.evidence.taskReadings - reads) readings")
    #expect(h.model.finishedTasks.isEmpty, "clause 16.27: once the list has been read: expected finishedTasks empty, got \(h.model.finishedTasks)")
    #expect(h.model.runningTask == nil && h.model.waitingTasks.isEmpty, "clause 16.27: expected nothing running or waiting at the end")
    #expect(clear.maxActive == 1, "clause 16.27: expected one clear at a time, got \(clear.maxActive) at once")
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: example: A's run exits with 1 while B's waits: the alert is shown, A is not in finishedTasks, B's arguments run, then [todo] once")
func failedRunWhileOtherWaits() async {
    let (a, pa) = gate(1), (b, pb) = handCheck(2)
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setRun(status: 1, output: "clear: no ticket", forFirstArgument: "approve")
    clear.hold("approve")
    let h = await project(clear, [a, b])
    let first = h.model.perform(pa, of: a, note: nil)
    await waitRuns(clear, 1, "A's run")
    let second = h.model.perform(pb, of: b, note: "n")
    _ = await waitUntil(clause: "16.27", "B waits; waitingTasks is \(h.model.waitingTasks)") { h.model.waitingTasks == [b.id] }
    clear.releaseAll()
    #expect(await finishes(first, clause: "16.27", "perform of A"), "clause 16.27: perform of A never finished")
    #expect(await finishes(second, clause: "16.27", "perform of B"), "clause 16.27: perform of B never finished")
    #expect(h.model.alert?.title == "Couldn't carry out the task", "clause 16.27: expected the alert titled \"Couldn't carry out the task\", got \(describe(h.model.alert as Any))")
    #expect(h.model.alert?.text == "clear: no ticket", "clause 16.27: expected the alert's text \"clear: no ticket\", got \(describe(h.model.alert?.text as Any))")
    #expect(!h.model.finishedTasks.contains(a.id), "clause 16.27: expected the task whose action failed not to be in finishedTasks, got \(h.model.finishedTasks)")
    #expect(clear.arguments == [pa.arguments, pb.arguments + ["n"], todo], "clause 16.27: expected A's arguments, B's, then [todo] once, got \(clear.arguments)")
    #expect(h.model.finishedTasks.isEmpty, "clause 16.27: once the list has been read: expected finishedTasks empty, got \(h.model.finishedTasks)")
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: example: A's run succeeds while B's waits, and B is stopped before its action runs: [todo] runs once after it, and the list is read")
func lastActionStoppedBeforeItRuns() async {
    let (a, pa) = handCheck(1), (b, pb) = handCheck(2)
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.holdCapabilities()
    let h = await project(clear, [a, b])
    let reads = h.evidence.taskReadings
    let first = h.model.perform(pa, of: a, note: "n")
    _ = await waitUntil(clause: "16.27", "A's capabilities run began; runs \(clear.everyArguments)") { clear.capabilitiesCount >= 1 }
    let second = h.model.perform(pb, of: b, note: "n")
    _ = await waitUntil(clause: "16.27", "B waits; waitingTasks is \(h.model.waitingTasks)") { h.model.waitingTasks == [b.id] }
    clear.releaseCapabilities(at: 0)
    // B's turn begins with its own capabilities run (16.17), which is held: B is running, but its action has not.
    _ = await waitUntil(clause: "16.27", "B's capabilities run began; runs \(clear.everyArguments)") { clear.capabilitiesCount >= 2 }
    #expect(h.model.runningTask == b.id, "clause 16.27: expected runningTask B \"\(b.id)\", got \(describe(h.model.runningTask as Any))")
    #expect(clear.arguments == [pa.arguments + ["n"]], "clause 16.27: expected only A's action to have run, got \(clear.arguments)")
    h.model.stopRunningTask()
    _ = await waitUntil(clause: "16.27", "B's run was stopped; stopped capabilities runs \(clear.capabilitiesStopped)") { clear.capabilitiesStopped == [1] }
    clear.releaseAll()
    #expect(await finishes(first, clause: "16.27", "perform of A"), "clause 16.27: perform of A never finished")
    #expect(await finishes(second, clause: "16.27", "perform of B"), "clause 16.27: perform of B never finished")
    #expect(clear.arguments == [pa.arguments + ["n"], todo], "clause 16.27: expected A's action, then [todo] once, B's action never run, got \(clear.arguments)")
    #expect(h.evidence.taskReadings == reads + 1, "clause 16.27: expected the list read once, got \(h.evidence.taskReadings - reads) readings")
    #expect(h.model.alert == nil, "clause 16.27: Stop: expected no alert, got \(describe(h.model.alert as Any))")
    #expect(h.model.finishedTasks.isEmpty, "clause 16.27: once the list has been read: expected finishedTasks empty, got \(h.model.finishedTasks)")
    #expect(h.model.runningTask == nil && h.model.waitingTasks.isEmpty, "clause 16.27: expected nothing running or waiting at the end")
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: A's run succeeds while B's waits, and B's own run couldn't start: the refresh put off for A still runs once after B's turn, and the list is read")
func putOffRefreshAfterLastRunCouldNotStart() async {
    let (a, pa) = handCheck(1), (b, pb) = gate(2)
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setError(.couldNotRun("no interpreter"), forFirstArgument: "approve")
    clear.hold("handcheck")
    let h = await project(clear, [a, b])
    let reads = h.evidence.taskReadings
    let first = h.model.perform(pa, of: a, note: "n")
    await waitRuns(clear, 1, "A's run")
    let second = h.model.perform(pb, of: b, note: nil)
    _ = await waitUntil(clause: "16.27", "B waits; waitingTasks is \(h.model.waitingTasks)") { h.model.waitingTasks == [b.id] }
    clear.releaseAll()
    #expect(await finishes(first, clause: "16.27", "perform of A"), "clause 16.27: perform of A never finished")
    #expect(await finishes(second, clause: "16.27", "perform of B"), "clause 16.27: perform of B never finished")
    #expect(clear.arguments == [pa.arguments + ["n"], pb.arguments, todo], "clause 16.27: expected A's arguments, B's (which couldn't start), then [todo] once, got \(clear.arguments)")
    #expect(h.evidence.taskReadings == reads + 1, "clause 16.27: expected the list read once, got \(h.evidence.taskReadings - reads) readings")
    #expect(h.model.alert?.title == "Couldn't carry out the task", "clause 16.27: expected the alert titled \"Couldn't carry out the task\" for B, got \(describe(h.model.alert as Any))")
    #expect(h.model.finishedTasks.isEmpty, "clause 16.27: once the list has been read: expected finishedTasks empty, got \(h.model.finishedTasks)")
    #expect(h.model.runningTask == nil && h.model.waitingTasks.isEmpty, "clause 16.27: expected nothing running or waiting at the end")
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: A's run succeeds while B's waits, and the project's command lacks B's subcommand: the refresh put off for A still runs once after B's turn, and the list is read")
func putOffRefreshAfterLastActionLacksSubcommand() async {
    let (a, pa) = handCheck(1), (b, pb) = gate(2)
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setCapabilities(["todo", "handcheck"])
    clear.hold("handcheck")
    let h = await project(clear, [a, b])
    let reads = h.evidence.taskReadings
    let first = h.model.perform(pa, of: a, note: "n")
    await waitRuns(clear, 1, "A's run")
    let second = h.model.perform(pb, of: b, note: nil)
    _ = await waitUntil(clause: "16.27", "B waits; waitingTasks is \(h.model.waitingTasks)") { h.model.waitingTasks == [b.id] }
    clear.releaseAll()
    #expect(await finishes(first, clause: "16.27", "perform of A"), "clause 16.27: perform of A never finished")
    #expect(await finishes(second, clause: "16.27", "perform of B"), "clause 16.27: perform of B never finished")
    #expect(clear.arguments == [pa.arguments + ["n"], todo], "clause 16.27: expected A's arguments, then [todo] once, B's action never run, got \(clear.arguments)")
    #expect(h.evidence.taskReadings == reads + 1, "clause 16.27: expected the list read once, got \(h.evidence.taskReadings - reads) readings")
    #expect(h.model.alert?.title == "Couldn't carry out the task", "clause 16.27: expected the alert titled \"Couldn't carry out the task\" for B, got \(describe(h.model.alert as Any))")
    #expect(h.model.finishedTasks.isEmpty, "clause 16.27: once the list has been read: expected finishedTasks empty, got \(h.model.finishedTasks)")
    #expect(h.model.runningTask == nil && h.model.waitingTasks.isEmpty, "clause 16.27: expected nothing running or waiting at the end")
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: A's run is stopped while B's waits: A is not in finishedTasks, and the refresh put off for the queue runs once B's turn ends, though B's run couldn't start")
func stoppedRunWhileOtherWaits() async {
    let (a, pa) = handCheck(1), (b, pb) = gate(2)
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setError(.couldNotRun("no interpreter"), forFirstArgument: "approve")
    clear.hold("handcheck")
    clear.hold("approve")
    let h = await project(clear, [a, b])
    let reads = h.evidence.taskReadings
    let first = h.model.perform(pa, of: a, note: "n")
    await waitRuns(clear, 1, "A's run")
    let second = h.model.perform(pb, of: b, note: nil)
    _ = await waitUntil(clause: "16.27", "B waits; waitingTasks is \(h.model.waitingTasks)") { h.model.waitingTasks == [b.id] }
    h.model.stopRunningTask()
    await waitRuns(clear, 2, "B's run")
    #expect(clear.stoppedRuns == [0], "clause 16.27: Stop: expected A's run stopped, got stopped runs \(clear.stoppedRuns)")
    #expect(h.model.runningTask == b.id, "clause 16.27: expected runningTask B \"\(b.id)\", got \(describe(h.model.runningTask as Any))")
    #expect(!h.model.finishedTasks.contains(a.id), "clause 16.27: expected the stopped task not to be in finishedTasks, got \(h.model.finishedTasks)")
    #expect(h.model.alert == nil, "clause 16.27: Stop: expected no alert, got \(describe(h.model.alert as Any))")
    #expect(clear.arguments == [pa.arguments + ["n"], pb.arguments], "clause 16.27: expected the refresh put off while B runs, got \(clear.arguments)")
    #expect(h.evidence.taskReadings == reads, "clause 16.27: expected the list not read before B's turn ends, got \(h.evidence.taskReadings - reads) more reading(s)")
    clear.releaseAll()
    #expect(await finishes(first, clause: "16.27", "perform of A"), "clause 16.27: perform of A never finished")
    #expect(await finishes(second, clause: "16.27", "perform of B"), "clause 16.27: perform of B never finished")
    #expect(clear.arguments == [pa.arguments + ["n"], pb.arguments, todo], "clause 16.27: expected A's arguments, B's, then [todo] once, got \(clear.arguments)")
    #expect(h.evidence.taskReadings == reads + 1, "clause 16.27: expected the list read once, got \(h.evidence.taskReadings - reads) readings")
    #expect(h.model.finishedTasks.isEmpty, "clause 16.27: once the list has been read: expected finishedTasks empty, got \(h.model.finishedTasks)")
    #expect(h.model.runningTask == nil && h.model.waitingTasks.isEmpty, "clause 16.27: expected nothing running or waiting at the end")
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: example: with the first action running and a second waiting in /tmp/P, opening /tmp/Q: finishedTasks is empty, and nothing more runs in /tmp/P, [todo] not either")
func openingAnotherFolderEmptiesFinished() async {
    let (a, pa) = handCheck(1), (b, pb) = handCheck(2), (c, pc) = handCheck(3)
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.hold("handcheck")
    let h = await project(clear, [a, b, c])
    let first = h.model.perform(pa, of: a, note: "n")
    await waitRuns(clear, 1, "A's run")
    let second = h.model.perform(pb, of: b, note: "n")
    let third = h.model.perform(pc, of: c, note: "n")
    _ = await waitUntil(clause: "16.27", "B and C wait") { h.model.waitingTasks == [b.id, c.id] }
    clear.release(at: 0)
    await waitRuns(clear, 2, "B's run")
    _ = await waitUntil(clause: "16.27", "A finished, its refresh put off; finishedTasks is \(h.model.finishedTasks)") { h.model.finishedTasks == [a.id] }
    await h.openFolder(url("/tmp/Q"), files: TaskSample.files)
    _ = await waitUntil(clause: "16.27", "B's run was stopped; stopped runs \(clear.stoppedRuns)") { clear.stoppedRuns == [1] }
    for (what, task) in [("A", first), ("B", second), ("C", third)] { #expect(await finishes(task, clause: "16.27", "perform of \(what)"), "clause 16.27: perform of \(what) never finished") }
    await quiet(300)
    #expect(h.model.finishedTasks.isEmpty, "clause 16.27: after /tmp/Q was opened: expected finishedTasks empty, got \(h.model.finishedTasks)")
    #expect(h.model.runningTask == nil && h.model.waitingTasks.isEmpty, "clause 16.27: expected nothing running or waiting")
    #expect(h.model.alert == nil, "clause 16.27: expected no alert, got \(describe(h.model.alert as Any))")
    let inP = clear.runs.filter { $0.folder == "/tmp/P" }.map(\.arguments)
    #expect(inP == [pa.arguments + ["n"], pb.arguments + ["n"]], "clause 16.27: expected nothing more to run in /tmp/P, the put-off refresh dropped, got \(inP)")
    #expect(clear.activeCount == 0, "clause 16.27: expected no run under way, got \(clear.activeCount)")
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: property: for any sequence of two to five actions confirmed while the first runs, some succeeding and some exiting with 1, the runner runs them in order and then [todo] once; while the last runs finishedTasks holds the tasks that succeeded before it, and none that failed; once the list has been read it is empty")
func batchProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 16241)
    for round in 0..<40 {
        let count = Int.random(in: 2...5, using: &rng)
        var items: [(task: EvidenceTask, action: EvidenceTaskAction, succeeds: Bool)] = []
        for n in 1...count {
            if Bool.random(using: &rng) { let (t, x) = handCheck(n); items.append((t, x, true)) } else { let (t, x) = gate(n); items.append((t, x, false)) }
        }
        let clear = FakeClear(allowing: ["/tmp/P"])
        clear.setRun(status: 1, output: "clear: no ticket", forFirstArgument: "approve")
        clear.hold("handcheck")
        clear.hold("approve")
        let h = await project(clear, items.map(\.task))
        let reads = h.evidence.taskReadings
        func note(_ item: (task: EvidenceTask, action: EvidenceTaskAction, succeeds: Bool)) -> String? { item.succeeds ? "n" : nil }
        func arguments(_ item: (task: EvidenceTask, action: EvidenceTaskAction, succeeds: Bool)) -> [String] { item.action.arguments + (item.succeeds ? ["n"] : []) }
        var tasks: [Task<Void, Never>] = []
        for (n, item) in items.enumerated() {
            tasks.append(h.model.perform(item.action, of: item.task, note: note(item)))
            if n == 0 { await waitRuns(clear, 1, "round \(round): the first run") }
        }
        for n in 0..<(count - 1) {
            clear.release(at: n)
            await waitRuns(clear, n + 2, "round \(round): run \(n + 2)")
        }
        let expectedFinished = Set(items.dropLast().filter(\.succeeds).map(\.task.id))
        _ = await waitUntil(clause: "16.27", "round \(round): finishedTasks became \(expectedFinished); it is \(h.model.finishedTasks)") { h.model.finishedTasks == expectedFinished }
        #expect(h.model.finishedTasks == expectedFinished, "clause 16.27: round \(round): while the last run is under way: expected finishedTasks \(expectedFinished), got \(h.model.finishedTasks) \(seedNote(rng))")
        #expect(!clear.arguments.contains(todo), "clause 16.27: round \(round): expected no [todo] before the last run ends, got \(clear.arguments) \(seedNote(rng))")
        clear.releaseAll()
        for task in tasks { _ = await finishes(task, clause: "16.27", "round \(round): perform") }
        #expect(clear.arguments == items.map(arguments) + [todo], "clause 16.27: round \(round): expected the actions in order, then [todo] once, got \(clear.arguments) \(seedNote(rng))")
        #expect(h.evidence.taskReadings == reads + 1, "clause 16.27: round \(round): expected the list read once, got \(h.evidence.taskReadings - reads) \(seedNote(rng))")
        #expect(h.model.finishedTasks.isEmpty, "clause 16.27: round \(round): expected finishedTasks empty after the list was read, got \(h.model.finishedTasks) \(seedNote(rng))")
        #expect(clear.maxActive == 1, "clause 16.27: round \(round): expected one clear at a time, got \(clear.maxActive) at once \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#16.27
// clear-needs: app
@Test("viewer-window#16.27: in the running app, Passed… and Record Pass on three hand checks in a row, the second and third while the first runs, shows each leave the list once its own run ends, and the list read once, after the third",
      .disabled("NOT RUN: needs app: in an allowed demo CLEAR project whose list holds three hand checks, click Passed… and Record Pass on the first, then on the second and the third while the first's run is under way: each task shows \"Waiting…\" and then \"Running…\", each leaves the list as soon as its own run ends (not when the last one does), and the list is read once, after the third; make the second exit 1: its alert shows and it stays in the list"))
func batchInRunningApp() {}
