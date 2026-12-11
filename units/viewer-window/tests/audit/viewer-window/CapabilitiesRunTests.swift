import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract

// Requirement 16, clause 16.17 (CV-16): the Viewer asks the project's clear/bin/clear what it can do before each refresh's and each
// action's run, and runs only what it lists. The clear runner is `FakeClear`: it runs no program. `everyArguments` holds every run,
// `capabilities` included; `arguments` holds the others (see FakeClear).

private let cap = ["capabilities"]
private let todo = ["todo"]
private let approve = TaskSample.approve
private let gate = TaskSample.gateTask
private let pass = TaskSample.pass
private let check = TaskSample.checkTask
private let lackHelp = "This project's clear/bin/clear has no todo, so CLEARView can't bring this list up to date"
private let nothingText = "This project's clear/bin/clear doesn't say what it can do, so CLEARView runs it as before."

@MainActor
private func quiet(_ milliseconds: Int = 150) async { try? await Task.sleep(for: .milliseconds(milliseconds)) }

/// An allowed project with the Tasks section chosen, its list (not out of date) read, and nothing run.
@MainActor
private func project(_ clear: FakeClear, evidence: FakeEvidence? = nil, outOfDate: Bool = false) async -> FullHarness {
    let h = await FullHarness.tasksProject(evidence: evidence ?? TaskSample.reader(TaskSample.list(TaskSample.actionList.tasks, outOfDate: outOfDate)), clear: clear)
    await h.chooseTasks(clause: "16.17")
    return h
}

@MainActor
private func waitEvery(_ clear: FakeClear, _ count: Int) async {
    _ = await waitUntil(clause: "16.17", "\(count) run(s) began; every run \(clear.everyArguments)") { clear.everyRun.count >= count }
}

// MARK: clearCovers

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: example: clearCovers is true for todo and [todo] and for worktree auditor and [worktree, auditor, a], false for worktree auditor and [worktree, builder], todo and [todos], todo and [], and an empty subcommand and [todo]")
func coversExamples() {
    let cases: [(String, [String], Bool)] = [
        ("todo", ["todo"], true), ("worktree auditor", ["worktree", "auditor", "a"], true),
        ("worktree auditor", ["worktree", "builder"], false), ("todo", ["todos"], false), ("todo", [], false), ("", ["todo"], false),
    ]
    for (subcommand, arguments, expected) in cases {
        let actual = ViewerWindowUnit.clearCovers(subcommand, arguments: arguments)
        #expect(actual == expected, "clause 16.17: clearCovers(\(describe(subcommand)), \(arguments)): expected \(expected), got \(actual)")
    }
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: property: a subcommand covers the arguments when its words, split at spaces, are their first words, each the same")
func coversProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 16170)
    let words = ["todo", "worktree", "auditor", "a", "approve", "handcheck", "a#1.1", "--result", "é", "Todo", "TODO"]
    for round in 0..<300 {
        let arguments = (0..<Int.random(in: 0...5, using: &rng)).map { _ in words.randomElement(using: &rng)! }
        var sub = (0..<Int.random(in: 0...4, using: &rng)).map { _ in words.randomElement(using: &rng)! }
        if Bool.random(using: &rng), !arguments.isEmpty { sub = Array(arguments.prefix(Int.random(in: 0...arguments.count, using: &rng))) }
        let subcommand = sub.joined(separator: " ")
        let expected = !sub.isEmpty && sub.count <= arguments.count && Array(arguments.prefix(sub.count)) == sub
        let actual = ViewerWindowUnit.clearCovers(subcommand, arguments: arguments)
        #expect(actual == expected, "clause 16.17: round \(round): clearCovers(\(describe(subcommand)), \(arguments)): expected \(expected), got \(actual) \(seedNote(rng))")
    }
}

// MARK: notes

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: example: tasksLackNote of todo is No todo, quiet, with the help tag; clearCapabilitiesNote of listsNothing is the sentence, quiet; of lists and of nil is nil; of unreadable it is the same sentence with the reason as its help")
func notesExamples() {
    let lack = ViewerWindowUnit.tasksLackNote("todo")
    #expect(lack == ViewerEvidenceLabel(text: "No todo", help: lackHelp, tone: .quiet), "clause 16.17: tasksLackNote(todo): expected No todo with the help tag and .quiet, got \(describe(lack))")
    let nothing = ViewerWindowUnit.clearCapabilitiesNote(.listsNothing)
    #expect(nothing?.text == nothingText && nothing?.tone == .quiet, "clause 16.17: listsNothing: expected the sentence and .quiet, got \(describe(nothing as Any))")
    #expect(nothing?.help == "clear/bin/clear capabilities didn't succeed, as in a command from before CLEAR 0.5", "clause 16.17: listsNothing: expected the help tag about CLEAR 0.5, got \(describe(nothing?.help as Any))")
    #expect(ViewerWindowUnit.clearCapabilitiesNote(.lists(["todo"])) == nil, "clause 16.17: lists: expected nil")
    #expect(ViewerWindowUnit.clearCapabilitiesNote(nil) == nil, "clause 16.17: nil: expected nil")
    let unreadable = ViewerWindowUnit.clearCapabilitiesNote(.unreadable("not JSON"))
    #expect(unreadable?.text == nothingText && unreadable?.tone == .quiet && unreadable?.help == "not JSON", "clause 16.17: unreadable: expected the sentence, .quiet and the reason as help, got \(describe(unreadable as Any))")
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: tasksLackNote names the subcommand it is given in its words and its help tag, and clearCapabilitiesNote gives each reason as its help tag")
func notesProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 16171)
    for round in 0..<100 {
        let word = ["todo", "approve", "worktree auditor", "é", "a b c"].randomElement(using: &rng)!
        let note = ViewerWindowUnit.tasksLackNote(word)
        #expect(note.text == "No \(word)" && note.help == "This project's clear/bin/clear has no \(word), so CLEARView can't bring this list up to date" && note.tone == .quiet,
                "clause 16.17: round \(round): tasksLackNote(\(describe(word))): expected No \(word) with its help tag, quiet, got \(describe(note)) \(seedNote(rng))")
        let reason = "reason \(EvidenceSample.randomWord(&rng))"
        let unreadable = ViewerWindowUnit.clearCapabilitiesNote(.unreadable(reason))
        #expect(unreadable?.help == reason && unreadable?.text == nothingText, "clause 16.17: round \(round): unreadable(\(reason)): expected the sentence with the reason as help, got \(describe(unreadable as Any)) \(seedNote(rng))")
    }
}

