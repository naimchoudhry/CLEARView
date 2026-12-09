import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract

// Requirement 16, what CV-12's backward check added: a refresh that joins another (16.9), the project no longer allowed with runs
// queued (16.10), the confirmation of an action of another kind (16.12), and the notes, refreshes, Stop, "Running…" and window
// changes of 16.13. The runner is `FakeClear`: it runs no program.

private let todo = ["todo"]
private let gate = TaskSample.gateTask
private let check = TaskSample.checkTask
private let approve = TaskSample.approve
private let pass = TaskSample.pass
private let fail = TaskSample.fail

/// An allowed project with the Tasks section chosen, the list (not out of date) read, and nothing run.
@MainActor
private func running(_ clear: FakeClear, evidence: FakeEvidence? = nil) async -> FullHarness {
    let h = await FullHarness.tasksProject(evidence: evidence ?? TaskSample.reader(TaskSample.actionList), clear: clear)
    await h.chooseTasks(clause: "16.13")
    return h
}

@MainActor
private func quiet(_ milliseconds: Int = 150) async { try? await Task.sleep(for: .milliseconds(milliseconds)) }

/// Records, when asked, that a task has finished.
@MainActor
private func watch(_ task: Task<Void, Never>) -> Flag {
    let flag = Flag()
    Task { await task.value; flag.value = true }
    return flag
}

// MARK: 16.9

// clear-clause: viewer-window#16.9
@Test("viewer-window#16.9: example: refreshTasks twice before the first run of todo ends runs todo once, and both tasks finish once the list has been read")
func refreshJoinsRunningRefresh() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    let evidence = TaskSample.reader(TaskSample.list(TaskSample.sampleList.tasks, outOfDate: false))
    let h = await FullHarness.tasksProject(evidence: evidence, clear: clear)
    await h.chooseTasks(clause: "16.9")
    let reads = evidence.taskReadings
    clear.hold("todo")
    let first = h.model.refreshTasks()
    _ = await waitUntil(clause: "16.9", "the first refresh's run began; runs \(clear.arguments)") { clear.runCount >= 1 }
    let second = h.model.refreshTasks()
    await quiet()
    #expect(clear.arguments == [todo], "clause 16.9: expected a refresh asked for while another runs to join it and run nothing more, got the runs \(clear.arguments)")
    #expect(h.model.isRefreshingTasks, "clause 16.9: expected isRefreshingTasks true while the refresh runs, got false")
    // The list is held while it is read: neither task is done until it has been read.
    evidence.holdTasks()
    clear.releaseAll()
    await h.waitTaskReadings(reads + 1, clause: "16.9")
    await quiet()
    let firstDone = watch(first), secondDone = watch(second)
    await quiet()
    #expect(!firstDone.value && !secondDone.value, "clause 16.9: expected neither refresh to be done before the list has been read, done: first \(firstDone.value), second \(secondDone.value)")
    #expect(h.model.isRefreshingTasks, "clause 16.9: expected isRefreshingTasks true until the list has been read, got false")
    evidence.releaseTasks()
    #expect(await finishes(first, clause: "16.9", "the first refreshTasks()"), "clause 16.9: the first refreshTasks() never finished")
    #expect(await finishes(second, clause: "16.9", "the second refreshTasks()"), "clause 16.9: the second refreshTasks() never finished once the list had been read")
    await quiet()
    #expect(clear.arguments == [todo], "clause 16.9: expected todo to run once in all, got \(clear.arguments)")
    #expect(!h.model.isRefreshingTasks, "clause 16.9: expected isRefreshingTasks false once the list has been read, got true")
}

// clear-clause: viewer-window#16.9
@Test("viewer-window#16.9: a refresh asked for while another waits for its turn behind an action joins it too, and runs nothing more")
func refreshJoinsWaitingRefresh() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.hold("approve")
    let h = await running(clear)
    let action = h.model.perform(approve, of: gate, note: nil)
    _ = await waitUntil(clause: "16.9", "the action's run began") { clear.runCount >= 1 }
    let first = h.model.refreshTasks()
    let second = h.model.refreshTasks()
    await quiet()
    #expect(clear.arguments == [TaskSample.approveArguments], "clause 16.9: expected both refreshes to wait behind the action, got \(clear.arguments)")
    clear.releaseAll()
    #expect(await finishes(action, clause: "16.9", "the action"), "clause 16.9: the action never finished")
    #expect(await finishes(first, clause: "16.9", "the first refresh"), "clause 16.9: the first refresh never finished")
    #expect(await finishes(second, clause: "16.9", "the second refresh"), "clause 16.9: the second refresh never finished")
    await quiet()
    // The action is followed by its own refresh, which the two joined (16.13): todo runs once in all, or twice at most if the
    // one the action asks for isn't the one that the clicks joined.
    let todos = clear.arguments.filter { $0 == todo }.count
    #expect(clear.arguments.first == TaskSample.approveArguments && todos >= 1 && todos <= 2, "clause 16.9: expected the action, then at most two runs of todo for the two clicks and the action's own refresh (never one per click), got \(clear.arguments)")
    #expect(clear.maxActive == 1, "clause 16.9: expected one clear at a time, got \(clear.maxActive) at once")
}

