import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 6.1's limits and readings that the backward check added (CV-12): the depth of nesting, `format` as a number however
/// JSON writes it, and a name given twice; and 6.3's `"actions": null`. Texts here are written by hand, as `clear/bin/clear todo`
/// never writes them.
@Suite("evidence#6.1 limits")
struct TaskLimitsTests {
    static let task = #"{"id": "x", "for": "person", "kind": "gate1", "what": "w", "why": "v"}"#
    static let xTask = EvidenceTask(id: "x", waitsOn: .person, kind: .gate1, what: "w", why: "v", spec: nil, ticket: nil, clause: nil, path: nil, command: nil)

    /// A list text with the given raw pieces.
    static func text(format: String = "1", writtenAt: String = #""w""#, tasks: String = "[\(task)]", extra: String = "") -> String {
        "{\"format\": \(format), \"written_at\": \(writtenAt), \"tasks\": \(tasks)\(extra)}"
    }

    func read(_ text: String) async -> Result<EvidenceTaskList?, EvidenceError> {
        let p = Project()
        p.writeTodo(text)
        return await p.tasksResult()
    }

    func reason(_ result: Result<EvidenceTaskList?, EvidenceError>) -> String? {
        if case .failure(.unreadable(let why)) = result { return why }
        return nil
    }

    static func arrays(_ n: Int) -> String { String(repeating: "[", count: n) + String(repeating: "]", count: n) }
    static func objects(_ n: Int) -> String { String(repeating: "{\"x\": ", count: n - 1) + "{}" + String(repeating: "}", count: n - 1) }
    /// Arrays and objects taking turns, `n` in all.
    static func alternating(_ n: Int) -> String {
        var open = "", close = ""
        for k in 0..<(n - 1) { if k % 2 == 0 { open += "["; close = "]" + close } else { open += "{\"x\": "; close = "}" + close } }
        return open + "[]" + close
    }

    // MARK: depth

