import Foundation

/// Small deterministic generator for property tests (SplitMix64).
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

    mutating func int(_ range: ClosedRange<Int>) -> Int {
        Int(truncatingIfNeeded: next() % UInt64(range.upperBound - range.lowerBound + 1)) + range.lowerBound
    }

    mutating func chance(_ percent: Int) -> Bool { int(0...99) < percent }

    mutating func pick<T>(_ items: [T]) -> T { items[int(0...(items.count - 1))] }
}

/// The seed of a property test: `CLEAR_SEED` when set, else fresh. Print it in every failure message.
enum AuditSeed {
    static func current() -> UInt64 {
        if let text = ProcessInfo.processInfo.environment["CLEAR_SEED"], let value = UInt64(text) { return value }
        return UInt64.random(in: UInt64.min ... UInt64.max)
    }
}
