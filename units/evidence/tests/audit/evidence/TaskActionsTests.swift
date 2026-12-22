import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 6.6: each task's actions.
@Suite("evidence#6.6")
struct TaskActionsTests {
    func reason(_ result: Result<EvidenceTaskList?, EvidenceError>) -> String? {
        if case .failure(.unreadable(let why)) = result { return why }
        return nil
    }

    /// A list text of one task with the given raw `actions` value (nil leaves the key out).
    static func one(_ actions: Any?, id: String = "x") -> String {
        var task = TaskModel(id: id, forWord: "person", kind: "handcheck", what: "w", why: "v", spec: "a", clause: "1.1").object()
        if let actions { task["actions"] = actions }
        return Tasks.json(tasks: [task])
    }

    // clear-clause: evidence#6.6
    @Test("evidence#6.6: example: a pass and a fail action are read with their five arguments and their notes")
    func examplePassAndFail() async throws {
        let text = """
        {"format": 1, "written_at": "2026-12-08T21:04:05Z", "tasks": [{"id": "handcheck a#1.1", "for": "person", "kind": "handcheck",
        "what": "w", "why": "v", "actions": [{"action": "pass", "args": ["handcheck", "a#1.1", "--result", "pass", "--note"],
        "note": "Checked by hand in the running app"}, {"action": "fail", "args": ["handcheck", "a#1.1", "--result", "fail", "--note"],
        "note": ""}]}]}
        """
        let p = Project()
        p.writeTodo(text)
        let list = try await p.list()
        let want = [EvidenceTaskAction(kind: .pass, arguments: ["handcheck", "a#1.1", "--result", "pass", "--note"], note: "Checked by hand in the running app"),
                    EvidenceTaskAction(kind: .fail, arguments: ["handcheck", "a#1.1", "--result", "fail", "--note"], note: "")]
        #expect(list.tasks.count == 1, "clause 6.6: expected one task, got \(list.tasks.count)")
        #expect(list.tasks.first?.actions == want, "clause 6.6: expected \(want), got \(String(describing: list.tasks.first?.actions))")
        #expect(list.tasks.first?.actions.first?.arguments.count == 5, "clause 6.6: expected five arguments for pass, got \(String(describing: list.tasks.first?.actions.first?.arguments))")
        #expect(list.tasks.first?.actions.last?.note == "", "clause 6.6: expected the note \"\" (not nil) for fail, got \(String(describing: list.tasks.first?.actions.last?.note))")
    }

    // clear-clause: evidence#6.6
    @Test("evidence#6.6: example: approve with eight arguments and no note; the action lint with no arguments, as written")
    func exampleApproveAndLint() async throws {
        let approve: [String: Any] = ["action": "approve", "args": ["approve", "CV-1", "--spec", "a", "--as", "spec", "--gate", "1"]]
        let lint: [String: Any] = ["action": "lint", "args": [String]()]
        let p = Project()
        p.writeTodo(Self.one([approve, lint]))
        let list = try await p.list()
        let want = [EvidenceTaskAction(kind: .approve, arguments: ["approve", "CV-1", "--spec", "a", "--as", "spec", "--gate", "1"], note: nil),
                    EvidenceTaskAction(kind: .other("lint"), arguments: [], note: nil)]
        #expect(list.tasks.first?.actions == want, "clause 6.6: expected \(want), got \(String(describing: list.tasks.first?.actions))")
        #expect(list.tasks.first?.actions.first?.arguments.count == 8, "clause 6.6: expected eight arguments for approve, got \(String(describing: list.tasks.first?.actions.first?.arguments))")
    }

    // clear-clause: evidence#6.6
    @Test("evidence#6.6: example: actions that is an object, an action with no args, or args holding the number 1 can't be read")
    func exampleUnreadable() async throws {
        let cases: [(String, Any)] = [
            ("actions that is an object {}", [String: Any]()),
            ("an action with no args", [["action": "pass"]]),
            ("an action whose args holds the number 1", [["action": "pass", "args": ["a", 1]]]),
        ]
        for (label, value) in cases {
            let p = Project()
            p.writeTodo(Self.one(value))
            let result = await p.tasksResult()
            #expect(reason(result)?.isEmpty == false, "clause 6.6: expected .unreadable with a reason for \(label), got \(result)")
        }
    }

