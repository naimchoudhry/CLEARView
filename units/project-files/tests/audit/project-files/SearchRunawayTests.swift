import Foundation
import Testing
import ProjectFilesContract
import ProjectFiles

// Evidence for project-files#8.10 (a search matching one line for 5 seconds throws .tooSlow) and #8.11 (a cancelled
// search stops within a second, also in the middle of a line's match). The runaway queries are the spec's own:
// "^+?é" and "(a+)+b" (ICU never finishes them). Each test that waits for the limit takes about 5 seconds, so the
// suite is serialized (a second runaway match on another processor can't slow the timing) and keeps them few.

/// What one timed search did: its answer (nil: none within the bound), when it ended since it started, and, when it
/// was cancelled, how long after the cancellation.
nonisolated struct TimedSearch: Sendable {
    var answer: Result<[ProjectSearchFileResult], ProjectSearchError>?
    var secondsSinceStart: Double
    var secondsSinceCancel: Double?
}

private nonisolated func seconds(_ d: Duration) -> Double { Double(d.components.seconds) + Double(d.components.attoseconds) / 1e18 }

/// Searches in a task of its own and times it. With `cancelAfter`, cancels that task that many seconds after it starts.
/// Gives up (cancelling the task) after `bound` seconds.
func timedSearch(_ q: ProjectSearchQuery, _ files: [ProjectFile], cancelAfter: Double? = nil, bound: Double = 14) async -> TimedSearch {
    let clock = ContinuousClock()
    let box = Handoff<Result<[ProjectSearchFileResult], ProjectSearchError>>()
    let endedBox = Handoff<ContinuousClock.Instant>()
    let start = clock.now
    let task = Task.detached {
        box.put(await searchResult(q, files))
        endedBox.put(ContinuousClock().now)
    }
    var cancelledAt: ContinuousClock.Instant?
    if let cancelAfter {
        await waitFor(cancelAfter) { box.value != nil }
        if box.value == nil { cancelledAt = clock.now; task.cancel() }
    }
    await waitFor(bound) { box.value != nil }
    if box.value == nil { task.cancel() }
    let ended = endedBox.value ?? clock.now
    return TimedSearch(answer: box.value, secondsSinceStart: seconds(ended - start),
                       secondsSinceCancel: cancelledAt.map { seconds(ended - $0) })
}

/// Reference measured in the same run: a sleep of 0.3 s must read about 0.3 s, and a trivial regular-expression search
/// must read as quick. Returns nil when the instrument is right, else what is wrong.
func timingInstrumentFault() async throws -> String? {
    let clock = ContinuousClock()
    let before = clock.now
    try? await Task.sleep(for: .milliseconds(300))
    let slept = seconds(clock.now - before)
    if slept < 0.25 || slept > 0.8 { return "a sleep of 0.3 s read \(slept) s" }
    let sandbox = try Sandbox()
    defer { sandbox.cleanup() }
    let listed = try writeFiles(sandbox, [("a.md", "x")])
    let quick = await timedSearch(query("x", regex: true), listed, bound: 5)
    if quick.answer?.success?.count != 1 || quick.secondsSinceStart > 1 { return "a search of \"x\" for \"x\" read \(quick.secondsSinceStart) s and gave \(String(describing: quick.answer))" }
    return nil
}

let runaway = "^+?é"

@Suite("project-files#8.10-8.11: the search stops a runaway match, and a cancelled one", .serialized, .timeLimit(.minutes(1)))
struct SearchRunawayTests {

    // MARK: 8.10

    // clear-clause: project-files#8.10
    @Test("project-files#8.10: example, a.md holding x with query ^+?é throws .tooSlow after about 5 seconds")
    func example810a() async throws {
        let fault = try await timingInstrumentFault()
        try #require(fault == nil, "instrument fault: \(fault ?? "")")
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let listed = try writeFiles(sandbox, [("a.md", "x")])
        let run = await timedSearch(query(runaway, regex: true), listed)
        let answer = try #require(run.answer, "clause 8.10: expected .tooSlow after about 5 s, the search gave no answer within 14 s")
        #expect(answer.failure == .tooSlow, "clause 8.10: expected .tooSlow, got \(answer)")
        #expect(run.secondsSinceStart >= 4.5, "clause 8.10: expected the search to run about 5 s before it threw, it threw after \(run.secondsSinceStart) s")
        #expect(run.secondsSinceStart <= 8, "clause 8.10: expected .tooSlow after about 5 s (not much past), it came after \(run.secondsSinceStart) s")
    }

