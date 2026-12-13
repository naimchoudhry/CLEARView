import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract

// Requirement 17, clause 17.1 (CV-18): the model of the window in front checks what the project's command offers, for the
// CLEAR Command window. The clear runner is `FakeClear`: it runs no program. `everyArguments` holds every run,
// `capabilities` included (see FakeClear).

private let cap = ["capabilities"]
private let noRules = ["README.md", "specs/a/requirements.md"]

@MainActor
private func quiet(_ milliseconds: Int = 150) async { try? await Task.sleep(for: .milliseconds(milliseconds)) }

/// An allowed CLEAR project (it lists `clear/rules.md`) with a repository, its command listing `status` and `todo`.
@MainActor
private func project(allowed: Bool = true, files: [String] = EvidenceSample.files, repository: Bool = true,
                     listing: [String]? = ["status", "todo"], evidence: FakeEvidence? = nil) async -> FullHarness {
    let clear = FakeClear(allowing: allowed ? ["/tmp/P"] : [])
    if let listing { clear.setCapabilities(listing) }
    let reader = evidence ?? EvidenceSample.reader()
    reader.setHoldsRepository(repository)
    return await FullHarness.evidenceProject(files: files, evidence: reader, clear: clear)
}

@MainActor
private func waitChecking(_ h: FullHarness, _ checking: Bool, _ what: String) async -> Bool {
    await waitUntil(clause: "17.1", "isCheckingClearCapabilities became \(checking) \(what); it is \(h.model.isCheckingClearCapabilities)") {
        h.model.isCheckingClearCapabilities == checking
    }
}

@MainActor
private func waitCapabilityRuns(_ h: FullHarness, _ count: Int) async -> Bool {
    await waitUntil(clause: "17.1", "\(count) capabilities run(s) began; every run \(h.clear.everyArguments)") { h.clear.capabilitiesCount >= count }
}

// clear-clause: viewer-window#17.1
@Test("viewer-window#17.1: example: an allowed CLEAR project with a repository: checkClearCapabilities runs capabilities once, keeps what it lists, and says a check runs meanwhile")
func checkRunsAndKeeps() async {
    let h = await project()
    h.clear.holdCapabilities()
    let task = h.model.checkClearCapabilities()
    #expect(await waitCapabilityRuns(h, 1), "clause 17.1: the runner never received capabilities")
    #expect(h.model.isCheckingClearCapabilities, "clause 17.1: expected isCheckingClearCapabilities true while the run runs, got false")
    h.clear.releaseAll()
    #expect(await finishes(task, clause: "17.1", "checkClearCapabilities()"), "clause 17.1: checkClearCapabilities() never finished")
    #expect(h.clear.everyArguments == [cap], "clause 17.1: expected the runner to receive [capabilities] once, got \(h.clear.everyArguments)")
    #expect(h.clear.everyRun.first?.folder == "/tmp/P", "clause 17.1: expected the run in /tmp/P, got \(describe(h.clear.everyRun.first as Any))")
    #expect(h.model.clearCapabilities == .lists(["status", "todo"]), "clause 17.1: expected clearCapabilities lists [status, todo], got \(describe(h.model.clearCapabilities as Any))")
    #expect(!h.model.isCheckingClearCapabilities, "clause 17.1: expected isCheckingClearCapabilities false after the run, got true")
    #expect(h.model.clearCapabilitiesFailure == nil, "clause 17.1: expected clearCapabilitiesFailure nil, got \(describe(h.model.clearCapabilitiesFailure as Any))")
}

