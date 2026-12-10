import Foundation
import Testing
import ProjectFilesContract
import ProjectFiles

@Suite("project-files#8.6-8.9: empty queries, unreadable files, cancelling, leaving files alone", .timeLimit(.minutes(1)))
struct SearchEdgeTests {

    // MARK: 8.6

    // clear-clause: project-files#8.6
    @Test("project-files#8.6: example, the empty query gives no results")
    func example86a() async throws {
        try await expectHits("8.6", query(""), files: [("a.md", "cat\n\ndog"), ("b.md", "")], expected: [])
    }

    // clear-clause: project-files#8.6
    @Test("project-files#8.6: example, the empty query with Regular Expression on gives no results")
    func example86b() async throws {
        try await expectHits("8.6", query("", regex: true), files: [("a.md", "cat\n\ndog")], expected: [])
    }

    // clear-clause: project-files#8.6
    @Test("project-files#8.6: Must, an empty query returns [] and never throws, whatever its options")
    func emptyWhateverTheOptions() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let listed = try writeFiles(sandbox, [("a.md", "cat (x)\n\n a b"), ("b.md", "dog")])
        for matchCase in [false, true] {
            for regex in [false, true] {
                for mode in ProjectSearchMode.allCases {
                    let q = ProjectSearchQuery(text: "", matchCase: matchCase, usesRegularExpression: regex, mode: mode)
                    let answer = try #require(await searchBounded(q, listed), "clause 8.6: no answer within 10 s for \(q)")
                    #expect(answer.success?.isEmpty == true, "clause 8.6: \(q): expected [], got \(answer)")
                }
            }
        }
    }

    // clear-clause: project-files#8.6
    @Test("project-files#8.6: a query of a space is not empty")
    func spaceIsNotEmpty() async throws {
        try await expectHits("8.6", query(" "), files: [("a.md", "a b")], expected: [Hit("a.md", 1, "a b", [1..<2])])
    }

    // MARK: 8.7

    // clear-clause: project-files#8.7
    @Test("project-files#8.7: example, a.md with permissions 000 then b.md gives b.md only")
    func example87a() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let listed = try writeFiles(sandbox, [("a.md", "cat"), ("b.md", "cat")])
        let locked = try sandbox.lock("a.md")
        try #require(locked, "instrument fault: permissions 000 do not stop reading a.md (run as root?)")
        let answer = try #require(await searchBounded(query("cat"), listed), "clause 8.7: no answer within 10 s")
        let results = try #require(answer.success, "clause 8.7: expected results, got \(answer)")
        #expect(flattenResults(results) == [Hit("b.md", 1, "cat", [0..<3])], "clause 8.7: expected b.md only, got \(flattenResults(results))")
    }

    // clear-clause: project-files#8.7
    @Test("project-files#8.7: example, a file that no longer exists then b.md gives b.md only")
    func example87b() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let listed = try writeFiles(sandbox, [("gone.md", "cat"), ("b.md", "cat")])
        try sandbox.remove("gone.md")
        let answer = try #require(await searchBounded(query("cat"), listed), "clause 8.7: no answer within 10 s")
        let results = try #require(answer.success, "clause 8.7: expected results, got \(answer)")
        #expect(flattenResults(results) == [Hit("b.md", 1, "cat", [0..<3])], "clause 8.7: expected b.md only, got \(flattenResults(results))")
    }

    // clear-clause: project-files#8.7
    @Test("project-files#8.7: Must not, unreadable files anywhere in the list, or all of them, never fail the search or disturb the order")
    func mustNotFailTheWholeSearch() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let listed = try writeFiles(sandbox, [("z.md", "cat"), ("locked.md", "cat"), ("m.md", "cat"), ("gone.md", "cat"), ("a.md", "cat"), ("dir.md/x.md", "cat")])
        try sandbox.remove("gone.md")
        let locked = try sandbox.lock("locked.md")
        try #require(locked, "instrument fault: permissions 000 do not stop reading locked.md (run as root?)")
        let withFolder = listed.prefix(5) + [projectFile(sandbox, "dir.md")]
        let answer = try #require(await searchBounded(query("cat"), Array(withFolder)), "clause 8.7: no answer within 10 s")
        let results = try #require(answer.success, "clause 8.7: expected results, got \(answer)")
        #expect(results.map(\.file.relativePath) == ["z.md", "m.md", "a.md"], "clause 8.7: expected z.md, m.md, a.md, got \(results.map(\.file.relativePath))")
        let onlyBad = [projectFile(sandbox, "locked.md"), projectFile(sandbox, "gone.md"), projectFile(sandbox, "dir.md")]
        let none = try #require(await searchBounded(query("cat"), onlyBad), "clause 8.7: no answer within 10 s")
        #expect(none.success?.isEmpty == true, "clause 8.7: expected [] when no file can be read, got \(none)")
    }

    // MARK: 8.8

    // clear-clause: project-files#8.8
    @Test("project-files#8.8: example, a search in a task cancelled before the search starts throws .cancelled")
    func example88() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let listed = try writeFiles(sandbox, [("a.md", "cat"), ("b.md", "cat")])
        let box = Handoff<Result<[ProjectSearchFileResult], ProjectSearchError>>()
        let task = Task.detached {
            let clock = ContinuousClock()
            let deadline = clock.now.advanced(by: .seconds(5))
            while !Task.isCancelled, clock.now < deadline { try? await Task.sleep(for: .milliseconds(1)) }
            box.put(await searchResult(query("cat"), listed))
        }
        task.cancel()
        await waitFor(10) { box.value != nil }
        let answer = try #require(box.value, "clause 8.8: the cancelled search gave no answer within 10 s")
        #expect(answer.failure == .cancelled, "clause 8.8: expected .cancelled, got \(answer)")
    }

    // clear-clause: project-files#8.8
    @Test("project-files#8.8: a search cancelled while it runs stops: it throws .cancelled and does not go on to return its results")
    func cancelWhileRunning() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let body = String(repeating: "a cat sat on the mat\n", count: 4000)
        let listed = try writeFiles(sandbox, (0..<60).map { ("f\($0).md", body) })
        let box = Handoff<Result<[ProjectSearchFileResult], ProjectSearchError>>()
        let task = Task.detached { box.put(await searchResult(query("cat\\w*", regex: true), listed)) }
        try? await Task.sleep(for: .milliseconds(2))
        let stillRunning = box.value == nil
        task.cancel()
        await waitFor(10) { box.value != nil }
        let answer = try #require(box.value, "clause 8.8: the cancelled search gave no answer within 10 s")
        try #require(stillRunning, "instrument fault: the search over 60 files had already answered 2 ms after it started, so it was not running when cancelled")
        #expect(answer.failure == .cancelled, "clause 8.8: the search was still running when its task was cancelled; expected .cancelled, got \(answer.success.map { "results for \($0.count) files" } ?? "\(answer)")")
    }

    // clear-clause: project-files#8.8
    @Test("project-files#8.8: a search over large files, cancelled soon after it starts, stops well before an uncancelled search would end and throws .cancelled")
    func cancelStopsLongSearch() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let fileCount = 40
        let body = String(repeating: "a cat sat on the mat and a cat ran off\n", count: 25_000)
        let listed = try writeFiles(sandbox, (0..<fileCount).map { ("big\($0).md", body) })
        let q = query("cat\\w*", regex: true)
        let clock = ContinuousClock()
        func seconds(_ d: Duration) -> Double { Double(d.components.seconds) + Double(d.components.attoseconds) / 1e18 }

        // Reference, measured in this run: how long the same search takes when nobody cancels it.
        let referenceStart = clock.now
        let reference = try #require(await searchBounded(q, listed, seconds: 40), "instrument fault: the uncancelled reference search gave no answer within 40 s")
        let referenceTime = seconds(clock.now - referenceStart)
        let referenceResults = try #require(reference.success, "instrument fault: the uncancelled reference search gave \(reference)")
        try #require(referenceResults.count == fileCount, "instrument fault: the reference search found \(referenceResults.count) of \(fileCount) files")
        try #require(referenceTime >= 0.4, "instrument fault: the reference search took \(referenceTime) s, too short to cancel while it runs; make the files larger")

        // The same search, cancelled once it has run for a tenth of the reference time.
        let box = Handoff<Result<[ProjectSearchFileResult], ProjectSearchError>>()
        let task = Task.detached { box.put(await searchResult(q, listed)) }
        try? await Task.sleep(for: .milliseconds(Int(referenceTime * 100)))
        let stillRunning = box.value == nil
        let cancelledAt = clock.now
        task.cancel()
        await waitFor(max(referenceTime * 2, 5) + 5) { box.value != nil }
        let latency = seconds(clock.now - cancelledAt)
        let answer = try #require(box.value, "clause 8.8: the cancelled search gave no answer within \(latency) s of its cancellation (uncancelled it took \(referenceTime) s)")
        try #require(stillRunning, "instrument fault: the search had already answered before it was cancelled (reference \(referenceTime) s)")
        #expect(answer.failure == .cancelled, "clause 8.8: expected .cancelled, got \(answer.success.map { "results for \($0.count) files" } ?? "\(answer)")")
        #expect(latency < referenceTime / 2, "clause 8.8: expected the search to stop within \(referenceTime / 2) s of its cancellation (half of the \(referenceTime) s an uncancelled search takes), took \(latency) s")
    }

    // MARK: 8.9

    // clear-clause: project-files#8.9
    @Test("project-files#8.9: example, searching README.md and docs/guide.md leaves /tmp/P as it was")
    func example89() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let listed = try writeFiles(sandbox, [("README.md", "a cat\nbanana"), ("docs/guide.md", "a guide"), ("notes.txt", "a note")])
        let before = TreeSnapshot(of: sandbox.parent)
        let answer = try #require(await searchBounded(query("a"), [listed[0], listed[1]]), "clause 8.9: no answer within 10 s")
        #expect(answer.success?.isEmpty == false, "clause 8.9: instrument fault, the search found nothing: \(answer)")
        let after = TreeSnapshot(of: sandbox.parent)
        let differences = after.differences(from: before)
        #expect(differences.isEmpty, "clause 8.9: expected nothing changed, got \(differences)")
    }

    // clear-clause: project-files#8.9
    @Test("project-files#8.9: Must not, no kind of search (every option, invalid pattern, unreadable, missing file) changes, creates, moves or deletes anything")
    func mustNotChangeAnything() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let listed = try writeFiles(sandbox, [("README.md", "a cat\nbanana\r\nx"), ("docs/guide.md", "a guide"), ("locked.md", "cat"), ("gone.md", "cat"), ("empty.md", "")])
        try sandbox.makeOutside()
        try sandbox.remove("gone.md")
        let locked = try sandbox.lock("locked.md")
        try #require(locked, "instrument fault: permissions 000 do not stop reading locked.md (run as root?)")
        let before = TreeSnapshot(of: sandbox.parent)
        var g = SplitMix64(seed: AuditSeed.current())
        var queries = [query("a"), query("("), query("(", regex: true), query(""), query("^", regex: true), query("a+", regex: true, mode: .wholeWord)]
        for _ in 0..<40 {
            let regex = g.chance(50)
            queries.append(ProjectSearchQuery(text: regex ? g.pick(SearchGen.patterns) : SearchGen.literal(&g), matchCase: g.chance(50),
                                              usesRegularExpression: regex, mode: g.pick(ProjectSearchMode.allCases)))
        }
        for q in queries { _ = await searchBounded(q, listed) }
        let differences = TreeSnapshot(of: sandbox.parent).differences(from: before)
        #expect(differences.isEmpty, "clause 8.9: expected nothing changed, got \(differences)")
    }

    // MARK: fuzz and its regressions

    // clear-clause: project-files#8.1, project-files#8.2, project-files#8.3, project-files#8.4, project-files#8.5, project-files#8.6, project-files#8.7, project-files#8.10
    @Test("project-files#8.5: fuzz, random bytes and random queries never crash and never break a clause (main clause 8.5)")
    func fuzz() async throws {
        let seed = AuditSeed.current()
        let run = try await searchFuzz(seed: seed)
        #expect(run.problems.isEmpty, "clauses 8.1-8.7: CLEAR_SEED=\(seed), \(run.problems.count) problems, first: \(run.problems.prefix(3))")
    }

    // clear-clause: project-files#8.4
    @Test("project-files#8.4: regression, )(1 with Match Case on and Ends With throws .invalidPattern (fuzz CLEAR_SEED=11423326588240037892, iteration 190)")
    func regressionCloseOpenEndsWith() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let listed = try writeFiles(sandbox, [("a.md", ")(1\n1 a1 )(1"), ("b.md", "")])
        let q = query(")(1", matchCase: true, regex: true, mode: .endsWith)
        let answer = try #require(await searchBounded(q, listed), "clause 8.4: no answer within 10 s for \(q)")
        #expect(answer.failure == .invalidPattern, "clause 8.4: \(q): expected .invalidPattern, got \(answer)")
    }

    // clear-clause: project-files#8.1, project-files#8.2, project-files#8.3, project-files#8.4, project-files#8.5, project-files#8.6, project-files#8.7, project-files#8.10
    @Test("project-files#8.4: regression, the fuzz run with CLEAR_SEED=11423326588240037892, whose iteration 190 gave results for )(1 with Ends With (main clause 8.4)")
    func regressionFuzzSeed() async throws {
        let seed: UInt64 = 11423326588240037892
        let run = try await searchFuzz(seed: seed)
        let recorded = ProjectSearchQuery(text: ")(1", matchCase: true, usesRegularExpression: true, mode: .endsWith)
        let made = run.queries.count > 190 ? run.queries[190] : nil
        try #require(made == recorded, "instrument fault: CLEAR_SEED=\(seed) no longer makes \(recorded) at iteration 190, got \(String(describing: made)): the fuzz's draws changed")
        #expect(run.problems.isEmpty, "clauses 8.1-8.7: CLEAR_SEED=\(seed), \(run.problems.count) problems, first: \(run.problems.prefix(3))")
    }
}

