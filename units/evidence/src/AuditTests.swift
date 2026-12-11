// clear-implements: evidence#1.2
// clear-implements: evidence#1.3
// clear-implements: evidence#1.4
// clear-implements: evidence#1.5
import Foundation
import EvidenceContract

/// An audit test, with the clauses its tag cites.
nonisolated struct TaggedTest {
    let test: EvidenceTest
    /// Each `<spec>#<id>` its `clear-clause:` line references, in order.
    let refs: [(spec: String, id: String)]
}

/// Audit tests, found as `clear/bin/clear`'s `audit_test_sources` finds them (evidence#1.2, #1.3).
nonisolated enum AuditTests {
    /// Every audit test in the `.swift` files under `units/<unit>/tests/audit/`.
    static func tests(of unit: String, in folder: ProjectFolder) throws(EvidenceError) -> [TaggedTest] {
        var found: [TaggedTest] = []
        for file in folder.files(under: "units/\(unit)/tests/audit") where file.hasSuffix(".swift") {
            let data: Data
            do {
                data = try folder.data(file)
            } catch {
                throw .unreadable("\(file) can't be read.")
            }
            found += tests(in: String(decoding: data, as: UTF8.self), file: file)
        }
        return found
    }

    /// The tests in one file's text: each `clear-clause:` line followed within the next 8 lines by `@Test("<name>"`.
    static func tests(in text: String, file: String) -> [TaggedTest] {
        let lines = text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
        var found: [TaggedTest] = []
        for k in lines.indices {
            guard let clauseTag = tag(in: lines[k]), clauseTag.kind == "clause" else { continue }
            let window = lines[(k + 1)..<min(k + 9, lines.count)].joined(separator: "\n")
            guard let attribute = testAttribute(in: window) else { continue }
            var needs: Set<String> = []
            for next in lines[(k + 1)..<min(k + 4, lines.count)] {
                if let needsTag = tag(in: next), needsTag.kind == "needs" {
                    for name in needsTag.value.split(separator: ",") {
                        let trimmed = name.trimmingCharacters(in: .whitespaces)
                        if !trimmed.isEmpty {
                            needs.insert(trimmed)
                        }
                    }
                }
            }
            let attributes = window[attribute.start...].components(separatedBy: "func ").first ?? ""
            let test = EvidenceTest(name: attribute.name, file: file, line: k + 1, function: function(in: window),
                                    needs: needs, isDisabled: attributes.contains(".disabled("),
                                    comment: comment(above: k, in: lines), steps: steps(in: attributes))
            found.append(TaggedTest(test: test, refs: refs(in: clauseTag.value)))
        }
        return found
    }

    /// A disabled test's steps: the rest of the string its `.disabled(` holds first, with its escapes read, after
    /// "NOT RUN: needs " and its needs, which end at the first ": " outside parentheses; or nil (evidence#1.5).
    static func steps(in attributes: String) -> String? {
        guard let found = attributes.range(of: ".disabled(") else { return nil }
        var rest = attributes[found.upperBound...].drop(while: \.isWhitespace)
        guard rest.first == "\"" else { return nil }
        rest = rest.dropFirst()
        var text = ""
        var closed = false
        while let character = rest.first {
            rest = rest.dropFirst()
            if character == "\"" {
                closed = true
                break
            } else if character == "\\" {
                guard let escaped = rest.first, !escaped.isNewline else { break }
                text.append(escaped)
                rest = rest.dropFirst()
            } else {
                text.append(character)
            }
        }
        let prefix = "NOT RUN: needs "
        guard closed, text.hasPrefix(prefix) else { return nil }
        var depth = 0
        var index = text.index(text.startIndex, offsetBy: prefix.count)
        while index < text.endIndex {
            switch text[index] {
            case "(": depth += 1
            case ")": depth = max(depth - 1, 0)
            case ":" where depth == 0 && text[text.index(after: index)...].hasPrefix(" "):
                let steps = String(text[text.index(index, offsetBy: 2)...])
                return steps.isEmpty ? nil : steps
            default: break
            }
            index = text.index(after: index)
        }
        return nil
    }

    /// The leftmost `clear-<kind>: <value>` in a line, as `clear/bin/clear`'s `TAG` finds it.
    static func tag(in line: Substring) -> (kind: Substring, value: Substring)? {
        var from = line.startIndex
        while let found = line[from...].range(of: "clear-") {
            let after = line[found.upperBound...]
            for kind in ["contract", "implements", "clause", "budget", "needs"] where after.hasPrefix(kind + ":") {
                let rest = after.dropFirst(kind.count + 1)
                if !rest.isEmpty {
                    let value = rest.drop(while: \.isWhitespace)
                    return (after.prefix(kind.count), value.isEmpty ? rest.suffix(1) : value)
                }
            }
            from = line.index(after: found.lowerBound)
        }
        return nil
    }

    /// The first `@Test(` in `window` followed by a string, with the string's escapes read.
    static func testAttribute(in window: String) -> (name: String, start: String.Index)? {
        var from = window.startIndex
        while let found = window[from...].range(of: "@Test(") {
            from = found.upperBound
            var rest = window[found.upperBound...].drop(while: \.isWhitespace)
            guard rest.first == "\"" else { continue }
            rest = rest.dropFirst()
            var name = ""
            var closed = false
            while let character = rest.first {
                rest = rest.dropFirst()
                if character == "\"" {
                    closed = true
                    break
                } else if character == "\\" {
                    guard let escaped = rest.first, !escaped.isNewline else { break }
                    name.append(escaped)
                    rest = rest.dropFirst()
                } else {
                    name.append(character)
                }
            }
            if closed {
                return (name, found.lowerBound)
            }
        }
        return nil
    }

    /// The name after the first `func ` in `window`, or nil.
    static func function(in window: String) -> String? {
        guard let found = window.range(of: "func ") else { return nil }
        let rest = window[found.upperBound...].drop(while: { $0 == " " || $0 == "\t" })
        let name = rest.prefix(while: Identifiers.isWordCharacter)
        return name.isEmpty ? nil : String(name)
    }

    /// The first line of the `//` or `///` comment lines that end just above the tag on line `k`, without its
    /// slashes and the space after them, leaving out `clear-` tags and `MARK:` lines.
    static func comment(above k: Int, in lines: [Substring]) -> String? {
        var block: [String] = []
        var above = k - 1
        while above >= 0 {
            let line = lines[above].drop(while: \.isWhitespace)
            guard line.hasPrefix("//") else { break }
            var text = line.drop(while: { $0 == "/" })
            if text.first == " " {
                text = text.dropFirst()
            }
            block.insert(text.trimmingCharacters(in: .whitespaces), at: 0)
            above -= 1
        }
        return block.first { !$0.isEmpty && !$0.hasPrefix("clear-") && !$0.hasPrefix("MARK:") }
    }

    /// Each `<spec>#<id>` in a tag's value, as `clear/bin/clear`'s `REF` finds them.
    static func refs(in value: Substring) -> [(spec: String, id: String)] {
        let characters = Array(value)
        func isSpecCharacter(_ c: Character) -> Bool {
            c.isASCII && (c.isLowercase || c.isNumber || c == "-")
        }
        var found: [(spec: String, id: String)] = []
        var i = 0
        while i < characters.count {
            guard isSpecCharacter(characters[i]) else {
                i += 1
                continue
            }
            var j = i
            while j < characters.count, isSpecCharacter(characters[j]) {
                j += 1
            }
            if j < characters.count, characters[j] == "#", let end = idEnd(characters, from: j + 1) {
                found.append((String(characters[i..<j]), String(characters[(j + 1)..<end])))
                i = end
            } else {
                i = j
            }
        }
        return found
    }

    /// Where an ID that starts at `start` ends: two or more numbers joined by dots, then an optional lowercase letter.
    private static func idEnd(_ characters: [Character], from start: Int) -> Int? {
        var k = start
        var numbers = 0
        while true {
            let first = k
            while k < characters.count, characters[k].isASCIIDigit {
                k += 1
            }
            guard k > first else { return nil }
            numbers += 1
            guard k + 1 < characters.count, characters[k] == ".", characters[k + 1].isASCIIDigit else { break }
            k += 1
        }
        guard numbers >= 2 else { return nil }
        if k < characters.count, characters[k].isASCII, characters[k].isLowercase {
            k += 1
        }
        return k
    }
}