// MARK: Order of runs

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: example: with a command that lists todo and handcheck, refreshTasks runs capabilities, then todo, and then the list is read")
func refreshAsksFirst() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setCapabilities(["todo", "handcheck"])
    let h = await project(clear)
    h.allEvents.add("--")
    let reads = h.evidence.taskReadings
    #expect(await finishes(h.model.refreshTasks(), clause: "16.17", "refreshTasks()"), "clause 16.17: refreshTasks() never finished")
    #expect(clear.everyArguments == [cap, todo], "clause 16.17: expected the runs [capabilities], [todo], got \(clear.everyArguments)")
    let events = Array(h.allEvents.all.drop { $0 != "--" }.dropFirst())
    #expect(events == ["start: capabilities", "end: capabilities", "start: todo", "end: todo", "read"], "clause 16.17: expected capabilities, then todo, then the reading of the list, got \(events)")
    #expect(h.evidence.taskReadings == reads + 1, "clause 16.17: expected the list read once, got \(h.evidence.taskReadings - reads) readings")
    #expect(h.model.clearCapabilities == .lists(["todo", "handcheck"]), "clause 16.17: expected clearCapabilities lists [todo, handcheck], got \(describe(h.model.clearCapabilities as Any))")
    #expect(h.model.tasksLack == nil && h.model.alert == nil, "clause 16.17: expected no lack and no alert, got \(describe(h.model.tasksLack as Any)), \(describe(h.model.alert as Any))")
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: example: with a command that lists todo and handcheck, perform of a pass action with the note ok runs capabilities, the action with ok after it, then capabilities and todo for the refresh after it")
func performAsksFirst() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setCapabilities(["todo", "handcheck"])
    let h = await project(clear)
    #expect(await finishes(h.model.perform(pass, of: check, note: "ok"), clause: "16.17", "perform"), "clause 16.17: perform never finished")
    await waitEvery(clear, 4)
    await quiet()
    #expect(clear.everyArguments == [cap, TaskSample.passArguments + ["ok"], cap, todo], "clause 16.17: expected capabilities, the action with ok, capabilities and todo, got \(clear.everyArguments)")
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: the command is asked before each run, not once: a command that lists todo for one refresh and not for the next gives a lack the second time, and clears it when it lists todo again")
func askedBeforeEachRun() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setCapabilities(["todo"])
    let h = await project(clear)
    #expect(await finishes(h.model.refreshTasks(), clause: "16.17", "the first refresh"), "clause 16.17: the first refresh never finished")
    #expect(h.model.tasksLack == nil, "clause 16.17: expected no lack after a command that lists todo, got \(describe(h.model.tasksLack as Any))")
    clear.setCapabilities(["handcheck"])
    #expect(await finishes(h.model.refreshTasks(), clause: "16.17", "the second refresh"), "clause 16.17: the second refresh never finished")
    #expect(h.model.tasksLack == "todo", "clause 16.17: a branch checked out since has no todo: expected tasksLack todo, got \(describe(h.model.tasksLack as Any))")
    clear.setCapabilities(["todo"])
    #expect(await finishes(h.model.refreshTasks(), clause: "16.17", "the third refresh"), "clause 16.17: the third refresh never finished")
    #expect(h.model.tasksLack == nil, "clause 16.17: a refresh that finds todo ends the lack: expected nil, got \(describe(h.model.tasksLack as Any))")
    #expect(clear.everyArguments == [cap, todo, cap, cap, todo], "clause 16.17: expected capabilities before each refresh and todo run unless lacking, got \(clear.everyArguments)")
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: the capabilities run is part of the run, in its turn: while a refresh's capabilities run waits, an action waits and runs nothing, and the runs go one at a time in the order capabilities, todo, capabilities, action")
func capabilitiesInItsTurn() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setCapabilities(["todo", "approve"])
    clear.holdCapabilities()
    let h = await project(clear)
    let refresh = h.model.refreshTasks()
    await waitEvery(clear, 1)
    let action = h.model.perform(approve, of: gate, note: nil)
    _ = await waitUntil(clause: "16.17", "the action waits; waitingTasks is \(h.model.waitingTasks)") { h.model.waitingTasks == [gate.id] }
    await quiet()
    #expect(clear.everyArguments == [cap], "clause 16.17: while the first capabilities run is held, expected no other run, got \(clear.everyArguments)")
    #expect(h.model.isRefreshingTasks, "clause 16.17: expected isRefreshingTasks true while the capabilities run of the refresh waits, got false")
    clear.releaseAll()
    #expect(await finishes(refresh, clause: "16.17", "the refresh"), "clause 16.17: the refresh never finished")
    #expect(await finishes(action, clause: "16.17", "the action"), "clause 16.17: the action never finished")
    await quiet(300)
    let runs = clear.everyArguments
    #expect(Array(runs.prefix(4)) == [cap, todo, cap, TaskSample.approveArguments], "clause 16.17: expected capabilities, todo, capabilities, the action first, got \(runs)")
    #expect(clear.maxActive == 1, "clause 16.17: expected one clear at a time, capabilities included, got \(clear.maxActive) at once")
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: the model uses what the reader makes of the capabilities run: a list from the reader that covers todo runs it, one that doesn't doesn't, whatever the runner printed")
func usesTheReadersAnswer() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setCapabilities(["handcheck"])
    let evidence = TaskSample.reader()
    evidence.setCapabilities(.lists(["todo"]))
    let h = await project(clear, evidence: evidence)
    #expect(await finishes(h.model.refreshTasks(), clause: "16.17", "refreshTasks()"), "clause 16.17: refreshTasks() never finished")
    #expect(clear.everyArguments == [cap, todo], "clause 16.17: the reader said todo is listed: expected [capabilities], [todo], got \(clear.everyArguments)")
    let reading = evidence.capabilityReadings.last
    #expect(reading?.status == 0 && (reading?.output.contains("\"handcheck\"") ?? false), "clause 16.17: expected the reader given the run's status 0 and its output, got \(describe(reading as Any))")
    evidence.setCapabilities(.lists(["handcheck"]))
    #expect(await finishes(h.model.refreshTasks(), clause: "16.17", "refreshTasks() again"), "clause 16.17: refreshTasks() never finished")
    #expect(clear.everyArguments == [cap, todo, cap], "clause 16.17: the reader said todo isn't listed: expected only capabilities more, got \(clear.everyArguments)")
}

