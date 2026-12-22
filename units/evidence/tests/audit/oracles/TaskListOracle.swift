import Foundation
import EvidenceContract

/// Evidence#6.5 and #6.6 read from the clause alone, with a strict JSON reader of its own (so that it doesn't share the
/// leniencies of a library's: a trailing comma isn't JSON).
nonisolated enum TaskListOracle {
    enum Outcome: Equatable {
        case list(writtenAt: String, tasks: [EvidenceTask])
        case unreadable
    }

    indirect enum JSON {
        case null, bool(Bool), number(Double), string(String), array([JSON]), object([String: JSON])
    }

    static func read(_ data: Data) -> Outcome {
        guard let text = String(data: data, encoding: .utf8), let root = parse(Array(text.unicodeScalars)),
              case .object(let object) = root else { return .unreadable }
        guard case .number(let format)? = object["format"], format == 1,
              case .string(let writtenAt)? = object["written_at"], case .array(let items)? = object["tasks"] else { return .unreadable }
        var tasks: [EvidenceTask] = []
        var seen = Set<String>()
        for item in items {
            guard case .object(let t) = item, case .string(let id)? = t["id"], case .string(let who)? = t["for"],
                  case .string(let kind)? = t["kind"], case .string(let what)? = t["what"], case .string(let why)? = t["why"],
                  who == "person" || who == "agent", seen.insert(id).inserted else { return .unreadable }
            func optional(_ key: String) -> String? { if case .string(let s)? = t[key] { s } else { nil } }
            // Evidence#6.6: no `actions` key means none; anything but an array of well-formed actions can't be read.
            var actions: [EvidenceTaskAction] = []
            if let given = t["actions"] {
                guard case .array(let list) = given else { return .unreadable }
                for entry in list {
                    guard case .object(let a) = entry, case .string(let word)? = a["action"], case .array(let args)? = a["args"] else { return .unreadable }
                    var arguments: [String] = []
                    for arg in args {
                        guard case .string(let s) = arg else { return .unreadable }
                        arguments.append(s)
                    }
                    var note: String? = nil
                    if case .string(let s)? = a["note"] { note = s }
                    // Only `"times": true` is true; anything else, or no key, is false.
                    var times = false
                    if case .bool(true)? = a["times"] { times = true }
                    actions.append(EvidenceTaskAction(kind: ActionModel.kind(word), arguments: arguments, note: note, times: times))
                }
            }
            tasks.append(EvidenceTask(id: id, waitsOn: who == "agent" ? .agent : .person, kind: TaskModel.kind(kind), what: what, subject: optional("subject"), why: why,
                                      spec: optional("spec"), ticket: optional("ticket"), clause: optional("clause"),
                                      path: optional("path"), command: optional("command"), actions: actions))
        }
        return .list(writtenAt: writtenAt, tasks: tasks)
    }

    // A strict RFC 8259 reader over unicode scalars; ASCII-only escapes are enough for the generated input.
    static func parse(_ s: [Unicode.Scalar]) -> JSON? {
        var i = 0
        func skip() { while i < s.count, [" ", "\t", "\n", "\r"].contains(s[i]) { i += 1 } }
        func literal(_ word: String) -> Bool {
            let w = Array(word.unicodeScalars)
            guard i + w.count <= s.count, Array(s[i..<(i + w.count)]) == w else { return false }
            i += w.count
            return true
        }
        func string() -> String? {
            guard i < s.count, s[i] == "\"" else { return nil }
            i += 1
            var out = String.UnicodeScalarView()
            while i < s.count {
                let c = s[i]
                i += 1
                if c == "\"" { return String(out) }
                if c.value < 0x20 { return nil }
                if c != "\\" { out.append(c); continue }
                guard i < s.count else { return nil }
                let e = s[i]
                i += 1
                switch e {
                case "\"", "\\", "/": out.append(e)
                case "b": out.append("\u{8}")
                case "f": out.append("\u{c}")
                case "n": out.append("\n")
                case "r": out.append("\r")
                case "t": out.append("\t")
                case "u":
                    guard i + 4 <= s.count, let v = UInt32(String(String.UnicodeScalarView(s[i..<(i + 4)])), radix: 16),
                          let scalar = Unicode.Scalar(v) else { return nil }
                    i += 4
                    out.append(scalar)
                default: return nil
                }
            }
            return nil
        }
        func isDigit(_ c: Unicode.Scalar) -> Bool { c.value >= 48 && c.value <= 57 }
        func number() -> Double? {
            let start = i
            if i < s.count, s[i] == "-" { i += 1 }
            guard i < s.count, isDigit(s[i]) else { return nil }
            if s[i] == "0" { i += 1 } else { while i < s.count, isDigit(s[i]) { i += 1 } }
            if i < s.count, s[i] == "." {
                i += 1
                guard i < s.count, isDigit(s[i]) else { return nil }
                while i < s.count, isDigit(s[i]) { i += 1 }
            }
            if i < s.count, s[i] == "e" || s[i] == "E" {
                i += 1
                if i < s.count, s[i] == "+" || s[i] == "-" { i += 1 }
                guard i < s.count, isDigit(s[i]) else { return nil }
                while i < s.count, isDigit(s[i]) { i += 1 }
            }
            return Double(String(String.UnicodeScalarView(s[start..<i])))
        }
        func value(_ depth: Int) -> JSON? {
            guard depth < 100 else { return nil }
            skip()
            guard i < s.count else { return nil }
            switch s[i] {
            case "{":
                i += 1
                var object: [String: JSON] = [:]
                skip()
                if i < s.count, s[i] == "}" { i += 1; return .object(object) }
                while true {
                    skip()
                    guard let key = string() else { return nil }
                    skip()
                    guard i < s.count, s[i] == ":" else { return nil }
                    i += 1
                    guard let v = value(depth + 1) else { return nil }
                    object[key] = v
                    skip()
                    guard i < s.count else { return nil }
                    if s[i] == "," { i += 1; continue }
                    if s[i] == "}" { i += 1; return .object(object) }
                    return nil
                }
            case "[":
                i += 1
                var array: [JSON] = []
                skip()
                if i < s.count, s[i] == "]" { i += 1; return .array(array) }
                while true {
                    guard let v = value(depth + 1) else { return nil }
                    array.append(v)
                    skip()
                    guard i < s.count else { return nil }
                    if s[i] == "," { i += 1; continue }
                    if s[i] == "]" { i += 1; return .array(array) }
                    return nil
                }
            case "\"": return string().map(JSON.string)
            case "t": return literal("true") ? .bool(true) : nil
            case "f": return literal("false") ? .bool(false) : nil
            case "n": return literal("null") ? .null : nil
            default: return number().map(JSON.number)
            }
        }
        guard let v = value(0) else { return nil }
        skip()
        return i == s.count ? v : nil
    }
}
