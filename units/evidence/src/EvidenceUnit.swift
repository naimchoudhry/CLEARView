// clear-implements: evidence#5.1
import Foundation
import EvidenceContract

/// The evidence unit: reads a CLEAR project's evidence index and its evidence files. The maker only hands out the
/// reader; the clauses it implements are tagged in their own files.
public enum EvidenceUnit: EvidenceEntryPoint {
    public static func makeReader() -> any EvidenceReading {
        EvidenceReader()
    }
}
