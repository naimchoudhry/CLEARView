import Foundation
import EvidenceContract

/// Records for the requirement 2 tests.
enum Big {
    static let ids = (1...24).map { "1.\($0)" }

    /// A report of about 4 KB, with every clause PASS but `failing`, so two of them differ in one value.
    static func report(spec: String, failing: String?, writtenAt: String) -> String {
        Records.report(spec: spec, writtenAt: writtenAt, rows: ids.map {
            Records.Row(id: $0, result: $0 == failing ? "FAIL" : "PASS",
                        notes: "Checked clause \($0) by running the audit tests on 2026-12-08 against build 27B52; nothing unexpected.")
        })
    }

    static let records: [String: String] = [
        "a/reports/r0.json": report(spec: "a", failing: "1.7", writtenAt: "2026-12-08T09:00:00Z"),
        "a/reports/r1.json": report(spec: "a", failing: nil, writtenAt: "2026-12-08T10:00:00Z"),
        "b/reports/r1.json": report(spec: "b", failing: "1.9", writtenAt: "2026-12-08T10:00:00Z"),
    ]

    /// A project with specs a and b (clauses 1.1 to 1.24), a git repository and `records` on `clear-records`.
    static func project(records: [String: String] = Big.records, sha256: Bool = false) throws -> Project {
        let p = Project()
        for name in ["a", "b"] { p.spec(name, body: ids.map { "- [\($0)] THE \(name.uppercased()) SHALL \($0)." }) }
        try p.initGit(sha256: sha256)
        try p.commitRecords(records)
        return p
    }
}

/// A flat, comparable account of what an index says about specs a and b's reports.
nonisolated struct EvidenceIndexView {
    let lines: [String]

    init(_ index: EvidenceIndex) {
        var out: [String] = []
        for name in ["a", "b"] {
            guard let spec = index.specs.first(where: { $0.name == name }) else { out.append("\(name): missing"); continue }
            out.append("\(name): \(spec.report.map { "\($0.verdict) \($0.writtenAt)" } ?? "no report")")
            for clause in spec.clauses {
                out.append("\(name)#\(clause.id): \(clause.result.map { "\($0.outcome) \($0.notes)" } ?? "none")")
            }
        }
        self.lines = out
    }
}