// clear-clause: viewer-window#17.1
@Test("viewer-window#17.1: example: the same project not allowed: the runner receives nothing and no question is asked")
func notAllowedRunsNothing() async {
    let h = await project(allowed: false)
    let task = h.model.checkClearCapabilities()
    #expect(await finishes(task, clause: "17.1", "checkClearCapabilities() for a project that isn't allowed"), "clause 17.1: checkClearCapabilities() never finished")
    await quiet()
    #expect(h.clear.everyArguments.isEmpty, "clause 17.1: expected the runner to receive nothing, got \(h.clear.everyArguments)")
    #expect(h.model.clearPermissionQuestion == nil, "clause 17.1: expected clearPermissionQuestion nil, got \(describe(h.model.clearPermissionQuestion as Any))")
    #expect(h.clear.allowCalls.isEmpty, "clause 17.1: expected the allowed state not to be changed, got \(h.clear.allowCalls)")
    #expect(!h.model.isCheckingClearCapabilities, "clause 17.1: expected isCheckingClearCapabilities false, got true")
    #expect(h.model.clearCapabilities == nil && h.model.clearCapabilitiesFailure == nil, "clause 17.1: expected nothing kept, got \(describe(h.model.clearCapabilities as Any)), \(describe(h.model.clearCapabilitiesFailure as Any))")
}

// clear-clause: viewer-window#17.1
@Test("viewer-window#17.1: example: a runner that can't run the command (no clear/bin/clear, or it can't be started) leaves a failure and no capabilities; a later check that succeeds clears the failure")
func failureKeptUntilACheckRunsIt() async {
    for error in [EvidenceError.noClearCommand, .couldNotRun("it didn't start")] {
        let h = await project(listing: nil)
        h.clear.setError(error, forFirstArgument: "capabilities")
        #expect(await finishes(h.model.checkClearCapabilities(), clause: "17.1", "the check that fails with \(error)"), "clause 17.1: checkClearCapabilities() never finished")
        #expect(h.model.clearCapabilitiesFailure != nil, "clause 17.1: \(error): expected clearCapabilitiesFailure not nil, got nil")
        #expect(h.model.clearCapabilities == nil, "clause 17.1: \(error): expected clearCapabilities to stay nil, got \(describe(h.model.clearCapabilities as Any))")
        #expect(!h.model.isCheckingClearCapabilities, "clause 17.1: \(error): expected isCheckingClearCapabilities false, got true")
        await quiet()
        #expect(h.model.clearCapabilitiesFailure != nil, "clause 17.1: \(error): expected the failure to stay until a check runs the command, got nil")
                h.clear.setCapabilities(["status"])
        #expect(await finishes(h.model.checkClearCapabilities(), clause: "17.1", "the later check that succeeds"), "clause 17.1: the later checkClearCapabilities() never finished")
        #expect(h.model.clearCapabilitiesFailure == nil, "clause 17.1: \(error): expected clearCapabilitiesFailure nil after a run that succeeds, got \(describe(h.model.clearCapabilitiesFailure as Any))")
        #expect(h.model.clearCapabilities == .lists(["status"]), "clause 17.1: \(error): expected clearCapabilities lists [status], got \(describe(h.model.clearCapabilities as Any))")
    }
}

// clear-clause: viewer-window#17.1
@Test("viewer-window#17.1: the failure stays until a check runs the command, and goes when another folder opens")
func failureForgottenWhenAnotherFolderOpens() async {
    let h = await project(listing: nil)
    h.clear.setError(.noClearCommand, forFirstArgument: "capabilities")
    #expect(await finishes(h.model.checkClearCapabilities(), clause: "17.1", "the check that fails"), "clause 17.1: checkClearCapabilities() never finished")
    #expect(h.model.clearCapabilitiesFailure != nil, "clause 17.1: instrument fault: expected a failure kept, got nil")
    await h.openFolder(url("/tmp/Q"), files: EvidenceSample.files)
    #expect(h.model.clearCapabilitiesFailure == nil, "clause 17.1: expected clearCapabilitiesFailure nil once another folder opened, got \(describe(h.model.clearCapabilitiesFailure as Any))")
    #expect(!h.model.isCheckingClearCapabilities, "clause 17.1: expected isCheckingClearCapabilities false once another folder opened, got true")
}