// MARK: 16.10

// clear-clause: viewer-window#16.10
@Test("viewer-window#16.10: example: with an action running and another waiting, setClearAllowed(false) stops the run, drops what waits, shows no alert and runs nothing more, not todo either")
func notAllowedStopsQueue() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.hold("approve")
    let h = await running(clear)
    let first = h.model.perform(approve, of: gate, note: nil)
    _ = await waitUntil(clause: "16.10", "the first run began") { clear.runCount >= 1 }
    let second = h.model.perform(pass, of: check, note: "ok")
    _ = await waitUntil(clause: "16.10", "the second task waits; waitingTasks is \(h.model.waitingTasks)") { h.model.waitingTasks == [check.id] }
    let reads = h.evidence.taskReadings
    h.model.setClearAllowed(false)
    _ = await waitUntil(clause: "16.10", "the run was stopped; stopped runs \(clear.stoppedRuns)") { clear.stoppedRuns == [0] }
    #expect(await finishes(first, clause: "16.10", "the first perform after setClearAllowed(false)"), "clause 16.10: the first perform never finished")
    #expect(await finishes(second, clause: "16.10", "the second perform after setClearAllowed(false)"), "clause 16.10: the second perform never finished")
    await quiet(300)
    #expect(clear.stoppedRuns == [0], "clause 16.10: expected the running action stopped, the runs that stopped: \(clear.stoppedRuns)")
    #expect(h.model.runningTask == nil, "clause 16.10: expected runningTask nil, got \(describe(h.model.runningTask as Any))")
    #expect(h.model.waitingTasks.isEmpty, "clause 16.10: expected waitingTasks empty, got \(h.model.waitingTasks)")
    #expect(h.model.alert == nil, "clause 16.10: expected no alert, got \(describe(h.model.alert as Any))")
    #expect(clear.arguments == [TaskSample.approveArguments], "clause 16.10: expected nothing more to run, not todo either, got \(clear.arguments)")
    #expect(clear.activeCount == 0, "clause 16.10: expected no run under way, got \(clear.activeCount)")
    #expect(h.evidence.taskReadings == reads, "clause 16.10: expected no refresh, so no reading of the list, got \(h.evidence.taskReadings - reads) more")
    #expect(!h.model.isClearAllowed, "clause 16.10: expected isClearAllowed false, got true")
    #expect(!h.model.isRefreshingTasks, "clause 16.10: expected no refresh under way, got isRefreshingTasks true")
}

// MARK: 16.12

// clear-clause: viewer-window#16.12
@Test("viewer-window#16.12: example: taskConfirmation of the action lint with no arguments, in the folder P, gives the command clear/bin/clear, the text CLEARView will run this in P., the button Run and no note")
func confirmationOtherKindExample() {
    let lint = EvidenceTaskAction(kind: .other("lint"), arguments: [], note: nil)
    let task = TaskSample.task("l", .person, .gate1, what: "Lint it", actions: [lint])
    let actual = ViewerWindowUnit.taskConfirmation(lint, of: task, inFolder: "P")
    let expected = ViewerTaskConfirmation(title: "Lint it", text: "CLEARView will run this in P.", command: "clear/bin/clear", confirmTitle: "Run", note: nil)
    #expect(actual == expected, "clause 16.12: expected \(describe(expected)), got \(describe(actual))")
}

