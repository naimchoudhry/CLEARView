import Foundation

/// Small deterministic generator for property tests.
nonisolated struct SplitMix64: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// The seed of a property test: `CLEAR_SEED` when set, otherwise a fresh random one. Print it in failure messages.
nonisolated enum AuditSeed {
    static func make() -> UInt64 {
        if let text = ProcessInfo.processInfo.environment["CLEAR_SEED"], let value = UInt64(text) { return value }
        return UInt64.random(in: 0...UInt64.max)
    }
}
