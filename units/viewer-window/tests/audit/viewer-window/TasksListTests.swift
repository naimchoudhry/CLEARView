import AppKit
import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract
import MarkdownViewContract

// Requirement 16, clauses 16.20, 16.18, 16.15 and 16.4: what the Tasks section lists (16.20), each task's symbol (16.18), the
// line saying how current the list is (16.15) and the copy command (16.4). How the rows, the line, the Refresh button and the copy
// buttons look is for a hand check: the contract gives their words, symbols and colours, not the views. What Refresh
// does is 16.9's (TasksRefreshTests).

private let p1 = TaskSample.p1, a1 = TaskSample.a1, p2 = TaskSample.p2

private func titles(_ groups: [ViewerTaskGroup]) -> [String] { groups.map(\.title) }

// MARK: 16.20

private func ids(_ tasks: [EvidenceTask]?) -> [String] { tasks?.map(\.id) ?? ["<none>"] }

// clear-clause: viewer-window#16.20
@Test("viewer-window#16.20: example: taskGroups of h1 (handcheck), g1 (gate1), o1 (observe), r1 (report), h2 (handcheck) and l1 (lint) gives Gate 1, Hand checks, Reports, Observations and Other, and of no tasks gives no sections")
func tasksGroupsExample() {
    let h1 = TaskSample.task("h1", .person, .handCheck), g1 = TaskSample.task("g1", .person, .gate1)
    let o1 = TaskSample.task("o1", .agent, .observe)
    let r1 = TaskSample.task("r1", .agent, .report), h2 = TaskSample.task("h2", .person, .handCheck)
    let l1 = TaskSample.task("l1", .agent, .other("lint"))
    let groups = ViewerWindowUnit.taskGroups(TaskSample.list([h1, g1, o1, r1, h2, l1]))
    #expect(titles(groups) == ["Gate 1", "Hand checks", "Reports", "Observations", "Other"], "clause 16.20: expected the sections [Gate 1, Hand checks, Reports, Observations, Other], got \(titles(groups))")
    let expected: [[String]] = [["g1"], ["h1", "h2"], ["r1"], ["o1"], ["l1"]]
    #expect(groups.map { ids($0.tasks) } == expected, "clause 16.20: expected the tasks \(expected), got \(groups.map { ids($0.tasks) })")
    #expect(groups.map(\.tasks) == [[g1], [h1, h2], [r1], [o1], [l1]], "clause 16.20: expected the sections to hold the tasks themselves, got \(groups.map { ids($0.tasks) })")
    let none = ViewerWindowUnit.taskGroups(TaskSample.list([]))
    #expect(none.isEmpty, "clause 16.20: a list holding no tasks: expected no sections, got \(titles(none))")
}

// clear-clause: viewer-window#16.20
@Test("viewer-window#16.20: a list holding a task of every kind, in any order, gives the nine sections in the clause's order, Observations after Reports")
func tasksGroupsAllKinds() {
    let order = ["Gate 1", "Gate 2", "Hand checks", "To sign", "Reports", "Observations", "Findings", "Backlog", "Other"]
    let kinds: [EvidenceTaskKind] = [.gate1, .gate2, .handCheck, .processDelta, .report, .observe, .findings, .backlog, .other("lint")]
    var rng = SplitMix64.fromEnvironment(offset: 16101)
    for round in 0..<20 {
        let tasks = kinds.enumerated().map { TaskSample.task("k\($0.offset)", $0.offset % 2 == 0 ? .person : .agent, $0.element) }
        let shuffled = round == 0 ? Array(tasks.reversed()) : tasks.shuffled(using: &rng)
        let groups = ViewerWindowUnit.taskGroups(TaskSample.list(shuffled))
        #expect(titles(groups) == order, "clause 16.20: round \(round): tasks of the kinds in the order \(shuffled.map(\.id)): expected the sections \(order), got \(titles(groups)) \(seedNote(rng))")
        #expect(groups.map { $0.tasks.count } == Array(repeating: 1, count: 9), "clause 16.20: round \(round): expected one task in each section, got \(groups.map { $0.tasks.count }) \(seedNote(rng))")
        for (group, kind) in zip(groups, kinds) {
            #expect(group.tasks.first?.kind == kind, "clause 16.20: round \(round): expected \(group.title) to hold the \(kind) task, got \(describe(group.tasks.first?.kind as Any)) \(seedNote(rng))")
        }
    }
}