// clear-clause: viewer-window#16.12
@Test("viewer-window#16.12: property: the confirmation of an action of another kind has the task's what, the quoted command, the plain text with the folder's name, the button Run and no note")
func confirmationOtherKindProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 16121)
    let words = ["lint", "Approve", "approve ", "", "x y", "run2", "PASS", "é", "sign-off"]
    let pieces = ["a", "b c", "it's", "#1", "=x", "", "--flag", "é", "$HOME"]
    for round in 0..<100 {
        let word = words.randomElement(using: &rng)!
        let arguments = (0..<Int.random(in: 0...5, using: &rng)).map { _ in pieces.randomElement(using: &rng)! }
        let action = EvidenceTaskAction(kind: .other(word), arguments: arguments, note: nil)
        let what = "what " + EvidenceSample.randomWord(&rng)
        let folderName = ["P", "My Project", "é", "a'b"].randomElement(using: &rng)!
        let task = TaskSample.task("o\(round)", .person, .gate1, what: what, actions: [action])
        let actual = ViewerWindowUnit.taskConfirmation(action, of: task, inFolder: folderName)
        let expected = ViewerTaskConfirmation(title: what, text: "CLEARView will run this in \(folderName).", command: TaskActionOracle.commandLine(arguments), confirmTitle: "Run", note: nil)
        #expect(actual == expected, "clause 16.12: round \(round): \(action): expected \(describe(expected)), got \(describe(actual)) \(seedNote(rng))")
    }
}

// MARK: 16.13

// clear-clause: viewer-window#16.13
@Test("viewer-window#16.13: example: for an action with a note, a note that 16.12's button wouldn't take (nil, empty, spaces only, other white space only, or a line break) runs nothing; a one-line note with text runs")
func performNoteRule() async {
    let notTaken: [(String, String?)] = [("nil", nil), ("empty", ""), ("spaces only", "   "), ("a tab", "\t"), ("spaces and a tab", " \t "), ("an em space", "\u{2003}"),
                                         ("a line break only", "\n"), ("text and a line break between", "a\nb"), ("text then a line break", "ok\n"), ("a line break then text", "\nok"),
                                         ("a carriage return and line feed", "a\r\nb"), ("a carriage return", "a\rb")]
    for (label, note) in notTaken {
        let clear = FakeClear(allowing: ["/tmp/P"])
        let h = await running(clear)
        let reads = h.evidence.taskReadings
        _ = await finishes(h.model.perform(pass, of: check, note: note), clause: "16.13", "perform with \(label)")
        await quiet(50)
        #expect(clear.arguments.isEmpty, "clause 16.13: expected a note that is \(label) to run nothing, not todo either, got \(clear.arguments)")
        #expect(h.evidence.taskReadings == reads && h.model.runningTask == nil && h.model.waitingTasks.isEmpty, "clause 16.13: expected a note that is \(label) to refresh and queue nothing")
    }
    let taken = ["x", " x ", "Looks right", "a b", "é", "  two  spaces ", "a\tb"]
    for note in taken {
        let clear = FakeClear(allowing: ["/tmp/P"])
        let h = await running(clear)
        _ = await finishes(h.model.perform(pass, of: check, note: note), clause: "16.13", "perform with the note \(note.debugDescription)")
        #expect(clear.arguments.first == TaskSample.passArguments + [note], "clause 16.13: expected the note \(note.debugDescription) to run whole after the arguments, got \(clear.arguments)")
    }
    // An action without a note runs with nil, and a note given for it isn't added.
    let clear = FakeClear(allowing: ["/tmp/P"])
    let h = await running(clear)
    _ = await finishes(h.model.perform(approve, of: gate, note: nil), clause: "16.13", "perform of an action without a note")
    _ = await finishes(h.model.perform(approve, of: gate, note: "ignored"), clause: "16.13", "perform of an action without a note, given one")
    #expect(clear.arguments.filter { $0 != todo } == [TaskSample.approveArguments, TaskSample.approveArguments], "clause 16.13: expected an action without a note to run its arguments only, with nil or a note given, got \(clear.arguments)")
}

// clear-clause: viewer-window#16.13
@Test("viewer-window#16.13: a run that couldn't start is followed by no refresh: the runner ran only the action, not todo, and the list wasn't read again")
func noRefreshAfterCouldNotStart() async {
    let errors: [(String, EvidenceError)] = [("no clear/bin/clear", .noClearCommand), ("a file that couldn't be started", .couldNotRun("Exec format error")), ("a folder not allowed", .notAllowed)]
    for (label, error) in errors {
        let clear = FakeClear(allowing: ["/tmp/P"])
        clear.setError(error, forFirstArgument: "approve")
        let h = await running(clear)
        let reads = h.evidence.taskReadings
        #expect(await finishes(h.model.perform(approve, of: gate, note: nil), clause: "16.13", "perform with \(label)"), "clause 16.13: perform never finished for \(label)")
        await quiet()
        #expect(clear.arguments == [TaskSample.approveArguments], "clause 16.13: \(label): expected the runner to run only the action, not todo, got \(clear.arguments)")
        #expect(h.evidence.taskReadings == reads, "clause 16.13: \(label): expected no reading of the list after a run that couldn't start, got \(h.evidence.taskReadings - reads) more")
        #expect(h.model.alert?.title == "Couldn't carry out the task", "clause 16.13: \(label): expected the alert titled \"Couldn't carry out the task\", got \(describe(h.model.alert as Any))")
        #expect(h.model.runningTask == nil && h.model.waitingTasks.isEmpty, "clause 16.13: \(label): expected nothing running or waiting afterwards")
    }
}