    // clear-clause: evidence#6.1
    @Test("evidence#6.1: example: a list with the member x holding 99 arrays one inside another is read; with 100 it can't be read, with a reason")
    func exampleDepth() async throws {
        let inside = Self.text(extra: ", \"x\": \(Self.arrays(99))")
        let beyond = Self.text(extra: ", \"x\": \(Self.arrays(100))")
        #expect(TaskListOracle.read(Data(inside.utf8)) == .list(writtenAt: "w", tasks: [Self.xTask]) && TaskListOracle.read(Data(beyond.utf8)) == .unreadable,
                "instrument fault: the oracle didn't read 99 arrays and refuse 100 as the clause says")
        let ok = await read(inside)
        guard case .success(let list?) = ok else { Issue.record("clause 6.1: expected a list with x holding 99 arrays (100 deep with the object) to be read, got \(ok)"); return }
        #expect(list.tasks == [Self.xTask] && list.writtenAt == "w", "clause 6.1: expected the task x as written, got \(list.tasks)")
        let refused = await read(beyond)
        #expect(reason(refused)?.isEmpty == false, "clause 6.1: expected .unreadable with a reason for x holding 100 arrays (101 deep), got \(refused)")
    }

    // clear-clause: evidence#6.1
    @Test("evidence#6.1: the limit is 100 levels of arrays and objects together, wherever they are: objects, a mix, and inside a task")
    func depthWherever() async throws {
        // Depths counted with the file's own object as 1.
        let cases: [(String, String, Bool)] = [
            ("99 objects in x (100 deep)", Self.text(extra: ", \"x\": \(Self.objects(99))"), true),
            ("100 objects in x (101 deep)", Self.text(extra: ", \"x\": \(Self.objects(100))"), false),
            ("99 arrays and objects taking turns in x (100 deep)", Self.text(extra: ", \"x\": \(Self.alternating(99))"), true),
            ("100 arrays and objects taking turns in x (101 deep)", Self.text(extra: ", \"x\": \(Self.alternating(100))"), false),
            ("97 arrays in a task's x (100 deep)", Self.text(tasks: "[{\"id\": \"x\", \"for\": \"person\", \"kind\": \"gate1\", \"what\": \"w\", \"why\": \"v\", \"x\": \(Self.arrays(97))}]"), true),
            ("98 arrays in a task's x (101 deep)", Self.text(tasks: "[{\"id\": \"x\", \"for\": \"person\", \"kind\": \"gate1\", \"what\": \"w\", \"why\": \"v\", \"x\": \(Self.arrays(98))}]"), false),
            ("98 arrays in the inputs (100 deep)", Self.text(extra: ", \"inputs\": {\"paths\": \(Self.arrays(98))}"), true),
            ("99 arrays in the inputs (101 deep)", Self.text(extra: ", \"inputs\": {\"paths\": \(Self.arrays(99))}"), false),
            ("1 array in x", Self.text(extra: ", \"x\": []"), true),
        ]
        for (label, text, readable) in cases {
            #expect((TaskListOracle.read(Data(text.utf8)) != .unreadable) == readable, "instrument fault: the oracle's reading of \(label) isn't the clause's")
            let result = await read(text)
            if readable {
                guard case .success(let list?) = result else { Issue.record("clause 6.1: expected \(label) to be read, got \(result)"); continue }
                #expect(list.tasks.map(\.id) == ["x"], "clause 6.1: expected the task x for \(label), got \(list.tasks.map(\.id))")
            } else {
                #expect(reason(result)?.isEmpty == false, "clause 6.1: expected .unreadable with a reason for \(label), got \(result)")
            }
        }
    }

    // clear-clause: evidence#6.1
    @Test("evidence#6.1: a file nested far beyond the limit can't be read, and never runs the reader out of stack")
    func veryDeep() async throws {
        let shapes: [(String, String)] = [
            ("100000 arrays opened and never closed", String(repeating: "[", count: 100_000)),
            ("100000 arrays closed", Self.arrays(100_000)),
            ("30000 objects", Self.objects(30_000)),
            ("x holding 100000 arrays", Self.text(extra: ", \"x\": \(Self.arrays(100_000))")),
            ("tasks holding 100000 arrays", Self.text(tasks: Self.arrays(100_000))),
        ]
        for (label, text) in shapes {
            let result = await read(text)
            #expect(reason(result)?.isEmpty == false, "clause 6.1: expected .unreadable with a reason for \(label), got \(result)")
        }
    }

    // MARK: format

    // clear-clause: evidence#6.1
    @Test("evidence#6.1: example: format 1.0 or 1e0 is read as format 1")
    func exampleFormatSpellings() async throws {
        for spelling in ["1.0", "1e0"] {
            let result = await read(Self.text(format: spelling))
            guard case .success(let list?) = result else { Issue.record("clause 6.1: expected format \(spelling) to be read as format 1, got \(result)"); continue }
            #expect(list.tasks == [Self.xTask] && list.writtenAt == "w", "clause 6.1: expected the task x as written for format \(spelling), got \(list.tasks)")
        }
    }

    // clear-clause: evidence#6.1
    @Test("evidence#6.1: the number 1 however JSON writes it is format 1; any other number, or what isn't a number, is refused")
    func formatNumbers() async throws {
        let ones = ["1", "1.0", "1e0", "1E0", "1.00", "1e+0", "1E-0", "10e-1", "0.1e1", "100e-2", "1.0e0", "0.10E+1", "1.000000000000"]
        for spelling in ones {
            #expect((TaskListOracle.read(Data(Self.text(format: spelling).utf8)) != .unreadable), "instrument fault: the oracle refused format \(spelling)")
            let result = await read(Self.text(format: spelling))
            guard case .success(let list?) = result else { Issue.record("clause 6.1: expected format \(spelling) to be read as format 1, got \(result)"); continue }
            #expect(list.tasks.map(\.id) == ["x"], "clause 6.1: expected the task x for format \(spelling), got \(list.tasks.map(\.id))")
        }
        let others = ["1.5", "0.5", "2.0", "0", "0.0", "-1", "-1.0", "1e1", "9e-1", "1.000001", "0.999999", "11", "10", "100e-1", "2e0", "true", "false", "null", "\"1\"", "\"1.0\"", "[1]", "{}", "{\"a\": 1}"]
        for spelling in others {
            let result = await read(Self.text(format: spelling))
            #expect(reason(result)?.isEmpty == false, "clause 6.1: expected format \(spelling) to be refused with a reason, got \(result)")
        }
    }

    // MARK: a name given twice

    // clear-clause: evidence#6.1
    @Test("evidence#6.1: example: a task giving what twice, as a then b, has the what b")
    func exampleWhatTwice() async throws {
        let twice = #"{"id": "x", "for": "person", "kind": "gate1", "what": "a", "why": "v", "what": "b"}"#
        let result = await read(Self.text(tasks: "[\(twice)]"))
        guard case .success(let list?) = result else { Issue.record("clause 6.1: expected the list to be read, got \(result)"); return }
        #expect(list.tasks.first?.what == "b", "clause 6.1: expected the later what, \"b\", got \(String(describing: list.tasks.first?.what))")
        #expect(list.tasks.count == 1, "clause 6.1: expected one task, got \(list.tasks.count)")
    }

    // clear-clause: evidence#6.1
    @Test("evidence#6.1: where an object gives a name twice, the later value counts: in the file, a task and an action, whichever is good or bad")
    func laterValueCounts() async throws {
        func task(_ fields: String) -> String { "[{\(fields)}]" }
        let id = #""id": "x""#, owner = #""for": "person""#, kind = #""kind": "gate1""#, what = #""what": "w""#, why = #""why": "v""#
        func with(_ fields: String...) -> String { Self.text(tasks: task(fields.joined(separator: ", "))) }
        // (label, text, expected: nil for can't be read, else the check on the list)
        let readable: [(String, String, (EvidenceTaskList) -> Bool)] = [
            ("format 2 then 1", Self.text(format: "1").replacingOccurrences(of: "{\"format\": 1,", with: "{\"format\": 2, \"format\": 1,"), { $0.tasks == [Self.xTask] }),
            ("written_at a then b", Self.text(writtenAt: #""a", "written_at": "b""#), { $0.writtenAt == "b" }),
            ("tasks bad (5) then good", "{\"tasks\": 5, \"format\": 1, \"written_at\": \"w\", \"tasks\": [\(Self.task)]}", { $0.tasks == [Self.xTask] }),
            ("tasks two then none", "{\"format\": 1, \"written_at\": \"w\", \"tasks\": [\(Self.task), {\"id\": \"y\", \"for\": \"agent\", \"kind\": \"report\", \"what\": \"w\", \"why\": \"v\"}], \"tasks\": []}", { $0.tasks.isEmpty }),
            ("id a then x", with(#""id": "a""#, id, owner, kind, what, why), { $0.tasks == [Self.xTask] }),
            ("for team then person", with(id, #""for": "team""#, owner, kind, what, why), { $0.tasks == [Self.xTask] }),
            ("kind a then gate1", with(id, owner, #""kind": "a""#, kind, what, why), { $0.tasks == [Self.xTask] }),
            ("what bad (5) then good", with(id, owner, kind, #""what": 5"#, what, why), { $0.tasks == [Self.xTask] }),
            ("spec s then null", with(id, owner, kind, what, why, #""spec": "s""#, #""spec": null"#), { $0.tasks == [Self.xTask] }),
            ("spec null then s", with(id, owner, kind, what, why, #""spec": null"#, #""spec": "s""#), { $0.tasks.first?.spec == "s" }),
            ("path p then q", with(id, owner, kind, what, why, #""path": "p""#, #""path": "q""#), { $0.tasks.first?.path == "q" }),
            ("actions with one action then none", with(id, owner, kind, what, why, #""actions": [{"action": "pass", "args": ["a"]}]"#, #""actions": []"#), { $0.tasks.first?.actions == [] }),
            ("actions null then none", with(id, owner, kind, what, why, #""actions": null"#, #""actions": []"#), { $0.tasks.first?.actions == [] }),
            ("actions none then one", with(id, owner, kind, what, why, #""actions": []"#, #""actions": [{"action": "run", "args": ["r"]}]"#),
             { $0.tasks.first?.actions == [EvidenceTaskAction(kind: .run, arguments: ["r"], note: nil)] }),
            ("an action's args a then b, note n then m", with(id, owner, kind, what, why, #""actions": [{"action": "pass", "args": ["a"], "note": "n", "args": ["b"], "note": "m"}]"#),
             { $0.tasks.first?.actions == [EvidenceTaskAction(kind: .pass, arguments: ["b"], note: "m")] }),
            ("an action's note given, then null", with(id, owner, kind, what, why, #""actions": [{"action": "pass", "args": [], "note": "n", "note": null}]"#),
             { $0.tasks.first?.actions == [EvidenceTaskAction(kind: .pass, arguments: [], note: nil)] }),
            ("two tasks whose first id is repeated inside the task: a then b, and a", "{\"format\": 1, \"written_at\": \"w\", \"tasks\": [{\"id\": \"a\", \"id\": \"b\", \"for\": \"person\", \"kind\": \"gate1\", \"what\": \"w\", \"why\": \"v\"}, {\"id\": \"a\", \"for\": \"person\", \"kind\": \"gate1\", \"what\": \"w\", \"why\": \"v\"}]}",
             { $0.tasks.map(\.id) == ["b", "a"] }),
        ]
        for (label, text, check) in readable {
            guard let parsed = TaskListOracle.read(Data(text.utf8)) as TaskListOracle.Outcome?, parsed != .unreadable else {
                Issue.record("instrument fault: the oracle couldn't read \(label)")
                continue
            }
            let result = await read(text)
            guard case .success(let list?) = result else { Issue.record("clause 6.1: expected \(label) to be read (the later value counts), got \(result)"); continue }
            #expect(check(list), "clause 6.1: expected the later value to count for \(label), got \(list.tasks) written at \(list.writtenAt)")
            if case .list(let writtenAt, let tasks) = parsed { #expect(list.writtenAt == writtenAt && list.tasks == tasks, "clause 6.1: expected \(tasks) for \(label), got \(list.tasks)") }
        }
        let unreadable: [(String, String)] = [
            ("format 1 then 2", Self.text(format: "1").replacingOccurrences(of: "{\"format\": 1,", with: "{\"format\": 1, \"format\": 2,")),
            ("tasks good then 5", "{\"format\": 1, \"written_at\": \"w\", \"tasks\": [\(Self.task)], \"tasks\": 5}"),
            ("written_at w then a number", Self.text(writtenAt: #""w", "written_at": 5"#)),
            ("for person then team", with(id, owner, #""for": "team""#, kind, what, why)),
            ("what good then null", with(id, owner, kind, what, why, #""what": null"#)),
            ("id x then a number", with(id, #""id": 7"#, owner, kind, what, why)),
            ("actions good then an object", with(id, owner, kind, what, why, #""actions": []"#, #""actions": {}"#)),
            ("actions good then null", with(id, owner, kind, what, why, #""actions": []"#, #""actions": null"#)),
            ("an action's args good then a string", with(id, owner, kind, what, why, #""actions": [{"action": "pass", "args": ["a"], "args": "b"}]"#)),
            ("two tasks with the id a, the first giving b earlier too", "{\"format\": 1, \"written_at\": \"w\", \"tasks\": [{\"id\": \"b\", \"id\": \"a\", \"for\": \"person\", \"kind\": \"gate1\", \"what\": \"w\", \"why\": \"v\"}, {\"id\": \"a\", \"for\": \"person\", \"kind\": \"gate1\", \"what\": \"w\", \"why\": \"v\"}]}"),
        ]
        for (label, text) in unreadable {
            #expect(TaskListOracle.read(Data(text.utf8)) == .unreadable, "instrument fault: the oracle read \(label)")
            let result = await read(text)
            #expect(reason(result)?.isEmpty == false, "clause 6.1: expected .unreadable with a reason for \(label) (the later value counts), got \(result)")
        }
    }

    // MARK: 6.3

    // clear-clause: evidence#6.3
    @Test("evidence#6.3: example: a task holding \"actions\": null can't be read, with a reason")
    func exampleActionsNull() async throws {
        let withNull = #"{"id": "x", "for": "person", "kind": "gate1", "what": "w", "why": "v", "actions": null}"#
        for (label, tasks) in [("alone", "[\(withNull)]"), ("after a good task", "[\(Self.task.replacingOccurrences(of: "\"x\"", with: "\"first\"")), \(withNull)]"),
                               ("before a good task", "[\(withNull), \(Self.task.replacingOccurrences(of: "\"x\"", with: "\"last\""))]")] {
            let result = await read(Self.text(tasks: tasks))
            #expect(reason(result)?.isEmpty == false, "clause 6.3: expected .unreadable with a reason for \"actions\": null, \(label), got \(result)")
        }
    }
}
