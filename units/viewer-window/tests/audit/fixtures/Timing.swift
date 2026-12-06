import Foundation
import Testing

/// The reference every timing test reads first (clear/roles/auditor-evidence.md): a sleep of known length, measured
/// with the clock the test then uses. If it reads wrong, the instrument is at fault, not the clause. Returns whether
/// the test may go on.
@MainActor
func timerReadsRight(clause: String, sourceLocation: SourceLocation = #_sourceLocation) async -> Bool {
    let clock = ContinuousClock()
    let started = clock.now
    try? await Task.sleep(for: .milliseconds(500))
    let seconds = secondsSince(started, clock)
    let ok = seconds >= 0.45 && seconds <= 1.5
    if !ok {
        Issue.record("instrument fault (clause \(clause)): a known 0.5 s sleep measured \(seconds) s, so the clock can't be trusted",
                     sourceLocation: sourceLocation)
    }
    return ok
}

func secondsSince(_ start: ContinuousClock.Instant, _ clock: ContinuousClock) -> Double {
    let d = start.duration(to: clock.now)
    return Double(d.components.seconds) + Double(d.components.attoseconds) / 1e18
}

/// Sleeps until `seconds` after `start`.
@MainActor
func sleep(until seconds: Double, since start: ContinuousClock.Instant, _ clock: ContinuousClock) async {
    let remaining = seconds - secondsSince(start, clock)
    if remaining > 0 { try? await Task.sleep(for: .milliseconds(Int(remaining * 1000))) }
}