// clear-clause: viewer-window#16.13
@Test("viewer-window#16.13: after Stop, todo runs, and Stop doesn't stop it; the task still shows Running… until the list has been read; no alert")
func refreshAfterStop() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.hold("approve")
    clear.hold("todo")
    let evidence = TaskSample.reader(TaskSample.actionList)
    let h = await running(clear, evidence: evidence)
    let task = h.model.perform(approve, of: gate, note: nil)
    _ = await waitUntil(clause: "16.13", "the action's run began") { clear.runCount >= 1 }
    h.model.stopRunningTask()
    _ = await waitUntil(clause: "16.13", "todo ran after Stop; runs \(clear.arguments)") { clear.runCount >= 2 }
    await quiet()
    #expect(clear.arguments == [TaskSample.approveArguments, todo], "clause 16.13: expected todo to run after Stop, got \(clear.arguments)")
    #expect(clear.stoppedRuns == [0], "clause 16.13: expected only the action's run stopped, not todo's; the runs that stopped: \(clear.stoppedRuns)")
    #expect(clear.activeCount == 1, "clause 16.13: expected todo still to run after Stop, runs under way: \(clear.activeCount)")
    #expect(h.model.runningTask == gate.id, "clause 16.13: expected the task to show Running… while todo runs after Stop, got \(describe(h.model.runningTask as Any))")
    // Then the reading, held.
    let reads = evidence.taskReadings
    evidence.holdTasks()
    clear.releaseAll()
    await h.waitTaskReadings(reads + 1, clause: "16.13")
    #expect(h.model.runningTask == gate.id, "clause 16.13: expected the task still to show Running… while the list is read after Stop, got \(describe(h.model.runningTask as Any))")
    evidence.releaseTasks()
    #expect(await finishes(task, clause: "16.13", "perform once the list was read"), "clause 16.13: perform never finished")
    #expect(h.model.runningTask == nil, "clause 16.13: expected runningTask nil once the list has been read, got \(describe(h.model.runningTask as Any))")
    #expect(h.model.alert == nil, "clause 16.13: expected no alert after Stop, got \(describe(h.model.alert as Any))")
    #expect(clear.stoppedRuns == [0], "clause 16.13: expected todo not to have been stopped, the runs that stopped: \(clear.stoppedRuns)")
}

// clear-clause: viewer-window#16.13
@Test("viewer-window#16.13: the task still shows Running… while the refresh after its action runs and while the list is read, and not once the list has been read")
func runningUntilListRead() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.hold("todo")
    let evidence = TaskSample.reader(TaskSample.actionList)
    let h = await running(clear, evidence: evidence)
    let reads = evidence.taskReadings
    let task = h.model.perform(approve, of: gate, note: nil)
    _ = await waitUntil(clause: "16.13", "the refresh after the action began; runs \(clear.arguments)") { clear.runCount >= 2 }
    #expect(h.model.runningTask == gate.id, "clause 16.13: expected the task to show Running… while todo runs after its action, got \(describe(h.model.runningTask as Any))")
    evidence.holdTasks()
    clear.releaseAll()
    await h.waitTaskReadings(reads + 1, clause: "16.13")
    await quiet()
    #expect(h.model.runningTask == gate.id, "clause 16.13: expected the task to show Running… while the list is being read, got \(describe(h.model.runningTask as Any))")
    let done = watch(task)
    await quiet()
    #expect(!done.value, "clause 16.13: expected perform not to finish before the list has been read")
    evidence.releaseTasks()
    #expect(await finishes(task, clause: "16.13", "perform once the list was read"), "clause 16.13: perform never finished")
    #expect(h.model.runningTask == nil, "clause 16.13: expected runningTask nil once the list has been read, got \(describe(h.model.runningTask as Any))")
}

