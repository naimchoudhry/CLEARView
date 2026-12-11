// clear-implements: evidence#2.1
// clear-implements: evidence#2.2
// clear-implements: evidence#2.3
// clear-implements: evidence#2.4
// clear-implements: evidence#2.5
import EvidenceContract
import Foundation

/// A spec's newest report: its verdict and time, and the result it gives each clause it lists (evidence#2.3).
nonisolated struct SpecReport {
    let report: EvidenceReport
    let results: [String: EvidenceResult]
}

/// What the `clear-records` branch holds for each spec: its newest report and its newest Gate 2 approval
/// (evidence#2.1, #2.3, #2.4).
nonisolated struct Records {
    var state: EvidenceRecords
    var reports: [String: SpecReport] = [:]
    var approvals: [String: EvidenceApproval] = [:]

    /// The records of the specs named, from the branch of the repository whose `.git` is in `folder`.
    static func read(folder: URL, specs: [String]) -> Records {
        do {
            guard let repository = try GitRepository.open(in: folder) else { return Records(state: .noRepository) }
            guard let commit = try repository.reference("refs/heads/clear-records") else {
                return Records(state: .noRecordsBranch)
            }
            let root = try repository.entries(ofTree: repository.tree(ofCommit: commit))
            var records = Records(state: .read)
            for spec in specs {
                guard let folder = root.first(where: { $0.name == spec && $0.isTree }) else { continue }
                let entries = try repository.entries(ofTree: folder.id)
                if let reports = entries.first(where: { $0.name == "reports" && $0.isTree }) {
                    records.reports[spec] = try newestReport(in: reports.id, repository)
                }
                if let approvals = entries.first(where: { $0.name == "approvals" && $0.isTree }) {
                    records.approvals[spec] = try newestGate2(in: approvals.id, repository)
                }
            }
            return records
        } catch let error as GitReadError {
            return Records(state: .unreadable(error.reason))
        } catch {
            return Records(state: .unreadable(error.localizedDescription))
        }
    }

    /// Of the JSON files in `reports/`, the one with the latest `written_at`; the first in name order of any that tie.
    private static func newestReport(in tree: ObjectID, _ repository: GitRepository) throws -> SpecReport? {
        var newest: (writtenAt: String, json: [String: Any])?
        for file in try jsonFiles(in: tree, repository) {
            guard let json = try json(file, repository) else { continue }
            let writtenAt = json["written_at"] as? String ?? ""
            if newest.map({ Paths.byBytes($0.writtenAt, writtenAt) }) ?? true {
                newest = (writtenAt, json)
            }
        }
        guard let newest else { return nil }
        var results: [String: EvidenceResult] = [:]
        for clause in newest.json["clauses"] as? [[String: Any]] ?? [] {
            guard let id = clause["id"] as? String, results[id] == nil,
                  let result = clause["result"] as? String else { continue }
            results[id] = EvidenceResult(outcome: outcome(result), notes: clause["notes"] as? String ?? "",
                                         productCheck: productCheck(clause["product_check"]))
        }
        return SpecReport(report: EvidenceReport(verdict: newest.json["verdict"] as? String ?? "",
                                                 writtenAt: newest.writtenAt),
                          results: results)
    }

    /// Of the files `approvals/<ticket>/gate2-evidence-<time>.json`, the one with the latest `at`; the first, in the
    /// order of tickets and then names, of any that tie.
    private static func newestGate2(in tree: ObjectID, _ repository: GitRepository) throws -> EvidenceApproval? {
        var newest: EvidenceApproval?
        let tickets = try repository.entries(ofTree: tree).filter(\.isTree).sorted { Paths.byBytes($0.name, $1.name) }
        for ticket in tickets {
            for file in try jsonFiles(in: ticket.id, repository) where file.name.hasPrefix("gate2-evidence-") {
                guard let json = try json(file, repository) else { continue }
                let approval = EvidenceApproval(ticket: json["ticket"] as? String ?? ticket.name,
                                                by: json["by"] as? String ?? "", at: json["at"] as? String ?? "",
                                                evidenceFingerprint: json["evidence"] as? String ?? "")
                if newest.map({ Paths.byBytes($0.at, approval.at) }) ?? true {
                    newest = approval
                }
            }
        }
        return newest
    }

    private static func jsonFiles(in tree: ObjectID, _ repository: GitRepository) throws -> [GitTreeEntry] {
        try repository.entries(ofTree: tree)
            .filter { $0.isFile && $0.name.hasSuffix(".json") }
            .sorted { Paths.byBytes($0.name, $1.name) }
    }

    /// A file's JSON object, or nil when it holds none.
    private static func json(_ file: GitTreeEntry, _ repository: GitRepository) throws -> [String: Any]? {
        let data = try repository.object(file.id).data
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    }

    /// How a clause's check on the built product stands, from its row's `product_check` object, or nil without one
    /// (evidence#2.5).
    private static func productCheck(_ value: Any?) -> EvidenceProductCheck? {
        guard let object = value as? [String: Any] else { return nil }
        func checker(_ name: String) -> EvidenceChecker? {
            switch object[name] as? String {
            case nil: nil
            case "person": .person
            case "auditor": .auditor
            case let word?: .other(word)
            }
        }
        return EvidenceProductCheck(checkedBy: checker("by"), waitsFor: checker("waits"),
                                    observation: object["observation"] as? String)
    }

    private static func outcome(_ result: String) -> EvidenceOutcome {
        switch result {
        case "PASS": .pass
        case "FAIL": .fail
        case "NOT RUN": .notRun
        case "BACKLOG": .backlog
        default: .other(result)
        }
    }
}