// clear-clause: viewer-window#17.1
@Test("viewer-window#17.1: example: two calls before the first run ends run capabilities once; a call after it ended runs it again")
func oneCheckAtATime() async {
    let h = await project()
    h.clear.holdCapabilities()
    let first = h.model.checkClearCapabilities()
    #expect(await waitCapabilityRuns(h, 1), "clause 17.1: the runner never received capabilities")
    let second = h.model.checkClearCapabilities()
    await quiet(300)
    #expect(h.clear.capabilitiesCount == 1, "clause 17.1: expected capabilities run once while a check runs, got \(h.clear.capabilitiesCount) runs: \(h.clear.everyArguments)")
    h.clear.releaseAll()
    let firstDone = await finishes(first, clause: "17.1", "the first call")
    let secondDone = await finishes(second, clause: "17.1", "the second call")
    #expect(firstDone && secondDone, "clause 17.1: the calls never finished")
    #expect(h.clear.everyArguments == [cap], "clause 17.1: expected the runner to receive [capabilities] once, got \(h.clear.everyArguments)")
    #expect(await finishes(h.model.checkClearCapabilities(), clause: "17.1", "a call after the check ended"), "clause 17.1: a call after the check ended never finished")
    #expect(h.clear.everyArguments == [cap, cap], "clause 17.1: expected a call after the check ended to run capabilities again, got \(h.clear.everyArguments)")
}

// clear-clause: viewer-window#17.1
@Test("viewer-window#17.1: example: a folder without clear/rules.md: the runner receives nothing")
func notAClearProjectRunsNothing() async {
    let h = await project(files: noRules)
    #expect(await finishes(h.model.checkClearCapabilities(), clause: "17.1", "checkClearCapabilities() in a folder without clear/rules.md"), "clause 17.1: checkClearCapabilities() never finished")
    await quiet()
    #expect(h.clear.everyArguments.isEmpty, "clause 17.1: expected the runner to receive nothing, got \(h.clear.everyArguments)")
    #expect(h.model.clearCapabilities == nil && !h.model.isCheckingClearCapabilities, "clause 17.1: expected nothing kept and no check, got \(describe(h.model.clearCapabilities as Any)), \(h.model.isCheckingClearCapabilities)")
}

// clear-clause: viewer-window#17.1
@Test("viewer-window#17.1: a folder that holds no git repository: the runner receives nothing and no question is asked")
func noRepositoryRunsNothing() async {
    let h = await project(repository: false)
    #expect(await finishes(h.model.checkClearCapabilities(), clause: "17.1", "checkClearCapabilities() in a folder with no repository"), "clause 17.1: checkClearCapabilities() never finished")
    await quiet()
    #expect(h.clear.everyArguments.isEmpty, "clause 17.1: expected the runner to receive nothing, got \(h.clear.everyArguments)")
    #expect(h.model.clearPermissionQuestion == nil, "clause 17.1: expected clearPermissionQuestion nil, got \(describe(h.model.clearPermissionQuestion as Any))")
}

// clear-clause: viewer-window#17.1
@Test("viewer-window#17.1: a command that lists nothing (it exits with 2, as one from before CLEAR 0.5 does) is kept as listing nothing, with no failure")
func listsNothingIsKept() async {
    let h = await project(listing: nil)
    h.clear.setNoCapabilities()
    #expect(await finishes(h.model.checkClearCapabilities(), clause: "17.1", "checkClearCapabilities() for a command that lists nothing"), "clause 17.1: checkClearCapabilities() never finished")
    #expect(h.clear.everyArguments == [cap], "clause 17.1: expected the runner to receive [capabilities] once, got \(h.clear.everyArguments)")
    #expect(h.model.clearCapabilities == .listsNothing, "clause 17.1: expected clearCapabilities listsNothing, got \(describe(h.model.clearCapabilities as Any))")
    #expect(h.model.clearCapabilitiesFailure == nil, "clause 17.1: expected no failure for a run that ended, got \(describe(h.model.clearCapabilitiesFailure as Any))")
}

