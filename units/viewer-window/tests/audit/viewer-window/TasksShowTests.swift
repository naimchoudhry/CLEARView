import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract
import MarkdownViewContract

// Requirement 16, clauses 16.5 and 16.8: what a click on a task shows in the tabs, and that clicking on and showing
// tasks runs nothing (what runs, and when, is in TasksRefreshTests and TasksActionTests). The tab bar's "[a, b*]" is `FullHarness.tabsText`.

private let delta = TaskSample.deltaPath
private let reqA = "specs/a/requirements.md"
private let reqB = "specs/b/requirements.md"

/// What the window shows of its tabs, for "nothing changes".
private struct Shown: Equatable {
    let tabs: [ViewerTab]
    let current: Int?
    let detail: ViewerDetail
    let selection: String?
    let subtitle: String
    let findBar: ViewerFindBar
    let folders: Set<String>
    let mode: ViewerSidebarMode
    let rows: Set<String>
}

@MainActor
private func shown(_ h: FullHarness) -> Shown {
    Shown(tabs: h.model.tabs, current: h.model.currentTabID, detail: h.model.detail, selection: h.model.selection,
          subtitle: h.model.windowSubtitle, findBar: h.model.findBar, folders: h.model.expandedFolders, mode: h.model.sidebarMode,
          rows: h.model.expandedEvidence)
}

/// A CLEAR project open with the Tasks section chosen and its list read, the tabs [README.md*].
@MainActor
private func tasksOpen(_ list: EvidenceTaskList = TaskSample.sampleList, clear: FakeClear? = nil) async -> FullHarness {
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(list), clear: clear)
    await h.chooseTasks(clause: "16.5")
    #expect(h.tabsText == "[README.md*]", "instrument fault: expected the tabs [README.md*], got \(h.tabsText)")
    return h
}

private let clauseTask = TaskSample.task("c1", .person, .gate2, spec: "a", clause: "1.1")
private let specOnlyTask = TaskSample.task("s1", .agent, .report, spec: "a")

// MARK: 16.5

// clear-clause: viewer-window#16.5
@Test("viewer-window#16.5: example: a task with a path the tree lists shows that file in the current tab, as a link to it does, and the sidebar stays on Tasks")
func taskShowPath() async {
    let h = await tasksOpen()
    await h.model.showTask(TaskSample.p1).value
    #expect(h.tabsText == "[\(delta)*]", "clause 16.5: expected the tabs [\(delta)*], got \(h.tabsText)")
    #expect(h.model.detail == h.document(delta), "clause 16.5: expected the Markdown document of \(delta), got \(describe(h.model.detail))")
    #expect(h.model.selection == delta, "clause 16.5: expected selection \(delta), got \(describe(h.model.selection))")
    #expect(h.model.expandedFolders.isSuperset(of: ["specs", "specs/a", "specs/a/deltas"]), "clause 16.5: expected the folders holding the file open (5.11), got \(h.model.expandedFolders.sorted())")
    #expect(h.model.sidebarMode == .tasks, "clause 16.5: expected the sidebar to stay on Tasks, got \(h.model.sidebarMode)")
}

// clear-clause: viewer-window#16.5
@Test("viewer-window#16.5: a task with a path that is a listed folder shows that folder's page")
func taskShowFolderPath() async {
    let task = TaskSample.task("f1", .person, .backlog, path: "specs/a")
    let h = await tasksOpen(TaskSample.list([task]))
    await h.model.showTask(task).value
    #expect(h.tabsText == "[specs/a*]", "clause 16.5: expected the tabs [specs/a*], got \(h.tabsText)")
    guard case .folder(let page) = h.model.detail else {
        Issue.record("clause 16.5: expected detail .folder for specs/a, got \(describe(h.model.detail))")
        return
    }
    #expect(page.relativePath == "specs/a", "clause 16.5: expected the page of specs/a, got \(page.relativePath)")
    #expect(h.model.sidebarMode == .tasks, "clause 16.5: expected the sidebar to stay on Tasks, got \(h.model.sidebarMode)")
}

