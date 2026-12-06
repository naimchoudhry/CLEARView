import Foundation

/// The first sentences of what CLEAR's folders are for, copied from viewer-window#14.5, and which folder gets which
/// (the kind 5.9 chooses, through `FolderSymbolOracle`).
nonisolated enum FolderPurposeOracle {
    static let clear = "This project is built under CLEAR: each feature is a spec of numbered clauses, every change to a clause is recorded in a delta, and independent auditors check the code against the clauses."
    static let roles = "One file for each role in the process, such as the drafter, who writes the clauses, the builder, who writes the code, and the auditors, who write the evidence and review each change."
    static let clearDeltas = "The changes to the process itself, one file each: to its rules, its roles and its tools."
    static let docs = "Documentation for people."
    static let specs = "The specs, one folder for each feature."
    static let policies = "Policies: specs that every unit keeps, such as what a rendered page may never do."
    static let spec = "A spec: one feature's numbered clauses in `requirements.md`, the source of truth for what its code does, with every change to them in `deltas` and the auditors' reviews of those changes in `findings`."
    static let deltas = "Every change to this spec's clauses, one file per change: why it was made, which clauses it adds, supersedes or retires, and the questions it leaves for the owner."
    static let findings = "The backward auditor's reviews of changes to this spec, one file per review, never edited afterwards."
    static let notes = "Notes kept while the work was done, such as briefs and reports."

    static let all = [clear, roles, clearDeltas, docs, specs, policies, spec, deltas, findings, notes]

    /// The sentence the paragraph for `path` starts with, or nil for a folder that has none.
    static func sentence(_ path: String, listsRules: Bool) -> String? {
        switch FolderSymbolOracle.symbol(path, listsRules: listsRules) {
        case "checkmark.seal": clear
        case "person.2": roles
        case "book.closed": docs
        case "square.stack.3d.up": specs
        case "shield": policies
        case "list.bullet.clipboard": spec
        case "triangle": path == "clear/deltas" ? clearDeltas : deltas
        case "text.magnifyingglass": findings
        case "note.text": notes
        default: nil
        }
    }
}
