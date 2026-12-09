import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract
import MarkdownViewContract

// Requirement 16, clauses 16.16 and 16.7: when the list is read and its file watched (16.16; when it is also refreshed is in
// TasksRefreshTests), and the keys of the Tasks list (16.7), which are the view's and so hand checks. The evidence reader is `FakeEvidence`; the watcher is
// `FullHarness.watcher`.

private let todoFile = url(FullHarness.todoPath)

// MARK: 16.16

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: example: choosing Tasks reads the list once and watches clear/todo.json; becoming key reads again; a report reads again; leaving Tasks stops watching and reading")
func taskReadExample() async {
    let h = await FullHarness.tasksProject()
    #expect(h.evidence.taskReadings == 0, "clause 16.16: instrument fault: expected no reading before Tasks is chosen, got \(h.evidence.taskReadings)")
    h.model.sidebarMode = .tasks
    await h.waitTaskReadings(1, clause: "16.16")
    #expect(h.evidence.taskReadings == 1, "clause 16.16: choosing Tasks: expected 1 reading, got \(h.evidence.taskReadings)")
    #expect(h.evidence.taskFolders == ["/tmp/P"], "clause 16.16: expected the list read for /tmp/P, got \(h.evidence.taskFolders)")
    #expect(await h.waitWatchingTodo(true, clause: "16.16"), "clause 16.16: expected the model to watch \(FullHarness.todoPath), it watches \(h.watcher.watchedPaths.sorted())")
    await h.model.windowDidBecomeKey().value
    #expect(h.evidence.taskReadings == 2, "clause 16.16: the window became key while showing Tasks: expected 2 readings, got \(h.evidence.taskReadings)")
    #expect(h.watcher.report(todoFile) >= 1, "clause 16.16: instrument fault: expected a live watch of \(FullHarness.todoPath) to get the report")
    await h.waitTaskReadings(3, clause: "16.16")
    #expect(h.evidence.taskReadings == 3, "clause 16.16: the watcher reported the file: expected 3 readings, got \(h.evidence.taskReadings)")
    h.model.sidebarMode = .files
    #expect(await h.waitWatchingTodo(false, clause: "16.16"), "clause 16.16: Files chosen: expected the model to stop watching \(FullHarness.todoPath), it watches \(h.watcher.watchedPaths.sorted())")
    await h.model.windowDidBecomeKey().value
    #expect(h.evidence.taskReadings == 3, "clause 16.16: Files chosen, then the window became key: expected still 3 readings, got \(h.evidence.taskReadings)")
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: a report of clear/todo.json shows the list it now holds, and the list that was read last stays until then")
func taskReadShowsLastUntilNew() async {
    let evidence = TaskSample.reader()
    let h = await FullHarness.tasksProject(evidence: evidence)
    await h.chooseTasks(clause: "16.16")
    #expect(h.model.tasks == .read(TaskSample.sampleList), "clause 16.16: instrument fault: expected the first list read, got \(describe(h.model.tasks))")
    let newer = TaskSample.list([TaskSample.a1], outOfDate: true)
    evidence.setTasks(newer)
    evidence.holdTasks()
    let again = h.model.windowDidBecomeKey()
    await h.waitTaskReadings(2, clause: "16.16")
    #expect(h.model.tasks == .read(TaskSample.sampleList), "clause 16.16: while the second reading is held: expected the list read last, got \(describe(h.model.tasks))")
    evidence.releaseTasks()
    await again.value
    #expect(h.model.tasks == .read(newer), "clause 16.16: once the second reading is in: expected the new list, got \(describe(h.model.tasks))")

    // A report of the file shows what the file now holds, including no list and an error.
    #expect(await h.waitWatchingTodo(true, clause: "16.16"), "clause 16.16: expected the model to watch \(FullHarness.todoPath)")
    evidence.setTasks(nil)
    h.watcher.report(todoFile)
    await h.waitTasks(.noList, clause: "16.16")
    #expect(h.model.tasks == .noList, "clause 16.16: the file gone, reported: expected .noList, got \(describe(h.model.tasks))")
    evidence.setTasks(.failure(.unreadable("Broken")))
    h.watcher.report(todoFile)
    _ = await waitUntil(clause: "16.16", "tasks is .failed; it is \(describe(h.model.tasks))") {
        if case .failed = h.model.tasks { return true }
        return false
    }
    guard case .failed(let message) = h.model.tasks else {
        Issue.record("clause 16.16: the file unreadable, reported: expected .failed, got \(describe(h.model.tasks))")
        return
    }
    #expect((message.title + "\n" + message.text).contains("Broken"), "clause 16.16: expected a message holding \"Broken\", got \(describe(message))")
    evidence.setTasks(TaskSample.sampleList)
    h.watcher.report(todoFile)
    await h.waitTasks(.read(TaskSample.sampleList), clause: "16.16")
    #expect(h.model.tasks == .read(TaskSample.sampleList), "clause 16.16: the file readable again, reported: expected the list, got \(describe(h.model.tasks))")
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: a project with no clear/todo.json is still watched, so the list shows once the command writes it")
func taskReadNoListStillWatched() async {
    let evidence = TaskSample.reader(nil)
    let h = await FullHarness.tasksProject(evidence: evidence)
    await h.chooseTasks(clause: "16.16")
    #expect(h.model.tasks == .noList, "clause 16.16: instrument fault: expected .noList, got \(describe(h.model.tasks))")
    #expect(await h.waitWatchingTodo(true, clause: "16.16"), "clause 16.16: no list yet: expected the model to watch \(FullHarness.todoPath), it watches \(h.watcher.watchedPaths.sorted())")
    evidence.setTasks(TaskSample.sampleList)
    h.watcher.report(todoFile)
    await h.waitTasks(.read(TaskSample.sampleList), clause: "16.16")
    #expect(h.model.tasks == .read(TaskSample.sampleList), "clause 16.16: the file written and reported: expected the list, got \(describe(h.model.tasks))")
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: opening a CLEAR project in a window showing Tasks reads that project's list and watches its clear/todo.json instead")
func taskReadOnOpeningProject() async {
    let h = await FullHarness.tasksProject()
    await h.chooseTasks(clause: "16.16")
    #expect(await h.waitWatchingTodo(true, clause: "16.16"), "clause 16.16: instrument fault: expected /tmp/P's list watched")
    let before = h.evidence.taskReadings
    await h.openFolder(url("/tmp/R"), files: TaskSample.files)
    #expect(h.model.sidebarMode == .tasks, "clause 16.16: instrument fault: expected the window still on Tasks, got \(h.model.sidebarMode)")
    await h.waitTaskReadings(before + 1, clause: "16.16")
    #expect(h.evidence.taskFolders.last == "/tmp/R", "clause 16.16: expected the list read for /tmp/R, got the folders \(h.evidence.taskFolders)")
    #expect(await h.waitWatchingTodo(true, root: "/tmp/R", clause: "16.16"), "clause 16.16: expected the model to watch /tmp/R/clear/todo.json, it watches \(h.watcher.watchedPaths.sorted())")
    #expect(await h.waitWatchingTodo(false, root: "/tmp/P", clause: "16.16"), "clause 16.16: expected the model to stop watching /tmp/P/clear/todo.json, it watches \(h.watcher.watchedPaths.sorted())")
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: must not watch clear/todo.json or read the list while the sidebar shows Files, Search or Evidence")
func taskReadMustNotElsewhere() async {
    let h = await FullHarness.tasksProject()
    for mode in [ViewerSidebarMode.files, .search, .evidence] {
        h.model.sidebarMode = mode
        await h.model.windowDidBecomeKey().value
        #expect(h.watcher.liveCount(todoFile) == 0 && h.watcher.callCount(todoFile) == 0, "clause 16.16: showing \(mode): expected \(FullHarness.todoPath) never watched, \(h.watcher.callCount(todoFile)) watch(es) made, \(h.watcher.liveCount(todoFile)) live")
        #expect(h.watcher.report(todoFile) == 0, "clause 16.16: showing \(mode): expected nothing watching \(FullHarness.todoPath)")
        #expect(h.evidence.taskReadings == 0, "clause 16.16: showing \(mode): expected the list not read, read \(h.evidence.taskReadings) time(s)")
    }
    // After Tasks was shown and left, the same holds.
    await h.chooseTasks(clause: "16.16")
    h.model.sidebarMode = .evidence
    #expect(await h.waitWatchingTodo(false, clause: "16.16"), "clause 16.16: Evidence chosen after Tasks: expected \(FullHarness.todoPath) no longer watched")
    let reads = h.evidence.taskReadings
    await h.model.windowDidBecomeKey().value
    #expect(h.watcher.report(todoFile) == 0, "clause 16.16: Evidence chosen after Tasks: expected nothing watching \(FullHarness.todoPath)")
    #expect(h.evidence.taskReadings == reads, "clause 16.16: Evidence chosen after Tasks: expected still \(reads) reading(s), got \(h.evidence.taskReadings)")
}

// clear-clause: viewer-window#16.16
@Test("viewer-window#16.16: property: any run of choosing sections, becoming key and reports reads the list exactly when the clause says")
func taskReadProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 1660)
    let modes: [ViewerSidebarMode] = [.files, .search, .evidence, .tasks]
    for round in 0..<100 {
        let h = await FullHarness.tasksProject()
        var mode = ViewerSidebarMode.files
        var expected = 0
        var trace: [String] = []
        for _ in 0..<10 {
            switch Int.random(in: 0..<3, using: &rng) {
            case 0:
                let next = modes.randomElement(using: &rng)!
                trace.append("choose \(next)")
                if next == mode { continue }
                h.model.sidebarMode = next
                mode = next
                if next == .tasks { expected += 1 }
            case 1:
                trace.append("key")
                await h.model.windowDidBecomeKey().value
                if mode == .tasks { expected += 1 }
            default:
                trace.append("report")
                if mode == .tasks {
                    _ = await h.waitWatchingTodo(true, clause: "16.16")
                    h.watcher.report(todoFile)
                    expected += 1
                } else {
                    _ = await h.waitWatchingTodo(false, clause: "16.16")
                    let reached = h.watcher.report(todoFile)
                    #expect(reached == 0, "clause 16.16: round \(round): after \(trace): showing \(mode): expected nothing watching clear/todo.json, \(reached) were \(seedNote(rng))")
                }
            }
            await h.waitTaskReadings(expected, clause: "16.16")
        }
        #expect(h.evidence.taskReadings == expected, "clause 16.16: round \(round): after \(trace): expected \(expected) reading(s), got \(h.evidence.taskReadings) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#16.16
// clear-needs: app
@Test("viewer-window#16.16: in the running app, with Tasks shown for an allowed demo CLEAR project, recording an approval in Terminal and coming back to the window shows Updating… and then the list without that task, within 5 seconds",
      .disabled("NOT RUN: needs app: with Tasks shown for an allowed demo CLEAR project, record in Terminal the approval that one task of the list asks for, then come back to the window: within 5 seconds it shows \"Updating…\" and then the list without that task, with no click in the window (the model's reading and refreshing are tested in TasksRefreshTests)"))
func taskReadInRunningApp() {}

// MARK: 16.7

// clear-clause: viewer-window#16.7
// clear-needs: app
@Test("viewer-window#16.7: in the running app, a click in the Tasks list gives it keyboard focus, Down and Up select the next and previous task without showing it, and Return shows it",
      .disabled("NOT RUN: needs app (contract gap: the model has no selected task and no keys; they are the view's): with a demo CLEAR project whose list holds two Gate 1 tasks and a report, click in the page, then on the first task (it is shown, as a click shows it): press Down: the second task is selected and the tab is as it was; press Down on the last task of a section: the first task of the next section is selected, the section titles and the line above the sections passed over; press Up twice: back on the first task; press Return: the selected task is shown as a click shows it"))
func tasksKeysUpDownReturn() {}

// clear-clause: viewer-window#16.7
// clear-needs: app
@Test("viewer-window#16.7: in the running app, the selected task is marked by a light tint of the accent colour behind its row, grey while the list lacks keyboard focus, its text and buttons keeping their colours, and never in the accent colour with white text",
      .disabled("NOT RUN: needs app (contract gap: the selection and its drawing are the view's, the model has no selected task): with Tasks shown for a demo CLEAR project whose list holds a Gate 1 task, a hand check and a report, click a task: its row shows a light tint of the accent colour behind it, and its title, its why in grey, its command and its buttons show in their usual colours (Approve… or Passed… in green, Failed… in red, Sign… in the accent colour, Run… plain; no white text on a solid accent colour); press Down: the tint moves to the next task; click in the page: the tint turns grey and stays on the task; click the task again: the tint is the accent colour's again; make another window the active one: the tint is grey; a measurement of the row's background (zoom on a screenshot) differs from the sidebar's own background in each case, and the row is not the solid accent colour the table draws for its own selection"))
func tasksSelectionTint() {}

// clear-clause: viewer-window#16.7
// clear-needs: app
@Test("viewer-window#16.7: in the running app, Right and Left change nothing in the Tasks list, and Up on the first and Down on the last task stay where they are",
      .disabled("NOT RUN: needs app: with the Tasks list focused and a task selected, press Right and Left: the selection, the tabs and the sidebar do not change; press Up on the first task and Down on the last: the selection does not move"))
func tasksKeysRightLeft() {}

// clear-clause: viewer-window#16.7
// clear-needs: app
@Test("viewer-window#16.7: in the running app, Must not: the list takes no focus without a click in it, and Up or Down show no task",
      .disabled("NOT RUN: needs app: with the page clicked last, choose Tasks in the sidebar's control and make another tab current: the page keeps keyboard focus, Up and Down scroll the page and do not select a task; click a task, press Down and Up several times: no tab, no page and no sidebar section changes until Return is pressed"))
func tasksKeysMustNot() {}
