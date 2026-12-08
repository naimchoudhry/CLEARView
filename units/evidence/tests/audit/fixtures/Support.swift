import Foundation
import Testing
import EvidenceContract
import Evidence

func makeReader() -> any EvidenceReading { EvidenceUnit.makeReader() }

func indexOf(_ project: Project) async throws -> EvidenceIndex {
    try await makeReader().index(of: project.root)
}

extension EvidenceIndex {
    func spec(_ name: String) -> EvidenceSpec? { specs.first { $0.name == name } }
}

extension EvidenceSpec {
    func clause(_ id: String) -> EvidenceClause? { clauses.first { $0.id == id } }
}

/// The error an operation throws, or nil if it doesn't.
func errorOf<T>(_ operation: () async throws(EvidenceError) -> T) async -> EvidenceError? {
    do { _ = try await operation(); return nil } catch { return error }
}

/// Whether `error` is `.unreadable` (with any reason).
func isUnreadable(_ error: EvidenceError?) -> Bool {
    if case .unreadable = error { return true }
    return false
}

/// The reason of `.unreadable(reason)` records, or nil.
func unreadableReason(_ records: EvidenceRecords) -> String? {
    if case .unreadable(let reason) = records { return reason }
    return nil
}

/// The seed for property tests: `CLEAR_SEED` or a fresh one.
func seededGenerator(_ offset: UInt64) -> SplitMix64 { SplitMix64.fromEnvironment(offset: offset) }
