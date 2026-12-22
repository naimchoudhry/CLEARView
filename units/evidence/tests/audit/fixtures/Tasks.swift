import Foundation
import EvidenceContract

/// One task of a remaining tasks list as a test writes it into `clear/todo.json` (evidence#6.5), and the
/// `EvidenceTask` the clause says it reads as.
nonisolated struct TaskModel {
    var id: String
    var forWord: String = "person"
    var kind: String = "gate1"
    var what: String = "What"
    var why: String = "Why"
    var subject: String? = nil
    var spec: String? = nil
    var ticket: String? = nil
    var clause: String? = nil
    var path: String? = nil
    var command: String? = nil
    /// The task's `actions` (evidence#6.6); nil leaves the key out.
    var actions: [ActionModel]? = nil

    /// The kind as 6.5 reads it: the eight words, else the word as written.
    static func kind(_ word: String) -> EvidenceTaskKind {
        switch word {
        case "gate1": .gate1
        case "gate2": .gate2
        case "handcheck": .handCheck
        case "process": .processDelta
        case "report": .report
        case "observe": .observe
        case "findings": .findings
        case "backlog": .backlog
        default: .other(word)
        }
    }

    /// What the reader should give for this task.
    var expected: EvidenceTask {
        EvidenceTask(id: id, waitsOn: forWord == "agent" ? .agent : .person, kind: Self.kind(kind), what: what, subject: subject, why: why,
                     spec: spec, ticket: ticket, clause: clause, path: path, command: command,
                     actions: (actions ?? []).map(\.expected))
    }

    /// The JSON object. A missing optional field is left out, or written as null when `nulls` is true.
    func object(nulls: Bool = false) -> [String: Any] {
        var out: [String: Any] = ["id": id, "for": forWord, "kind": kind, "what": what, "why": why]
        for (key, value) in [("subject", subject), ("spec", spec), ("ticket", ticket), ("clause", clause), ("path", path), ("command", command)] {
            if let value { out[key] = value } else if nulls { out[key] = NSNull() }
        }
        if let actions { out["actions"] = actions.map { $0.object() } }
        return out
    }
}

/// One action of a task as a test writes it (evidence#6.6), and the `EvidenceTaskAction` the clause says it reads as.
nonisolated struct ActionModel {
    var action: String
    var args: [String] = []
    /// nil leaves the key out.
    var note: String? = nil
    /// `times`, written as a Bool; nil leaves the key out.
    var times: Bool? = nil

    /// The action as 6.6 reads it: the six words, else the word as written.
    static func kind(_ word: String) -> EvidenceTaskActionKind {
        switch word {
        case "approve": .approve
        case "pass": .pass
        case "fail": .fail
        case "renew": .renew
        case "sign": .sign
        case "run": .run
        default: .other(word)
        }
    }

    var expected: EvidenceTaskAction { EvidenceTaskAction(kind: Self.kind(action), arguments: args, note: note, times: times == true) }

    func object() -> [String: Any] {
        var out: [String: Any] = ["action": action, "args": args]
        if let note { out["note"] = note }
        if let times { out["times"] = times }
        return out
    }
}

/// Writing a remaining tasks list.
nonisolated enum Tasks {
    /// A `clear/todo.json` text. `format`, `writtenAt`, `tasks` and `inputs` are written as given; pass nil to leave a
    /// key out.
    static func json(format: Any? = 1, writtenAt: Any? = "2026-12-08T21:04:05Z", tasks: Any? = [Any](), inputs: Any? = nil,
                     extra: [String: Any] = [:]) -> String {
        var object: [String: Any] = extra
        if let format { object["format"] = format }
        if let writtenAt { object["written_at"] = writtenAt }
        if let tasks { object["tasks"] = tasks }
        if let inputs { object["inputs"] = inputs }
        let data = try! JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes, .prettyPrinted])
        return String(decoding: data, as: UTF8.self) + "\n"
    }

    static func list(_ tasks: [TaskModel], writtenAt: String = "2026-12-08T21:04:05Z", inputs: Any? = nil, nulls: Bool = false) -> String {
        json(writtenAt: writtenAt, tasks: tasks.map { $0.object(nulls: nulls) }, inputs: inputs)
    }

    /// The `inputs` object 6.2 reads; a nil ref is written as null.
    static func inputs(paths: [String], fingerprint: String, refs: [String: String?]) -> [String: Any] {
        ["paths": paths, "fingerprint": fingerprint, "refs": Dictionary(uniqueKeysWithValues: refs.map { ($0.key, $0.value.map { $0 as Any } ?? NSNull() as Any) })]
    }
}

extension Project {
    var todoPath: String { "clear/todo.json" }
    func writeTodo(_ text: String) { write(todoPath, text) }

    /// The remaining tasks list the reader gives for this project.
    func tasks() async throws(EvidenceError) -> EvidenceTaskList? { try await makeReader().tasks(of: root) }
}

extension Project {
    /// What `tasks(of:)` gives for this project: the list (or nil), or the error.
    func tasksResult() async -> Result<EvidenceTaskList?, EvidenceError> {
        do { return .success(try await makeReader().tasks(of: root)) } catch { return .failure(error) }
    }

    /// The list, failing the test when there is none or the reader throws.
    func list() async throws -> EvidenceTaskList {
        switch await tasksResult() {
        case .success(let list?): return list
        case .success(nil): throw Git.Failure(description: "expected a list, got none")
        case .failure(let error): throw Git.Failure(description: "expected a list, got \(error)")
        }
    }
}
