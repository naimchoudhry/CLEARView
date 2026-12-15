import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 8.1: what the command lists, read from the status and the output of a run of `clear/bin/clear capabilities`.
@Suite("evidence#8.1")
struct CapabilitiesTests {
    func read(_ status: Int32, _ output: String) -> EvidenceCapabilities { makeReader().capabilities(status: status, output: output) }

    func reason(_ capabilities: EvidenceCapabilities) -> String? {
        if case .unreadable(let why) = capabilities { return why }
        return nil
    }

    static let full = #"{"format": 1, "clear": "0.5", "command": "0.5.0", "subcommands": ["status", "todo", "worktree auditor"], "checks": ["clear/ids"], "report_only": []}"#

    static func arrays(_ n: Int) -> String { String(repeating: "[", count: n) + String(repeating: "]", count: n) }

    /// What 8.1 says, from the clause alone, with the strict JSON reader of `TaskListOracle`, which refuses more than 100
    /// levels. An unreadable answer has no reason here.
    static func oracle(status: Int32, output: String) -> EvidenceCapabilities {
        if status != 0 { return .listsNothing }
        guard let root = TaskListOracle.parse(Array(output.unicodeScalars)), case .object(let object) = root,
              case .number(let format)? = object["format"], format == 1, case .array(let items)? = object["subcommands"] else { return .unreadable("") }
        var names: [String] = []
        for item in items {
            guard case .string(let name) = item else { return .unreadable("") }
            names.append(name)
        }
        return .lists(names)
    }

    /// Whether `got` is the oracle's answer, a reason being needed (not its words) for an unreadable one.
    static func agrees(_ got: EvidenceCapabilities, _ want: EvidenceCapabilities) -> Bool {
        if case .unreadable(let why) = got, case .unreadable = want { return !why.isEmpty }
        return got == want
    }

    // clear-clause: evidence#8.1
    @Test("evidence#8.1: example: the status 0 and the command's own output list the subcommands status, todo and worktree auditor, in that order")
    func exampleListed() {
        #expect(Self.oracle(status: 0, output: Self.full) == .lists(["status", "todo", "worktree auditor"]), "instrument fault: the oracle didn't read the clause's example as the clause says")
        let got = read(0, Self.full)
        #expect(got == .lists(["status", "todo", "worktree auditor"]), "clause 8.1: expected the subcommands status, todo and worktree auditor in that order, got \(got)")
        let withNewline = read(0, Self.full + "\n")
        #expect(withNewline == .lists(["status", "todo", "worktree auditor"]), "clause 8.1: expected the same with a line break at the end of the output, got \(withNewline)")
    }

    // clear-clause: evidence#8.1
    @Test("evidence#8.1: example: the status 2 and the output of a command that has no capabilities list nothing")
    func exampleNothing() {
        let got = read(2, "clear: error: argument command: invalid choice: 'capabilities'")
        #expect(got == .listsNothing, "clause 8.1: expected the command to list nothing, got \(got)")
    }