// MARK: Lack

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: example: with a command that lists only handcheck, refreshTasks runs only capabilities, shows no alert, gives tasksLack todo, and the list stays as it was read")
func refreshLacks() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setCapabilities(["handcheck"])
    let h = await project(clear)
    let before = h.model.tasks
    let reads = h.evidence.taskReadings
    #expect(await finishes(h.model.refreshTasks(), clause: "16.17", "refreshTasks()"), "clause 16.17: refreshTasks() never finished")
    await quiet()
    #expect(clear.everyArguments == [cap], "clause 16.17: expected only capabilities to run, got \(clear.everyArguments)")
    #expect(h.model.alert == nil, "clause 16.17: expected no alert, got \(describe(h.model.alert as Any))")
    #expect(h.model.tasksLack == "todo", "clause 16.17: expected tasksLack todo, got \(describe(h.model.tasksLack as Any))")
    #expect(h.model.tasks == before, "clause 16.17: expected the list as it was read, got \(describe(h.model.tasks))")
    #expect(h.evidence.taskReadings == reads, "clause 16.17: expected no new reading of the list, got \(h.evidence.taskReadings - reads) more")
    #expect(!h.model.isRefreshingTasks, "clause 16.17: expected no refresh under way, got isRefreshingTasks true")
    #expect(h.model.clearCapabilities == .lists(["handcheck"]), "clause 16.17: expected clearCapabilities lists [handcheck], got \(describe(h.model.clearCapabilities as Any))")
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: a refresh that lacked todo counts as one that ended with an alert for 16.16: becoming key with an out of date list runs nothing more")
func lackCountsAsAlert() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setCapabilities(["handcheck"])
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(TaskSample.list(TaskSample.sampleList.tasks, outOfDate: true)), clear: clear)
    h.model.sidebarMode = .tasks
    await waitEvery(clear, 1)
    await quiet()
    #expect(h.model.tasksLack == "todo", "clause 16.17: instrument fault: expected the automatic refresh to find the lack, got \(describe(h.model.tasksLack as Any))")
    #expect(await finishes(h.model.windowDidBecomeKey(), clause: "16.17", "windowDidBecomeKey()"), "clause 16.17: windowDidBecomeKey() never finished")
    await quiet(300)
    #expect(clear.everyArguments == [cap], "clause 16.17: expected no second refresh after one that ended with the lack, got \(clear.everyArguments)")
    #expect(h.model.alert == nil, "clause 16.17: expected no alert, got \(describe(h.model.alert as Any))")
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: the lack stays until a refresh finds todo or another folder opens; opening another folder ends it")
func lackEndsWithAnotherFolder() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setCapabilities(["handcheck"])
    let h = await project(clear)
    #expect(await finishes(h.model.refreshTasks(), clause: "16.17", "refreshTasks()"), "clause 16.17: refreshTasks() never finished")
    #expect(h.model.tasksLack == "todo", "clause 16.17: instrument fault: expected the lack, got \(describe(h.model.tasksLack as Any))")
    await quiet()
    #expect(h.model.tasksLack == "todo", "clause 16.17: expected the lack to stay while nothing changes, got \(describe(h.model.tasksLack as Any))")
    await h.openFolder(url("/tmp/Q"), files: TaskSample.files)
    #expect(h.model.tasksLack == nil, "clause 16.17: another folder opened: expected the lack gone, got \(describe(h.model.tasksLack as Any))")
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: opening another folder drops what the command listed: clearCapabilities is nil and clearCapabilitiesNote gives no note, after a command that listed nothing or something that can't be read")
func capabilitiesEndWithAnotherFolder() async {
    let answers: [(String, EvidenceCapabilities, Bool)] = [
        ("status not 0", .listsNothing, true),
        ("unreadable", .unreadable("not JSON"), true),
        ("a list", .lists(["todo"]), false),
    ]
    for (what, answer, hasNote) in answers {
        let clear = FakeClear(allowing: ["/tmp/P"])
        let evidence = TaskSample.reader()
        evidence.setCapabilities(answer)
        let h = await project(clear, evidence: evidence)
        #expect(await finishes(h.model.refreshTasks(), clause: "16.17", "refreshTasks()"), "clause 16.17: \(what): refreshTasks() never finished")
        #expect(h.model.clearCapabilities == answer, "clause 16.17: \(what): instrument fault: expected clearCapabilities \(answer), got \(describe(h.model.clearCapabilities as Any))")
        #expect((ViewerWindowUnit.clearCapabilitiesNote(h.model.clearCapabilities) != nil) == hasNote, "clause 16.17: \(what): instrument fault: expected the note \(hasNote ? "shown" : "absent") before another folder opens, got \(describe(ViewerWindowUnit.clearCapabilitiesNote(h.model.clearCapabilities) as Any))")
        await h.openFolder(url("/tmp/Q"), files: TaskSample.files)
        #expect(h.model.clearCapabilities == nil, "clause 16.17: \(what): another folder opened: expected clearCapabilities nil, got \(describe(h.model.clearCapabilities as Any))")
        let note = ViewerWindowUnit.clearCapabilitiesNote(h.model.clearCapabilities)
        #expect(note == nil, "clause 16.17: \(what): another folder opened: expected no note, got \(describe(note as Any))")
    }
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: example: with a command that lists only handcheck, perform of an approve action runs only capabilities and gives the alert Couldn't carry out the task naming approve, and no refresh follows")
func actionLacks() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setCapabilities(["handcheck"])
    let h = await project(clear)
    let reads = h.evidence.taskReadings
    #expect(await finishes(h.model.perform(approve, of: gate, note: nil), clause: "16.17", "perform"), "clause 16.17: perform never finished")
    await quiet(300)
    #expect(clear.everyArguments == [cap], "clause 16.17: expected only capabilities to run, no action and no refresh, got \(clear.everyArguments)")
    #expect(h.model.alert?.title == "Couldn't carry out the task", "clause 16.17: expected the alert titled Couldn't carry out the task, got \(describe(h.model.alert as Any))")
    #expect(h.model.alert?.text == "This project's clear/bin/clear has no approve, so CLEARView can't carry out this task.", "clause 16.17: expected the text naming approve, got \(describe(h.model.alert as Any))")
    #expect(h.evidence.taskReadings == reads, "clause 16.17: expected no refresh after it, so no new reading, got \(h.evidence.taskReadings - reads) more")
    #expect(h.model.runningTask == nil && h.model.waitingTasks.isEmpty, "clause 16.17: expected nothing running or waiting afterwards")
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: the alert of a lacking action names the subcommand's first words, and the whole arguments are covered by a listed subcommand of several words")
func actionSubcommandWords() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    let h = await project(clear)
    let action = EvidenceTaskAction(kind: .run, arguments: ["worktree", "auditor", "a"], note: nil)
    let task = TaskSample.task("w", .agent, .report, what: "Open a worktree", actions: [action])
    clear.setCapabilities(["worktree builder"])
    #expect(await finishes(h.model.perform(action, of: task, note: nil), clause: "16.17", "perform"), "clause 16.17: perform never finished")
    #expect(h.model.alert?.text == "This project's clear/bin/clear has no worktree, so CLEARView can't carry out this task.", "clause 16.17: expected the text naming the arguments' first word, got \(describe(h.model.alert as Any))")
    #expect(clear.everyArguments == [cap], "clause 16.17: expected only capabilities to run, got \(clear.everyArguments)")
    h.model.alert = nil
    clear.setCapabilities(["worktree auditor"])
    #expect(await finishes(h.model.perform(action, of: task, note: nil), clause: "16.17", "perform again"), "clause 16.17: perform never finished")
    await quiet(300)
    #expect(clear.everyArguments.dropFirst().first == cap && clear.everyArguments.dropFirst(2).first == ["worktree", "auditor", "a"], "clause 16.17: a listed subcommand of two words covers the arguments: expected the action to run, got \(clear.everyArguments)")
    #expect(h.model.alert == nil, "clause 16.17: expected no alert, got \(describe(h.model.alert as Any))")
}