// clear-clause: viewer-window#16.5
@Test("viewer-window#16.5: example: a task with a spec and a clause shows the spec's requirements.md with the find bar holding [clause]")
func taskShowClause() async {
    let h = await tasksOpen(TaskSample.list([clauseTask]))
    await h.model.showTask(clauseTask).value
    #expect(h.tabsText == "[\(reqA)*]", "clause 16.5: expected the tabs [\(reqA)*], got \(h.tabsText)")
    #expect(h.model.detail == h.document(reqA), "clause 16.5: expected the Markdown document of \(reqA), got \(describe(h.model.detail))")
    #expect(h.model.findBar.isShown && h.model.findBar.search == findSearch("[1.1]"), "clause 16.5: expected the find bar shown holding [1.1], got \(describe(h.model.findBar))")
    #expect(h.model.sidebarMode == .tasks, "clause 16.5: expected the sidebar to stay on Tasks (only a task shown as its spec moves it), got \(h.model.sidebarMode)")
}

// clear-clause: viewer-window#16.5
@Test("viewer-window#16.5: the page's match for [clause] is made current once the page has loaded, as for a clause of the Evidence list")
func taskShowClauseMatchCurrent() async {
    let h = await tasksOpen(TaskSample.list([clauseTask]))
    await h.model.showTask(clauseTask).value
    let page = await h.attachPageToCurrentTab(matches: 2, current: 1)
    #expect(page.findCalls == [findSearch("[1.1]")], "clause 16.5: expected the page asked to find [1.1] once, got \(describe(page.findCalls))")
    #expect(page.selectCalls == [0], "clause 16.5: the find came to the second match: expected selectMatch(0), got \(page.selectCalls)")
}

// clear-clause: viewer-window#16.5
@Test("viewer-window#16.5: a spec and a clause win over a path the tree lists")
func taskShowClauseBeatsPath() async {
    let task = TaskSample.task("c2", .person, .gate2, spec: "b", clause: "2.1", path: delta)
    let h = await tasksOpen(TaskSample.list([task]))
    await h.model.showTask(task).value
    #expect(h.tabsText == "[\(reqB)*]", "clause 16.5: expected the tabs [\(reqB)*], got \(h.tabsText)")
    #expect(h.model.findBar.search == findSearch("[2.1]"), "clause 16.5: expected the search [2.1], got \(describe(h.model.findBar.search))")
}

// clear-clause: viewer-window#16.5
@Test("viewer-window#16.5: example: a task with a spec and no clause or path shows the spec in the Evidence list, its row open, and its requirements.md")
func taskShowSpec() async {
    let h = await tasksOpen()
    let findBefore = h.model.findBar
    await h.model.showTask(specOnlyTask).value
    #expect(h.model.sidebarMode == .evidence, "clause 16.5: expected the sidebar on Evidence, got \(h.model.sidebarMode)")
    #expect(h.model.expandedEvidence.contains("a"), "clause 16.5: expected the row of spec a open, got \(h.model.expandedEvidence.sorted())")
    #expect(h.tabsText == "[\(reqA)*]", "clause 16.5: expected the tabs [\(reqA)*], got \(h.tabsText)")
    #expect(h.model.detail == h.document(reqA), "clause 16.5: expected the Markdown document of \(reqA), got \(describe(h.model.detail))")
    #expect(h.model.findBar == findBefore, "clause 16.5: shown as 15.7 shows a spec: expected the find bar as it was \(describe(findBefore)), got \(describe(h.model.findBar))")
}

// clear-clause: viewer-window#16.5
@Test("viewer-window#16.5: a path the tree doesn't list doesn't stop a task with a spec from showing the spec in the Evidence list")
func taskShowUnlistedPathWithSpec() async {
    let task = TaskSample.task("g1", .person, .gate2, spec: "b", path: "specs/b/gone.md")
    let h = await tasksOpen(TaskSample.list([task]))
    await h.model.showTask(task).value
    #expect(h.model.sidebarMode == .evidence, "clause 16.5: expected the sidebar on Evidence, got \(h.model.sidebarMode)")
    #expect(h.model.expandedEvidence.contains("b"), "clause 16.5: expected the row of spec b open, got \(h.model.expandedEvidence.sorted())")
    #expect(h.tabsText == "[\(reqB)*]", "clause 16.5: expected the tabs [\(reqB)*], got \(h.tabsText)")
}

