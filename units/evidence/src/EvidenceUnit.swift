// clear-implements: evidence#5.1
import Foundation
import EvidenceContract

/// The evidence unit: reads a CLEAR project's evidence index and its evidence files, and runs its own `clear`. The
/// makers only hand out the reader and the runner; the clauses they implement are tagged in their own files.
public enum EvidenceUnit: EvidenceEntryPoint {
    public static func makeReader() -> any EvidenceReading {
        EvidenceReader()
    }

    public static func makeClearRunner(defaults: UserDefaults) -> any EvidenceClearRunning {
        ClearRunner(defaults: defaults)
    }
}