// clear-clause: viewer-window#17.1
@Test("viewer-window#17.1: the check comes in its turn: after a refresh's runs that were asked for before it, and before nothing asked later")
func checkWaitsItsTurn() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setCapabilities(["status", "todo"])
    let h = await TaskSample_project(clear)
    clear.hold("todo")
    h.allEvents.add("--")
    let refresh = h.model.refreshTasks()
    _ = await waitUntil(clause: "17.1", "the refresh's todo began; every run \(clear.everyArguments)") { clear.runCount >= 1 }
    let check = h.model.checkClearCapabilities()
    #expect(h.model.isCheckingClearCapabilities, "clause 17.1: expected isCheckingClearCapabilities true while the check waits for its turn, got false")
    await quiet(300)
    #expect(clear.capabilitiesCount == 1, "clause 17.1: expected the check not to run while the refresh's todo runs (only the refresh's capabilities so far), got \(clear.everyArguments)")
    #expect(h.model.isCheckingClearCapabilities, "clause 17.1: expected isCheckingClearCapabilities true while the check waits, got false")
    clear.releaseAll()
    let refreshDone = await finishes(refresh, clause: "17.1", "the refresh")
    let checkDone = await finishes(check, clause: "17.1", "the check")
    #expect(refreshDone && checkDone, "clause 17.1: the refresh and the check never finished")
    let runs = Array(h.allEvents.all.drop { $0 != "--" }.dropFirst()).filter { $0.hasPrefix("start:") }
    #expect(runs == ["start: capabilities", "start: todo", "start: capabilities"], "clause 17.1: expected the refresh's capabilities and todo, then the check's capabilities, got \(runs)")
    #expect(h.model.clearCapabilities == .lists(["status", "todo"]), "clause 17.1: expected clearCapabilities lists [status, todo], got \(describe(h.model.clearCapabilities as Any))")
    #expect(!h.model.isCheckingClearCapabilities, "clause 17.1: expected isCheckingClearCapabilities false at the end, got true")
}

@MainActor
private func TaskSample_project(_ clear: FakeClear) async -> FullHarness {
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(TaskSample.list(TaskSample.actionList.tasks, outOfDate: false)), clear: clear)
    await h.chooseTasks(clause: "17.1")
    return h
}

// clear-clause: viewer-window#17.1
@Test("viewer-window#17.1: must not: the check runs todo, or changes the tasks the Tasks list holds or what it lacks")
func checkLeavesTasksAlone() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setCapabilities(["status", "todo"])
    let h = await TaskSample_project(clear)
    await quiet()
    let tasksBefore = h.model.tasks
    let lackBefore = h.model.tasksLack
    let runsBefore = clear.everyArguments
    let todoRunsBefore = clear.arguments.filter { $0 == ["todo"] }.count
    #expect(await finishes(h.model.checkClearCapabilities(), clause: "17.1", "checkClearCapabilities() with the Tasks list shown"), "clause 17.1: checkClearCapabilities() never finished")
    await quiet(300)
    #expect(h.model.tasks == tasksBefore, "clause 17.1: expected the tasks the list holds unchanged, was \(describe(tasksBefore)), now \(describe(h.model.tasks))")
    #expect(h.model.tasksLack == lackBefore, "clause 17.1: expected tasksLack unchanged (\(describe(lackBefore as Any))), got \(describe(h.model.tasksLack as Any))")
    #expect(clear.everyArguments == runsBefore + [cap], "clause 17.1: expected only capabilities to run after \(runsBefore), got \(clear.everyArguments)")
    #expect(clear.arguments.filter { $0 == ["todo"] }.count == todoRunsBefore, "clause 17.1: expected no todo run from the check, got \(clear.arguments)")
    #expect(h.model.alert == nil, "clause 17.1: expected no alert, got \(describe(h.model.alert as Any))")
}