// clear-clause: viewer-window#16.5
@Test("viewer-window#16.5: example: a path the tree doesn't list, with no spec, changes nothing, and neither does a task with none of a spec, a clause or a path")
func taskShowNothing() async {
    let gone = TaskSample.task("n1", .person, .backlog, path: "specs/a/gone.md")
    let bare = TaskSample.task("n2", .person, .backlog)
    let clauseOnly = TaskSample.task("n3", .person, .backlog, clause: "1.1")
    let goneWithClause = TaskSample.task("n4", .person, .backlog, clause: "1.1", path: "nowhere/x.md")
    let list = TaskSample.list([gone, bare, clauseOnly, goneWithClause])
    let h = await tasksOpen(list)
    let before = shown(h)
    for task in list.tasks {
        await h.model.showTask(task).value
        #expect(shown(h) == before, "clause 16.5: showTask of \(task.id): expected nothing to change \(describe(before)), got \(describe(shown(h)))")
        await h.model.openTaskInNewTab(task).value
        #expect(shown(h) == before, "clause 16.5: openTaskInNewTab of \(task.id): expected nothing to change \(describe(before)), got \(describe(shown(h)))")
        await h.model.openTaskInNewTabFromDoubleClick(task).value
        #expect(shown(h) == before, "clause 16.5: openTaskInNewTabFromDoubleClick of \(task.id): expected nothing to change \(describe(before)), got \(describe(shown(h)))")
    }
    #expect(h.tabsText == "[README.md*]", "clause 16.5: expected the tabs [README.md*] still, got \(h.tabsText)")
}

// clear-clause: viewer-window#16.5
@Test("viewer-window#16.5: example: command-click on a task shows it in a new tab after the current one, leaving the first tab as it was")
func taskShowNewTab() async {
    let h = await tasksOpen(TaskSample.list([TaskSample.p1]))
    await h.model.openTaskInNewTab(TaskSample.p1).value
    #expect(h.tabsText == "[README.md, \(delta)*]", "clause 16.5: expected the tabs [README.md, \(delta)*], got \(h.tabsText)")
    #expect(h.model.tabs.first?.detail == h.document("README.md"), "clause 16.5: expected the first tab still showing README.md, got \(describe(h.model.tabs.first?.detail))")
    #expect(h.model.detail == h.document(delta), "clause 16.5: expected the new tab to show \(delta), got \(describe(h.model.detail))")

    let clause = await tasksOpen(TaskSample.list([clauseTask]))
    await clause.model.openTaskInNewTab(clauseTask).value
    #expect(clause.tabsText == "[README.md, \(reqA)*]", "clause 16.5: a task with a clause: expected the tabs [README.md, \(reqA)*], got \(clause.tabsText)")
    #expect(clause.model.findBar.isShown && clause.model.findBar.search == findSearch("[1.1]"), "clause 16.5: expected the new tab's find bar holding [1.1], got \(describe(clause.model.findBar))")

    let spec = await tasksOpen(TaskSample.list([specOnlyTask]))
    await spec.model.openTaskInNewTab(specOnlyTask).value
    #expect(spec.tabsText == "[README.md, \(reqA)*]", "clause 16.5: a task with a spec: expected the tabs [README.md, \(reqA)*], got \(spec.tabsText)")
}

