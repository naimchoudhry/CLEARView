import Foundation

/// The folder symbols, written from viewer-window#5.9's words alone.
nonisolated enum FolderSymbolOracle {
    static let plain = "folder"

    static func symbol(_ path: String, listsRules: Bool) -> String {
        guard listsRules else { return plain }
        // By its path.
        let parts = path.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        switch path {
        case "clear": return "checkmark.seal"
        case "clear/roles": return "person.2"
        case "docs": return "book.closed"
        case "specs": return "square.stack.3d.up"
        case "specs/policies": return "shield"
        default: break
        }
        if parts.count == 2, parts[0] == "specs" { return "list.bullet.clipboard" }
        if parts.count == 3, parts[0] == "specs", parts[1] == "policies" { return "list.bullet.clipboard" }
        // Else by its name.
        let name = parts.last ?? ""
        if name == "deltas" { return "triangle" }
        if name == "findings" { return "text.magnifyingglass" }
        if name.lowercased().hasSuffix("notes") { return "note.text" }
        return plain
    }

    static let everySymbol: Set<String> = ["folder", "checkmark.seal", "person.2", "book.closed", "square.stack.3d.up", "shield",
                                           "list.bullet.clipboard", "triangle", "text.magnifyingglass", "note.text"]
}