// clear-clause: viewer-window#17.1
@Test("viewer-window#17.1: the note under the Tasks list's line follows what the check listed: nothing listed gives the note, a listing removes it")
func noteFollowsTheCheck() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.setNoCapabilities()
    let h = await TaskSample_project(clear)
    #expect(await finishes(h.model.checkClearCapabilities(), clause: "17.1", "the check that lists nothing"), "clause 17.1: checkClearCapabilities() never finished")
    let first = ViewerWindowUnit.clearCapabilitiesNote(h.model.clearCapabilities)
    #expect(h.model.clearCapabilities == .listsNothing && first != nil, "clause 17.1: expected clearCapabilities listsNothing and a note, got \(describe(h.model.clearCapabilities as Any)), \(describe(first as Any))")
    clear.setCapabilities(["status", "todo"])
    #expect(await finishes(h.model.checkClearCapabilities(), clause: "17.1", "the check that lists subcommands"), "clause 17.1: the second checkClearCapabilities() never finished")
    let second = ViewerWindowUnit.clearCapabilitiesNote(h.model.clearCapabilities)
    #expect(h.model.clearCapabilities == .lists(["status", "todo"]) && second == nil, "clause 17.1: expected clearCapabilities lists [status, todo] and no note, got \(describe(h.model.clearCapabilities as Any)), \(describe(second as Any))")
}

// clear-clause: viewer-window#17.1
@Test("viewer-window#17.1: property: capabilities runs once, in the opened folder, exactly when the folder is a CLEAR project with a repository that is allowed, and the question about allowing is never asked (150 generated cases)")
func conditionsProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 17100)
    let names = ["status", "todo", "ledger", "worktree auditor", "x-own", "check-pr", "é", "a b c"]
    for round in 0..<150 {
        let allowed = Bool.random(using: &rng), repository = Bool.random(using: &rng), rules = Bool.random(using: &rng)
        let listing = (0..<Int.random(in: 0...5, using: &rng)).map { _ in names.randomElement(using: &rng)! }
        let h = await project(allowed: allowed, files: rules ? EvidenceSample.files : noRules, repository: repository, listing: listing)
        #expect(await finishes(h.model.checkClearCapabilities(), clause: "17.1", "round \(round)"), "clause 17.1: round \(round): checkClearCapabilities() never finished \(seedNote(rng))")
        let runs = allowed && repository && rules ? 1 : 0
        let conditions = "allowed \(allowed), repository \(repository), clear/rules.md \(rules)"
        #expect(h.clear.capabilitiesCount == runs, "clause 17.1: round \(round) (\(conditions)): expected \(runs) capabilities run(s), got \(h.clear.everyArguments) \(seedNote(rng))")
        #expect(h.clear.everyArguments.count == runs, "clause 17.1: round \(round) (\(conditions)): expected only capabilities to run, got \(h.clear.everyArguments) \(seedNote(rng))")
        #expect(h.model.clearPermissionQuestion == nil, "clause 17.1: round \(round) (\(conditions)): expected no question, got \(describe(h.model.clearPermissionQuestion as Any)) \(seedNote(rng))")
        #expect(!h.model.isCheckingClearCapabilities, "clause 17.1: round \(round) (\(conditions)): expected no check to run after the task finished \(seedNote(rng))")
        let expected: EvidenceCapabilities? = runs == 1 ? .lists(listing) : nil
        #expect(h.model.clearCapabilities == expected, "clause 17.1: round \(round) (\(conditions)): expected clearCapabilities \(describe(expected as Any)), got \(describe(h.model.clearCapabilities as Any)) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#5.9
@Test("viewer-window#5.9: isCLEARProject is true while the opened tree lists clear/rules.md at its top, and false for a folder without it or with no folder open")
func isCLEARProjectFollowsRules() async {
    let idle = FullHarness(evidence: EvidenceSample.reader())
    #expect(!idle.model.isCLEARProject, "clause 5.9: expected isCLEARProject false with no folder open, got true")
    let rules = await FullHarness.evidenceProject(files: EvidenceSample.files)
    #expect(rules.model.isCLEARProject, "clause 5.9: expected isCLEARProject true for a tree listing clear/rules.md, got false")
    let plain = await FullHarness.evidenceProject(files: noRules)
    #expect(!plain.model.isCLEARProject, "clause 5.9: expected isCLEARProject false for a tree without clear/rules.md, got true")
}