// clear-clause: viewer-window#16.20
@Test("viewer-window#16.20: a kind the Viewer doesn't know goes under Other, whatever it is written as and whoever the task waits on, and Other comes last")
func tasksGroupsUnknownKinds() {
    let words = ["lint", "Gate1", "GATE2", "handCheck", "hand-check", "gate 1", "", " report", "report ", "reports", "gate3", "é"]
    let known = TaskSample.task("k", .person, .gate1)
    let unknown = words.enumerated().map { TaskSample.task("u\($0.offset)", $0.offset % 2 == 0 ? .person : .agent, .other($0.element)) }
    let groups = ViewerWindowUnit.taskGroups(TaskSample.list(unknown + [known]))
    #expect(titles(groups) == ["Gate 1", "Other"], "clause 16.20: expected the sections [Gate 1, Other], got \(titles(groups))")
    #expect(ids(groups.last?.tasks) == unknown.map(\.id), "clause 16.20: expected Other to hold \(unknown.map(\.id)) in the list's order, got \(ids(groups.last?.tasks))")
    let onlyUnknown = ViewerWindowUnit.taskGroups(TaskSample.list(unknown))
    #expect(titles(onlyUnknown) == ["Other"], "clause 16.20: a list of unknown kinds only: expected [Other], got \(titles(onlyUnknown))")
}

// clear-clause: viewer-window#16.20
@Test("viewer-window#16.20: a section shows only when its kind has tasks, whoever they wait on, so no section is ever empty and none is repeated")
func tasksGroupsOnlyKindsWithTasks() {
    for kind in [EvidenceTaskKind.gate1, .gate2, .handCheck, .processDelta, .report, .observe, .findings, .backlog, .other("lint")] {
        for owner in [EvidenceTaskOwner.person, .agent] {
            let groups = ViewerWindowUnit.taskGroups(TaskSample.list([TaskSample.task("x", owner, kind)]))
            #expect(groups.count == 1 && groups.first?.tasks.map(\.id) == ["x"], "clause 16.20: a list holding one \(kind) task for \(owner): expected one section holding it, got \(titles(groups))")
        }
    }
}

// clear-clause: viewer-window#16.20
@Test("viewer-window#16.20: property: for any list, taskGroups gives the kinds with tasks in the clause's order, each with its tasks in the list's order, unknown kinds under Other")
func tasksGroupsProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 1610)
    let order = ["Gate 1", "Gate 2", "Hand checks", "To sign", "Reports", "Observations", "Findings", "Backlog", "Other"]
    var sectionsSeen = 0
    for round in 0..<150 {
        var list = TaskSample.randomList(&rng)
        if round % 2 == 1 && list.tasks.isEmpty { list = TaskSample.list([TaskSample.randomTask(&rng, 0)]) }
        let expected = TaskOracle.groups(list)
        let groups = ViewerWindowUnit.taskGroups(list)
        sectionsSeen += groups.count
        #expect(titles(groups) == expected.map(\.title), "clause 16.20: round \(round): expected the sections \(expected.map(\.title)), got \(titles(groups)) \(seedNote(rng))")
        #expect(groups.map(\.tasks) == expected.map(\.tasks), "clause 16.20: round \(round): expected the tasks \(expected.map { ids($0.tasks) }), got \(groups.map { ids($0.tasks) }) \(seedNote(rng))")
        // Without the oracle: the titles go up the clause's order, no section is empty, every task is in one section, and
        // a section's tasks keep the list's order.
        let positions = groups.compactMap { order.firstIndex(of: $0.title) }
        #expect(positions.count == groups.count && positions == positions.sorted() && Set(positions).count == positions.count, "clause 16.20: round \(round): expected the titles \(titles(groups)) to be distinct and in the order \(order) \(seedNote(rng))")
        #expect(groups.allSatisfy { !$0.tasks.isEmpty }, "clause 16.20: round \(round): expected no empty section, got \(groups.map { $0.tasks.count }) \(seedNote(rng))")
        #expect(Set(groups.flatMap(\.tasks).map(\.id)) == Set(list.tasks.map(\.id)) && groups.flatMap(\.tasks).count == list.tasks.count, "clause 16.20: round \(round): expected every task in exactly one section (\(list.tasks.count)), got \(groups.flatMap(\.tasks).count) \(seedNote(rng))")
        let index = Dictionary(uniqueKeysWithValues: list.tasks.enumerated().map { ($1.id, $0) })
        for group in groups {
            let at = group.tasks.compactMap { index[$0.id] }
            #expect(at == at.sorted(), "clause 16.20: round \(round): expected \(group.title)'s tasks \(ids(group.tasks)) in the list's order \(seedNote(rng))")
        }
        if let other = groups.first(where: { $0.title == "Other" }) {
            #expect(groups.last?.title == "Other" && other.tasks.allSatisfy { if case .other = $0.kind { true } else { false } }, "clause 16.20: round \(round): expected Other last and holding only unknown kinds, got \(titles(groups)) \(seedNote(rng))")
        }
    }
    // Odd rounds always hold a task, so at least 75 sections are seen whatever the seed.
    #expect(sectionsSeen >= 75, "instrument fault: only \(sectionsSeen) sections were generated in 150 lists \(seedNote(rng))")
}