    // clear-clause: project-files#8.10
    @Test("project-files#8.10: example, a line of 40 a's with query (a+)+b throws .tooSlow after about 5 seconds")
    func example810b() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let listed = try writeFiles(sandbox, [("a.md", String(repeating: "a", count: 40))])
        let run = await timedSearch(query("(a+)+b", regex: true), listed)
        let answer = try #require(run.answer, "clause 8.10: expected .tooSlow after about 5 s, the search gave no answer within 14 s")
        #expect(answer.failure == .tooSlow, "clause 8.10: expected .tooSlow, got \(answer)")
        #expect(run.secondsSinceStart >= 4.5, "clause 8.10: expected the search to run about 5 s before it threw, it threw after \(run.secondsSinceStart) s")
        #expect(run.secondsSinceStart <= 8, "clause 8.10: expected .tooSlow after about 5 s (not much past), it came after \(run.secondsSinceStart) s")
    }

    // clear-clause: project-files#8.10
    @Test("project-files#8.10: example, a.md holding é then b.md holding x with query ^+?é throws .tooSlow, not a.md's match")
    func example810c() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let listed = try writeFiles(sandbox, [("a.md", "é"), ("b.md", "x")])
        // Reference: a.md alone gives its match at once, so there is a result to leave out.
        let alone = try #require(await searchBounded(query(runaway, regex: true), [listed[0]]), "instrument fault: the search of a.md alone gave no answer within 10 s")
        try #require(flattenResults(alone.success ?? []) == [Hit("a.md", 1, "é", [0..<1])], "instrument fault: expected a.md's match [0..<1] found at once, got \(alone)")
        let run = await timedSearch(query(runaway, regex: true), listed)
        let answer = try #require(run.answer, "clause 8.10: expected .tooSlow after about 5 s, the search gave no answer within 14 s")
        #expect(answer.failure == .tooSlow, "clause 8.10: expected .tooSlow, not a.md's results; got \(answer)")
    }

    // clear-clause: project-files#8.10
    @Test("project-files#8.10: example, a line of a million characters with query a\\w+ gives its 90,910 matches in well under a second")
    func example810d() async throws {
        let fault = try await timingInstrumentFault()
        try #require(fault == nil, "instrument fault: \(fault ?? "")")
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        // 90,910 repeats of "abcdefghij " are 1,000,010 characters, and each holds one match of 10 characters.
        let line = String(repeating: "abcdefghij ", count: 90_910)
        let listed = try writeFiles(sandbox, [("a.md", line)])
        let expected = (0..<90_910).map { $0 * 11..<($0 * 11 + 10) }
        let run = await timedSearch(query("a\\w+", regex: true), listed, bound: 14)
        let answer = try #require(run.answer, "clause 8.10: expected 90,910 matches in well under a second, the search gave no answer within 14 s")
        let results = try #require(answer.success, "clause 8.10: expected results, got \(answer)")
        let lines = results.flatMap(\.lines)
        #expect(lines.count == 1 && lines.first?.matches == expected,
                "clause 8.10: expected one line with 90,910 matches, got \(lines.count) lines, \(lines.first?.matches.count ?? 0) matches")
        #expect(run.secondsSinceStart < 1, "clause 8.10: expected well under a second, took \(run.secondsSinceStart) s")
    }

    // clear-clause: project-files#8.10
    @Test("project-files#8.10: example, ^+?é with Regular Expression off finds no match in x and [2..<6] in a ^+?é b, at once")
    func example810e() async throws {
        let fault = try await timingInstrumentFault()
        try #require(fault == nil, "instrument fault: \(fault ?? "")")
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let listed = try writeFiles(sandbox, [("a.md", "x"), ("b.md", "a ^+?é b")])
        let run = await timedSearch(query(runaway), listed, bound: 10)
        let answer = try #require(run.answer, "clause 8.10: expected an answer at once, the search gave none within 10 s")
        let results = try #require(answer.success, "clause 8.10: expected results, got \(answer)")
        #expect(flattenResults(results) == [Hit("b.md", 1, "a ^+?é b", [2..<6])], "clause 8.10: expected only b.md's [2..<6], got \(flattenResults(results))")
        #expect(run.secondsSinceStart < 1, "clause 8.10: expected the answer at once, it took \(run.secondsSinceStart) s")
    }

    // clear-clause: project-files#8.10
    @Test("project-files#8.10: Must not, a runaway line after matches in earlier files and lines gives .tooSlow and none of those results, not much past 5 seconds")
    func mustNotReturnEarlierResults() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        // Lines holding é match at once; the runaway is the "x" line in b.md, after matches in a.md and b.md.
        let listed = try writeFiles(sandbox, [("a.md", "é\né é"), ("b.md", "é\nx\né"), ("c.md", "é")])
        let q = query(runaway, regex: true)
        let early = try #require(await searchBounded(q, [listed[0]]), "instrument fault: a.md alone gave no answer within 10 s")
        try #require(early.success?.count == 1, "instrument fault: a.md alone should give its matches at once, got \(early)")
        let run = await timedSearch(q, listed)
        let answer = try #require(run.answer, "clause 8.10: expected .tooSlow, the search gave no answer within 14 s")
        #expect(answer.success == nil, "clause 8.10: expected no results returned, got \(flattenResults(answer.success ?? []))")
        #expect(answer.failure == .tooSlow, "clause 8.10: expected .tooSlow, got \(answer)")
        #expect(run.secondsSinceStart <= 8, "clause 8.10: expected the search to stop not much past 5 s, it took \(run.secondsSinceStart) s")
    }

    // clear-clause: project-files#8.10
    @Test("project-files#8.10: Must not, a limit per search or per file: many lines of about a second each, over 5 seconds in all, finish with their results")
    func limitIsPerLine() async throws {
        let fault = try await timingInstrumentFault()
        try #require(fault == nil, "instrument fault: \(fault ?? "")")
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let q = query("(a+)+b", regex: true)
        // Measure first, in this run: the time of one line of n a's doubles with each further a; raise n until it takes 0.4 to 1.5 s.
        var perLine: Double?
        var n = 18
        var readings: [String] = []
        while n <= 44, perLine == nil {
            let listed = try writeFiles(sandbox, [("probe.md", String(repeating: "a", count: n))])
            let run = await timedSearch(q, listed, bound: 8)
            readings.append("\(n): \(run.secondsSinceStart) s")
            try #require(run.answer?.failure != .tooSlow, "instrument fault: one line of \(n) a's took 5 s on its own, readings \(readings)")
            try #require(run.answer?.success != nil, "instrument fault: the probe search of \(n) a's gave no answer, readings \(readings)")
            if run.secondsSinceStart > 1.5 { break }
            if run.secondsSinceStart >= 0.4 { perLine = run.secondsSinceStart; break }
            n += 1
        }
        let t = try #require(perLine, "instrument fault: no line of a's took 0.4 to 1.5 s, readings \(readings)")
        let lineCount = Int((7 / t).rounded(.up))
        // Many such lines, then a line that matches, to show the search reached the end.
        let text = (Array(repeating: String(repeating: "a", count: n), count: lineCount) + ["ab"]).joined(separator: "\n")
        let listed = try writeFiles(sandbox, [("a.md", text)])
        let run = await timedSearch(q, listed, bound: 30)
        try #require(run.secondsSinceStart >= 5.5, "instrument fault: the whole search took \(run.secondsSinceStart) s, under 5.5 s, with \(lineCount) lines of about \(t) s (n = \(n))")
        let answer = try #require(run.answer, "clause 8.10: expected the results, the search gave no answer within 30 s (\(lineCount) lines of about \(t) s)")
        #expect(answer.failure != .tooSlow, "clause 8.10: expected no .tooSlow: no line took 5 s, only the whole search (\(run.secondsSinceStart) s over \(lineCount) lines of about \(t) s) or its file did")
        #expect(flattenResults(answer.success ?? []) == [Hit("a.md", lineCount + 1, "ab", [0..<2])], "clause 8.10: expected the last line's match, got \(answer)")
    }

    // MARK: 8.11

    // clear-clause: project-files#8.11, project-files#8.8
    @Test("project-files#8.11: example, a search of x for ^+?é cancelled 0.5 s after it starts throws .cancelled within a second, not .tooSlow")
    func example811() async throws {
        let fault = try await timingInstrumentFault()
        try #require(fault == nil, "instrument fault: \(fault ?? "")")
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let listed = try writeFiles(sandbox, [("a.md", "x")])
        let run = await timedSearch(query(runaway, regex: true), listed, cancelAfter: 0.5)
        let latency = try #require(run.secondsSinceCancel, "instrument fault: the search ended before it could be cancelled (\(run.secondsSinceStart) s, \(String(describing: run.answer)))")
        let answer = try #require(run.answer, "clause 8.11: expected .cancelled within a second of the cancellation, the search gave no answer within 14 s")
        #expect(answer.failure == .cancelled, "clause 8.11: expected .cancelled (not .tooSlow 5 s after the start), got \(answer)")
        #expect(latency <= 1, "clause 8.11: expected the search to stop within 1 s of its cancellation, it took \(latency) s")
        #expect(run.secondsSinceStart < 4.5, "clause 8.11: expected the search to stop long before the 5-second limit, it ended \(run.secondsSinceStart) s after it started")
    }

    // clear-clause: project-files#8.11, project-files#8.8
    @Test("project-files#8.11: Must not, a cancel in a later file's runaway line gives no results and no further search")
    func mustNotGoOn() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        // a.md matches at once; b.md's line is the runaway; c.md and d.md would match, or run away, if the search went on.
        let listed = try writeFiles(sandbox, [("a.md", "é"), ("b.md", "x\nx"), ("c.md", "x"), ("d.md", "é")])
        let run = await timedSearch(query(runaway, regex: true), listed, cancelAfter: 0.5)
        let latency = try #require(run.secondsSinceCancel, "instrument fault: the search ended before it could be cancelled (\(run.secondsSinceStart) s, \(String(describing: run.answer)))")
        let answer = try #require(run.answer, "clause 8.11: expected .cancelled within a second of the cancellation, the search gave no answer within 14 s")
        #expect(answer.failure == .cancelled, "clause 8.11: expected .cancelled and no results, got \(answer.success.map { "results \(flattenResults($0))" } ?? "\(answer)")")
        #expect(latency <= 1, "clause 8.11: expected the search to stop within 1 s of its cancellation, it took \(latency) s (it went on to another line or file?)")
    }
}
