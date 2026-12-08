import Foundation

/// A small deterministic generator. The seed comes from `CLEAR_SEED`, or is fresh.
nonisolated struct SplitMix64: RandomNumberGenerator {
    private var state: UInt64
    let seed: UInt64

    init(seed: UInt64) {
        self.seed = seed
        self.state = seed
    }

    /// Seeded from the environment variable `CLEAR_SEED`, else a fresh random seed. `offset` separates the
    /// generators of different tests that share one seed.
    static func fromEnvironment(offset: UInt64 = 0) -> SplitMix64 {
        if let text = ProcessInfo.processInfo.environment["CLEAR_SEED"], let value = UInt64(text) {
            return SplitMix64(seed: value &+ offset)
        }
        return SplitMix64(seed: UInt64.random(in: UInt64.min...UInt64.max))
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

nonisolated extension SplitMix64 {
    /// A value in `range`.
    mutating func int(_ range: ClosedRange<Int>) -> Int { Int.random(in: range, using: &self) }
    /// True with probability `percent` / 100.
    mutating func chance(_ percent: Int) -> Bool { int(1...100) <= percent }
    mutating func pick<T>(_ items: [T]) -> T { items[int(0...(items.count - 1))] }
    mutating func bytes(_ count: Int) -> [UInt8] { (0..<count).map { _ in UInt8(truncatingIfNeeded: next()) } }
}
