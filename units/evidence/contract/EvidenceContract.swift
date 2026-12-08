// clear-contract: evidence
import Foundation

// What CLEARView reads about a CLEAR project's audit evidence (evidence): each spec's clauses and the audit tests
// tagged with them, the newest report and Gate 2 approval on `clear-records`, and the evidence fingerprint.

/// A CLEAR project's evidence index (evidence, Requirements 1–3).
nonisolated public struct EvidenceIndex: Hashable, Sendable {
    /// Every spec, in name order (evidence#1.1).
    public let specs: [EvidenceSpec]
    /// Whether the records on `clear-records` were read (evidence#2.1, #2.2).
    public let records: EvidenceRecords

    public init(specs: [EvidenceSpec], records: EvidenceRecords) {
        self.specs = specs
        self.records = records
    }
}

/// Whether the records on the `clear-records` branch were read (evidence#2.1, #2.2).
nonisolated public enum EvidenceRecords: Hashable, Sendable {
    case read
    /// The opened folder holds no `.git`.
    case noRepository
    /// The repository has no `clear-records` branch.
    case noRecordsBranch
    /// The branch's files couldn't be read, for the reason given.
    case unreadable(String)
}

/// One spec (evidence#1.1).
nonisolated public struct EvidenceSpec: Hashable, Sendable, Identifiable {
    public var id: String { name }
    /// The spec's folder's name, such as `viewer-window`.
    public let name: String
    /// Its `requirements.md`, such as `specs/viewer-window/requirements.md`.
    public let requirementsPath: String
    public let tier: Int
    public let units: [String]
    /// Its live clauses, in the order its `requirements.md` gives them.
    public let clauses: [EvidenceClause]
    /// Its newest report on the branch, or nil (evidence#2.3).
    public let report: EvidenceReport?
    /// The evidence fingerprint of the files as they are (evidence#3.1).
    public let evidenceFingerprint: String
    /// Its newest Gate 2 approval, and whether it is current (evidence#2.4, #3.2).
    public let gate2: EvidenceGate2

    public init(name: String, requirementsPath: String, tier: Int, units: [String], clauses: [EvidenceClause],
                report: EvidenceReport?, evidenceFingerprint: String, gate2: EvidenceGate2) {
        self.name = name
        self.requirementsPath = requirementsPath
        self.tier = tier
        self.units = units
        self.clauses = clauses
        self.report = report
        self.evidenceFingerprint = evidenceFingerprint
        self.gate2 = gate2
    }
}

/// A live clause (evidence#1.1), with its tests (evidence#1.2) and its result in the spec's report (evidence#2.3).
nonisolated public struct EvidenceClause: Hashable, Sendable, Identifiable {
    /// Its ID, such as "5.14".
    public let id: String
    /// The text after the ID, with the lines that wrap it, up to its first sub-item, joined by single spaces.
    public let statement: String
    /// The audit tests tagged with it, in the order of their files' paths, then of their lines.
    public let tests: [EvidenceTest]
    /// Its result in the spec's report, or nil when the spec has no report or the report doesn't list it.
    public let result: EvidenceResult?

    public init(id: String, statement: String, tests: [EvidenceTest], result: EvidenceResult?) {
        self.id = id
        self.statement = statement
        self.tests = tests
        self.result = result
    }
}

/// An audit test (evidence#1.2, #1.3).
nonisolated public struct EvidenceTest: Hashable, Sendable, Identifiable {
    /// Its file and its tag's line, which together name it in the project.
    public var id: String { "\(file):\(line)" }
    /// The `@Test` string, with its backslash escapes read.
    public let name: String
    /// Its file, such as `units/viewer-window/tests/audit/viewer-window/ListKeyboardTests.swift`.
    public let file: String
    /// Its `clear-clause:` tag's line, counted from 1.
    public let line: Int
    /// The name after the first `func ` in the 8 lines after its tag, or nil.
    public let function: String?
    /// The names on its `clear-needs:` line, such as "app".
    public let needs: Set<String>
    public let isDisabled: Bool
    /// The first line of the comment just above its tag, or nil.
    public let comment: String?

    public init(name: String, file: String, line: Int, function: String?, needs: Set<String>, isDisabled: Bool,
                comment: String?) {
        self.name = name
        self.file = file
        self.line = line
        self.function = function
        self.needs = needs
        self.isDisabled = isDisabled
        self.comment = comment
    }
}

