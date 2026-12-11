// clear-implements: evidence#6.5
import Foundation

/// A JSON value, read strictly as RFC 8259 writes JSON: `JSONSerialization` and `JSONDecoder` both take a trailing
/// comma, which isn't JSON (evidence#6.5).
nonisolated enum JSONValue {
    case null
    case bool(Bool)
    /// A number, as written, so that a reason can name it as the file does.
    case number(String)
    case string(String)
    case array([JSONValue])
    /// An object; where a name comes twice, the later value is kept.
    case object([String: JSONValue])

    /// How deep arrays and objects may nest, as RFC 8259 lets a reader set: a remaining tasks list nests six deep.
    static let deepest = 100

    enum Failure: Error {
        case notJSON
        case tooDeep
    }

    /// The value that `text` holds, with nothing but white space around it.
    static func parse(_ text: String) throws(Failure) -> JSONValue {
        var reader = JSONReader(scalars: Array(text.unicodeScalars))
        let value = try reader.value(depth: 0)
        reader.skipSpace()
        guard reader.isAtEnd else { throw .notJSON }
        return value
    }

    /// The value as a reason names it: a number or a word as written, a string in quotes, a list or an object by kind.
    var shown: String {
        switch self {
        case .null: "null"
        case .bool(let value): value ? "true" : "false"
        case .number(let text): text
        case .string(let text): "\"\(text)\""
        case .array: "a list"
        case .object: "an object"
        }
    }
}

/// Reads one JSON value at a time from the text's Unicode scalars.
private nonisolated struct JSONReader {
    let scalars: [Unicode.Scalar]
    var index = 0

    var isAtEnd: Bool { index == scalars.count }

    mutating func skipSpace() {
        while index < scalars.count {
            switch scalars[index] {
            case " ", "\t", "\n", "\r": index += 1
            default: return
            }
        }
    }

    mutating func value(depth: Int) throws(JSONValue.Failure) -> JSONValue {
        skipSpace()
        guard let first = peek() else { throw .notJSON }
        switch first {
        case "{": return try object(depth: depth)
        case "[": return try array(depth: depth)
        case "\"": return .string(try string())
        case "t": try word("true"); return .bool(true)
        case "f": try word("false"); return .bool(false)
        case "n": try word("null"); return .null
        default: return try number()
        }
    }

    private mutating func object(depth: Int) throws(JSONValue.Failure) -> JSONValue {
        guard depth < JSONValue.deepest else { throw .tooDeep }
        index += 1
        var members: [String: JSONValue] = [:]
        skipSpace()
        if take("}") { return .object(members) }
        while true {
            skipSpace()
            guard peek() == "\"" else { throw .notJSON }
            let name = try string()
            skipSpace()
            guard take(":") else { throw .notJSON }
            members[name] = try value(depth: depth + 1)
            skipSpace()
            if take(",") { continue }
            guard take("}") else { throw .notJSON }
            return .object(members)
        }
    }

    private mutating func array(depth: Int) throws(JSONValue.Failure) -> JSONValue {
        guard depth < JSONValue.deepest else { throw .tooDeep }
        index += 1
        var elements: [JSONValue] = []
        skipSpace()
        if take("]") { return .array(elements) }
        while true {
            elements.append(try value(depth: depth + 1))
            skipSpace()
            if take(",") { continue }
            guard take("]") else { throw .notJSON }
            return .array(elements)
        }
    }

    private mutating func string() throws(JSONValue.Failure) -> String {
        index += 1
        var text = String.UnicodeScalarView()
        while let scalar = next() {
            switch scalar {
            case "\"": return String(text)
            case "\\": text.append(try escaped())
            default:
                guard scalar.value >= 0x20 else { throw .notJSON }
                text.append(scalar)
            }
        }
        throw .notJSON
    }

    /// The character an escape after a backslash stands for; a `\u` escape of a character outside the Basic
    /// Multilingual Plane is a pair of UTF-16 surrogates, and a surrogate on its own is no character.
    private mutating func escaped() throws(JSONValue.Failure) -> Unicode.Scalar {
        guard let scalar = next() else { throw .notJSON }
        switch scalar {
        case "\"", "\\", "/": return scalar
        case "b": return "\u{8}"
        case "f": return "\u{C}"
        case "n": return "\n"
        case "r": return "\r"
        case "t": return "\t"
        case "u":
            let unit = try utf16Unit()
            switch unit {
            case 0xD800...0xDBFF:
                guard take("\\"), take("u") else { throw .notJSON }
                let low = try utf16Unit()
                guard (0xDC00...0xDFFF).contains(low),
                      let paired = Unicode.Scalar(0x10000 + ((unit - 0xD800) << 10) + (low - 0xDC00)) else {
                    throw .notJSON
                }
                return paired
            default:
                guard let single = Unicode.Scalar(unit) else { throw .notJSON }
                return single
            }
        default: throw .notJSON
        }
    }

    private mutating func utf16Unit() throws(JSONValue.Failure) -> UInt32 {
        var unit: UInt32 = 0
        for _ in 0..<4 {
            guard let scalar = next() else { throw .notJSON }
            let digit: UInt32
            switch scalar {
            case "0"..."9": digit = scalar.value - 0x30
            case "a"..."f": digit = scalar.value - 0x61 + 10
            case "A"..."F": digit = scalar.value - 0x41 + 10
            default: throw .notJSON
            }
            unit = unit << 4 | digit
        }
        return unit
    }

    /// A number: an optional minus, an integer part with no leading zero, then an optional fraction and exponent.
    private mutating func number() throws(JSONValue.Failure) -> JSONValue {
        let start = index
        _ = take("-")
        guard let first = peek(), isDigit(first) else { throw .notJSON }
        index += 1
        if first != "0" {
            while let scalar = peek(), isDigit(scalar) { index += 1 }
        }
        if take(".") {
            try digits()
        }
        if take("e") || take("E") {
            if !take("+") {
                _ = take("-")
            }
            try digits()
        }
        return .number(String(String.UnicodeScalarView(scalars[start..<index])))
    }

    private mutating func digits() throws(JSONValue.Failure) {
        guard let first = peek(), isDigit(first) else { throw .notJSON }
        while let scalar = peek(), isDigit(scalar) { index += 1 }
    }

    private func isDigit(_ scalar: Unicode.Scalar) -> Bool {
        ("0"..."9").contains(scalar)
    }

    private mutating func word(_ word: String) throws(JSONValue.Failure) {
        for scalar in word.unicodeScalars {
            guard next() == scalar else { throw .notJSON }
        }
    }

    private func peek() -> Unicode.Scalar? {
        index < scalars.count ? scalars[index] : nil
    }

    private mutating func next() -> Unicode.Scalar? {
        guard index < scalars.count else { return nil }
        defer { index += 1 }
        return scalars[index]
    }

    private mutating func take(_ scalar: Unicode.Scalar) -> Bool {
        guard peek() == scalar else { return false }
        index += 1
        return true
    }
}