// clear-clause: viewer-window#16.5
@Test("viewer-window#16.5: double-clicking a task shows it in a new tab and the first tab shows again what it showed")
func taskShowDoubleClick() async {
    for task in [TaskSample.p1, clauseTask, specOnlyTask] {
        let h = await tasksOpen(TaskSample.list([task]))
        await h.model.showTask(task).value
        await h.model.openTaskInNewTabFromDoubleClick(task).value
        let file = task.path ?? reqA
        #expect(h.tabsText == "[README.md, \(file)*]", "clause 16.5: double-click on \(task.id): expected the tabs [README.md, \(file)*], got \(h.tabsText)")
        #expect(h.model.tabs.first?.detail == h.document("README.md"), "clause 16.5: double-click on \(task.id): expected the first tab to show README.md again, got \(describe(h.model.tabs.first?.detail))")
        #expect(h.model.detail == h.document(file), "clause 16.5: double-click on \(task.id): expected the current tab to show \(file), got \(describe(h.model.detail))")
    }
}

// clear-clause: viewer-window#16.5
@Test("viewer-window#16.5: property: any task shows what the clause's order of choices says, or changes nothing")
func taskShowProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 1650)
    let listed = Set(TaskSample.files + ["specs", "specs/a", "specs/a/deltas", "specs/b", "clear"])
    for round in 0..<100 {
        let task = TaskSample.randomTask(&rng, round)
        let h = await tasksOpen(TaskSample.list([task]))
        let before = shown(h)
        await h.model.showTask(task).value
        let expected = TaskOracle.shown(task, listed: listed)
        let fields = "spec \(describe(task.spec as Any)), clause \(describe(task.clause as Any)), path \(describe(task.path as Any))"
        switch expected {
        case .nothing:
            #expect(shown(h) == before, "clause 16.5: round \(round): \(fields): expected nothing to change, got \(describe(shown(h))) \(seedNote(rng))")
        case .path(let path):
            #expect(h.tabsText == "[\(path)*]", "clause 16.5: round \(round): \(fields): expected the tabs [\(path)*], got \(h.tabsText) \(seedNote(rng))")
            #expect(h.model.sidebarMode == .tasks, "clause 16.5: round \(round): \(fields): expected the sidebar on Tasks, got \(h.model.sidebarMode) \(seedNote(rng))")
        case .clause(let file, let find):
            #expect(h.tabsText == "[\(file)*]", "clause 16.5: round \(round): \(fields): expected the tabs [\(file)*], got \(h.tabsText) \(seedNote(rng))")
            #expect(h.model.findBar.isShown && h.model.findBar.search == findSearch(find), "clause 16.5: round \(round): \(fields): expected the find bar holding \(find), got \(describe(h.model.findBar)) \(seedNote(rng))")
            #expect(h.model.sidebarMode == .tasks, "clause 16.5: round \(round): \(fields): expected the sidebar on Tasks, got \(h.model.sidebarMode) \(seedNote(rng))")
        case .spec(let name, let file):
            #expect(h.tabsText == "[\(file)*]", "clause 16.5: round \(round): \(fields): expected the tabs [\(file)*], got \(h.tabsText) \(seedNote(rng))")
            #expect(h.model.sidebarMode == .evidence && h.model.expandedEvidence.contains(name), "clause 16.5: round \(round): \(fields): expected Evidence with \(name) open, got \(h.model.sidebarMode) with \(h.model.expandedEvidence.sorted()) \(seedNote(rng))")
        }
    }
}

// clear-clause: viewer-window#16.5
// clear-needs: app
@Test("viewer-window#16.5: in the running app a click, a command-click and a double-click on a task of a demo CLEAR project show what it is about",
      .disabled("NOT RUN: needs app: with Tasks shown for a demo CLEAR project: click a Gate 1 task: its delta shows in the current tab and the sidebar stays on Tasks; click a hand check task with a clause: the spec's requirements.md shows with the clause highlighted; click a report task: the sidebar moves to Evidence with the spec's row open and its requirements.md shows; command-click and double-click each: a new tab shows it and the first tab shows what it showed before"))
func taskShowInRunningApp() {}

// MARK: 16.8

private func paths(_ editor: FakeEditor) -> [[String]] { editor.requests.map { $0.map(\.path) } }