/// A spec's newest report on the branch (evidence#2.3).
nonisolated public struct EvidenceReport: Hashable, Sendable {
    /// Its `verdict`, as written, such as "PASS".
    public let verdict: String
    /// Its `written_at`, as written, such as "2026-12-08T11:17:38Z".
    public let writtenAt: String

    public init(verdict: String, writtenAt: String) {
        self.verdict = verdict
        self.writtenAt = writtenAt
    }
}

/// A clause's result in a report (evidence#2.3).
nonisolated public struct EvidenceResult: Hashable, Sendable {
    public let outcome: EvidenceOutcome
    /// The report's `notes` for the clause, such as "checked by hand by Sam on 2026-12-08 (needs app)".
    public let notes: String

    public init(outcome: EvidenceOutcome, notes: String) {
        self.outcome = outcome
        self.notes = notes
    }
}

/// A clause's `result` in a report (evidence#2.3).
nonisolated public enum EvidenceOutcome: Hashable, Sendable {
    case pass
    case fail
    case notRun
    case backlog
    /// Any other result, as written.
    case other(String)
}

/// A Gate 2 approval on the branch (evidence#2.4).
nonisolated public struct EvidenceApproval: Hashable, Sendable {
    /// The ticket it approves, such as "CV-10".
    public let ticket: String
    /// Who gave it, as the record names them.
    public let by: String
    /// When, as written, such as "2026-12-08T11:02:25Z".
    public let at: String
    /// The evidence fingerprint it records.
    public let evidenceFingerprint: String

    public init(ticket: String, by: String, at: String, evidenceFingerprint: String) {
        self.ticket = ticket
        self.by = by
        self.at = at
        self.evidenceFingerprint = evidenceFingerprint
    }
}

/// A spec's Gate 2 approval, and whether it still matches the evidence (evidence#2.4, #3.2).
nonisolated public enum EvidenceGate2: Hashable, Sendable {
    /// A Tier 3 spec, for which Gate 2 doesn't apply.
    case notApplicable
    /// No Gate 2 approval on the branch, or no records read.
    case none
    /// The newest approval records the spec's evidence fingerprint.
    case current(EvidenceApproval)
    /// The evidence has changed since the newest approval.
    case lapsed(EvidenceApproval)
}

/// An evidence file: its text, and the oracle and fixture files it uses (evidence#4.1).
nonisolated public struct EvidenceFile: Hashable, Sendable {
    /// Such as `units/viewer-window/tests/audit/viewer-window/ListKeyboardTests.swift`.
    public let path: String
    public let text: String
    /// The files in its `oracles` and `fixtures` folders that declare a name its text uses, in path order.
    public let uses: [String]

    public init(path: String, text: String, uses: [String]) {
        self.path = path
        self.text = text
        self.uses = uses
    }
}

/// Why the evidence couldn't be read (evidence#1.1, #4.1).
nonisolated public enum EvidenceError: Error, Hashable, Sendable {
    /// The folder holds no `clear/rules.md`.
    case notACLEARProject
    /// The path isn't under a `units/<unit>/tests/audit/` folder.
    case notAnEvidenceFile
    /// A file couldn't be read, for the reason given.
    case unreadable(String)
}

/// Reads a CLEAR project's evidence, only reading files: it runs no program and writes nothing (evidence#5.1).
nonisolated public protocol EvidenceReading: Sendable {
    /// The evidence index of the CLEAR project at `folder` (evidence, Requirements 1–3).
    func index(of folder: URL) async throws(EvidenceError) -> EvidenceIndex
    /// The evidence file at `relativePath` in `folder` (evidence#4.1).
    func file(_ relativePath: String, in folder: URL) async throws(EvidenceError) -> EvidenceFile
}

/// The entry point the evidence and `app/` call: `public enum EvidenceUnit: EvidenceEntryPoint` in `src/`.
public protocol EvidenceEntryPoint {
    /// The reader of evidence files and of the `clear-records` branch (evidence, Requirements 1–5).
    static func makeReader() -> any EvidenceReading
}