// clear-clause: viewer-window#16.20
@Test("viewer-window#16.20: example: choosing Tasks reads the list, a reader with no list gives .noList, and one that throws gives .failed with the reason")
func tasksSectionReads() async {
    let h = await FullHarness.tasksProject()
    #expect(h.model.tasks == .notRead, "clause 16.20: instrument fault: expected .notRead before Tasks is chosen, got \(describe(h.model.tasks))")
    await h.chooseTasks(clause: "16.20")
    #expect(h.model.tasks == .read(TaskSample.sampleList), "clause 16.20: expected .read with the reader's list, got \(describe(h.model.tasks))")
    #expect(h.evidence.taskFolders == ["/tmp/P"], "clause 16.20: expected the list read once, for /tmp/P, got \(h.evidence.taskFolders)")

    let none = await FullHarness.tasksProject(evidence: TaskSample.reader(nil))
    await none.chooseTasks(clause: "16.20")
    #expect(none.model.tasks == .noList, "clause 16.20: a reader giving no list: expected .noList, got \(describe(none.model.tasks))")

    let evidence = TaskSample.reader()
    evidence.setTasks(.failure(.unreadable("Permission denied")))
    let failing = await FullHarness.tasksProject(evidence: evidence)
    await failing.chooseTasks(clause: "16.20")
    guard case .failed(let message) = failing.model.tasks else {
        Issue.record("clause 16.20: a reader that throws .unreadable(\"Permission denied\"): expected .failed, got \(describe(failing.model.tasks))")
        return
    }
    #expect((message.title + "\n" + message.text).contains("Permission denied"), "clause 16.20: expected a message holding \"Permission denied\", got \(describe(message))")
}

// clear-clause: viewer-window#16.20
@Test("viewer-window#16.20: a list with no tasks is still .read, whatever the list holds")
func tasksEmptyListIsRead() async {
    let empty = TaskSample.list([])
    let h = await FullHarness.tasksProject(evidence: TaskSample.reader(empty))
    await h.chooseTasks(clause: "16.20")
    #expect(h.model.tasks == .read(empty), "clause 16.20: a list with no tasks: expected .read(that list), got \(describe(h.model.tasks))")
}

// clear-clause: viewer-window#16.20
@Test("viewer-window#16.20: property: whatever list the reader gives, the section shows it as read")
func tasksListProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 16100)
    for round in 0..<100 {
        let list = TaskSample.randomList(&rng)
        let h = await FullHarness.tasksProject(evidence: TaskSample.reader(list))
        await h.chooseTasks(clause: "16.20")
        #expect(h.model.tasks == .read(list), "clause 16.20: round \(round): expected .read(the reader's list of \(list.tasks.count) task(s)), got \(describe(h.model.tasks)) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#16.20
@Test("viewer-window#16.20: while the list is read for the first time the section shows that it is reading")
func tasksReading() async {
    let evidence = TaskSample.reader()
    evidence.holdTasks()
    let h = await FullHarness.tasksProject(evidence: evidence)
    h.model.sidebarMode = .tasks
    await h.waitTaskReadings(1, clause: "16.20")
    #expect(h.model.tasks == .reading, "clause 16.20: while the first reading is held: expected .reading, got \(describe(h.model.tasks))")
    evidence.releaseTasks()
    await h.waitTasks(.read(TaskSample.sampleList), clause: "16.20")
    #expect(h.model.tasks == .read(TaskSample.sampleList), "clause 16.20: once released: expected .read(the list), got \(describe(h.model.tasks))")
}

// clear-clause: viewer-window#16.20
// clear-needs: app
@Test("viewer-window#16.20: in the running app Tasks shows a section for each kind that has tasks, each under its title with its count, in the clause's order, and Nothing is outstanding for an empty list",
      .disabled("NOT RUN: needs app: with a demo CLEAR project whose clear/todo.json holds two Gate 1 tasks, a process delta to sign and a report, choose Tasks: the title Gate 1 shows with 2 and its two tasks under it, then To sign with 1 and its task, then Reports with 1 and its task; no section shows for a kind without tasks, and no heading Needs you or Needs an agent shows; add a hand check, a gate2, an observation (kind observe), a findings task, a backlog task and a task of a kind of your own (such as lint): the sections run Gate 1, Gate 2, Hand checks, To sign, Reports, Observations, Findings, Backlog, then Other, each task in the file's order; the observation shows an eye symbol, its why in grey and no button of its own (only the auditor makes an observation); with a list holding no tasks, \"Nothing is outstanding\" shows in place of the sections; while the list is read for the first time, \"Reading the list…\" shows with a progress indicator (hold the read, for example by opening a project on a slow disk, or a large clear/todo.json); for an unreadable list (break the JSON) its reason shows with a Refresh button; and in a project with no clear/todo.json, \"Refresh to list what remains to be done\" shows in grey under the line above the sections (16.15); in a copy of the project with no .git, \"Open a git clone of the project to list what remains to be done\" shows in grey under that line and no list shows, whatever its clear/todo.json holds"))
func tasksListInRunningApp() {}

// MARK: 16.18

// clear-clause: viewer-window#16.18
@Test("viewer-window#16.18: example: taskSymbol gives each kind's symbol")
func tasksSymbolExamples() {
    let expected: [(EvidenceTaskKind, String)] = [
        (.gate1, "checkmark.seal"), (.gate2, "checkmark.diamond"), (.handCheck, "hand.point.up.left"),
        (.processDelta, "signature"), (.report, "doc.text.magnifyingglass"), (.observe, "eye"), (.findings, "exclamationmark.bubble"),
        (.backlog, "tray"), (.other("lint"), "circle"),
    ]
    for (kind, symbol) in expected {
        let actual = ViewerWindowUnit.taskSymbol(kind)
        #expect(actual == symbol, "clause 16.18: taskSymbol(\(kind)): expected \"\(symbol)\", got \"\(actual)\"")
    }
}

// clear-clause: viewer-window#16.18
@Test("viewer-window#16.18: property: a kind the app doesn't know has the symbol circle, and the others agree with the clause's list")
func tasksSymbolProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 1620)
    for round in 0..<100 {
        var word = EvidenceSample.randomWord(&rng, letters: "abcdefghijklmnopqrstuvwxyz0123456789-_ ")
        if TaskSample.kindWords.contains(word) { word += "x" }
        let unknown = ViewerWindowUnit.taskSymbol(.other(word))
        #expect(unknown == "circle", "clause 16.18: round \(round): kind .other(\"\(word)\"): expected \"circle\", got \"\(unknown)\" \(seedNote(rng))")
    }
    let known: [EvidenceTaskKind] = [.gate1, .gate2, .handCheck, .processDelta, .report, .observe, .findings, .backlog]
    for kind in known {
        let actual = ViewerWindowUnit.taskSymbol(kind)
        #expect(actual == TaskOracle.symbol(kind), "clause 16.18: taskSymbol(\(kind)): expected \"\(TaskOracle.symbol(kind))\", got \"\(actual)\"")
    }
}

