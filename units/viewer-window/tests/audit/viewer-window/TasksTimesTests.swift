import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract

// Requirement 16, clause 16.27 (CV-26): for an action with times (evidence#6.6) whose sheet's time of showing is given,
// `perform(_:of:note:shown:)` runs the arguments, the note, then `--shown` and that time and `--answered` and the time of
// the call, each in UTC written `YYYY-MM-DDTHH:MM:SSZ`. The runner is `FakeClear`: it runs no program.

private let passArguments = TaskSample.passArguments

/// The time `text` names when it is written `YYYY-MM-DDTHH:MM:SSZ`, else nil.
private func utc(_ text: String) -> Date? {
    guard text.wholeMatch(of: /[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z/) != nil else { return nil }
    return try? Date(text, strategy: .iso8601)
}

private func written(_ date: Date) -> String { date.formatted(.iso8601) }

/// Whether `text` names a time between `before` and `after`, to the second.
private func lies(_ text: String, _ before: Date, _ after: Date) -> Bool {
    guard let time = utc(text) else { return false }
    return time.timeIntervalSince1970 >= before.timeIntervalSince1970.rounded(.down)
        && time.timeIntervalSince1970 <= after.timeIntervalSince1970.rounded(.up)
}

/// An allowed project with the Tasks section chosen and the list of `tasks` read.
@MainActor
private func project(_ clear: FakeClear, _ tasks: [EvidenceTask]) async -> FullHarness {
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(TaskSample.list(tasks)), clear: clear)
    await h.chooseTasks(clause: "16.27")
    return h
}

private func checkTask(_ action: EvidenceTaskAction, _ id: String = "handcheck a 1.1") -> EvidenceTask {
    TaskSample.task(id, .person, .handCheck, what: "Hand check a#1.1", spec: "a", clause: "1.1", actions: [action])
}

/// Performs `action` with `shown` in a fresh project; gives the action's run, and the times around the call.
@MainActor
private func perform(_ action: EvidenceTaskAction, note: String?, shown: Date?) async
    -> (arguments: [String]?, before: Date, after: Date) {
    let clear = FakeClear(allowing: ["/tmp/P"])
    let task = checkTask(action)
    let h = await project(clear, [task])
    let before = Date()
    let call = h.model.perform(action, of: task, note: note, shown: shown)
    let after = Date()
    _ = await finishes(call, clause: "16.27", "perform(_:of:note:shown:)")
    return (clear.arguments.first, before, after)
}