    // clear-clause: evidence#6.6
    @Test("evidence#6.6: example: the pass and fail actions each holding \"times\": true have times true; without it, false")
    func exampleTimes() async throws {
        let passArgs = ["handcheck", "a#1.1", "--result", "pass", "--note"], failArgs = ["handcheck", "a#1.1", "--result", "fail", "--note"]
        for given in [true, false] {
            var pass: [String: Any] = ["action": "pass", "args": passArgs, "note": "Checked by hand in the running app"]
            var fail: [String: Any] = ["action": "fail", "args": failArgs, "note": ""]
            if given { pass["times"] = true; fail["times"] = true }
            let p = Project()
            p.writeTodo(Self.one([pass, fail]))
            let list = try await p.list()
            let want = [EvidenceTaskAction(kind: .pass, arguments: passArgs, note: "Checked by hand in the running app", times: given),
                        EvidenceTaskAction(kind: .fail, arguments: failArgs, note: "", times: given)]
            #expect(list.tasks.first?.actions == want, "clause 6.6: expected \(want), got \(String(describing: list.tasks.first?.actions))")
        }
    }

    // clear-clause: evidence#6.6
    @Test("evidence#6.6: example: the renew action is read with its four arguments, no note and times false")
    func exampleRenew() async throws {
        let arguments = ["renew", "a", "--finding", "specs/a/findings/CV-1.md"]
        let p = Project()
        p.writeTodo(Self.one([["action": "renew", "args": arguments] as [String: Any]]))
        let list = try await p.list()
        let want = [EvidenceTaskAction(kind: .renew, arguments: arguments, note: nil, times: false)]
        #expect(list.tasks.first?.actions == want, "clause 6.6: expected \(want), got \(String(describing: list.tasks.first?.actions))")
    }

    // clear-clause: evidence#6.6
    @Test("evidence#6.6: example: approve with \"times\": \"yes\", 1 or false has times false, and the list is still read")
    func exampleTimesNotTrue() async throws {
        let arguments = ["approve", "CV-1", "--spec", "a", "--as", "spec", "--gate", "1"]
        for (label, value) in [("\"yes\"", "\"yes\""), ("1", "1"), ("false", "false")] {
            let p = Project()
            p.writeTodo("""
            {"format": 1, "written_at": "2026-12-08T21:04:05Z", "tasks": [{"id": "x", "for": "person", "kind": "gate1", "what": "w",
            "why": "v", "actions": [{"action": "approve", "args": ["approve", "CV-1", "--spec", "a", "--as", "spec", "--gate", "1"], "times": \(value)}]}]}
            """)
            let list = try await p.list()
            let want = [EvidenceTaskAction(kind: .approve, arguments: arguments, note: nil, times: false)]
            #expect(list.tasks.first?.actions == want, "clause 6.6: \"times\": \(label): expected \(want), got \(String(describing: list.tasks.first?.actions))")
        }
    }

    // clear-clause: evidence#6.6
    @Test("evidence#6.6: times is false for every value but true: null, \"true\", 0, 1.0, a list, an object; the list is still read")
    func timesOtherValues() async throws {
        let values: [(String, Any)] = [("null", NSNull()), ("\"true\"", "true"), ("\"\"", ""), ("0", 0), ("1.0", 1.0), ("2", 2),
                                       ("[true]", [true]), ("{}", [String: Any]()), ("{\"times\": true}", ["times": true])]
        let raw: [Any] = values.map { ["action": "pass", "args": [$0.0], "times": $0.1] as [String: Any] }
            + [["action": "pass", "args": ["yes"], "times": true] as [String: Any]]
        let p = Project()
        p.writeTodo(Self.one(raw))
        let list = try await p.list()
        let want = values.map { EvidenceTaskAction(kind: .pass, arguments: [$0.0], note: nil, times: false) }
            + [EvidenceTaskAction(kind: .pass, arguments: ["yes"], note: nil, times: true)]
        #expect(list.tasks.first?.actions == want, "clause 6.6: expected \(want), got \(String(describing: list.tasks.first?.actions))")
    }