// MARK: Lists nothing

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: example: with a runner whose capabilities exits with 2, refreshTasks runs capabilities then todo, and clearCapabilities is listsNothing")
func listsNothingRunsAsBefore() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setNoCapabilities()
    let h = await project(clear)
    #expect(h.model.clearCapabilities == nil, "clause 16.17: before any capabilities run since the folder opened: expected nil, got \(describe(h.model.clearCapabilities as Any))")
    #expect(await finishes(h.model.refreshTasks(), clause: "16.17", "refreshTasks()"), "clause 16.17: refreshTasks() never finished")
    #expect(clear.everyArguments == [cap, todo], "clause 16.17: expected capabilities, then todo, got \(clear.everyArguments)")
    #expect(h.model.clearCapabilities == .listsNothing, "clause 16.17: expected clearCapabilities listsNothing, got \(describe(h.model.clearCapabilities as Any))")
    #expect(h.model.tasksLack == nil && h.model.alert == nil, "clause 16.17: expected no lack and no alert, got \(describe(h.model.tasksLack as Any)), \(describe(h.model.alert as Any))")
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: a command whose capabilities can't be read, or that lists nothing, has its refreshes and actions run as before, and the reader's reason is kept")
func unreadableRunsAsBefore() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    let evidence = TaskSample.reader()
    evidence.setCapabilities(.unreadable("not JSON"))
    let h = await project(clear, evidence: evidence)
    #expect(await finishes(h.model.refreshTasks(), clause: "16.17", "refreshTasks()"), "clause 16.17: refreshTasks() never finished")
    #expect(clear.everyArguments == [cap, todo], "clause 16.17: unreadable: expected capabilities, then todo, got \(clear.everyArguments)")
    #expect(h.model.clearCapabilities == .unreadable("not JSON"), "clause 16.17: expected clearCapabilities unreadable(not JSON), got \(describe(h.model.clearCapabilities as Any))")
    #expect(await finishes(h.model.perform(approve, of: gate, note: nil), clause: "16.17", "perform"), "clause 16.17: perform never finished")
    await waitEvery(clear, 6)
    await quiet()
    #expect(clear.everyArguments.dropFirst(2).prefix(2) == [cap, TaskSample.approveArguments][...], "clause 16.17: unreadable: expected the action to run after capabilities, got \(clear.everyArguments)")
    #expect(h.model.alert == nil, "clause 16.17: expected no alert, got \(describe(h.model.alert as Any))")
}

