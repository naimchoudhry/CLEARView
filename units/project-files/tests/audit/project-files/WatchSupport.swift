import Foundation
import Testing
import ProjectFilesContract
import ProjectFiles

// Helpers for the clause 6 evidence (project-files, Requirement 6). Only this spec needs them.

/// What a watching task has seen, with timestamps (seconds since the log was made), so failures can say what happened.
nonisolated final class WatchLog: @unchecked Sendable {
    private let lock = NSLock()
    private let clock = ContinuousClock()
    private let start: ContinuousClock.Instant
    private var reportTimes: [Double] = []
    private var lines: [String] = []
    private var returned = false
    private var endTime: Double?

    init() { start = clock.now }

    func now() -> Double {
        let d = start.duration(to: clock.now)
        return Double(d.components.seconds) + Double(d.components.attoseconds) / 1e18
    }

    private func add(_ text: String) { lines.append(String(format: "%7.3fs %@", now(), text)) }

    func note(_ text: String) { lock.lock(); add(text); lock.unlock() }
    func markReturned() { lock.lock(); returned = true; add("changes(of:) returned"); lock.unlock() }
    func markReport() { lock.lock(); reportTimes.append(now()); add("report #\(reportTimes.count)"); lock.unlock() }
    func markEnded() { lock.lock(); endTime = now(); add("sequence ended"); lock.unlock() }

    var reports: Int { lock.lock(); defer { lock.unlock() }; return reportTimes.count }
    var times: [Double] { lock.lock(); defer { lock.unlock() }; return reportTimes }
    var didReturn: Bool { lock.lock(); defer { lock.unlock() }; return returned }
    var ended: Bool { lock.lock(); defer { lock.unlock() }; return endTime != nil }
    var timeline: String { lock.lock(); defer { lock.unlock() }; return lines.isEmpty ? "(nothing happened)" : lines.joined(separator: "; ") }
}

/// Polls `condition` every 20 ms until it holds or `seconds` pass. Returns whether it held. Never waits longer.
func poll(for seconds: Double, until condition: () -> Bool) async -> Bool {
    let clock = ContinuousClock()
    let deadline = clock.now.advanced(by: .milliseconds(Int(seconds * 1000)))
    while clock.now < deadline {
        if condition() { return true }
        try? await Task.sleep(for: .milliseconds(20))
    }
    return condition()
}

/// Waits `seconds`, in steps (so a cancelled test stops early), and returns.
func pause(_ seconds: Double) async {
    _ = await poll(for: seconds) { false }
}

/// A watching task: iterates `changes(of: url)` in a task of its own and records what arrives.
struct Watch {
    let url: URL
    let log: WatchLog
    let task: Task<Void, Never>

    func cancel() { task.cancel() }

    /// Starts watching and waits (up to 2 s) until `changes(of:)` has returned, which is when the contract starts
    /// to promise every change. Then lets watching settle for `settle` seconds (0 for none).
    static func start(_ url: URL, log: WatchLog = WatchLog(), settle: Double = 0.7) async -> Watch? {
        let watcher = ProjectFilesUnit.makeWatcher()
        let task = Task.detached {
            let stream = watcher.changes(of: url)
            log.markReturned()
            for await _ in stream { log.markReport() }
            log.markEnded()
        }
        let watch = Watch(url: url, log: log, task: task)
        guard await poll(for: 2, until: { log.didReturn }) else { task.cancel(); return nil }
        if settle > 0 { await pause(settle) }
        return watch
    }

    /// Waits until the reports stop coming (a quiet `quiet` seconds, at most `limit`), so the next step starts clean.
    func settle(quiet: Double = 0.7, limit: Double = 4) async {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .milliseconds(Int(limit * 1000)))
        var seen = log.reports
        var since = clock.now
        while clock.now < deadline {
            try? await Task.sleep(for: .milliseconds(20))
            if log.reports != seen { seen = log.reports; since = clock.now }
            if since.duration(to: clock.now) >= .milliseconds(Int(quiet * 1000)) { return }
        }
    }

    /// Settles, makes the change, and waits up to `within` seconds for a report. Returns the delay, or nil if none came.
    @discardableResult
    func change(_ label: String, within: Double = 2, _ action: () throws -> Void) async throws -> Double? {
        await settle()
        let before = log.reports
        let begun = log.now()
        log.note("change: \(label)")
        try action()
        guard await poll(for: within, until: { log.reports > before }) else { return nil }
        return log.times[before] - begun
    }

    /// `change`, with the clause 6.1 check: a report within 2 seconds.
    func expectReport(_ label: String, clause: String = "6.1", sourceLocation: SourceLocation = #_sourceLocation,
                      _ action: () throws -> Void) async throws {
        let delay = try await change(label, action)
        #expect(delay != nil, "clause \(clause): expected a report within 2 s of \(label), got none; timeline: \(log.timeline)", sourceLocation: sourceLocation)
    }
}

nonisolated func overwrite(_ url: URL, _ text: String) throws { try Data(text.utf8).write(to: url) }

nonisolated func append(_ url: URL, _ text: String) throws {
    let handle = try FileHandle(forWritingTo: url)
    defer { try? handle.close() }
    try handle.seekToEnd()
    try handle.write(contentsOf: Data(text.utf8))
}
