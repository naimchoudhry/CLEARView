import Foundation

/// The JSON records `clear/bin/clear report` and `approve` write to `clear-records`, as the spec describes them.
nonisolated enum Records {
    struct Row { let id: String; let result: String; let notes: String }

    static func json(_ object: [String: Any]) -> String {
        let data = try! JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes, .prettyPrinted])
        return String(decoding: data, as: UTF8.self) + "\n"
    }

    static func report(spec: String, verdict: String = "PASS", writtenAt: String, rows: [Row]) -> String {
        json([
            "spec": spec, "verdict": verdict, "written_at": writtenAt,
            "environment": ["swift": "6.4.2", "xcode": "27.2"],
            "clauses": rows.map { ["id": $0.id, "result": $0.result, "notes": $0.notes] },
        ])
    }

    /// A report whose rows are written as given, so that a row can hold `product_check` (evidence#2.5) or any other field.
    static func report(spec: String, verdict: String = "PASS", writtenAt: String, rawRows: [[String: Any]]) -> String {
        json([
            "spec": spec, "verdict": verdict, "written_at": writtenAt,
            "environment": ["swift": "6.4.2", "xcode": "27.2"],
            "clauses": rawRows,
        ])
    }

    static func approval(spec: String, ticket: String, by: String = "@someone", at: String, evidence: String) -> String {
        json(["gate": "gate2-evidence", "spec": spec, "ticket": ticket, "by": by, "at": at, "evidence": evidence])
    }

    /// `2026-12-02T10:00:00Z` as the file-name time `2026-12-02T100000Z`.
    static func fileTime(_ at: String) -> String { at.replacingOccurrences(of: ":", with: "") }

    static func approvalPath(spec: String, ticket: String, at: String, gate: String = "gate2-evidence") -> String {
        "\(spec)/approvals/\(ticket)/\(gate)-\(fileTime(at)).json"
    }

    /// A time such as `2026-12-08T10:00:00Z`, `minutes` after the start of 2026-12-01.
    static func time(minutes: Int) -> String {
        let day = 1 + minutes / 1440
        let rest = minutes % 1440
        return String(format: "2026-12-%02dT%02d:%02d:00Z", day, rest / 60, rest % 60)
    }
}