// clear-clause: viewer-window#16.18
@Test("viewer-window#16.18: example: taskTitle of a task with the subject \"CV-1 (a), as spec\" gives the subject, and with no subject or the subject \" \" gives its what")
func tasksTitleExample() {
    let what = "Gate 1 for CV-1 (a), as spec", subject = "CV-1 (a), as spec"
    let withSubject = ViewerWindowUnit.taskTitle(TaskSample.task("a", what: what, subject: subject))
    #expect(withSubject == subject, "clause 16.18: a task whose subject is \"\(subject)\": expected \"\(subject)\", got \"\(withSubject)\"")
    let none = ViewerWindowUnit.taskTitle(TaskSample.task("b", what: what))
    #expect(none == what, "clause 16.18: a task with no subject: expected \"\(what)\", got \"\(none)\"")
    let blank = ViewerWindowUnit.taskTitle(TaskSample.task("c", what: what, subject: " "))
    #expect(blank == what, "clause 16.18: a task whose subject is \" \": expected \"\(what)\", got \"\(blank)\"")
}

// clear-clause: viewer-window#16.18
@Test("viewer-window#16.18: a subject of only white space, of any kind, gives the what; an empty one too; a subject with any other character, spaces around it included, is kept whole")
func tasksTitleBoundaries() {
    let what = "the what"
    for blank in ["", " ", "  ", "\t", "\n", "\r\n", " \t\n ", "\u{A0}", "\u{2003}"] {
        let actual = ViewerWindowUnit.taskTitle(TaskSample.task("b", what: what, subject: blank))
        #expect(actual == what, "clause 16.18: a subject of white space only (\(blank.debugDescription)): expected \"\(what)\", got \(actual.debugDescription)")
    }
    for subject in [" x", "x ", " x ", "a b", "\tx\n", ".", "0", "é", "🙂", "CV-1 (a), as spec"] {
        let actual = ViewerWindowUnit.taskTitle(TaskSample.task("s", what: what, subject: subject))
        #expect(actual == subject, "clause 16.18: a subject with text (\(subject.debugDescription)): expected it whole, got \(actual.debugDescription)")
    }
}

