import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 6.2's rule for the shape of `inputs` and for a commit compared as written (added by CV-12's backward check). The
/// lists here are written as text, so that a wrong shape can be given as wrong as a test likes.
@Suite("evidence#6.2 shape")
struct TaskInputsShapeTests {
    /// A project in the state of 6.2's first Example, and the pieces of the `inputs` object that record it.
    struct Recorded {
        let project: Project
        let main: String
        let fingerprint: String
        var paths: String { #"["specs", "units/u", "clear/VERSION"]"# }
        var refs: String { #"{"main": "\#(main)", "clear-records": null}"# }

        init() throws {
            let (p, main) = try TaskInputsTests.base()
            project = p
            self.main = main!
            fingerprint = TaskInputsOracle.fingerprint(paths: TaskInputsTests.paths, files: p.filesOnDisk())
        }

        /// The `inputs` text with each part as given (nil leaves it out); the default is the good part.
        func inputs(paths: String? = "default", fingerprint: String? = "default", refs: String? = "default", extra: String = "") -> String {
            var parts: [String] = []
            if let paths = paths == "default" ? self.paths : paths { parts.append("\"paths\": \(paths)") }
            if let fingerprint = fingerprint == "default" ? "\"\(self.fingerprint)\"" : fingerprint { parts.append("\"fingerprint\": \(fingerprint)") }
            if let refs = refs == "default" ? self.refs : refs { parts.append("\"refs\": \(refs)") }
            if !extra.isEmpty { parts.append(extra) }
            return "{" + parts.joined(separator: ", ") + "}"
        }

        /// What `isOutOfDate` is for a list holding one task `x` and this raw `inputs` value (nil leaves the key out); the tasks are checked too.
        func state(_ inputs: String?, label: String) async -> Bool? {
            project.writeTodo("{\"format\": 1, \"written_at\": \"w\", \"tasks\": [{\"id\": \"x\", \"for\": \"agent\", \"kind\": \"report\", \"what\": \"w\", \"why\": \"v\"}]"
                              + (inputs.map { ", \"inputs\": \($0)" } ?? "") + "}")
            switch await project.tasksResult() {
            case .success(let list?):
                #expect(list.tasks.map(\.id) == ["x"] && list.writtenAt == "w", "clause 6.2: expected the task x as written whatever the inputs (\(label)), got \(list.tasks.map(\.id))")
                return list.isOutOfDate
            case let other:
                Issue.record("clause 6.2: expected a list for \(label), got \(other)")
                return nil
            }
        }
    }

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: example: paths holding the number 1 as well, no refs, refs that is [], main recorded as 1, or main's commit in capitals, each makes it out of date")
    func exampleShapes() async throws {
        let r = try Recorded()
        let good = await r.state(r.inputs(), label: "the recorded state")
        #expect(good == false, "instrument fault: expected the list as recorded (paths, fingerprint and refs as they are) not out of date, got \(String(describing: good))")
        guard r.main.contains(where: { $0.isLetter }) else {
            Issue.record("instrument fault: main's commit \(r.main) holds no letter, so capitals can't differ from it")
            return
        }
        let cases: [(String, String)] = [
            ("paths holding the number 1 as well", r.inputs(paths: #"["specs", "units/u", "clear/VERSION", 1]"#)),
            ("no refs", r.inputs(refs: nil)),
            ("\"refs\": []", r.inputs(refs: "[]")),
            ("\"main\": 1 in refs", r.inputs(refs: #"{"main": 1, "clear-records": null}"#)),
            ("main's commit recorded in capitals", r.inputs(refs: #"{"main": "\#(r.main.uppercased())", "clear-records": null}"#)),
        ]
        for (label, inputs) in cases {
            let state = await r.state(inputs, label: label)
            #expect(state == true, "clause 6.2: expected the list out of date for \(label), got \(String(describing: state))")
        }
    }

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: inputs that aren't an object, or lack a paths array of strings, a fingerprint string or a refs object of strings or null, make it out of date")
    func eachShapeFault() async throws {
        let r = try Recorded()
        let good = await r.state(r.inputs(), label: "the recorded state")
        #expect(good == false, "instrument fault: expected the list as recorded not out of date, got \(String(describing: good))")
        var cases: [(String, String?)] = [
            ("no inputs", nil), ("inputs null", "null"), ("inputs []", "[]"), ("inputs a string", "\"specs\""), ("inputs a number", "5"), ("inputs true", "true"), ("inputs {}", "{}"),
            ("inputs holding only paths", "{\"paths\": \(r.paths)}"), ("inputs holding only a fingerprint", "{\"fingerprint\": \"\(r.fingerprint)\"}"),
            ("inputs holding only refs", "{\"refs\": \(r.refs)}"),
            ("inputs as a list of the three parts", "[\(r.paths), \"\(r.fingerprint)\", \(r.refs)]"),
        ]
        let parts: [(String, String?, String?, String?)] = [
            ("no paths", nil, "default", "default"), ("no fingerprint", "default", nil, "default"), ("no refs", "default", "default", nil),
            ("paths a string", "\"specs\"", "default", "default"), ("paths null", "null", "default", "default"), ("paths an object", "{}", "default", "default"),
            ("paths a number", "1", "default", "default"), ("paths true", "true", "default", "default"),
            ("paths holding null", #"["specs", "units/u", "clear/VERSION", null]"#, "default", "default"),
            ("paths holding true", #"["specs", "units/u", "clear/VERSION", true]"#, "default", "default"),
            ("paths holding a list", #"["specs", "units/u", "clear/VERSION", ["specs"]]"#, "default", "default"),
            ("paths holding an object", #"["specs", "units/u", "clear/VERSION", {"p": "specs"}]"#, "default", "default"),
            ("paths holding 1.5", #"["specs", "units/u", "clear/VERSION", 1.5]"#, "default", "default"),
            ("paths that is only a number", "[1]", "default", "default"),
            ("fingerprint a number", "default", "5", "default"), ("fingerprint null", "default", "null", "default"), ("fingerprint true", "default", "true", "default"),
            ("fingerprint a list", "default", "[\"\(r.fingerprint)\"]", "default"), ("fingerprint an object", "default", "{}", "default"),
            ("refs null", "default", "default", "null"), ("refs a string", "default", "default", "\"main\""), ("refs a number", "default", "default", "1"),
            ("refs true", "default", "default", "true"), ("refs a list of names", "default", "default", "[\"main\"]"),
            ("refs a list holding the object", "default", "default", "[\(r.refs)]"),
            ("a ref that is a number", "default", "default", #"{"main": 1}"#), ("a ref that is 1.5", "default", "default", #"{"main": 1.5}"#),
            ("a ref that is true", "default", "default", #"{"main": true}"#), ("a ref that is false", "default", "default", #"{"main": false}"#),
            ("a ref that is a list", "default", "default", #"{"main": ["x"]}"#), ("a ref that is an object", "default", "default", #"{"main": {}}"#),
            ("a ref that is a number, for a branch that doesn't exist", "default", "default", "{\"main\": \"\(r.main)\", \"nope\": 0}"),
            ("a ref that is a list, for a branch that doesn't exist", "default", "default", "{\"main\": \"\(r.main)\", \"nope\": []}"),
        ]
        for (label, paths, fingerprint, refs) in parts { cases.append((label, r.inputs(paths: paths, fingerprint: fingerprint, refs: refs))) }
        for (label, inputs) in cases {
            let state = await r.state(inputs, label: label)
            #expect(state == true, "clause 6.2: expected the list out of date for \(label), got \(String(describing: state))")
        }
    }

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: inputs of the right shape are judged by their files and branches, and other keys in them, or an empty refs, change nothing")
    func rightShapes() async throws {
        let r = try Recorded()
        let cases: [(String, String, Bool)] = [
            ("as recorded", r.inputs(), false),
            ("other keys beside the three", r.inputs(extra: "\"generator\": \"clear todo\", \"count\": 3, \"nested\": {\"a\": [1, null]}"), false),
            ("the keys in another order", "{\"refs\": \(r.refs), \"fingerprint\": \"\(r.fingerprint)\", \"paths\": \(r.paths)}", false),
            ("an empty refs", r.inputs(refs: "{}"), false),
            ("a branch that doesn't exist, recorded null", r.inputs(refs: "{\"main\": \"\(r.main)\", \"nope\": null}"), false),
            ("the files as they are but a wrong fingerprint", r.inputs(fingerprint: "\"000000000000\""), true),
            ("main recorded as another commit", r.inputs(refs: "{\"main\": \"\(String(repeating: "0", count: 40))\"}"), true),
        ]
        for (label, inputs, outOfDate) in cases {
            let state = await r.state(inputs, label: label)
            #expect(state == outOfDate, "clause 6.2: expected out of date \(outOfDate) for \(label), got \(String(describing: state))")
        }
    }

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: a recorded commit is compared as written: capitals, a mix, an abbreviation, extra white space or a prefix of the real one is another commit")
    func commitAsWritten() async throws {
        let r = try Recorded()
        guard r.main.contains(where: { $0.isLetter }) else {
            Issue.record("instrument fault: main's commit \(r.main) holds no letter")
            return
        }
        let main = r.main
        let mixed = String(main.enumerated().map { $0.offset % 2 == 0 ? Character($0.element.uppercased()) : $0.element })
        let cases: [(String, String)] = [
            ("all capitals", main.uppercased()), ("capitals and lower case", mixed), ("its first 12 digits", String(main.prefix(12))), ("its first 39 digits", String(main.dropLast())),
            ("a trailing line break", main + "\n"), ("a trailing space", main + " "), ("a leading space", " " + main), ("with refs/heads/main before it", "refs/heads/main " + main),
            ("the commit twice", main + main), ("the empty text", ""),
        ]
        for (label, written) in cases {
            let state = await r.state(r.inputs(refs: "{\"main\": \(Self.quoted(written)), \"clear-records\": null}"), label: label)
            #expect(state == true, "clause 6.2: expected the commit recorded as \(label) (\(written.debugDescription)) to differ from \(main): out of date, got \(String(describing: state))")
        }
        let exact = await r.state(r.inputs(), label: "the commit as it is")
        #expect(exact == false, "clause 6.2: expected the commit recorded exactly as git writes it not out of date, got \(String(describing: exact))")
        // The same for a packed branch, and for clear-records.
        let records = try r.project.commitRecords(["a/reports/r.json": "{}\n"])
        try r.project.git(["pack-refs", "--all"])
        let packed = await r.state(r.inputs(refs: "{\"main\": \"\(main)\", \"clear-records\": \"\(records)\"}"), label: "packed branches as written")
        #expect(packed == false, "clause 6.2: expected packed branches recorded exactly not out of date, got \(String(describing: packed))")
        if records.contains(where: { $0.isLetter }) {
            let capitals = await r.state(r.inputs(refs: "{\"main\": \"\(main)\", \"clear-records\": \"\(records.uppercased())\"}"), label: "clear-records in capitals")
            #expect(capitals == true, "clause 6.2: expected clear-records recorded in capitals out of date, got \(String(describing: capitals))")
        }
        let upperMain = await r.state(r.inputs(refs: "{\"main\": \"\(main.uppercased())\", \"clear-records\": \"\(records)\"}"), label: "a packed main in capitals")
        #expect(upperMain == true, "clause 6.2: expected a packed main recorded in capitals out of date, got \(String(describing: upperMain))")
    }

    static func quoted(_ text: String) -> String {
        let data = try! JSONSerialization.data(withJSONObject: [text], options: [])
        let array = String(decoding: data, as: UTF8.self)
        return String(array.dropFirst().dropLast())
    }
}
