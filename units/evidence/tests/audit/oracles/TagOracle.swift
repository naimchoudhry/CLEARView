import Foundation

/// Evidence#1.2 and #1.3 read from the clauses alone: the tagged tests of one Swift file.
nonisolated enum TagOracle {
    struct Found: Equatable {
        let refs: [String]        // "<spec>#<id>" tokens on the tag line
        let name: String
        let line: Int             // the tag's line, from 1
        let function: String?
        let needs: Set<String>
        let isDisabled: Bool
        let comment: String?
    }

    static func isIdentifierChar(_ c: Character) -> Bool { c == "_" || c.isLetter || c.isNumber }

    /// The `@Test` string starting right after its opening quote, with each backslash and the character after it read as
    /// that character, up to the closing quote.
    static func readString(_ text: Substring) -> String {
        var out = ""
        var escaped = false
        for c in text {
            if escaped { out.append(c); escaped = false }
            else if c == "\\" { escaped = true }
            else if c == "\"" { return out }
            else { out.append(c) }
        }
        return out
    }

    static func scan(_ text: String) -> [Found] {
        let lines = text.components(separatedBy: "\n")
        var found: [Found] = []
        for i in lines.indices {
            guard let tagRange = lines[i].range(of: Tag.clause) else { continue }
            let refs = lines[i][tagRange.upperBound...]
                .split(whereSeparator: { $0 == " " || $0 == "," || $0 == "\t" })
                .map(String.init).filter { $0.contains("#") }
            let window: [Int] = i + 1 < lines.count ? Array((i + 1)...min(i + 8, lines.count - 1)) : []
            guard let testIndex = window.first(where: { lines[$0].contains(Tag.test) }) else { continue }
            let testLine = lines[testIndex]
            let testRange = testLine.range(of: Tag.test)!
            let name = readString(testLine[testRange.upperBound...])
            // The function: the first `func ` in the 8 lines after the tag. Disabled: `.disabled(` after the `@Test`
            // and before that `func `.
            var function: String?
            var scanned = ""
            if let f = window.first(where: { lines[$0].contains("func ") }) {
                let r = lines[f].range(of: "func ")!
                // Letters, digits and `_` only: a backtick-quoted name gives no function.
                let read = String(lines[f][r.upperBound...].prefix(while: isIdentifierChar))
                function = read.isEmpty ? nil : read
                if f == testIndex {
                    if r.lowerBound >= testRange.lowerBound { scanned = String(testLine[testRange.lowerBound..<r.lowerBound]) }
                } else if f > testIndex {
                    scanned = String(testLine[testRange.lowerBound...])
                    for k in (testIndex + 1)..<f { scanned += "\n" + lines[k] }
                    scanned += "\n" + lines[f][..<r.lowerBound]
                }
            } else {
                scanned = String(testLine[testRange.lowerBound...])
                for k in window where k > testIndex { scanned += "\n" + lines[k] }
            }
            let disabled = scanned.contains(".disabled(")
            // The needs: a `clear-needs:` line in the 3 lines after the tag.
            var needs = Set<String>()
            for k in (i + 1)...(i + 3) where k < lines.count {
                if let r = lines[k].range(of: Tag.needs) {
                    needs = Set(lines[k][r.upperBound...].split(separator: ",")
                        .map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty })
                    break
                }
            }
            // The comment: `//` lines ending just above the tag, leaving out tags and MARK lines.
            var block: [String] = []
            var k = i - 1
            while k >= 0, lines[k].trimmingCharacters(in: .whitespaces).hasPrefix("//") {
                block.insert(lines[k].trimmingCharacters(in: .whitespaces), at: 0)
                k -= 1
            }
            let texts: [String] = block.compactMap { raw in
                var body = Substring(raw)
                body = body.hasPrefix("///") ? body.dropFirst(3) : body.dropFirst(2)
                if body.hasPrefix(" ") { body = body.dropFirst() }
                let t = String(body)
                if t.hasPrefix("clear-") || t.hasPrefix("MARK:") { return nil }
                return t
            }
            found.append(Found(refs: refs, name: name, line: i + 1, function: function, needs: needs,
                               isDisabled: disabled, comment: texts.first))
        }
        return found
    }
}
