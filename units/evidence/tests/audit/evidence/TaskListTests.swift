import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 6.5: the remaining tasks list.
@Suite("evidence#6.5")
struct TaskListTests {
    /// The clause's first Example (its text wraps inside two strings, which JSON doesn't allow, so those are joined
    /// with a space as the clause's own words are).
    static let exampleJSON = """
    {"format": 1, "written_at": "2026-12-08T21:04:05Z", "tasks": [{"id": "gate1 CV-1 a spec", "for": "person",
    "kind": "gate1", "spec": "a", "ticket": "CV-1", "path": "specs/a/deltas/CV-1-add.md",
    "what": "Gate 1 for CV-1 (a), as spec", "subject": "CV-1 (a), as spec", "why": "No Gate 1 approval as spec",
    "command": "clear/bin/clear approve CV-1 --spec a --as spec --gate 1"},
    {"id": "report a", "for": "agent", "kind": "report", "spec": "a", "clause": null, "subject": 7,
    "what": "A report for a", "why": "Changed since its report: evidence"}]}
    """

    static let exampleTasks = [
        EvidenceTask(id: "gate1 CV-1 a spec", waitsOn: .person, kind: .gate1, what: "Gate 1 for CV-1 (a), as spec", subject: "CV-1 (a), as spec", why: "No Gate 1 approval as spec",
                     spec: "a", ticket: "CV-1", clause: nil, path: "specs/a/deltas/CV-1-add.md",
                     command: "clear/bin/clear approve CV-1 --spec a --as spec --gate 1"),
        EvidenceTask(id: "report a", waitsOn: .agent, kind: .report, what: "A report for a", why: "Changed since its report: evidence",
                     spec: "a", ticket: nil, clause: nil, path: nil, command: nil),
    ]