// MARK: Must not

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: Must not: capabilities runs only just before a refresh's or an action's run: choosing Tasks, opening a folder, becoming key with a list not out of date and copying a command run nothing")
func noCapabilitiesOutsideRuns() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setCapabilities(["todo"])
    let h = await project(clear)
    await h.model.windowDidBecomeKey().value
    h.model.sidebarMode = .evidence
    h.model.sidebarMode = .tasks
    await quiet(300)
    #expect(clear.everyArguments.isEmpty, "clause 16.17: expected no run at all outside a refresh or an action, got \(clear.everyArguments)")
    #expect(h.model.clearCapabilities == nil, "clause 16.17: expected clearCapabilities nil while nothing ran, got \(describe(h.model.clearCapabilities as Any))")
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: Must not: capabilities runs in a folder that isn't allowed or holds no git repository, for a refresh or an action")
func noCapabilitiesWhenNotAllowedOrNoRepository() async {
    let clear = FakeClear()
    let h = await project(clear)
    await h.model.refreshTasks().value
    await h.model.perform(approve, of: gate, note: nil).value
    await quiet(300)
    #expect(clear.everyArguments.isEmpty, "clause 16.17: a folder that isn't allowed: expected no run, capabilities included, got \(clear.everyArguments)")
    let allowed = FakeClear(allowing: ["/tmp/P"])
    let evidence = TaskSample.reader()
    let g = await project(allowed, evidence: evidence)
    evidence.setHoldsRepository(false)
    await g.model.windowDidBecomeKey().value
    await g.model.refreshTasks().value
    await g.model.perform(approve, of: gate, note: nil).value
    await quiet(300)
    #expect(allowed.everyArguments.isEmpty, "clause 16.17: a folder with no git repository: expected no run, capabilities included, got \(allowed.everyArguments)")
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: Must not: arguments that no listed subcommand covers run, over generated lists and refreshes, and arguments that one covers do run")
func uncoveredNeverRun() async {
    var rng = SplitMix64.fromEnvironment(offset: 16172)
    let clear = FakeClear(allowing: ["/tmp/P"])
    let evidence = TaskSample.reader()
    let h = await project(clear, evidence: evidence)
    let pool = ["todo", "handcheck", "approve", "sign", "report", "worktree auditor", "todo list", "todos", "Todo"]
    var expectedRuns: [[String]] = []
    for round in 0..<100 {
        let listed = (0..<Int.random(in: 1...4, using: &rng)).map { _ in pool.randomElement(using: &rng)! }
        evidence.setCapabilities(.lists(listed))
        #expect(await finishes(h.model.refreshTasks(), clause: "16.17", "round \(round)"), "clause 16.17: round \(round): refreshTasks() never finished")
        expectedRuns.append(cap)
        let covered = listed.contains { ViewerWindowUnit.clearCovers($0, arguments: todo) }
        if covered { expectedRuns.append(todo) }
        #expect(h.model.tasksLack == (covered ? nil : "todo"), "clause 16.17: round \(round): listing \(listed): expected tasksLack \(covered ? "nil" : "todo"), got \(describe(h.model.tasksLack as Any)) \(seedNote(rng))")
        #expect(h.model.alert == nil, "clause 16.17: round \(round): listing \(listed): expected no alert, got \(describe(h.model.alert as Any)) \(seedNote(rng))")
    }
    #expect(clear.everyArguments == expectedRuns, "clause 16.17: expected capabilities before each refresh and todo only when a listed subcommand covers it, got \(clear.everyArguments.count) runs against \(expectedRuns.count) expected \(seedNote(rng))")
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: fuzz: a reader that answers anything about capabilities (lists of odd subcommands, nothing, unreadable) never stops a refresh from finishing or leaves it under way")
func fuzzReaderAnswers() async {
    var rng = SplitMix64.fromEnvironment(offset: 16173)
    let clear = FakeClear(allowing: ["/tmp/P"])
    let evidence = TaskSample.reader()
    let h = await project(clear, evidence: evidence)
    let odd = ["", " ", "todo ", " todo", "to do", "é", "🙂", "todo\n", "-todo", String(repeating: "x", count: 3000), "todo todo"]
    for round in 0..<100 {
        let answer: EvidenceCapabilities
        switch Int.random(in: 0...2, using: &rng) {
        case 0: answer = .lists((0..<Int.random(in: 0...5, using: &rng)).map { _ in odd.randomElement(using: &rng)! })
        case 1: answer = .listsNothing
        default: answer = .unreadable(odd.randomElement(using: &rng)!)
        }
        evidence.setCapabilities(answer)
        #expect(await finishes(h.model.refreshTasks(), clause: "16.17", "round \(round)"), "clause 16.17: round \(round): answer \(answer): refreshTasks() never finished \(seedNote(rng))")
        #expect(!h.model.isRefreshingTasks && h.model.runningTask == nil, "clause 16.17: round \(round): answer \(answer): expected nothing under way, got isRefreshingTasks \(h.model.isRefreshingTasks) \(seedNote(rng))")
        #expect(h.model.clearCapabilities == answer, "clause 16.17: round \(round): expected clearCapabilities \(answer), got \(describe(h.model.clearCapabilities as Any)) \(seedNote(rng))")
    }
}

// MARK: A command that lists no subcommand at all

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: example: a command whose capabilities print {\"format\": 1, \"subcommands\": []} lacks the one asked for: refreshTasks runs only capabilities and tasksLack is todo, no alert")
func emptyListRefresh() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setRun(status: 0, output: "{\"format\": 1, \"subcommands\": []}", forFirstArgument: "capabilities")
    let h = await project(clear)
    let before = h.model.tasks
    #expect(await finishes(h.model.refreshTasks(), clause: "16.17", "refreshTasks()"), "clause 16.17: refreshTasks() never finished")
    await quiet()
    #expect(clear.everyArguments == [cap], "clause 16.17: an empty list: expected only capabilities to run, got \(clear.everyArguments)")
    #expect(h.model.tasksLack == "todo", "clause 16.17: an empty list: expected tasksLack todo, got \(describe(h.model.tasksLack as Any))")
    #expect(h.model.alert == nil, "clause 16.17: an empty list: expected no alert, got \(describe(h.model.alert as Any))")
    #expect(h.model.tasks == before, "clause 16.17: an empty list: expected the list as it was read, got \(describe(h.model.tasks))")
    #expect(!h.model.isRefreshingTasks, "clause 16.17: an empty list: expected no refresh under way, got isRefreshingTasks true")
    #expect(h.model.clearCapabilities == .lists([]), "clause 16.17: an empty list: expected clearCapabilities lists [], got \(describe(h.model.clearCapabilities as Any))")
    #expect(ViewerWindowUnit.clearCapabilitiesNote(h.model.clearCapabilities) == nil, "clause 16.17: an empty list is a list: expected no note about a command that doesn't say what it can do, got \(describe(ViewerWindowUnit.clearCapabilitiesNote(h.model.clearCapabilities) as Any))")
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: an empty list from the reader lacks the arguments' first word for an action too: the alert names it, only capabilities runs, and no refresh follows")
func emptyListAction() async {
    let evidence = TaskSample.reader()
    evidence.setCapabilities(.lists([]))
    let clear = FakeClear(allowing: ["/tmp/P"])
    let h = await project(clear, evidence: evidence)
    let reads = h.evidence.taskReadings
    #expect(await finishes(h.model.perform(approve, of: gate, note: nil), clause: "16.17", "perform"), "clause 16.17: perform never finished")
    await quiet(300)
    #expect(clear.everyArguments == [cap], "clause 16.17: an empty list: expected only capabilities to run, got \(clear.everyArguments)")
    #expect(h.model.alert?.title == "Couldn't carry out the task" && h.model.alert?.text == "This project's clear/bin/clear has no approve, so CLEARView can't carry out this task.",
            "clause 16.17: an empty list: expected the alert naming approve, got \(describe(h.model.alert as Any))")
    #expect(h.evidence.taskReadings == reads, "clause 16.17: an empty list: expected no refresh after it, got \(h.evidence.taskReadings - reads) more readings")
    #expect(h.model.runningTask == nil && h.model.waitingTasks.isEmpty, "clause 16.17: an empty list: expected nothing running or waiting afterwards")
}

// MARK: A capabilities run that doesn't run

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: example: with a runner whose capabilities and todo throw noClearCommand, refreshTasks runs capabilities, then todo, and the alert Couldn't refresh the Tasks list says the project has no clear/bin/clear")
func refreshNoClearCommand() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setError(.noClearCommand, forFirstArgument: "capabilities")
    clear.setError(.noClearCommand, forFirstArgument: "todo")
    let h = await project(clear)
    #expect(await finishes(h.model.refreshTasks(), clause: "16.17", "refreshTasks()"), "clause 16.17: refreshTasks() never finished")
    #expect(clear.everyArguments == [cap, todo], "clause 16.17: expected capabilities, then todo, got \(clear.everyArguments)")
    #expect(h.model.alert?.title == "Couldn't refresh the Tasks list", "clause 16.17: expected the alert titled \"Couldn't refresh the Tasks list\", got \(describe(h.model.alert as Any))")
    #expect(h.model.alert?.text.contains("clear/bin/clear") == true, "clause 16.17: expected the text to say that the project has no clear/bin/clear, got \(describe(h.model.alert?.text as Any))")
    #expect(h.model.tasksLack == nil, "clause 16.17: a capabilities run that didn't run lacks nothing: expected tasksLack nil, got \(describe(h.model.tasksLack as Any))")
    #expect(!h.model.isRefreshingTasks, "clause 16.17: expected no refresh under way, got isRefreshingTasks true")
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: a capabilities run that can't be started leaves the alert to say why: capabilities and todo both throw couldNotRun, and the alert holds the reason")
func refreshCouldNotRun() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setError(.couldNotRun("Exec format error"), forFirstArgument: "capabilities")
    clear.setError(.couldNotRun("Exec format error"), forFirstArgument: "todo")
    let h = await project(clear)
    #expect(await finishes(h.model.refreshTasks(), clause: "16.17", "refreshTasks()"), "clause 16.17: refreshTasks() never finished")
    #expect(clear.everyArguments == [cap, todo], "clause 16.17: expected capabilities, then todo, got \(clear.everyArguments)")
    #expect(h.model.alert?.title == "Couldn't refresh the Tasks list" && h.model.alert?.text.contains("Exec format error") == true,
            "clause 16.17: expected the alert titled \"Couldn't refresh the Tasks list\" with the reason, got \(describe(h.model.alert as Any))")
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: when the capabilities run doesn't run, the arguments run as they would without it: todo runs and the list is read, with no alert")
func refreshRunsAsWithout() async {
    let errors: [EvidenceError] = [.noClearCommand, .couldNotRun("Exec format error")]
    for error in errors {
        let clear = FakeClear(allowing: ["/tmp/P"])
        clear.setError(error, forFirstArgument: "capabilities")
        let h = await project(clear)
        let reads = h.evidence.taskReadings
        #expect(await finishes(h.model.refreshTasks(), clause: "16.17", "refreshTasks() after \(error)"), "clause 16.17: \(error): refreshTasks() never finished")
        #expect(clear.everyArguments == [cap, todo], "clause 16.17: \(error): expected capabilities, then todo, got \(clear.everyArguments)")
        #expect(h.evidence.taskReadings == reads + 1, "clause 16.17: \(error): expected the list read once, got \(h.evidence.taskReadings - reads) readings")
        #expect(h.model.alert == nil && h.model.tasksLack == nil, "clause 16.17: \(error): expected no alert and no lack, got \(describe(h.model.alert as Any)), \(describe(h.model.tasksLack as Any))")
    }
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: a capabilities run that doesn't run, for an action: the action runs as without it, and its own failure gives the alert Couldn't carry out the task")
func actionNoClearCommand() async {
    let errors: [EvidenceError] = [.noClearCommand, .couldNotRun("Exec format error")]
    for error in errors {
        let clear = FakeClear(allowing: ["/tmp/P"])
        clear.setError(error, forFirstArgument: "capabilities")
        clear.setError(error, forFirstArgument: "approve")
        let h = await project(clear)
        let reads = h.evidence.taskReadings
        #expect(await finishes(h.model.perform(approve, of: gate, note: nil), clause: "16.17", "perform after \(error)"), "clause 16.17: \(error): perform never finished")
        await quiet(300)
        #expect(clear.everyArguments == [cap, TaskSample.approveArguments], "clause 16.17: \(error): expected capabilities, then the action, and no refresh, got \(clear.everyArguments)")
        let expectedText = { (text: String) in error == .noClearCommand ? text.contains("clear/bin/clear") : text.contains("Exec format error") }
        #expect(h.model.alert?.title == "Couldn't carry out the task" && expectedText(h.model.alert?.text ?? ""), "clause 16.17: \(error): expected the alert titled \"Couldn't carry out the task\" saying why, got \(describe(h.model.alert as Any))")
        #expect(h.evidence.taskReadings == reads, "clause 16.17: \(error): expected no refresh after a run that failed, got \(h.evidence.taskReadings - reads) more readings")
    }
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setError(.noClearCommand, forFirstArgument: "capabilities")
    let h = await project(clear)
    #expect(await finishes(h.model.perform(approve, of: gate, note: nil), clause: "16.17", "perform"), "clause 16.17: perform never finished")
    await waitEvery(clear, 4)
    await quiet()
    #expect(clear.everyArguments == [cap, TaskSample.approveArguments, cap, todo], "clause 16.17: expected the action to run as without capabilities, then the refresh's runs, got \(clear.everyArguments)")
    #expect(h.model.alert == nil, "clause 16.17: expected no alert, got \(describe(h.model.alert as Any))")
}

// MARK: Held and stopped

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: example: with a held capabilities run after refreshTasks, isRefreshingTasks is true; setClearAllowed(false) then stops it, nothing more runs, and no alert shows")
func refreshHeldThenNotAllowed() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.holdCapabilities()
    let h = await project(clear)
    let reads = h.evidence.taskReadings
    let refresh = h.model.refreshTasks()
    await waitEvery(clear, 1)
    await quiet()
    #expect(clear.everyArguments == [cap], "clause 16.17: instrument fault: expected only the held capabilities run, got \(clear.everyArguments)")
    #expect(h.model.isRefreshingTasks, "clause 16.17: while the capabilities run is held: expected isRefreshingTasks true, got false")
    h.model.setClearAllowed(false)
    _ = await waitUntil(clause: "16.17", "the capabilities run was stopped; stopped capabilities runs \(clear.capabilitiesStopped)") { clear.capabilitiesStopped == [0] }
    #expect(await finishes(refresh, clause: "16.17", "the refresh after setClearAllowed(false)"), "clause 16.17: the refresh never finished")
    await quiet(300)
    #expect(clear.everyArguments == [cap], "clause 16.17: expected nothing more to run, todo not either, got \(clear.everyArguments)")
    #expect(clear.capabilitiesStopped == [0], "clause 16.17: expected the capabilities run stopped, got \(clear.capabilitiesStopped)")
    #expect(h.model.alert == nil, "clause 16.17: expected no alert, got \(describe(h.model.alert as Any))")
    #expect(!h.model.isRefreshingTasks, "clause 16.17: expected no refresh under way afterwards, got isRefreshingTasks true")
    #expect(h.evidence.taskReadings == reads, "clause 16.17: expected no reading of the list, got \(h.evidence.taskReadings - reads) more")
    #expect(h.model.tasksLack == nil, "clause 16.17: a stopped capabilities run lacks nothing: expected tasksLack nil, got \(describe(h.model.tasksLack as Any))")
    #expect(clear.activeCount == 0, "clause 16.17: expected no run under way, got \(clear.activeCount)")
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: example: with a held capabilities run after perform, runningTask is the task's id; stopRunningTask() then stops it, the action doesn't run, no refresh follows, and no alert shows")
func actionHeldThenStopped() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setCapabilities(["todo", "approve"])
    clear.holdCapabilities()
    let h = await project(clear)
    let reads = h.evidence.taskReadings
    let action = h.model.perform(approve, of: gate, note: nil)
    await waitEvery(clear, 1)
    await quiet()
    #expect(clear.everyArguments == [cap], "clause 16.17: instrument fault: expected only the held capabilities run, got \(clear.everyArguments)")
    #expect(h.model.runningTask == gate.id, "clause 16.17: while the capabilities run is held: expected runningTask \(gate.id), got \(describe(h.model.runningTask as Any))")
    h.model.stopRunningTask()
    _ = await waitUntil(clause: "16.17", "the capabilities run was stopped; stopped capabilities runs \(clear.capabilitiesStopped)") { clear.capabilitiesStopped == [0] }
    #expect(await finishes(action, clause: "16.17", "perform after stopRunningTask()"), "clause 16.17: perform never finished")
    await quiet(300)
    #expect(clear.everyArguments == [cap], "clause 16.17: expected the action not to run and no refresh to follow, got \(clear.everyArguments)")
    #expect(h.model.alert == nil, "clause 16.17: expected no alert, got \(describe(h.model.alert as Any))")
    #expect(h.model.runningTask == nil && h.model.waitingTasks.isEmpty, "clause 16.17: expected nothing running or waiting afterwards, got \(describe(h.model.runningTask as Any)), \(h.model.waitingTasks)")
    #expect(!h.model.isRefreshingTasks, "clause 16.17: expected no refresh under way, got isRefreshingTasks true")
    #expect(h.evidence.taskReadings == reads, "clause 16.17: expected no reading of the list, got \(h.evidence.taskReadings - reads) more")
    #expect(clear.activeCount == 0, "clause 16.17: expected no run under way, got \(clear.activeCount)")
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: an action whose capabilities run is held, with setClearAllowed(false): the run stops, the action and its refresh don't run, and no alert shows; an action that waits behind it is dropped")
func actionHeldThenNotAllowed() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.holdCapabilities()
    let h = await project(clear)
    let first = h.model.perform(approve, of: gate, note: nil)
    await waitEvery(clear, 1)
    let second = h.model.perform(pass, of: check, note: "ok")
    _ = await waitUntil(clause: "16.17", "the second action waits; waitingTasks is \(h.model.waitingTasks)") { h.model.waitingTasks == [check.id] }
    h.model.setClearAllowed(false)
    _ = await waitUntil(clause: "16.17", "the capabilities run was stopped; stopped capabilities runs \(clear.capabilitiesStopped)") { clear.capabilitiesStopped == [0] }
    #expect(await finishes(first, clause: "16.17", "the first perform"), "clause 16.17: the first perform never finished")
    #expect(await finishes(second, clause: "16.17", "the second perform"), "clause 16.17: the second perform never finished")
    await quiet(300)
    #expect(clear.everyArguments == [cap], "clause 16.17: expected nothing more to run, got \(clear.everyArguments)")
    #expect(h.model.alert == nil && h.model.runningTask == nil && h.model.waitingTasks.isEmpty && !h.model.isRefreshingTasks,
            "clause 16.17: expected no alert and nothing running, waiting or refreshing, got \(describe(h.model.alert as Any)), \(describe(h.model.runningTask as Any)), \(h.model.waitingTasks)")
}

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: a held capabilities run that is let go, not stopped, goes on: the arguments run after it")
func heldThenReleased() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setCapabilities(["todo"])
    clear.holdCapabilities()
    let h = await project(clear)
    let refresh = h.model.refreshTasks()
    await waitEvery(clear, 1)
    clear.releaseCapabilities(at: 0)
    #expect(await finishes(refresh, clause: "16.17", "the refresh after releaseCapabilities"), "clause 16.17: the refresh never finished")
    #expect(clear.everyArguments == [cap, todo], "clause 16.17: expected todo to run after the capabilities run was let go, got \(clear.everyArguments)")
    #expect(clear.capabilitiesStopped.isEmpty && h.model.alert == nil, "clause 16.17: expected nothing stopped and no alert, got \(clear.capabilitiesStopped), \(describe(h.model.alert as Any))")
}