/// One fuzz run of the searcher (8.1-8.7, 8.10): `iterations` times, up to three files of random bytes and a random query.
/// Returns the problems found and the queries made, in order. Recorded seeds depend on the order of the draws: keep it.
func searchFuzz(seed: UInt64, iterations: Int = 200) async throws -> (problems: [String], queries: [ProjectSearchQuery]) {
    var g = SplitMix64(seed: seed)
    let sandbox = try Sandbox()
    defer { sandbox.cleanup() }
    let bytePool: [UInt8] = [0x0A, 0x0D, 0x0A, 0x20, 0x41, 0x61, 0x62, 0x74, 0x31, 0x5F, 0x2D, 0x00, 0xFF, 0xC3, 0xA9, 0xE2, 0x9C, 0xEF, 0xBB, 0xBF, 0xF0, 0x9F, 0x98, 0x80, 0x28, 0x2A, 0x5B]
    let queryPool = ["a", "b", "t", "A", "1", "_", " ", "(", ")", "[", "]", "*", "+", "?", ".", "^", "$", "|", "\\", "\\b", "\\d", "(?", "{", "}", "é", "😀", "\u{FFFD}", "-"]
    var problems: [String] = []
    var queries: [ProjectSearchQuery] = []
    var tooSlowAnswers = 0
    for iteration in 0..<iterations {
        let files: [ProjectFile] = try (0..<g.int(1...3)).map { i in
            try sandbox.writeBytes("f\(i).md", (0..<g.int(0...80)).map { _ in g.pick(bytePool) })
            return projectFile(sandbox, "f\(i).md")
        }
        var texts: [String?] = []
        for file in files { texts.append(await readResult(file.url).success) }
        let regex = g.chance(60)
        let text = (0..<g.int(0...5)).map { _ in g.pick(queryPool) }.joined()
        let q = ProjectSearchQuery(text: text, matchCase: g.chance(50), usesRegularExpression: regex, mode: g.pick(ProjectSearchMode.allCases))
        queries.append(q)
        // A runaway regular expression takes 5 s to answer .tooSlow (8.10): after 6 of them (30 s) the later regular-expression
        // queries are drawn but not searched, so a run stays within the spec's 60 s time_limit.
        if regex, tooSlowAnswers >= 6 { continue }
        let searchStart = ContinuousClock.now
        guard let answer = await searchBounded(q, files) else { problems.append("iteration \(iteration): no answer within 10 s for \(q)"); continue }
        // A regular expression must be valid on its own and with the mode around it (8.4); an empty query never throws (8.6).
        let mustThrow = !SearchOracle.isValidQuery(q)
        switch answer {
        case .failure(let error):
            // With Regular Expression on, a query that runs away is rightly stopped with .tooSlow (8.10); off, it never is.
            // It must come after about 5 s (4.5 s or more): a quick .tooSlow is a problem.
            let took = ContinuousClock.now - searchStart
            if error == .tooSlow && regex && !text.isEmpty && took >= .milliseconds(4500) { tooSlowAnswers += 1 }
            else if error == .tooSlow && regex && !text.isEmpty { problems.append("iteration \(iteration): \(q) threw .tooSlow after only \(took), 8.10 asks for about 5 s") }
            else if !mustThrow || error != .invalidPattern { problems.append("iteration \(iteration): \(q) threw \(error)") }
        case .success(let results):
            if mustThrow { problems.append("iteration \(iteration): \(q) is invalid on its own or with the mode around it, but gave results") }
            if text.isEmpty && !results.isEmpty { problems.append("iteration \(iteration): empty query gave results") }
            problems += invariantViolations(results, files: files, texts: texts, query: q).map { "iteration \(iteration), \(q): \($0)" }
            // Literal queries the oracle folds exactly (ASCII) are checked against it in every mode.
            if !regex, !text.unicodeScalars.contains(where: { $0.value > 0x7F }),
               let expected = SearchOracle.search(q, files: zip(files, texts).map { ($0.relativePath, $1 ?? "") }) {
                let actual = flattenResults(results)
                if actual != expected { problems.append("iteration \(iteration), \(q): expected \(expected), got \(actual)") }
            }
        }
    }
    return (problems, queries)
}