// clear-clause: viewer-window#16.18
@Test("viewer-window#16.18: property: taskTitle is a task's subject, or its what when it has no subject or one of only white space")
func tasksTitleProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 1621)
    let pieces = ["", " ", "\t", "\n", "a", "CV-1", "é", "(a), as spec", "🙂", "-", "Gate 1 for"]
    var subjectsUsed = 0, whatsUsed = 0
    for round in 0..<200 {
        let what = "what " + (0..<Int.random(in: 0...3, using: &rng)).map { _ in pieces.randomElement(using: &rng)! }.joined()
        // A quarter of the rounds have no subject and a quarter a subject with text, so that whatever the seed there are at
        // least 50 of each; the rest are drawn.
        let drawn: String? = Int.random(in: 0...4, using: &rng) == 0 ? nil
            : (0..<Int.random(in: 0...4, using: &rng)).map { _ in pieces.randomElement(using: &rng)! }.joined()
        let subject: String? = round % 4 == 0 ? nil : round % 4 == 1 ? "s" + (drawn ?? "") : drawn
        let task = TaskSample.task("t", Bool.random(using: &rng) ? .person : .agent, .gate1, what: what, subject: subject)
        let expected = TaskOracle.title(task)
        let actual = ViewerWindowUnit.taskTitle(task)
        if expected == what { whatsUsed += 1 } else { subjectsUsed += 1 }
        #expect(actual == expected, "clause 16.18: round \(round): subject \(describe(subject as Any)), what \(what.debugDescription): expected \(expected.debugDescription), got \(actual.debugDescription) \(seedNote(rng))")
    }
    #expect(subjectsUsed > 20 && whatsUsed > 20, "instrument fault: \(subjectsUsed) rounds gave a subject and \(whatsUsed) the what \(seedNote(rng))")
}