// MARK: Property over the cases

// clear-clause: viewer-window#16.17
@Test("viewer-window#16.17: property: over generated answers of the capabilities run (it doesn't run, lists, lists nothing, an empty list) a refresh and an action run exactly what the clause says, and end with an alert only where it says")
func capabilitiesOutcomesProperty() async {
    enum Outcome: CaseIterable { case noCommand, cannotRun, coversBoth, coversRefreshOnly, coversActionOnly, empty, exit2 }
    var rng = SplitMix64.fromEnvironment(offset: 16174)
    let clear = FakeClear(allowing: ["/tmp/P"])
    let h = await project(clear)
    for round in 0..<40 {
        let outcome = Outcome.allCases.randomElement(using: &rng)!
        switch outcome {
        case .noCommand: clear.setError(.noClearCommand, forFirstArgument: "capabilities")
        case .cannotRun: clear.setError(.couldNotRun("Exec format error"), forFirstArgument: "capabilities")
        case .coversBoth: clear.setCapabilities(["todo", "approve"])
        case .coversRefreshOnly: clear.setCapabilities(["todo"])
        case .coversActionOnly: clear.setCapabilities(["approve"])
        case .empty: clear.setRun(status: 0, output: "{\"format\": 1, \"subcommands\": []}", forFirstArgument: "capabilities")
        case .exit2: clear.setNoCapabilities()
        }
        let refreshRuns: [[String]], actionRuns: [[String]]
        var actionAlert = false
        switch outcome {
        case .noCommand, .cannotRun, .coversBoth, .exit2:
            refreshRuns = [cap, todo]; actionRuns = [cap, TaskSample.approveArguments, cap, todo]
        case .coversRefreshOnly:
            refreshRuns = [cap, todo]; actionRuns = [cap]; actionAlert = true
        case .coversActionOnly:
            refreshRuns = [cap]; actionRuns = [cap, TaskSample.approveArguments, cap]
        case .empty:
            refreshRuns = [cap]; actionRuns = [cap]; actionAlert = true
        }
        h.model.alert = nil
        let start = clear.everyArguments.count
        #expect(await finishes(h.model.refreshTasks(), clause: "16.17", "round \(round) refresh"), "clause 16.17: round \(round): \(outcome): refreshTasks() never finished \(seedNote(rng))")
        var ran = Array(clear.everyArguments.dropFirst(start))
        #expect(ran == refreshRuns, "clause 16.17: round \(round): \(outcome): refresh: expected \(refreshRuns), got \(ran) \(seedNote(rng))")
        #expect(h.model.alert == nil, "clause 16.17: round \(round): \(outcome): refresh: expected no alert, got \(describe(h.model.alert as Any)) \(seedNote(rng))")
        #expect(!h.model.isRefreshingTasks, "clause 16.17: round \(round): \(outcome): expected no refresh under way afterwards \(seedNote(rng))")
        let mid = clear.everyArguments.count
        #expect(await finishes(h.model.perform(approve, of: gate, note: nil), clause: "16.17", "round \(round) action"), "clause 16.17: round \(round): \(outcome): perform never finished \(seedNote(rng))")
        await waitEvery(clear, mid + actionRuns.count)
        await quiet(60)
        ran = Array(clear.everyArguments.dropFirst(mid))
        #expect(ran == actionRuns, "clause 16.17: round \(round): \(outcome): action: expected \(actionRuns), got \(ran) \(seedNote(rng))")
        #expect((h.model.alert?.title == "Couldn't carry out the task") == actionAlert && (actionAlert || h.model.alert == nil),
                "clause 16.17: round \(round): \(outcome): action: expected \(actionAlert ? "the alert Couldn't carry out the task" : "no alert"), got \(describe(h.model.alert as Any)) \(seedNote(rng))")
        #expect(h.model.runningTask == nil && h.model.waitingTasks.isEmpty, "clause 16.17: round \(round): \(outcome): expected nothing running or waiting afterwards \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#16.17
// clear-needs: app
@Test("viewer-window#16.17: example: in the running app, in a clone of this project from before CLEAR 0.5, Refresh lists the tasks with a note under the line; in a project whose command lists no todo, Refresh shows No todo in grey and no alert",
      .disabled("NOT RUN: needs app: clone this project at a commit from before CLEAR 0.5 (main at 8326154), open the clone in CLEARView, choose Tasks, allow the project's clear/bin/clear when asked, and click Refresh: the list is brought up to date, and under the line above the list, in grey, shows \"This project's clear/bin/clear doesn't say what it can do, so CLEARView runs it as before.\" with, on hover, \"clear/bin/clear capabilities didn't succeed, as in a command from before CLEAR 0.5\"; then open a demo CLEAR project whose clear/bin/clear is a script that prints {\"format\": 1, \"subcommands\": [\"handcheck\"]} for capabilities, choose Tasks, allow it, and click Refresh: the line shows \"No todo\" in grey, hovering it shows \"This project's clear/bin/clear has no todo, so CLEARView can't bring this list up to date\", no alert shows, and the list stays as it was (the same when the script prints {\"format\": 1, \"subcommands\": []}); click Approve… on a task and confirm in the sheet: the alert \"Couldn't carry out the task\" says \"This project's clear/bin/clear has no approve, so CLEARView can't carry out this task.\" and the list isn't refreshed; open another folder: the note \"No todo\" is gone"))
func capabilitiesInApp() {}
