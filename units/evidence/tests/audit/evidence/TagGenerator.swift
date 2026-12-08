import Foundation

/// Random Swift test files for the tag properties (evidence#1.2, #1.3).
nonisolated enum TagGenerator {
    static let names = ["checks one thing", "the \"quoted\" part", "back\\slash", "plain: x", "ünï codé", "ends with a slash \\", "tab and \\n text"]

    static func escaped(_ name: String) -> String {
        name.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
    }

    /// A Swift file of tagged tests citing `pool` references.
    static func file(_ rng: inout SplitMix64, pool: [String], counter: inout Int) -> String {
        var lines = ["import Testing", ""]
        for _ in 0..<rng.int(0...4) {
            counter += 1
            if rng.chance(12) {
                // A tag with no @Test in the 8 lines after it.
                lines.append("// \(Tag.clause) \(rng.pick(pool))")
                for _ in 0..<8 { lines.append("// filler") }
                lines.append("")
                continue
            }
            switch rng.int(0...4) {
            case 1: lines.append("/// Does thing \(counter).")
            case 2: lines += ["/// Does thing \(counter).", "/// Then more."]
            case 3: lines.append("// MARK: section \(counter)")
            case 4: lines += ["/// Detached \(counter).", ""]
            default: break
            }
            let refs = (0..<rng.int(1...3)).map { _ in rng.pick(pool) }
            lines.append("// \(Tag.clause) \(refs.joined(separator: rng.chance(50) ? ", " : " "))")
            if rng.chance(40) {
                if rng.chance(40) { lines.append("// a note") }
                let needs = ["app", "display", "network"].filter { _ in rng.chance(50) }
                lines.append("// \(Tag.needs) \(needs.isEmpty ? "app" : needs.joined(separator: ", "))")
            }
            let name = escaped(rng.pick(names))
            switch rng.int(0...2) {
            case 1: lines.append("\(Tag.test)\(name)\", .disabled(\"NOT RUN: needs app\"))")
            case 2: lines += ["\(Tag.test)\(name)\",", "      .disabled(\"NOT RUN: x\"))"]
            default: lines.append("\(Tag.test)\(name)\")")
            }
            lines.append("func case\(counter)() {}")
            lines.append(String(repeating: "\n", count: rng.int(0...1)))
        }
        return lines.joined(separator: "\n") + "\n"
    }
}
