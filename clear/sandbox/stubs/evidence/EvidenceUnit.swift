// Stub for the auditor's sandbox: satisfies the contract so the evidence compiles. Not the implementation.
import Foundation
import EvidenceContract

public enum EvidenceUnit: EvidenceEntryPoint {
    public static func makeReader() -> any EvidenceReading { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeClearRunner(defaults: UserDefaults) -> any EvidenceClearRunning { fatalError("stub: the auditor's sandbox has no implementation") }
}
