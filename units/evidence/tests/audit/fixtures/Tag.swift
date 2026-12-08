import Foundation

/// The tag words, built from pieces so that this folder's own source never holds a tag line that
/// `clear/bin/clear` could mistake for a test's.
nonisolated enum Tag {
    static let clause = "clear-" + "clause:"
    static let needs = "clear-" + "needs:"
    static let test = "@" + "Test(\""
}

/// A Swift test block as the tag rule reads it, as lines.
nonisolated func taggedTest(clauses: [String], name: String, needs: [String]? = nil, disabled: Bool = false,
                            function: String? = "someTest", comment: [String] = []) -> [String] {
    var lines = comment
    lines.append("// \(Tag.clause) \(clauses.joined(separator: ", "))")
    if let needs { lines.append("// \(Tag.needs) \(needs.joined(separator: ", "))") }
    let escaped = name.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
    lines.append("\(Tag.test)\(escaped)\"\(disabled ? ", .disabled(\"NOT RUN\")" : ""))")
    if let function { lines.append("func \(function)() {}") }
    return lines
}