// clear-clause: viewer-window#16.13
@Test("viewer-window#16.13: example: with the first action running and a second waiting in /tmp/P, opening /tmp/Q stops the run, drops what waits, shows no alert and refreshes nothing, not todo either")
func openingAnotherFolderStopsQueue() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.hold("approve")
    let h = await running(clear)
    let first = h.model.perform(approve, of: gate, note: nil)
    _ = await waitUntil(clause: "16.13", "the first run began") { clear.runCount >= 1 }
    let second = h.model.perform(pass, of: check, note: "ok")
    _ = await waitUntil(clause: "16.13", "the second task waits; waitingTasks is \(h.model.waitingTasks)") { h.model.waitingTasks == [check.id] }
    await h.openFolder(url("/tmp/Q"), files: TaskSample.files)
    _ = await waitUntil(clause: "16.13", "the run was stopped; stopped runs \(clear.stoppedRuns)") { clear.stoppedRuns == [0] }
    #expect(await finishes(first, clause: "16.13", "the first perform after /tmp/Q was opened"), "clause 16.13: the first perform never finished")
    #expect(await finishes(second, clause: "16.13", "the second perform after /tmp/Q was opened"), "clause 16.13: the second perform never finished")
    await quiet(300)
    #expect(h.model.runningTask == nil, "clause 16.13: expected runningTask nil, got \(describe(h.model.runningTask as Any))")
    #expect(h.model.waitingTasks.isEmpty, "clause 16.13: expected waitingTasks empty, got \(h.model.waitingTasks)")
    #expect(h.model.alert == nil, "clause 16.13: expected no alert, got \(describe(h.model.alert as Any))")
    let inP = clear.runs.filter { $0.folder == "/tmp/P" }.map(\.arguments)
    #expect(inP == [TaskSample.approveArguments], "clause 16.13: expected nothing more to run in /tmp/P, not todo either, got \(inP)")
    #expect(clear.activeCount == 0, "clause 16.13: expected no run under way, got \(clear.activeCount)")
    #expect(!h.model.isRefreshingTasks || h.model.runningTask == nil, "clause 16.13: expected no refresh of the old project to show")
}

// clear-clause: viewer-window#16.13
@Test("viewer-window#16.13: waitingTasks holds a task once for each of its actions that waits")
func waitingOncePerAction() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.hold("handcheck")
    let h = await running(clear)
    let one = h.model.perform(pass, of: check, note: "one")
    _ = await waitUntil(clause: "16.13", "the first run began") { clear.runCount >= 1 }
    #expect(h.model.runningTask == check.id && h.model.waitingTasks.isEmpty, "clause 16.13: expected the task running and nothing waiting, got \(describe(h.model.runningTask as Any)), \(h.model.waitingTasks)")
    let two = h.model.perform(fail, of: check, note: "two")
    _ = await waitUntil(clause: "16.13", "one action waits; waitingTasks is \(h.model.waitingTasks)") { h.model.waitingTasks.count >= 1 }
    #expect(h.model.waitingTasks == [check.id], "clause 16.13: expected the task once for one waiting action, got \(h.model.waitingTasks)")
    let three = h.model.perform(pass, of: check, note: "three")
    _ = await waitUntil(clause: "16.13", "two actions wait; waitingTasks is \(h.model.waitingTasks)") { h.model.waitingTasks.count >= 2 }
    await quiet()
    #expect(h.model.waitingTasks == [check.id, check.id], "clause 16.13: expected the task twice for two waiting actions, got \(h.model.waitingTasks)")
    // Another task's action waiting too: its id once, in the order asked.
    let four = h.model.perform(TaskSample.sign, of: TaskSample.signTask, note: nil)
    _ = await waitUntil(clause: "16.13", "three actions wait; waitingTasks is \(h.model.waitingTasks)") { h.model.waitingTasks.count >= 3 }
    #expect(h.model.waitingTasks == [check.id, check.id, TaskSample.signTask.id], "clause 16.13: expected [check, check, sign] in the order asked, got \(h.model.waitingTasks)")
    clear.releaseAll()
    for (n, task) in [one, two, three, four].enumerated() { _ = await finishes(task, clause: "16.13", "perform \(n + 1)") }
    #expect(h.model.waitingTasks.isEmpty && h.model.runningTask == nil, "clause 16.13: expected nothing waiting or running at the end, got \(h.model.waitingTasks), \(describe(h.model.runningTask as Any))")
    let notes = clear.arguments.filter { $0.first == "handcheck" }.compactMap(\.last)
    #expect(notes == ["one", "two", "three"], "clause 16.13: expected the three actions of the task to run in the order asked, got \(notes)")
}