/// `list` with its out-of-date flag cleared, so that choosing Tasks refreshes nothing (16.16).
private func upToDate(_ list: EvidenceTaskList) -> EvidenceTaskList {
    EvidenceTaskList(writtenAt: list.writtenAt, tasks: list.tasks, isOutOfDate: false)
}

// clear-clause: viewer-window#16.8
@Test("viewer-window#16.8: example: with an allowed project and a list that isn't out of date, choosing Tasks, then showing each task only reads: the runner ran nothing, and neither Markdown Studio nor Xcode is asked to open anything")
func taskRunsNothing() async {
    let clear = FakeClear(allowing: ["/tmp/P"])
    let h = await tasksOpen(clear: clear)
    for task in TaskSample.sampleList.tasks {
        await h.model.showTask(task).value
        await h.model.openTaskInNewTab(task).value
        await h.model.openTaskInNewTabFromDoubleClick(task).value
        h.model.sidebarMode = .tasks
    }
    await h.model.windowDidBecomeKey().value
    #expect(clear.arguments.isEmpty, "clause 16.8: expected the clear runner to run nothing, got \(clear.arguments)")
    #expect(clear.allowCalls.isEmpty, "clause 16.8: expected the project's permission not changed, got \(clear.allowCalls)")
    #expect(h.editor.requests.isEmpty, "clause 16.8: expected Markdown Studio not asked to open anything, got \(paths(h.editor))")
    #expect(h.xcode.requests.isEmpty, "clause 16.8: expected Xcode not asked to open anything, got \(paths(h.xcode))")
    #expect(h.revealer.revealed.isEmpty, "clause 16.8: expected Finder not asked to show anything, got \(describe(h.revealer.revealed))")
}

// clear-clause: viewer-window#16.8
@Test("viewer-window#16.8: property: whatever the list, no click on a task runs clear, or asks an editor, Xcode or Finder for anything")
func taskRunsNothingProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 1680)
    for round in 0..<100 {
        let list = upToDate(TaskSample.randomList(&rng))
        let clear = FakeClear(allowing: ["/tmp/P"])
        let h = await tasksOpen(list, clear: clear)
        for task in list.tasks {
            switch Int.random(in: 0..<3, using: &rng) {
            case 0: await h.model.showTask(task).value
            case 1: await h.model.openTaskInNewTab(task).value
            default:
                await h.model.showTask(task).value
                await h.model.openTaskInNewTabFromDoubleClick(task).value
            }
        }
        #expect(clear.arguments.isEmpty, "clause 16.8: round \(round): expected the clear runner to run nothing, got \(clear.arguments) \(seedNote(rng))")
        #expect(h.model.clearPermissionQuestion == nil, "clause 16.8: round \(round): expected no question, got \(describe(h.model.clearPermissionQuestion as Any)) \(seedNote(rng))")
        #expect(h.editor.requests.isEmpty, "clause 16.8: round \(round): expected Markdown Studio not asked, got \(paths(h.editor)) \(seedNote(rng))")
        #expect(h.xcode.requests.isEmpty, "clause 16.8: round \(round): expected Xcode not asked, got \(paths(h.xcode)) \(seedNote(rng))")
        #expect(h.revealer.revealed.isEmpty, "clause 16.8: round \(round): expected Finder not asked, got \(describe(h.revealer.revealed)) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#16.8
// clear-needs: app
@Test("viewer-window#16.8: in the running app only Refresh and a confirmed action run a program, only clear/bin/clear, and nothing in the section itself writes a file",
      .disabled("NOT RUN: needs app: with Tasks shown for an allowed demo CLEAR project whose list is up to date, click each task, press the arrow keys and Return, click each copy button and choose Copy Command: no program is started (check Activity Monitor or Console for a spawned process) and no file of the project changes its modification time (ls -l before and after); click Refresh: only clear/bin/clear todo runs (the app itself writes nothing: clear/todo.json is written by that program); open an action's sheet and press Cancel: nothing runs; in a project that isn't allowed, nothing runs without a click, and a click first asks (16.10)"))
func taskRunsNothingInRunningApp() {}