    func reason(_ result: Result<EvidenceTaskList?, EvidenceError>) -> String? {
        if case .failure(.unreadable(let why)) = result { return why }
        return nil
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: example: the list of two tasks is read as written")
    func exampleList() async throws {
        #expect(TaskListOracle.read(Data(Self.exampleJSON.utf8)) == .list(writtenAt: "2026-12-08T21:04:05Z", tasks: Self.exampleTasks),
                "instrument fault: the oracle didn't read the clause's example as the clause says")
        let p = Project()
        p.writeTodo(Self.exampleJSON)
        let list = try await p.list()
        #expect(list.writtenAt == "2026-12-08T21:04:05Z", "clause 6.5: expected written at 2026-12-08T21:04:05Z, got \(list.writtenAt)")
        #expect(list.tasks.count == 2, "clause 6.5: expected two tasks, got \(list.tasks.count)")
        for (got, want) in zip(list.tasks, Self.exampleTasks) {
            #expect(got == want, "clause 6.5: expected \(want), got \(got)")
        }
        // The same without the line breaks the clause's text has inside two strings.
        let again = Project()
        again.writeTodo(Self.exampleJSON.replacingOccurrences(of: "\n", with: " "))
        let second = try await again.list()
        #expect(second.tasks == Self.exampleTasks, "clause 6.5: expected the same two tasks from the list on one line, got \(second.tasks)")
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: example: a task whose kind is lint has the kind lint, as written")
    func exampleOtherKind() async throws {
        let p = Project()
        p.writeTodo(Tasks.list([TaskModel(id: "x", forWord: "agent", kind: "lint")]))
        let list = try await p.list()
        #expect(list.tasks.first?.kind == .other("lint"), "clause 6.5: expected .other(\"lint\"), got \(String(describing: list.tasks.first?.kind))")
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: example: no clear/todo.json gives no list")
    func exampleNoFile() async throws {
        let p = Project()
        let result = await p.tasksResult()
        #expect(result == .success(nil), "clause 6.5: expected no list (nil) for a project without clear/todo.json, got \(result)")
        // Not a file of another name, nor one in another place.
        p.write("clear/todo.txt", "x")
        p.write("docs/clear/todo.json", Tasks.list([TaskModel(id: "x")]))
        p.write("todo.json", Tasks.list([TaskModel(id: "x")]))
        let still = await p.tasksResult()
        #expect(still == .success(nil), "clause 6.5: expected no list when only other files hold one, got \(still)")
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: a folder that isn't a CLEAR project is said so, as for the index, with or without a clear/todo.json")
    func notAProject() async throws {
        for withFile in [false, true] {
            let p = Project(rules: false)
            if withFile { p.writeTodo(Tasks.list([TaskModel(id: "x")])) }
            let indexError = await errorOf { () async throws(EvidenceError) -> EvidenceIndex in try await makeReader().index(of: p.root) }
            #expect(indexError == .notACLEARProject, "instrument fault: expected the index to say .notACLEARProject, got \(String(describing: indexError))")
            let result = await p.tasksResult()
            #expect(result == .failure(.notACLEARProject), "clause 6.5: expected .notACLEARProject for a folder without clear/rules.md (clear/todo.json present: \(withFile)), got \(result)")
        }
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: example: the text { can't be read, with a reason")
    func exampleBrokenJSON() async throws {
        let p = Project()
        p.writeTodo("{")
        let why = reason(await p.tasksResult())
        #expect(why?.isEmpty == false, "clause 6.5: expected .unreadable with a reason for the text {, got \(String(describing: why))")
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: example: format 2 can't be read, with a reason naming format 2")
    func exampleFormat2() async throws {
        let p = Project()
        p.writeTodo("{\"format\": 2, \"written_at\": \"x\", \"tasks\": []}")
        let why = reason(await p.tasksResult())
        #expect(why?.contains("2") == true, "clause 6.5: expected .unreadable with a reason naming format 2, got \(String(describing: why))")
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: example: a task whose for is team, or two tasks whose id is a, can't be read")
    func exampleTeamAndDuplicates() async throws {
        let team = Project()
        team.writeTodo(Tasks.list([TaskModel(id: "a", forWord: "team")]))
        let one = reason(await team.tasksResult())
        #expect(one?.isEmpty == false, "clause 6.5: expected .unreadable with a reason for a task whose for is team, got \(String(describing: one))")
        let twice = Project()
        twice.writeTodo(Tasks.list([TaskModel(id: "a"), TaskModel(id: "a", forWord: "agent", kind: "report")]))
        let two = reason(await twice.tasksResult())
        #expect(two?.isEmpty == false, "clause 6.5: expected .unreadable with a reason for two tasks with id a, got \(String(describing: two))")
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: a file that can't be read, isn't UTF-8 or isn't JSON can't be read")
    func unreadableFiles() async throws {
        let texts: [(String, Data)] = [
            ("an empty file", Data()), ("spaces only", Data("   \n".utf8)), ("an unclosed object", Data("{\"format\": 1".utf8)),
            ("a list cut short", Data(String(Tasks.list([TaskModel(id: "x")]).dropLast(8)).utf8)),
            ("a trailing comma", Data("{\"format\": 1, \"written_at\": \"x\", \"tasks\": [],}".utf8)),
            ("text after the object", Data((Tasks.list([TaskModel(id: "x")]) + "{}").utf8)),
            ("single quotes", Data("{'format': 1, 'written_at': 'x', 'tasks': []}".utf8)),
            ("a comment", Data("// x\n{\"format\": 1, \"written_at\": \"x\", \"tasks\": []}".utf8)),
            ("plain text", Data("nothing to do".utf8)),
            ("a byte that isn't UTF-8 inside a string", Data([UInt8]("{\"format\": 1, \"written_at\": \"x".utf8) + [0xFF, 0xFE] + [UInt8]("\", \"tasks\": []}".utf8))),
            ("UTF-16", Data("{\"format\": 1, \"written_at\": \"x\", \"tasks\": []}".data(using: .utf16)!)),
            ("random bytes", Data((0..<64).map { UInt8(truncatingIfNeeded: $0 &* 37 &+ 200) })),
        ]
        for (label, data) in texts {
            let p = Project()
            p.write(p.todoPath, data: data)
            let result = await p.tasksResult()
            #expect(reason(result)?.isEmpty == false, "clause 6.5: expected .unreadable with a reason for \(label), got \(result)")
        }
        // A todo.json that is a folder can't be read.
        let folder = Project()
        folder.write("clear/todo.json/inside.txt", "x")
        let asFolder = await folder.tasksResult()
        #expect(reason(asFolder)?.isEmpty == false, "clause 6.5: expected .unreadable with a reason for a clear/todo.json that is a folder, got \(asFolder)")
        // A file its owner may not read.
        let locked = Project()
        locked.writeTodo(Tasks.list([TaskModel(id: "x")]))
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: locked.url(locked.todoPath).path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: locked.url(locked.todoPath).path) }
        if FileManager.default.isReadableFile(atPath: locked.url(locked.todoPath).path) {
            Issue.record("instrument fault: a file with permissions 000 is readable here, so the unreadable-file check can't be made")
        } else {
            let result = await locked.tasksResult()
            #expect(reason(result)?.isEmpty == false, "clause 6.5: expected .unreadable with a reason for a clear/todo.json that can't be read, got \(result)")
        }
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: a list whose format isn't 1, or that has no written_at string or no tasks array, can't be read")
    func unreadableHeader() async throws {
        let ok = TaskModel(id: "x").object()
        func attempt(_ label: String, _ text: String, naming: String? = nil) async {
            let p = Project()
            p.writeTodo(text)
            let result = await p.tasksResult()
            let why = reason(result)
            #expect(why?.isEmpty == false, "clause 6.5: expected .unreadable with a reason for \(label), got \(result)")
            if let naming { #expect(why?.contains(naming) == true, "clause 6.5: expected the reason for \(label) to name \(naming), got \(String(describing: why))") }
        }
        await attempt("format 0", Tasks.json(format: 0, tasks: [ok]), naming: "0")
        await attempt("format 2", Tasks.json(format: 2, tasks: [ok]), naming: "2")
        await attempt("format 11", Tasks.json(format: 11, tasks: [ok]), naming: "11")
        await attempt("format 3", Tasks.json(format: 3, tasks: [ok]), naming: "3")
        await attempt("no format", Tasks.json(format: nil, tasks: [ok]))
        await attempt("format as the text 1", Tasks.json(format: "1", tasks: [ok]))
        await attempt("format null", Tasks.json(format: NSNull(), tasks: [ok]))
        await attempt("no written_at", Tasks.json(writtenAt: nil, tasks: [ok]))
        await attempt("written_at a number", Tasks.json(writtenAt: 20261208, tasks: [ok]))
        await attempt("written_at null", Tasks.json(writtenAt: NSNull(), tasks: [ok]))
        await attempt("written_at a list", Tasks.json(writtenAt: ["2026-12-08T21:04:05Z"], tasks: [ok]))
        await attempt("no tasks", Tasks.json(tasks: nil))
        await attempt("tasks null", Tasks.json(tasks: NSNull()))
        await attempt("tasks an object", Tasks.json(tasks: ["a": ok]))
        await attempt("tasks a string", Tasks.json(tasks: "x"))
        await attempt("a list as the whole file", "[]")
        await attempt("a string as the whole file", "\"x\"")
        await attempt("null as the whole file", "null")
        await attempt("an empty object", "{}")
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: a task without an id, for, kind, what or why string, with another for, or with an id another task has, can't be read")
    func unreadableTasks() async throws {
        let ok = TaskModel(id: "x").object()
        func attempt(_ label: String, _ tasks: [Any]) async {
            let p = Project()
            p.writeTodo(Tasks.json(tasks: tasks))
            let result = await p.tasksResult()
            #expect(reason(result)?.isEmpty == false, "clause 6.5: expected .unreadable with a reason for \(label), got \(result)")
        }
        for key in ["id", "for", "kind", "what", "why"] {
            var without = ok
            without[key] = nil
            await attempt("a task with no \(key)", [without])
            for (what, value) in [("a number", 5 as Any), ("null", NSNull() as Any), ("a list", ["x"] as Any), ("an object", ["k": "v"] as Any), ("true", true as Any)] {
                var wrong = ok
                wrong[key] = value
                await attempt("a task whose \(key) is \(what)", [wrong])
            }
            // The bad task among good ones, first or last.
            var other = TaskModel(id: "y").object()
            other[key] = nil
            await attempt("a good task then a task with no \(key)", [ok, other])
            await attempt("a task with no \(key) then a good task", [other, ok])
        }
        for word in ["team", "Person", "AGENT", "", " person", "person ", "agents", "human"] {
            var odd = ok
            odd["for"] = word
            await attempt("a task whose for is \(word.debugDescription)", [odd])
        }
        await attempt("a task that is a number", [ok, 5])
        await attempt("a task that is null", [ok, NSNull()])
        await attempt("a task that is a list", [ok, [ok]])
        await attempt("two tasks with the id a", [TaskModel(id: "a").object(), TaskModel(id: "b").object(), TaskModel(id: "a", forWord: "agent", kind: "report", what: "w", why: "v").object()])
        await attempt("two identical tasks", [ok, ok])
        await attempt("two tasks with the empty id", [TaskModel(id: "").object(), TaskModel(id: "").object()])
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: ids that differ only in case, spacing or in a trailing character are different ids")
    func nearDuplicateIds() async throws {
        let ids = ["a", "A", "a ", " a", "a\n", "é", "a.", "report a", "report  a"]
        let p = Project()
        p.writeTodo(Tasks.list(ids.map { TaskModel(id: $0) }))
        let list = try await p.list()
        #expect(list.tasks.map(\.id) == ids, "clause 6.5: expected every id kept as written in the file's order \(ids), got \(list.tasks.map(\.id))")
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: an optional field that isn't a string, or is null or missing, is nil; an empty string is kept")
    func optionalFields() async throws {
        let p = Project()
        let base = TaskModel(id: "x").object()
        func task(_ id: String, _ extra: [String: Any]) -> [String: Any] {
            var t = base
            t["id"] = id
            for (k, v) in extra { t[k] = v }
            return t
        }
        p.writeTodo(Tasks.json(tasks: [
            task("numbers", ["subject": 7, "spec": 5, "ticket": 1.5, "clause": 16.1, "path": 0, "command": -1]),
            task("nulls", ["subject": NSNull(), "spec": NSNull(), "ticket": NSNull(), "clause": NSNull(), "path": NSNull(), "command": NSNull()]),
            task("containers", ["subject": ["a"], "spec": ["a"], "ticket": ["k": "v"], "clause": [], "path": [String: Any](), "command": [["x"]]]),
            task("booleans", ["subject": true, "spec": true, "ticket": false, "clause": true, "path": false, "command": true]),
            task("empties", ["subject": "", "spec": "", "ticket": "", "clause": "", "path": "", "command": ""]),
            task("missing", [:]),
        ]))
        let list = try await p.list()
        let none = { (id: String) in EvidenceTask(id: id, waitsOn: .person, kind: .gate1, what: "What", why: "Why", spec: nil, ticket: nil, clause: nil, path: nil, command: nil) }
        let empties = EvidenceTask(id: "empties", waitsOn: .person, kind: .gate1, what: "What", subject: "", why: "Why", spec: "", ticket: "", clause: "", path: "", command: "")
        let want = [none("numbers"), none("nulls"), none("containers"), none("booleans"), empties, none("missing")]
        #expect(list.tasks.count == want.count, "clause 6.5: expected \(want.count) tasks, got \(list.tasks.count)")
        for (got, expected) in zip(list.tasks, want) {
            #expect(got == expected, "clause 6.5: expected \(expected), got \(got)")
        }
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: each of the eight kinds, observe among them, is read as itself, and any other word, in any case, as written")
    func kinds() async throws {
        let known: [(String, EvidenceTaskKind)] = [("gate1", .gate1), ("gate2", .gate2), ("handcheck", .handCheck), ("process", .processDelta),
                                                   ("report", .report), ("observe", .observe), ("findings", .findings), ("backlog", .backlog)]
        let others = ["lint", "Gate1", "GATE2", "handCheck", "hand-check", "gate 1", "", " report", "report ", "process delta", "reports", "gate3", "é",
                      "Observe", "OBSERVE", " observe", "observe ", "observed", "observation", "observe a#1.1"]
        let p = Project()
        p.writeTodo(Tasks.list(known.map { TaskModel(id: $0.0, kind: $0.0) } + others.enumerated().map { TaskModel(id: "o\($0.offset)", kind: $0.element) }))
        let list = try await p.list()
        let want = known.map(\.1) + others.map { EvidenceTaskKind.other($0) }
        #expect(list.tasks.map(\.kind) == want, "clause 6.5: expected the kinds \(want), got \(list.tasks.map(\.kind))")
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: for is person or agent")
    func owners() async throws {
        let p = Project()
        p.writeTodo(Tasks.list([TaskModel(id: "1", forWord: "person"), TaskModel(id: "2", forWord: "agent"), TaskModel(id: "3", forWord: "agent"), TaskModel(id: "4", forWord: "person")]))
        let list = try await p.list()
        #expect(list.tasks.map(\.waitsOn) == [.person, .agent, .agent, .person], "clause 6.5: expected [person, agent, agent, person], got \(list.tasks.map(\.waitsOn))")
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: written_at is kept as written, not read as a date; a list with no tasks is a list")
    func writtenAtAndEmptyList() async throws {
        for text in ["x", "", "2026-12-08T21:04:05Z", "2026-12-08 21:04:05", "yesterday", " 2026-12-08T21:04:05Z ", "2026-12-08T21:04:05.123+01:00"] {
            let p = Project()
            p.writeTodo(Tasks.list([], writtenAt: text))
            let list = try await p.list()
            #expect(list.writtenAt == text, "clause 6.5: expected written_at \(text.debugDescription) as written, got \(list.writtenAt.debugDescription)")
            #expect(list.tasks.isEmpty, "clause 6.5: expected no tasks, got \(list.tasks)")
        }
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: strings are kept exactly: escapes read, spaces, line breaks, quotes and non-ASCII text untouched")
    func stringsKeptExactly() async throws {
        let strings = ["", " ", "  two  spaces  ", "line\nbreak", "tab\there", "quote \" and backslash \\ and slash /", "é ü ✓ 🙂", "e\u{301} decomposed",
                       "{\"json\": [1, 2]}", "null", "nul\u{0}byte", "trailing space ", "\u{2028}separator", "--as spec --gate 1 && echo $HOME `x`"]
        let tasks = strings.enumerated().map {
            TaskModel(id: "id \($0.offset) \($0.element)", forWord: "agent", kind: "k \($0.element)", what: $0.element, why: $0.element + "!", subject: $0.element,
                      spec: $0.element, ticket: $0.element, clause: $0.element, path: $0.element, command: $0.element)
        }
        let p = Project()
        p.writeTodo(Tasks.list(tasks))
        let list = try await p.list()
        #expect(list.tasks.count == tasks.count, "clause 6.5: expected \(tasks.count) tasks, got \(list.tasks.count)")
        for (got, model) in zip(list.tasks, tasks) {
            #expect(got == model.expected, "clause 6.5: expected \(model.expected), got \(got)")
        }
        // Escapes written the other ways JSON allows.
        let escaped = Project()
        escaped.writeTodo(#"{"format": 1, "written_at": "wA", "tasks": [{"id": "é\/\t", "for": "agent", "kind": "report", "what": "a\nb", "why": "🙂 \"q\""}]}"#)
        let second = try await escaped.list()
        #expect(second.writtenAt == "wA", "clause 6.5: expected written_at wA with the escape read, got \(second.writtenAt.debugDescription)")
        #expect(second.tasks.first?.id == "é/\t", "clause 6.5: expected the id é/ and a tab, got \(String(describing: second.tasks.first?.id.debugDescription))")
        #expect(second.tasks.first?.what == "a\nb", "clause 6.5: expected what a, a line break, b, got \(String(describing: second.tasks.first?.what.debugDescription))")
        #expect(second.tasks.first?.why == "🙂 \"q\"", "clause 6.5: expected why 🙂 \"q\" with the surrogate pair read, got \(String(describing: second.tasks.first?.why.debugDescription))")
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: other keys, in the file or in a task, are ignored; the key order doesn't matter")
    func extraKeys() async throws {
        var task = TaskModel(id: "x", forWord: "agent", kind: "report", what: "w", why: "v", spec: "a").object()
        task["note"] = "more"
        task["nested"] = ["a": [1, 2, 3]]
        let p = Project()
        p.writeTodo(Tasks.json(tasks: [task], inputs: ["paths": [], "fingerprint": "empty", "refs": [String: String]()], extra: ["generator": "clear todo", "count": 1]))
        let list = try await p.list()
        let want = EvidenceTask(id: "x", waitsOn: .agent, kind: .report, what: "w", why: "v", spec: "a", ticket: nil, clause: nil, path: nil, command: nil)
        #expect(list.tasks == [want], "clause 6.5: expected [\(want)] with other keys ignored, got \(list.tasks)")
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: must not add, leave out, reorder or change a task, or work one out from the project's files")
    func noTaskWorkedOut() async throws {
        // A project that, as `clear status` would see it, has plenty outstanding: specs with no approval, no evidence,
        // a delta, findings and a repository with records. An empty list stays empty.
        let p = try Big.project()
        p.write("specs/a/deltas/CV-1-add.md", "---\nkind: add\n---\nWhy\n")
        p.write("specs/a/findings/CV-1.md", "# Findings\n")
        p.write("clear/rules.md", "# Rules\n")
        p.writeTodo(Tasks.list([]))
        let empty = try await p.list()
        #expect(empty.tasks.isEmpty, "clause 6.5: expected no task worked out from the project's files, got \(empty.tasks)")

        // A task about something that isn't there, or that is done, is given as it is, in the order the file has it.
        let given = [
            TaskModel(id: "z last alphabetically first", forWord: "agent", kind: "report", spec: "no-such-spec", ticket: "CV-999", clause: "99.9", path: "specs/none/requirements.md"),
            TaskModel(id: "a", forWord: "person", kind: "gate2", spec: "a", ticket: "CV-1"),
            TaskModel(id: "m", forWord: "person", kind: "handcheck", spec: "b", clause: "1.1", command: "clear/bin/clear report b"),
            TaskModel(id: "b", forWord: "agent", kind: "backlog", what: "same", why: "same"),
            TaskModel(id: "c", forWord: "agent", kind: "backlog", what: "same", why: "same"),
        ]
        p.writeTodo(Tasks.list(given))
        let list = try await p.list()
        #expect(list.tasks == given.map(\.expected), "clause 6.5: expected the five tasks as the file gives them, in its order, got \(list.tasks.map(\.id))")

        // Reading again after the file changes gives the new file, not an earlier reading.
        let reader = makeReader()
        let first = try await reader.tasks(of: p.root)
        p.writeTodo(Tasks.list(Array(given.reversed())))
        let second = try await reader.tasks(of: p.root)
        #expect(first?.tasks == given.map(\.expected), "clause 6.5: expected the first reading to give the file's tasks, got \(String(describing: first?.tasks.map(\.id)))")
        #expect(second?.tasks == given.reversed().map(\.expected), "clause 6.5: expected a second reading of the changed file to give its tasks, got \(String(describing: second?.tasks.map(\.id)))")
        p.remove(p.todoPath)
        let gone = try await reader.tasks(of: p.root)
        #expect(gone == nil, "clause 6.5: expected no list once the file is removed, got \(String(describing: gone))")
    }

    /// The clause's observe Example: a task of the kind observe, and fields it doesn't know, in the file and in the task.
    static let observeJSON = """
    {"format": 1, "written_at": "x", "tasks": [{"id": "observe a#1.1", "for": "agent", "kind": "observe",
    "spec": "a", "clause": "1.1", "path": "specs/a/observed/1.4.2-10.md", "what": "Observation of a#1.1", "why": "Not observed yet",
    "seen": {"x": [1, null]}}], "next": ["y"]}
    """

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: example: a task of the kind observe is read with its spec, clause and path, and nothing of the fields it doesn't know")
    func exampleObserve() async throws {
        let p = Project()
        p.writeTodo(Self.observeJSON)
        let list = try await p.list()
        let want = EvidenceTask(id: "observe a#1.1", waitsOn: .agent, kind: .observe, what: "Observation of a#1.1", why: "Not observed yet",
                                spec: "a", ticket: nil, clause: "1.1", path: "specs/a/observed/1.4.2-10.md", command: nil)
        #expect(list.writtenAt == "x", "clause 6.5: expected written at \"x\", got \(list.writtenAt.debugDescription)")
        #expect(list.tasks == [want], "clause 6.5: expected the one task \(want), got \(list.tasks)")
        #expect(list.tasks.first?.kind == .observe, "clause 6.5: expected the kind .observe, got \(String(describing: list.tasks.first?.kind))")
        #expect(list.tasks.first?.subject == nil && list.tasks.first?.actions.isEmpty == true, "clause 6.5: expected no subject and no actions, got \(String(describing: list.tasks.first))")
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: fields it doesn't know are left out whatever they hold, in the file, in a task and in an action, and the list is read as without them")
    func unknownFieldsLeftOut() async throws {
        let values = ["1", "null", "true", "\"s\"", "[1, [2, {\"k\": null}]]", "{\"a\": {\"b\": []}}", "[]", "{}", "-0.5e3", "\"\\u00e9\""]
        for (n, value) in values.enumerated() {
            let withUnknown = #"{"format": 1, "written_at": "w", "extra": \#(value), "tasks": [{"id": "x", "for": "person", "kind": "handcheck", "what": "w", "why": "v", "unknown": \#(value), "actions": [{"action": "pass", "args": ["a", "b"], "note": "n", "extra": \#(value)}, {"action": "lint", "args": [], "x": \#(value)}]}]}"#
            let without = #"{"format": 1, "written_at": "w", "tasks": [{"id": "x", "for": "person", "kind": "handcheck", "what": "w", "why": "v", "actions": [{"action": "pass", "args": ["a", "b"], "note": "n"}, {"action": "lint", "args": []}]}]}"#
            let a = Project(), b = Project()
            a.writeTodo(withUnknown)
            b.writeTodo(without)
            let got = try await a.list(), want = try await b.list()
            #expect(got == want, "clause 6.5: unknown fields holding \(value) (case \(n)): expected the list as without them \(want), got \(got)")
            #expect(got.tasks.first?.actions.count == 2, "clause 6.5: unknown fields holding \(value): expected the task's two actions, got \(String(describing: got.tasks.first?.actions))")
        }
        // An unknown field that holds what a known one would be refused for doesn't make the list unreadable.
        let p = Project()
        p.writeTodo(#"{"format": 1, "written_at": "w", "tasks": [{"id": "x", "for": "agent", "kind": "report", "what": "w", "why": "v", "seen": {"for": "team", "id": 5}, "tasks": 1}], "format2": 2, "inputs2": "x"}"#)
        let list = try await p.list()
        #expect(list.tasks.map(\.id) == ["x"], "clause 6.5: expected the list read despite odd unknown fields, got \(list.tasks)")
    }

    nonisolated static let stringPool = ["", " ", "a", "Gate 1 for CV-1 (a), as spec", "é", "ü ✓", "emoji 🙂", "quote \" and \\ backslash", "line\nbreak", "tab\t", "/slash/path.md", " leading",
                             "trailing ", "{\"json\": [1,2]}", "null", "true", "CV-12", "16.1", "clear/bin/clear approve CV-1 --spec a --as spec --gate 1"]
    nonisolated static let kindPool = ["gate1", "gate2", "handcheck", "process", "report", "observe", "findings", "backlog", "lint", "Gate1", "", "x y", "é"]

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: property: generated lists are read field for field, in the file's order")
    func propertyLists() async throws {
        var rng = seededGenerator(61)
        let seed = rng.seed
        var nonEmpty = 0
        for round in 0..<120 {
            // Three rounds in four hold at least one task, so that at least 90 lists do whatever the seed.
            let tasks = (0..<rng.int(round % 4 == 0 ? 0...9 : 1...9)).map { n -> TaskModel in
                func optional() -> String? { rng.chance(50) ? rng.pick(Self.stringPool) : nil }
                return TaskModel(id: "t\(n) \(rng.pick(Self.stringPool))", forWord: rng.pick(["person", "agent"]), kind: rng.pick(Self.kindPool),
                                 what: rng.pick(Self.stringPool), why: rng.pick(Self.stringPool), subject: optional(),
                                 spec: optional(), ticket: optional(), clause: optional(), path: optional(), command: optional())
            }
            // Task order in the file is a shuffle, so that any order a reader prefers shows.
            let shuffled = tasks.shuffled(using: &rng)
            let writtenAt = rng.pick(Self.stringPool)
            let p = Project()
            p.writeTodo(Tasks.list(shuffled, writtenAt: writtenAt, nulls: rng.chance(50)))
            let list = try await p.list()
            if !list.tasks.isEmpty { nonEmpty += 1 }
            #expect(list.writtenAt == writtenAt, "clause 6.5 (seed \(seed), round \(round)): expected written_at \(writtenAt.debugDescription), got \(list.writtenAt.debugDescription)")
            #expect(list.tasks == shuffled.map(\.expected), "clause 6.5 (seed \(seed), round \(round)): expected \(shuffled.map(\.expected)), got \(list.tasks)")
        }
        #expect(nonEmpty > 80, "instrument fault (seed \(seed)): only \(nonEmpty) generated lists had tasks")
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: property: a list with one defect from the clause can't be read, and the same list without it can")
    func propertyDefects() async throws {
        var rng = seededGenerator(62)
        let seed = rng.seed
        for round in 0..<120 {
            let models = (0..<rng.int(1...5)).map { TaskModel(id: "t\($0)", forWord: rng.pick(["person", "agent"]), kind: rng.pick(Self.kindPool), what: rng.pick(Self.stringPool), why: rng.pick(Self.stringPool)) }
            var tasks = models.map { $0.object() }
            var header: [String: Any] = ["format": 1, "written_at": "2026-12-08T21:04:05Z"]
            func write(_ tasks: [[String: Any]], _ header: [String: Any]) -> Project {
                var object = header
                object["tasks"] = tasks
                let p = Project()
                p.writeTodo(String(decoding: try! JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]), as: UTF8.self))
                return p
            }
            let good = await write(tasks, header).tasksResult()
            guard case .success(let read?) = good, read.tasks == models.map(\.expected) else {
                Issue.record("instrument fault (seed \(seed), round \(round)): the list without the defect wasn't read as it is: \(good)")
                continue
            }
            let at = rng.int(0...(tasks.count - 1))
            let defect: String
            switch rng.int(0...9) {
            case 0: let key = rng.pick(["id", "for", "kind", "what", "why"]); tasks[at][key] = nil; defect = "a task with no \(key)"
            case 1: let key = rng.pick(["id", "for", "kind", "what", "why"]); tasks[at][key] = rng.pick([5, NSNull(), ["x"], true] as [Any]); defect = "a task whose \(key) isn't a string"
            case 2: tasks[at]["for"] = rng.pick(["team", "Person", "", "agents", "all"]); defect = "another for"
            case 3: tasks.append(tasks[at]); defect = "a duplicated task"
            case 4: tasks.append(models[at].object().merging(["what": "other"]) { $1 }); defect = "a repeated id"
            case 5: header["format"] = rng.pick([0, 2, 3, 10, 11, -1, "1", NSNull(), [1]] as [Any]); defect = "another format"
            case 6: header["format"] = nil; defect = "no format"
            case 7: header["written_at"] = rng.pick([5, NSNull(), ["x"], [String: Any]()] as [Any]); defect = "a written_at that isn't a string"
            case 8: header["written_at"] = nil; defect = "no written_at"
            default: tasks.append(rng.pick([[String: Any](), ["id": "extra"], ["id": "extra", "for": "agent", "kind": "report", "what": "w"]])); defect = "a task that lacks fields"
            }
            let result = await write(tasks, header).tasksResult()
            #expect(reason(result)?.isEmpty == false, "clause 6.5 (seed \(seed), round \(round)): expected .unreadable with a reason for \(defect), got \(result)")
        }
    }
}