/// Checks that `arguments` are `head`, then --shown, `shown`, --answered and a time between `before` and `after`.
private func expectTimes(_ arguments: [String]?, head: [String], shown: String, _ before: Date, _ after: Date, _ context: String = "") {
    let expected = head + ["--shown", shown, "--answered", "<the time of the call, \(written(before)) to \(written(after))>"]
    guard let arguments, arguments.count == head.count + 4 else {
        Issue.record("clause 16.27: \(context): expected \(expected), got \(describe(arguments as Any))")
        return
    }
    #expect(Array(arguments.dropLast()) == head + ["--shown", shown, "--answered"], "clause 16.27: \(context): expected \(expected), got \(arguments)")
    #expect(lies(arguments[arguments.count - 1], before, after), "clause 16.27: \(context): expected \(expected), got \(arguments)")
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: example: perform with shown of the pass action with times and the note \"Looks right\" runs its arguments, the note, --shown 2026-12-22T10:00:00Z and --answered the time of the call")
func performWithTimesExample() async {
    let shown = utc("2026-12-22T10:00:00Z")!
    let run = await perform(TaskSample.timedPass, note: "Looks right", shown: shown)
    expectTimes(run.arguments, head: passArguments + ["Looks right"], shown: "2026-12-22T10:00:00Z", run.before, run.after)
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: example: with no time given, perform of the pass action with times runs the six arguments alone, from either perform")
func performWithoutTimeExample() async {
    let expected = passArguments + ["Looks right"]
    let run = await perform(TaskSample.timedPass, note: "Looks right", shown: nil)
    #expect(run.arguments == expected, "clause 16.27: shown nil: expected \(expected), got \(describe(run.arguments as Any))")
    let clear = FakeClear(allowing: ["/tmp/P"])
    let task = checkTask(TaskSample.timedPass)
    let h = await project(clear, [task])
    _ = await finishes(h.model.perform(TaskSample.timedPass, of: task, note: "Looks right"), clause: "16.27", "perform(_:of:note:)")
    #expect(clear.arguments.first == expected, "clause 16.27: perform(_:of:note:): expected \(expected), got \(describe(clear.arguments.first as Any))")
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: example: perform with shown of the pass action without times runs the six arguments alone")
func performNoTimesExample() async {
    let run = await perform(TaskSample.pass, note: "Looks right", shown: utc("2026-12-22T10:00:00Z")!)
    let expected = passArguments + ["Looks right"]
    #expect(run.arguments == expected, "clause 16.27: expected \(expected), got \(describe(run.arguments as Any))")
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: with shown given, an action with times and no note has --shown and --answered straight after its arguments")
func performTimesNoNote() async {
    let action = EvidenceTaskAction(kind: .renew, arguments: TaskSample.renewArguments, note: nil, times: true)
    let run = await perform(action, note: nil, shown: utc("2026-07-01T13:45:09Z")!)
    expectTimes(run.arguments, head: TaskSample.renewArguments, shown: "2026-07-01T13:45:09Z", run.before, run.after)
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: the time of showing is written in UTC as YYYY-MM-DDTHH:MM:SSZ, in summer and winter, after noon and at the turn of the year")
func shownFormat() async {
    for text in ["2026-07-01T00:00:00Z", "2026-07-01T23:30:00Z", "2026-01-02T03:04:05Z", "2026-12-31T23:59:59Z", "2027-01-01T00:00:00Z", "2028-02-29T12:00:00Z"] {
        let run = await perform(TaskSample.timedPass, note: "ok", shown: utc(text)!)
        expectTimes(run.arguments, head: passArguments + ["ok"], shown: text, run.before, run.after, "shown \(text)")
    }
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: property: for any action, note and time of showing, the times follow the note only when the action has times and a time is given")
func performTimesProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 16270)
    for round in 0..<120 {
        let kind = [EvidenceTaskActionKind.pass, .fail, .approve, .renew].randomElement(using: &rng)!
        let note: String? = kind == .pass || kind == .fail ? ["ok", "two words", "--shown", "é 😀"].randomElement(using: &rng)! : nil
        let times = round % 2 == 0 || Bool.random(using: &rng)
        let seconds = Int.random(in: 1_700_000_000...1_900_000_000, using: &rng)
        let shown: Date? = round % 4 == 0 || Bool.random(using: &rng) ? Date(timeIntervalSince1970: TimeInterval(seconds)) : nil
        let arguments = ["x\(round)", "--note"]
        let action = EvidenceTaskAction(kind: kind, arguments: arguments, note: note == nil ? nil : "", times: times)
        let run = await perform(action, note: note, shown: shown)
        let head = arguments + (note.map { [$0] } ?? [])
        let context = "round \(round), \(action), note \(describe(note as Any)), shown \(describe(shown as Any)) \(seedNote(rng))"
        if times, let shown {
            expectTimes(run.arguments, head: head, shown: written(shown), run.before, run.after, context)
        } else {
            #expect(run.arguments == head, "clause 16.27: \(context): expected \(head), got \(describe(run.arguments as Any))")
        }
    }
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: must not: with a time of showing, an action with a note given no note, or one the button doesn't take, runs nothing")
func refusedNoteWithTimes() async {
    for note in [nil, "", "  ", "\t", "a\nb"] as [String?] {
        let run = await perform(TaskSample.timedPass, note: note, shown: Date())
        #expect(run.arguments == nil, "clause 16.27: note \(describe(note as Any)): expected nothing to run, got \(describe(run.arguments as Any))")
    }
}

// clear-clause: viewer-window#16.27
@Test("viewer-window#16.27: --answered is the time the action was confirmed, not the time it runs after waiting for its turn")
func answeredIsTimeOfConfirming() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    clear.hold("approve")
    let check = checkTask(TaskSample.timedPass)
    let h = await project(clear, [TaskSample.gateTask, check])
    let first = h.model.perform(TaskSample.approve, of: TaskSample.gateTask, note: nil)
    _ = await waitUntil(clause: "16.27", "the first run began") { clear.runCount >= 1 }
    let shown = utc("2026-12-22T10:00:00Z")!
    let before = Date()
    let second = h.model.perform(TaskSample.timedPass, of: check, note: "Looks right", shown: shown)
    let after = Date()
    // Long enough that the run's own time is past the second the call was made in, however it is rounded.
    try? await Task.sleep(for: .milliseconds(2200))
    clear.releaseAll()
    _ = await finishes(first, clause: "16.27", "the first action")
    _ = await finishes(second, clause: "16.27", "the second action")
    let run = clear.arguments.first { $0.first == "handcheck" }
    expectTimes(run, head: passArguments + ["Looks right"], shown: "2026-12-22T10:00:00Z", before, after, "a queued action")
}