    // clear-clause: evidence#8.1
    @Test("evidence#8.1: example: format 2 can't be read, with a reason naming format 2; a subcommand that isn't a string, no subcommands, a list and a text can't be read, with a reason")
    func exampleUnreadable() {
        let two = read(0, #"{"format": 2, "subcommands": ["todo"]}"#)
        #expect(reason(two)?.contains("2") == true, "clause 8.1: format 2: expected .unreadable with a reason naming format 2, got \(two)")
        for (label, output) in [("a subcommand that is a number", #"{"format": 1, "subcommands": ["todo", 1]}"#), ("no subcommands", #"{"format": 1}"#),
                                ("a list", "[]"), ("the text todo", "todo")] {
            let got = read(0, output)
            #expect(reason(got)?.isEmpty == false, "clause 8.1: \(label): expected .unreadable with a reason, got \(got)")
        }
    }

    // clear-clause: evidence#8.1
    @Test("evidence#8.1: example: format 1.0 and 1e0 are format 1, and an object whose member x holds 99 arrays is read, 100 not")
    func exampleNumbersAndDepth() {
        for number in ["1.0", "1e0", "1E0", "1.00", "10e-1", "0.1e1", "1e+0", "1.0E0"] {
            let got = read(0, "{\"format\": \(number), \"subcommands\": []}")
            #expect(got == .lists([]), "clause 8.1: format \(number): expected no subcommands, as format 1, got \(got)")
        }
        let inside = read(0, "{\"format\": 1, \"subcommands\": [\"todo\"], \"x\": \(Self.arrays(99))}")
        #expect(inside == .lists(["todo"]), "clause 8.1: x holding 99 arrays (100 deep with the object): expected it read, got \(inside)")
        let beyond = read(0, "{\"format\": 1, \"subcommands\": [\"todo\"], \"x\": \(Self.arrays(100))}")
        #expect(reason(beyond)?.isEmpty == false, "clause 8.1: x holding 100 arrays (101 deep): expected .unreadable with a reason, got \(beyond)")
    }

    // clear-clause: evidence#8.1
    @Test("evidence#8.1: any status but 0 lists nothing, whatever the output, valid or not")
    func statusNotZero() {
        let outputs = [Self.full, "", "usage: clear [-h] {status,todo} ...", "{", "[]", #"{"format": 2}"#, "clear: error: invalid choice: 'capabilities'"]
        for status in [Int32(1), 2, 3, 127, 128, 130, 255, -1, Int32.max, Int32.min] {
            for output in outputs {
                let got = read(status, output)
                #expect(got == .listsNothing, "clause 8.1: status \(status), output \(output.debugDescription): expected nothing listed, got \(got)")
            }
        }
    }

    // clear-clause: evidence#8.1
    @Test("evidence#8.1: with the status 0, output that isn't such an object can't be read, with a reason: empty, not JSON, another shape, another format, a subcommands that isn't an array of strings")
    func status0Unreadable() {
        let bad: [(String, String)] = [
            ("empty output", ""), ("white space", " \n"), ("text", "todo"), ("help text", "usage: clear [-h] {status,todo,handcheck} ..."), ("a truncated object", #"{"format": 1, "subcommands": ["todo""#),
            ("a trailing comma", #"{"format": 1, "subcommands": ["todo",]}"#), ("an array", "[]"), ("an array holding the object", "[\(Self.full)]"), ("a string", "\"todo\""), ("null", "null"),
            ("a number", "1"), ("no format", #"{"subcommands": ["todo"]}"#), ("format 0", #"{"format": 0, "subcommands": ["todo"]}"#), ("format 2", #"{"format": 2, "subcommands": ["todo"]}"#),
            ("format 1.5", #"{"format": 1.5, "subcommands": ["todo"]}"#), ("format -1", #"{"format": -1, "subcommands": ["todo"]}"#), ("format as the text 1", #"{"format": "1", "subcommands": ["todo"]}"#),
            ("format true", #"{"format": true, "subcommands": ["todo"]}"#), ("format null", #"{"format": null, "subcommands": ["todo"]}"#), ("format a list", #"{"format": [1], "subcommands": ["todo"]}"#),
            ("no subcommands", #"{"format": 1}"#), ("subcommands null", #"{"format": 1, "subcommands": null}"#), ("subcommands an object", #"{"format": 1, "subcommands": {"todo": true}}"#),
            ("subcommands a string", #"{"format": 1, "subcommands": "todo"}"#), ("subcommands a number", #"{"format": 1, "subcommands": 1}"#),
            ("a number among the subcommands", #"{"format": 1, "subcommands": ["todo", 1]}"#), ("null among the subcommands", #"{"format": 1, "subcommands": [null]}"#),
            ("a list among the subcommands", #"{"format": 1, "subcommands": [["todo"]]}"#), ("an object among the subcommands", #"{"format": 1, "subcommands": [{"a": "todo"}]}"#),
            ("true among the subcommands", #"{"format": 1, "subcommands": ["todo", true]}"#), ("another name for subcommands", #"{"format": 1, "Subcommands": ["todo"]}"#),
            ("text after the object", #"{"format": 1, "subcommands": []} x"#), ("two objects", #"{"format": 1, "subcommands": []}{"format": 1, "subcommands": []}"#),
        ]
        for (label, output) in bad {
            let got = read(0, output)
            #expect(reason(got)?.isEmpty == false, "clause 8.1: \(label): expected .unreadable with a reason, got \(got)")
        }
        let two = read(0, #"{"format": 2, "subcommands": ["todo"]}"#), eleven = read(0, #"{"format": 11, "subcommands": ["todo"]}"#)
        #expect(reason(two)?.contains("2") == true, "clause 8.1: format 2: expected a reason naming 2, got \(two)")
        #expect(reason(eleven)?.contains("11") == true, "clause 8.1: format 11: expected a reason naming 11, got \(eleven)")
    }

    // clear-clause: evidence#8.1
    @Test("evidence#8.1: the subcommands are the strings of subcommands, each as written, in their order, empty and repeated ones and odd characters included")
    func subcommandsAsWritten() {
        let names = ["todo", "worktree auditor", "", " ", "Todo", "todo", "a  b", "worktree auditor ", "é ü", "日本語", "🙂", "line\nbreak", "tab\there", "quote \" and \\ slash /", "a\u{301}", "--flag"]
        let data = try! JSONSerialization.data(withJSONObject: ["format": 1, "subcommands": names], options: [.withoutEscapingSlashes])
        let got = read(0, String(decoding: data, as: UTF8.self))
        #expect(got == .lists(names), "clause 8.1: expected the \(names.count) subcommands exactly as written, in order, got \(got)")
        #expect(read(0, #"{"format": 1, "subcommands": []}"#) == .lists([]), "clause 8.1: expected no subcommands for an empty list, got \(read(0, #"{"format": 1, "subcommands": []}"#))")
        let escaped = read(0, #"{"format": 1, "subcommands": ["a\/b", "\u00e9", "\ud83d\ude42", "x\ty"]}"#)
        #expect(escaped == .lists(["a/b", "é", "🙂", "x\ty"]), "clause 8.1: expected JSON escapes read, got \(escaped)")
    }

    // clear-clause: evidence#8.1
    @Test("evidence#8.1: Must not: read the help text or the version numbers, or take as a subcommand anything but a string of subcommands")
    func mustNotReadElsewhere() {
        let output = #"{"format": 1, "clear": "0.5", "command": "0.5.0", "help": "usage: clear {status,todo,sign}", "version": "todo", "checks": ["clear/ids", "todo"], "report_only": ["status"], "subcommands": ["status"], "nested": {"subcommands": ["sign"]}, "x": [{"subcommands": ["run"]}]}"#
        let got = read(0, output)
        #expect(got == .lists(["status"]), "clause 8.1: expected only the strings of subcommands, [status], got \(got)")
        let lacking = read(0, #"{"format": 1, "clear": "0.5", "command": "0.5.0", "checks": ["todo"], "report_only": ["todo"], "help": "todo", "nested": {"subcommands": ["todo"]}}"#)
        #expect(reason(lacking)?.isEmpty == false, "clause 8.1: expected an object with no subcommands of its own, whatever else holds todo, not to be read, got \(lacking)")
        let versions = read(0, #"{"format": 1, "clear": "0.4", "command": "0.9.9", "subcommands": ["todo"]}"#)
        #expect(versions == .lists(["todo"]), "clause 8.1: expected the versions not to matter, got \(versions)")
        let help = read(0, "usage: clear [-h] {status,todo} ...\n\nsubcommands:\n  todo  lists what remains")
        #expect(reason(help)?.isEmpty == false, "clause 8.1: expected help text, with the status 0, not to be read, got \(help)")
    }

    // clear-clause: evidence#8.1
    @Test("evidence#8.1: fields it doesn't know are left out, whatever they hold, and don't change what is listed")
    func unknownFieldsLeftOut() {
        let values = ["1", "null", "true", "\"s\"", "[1, [2, {\"k\": null}]]", "{\"format\": 2, \"subcommands\": 5}", "[]", "{}", "-0.5e3"]
        for value in values {
            let got = read(0, "{\"x\": \(value), \"format\": 1, \"subcommands\": [\"todo\", \"sign\"], \"y\": \(value)}")
            #expect(got == .lists(["todo", "sign"]), "clause 8.1: unknown fields holding \(value): expected [todo, sign], got \(got)")
        }
    }

    // clear-clause: evidence#8.1
    @Test("evidence#8.1: the limit is 100 levels of arrays and objects together, wherever they are, and one more can't be read")
    func depthLimit() {
        func object(_ n: Int) -> String { String(repeating: "{\"x\": ", count: n - 1) + "{}" + String(repeating: "}", count: n - 1) }
        let cases: [(String, String, Bool)] = [
            ("99 objects in x (100 deep)", "{\"format\": 1, \"subcommands\": [], \"x\": \(object(99))}", true),
            ("100 objects in x (101 deep)", "{\"format\": 1, \"subcommands\": [], \"x\": \(object(100))}", false),
            ("99 arrays in x before the subcommands (100 deep)", "{\"x\": \(Self.arrays(99)), \"format\": 1, \"subcommands\": []}", true),
            ("100 arrays in x before the subcommands", "{\"x\": \(Self.arrays(100)), \"format\": 1, \"subcommands\": [\"todo\"]}", false),
            ("98 arrays in x (99 deep)", "{\"format\": 1, \"subcommands\": [], \"x\": \(Self.arrays(98))}", true),
            ("101 arrays in x (102 deep)", "{\"format\": 1, \"subcommands\": [], \"x\": \(Self.arrays(101))}", false),
        ]
        for (label, output, readable) in cases {
            let got = read(0, output)
            if readable { #expect(reason(got) == nil, "clause 8.1: \(label): expected it read, got \(got)") }
            else { #expect(reason(got)?.isEmpty == false, "clause 8.1: \(label): expected .unreadable with a reason, got \(got)") }
        }
        // With a status that isn't 0 the depth doesn't matter: nothing is listed.
        let deep = read(1, "{\"x\": \(Self.arrays(200))}")
        #expect(deep == .listsNothing, "clause 8.1: status 1 with a text nested 200 deep: expected nothing listed, got \(deep)")
    }

    static let namePool = ["status", "todo", "handcheck", "approve", "sign", "report", "worktree auditor", "worktree builder", "", "é", "a b", "a\"b", "back\\slash", "🙂"]

    // clear-clause: evidence#8.1
    @Test("evidence#8.1: property: generated outputs are read as the clause says, whatever the status")
    func propertyReadings() {
        var rng = seededGenerator(81)
        let seed = rng.seed
        var listed = 0, unreadable = 0, nothing = 0
        for round in 0..<200 {
            // Every fourth round is made to give each answer (round 0: lists; 1: nothing, a status that isn't 0; 2: unreadable,
            // output that isn't JSON), so each is seen at least 50 times whatever the seed; the others are drawn freely.
            let forced = round % 4
            var status: Int32 = rng.chance(60) ? 0 : Int32(rng.int(1...255))
            var names = (0..<rng.int(0...6)).map { _ in rng.pick(Self.namePool) }
            if forced == 0 { status = 0; names = (0..<rng.int(1...4)).map { _ in rng.pick(["todo", "status", "sign"]) } }
            if forced == 1 { status = Int32(rng.int(1...255)) }
            var object: [String: Any] = ["clear": "0.5", "command": "0.5.0", "checks": [rng.pick(Self.namePool)], "report_only": [String]()]
            switch forced == 0 ? 7 : rng.int(0...7) {
            case 0: object["format"] = rng.pick([0, 2, 3, 11, -1, 1.5] as [Any])
            case 1: object["format"] = rng.pick(["1", NSNull(), true, [1]] as [Any])
            case 2: break
            default: object["format"] = 1
            }
            switch forced == 0 ? 7 : rng.int(0...7) {
            case 0: object["subcommands"] = rng.pick([NSNull(), 1, "todo", ["a": "b"], [names, names]] as [Any])
            case 1: object["subcommands"] = names + [rng.pick([1, NSNull(), true, ["x"]] as [Any])]
            case 2: break
            default: object["subcommands"] = names
            }
            var output = String(decoding: try! JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes]), as: UTF8.self)
            if forced != 0 && rng.chance(15) { output = String(output.prefix(rng.int(0...output.count))) }
            if forced == 2 { output = rng.pick(["not json", "{", "[1, 2", "", "\u{0}", "{\"format\": 1, \"subcommands\": [\"todo\""]); status = 0 }
            if rng.chance(50) { output += "\n" }
            let want = Self.oracle(status: status, output: output)
            let got = read(status, output)
            switch want { case .lists: listed += 1; case .unreadable: unreadable += 1; case .listsNothing: nothing += 1 }
            #expect(Self.agrees(got, want), "clause 8.1 (seed \(seed), round \(round)): status \(status), output \(output.debugDescription): expected \(want), got \(got)")
        }
        #expect(listed >= 40 && unreadable >= 40 && nothing >= 40, "instrument fault (seed \(seed)): \(listed) listed, \(unreadable) unreadable and \(nothing) nothing were generated, expected at least 40 of each")
    }

    // clear-clause: evidence#8.1
    @Test("evidence#8.1: fuzz: random output never crashes the reader, and what it says is one of the clause's three answers")
    func fuzzOutput() {
        var rng = seededGenerator(810)
        let seed = rng.seed
        let pieces = ["{", "}", "[", "]", ",", ":", "\"", "\\", "format", "\"format\"", "\"subcommands\"", "1", "1.0", "1e0", "2", "null", "true", " ", "\n", "todo", "\"todo\"", "é", "\u{0}", "\\u00", "🙂",
                      "{\"format\": 1, \"subcommands\": [\"todo\"]}", String(repeating: "[", count: 150), String(repeating: "{\"x\":", count: 120)]
        for round in 0..<300 {
            let output = (0..<rng.int(0...14)).map { _ in rng.pick(pieces) }.joined()
            let status: Int32 = rng.chance(70) ? 0 : Int32(rng.int(1...255))
            let got = read(status, output)
            let want = Self.oracle(status: status, output: output)
            #expect(Self.agrees(got, want), "clause 8.1 (seed \(seed), round \(round)): status \(status), output \(output.debugDescription): expected \(want), got \(got)")
            if status != 0 { #expect(got == .listsNothing, "clause 8.1 (seed \(seed), round \(round)): a status that isn't 0 must list nothing, got \(got)") }
        }
        let bytes = Data(rng.bytes(300))
        let garbage = String(decoding: bytes, as: UTF8.self)
        let got = read(0, garbage)
        #expect(Self.agrees(got, Self.oracle(status: 0, output: garbage)), "clause 8.1 (seed \(seed)): random bytes: expected \(Self.oracle(status: 0, output: garbage)), got \(got)")
    }
}