// clear-clause: viewer-window#16.18
@Test("viewer-window#16.18: taskTitle is the subject or the what of the task whatever its other fields hold, and changes nothing about the task")
func tasksTitleIgnoresOtherFields() {
    var rng = SplitMix64.fromEnvironment(offset: 1622)
    for round in 0..<100 {
        let task = TaskSample.randomTask(&rng, round)
        let expected = TaskOracle.title(task)
        let actual = ViewerWindowUnit.taskTitle(task)
        #expect(actual == expected, "clause 16.18: round \(round): task \(task.id) (kind \(task.kind), subject \(describe(task.subject as Any)), what \(task.what.debugDescription)): expected \(expected.debugDescription), got \(actual.debugDescription) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#16.18
// clear-needs: app
@Test("viewer-window#16.18: in the running app a task's row shows its symbol, its subject, its why in grey, and its command cut in the middle, with the whole command as its help tag",
      .disabled("NOT RUN: needs app: with a demo CLEAR project holding a Gate 1 task with a command, choose Tasks: the row shows the seal symbol, its subject (such as \"CV-1 (demo), as spec\", without \"Gate 1 for\"), its why in grey under it, and its command under that in a monospaced font on one line; edit clear/todo.json so that the task has no subject, then a subject of only spaces, and refresh or reopen the project: the row shows the task's what (such as \"Gate 1 for CV-1 (demo), as spec\") in both cases; make the sidebar narrow: the command is cut in the middle (an ellipsis between its start and its end); hovering the command shows the whole command as its help tag; a task with no command shows no command line; a task of the kind observe shows an eye, the symbol \"eye\", where the other rows show their kind's symbol"))
func tasksRowLook() {}

// clear-clause: viewer-window#16.20
@Test("viewer-window#16.20: example: a reader that says the folder holds no git repository gives .noRepository, whatever list it would give, and one that says it does gives the list")
func tasksNoRepository() async {
    let evidence = TaskSample.reader()
    evidence.setHoldsRepository(false)
    let h = await FullHarness.tasksProject(evidence: evidence)
    await h.chooseTasks(clause: "16.20")
    #expect(h.model.tasks == .noRepository, "clause 16.20: a reader that says /tmp/P holds no git repository, though it would give a list: expected .noRepository, got \(describe(h.model.tasks))")
    #expect(evidence.repositoryQuestions.last == "/tmp/P", "clause 16.20: expected the reader asked about /tmp/P, got \(evidence.repositoryQuestions)")

    let failing = TaskSample.reader()
    failing.setTasks(.failure(.unreadable("Permission denied")))
    failing.setHoldsRepository(false)
    let f = await FullHarness.tasksProject(evidence: failing)
    await f.chooseTasks(clause: "16.20")
    #expect(f.model.tasks == .noRepository, "clause 16.20: no git repository, and a list that would be unreadable: expected .noRepository, got \(describe(f.model.tasks))")

    let none = TaskSample.reader(nil)
    none.setHoldsRepository(false)
    let n = await FullHarness.tasksProject(evidence: none)
    await n.chooseTasks(clause: "16.20")
    #expect(n.model.tasks == .noRepository, "clause 16.20: no git repository, and no list: expected .noRepository (not .noList), got \(describe(n.model.tasks))")

    let holds = await FullHarness.tasksProject()
    await holds.chooseTasks(clause: "16.20")
    #expect(holds.model.tasks == .read(TaskSample.sampleList), "clause 16.20: a reader that says the folder holds a git repository: expected .read with the list, got \(describe(holds.model.tasks))")
}

// clear-clause: viewer-window#16.20
@Test("viewer-window#16.20: opening a folder that holds no git repository in a window showing Tasks replaces the list read last with .noRepository, and one that holds one shows its list")
func tasksNoRepositoryOnOpening() async {
    let evidence = TaskSample.reader()
    let h = await FullHarness.tasksProject(evidence: evidence)
    await h.chooseTasks(clause: "16.20")
    #expect(h.model.tasks == .read(TaskSample.sampleList), "clause 16.20: instrument fault: expected the list of /tmp/P, got \(describe(h.model.tasks))")
    evidence.setHoldsRepository(false)
    await h.openFolder(url("/tmp/R"), files: TaskSample.files)
    await h.waitTasks(.noRepository, clause: "16.20")
    #expect(h.model.tasks == .noRepository, "clause 16.20: /tmp/R opened with no git repository: expected .noRepository, got \(describe(h.model.tasks))")
    evidence.setHoldsRepository(true)
    await h.openFolder(url("/tmp/P"), files: TaskSample.files)
    await h.waitTasks(.read(TaskSample.sampleList), clause: "16.20")
    #expect(h.model.tasks == .read(TaskSample.sampleList), "clause 16.20: /tmp/P opened again, holding a git repository: expected the list, got \(describe(h.model.tasks))")
}

// clear-clause: viewer-window#16.20
// clear-needs: app
@Test("viewer-window#16.20: in the running app, a copy of a demo CLEAR project with no .git shows Open a git clone of the project to list what remains to be done under the line, and no list, whatever its clear/todo.json holds",
      .disabled("NOT RUN: needs app: choose Tasks for a copy of a demo CLEAR project with its .git removed, whose clear/todo.json holds tasks: under the line \"No git repository\" (16.15) the text \"Open a git clone of the project to list what remains to be done\" shows in grey, with no section and no task and no \"Nothing is outstanding\"; delete the copy's clear/todo.json: the same text shows; open the project's own clone (with .git) in the window: the list shows"))
func tasksNoRepositoryText() {}

// MARK: 16.15

private func expectedNote(_ list: EvidenceTaskList?) -> ViewerEvidenceLabel {
    guard let list else {
        return ViewerEvidenceLabel(text: "No list yet", help: "Refresh to write the list with clear/bin/clear todo", tone: .quiet)
    }
    if list.isOutOfDate {
        return ViewerEvidenceLabel(text: "Out of date", help: "Files or branches have changed since clear/bin/clear todo wrote this list at \(list.writtenAt). Refresh to bring it up to date.", tone: .warning)
    }
    return ViewerEvidenceLabel(text: "Up to date", help: "Written by clear/bin/clear todo at \(list.writtenAt)", tone: .quiet)
}

// clear-clause: viewer-window#16.15
@Test("viewer-window#16.15: example: tasksListNote says Up to date, Out of date or No list yet, with its colour and help tag")
func tasksNoteExamples() {
    let at = "2026-12-08T21:04:05Z"
    let upToDate = ViewerWindowUnit.tasksListNote(TaskSample.list([p1], outOfDate: false, writtenAt: at))
    let want1 = ViewerEvidenceLabel(text: "Up to date", help: "Written by clear/bin/clear todo at 2026-12-08T21:04:05Z", tone: .quiet)
    #expect(upToDate == want1, "clause 16.15: a list not out of date: expected \(describe(want1)), got \(describe(upToDate))")
    let outOfDate = ViewerWindowUnit.tasksListNote(TaskSample.list([p1], outOfDate: true, writtenAt: at))
    let want2 = ViewerEvidenceLabel(text: "Out of date", help: "Files or branches have changed since clear/bin/clear todo wrote this list at 2026-12-08T21:04:05Z. Refresh to bring it up to date.", tone: .warning)
    #expect(outOfDate == want2, "clause 16.15: an out of date list: expected \(describe(want2)), got \(describe(outOfDate))")
    let none = ViewerWindowUnit.tasksListNote(nil)
    let want3 = ViewerEvidenceLabel(text: "No list yet", help: "Refresh to write the list with clear/bin/clear todo", tone: .quiet)
    #expect(none == want3, "clause 16.15: no list: expected \(describe(want3)), got \(describe(none))")
}

// clear-clause: viewer-window#16.15
@Test("viewer-window#16.15: property: for any list the note says how current it is, with its written_at in the help tag, whatever the tasks")
func tasksNoteProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 1630)
    for round in 0..<100 {
        let list = TaskSample.randomList(&rng)
        let actual = ViewerWindowUnit.tasksListNote(list)
        let expected = expectedNote(list)
        #expect(actual == expected, "clause 16.15: round \(round): list written at \(list.writtenAt), out of date \(list.isOutOfDate): expected \(describe(expected)), got \(describe(actual)) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#16.15
// clear-needs: app
@Test("viewer-window#16.15: in the running app, in a demo CLEAR project that isn't allowed, a spec edited in another app makes the line say Out of date in orange, with the Refresh button at its end",
      .disabled("NOT RUN: needs app: with Tasks shown for a demo CLEAR project whose list is up to date and that isn't allowed to run clear (16.10), the line above the sections reads \"Up to date\" in grey, with a Refresh button at its end; hovering the line shows \"Written by clear/bin/clear todo at <written_at>\"; edit a spec in another app and come back to the window: the line reads \"Out of date\" in orange, with the Refresh button, and hovering it shows \"Files or branches have changed since clear/bin/clear todo wrote this list at <written_at>. Refresh to bring it up to date.\"; with a project that has no clear/todo.json the line reads \"No list yet\" in grey, with the Refresh button, and its help tag reads \"Refresh to write the list with clear/bin/clear todo\"; in each of the three states the Refresh button shows an arrow going round (the symbol arrow.clockwise) and hovering it shows the help tag \"Refresh the list with clear/bin/clear todo\""))
func tasksNoteInRunningApp() {}

// clear-clause: viewer-window#16.15
// clear-needs: app
@Test("viewer-window#16.15: in the running app, while the list is being refreshed the line says Updating… in grey with a small progress indicator in place of the Refresh button",
      .disabled("NOT RUN: needs app: in an allowed demo CLEAR project, click Refresh: the line reads \"Updating…\" in grey with a small progress indicator where the button was, until the list has been read, and hovering the line shows \"Bringing the list up to date with clear/bin/clear todo\"; click Refresh and, at once, Refresh again from another window of the same project, or set the list to refresh while an action runs (16.13): the line shows \"Updating…\" while the refresh waits its turn, with no button to click, and no second run starts; then the line and the button show again (the model's isRefreshingTasks is tested in TasksRefreshTests)"))
func tasksNoteUpdatingInRunningApp() {}

// clear-clause: viewer-window#16.15
// clear-needs: app
@Test("viewer-window#16.15: in the running app, Must not: the line above the sections isn't a row: it can't be selected or shown, and the arrow keys pass over it",
      .disabled("NOT RUN: needs app: click the line above the sections (Up to date, Out of date, No list yet or Updating…): no row is selected and nothing is shown; click the first task and press Up: the selection stays on the first task, it doesn't move to the line"))
func tasksNoteIsNotARow() {}

// clear-clause: viewer-window#16.15
// clear-needs: app
@Test("viewer-window#16.15: in the running app, in a copy of a demo CLEAR project with no .git, the line says No git repository in grey, with its help tag and no Refresh button",
      .disabled("NOT RUN: needs app (contract gap: tasksListNote takes a list, so the line's words, help tag and missing button for a folder with no git repository are the view's): open a copy of a demo CLEAR project with its .git removed and choose Tasks: the line above the sections reads \"No git repository\" in grey, with no Refresh button at its end and no progress indicator; hovering it shows \"The opened folder holds no .git, so clear/bin/clear can't list what remains to be done\"; open the project's own clone instead: the line reads Up to date, Out of date or No list yet, with the Refresh button"))
func tasksNoteNoRepository() {}

// MARK: 16.4

private func uniquePasteboard() -> NSPasteboard { NSPasteboard.withUniqueName() }

// clear-clause: viewer-window#16.4
@Test("viewer-window#16.4: example: copyCommand puts the command on a pasteboard holding other text, as plain text and nothing else")
func tasksCopyCommand() {
    let board = uniquePasteboard()
    defer { board.releaseGlobally() }
    board.clearContents()
    board.setString("other text", forType: .string)
    board.setString("<b>other</b>", forType: .html)
    #expect(board.string(forType: .string) == "other text", "clause 16.4: instrument fault: expected the test's own pasteboard to hold \"other text\", got \(describe(board.string(forType: .string) as Any))")
    ViewerWindowUnit.copyCommand("clear/bin/clear todo", to: board)
    #expect(board.string(forType: .string) == "clear/bin/clear todo", "clause 16.4: expected the string \"clear/bin/clear todo\", got \(describe(board.string(forType: .string) as Any))")
    #expect(board.pasteboardItems?.first?.types == [.string], "clause 16.4: expected the one item to hold plain text and nothing else, got types \(describe(board.pasteboardItems?.first?.types as Any))")
    #expect(board.pasteboardItems?.count == 1, "clause 16.4: expected one item, got \(describe(board.pasteboardItems?.count as Any))")
}

// clear-clause: viewer-window#16.4
@Test("viewer-window#16.4: copyCommand on an empty pasteboard, and twice in a row, holds the last command only")
func tasksCopyCommandTwice() {
    let board = uniquePasteboard()
    defer { board.releaseGlobally() }
    ViewerWindowUnit.copyCommand(TaskSample.gate1Command, to: board)
    #expect(board.string(forType: .string) == TaskSample.gate1Command, "clause 16.4: an empty pasteboard: expected \"\(TaskSample.gate1Command)\", got \(describe(board.string(forType: .string) as Any))")
    ViewerWindowUnit.copyCommand("clear/bin/clear todo", to: board)
    #expect(board.string(forType: .string) == "clear/bin/clear todo", "clause 16.4: a second copy: expected \"clear/bin/clear todo\", got \(describe(board.string(forType: .string) as Any))")
    #expect(board.pasteboardItems?.count == 1 && board.pasteboardItems?.first?.types == [.string], "clause 16.4: a second copy: expected one item of plain text, got \(describe(board.pasteboardItems?.count as Any)) item(s) of \(describe(board.pasteboardItems?.first?.types as Any))")
}

// clear-clause: viewer-window#16.4
@Test("viewer-window#16.4: property: any command is put on the pasteboard whole, in place of whatever it held")
func tasksCopyCommandProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 1640)
    let pieces = ["clear/bin/clear", "approve", "--spec", "a b", "CV-12", "\"quoted\"", "é", "日本", "😀", "'", "$HOME", "&&", "--as", "x\ty", "line\nbreak"]
    for round in 0..<100 {
        let board = uniquePasteboard()
        defer { board.releaseGlobally() }
        board.clearContents()
        board.setString(EvidenceSample.randomWord(&rng), forType: .string)
        if Bool.random(using: &rng) { board.setString("rich", forType: .rtf) }
        let command = (0..<Int.random(in: 1...6, using: &rng)).map { _ in pieces.randomElement(using: &rng)! }.joined(separator: " ")
        ViewerWindowUnit.copyCommand(command, to: board)
        #expect(board.string(forType: .string) == command, "clause 16.4: round \(round): expected the string \(describe(command)), got \(describe(board.string(forType: .string) as Any)) \(seedNote(rng))")
        #expect(board.pasteboardItems?.count == 1 && board.pasteboardItems?.first?.types == [.string], "clause 16.4: round \(round): expected one item of only plain text, got \(describe(board.pasteboardItems?.first?.types as Any)) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#16.4
// clear-needs: app
@Test("viewer-window#16.4: in the running app a copy button and Copy Command put the whole command on the general pasteboard, and a task with no command has neither",
      .disabled("NOT RUN: needs app: with Tasks shown for a demo CLEAR project, click a task's copy button, then paste in Terminal: its whole command; choose Copy Command from the task's shortcut menu (right-click or Control-click), then paste: the same command; nothing is run by the copy; a task with a command shows a copy button and Copy Command; a task with no command shows no copy button and no Copy Command in its menu; a task with neither a command nor an action has no shortcut menu"))
func tasksCopyInRunningApp() {}

// clear-clause: viewer-window#16.4
// clear-needs: app
@Test("viewer-window#16.4: in the running app, after a click the copy button shows a green checkmark in place of its symbol, with the help tag Copied, for 1.5 seconds, then its symbol again",
      .disabled("NOT RUN: needs app (contract gap: the copy button's checkmark, its help tag and its timing are the view's; the contract gives only copyCommand(_:to:), no state for the button): with Tasks shown for a demo CLEAR project, click a task's copy button: at once the symbol (doc.on.doc or the copy symbol) is replaced by a green checkmark, hovering it shows the help tag \"Copied\" (and before the click and after the checkmark, the help tag it had before); about 1.5 seconds later (time it with a screen recording, frame by frame) the copy symbol is back with its earlier help tag; only the clicked task's button changes, and the other tasks' buttons keep their symbol"))
func tasksCopyCheckmark() {}

// clear-clause: viewer-window#16.4
// clear-needs: app
@Test("viewer-window#16.4: in the running app, a second click on the copy button within the 1.5 seconds copies again and keeps the checkmark for 1.5 seconds from that click",
      .disabled("NOT RUN: needs app (contract gap: the copy button's checkmark and timing are the view's): click a task's copy button, copy other text elsewhere, and click the button again after about 1 second: pasting in Terminal gives the task's command again; the checkmark does not go back to the copy symbol 1.5 seconds after the first click but stays until 1.5 seconds after the second (time it with a screen recording), then the copy symbol returns once; click it a third time just after the symbol has returned: the checkmark shows again for 1.5 seconds"))
func tasksCopyCheckmarkSecondClick() {}

// clear-clause: viewer-window#16.4
// clear-needs: app
@Test("viewer-window#16.4: in the running app, VoiceOver says Copied after a click on the copy button",
      .disabled("NOT RUN: needs app (contract gap: VoiceOver's announcement is the view's): turn VoiceOver on (Command-F5), with Tasks shown for a demo CLEAR project, click a task's copy button with the VoiceOver cursor or the pointer: VoiceOver says \"Copied\"; a second click within the 1.5 seconds says it again; Copy Command from the shortcut menu is not required to say it"))
func tasksCopyAnnouncesCopied() {}

// clear-clause: viewer-window#16.4
// clear-needs: app
@Test("viewer-window#16.4: in the running app, Copy Command in the shortcut menu copies the command and shows no checkmark on the task's copy button",
      .disabled("NOT RUN: needs app (contract gap: the button's checkmark is the view's): with Tasks shown for a demo CLEAR project, choose Copy Command from a task's shortcut menu (right-click or Control-click), watching its copy button: nothing changes on the button, no checkmark shows at any moment (screen recording), and pasting in Terminal gives the task's whole command"))
func tasksCopyCommandMenuNoCheckmark() {}
