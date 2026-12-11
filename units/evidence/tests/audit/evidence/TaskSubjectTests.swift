import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 6.5, the `subject` of a task (CV-12, the owner's review of 1.4 (8)): read where it is a string, as `spec`
/// or `path` are, and none otherwise.
@Suite("evidence#6.5 subject")
struct TaskSubjectTests {
    /// Values a `subject` can hold that aren't a string, as JSON text.
    nonisolated static let notStrings: [(String, String)] = [
        ("a number", "7"), ("a fraction", "1.5"), ("zero", "0"), ("true", "true"), ("false", "false"), ("null", "null"),
        ("an empty array", "[]"), ("an array of text", "[\"CV-1\"]"), ("an empty object", "{}"), ("an object", "{\"a\": \"b\"}"),
    ]

    /// A one-task list whose `subject` is the JSON text `value`, or has none when `value` is nil.
    func read(subject value: String?) async throws -> EvidenceTask {
        let member = value.map { ", \"subject\": \($0)" } ?? ""
        let p = Project()
        p.writeTodo("{\"format\": 1, \"written_at\": \"w\", \"tasks\": [{\"id\": \"x\", \"for\": \"person\", \"kind\": \"gate1\", \"what\": \"Gate 1 for CV-1 (a), as spec\", \"why\": \"v\"\(member)}]}")
        let list = try await p.list()
        guard let task = list.tasks.first, list.tasks.count == 1 else {
            throw Git.Failure(description: "expected one task, got \(list.tasks.count)")
        }
        return task
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: example: a task whose subject is a string has that subject, and one whose subject is the number 7 has none")
    func exampleSubject() async throws {
        let p = Project()
        p.writeTodo(TaskListTests.exampleJSON)
        let list = try await p.list()
        #expect(list.tasks.count == 2, "clause 6.5: expected two tasks, got \(list.tasks.count)")
        #expect(list.tasks.first?.subject == "CV-1 (a), as spec", "clause 6.5: expected the first task's subject \"CV-1 (a), as spec\", got \(String(describing: list.tasks.first?.subject))")
        #expect(list.tasks.last?.subject == nil, "clause 6.5: expected no subject for the task whose subject is the number 7, got \(String(describing: list.tasks.last?.subject))")
        #expect(list.tasks.last?.what == "A report for a", "clause 6.5: expected the second task's what \"A report for a\", got \(String(describing: list.tasks.last?.what))")
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: a list written before, whose tasks have no subject, gives none, and the other fields as before")
    func noSubjectKey() async throws {
        let task = try await read(subject: nil)
        #expect(task.subject == nil, "clause 6.5: expected no subject for a task without the key, got \(String(describing: task.subject))")
        #expect(task.what == "Gate 1 for CV-1 (a), as spec" && task.why == "v" && task.kind == .gate1, "clause 6.5: expected the what, why and kind as written, got \(task)")
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: a subject that isn't a string (a number, boolean, array, object or null) gives none, and the list is still read")
    func subjectNotAString() async throws {
        for (label, text) in Self.notStrings {
            let task = try await read(subject: text)
            #expect(task.subject == nil, "clause 6.5: expected no subject for a subject that is \(label) (\(text)), got \(String(describing: task.subject))")
            #expect(task.what == "Gate 1 for CV-1 (a), as spec", "clause 6.5: expected the task's what as written beside a subject that is \(label), got \(task.what.debugDescription)")
        }
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: a subject that is a string is kept exactly, an empty one or white space included; what is untouched")
    func subjectKeptExactly() async throws {
        for text in ["", " ", "  \t ", "\n", "CV-1 (a), as spec", " lead", "trail ", "é ü ✓ 🙂", "e\u{301}", "quote \" and \\ and /", "null", "7", "[\"x\"]", "a\u{2028}b"] {
            let encoded = String(decoding: try JSONSerialization.data(withJSONObject: [text], options: [.withoutEscapingSlashes]).dropFirst().dropLast(), as: UTF8.self)
            let task = try await read(subject: encoded)
            #expect(task.subject == text, "clause 6.5: expected the subject \(text.debugDescription) as written, got \(String(describing: task.subject?.debugDescription))")
            #expect(task.what == "Gate 1 for CV-1 (a), as spec", "clause 6.5: expected the what as written beside the subject \(text.debugDescription), got \(task.what.debugDescription)")
        }
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: a task giving subject twice has the later value, as for any name given twice")
    func subjectGivenTwice() async throws {
        let p = Project()
        p.writeTodo("{\"format\": 1, \"written_at\": \"w\", \"tasks\": [{\"id\": \"x\", \"for\": \"person\", \"kind\": \"gate1\", \"what\": \"w\", \"why\": \"v\", \"subject\": \"first\", \"subject\": \"second\"}, {\"id\": \"y\", \"for\": \"person\", \"kind\": \"gate1\", \"what\": \"w\", \"why\": \"v\", \"subject\": \"first\", \"subject\": 7}]}")
        let list = try await p.list()
        #expect(list.tasks.first?.subject == "second", "clause 6.5: expected the later subject \"second\", got \(String(describing: list.tasks.first?.subject))")
        #expect(list.tasks.last?.subject == nil, "clause 6.5: expected no subject when the later value is a number, got \(String(describing: list.tasks.last?.subject))")
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: Must not: a subject is not worked out, from the what or any other field, when it is missing or isn't a string")
    func subjectNotWorkedOut() async throws {
        let p = Project()
        p.writeTodo(Tasks.list([TaskModel(id: "x", what: "Gate 1 for CV-1 (a), as spec", spec: "a", ticket: "CV-1", path: "specs/a/deltas/CV-1-add.md")]))
        let list = try await p.list()
        #expect(list.tasks.first?.subject == nil, "clause 6.5: expected no subject for a task that has none, whatever its other fields, got \(String(describing: list.tasks.first?.subject))")
    }

    nonisolated static let subjectPool = ["", " ", "CV-1 (a), as spec", "a", "é ü", "🙂", "quote \" \\ /", "line\nbreak", "tab\t", " lead", "trail ", "7", "null", "[1]"]

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: property: a generated list gives each task the subject it holds as a string, and none for any other value or no key")
    func propertySubjects() async throws {
        var rng = seededGenerator(610)
        let seed = rng.seed
        var strings = 0, others = 0
        for round in 0..<120 {
            var objects: [[String: Any]] = []
            var wants: [String?] = []
            // Every list has 2 to 6 tasks: the first holds a string subject and the second another value, so that
            // whatever the seed, there are at least 120 of each; the rest are drawn.
            for n in 0..<rng.int(2...6) {
                var object = TaskModel(id: "t\(n)", forWord: rng.pick(["person", "agent"]), kind: rng.pick(["gate1", "report", "lint"]),
                                       what: rng.pick(Self.subjectPool), why: rng.pick(Self.subjectPool)).object()
                let draw = rng.int(0...6)
                let choice = n == 0 ? 6 : n == 1 ? rng.int(0...5) : draw
                switch choice {
                case 0: break
                case 1: object["subject"] = NSNull()
                case 2: object["subject"] = rng.int(-5...100)
                case 3: object["subject"] = rng.chance(50)
                case 4: object["subject"] = rng.chance(50) ? [rng.pick(Self.subjectPool)] : [String: Any]()
                case 5: object["subject"] = ["k": rng.pick(Self.subjectPool)]
                default:
                    let text = rng.pick(Self.subjectPool)
                    object["subject"] = text
                    wants.append(text)
                    objects.append(object)
                    strings += 1
                    continue
                }
                wants.append(nil)
                objects.append(object)
                others += 1
            }
            let p = Project()
            p.writeTodo(Tasks.json(tasks: objects))
            let list = try await p.list()
            #expect(list.tasks.map(\.subject) == wants, "clause 6.5 (seed \(seed), round \(round)): expected the subjects \(wants), got \(list.tasks.map(\.subject))")
            #expect(list.tasks.map(\.id) == objects.map { $0["id"] as! String }, "clause 6.5 (seed \(seed), round \(round)): expected the file's order, got \(list.tasks.map(\.id))")
        }
        #expect(strings > 100 && others > 100, "instrument fault (seed \(seed)): only \(strings) string subjects and \(others) other values were generated")
    }
}
