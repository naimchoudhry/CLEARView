import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract

// Requirement 16, clause 16.27: carrying out a confirmed action through the clear runner, one run at a time, with its
// running and waiting tasks, its refresh, its alert, Stop, and the window closing. The runner is `FakeClear`: it runs no
// program; a held run waits for the test, and ends with `.stopped` when its task is cancelled (evidence#7.3).

private let todo = ["todo"]
private let gate = TaskSample.gateTask
private let check = TaskSample.checkTask
private let approve = TaskSample.approve
private let pass = TaskSample.pass

/// An allowed project with the Tasks section chosen, the list (not out of date) read, and nothing run.
@MainActor
private func running(_ clear: FakeClear = FakeClear(allowing: ["/tmp/P"])) async -> FullHarness {
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(TaskSample.actionList), clear: clear)
    await h.chooseTasks(clause: "16.27")
    return h
}

@MainActor
private func quiet(_ milliseconds: Int = 150) async { try? await Task.sleep(for: .milliseconds(milliseconds)) }

private func numbered(_ count: Int) -> String { (1...count).map { "line \($0)" }.joined(separator: "\n") }

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: example: perform of the approve action with no note runs its arguments in the folder, then todo, then the list was read, and no task runs")
func performApprove() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    let h = await running(clear)
    let reads = h.evidence.taskReadings
    #expect(await finishes(h.model.perform(approve, of: gate, note: nil), clause: "16.27", "perform of the approve action"), "clause 16.27: perform never finished")
    #expect(clear.arguments == [TaskSample.approveArguments, todo], "clause 16.27: expected the runner to run the approve arguments, then [todo], got \(clear.arguments)")
    #expect(clear.runs.map(\.folder) == ["/tmp/P", "/tmp/P"], "clause 16.27: expected both runs in /tmp/P, got \(clear.runs.map(\.folder))")
    #expect(h.events.suffix(5) == ["start: \(TaskSample.approveArguments.joined(separator: " "))", "end: \(TaskSample.approveArguments.joined(separator: " "))", "start: todo", "end: todo", "read"],
            "clause 16.27: expected the action, then todo, then a reading, got \(h.events.all)")
    #expect(h.evidence.taskReadings == reads + 1, "clause 16.27: expected the list read once after the runs, got \(h.evidence.taskReadings - reads) more reading(s)")
    #expect(h.model.runningTask == nil, "clause 16.27: expected runningTask nil, got \(describe(h.model.runningTask as Any))")
    #expect(h.model.waitingTasks.isEmpty, "clause 16.27: expected no waiting task, got \(h.model.waitingTasks)")
    #expect(h.model.alert == nil, "clause 16.27: expected no alert for runs that succeeded, got \(describe(h.model.alert as Any))")
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: example: perform of the pass action with the note \"Looks right\" runs its arguments with the note after them as one argument")
func performPass() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    let h = await running(clear)
    #expect(await finishes(h.model.perform(pass, of: check, note: "Looks right"), clause: "16.27", "perform of the pass action"), "clause 16.27: perform never finished")
    let expected = ["handcheck", "a#1.1", "--result", "pass", "--note", "Looks right"]
    #expect(clear.arguments.first == expected, "clause 16.27: expected the runner to run \(expected), got \(describe(clear.arguments.first as Any))")
    #expect(clear.arguments.last == todo, "clause 16.27: expected [todo] to run after it, got \(clear.arguments)")
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: property: for an action with a note, a note 16.26's button takes goes after the arguments, whole and as one argument, and any other note runs nothing; an action with no note runs its arguments only")
func performNoteProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 16130)
    let pieces = ["a", "b c", "it's", "\"q\"", "$HOME", "--note", "#1", "=x", "é", "日本", "😀", ";", "&&", "\\", "  ", "x\ty", "-", "*", "\n", "a\nb", "\r", "\t", " ", "\u{A0}", "\u{2003}"]
    var ran = 0, refused = 0
    for round in 0..<150 {
        let clear = FakeClear(allowing: ["/tmp/P"])
        let h = await running(clear)
        let note = (0..<Int.random(in: 1...5, using: &rng)).map { _ in pieces.randomElement(using: &rng)! }.joined(separator: Bool.random(using: &rng) ? " " : "")
        // Of each four rounds the first carries a note the button takes (it holds text and no line break), the second
        // one it refuses (no note, or only white space, or a line break), and the other two are drawn: so whatever the
        // seed, at least 38 rounds run and 38 are refused.
        let slot = round % 4
        let withNote = slot < 3 ? true : Bool.random(using: &rng)
        let task = withNote ? check : gate
        let action = withNote ? pass : approve
        var given: String? = withNote ? (Int.random(in: 0..<12, using: &rng) == 0 ? nil : note) : nil
        if slot == 0 { given = "kept " + note.filter { !$0.isNewline } }
        if slot == 1 { given = [nil, "", " ", "\t", "\n", "\u{A0}", " \u{2003} ", "a\nb", "x\r", "\r\n"].randomElement(using: &rng)! }
        _ = await finishes(h.model.perform(action, of: task, note: given), clause: "16.27", "perform")
        if !withNote {
            #expect(clear.arguments.first == action.arguments, "clause 16.27: round \(round): expected the action with no note to run its arguments only, got \(clear.arguments) \(seedNote(rng))")
            #expect(clear.arguments.dropFirst().first == todo, "clause 16.27: round \(round): expected [todo] to follow, got \(clear.arguments) \(seedNote(rng))")
            continue
        }
        // 16.26's button takes some text that isn't only white space, and no line break.
        let taken = given.map { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !$0.contains(where: \.isNewline) } ?? false
        if taken {
            ran += 1
            let expected = action.arguments + [given!]
            #expect(clear.arguments.first == expected, "clause 16.27: round \(round): note \(describe(given as Any)): expected the run \(expected), got \(describe(clear.arguments.first as Any)) \(seedNote(rng))")
            #expect(clear.arguments.dropFirst().first == todo, "clause 16.27: round \(round): expected [todo] to follow, got \(clear.arguments) \(seedNote(rng))")
        } else {
            refused += 1
            #expect(clear.arguments.isEmpty, "clause 16.27: round \(round): note \(describe(given as Any)): expected nothing to run for a note the button doesn't take, got \(clear.arguments) \(seedNote(rng))")
        }
    }
    #expect(ran > 20 && refused > 20, "instrument fault \(seedNote(rng)): too few notes of each kind: \(ran) run, \(refused) refused")
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: example: a run that exits with 1 and the output \"clear: no ticket\" shows the alert Couldn't carry out the task with that text, and todo ran after it")
func performFailure() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setRun(status: 1, output: "clear: no ticket", forFirstArgument: "approve")
    let h = await running(clear)
    #expect(await finishes(h.model.perform(approve, of: gate, note: nil), clause: "16.27", "perform of a failing action"), "clause 16.27: perform never finished")
    #expect(h.model.alert?.title == "Couldn't carry out the task", "clause 16.27: expected the alert titled \"Couldn't carry out the task\", got \(describe(h.model.alert as Any))")
    #expect(h.model.alert?.text == "clear: no ticket", "clause 16.27: expected the text \"clear: no ticket\", got \(describe(h.model.alert?.text as Any))")
    #expect(clear.arguments == [TaskSample.approveArguments, todo], "clause 16.27: expected [todo] to run after the failing action, got \(clear.arguments)")
    #expect(h.model.runningTask == nil, "clause 16.27: expected runningTask nil, got \(describe(h.model.runningTask as Any))")
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: the alert's text is the last 20 lines of the output, all of it when it has 20 lines or fewer; a run that couldn't start gives its reason")
func performFailureText() async {
    for count in [1, 20, 21, 30] {
        let clear = FakeClear(allowing: ["/tmp/P"])
        clear.setRun(status: 3, output: numbered(count), forFirstArgument: "approve")
        let h = await running(clear)
        _ = await finishes(h.model.perform(approve, of: gate, note: nil), clause: "16.27", "perform")
        let expected = (max(1, count - 19)...count).map { "line \($0)" }.joined(separator: "\n")
        #expect(h.model.alert?.text == expected, "clause 16.27: \(count) line(s), exit 3: expected the text \(describe(expected)), got \(describe(h.model.alert?.text as Any))")
    }
    let none = FakeClear(allowing: ["/tmp/P"])
    none.setError(.noClearCommand, forFirstArgument: "approve")
    let a = await running(none)
    _ = await finishes(a.model.perform(approve, of: gate, note: nil), clause: "16.27", "perform with no clear/bin/clear")
    #expect(a.model.alert?.title == "Couldn't carry out the task", "clause 16.27: .noClearCommand: expected the alert titled \"Couldn't carry out the task\", got \(describe(a.model.alert as Any))")
    #expect(a.model.alert?.text.contains("clear/bin/clear") == true, "clause 16.27: .noClearCommand: expected the text to say that the project has no clear/bin/clear, got \(describe(a.model.alert?.text as Any))")
    let broken = FakeClear(allowing: ["/tmp/P"])
    broken.setError(.couldNotRun("Exec format error"), forFirstArgument: "approve")
    let b = await running(broken)
    _ = await finishes(b.model.perform(approve, of: gate, note: nil), clause: "16.27", "perform of a run that couldn't start")
    #expect(b.model.alert?.title == "Couldn't carry out the task", "clause 16.27: .couldNotRun: expected the alert titled \"Couldn't carry out the task\", got \(describe(b.model.alert as Any))")
    #expect(b.model.alert?.text.contains("Exec format error") == true, "clause 16.27: .couldNotRun(\"Exec format error\"): expected the reason in the text, got \(describe(b.model.alert?.text as Any))")
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: property: for any status other than 0 and any output, the alert's text is its last 20 lines")
func performFailureProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 16131)
    for round in 0..<100 {
        let lines = (0..<Int.random(in: 1...45, using: &rng)).map { n in "\(n) " + EvidenceSample.randomWord(&rng) }
        let output = lines.joined(separator: "\n")
        let status = Int32.random(in: 1...255, using: &rng)
        let clear = FakeClear(allowing: ["/tmp/P"])
        clear.setRun(status: status, output: output, forFirstArgument: "approve")
        let h = await running(clear)
        _ = await finishes(h.model.perform(approve, of: gate, note: nil), clause: "16.27", "perform")
        #expect(h.model.alert?.title == "Couldn't carry out the task", "clause 16.27: round \(round): exit \(status): expected the alert titled \"Couldn't carry out the task\", got \(describe(h.model.alert?.title as Any)) \(seedNote(rng))")
        #expect(h.model.alert?.text == TaskActionOracle.lastLines(output), "clause 16.27: round \(round): \(lines.count) line(s), exit \(status): expected the last 20 lines, got \(describe(h.model.alert?.text as Any)) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: while an action runs, runningTask is its task; Stop ends the run as stopped, with no alert, and no task is running afterwards")
func performStop() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.hold("approve")
    let h = await running(clear)
    let task = h.model.perform(approve, of: gate, note: nil)
    _ = await waitUntil(clause: "16.27", "the action's run began; runs \(clear.arguments)") { clear.runCount >= 1 }
    #expect(h.model.runningTask == gate.id, "clause 16.27: while the run is held: expected runningTask \"\(gate.id)\", got \(describe(h.model.runningTask as Any))")
    #expect(h.model.waitingTasks.isEmpty, "clause 16.27: while the run is held: expected no waiting task, got \(h.model.waitingTasks)")
    h.model.stopRunningTask()
    #expect(await finishes(task, clause: "16.27", "perform once Stop was pressed"), "clause 16.27: perform never finished after Stop")
    #expect(clear.stoppedRuns == [0], "clause 16.27: expected the run to end as stopped (the runner's task cancelled), the runs that stopped: \(clear.stoppedRuns)")
    #expect(h.model.alert == nil, "clause 16.27: Stop: expected no alert, got \(describe(h.model.alert as Any))")
    #expect(h.model.runningTask == nil, "clause 16.27: after Stop: expected runningTask nil, got \(describe(h.model.runningTask as Any))")
    #expect(clear.activeCount == 0, "clause 16.27: after Stop: expected no run under way, got \(clear.activeCount)")
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: example: a second action confirmed while the first runs waits (waitingTasks), and runs when the first run ends; never two at once, and the order asked")
func performWaits() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.hold("approve")
    let h = await running(clear)
    let first = h.model.perform(approve, of: gate, note: nil)
    _ = await waitUntil(clause: "16.27", "the first run began") { clear.runCount >= 1 }
    let second = h.model.perform(pass, of: check, note: "ok")
    _ = await waitUntil(clause: "16.27", "the second task waits; waitingTasks is \(h.model.waitingTasks)") { h.model.waitingTasks == [check.id] }
    await quiet()
    #expect(h.model.waitingTasks == [check.id], "clause 16.27: expected waitingTasks [\"\(check.id)\"], got \(h.model.waitingTasks)")
    #expect(h.model.runningTask == gate.id, "clause 16.27: expected runningTask \"\(gate.id)\", got \(describe(h.model.runningTask as Any))")
    #expect(clear.arguments == [TaskSample.approveArguments], "clause 16.27: expected only the first run to have begun, got \(clear.arguments)")
    clear.releaseAll()
    #expect(await finishes(first, clause: "16.27", "the first perform"), "clause 16.27: the first perform never finished")
    #expect(await finishes(second, clause: "16.27", "the second perform"), "clause 16.27: the second perform never finished")
    let all = clear.arguments
    let a = all.firstIndex(of: TaskSample.approveArguments), b = all.firstIndex(of: pass.arguments + ["ok"])
    #expect(a != nil && b != nil && a! < b!, "clause 16.27: expected the first action before the second, got \(all)")
    #expect(all.last == todo, "clause 16.27: expected the last run to be [todo], got \(all)")
    #expect(all.filter { $0 != todo }.count == 2, "clause 16.27: expected each action to run once, got \(all)")
    #expect(clear.maxActive == 1, "clause 16.27: expected one clear at a time, the most at once was \(clear.maxActive)")
    #expect(h.model.waitingTasks.isEmpty && h.model.runningTask == nil, "clause 16.27: expected nothing running or waiting at the end, got \(describe(h.model.runningTask as Any)), \(h.model.waitingTasks)")
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: property: any number of actions confirmed while one runs wait in the order asked, run one at a time in that order, followed by one refresh after the last (16.27)")
func performOrderProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 16132)
    for round in 0..<100 {
        let clear = FakeClear(allowing: ["/tmp/P"])
        clear.hold("approve")
        let h = await running(clear)
        let others: [(EvidenceTaskAction, EvidenceTask, String?)] = [(pass, check, "n"), (TaskSample.fail, check, "f"), (TaskSample.sign, TaskSample.signTask, nil), (TaskSample.run, TaskSample.reportTask, nil)]
        var asked: [(EvidenceTaskAction, EvidenceTask, String?)] = [(approve, gate, nil)]
        for _ in 0..<Int.random(in: 1...4, using: &rng) { asked.append(others.randomElement(using: &rng)!) }
        var tasks: [Task<Void, Never>] = []
        for (n, item) in asked.enumerated() {
            tasks.append(h.model.perform(item.0, of: item.1, note: item.2))
            if n == 0 { _ = await waitUntil(clause: "16.27", "the first run began") { clear.runCount >= 1 } }
        }
        let expectedWaiting = asked.dropFirst().map(\.1.id)
        #expect(h.model.waitingTasks == Array(expectedWaiting), "clause 16.27: round \(round): expected waitingTasks \(Array(expectedWaiting)), got \(h.model.waitingTasks) \(seedNote(rng))")
        clear.releaseAll()
        for task in tasks { _ = await finishes(task, clause: "16.27", "perform") }
        let actions = clear.arguments.filter { $0 != todo }
        let expected = asked.map { $0.2 == nil ? $0.0.arguments : $0.0.arguments + [$0.2!] }
        #expect(actions == expected, "clause 16.27: round \(round): expected the actions to run in the order asked \(expected), got \(actions) \(seedNote(rng))")
        #expect(clear.maxActive == 1, "clause 16.27: round \(round): expected one clear at a time, the most at once was \(clear.maxActive) \(seedNote(rng))")
        #expect(clear.arguments.last == todo && clear.arguments.filter { $0 == todo }.count == 1, "clause 16.27: round \(round): expected [todo] once, as the last run, got \(clear.arguments) \(seedNote(rng))")
        #expect(h.model.runningTask == nil && h.model.waitingTasks.isEmpty, "clause 16.27: round \(round): expected nothing running or waiting at the end \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#16.27, viewer-window#16.23
@Test("viewer-window#16.27: a refresh asked for while an action runs waits for its turn, and runs after it; isRefreshingTasks is true meanwhile")
func refreshWaitsForAction() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.hold("approve")
    let h = await running(clear)
    let first = h.model.perform(approve, of: gate, note: nil)
    _ = await waitUntil(clause: "16.27", "the action's run began") { clear.runCount >= 1 }
    let refresh = h.model.refreshTasks()
    await quiet()
    #expect(clear.arguments == [TaskSample.approveArguments], "clause 16.27: expected the refresh to wait: only the action has begun, got \(clear.arguments)")
    #expect(h.model.isRefreshingTasks, "clause 16.27: expected isRefreshingTasks true while the refresh waits, got false")
    #expect(clear.maxActive == 1, "clause 16.27: expected one clear at a time, got \(clear.maxActive) at once")
    clear.releaseAll()
    #expect(await finishes(first, clause: "16.27", "the action"), "clause 16.27: the action's perform never finished")
    #expect(await finishes(refresh, clause: "16.27", "the refresh"), "clause 16.27: the refresh never finished")
    #expect(clear.arguments == [TaskSample.approveArguments, todo, todo], "clause 16.27, 16.23: expected the action, its own refresh, then a refresh of its own for the click asked for meanwhile, got \(clear.arguments)")
    #expect(clear.maxActive == 1, "clause 16.27: expected one clear at a time, got \(clear.maxActive) at once")
    #expect(!h.model.isRefreshingTasks, "clause 16.27: expected isRefreshingTasks false at the end, got true")
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: closing the window stops the run that runs and drops what waits")
func windowClosesStopsRun() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.hold("approve")
    let h = await running(clear)
    let first = h.model.perform(approve, of: gate, note: nil)
    _ = await waitUntil(clause: "16.27", "the first run began") { clear.runCount >= 1 }
    let second = h.model.perform(pass, of: check, note: "ok")
    _ = await waitUntil(clause: "16.27", "the second task waits") { h.model.waitingTasks == [check.id] }
    h.model.windowDidClose()
    _ = await waitUntil(clause: "16.27", "the run was stopped; stopped runs \(clear.stoppedRuns)") { clear.stoppedRuns == [0] }
    _ = await finishes(first, clause: "16.27", "the first perform after the window closed")
    _ = await finishes(second, clause: "16.27", "the second perform after the window closed")
    await quiet()
    #expect(clear.stoppedRuns == [0], "clause 16.27: expected the running action stopped, the runs that stopped: \(clear.stoppedRuns)")
    #expect(!clear.arguments.contains(pass.arguments + ["ok"]), "clause 16.27: expected the waiting action dropped, never run, got \(clear.arguments)")
    #expect(h.model.runningTask == nil, "clause 16.27: after the window closed: expected runningTask nil, got \(describe(h.model.runningTask as Any))")
    #expect(h.model.waitingTasks.isEmpty, "clause 16.27: after the window closed: expected no waiting task, got \(h.model.waitingTasks)")
    #expect(clear.activeCount == 0, "clause 16.27: after the window closed: expected no run under way, got \(clear.activeCount)")
}

// clear-clause: viewer-window#16.27
// clear-needs: app
@Test("viewer-window#16.27: in the running app a confirmed action shows its task Running… with a progress indicator and Stop, others Waiting…, and then the list as the refresh gives it",
      .disabled("NOT RUN: needs app: in an allowed demo CLEAR project, click Passed… on a hand check, type a note and click Record Pass: the task shows \"Running…\" in grey with a small progress indicator and a Stop button, then the list shows without it, within 5 seconds; confirm a second action while a first runs (a report's Run… takes minutes): the second task shows \"Waiting…\" and runs when the first ends; click Stop while Run… runs: the run ends, no alert shows, and the task shows as it was; make clear/bin/clear exit 1 after printing a line: an alert titled \"Couldn't carry out the task\" shows that line; close the window while a run is under way: the run is stopped (the process is gone in Activity Monitor); after Passed… and Record Pass (and Failed… and Record Failure), the hand check's record on the clear-records branch holds `shown` and `answered`, in UTC, a few seconds apart, `shown` being when the sheet appeared (leave the sheet open for some seconds before confirming to tell them apart)"))
func performInRunningApp() {}