    // clear-clause: evidence#6.6
    @Test("evidence#6.6: a task with no actions, or with an empty actions list, has none, and reads as 6.5 says")
    func noActions() async throws {
        let models = [TaskModel(id: "none", forWord: "agent", kind: "report", what: "w", why: "v", spec: "a", ticket: "CV-1", clause: "2.1", path: "p.md", command: "c d"),
                      TaskModel(id: "empty", forWord: "person", kind: "gate2", what: "w2", why: "v2", spec: "b", command: "clear/bin/clear x", actions: [])]
        let p = Project()
        p.writeTodo(Tasks.list(models))
        let list = try await p.list()
        #expect(list.tasks.map(\.actions) == [[], []], "clause 6.6: expected no actions for a task with none and for one with an empty list, got \(list.tasks.map(\.actions))")
        #expect(list.tasks == models.map(\.expected), "clause 6.6: expected the tasks as 6.5 reads them, got \(list.tasks)")
        // The initializer's default, as the contract gives it: a task made without actions has none.
        let made = EvidenceTask(id: "i", waitsOn: .agent, kind: .report, what: "w", why: "v", spec: nil, ticket: nil, clause: nil, path: nil, command: nil)
        #expect(made.actions.isEmpty, "instrument fault: expected the initializer's default of no actions, got \(made.actions)")
        #expect(list.tasks.first == EvidenceTask(id: "none", waitsOn: .agent, kind: .report, what: "w", why: "v", spec: "a", ticket: "CV-1", clause: "2.1", path: "p.md", command: "c d"),
                "clause 6.6: expected a task with no actions to equal the same task made without actions, got \(String(describing: list.tasks.first))")
    }

    // clear-clause: evidence#6.6
    @Test("evidence#6.6: the six actions are read as themselves, and any other word, in any case, as written")
    func actionKinds() async throws {
        let known: [(String, EvidenceTaskActionKind)] = [("approve", .approve), ("pass", .pass), ("fail", .fail), ("renew", .renew), ("sign", .sign), ("run", .run)]
        let others = ["lint", "Approve", "PASS", "Fail", "sign ", " run", "", "hand check", "approved", "runs", "Renew", "renew ", "renewal", "é"]
        let actions = known.map { ActionModel(action: $0.0, args: [$0.0]) } + others.map { ActionModel(action: $0, args: [$0]) }
        let p = Project()
        p.writeTodo(Tasks.list([TaskModel(id: "x", actions: actions)]))
        let list = try await p.list()
        let want = known.map(\.1) + others.map { EvidenceTaskActionKind.other($0) }
        #expect(list.tasks.first?.actions.map(\.kind) == want, "clause 6.6: expected the actions \(want), got \(String(describing: list.tasks.first?.actions.map(\.kind)))")
    }

    // clear-clause: evidence#6.6
    @Test("evidence#6.6: a note is kept as written, including empty and non-ASCII; where it isn't a string, or is missing, the action has none")
    func notes() async throws {
        let strings = ["", " ", "  two  spaces ", "line\nbreak", "tab\t", "quote \" and \\ and /", "é ü ✓ 🙂", "e\u{301}", "$HOME `x` $(y)", "--note", "null"]
        var raw: [Any] = strings.enumerated().map { ["action": "pass", "args": ["n\($0.offset)"], "note": $0.element] as [String: Any] }
        let notStrings: [Any] = [5, 1.5, true, false, NSNull(), ["x"], ["k": "v"]]
        raw += notStrings.map { ["action": "fail", "args": ["x"], "note": $0] as [String: Any] }
        raw.append(["action": "sign", "args": ["x"]] as [String: Any])
        let p = Project()
        p.writeTodo(Self.one(raw))
        let list = try await p.list()
        let want = strings.enumerated().map { EvidenceTaskAction(kind: .pass, arguments: ["n\($0.offset)"], note: $0.element) }
            + notStrings.map { _ in EvidenceTaskAction(kind: .fail, arguments: ["x"], note: nil) }
            + [EvidenceTaskAction(kind: .sign, arguments: ["x"], note: nil)]
        #expect(list.tasks.first?.actions == want, "clause 6.6: expected \(want), got \(String(describing: list.tasks.first?.actions))")
    }

    // clear-clause: evidence#6.6
    @Test("evidence#6.6: must not add, leave out, reorder or change an action or one of its arguments")
    func actionsKeptExactly() async throws {
        let args = ["", " ", "a b", "--x", "$HOME", "`x`", "$(y)", ";", "*", "é", "🙂", "line\nbreak", "tab\t", "quote\"", "back\\slash", "a#1.1", "--note", "--", "-", "a", "a"]
        let actions = [
            ActionModel(action: "run", args: ["report", "a"]),
            ActionModel(action: "pass", args: args, note: "n"),
            ActionModel(action: "pass", args: args, note: "n"),           // an exact repeat is kept
            ActionModel(action: "approve", args: Array(args.reversed())),
            ActionModel(action: "fail", args: []),
            ActionModel(action: "sign", args: ["z"], note: "last"),
        ]
        let other = [ActionModel(action: "sign", args: ["process", "PROC-9"], note: "other task's")]
        let p = Project()
        p.writeTodo(Tasks.list([TaskModel(id: "one", actions: actions), TaskModel(id: "two", actions: other), TaskModel(id: "three", actions: [])]))
        let list = try await p.list()
        #expect(list.tasks.map(\.actions) == [actions.map(\.expected), other.map(\.expected), []],
                "clause 6.6: expected each task its own actions in the file's order, kept as written, got \(list.tasks.map(\.actions))")
    }

    // clear-clause: evidence#6.6
    @Test("evidence#6.6: other keys in an action are ignored, and an action's keys may come in any order")
    func extraActionKeys() async throws {
        let raw: [Any] = [["note": "n", "extra": [1, 2], "args": ["a"], "action": "pass", "label": "Pass"] as [String: Any], ["args": [String](), "action": "run"] as [String: Any]]
        let p = Project()
        p.writeTodo(Self.one(raw))
        let list = try await p.list()
        let want = [EvidenceTaskAction(kind: .pass, arguments: ["a"], note: "n"), EvidenceTaskAction(kind: .run, arguments: [], note: nil)]
        #expect(list.tasks.first?.actions == want, "clause 6.6: expected \(want), got \(String(describing: list.tasks.first?.actions))")
    }

    // clear-clause: evidence#6.6
    @Test("evidence#6.6: a list whose actions isn't an array, or one of whose actions lacks an action string or an args array of strings, can't be read")
    func unreadableActions() async throws {
        let good: [String: Any] = ["action": "pass", "args": ["a"]]
        func attempt(_ label: String, _ value: Any, among: Bool = false) async {
            let p = Project()
            if among {
                // The bad task among good ones, first or last.
                let ok = TaskModel(id: "ok", actions: [ActionModel(action: "run", args: ["r"])]).object()
                var bad = TaskModel(id: "bad").object()
                bad["actions"] = value
                p.writeTodo(Tasks.json(tasks: [ok, bad, TaskModel(id: "ok2").object()]))
            } else {
                p.writeTodo(Self.one(value))
            }
            let result = await p.tasksResult()
            #expect(reason(result)?.isEmpty == false, "clause 6.6: expected .unreadable with a reason for \(label), got \(result)")
        }
        for (label, value) in [("actions a string", "pass" as Any), ("actions a number", 5 as Any), ("actions true", true as Any), ("actions an object", ["action": "pass", "args": [String]()] as Any)] {
            await attempt(label, value)
            await attempt(label + ", in the middle of good tasks", value, among: true)
        }
        var cases: [(String, [String: Any])] = []
        for key in ["action", "args"] {
            var without = good
            without[key] = nil
            cases.append(("an action with no \(key)", without))
        }
        for (what, value) in [("a number", 5 as Any), ("null", NSNull() as Any), ("a list", ["pass"] as Any), ("an object", ["k": "v"] as Any), ("true", true as Any)] {
            var wrong = good
            wrong["action"] = value
            cases.append(("an action whose action is \(what)", wrong))
        }
        for (what, value) in [("a string", "a" as Any), ("a number", 5 as Any), ("null", NSNull() as Any), ("an object", ["a": "b"] as Any), ("true", true as Any)] {
            var wrong = good
            wrong["args"] = value
            cases.append(("an action whose args is \(what)", wrong))
        }
        for (what, element) in [("a number", 1 as Any), ("null", NSNull() as Any), ("true", true as Any), ("a list", ["a"] as Any), ("an object", ["a": "b"] as Any), ("1.5", 1.5 as Any)] {
            var wrong = good
            wrong["args"] = ["a", element, "b"]
            cases.append(("args holding \(what)", wrong))
            var first = good
            first["args"] = [element]
            cases.append(("args that is only \(what)", first))
        }
        for (label, bad) in cases {
            await attempt(label, [bad])
            await attempt(label + ", after a good action", [good, bad])
            await attempt(label + ", before a good action", [bad, good])
        }
        for (what, entry) in [("a number", 5 as Any), ("null", NSNull() as Any), ("a string", "pass" as Any), ("a list", [good] as Any), ("an empty object", [String: Any]())] {
            await attempt("an actions entry that is \(what)", [good, entry])
        }
    }

    // clear-clause: evidence#6.6
    @Test("evidence#6.6: property: generated lists give each task its actions, field for field, in the file's order, and agree with the oracle")
    func propertyActions() async throws {
        var rng = seededGenerator(63)
        let seed = rng.seed
        let strings = TaskListTests.stringPool + ["--result", "pass", "handcheck", "a#1.1", "--note", "approve", "$HOME", "x y z"]
        var withActions = 0
        for round in 0..<120 {
            // Two rounds in three give their first task at least one action, so that at least 80 lists have actions whatever the seed.
            let forced = round % 3 != 2
            let tasks = (0..<rng.int(forced ? 1...6 : 0...6)).map { n -> TaskModel in
                var model = TaskModel(id: "t\(n)", forWord: rng.pick(["person", "agent"]), kind: rng.pick(TaskListTests.kindPool), what: rng.pick(strings), why: rng.pick(strings),
                                      spec: rng.chance(50) ? rng.pick(strings) : nil, command: rng.chance(50) ? rng.pick(strings) : nil)
                if (forced && n == 0) || rng.chance(75) {
                    model.actions = (0..<rng.int(forced && n == 0 ? 1...5 : 0...5)).map { _ in
                        ActionModel(action: rng.pick(["approve", "pass", "fail", "renew", "sign", "run", "lint", "Pass", "", "x y"]), args: (0..<rng.int(0...9)).map { _ in rng.pick(strings) },
                                    note: rng.chance(60) ? rng.pick(strings) : nil, times: rng.chance(50) ? rng.chance(60) : nil)
                    }
                }
                return model
            }
            let p = Project()
            let text = Tasks.list(tasks, nulls: rng.chance(50))
            p.writeTodo(text)
            let list = try await p.list()
            if list.tasks.contains(where: { !$0.actions.isEmpty }) { withActions += 1 }
            #expect(list.tasks == tasks.map(\.expected), "clause 6.6 (seed \(seed), round \(round)): expected \(tasks.map(\.expected)), got \(list.tasks)")
            #expect(TaskListOracle.read(Data(text.utf8)) == .list(writtenAt: "2026-12-08T21:04:05Z", tasks: list.tasks), "clause 6.6 (seed \(seed), round \(round)): expected the reader and the oracle to agree on \(text)")
        }
        #expect(withActions > 60, "instrument fault (seed \(seed)): only \(withActions) generated lists had actions")
    }

    // clear-clause: evidence#6.6
    @Test("evidence#6.6: property: a list with one defect in its actions can't be read, and the same list without it can")
    func propertyDefects() async throws {
        var rng = seededGenerator(64)
        let seed = rng.seed
        for round in 0..<120 {
            let models = (0..<rng.int(1...4)).map { n in
                TaskModel(id: "t\(n)", forWord: "agent", kind: "report", actions: (0..<rng.int(1...3)).map { _ in
                    ActionModel(action: rng.pick(["approve", "pass", "fail", "renew", "sign", "run", "lint"]), args: (0..<rng.int(0...5)).map { _ in rng.pick(TaskListTests.stringPool) }, note: rng.chance(50) ? "n" : nil, times: rng.chance(30) ? true : nil)
                })
            }
            var tasks = models.map { $0.object() }
            func write(_ tasks: [[String: Any]]) -> Project {
                let p = Project()
                p.writeTodo(Tasks.json(tasks: tasks))
                return p
            }
            let good = await write(tasks).tasksResult()
            guard case .success(let read?) = good, read.tasks == models.map(\.expected) else {
                Issue.record("instrument fault (seed \(seed), round \(round)): the list without the defect wasn't read as it is: \(good)")
                continue
            }
            let t = rng.int(0...(tasks.count - 1))
            var actions = tasks[t]["actions"] as! [[String: Any]]
            let a = rng.int(0...(actions.count - 1))
            let defect: String
            switch rng.int(0...5) {
            case 0: actions[a]["action"] = nil; defect = "an action with no action"
            case 1: actions[a]["action"] = rng.pick([5, NSNull(), ["x"], true] as [Any]); defect = "an action that isn't a string"
            case 2: actions[a]["args"] = nil; defect = "no args"
            case 3: actions[a]["args"] = rng.pick(["x", 5, NSNull(), ["k": "v"]] as [Any]); defect = "args that isn't an array"
            case 4:
                var args = actions[a]["args"] as! [Any]
                args.insert(rng.pick([1, NSNull(), true, ["x"], 2.5] as [Any]), at: rng.int(0...args.count))
                actions[a]["args"] = args
                defect = "an argument that isn't a string"
            default: tasks[t]["actions"] = rng.pick([[String: Any](), "x", 7, true] as [Any]); defect = "actions that isn't an array"
            }
            if tasks[t]["actions"] is [[String: Any]] { tasks[t]["actions"] = actions }
            let result = await write(tasks).tasksResult()
            #expect(reason(result)?.isEmpty == false, "clause 6.6 (seed \(seed), round \(round)): expected .unreadable with a reason for \(defect), got \(result)")
        }
    }

    // clear-clause: evidence#6.6
    @Test("evidence#6.6: fuzz: damaged actions are read as the clause says or can't be read, and never crash the reader")
    func fuzzActions() async throws {
        var rng = seededGenerator(68)
        let seed = rng.seed
        let printable = TaskFuzzTests.printable
        var lists = 0, unreadable = 0
        for round in 0..<300 {
            let models = (0..<rng.int(1...3)).map { n in
                TaskModel(id: "t\(n)", actions: (0..<rng.int(0...3)).map { _ in
                    ActionModel(action: rng.pick(["approve", "pass", "fail", "renew", "sign", "run", "lint"]), args: (0..<rng.int(0...4)).map { _ in rng.pick(TaskFuzzTests.asciiPool) }, note: rng.chance(50) ? "note" : nil, times: rng.chance(50) ? rng.chance(70) : nil)
                })
            }
            var bytes = Array(Tasks.list(models).utf8)
            // Damage only what follows the first "actions", so that the damage lands in the actions or after them.
            let marker = Array("\"actions\"".utf8)
            let start = bytes.indices.first { bytes[$0...].starts(with: marker) } ?? 0
            // A third of the rounds are left whole (readable) and a third cut short inside the actions (never readable), so that
            // at least 100 of each are seen whatever the seed; the rest are damaged as drawn.
            if round % 3 == 1 { bytes = Array(bytes.prefix(min(start + 1 + rng.int(0...5), bytes.count - 3))) }
            for _ in 0..<(round % 3 == 2 ? rng.int(0...3) : 0) where bytes.count > start + 1 {
                let at = rng.int(start...(bytes.count - 1))
                switch rng.int(0...4) {
                case 0: bytes.remove(at: at)
                case 1: bytes[at] = rng.pick(printable)
                case 2: bytes.insert(rng.pick(printable), at: at)
                case 3: bytes = Array(bytes.prefix(at))
                default: bytes.swapAt(at, rng.int(start...(bytes.count - 1)))
                }
            }
            let data = Data(bytes)
            let p = Project()
            p.write(p.todoPath, data: data)
            let result = await p.tasksResult()
            let shown = String(decoding: data, as: UTF8.self).debugDescription
            switch (TaskListOracle.read(data), result) {
            case (.list(let writtenAt, let tasks), .success(let list?)):
                lists += 1
                #expect(list.writtenAt == writtenAt && list.tasks == tasks, "clause 6.6 (seed \(seed), round \(round)): expected \(tasks) for \(shown), got \(list.tasks)")
            case (.unreadable, .failure(.unreadable(let why))):
                unreadable += 1
                #expect(!why.isEmpty, "clause 6.6 (seed \(seed), round \(round)): expected a reason for \(shown), got none")
            case (let expected, let got):
                Issue.record("clause 6.6 (seed \(seed), round \(round)): expected \(expected) for \(shown), got \(got)")
            }
        }
        #expect(lists > 30 && unreadable > 30, "instrument fault (seed \(seed)): too few cases of each kind: \(lists) readable, \(unreadable) unreadable")
    }
}
