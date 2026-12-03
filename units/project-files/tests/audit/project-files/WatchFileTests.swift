import Foundation
import Testing
import ProjectFilesContract
import ProjectFiles

@Suite("project-files#6: watching a file", .timeLimit(.minutes(1)))
struct WatchFileTests {

    // MARK: 6.1 reports a change within 2 seconds

    // clear-clause: project-files#6.1
    @Test("project-files#6.1: reports every kind of change within 2 seconds: write, append, safe save, move away, move in, delete, create")
    func reportsEveryKindOfChange() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.writeFile("a.md", "one")
        let a = sandbox.url("a.md")
        let watch = try #require(await Watch.start(a), "clause 6.1: changes(of:) did not return within 2 s")
        defer { watch.cancel() }
        let fm = FileManager.default
        try await watch.expectReport("overwriting in place") { try overwrite(a, "two") }
        try await watch.expectReport("appending in place") { try append(a, " more") }
        try await watch.expectReport("an atomic write") { try Data("three".utf8).write(to: a, options: .atomic) }
        try await watch.expectReport("moving it away") { try fm.moveItem(at: a, to: sandbox.url("away.md")) }
        try sandbox.writeFile("other.md", "other")
        try await watch.expectReport("moving another file into its place") { try fm.moveItem(at: sandbox.url("other.md"), to: a) }
        try await watch.expectReport("writing to the file moved into place") { try overwrite(a, "four") }
        try await watch.expectReport("deleting it") { try fm.removeItem(at: a) }
        try await watch.expectReport("creating it") { try overwrite(a, "five") }
    }

    // clear-clause: project-files#6.1
    @Test("project-files#6.1: example, watching a.md holding \"one\" and writing \"two\" gives a report within 2 seconds")
    func example61Write() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.writeFile("a.md", "one")
        let a = sandbox.url("a.md")
        let watch = try #require(await Watch.start(a), "clause 6.1: changes(of:) did not return within 2 s")
        defer { watch.cancel() }
        try await watch.expectReport("writing \"two\"") { try overwrite(a, "two") }
    }

    // clear-clause: project-files#6.1
    @Test("project-files#6.1: example, replacing a.md with new.md (replaceItemAt) is reported, and so is a later write to a.md")
    func example61Replace() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.writeFile("a.md", "one")
        try sandbox.writeFile("new.md", "replacement")
        let a = sandbox.url("a.md")
        let watch = try #require(await Watch.start(a), "clause 6.1: changes(of:) did not return within 2 s")
        defer { watch.cancel() }
        try await watch.expectReport("replacing a.md with new.md") { _ = try FileManager.default.replaceItemAt(a, withItemAt: sandbox.url("new.md")) }
        try await watch.expectReport("writing \"three\" to a.md after the replacement") { try overwrite(a, "three") }
    }

    // clear-clause: project-files#6.1
    @Test("project-files#6.1: example, deleting a.md is reported, and so is writing it again")
    func example61Delete() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.writeFile("a.md", "one")
        let a = sandbox.url("a.md")
        let watch = try #require(await Watch.start(a), "clause 6.1: changes(of:) did not return within 2 s")
        defer { watch.cancel() }
        try await watch.expectReport("deleting a.md") { try FileManager.default.removeItem(at: a) }
        try await watch.expectReport("writing a.md again") { try overwrite(a, "again") }
    }

    // clear-clause: project-files#6.1
    @Test("project-files#6.1: example, watching missing.md, which doesn't exist, and creating it is reported")
    func example61Create() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let missing = sandbox.url("missing.md")
        let watch = try #require(await Watch.start(missing), "clause 6.1: changes(of:) did not return within 2 s")
        defer { watch.cancel() }
        try await watch.expectReport("creating missing.md") { try overwrite(missing, "new") }
    }

    // clear-clause: project-files#6.1
    @Test("project-files#6.1: example, calling changes(of:), writing at once, and only then iterating gives a report within 2 seconds")
    func example61WriteBeforeIterating() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.writeFile("a.md", "one")
        let a = sandbox.url("a.md")
        let log = WatchLog()
        let stream = ProjectFilesUnit.makeWatcher().changes(of: a)
        log.markReturned()
        log.note("change: writing \"two\" at once")
        try overwrite(a, "two")
        let task = Task.detached {
            for await _ in stream { log.markReport() }
            log.markEnded()
        }
        defer { task.cancel() }
        log.note("iterating starts")
        let arrived = await poll(for: 2) { log.reports > 0 }
        #expect(arrived, "clause 6.1: expected a report within 2 s of a write made right after changes(of:) returned, got none; timeline: \(log.timeline)")
    }

    // clear-clause: project-files#6.1
    @Test("project-files#6.1: must not miss a change made after changes(of:) returns, even when iteration starts later")
    func doesNotMissBeforeIteration() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.writeFile("a.md", "one")
        let a = sandbox.url("a.md")
        let log = WatchLog()
        let stream = ProjectFilesUnit.makeWatcher().changes(of: a)
        log.markReturned()
        await pause(1)
        log.note("change: writing \"two\" (nobody is iterating yet)")
        try overwrite(a, "two")
        await pause(0.5)
        let task = Task.detached {
            for await _ in stream { log.markReport() }
            log.markEnded()
        }
        defer { task.cancel() }
        log.note("iterating starts")
        let arrived = await poll(for: 1.5) { log.reports > 0 }
        #expect(arrived, "clause 6.1: expected the report of a write made before iteration started to arrive (within 2 s of the write), got none; timeline: \(log.timeline)")
    }

    // clear-clause: project-files#6.1
    @Test("project-files#6.1: must not hold a report back until a later change: one change is reported on its own")
    func doesNotHoldReportBack() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.writeFile("a.md", "one")
        let a = sandbox.url("a.md")
        let watch = try #require(await Watch.start(a), "clause 6.1: changes(of:) did not return within 2 s")
        defer { watch.cancel() }
        // A single change, then nothing more is done to the file: its report must still arrive.
        try await watch.expectReport("a single write, with no later change") { try overwrite(a, "a lone change") }
        // And the next lone change, of another kind, is reported just the same, not the one before.
        let before = watch.log.reports
        try await watch.expectReport("a single deletion, with no later change") { try FileManager.default.removeItem(at: a) }
        #expect(watch.log.reports > before, "clause 6.1: expected a new report for the deletion, timeline: \(watch.log.timeline)")
    }

    // MARK: 6.2 nothing when nothing changes

    // clear-clause: project-files#6.2
    @Test("project-files#6.2: example, watching a.md for 3 seconds without changing it gives no report")
    func example62Quiet() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.writeFile("a.md", "one")
        let watch = try #require(await Watch.start(sandbox.url("a.md"), settle: 0), "clause 6.2: changes(of:) did not return within 2 s")
        defer { watch.cancel() }
        await pause(3)
        #expect(watch.log.reports == 0, "clause 6.2: expected no report in 3 s with no change, got \(watch.log.reports); timeline: \(watch.log.timeline)")
    }

    // clear-clause: project-files#6.2
    @Test("project-files#6.2: example, writing b.md and creating c.md gives no report for a.md within 3 seconds")
    func example62OtherFiles() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.writeFile("a.md", "one")
        try sandbox.writeFile("b.md", "b")
        let watch = try #require(await Watch.start(sandbox.url("a.md")), "clause 6.2: changes(of:) did not return within 2 s")
        defer { watch.cancel() }
        watch.log.note("change: writing b.md and creating c.md")
        try overwrite(sandbox.url("b.md"), "b changed")
        try overwrite(sandbox.url("c.md"), "c")
        await pause(3)
        #expect(watch.log.reports == 0, "clause 6.2: expected no report for changes to other files within 3 s, got \(watch.log.reports); timeline: \(watch.log.timeline)")
    }

    // clear-clause: project-files#6.2
    @Test("project-files#6.2: nothing is reported for other files in the folder being moved, renamed or deleted either")
    func otherFilesMovedAndDeleted() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.writeFile("a.md", "one")
        try sandbox.writeFile("aa.md", "x")
        try sandbox.writeFile("a.md~", "y")
        try sandbox.writeFile("sub/a.md", "z")
        let watch = try #require(await Watch.start(sandbox.url("a.md")), "clause 6.2: changes(of:) did not return within 2 s")
        defer { watch.cancel() }
        let fm = FileManager.default
        watch.log.note("change: touching, moving and deleting the neighbours")
        try overwrite(sandbox.url("aa.md"), "xx")
        try overwrite(sandbox.url("sub/a.md"), "zz")
        try fm.moveItem(at: sandbox.url("a.md~"), to: sandbox.url("a.md~2"))
        try fm.removeItem(at: sandbox.url("aa.md"))
        try fm.createDirectory(at: sandbox.url("newdir"), withIntermediateDirectories: true)
        await pause(3)
        #expect(watch.log.reports == 0, "clause 6.2: expected no report for changes to other files within 3 s, got \(watch.log.reports); timeline: \(watch.log.timeline)")
    }

    // clear-clause: project-files#6.2
    @Test("project-files#6.2: example, writing a.md 10 times within 100 ms gives at least one report within 2 seconds and none in the 3 seconds after that")
    func example62Burst() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.writeFile("a.md", "one")
        let a = sandbox.url("a.md")
        let watch = try #require(await Watch.start(a), "clause 6.2: changes(of:) did not return within 2 s")
        defer { watch.cancel() }
        let begun = watch.log.now()
        watch.log.note("change: 10 writes")
        for i in 1...10 { try overwrite(a, "write \(i)") }
        let burst = watch.log.now() - begun
        #expect(burst < 0.1, "instrument fault: the 10 writes took \(burst) s, not within 100 ms")
        let arrived = await poll(for: 2) { watch.log.reports > 0 }
        #expect(arrived, "clause 6.2: expected at least one report within 2 s of the 10 writes, got none; timeline: \(watch.log.timeline)")
        // The 2 seconds are over (a report may have come at any time in them; reports "close together may be reported
        // once"). From here, 3 quiet seconds.
        await pause(max(0, 2 - (watch.log.now() - begun)))
        let during = watch.log.reports
        watch.log.note("quiet window of 3 s starts (reports so far: \(during))")
        await pause(3)
        let after = watch.log.reports - during
        #expect(after == 0, "clause 6.2: expected no report in the 3 s after the first 2 s, got \(after); timeline: \(watch.log.timeline)")
    }

    // clear-clause: project-files#6.2
    @Test("project-files#6.2: watching a path where no file exists for 3 seconds, without creating it, gives no report")
    func missingFileStaysQuiet() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.writeFile("other.md", "neighbour")
        let watch = try #require(await Watch.start(sandbox.url("missing.md"), settle: 0), "clause 6.2: changes(of:) did not return within 2 s")
        defer { watch.cancel() }
        await pause(3)
        #expect(watch.log.reports == 0, "clause 6.2: expected no report in 3 s for a path with no file that is never created, got \(watch.log.reports); timeline: \(watch.log.timeline)")
    }

    // clear-clause: project-files#6.2
    @Test("project-files#6.2: after a file is deleted, exactly one report within 2 seconds (6.1), then none in the next 3 seconds")
    func quietAfterDeletion() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.writeFile("a.md", "one")
        let a = sandbox.url("a.md")
        let watch = try #require(await Watch.start(a), "clause 6.2: changes(of:) did not return within 2 s")
        defer { watch.cancel() }
        let begun = watch.log.now()
        watch.log.note("change: deleting a.md")
        try FileManager.default.removeItem(at: a)
        let arrived = await poll(for: 2) { watch.log.reports > 0 }
        #expect(arrived, "clause 6.1: expected a report within 2 s of deleting a.md, got none; timeline: \(watch.log.timeline)")
        await pause(max(0, 2 - (watch.log.now() - begun)))
        let during = watch.log.reports
        watch.log.note("quiet window of 3 s starts (reports so far: \(during))")
        await pause(3)
        let after = watch.log.reports - during
        #expect(after == 0, "clause 6.2: expected no report in the 3 s after the deletion was reported, got \(after); timeline: \(watch.log.timeline)")
        #expect(watch.log.reports == 1, "clause 6.2: expected exactly one report for the deletion, got \(watch.log.reports); timeline: \(watch.log.timeline)")
    }

    // MARK: 6.3 cancelling

    // clear-clause: project-files#6.3
    @Test("project-files#6.3: example, cancelling the task iterating changes(of:) ends its loop within 1 second")
    func example63Cancel() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.writeFile("a.md", "one")
        let watch = try #require(await Watch.start(sandbox.url("a.md")), "clause 6.3: changes(of:) did not return within 2 s")
        defer { watch.cancel() }
        #expect(!watch.log.ended, "instrument fault: the sequence ended before it was cancelled; timeline: \(watch.log.timeline)")
        watch.log.note("cancelling the watching task")
        watch.cancel()
        let ended = await poll(for: 1) { watch.log.ended }
        #expect(ended, "clause 6.3: expected the for-await loop to end within 1 s of cancelling, it did not; timeline: \(watch.log.timeline)")
    }

    // clear-clause: project-files#6.3
    @Test("project-files#6.3: a task cancelled while the file keeps changing still ends within 1 second, and the sequence ends")
    func cancelWhileFileChanges() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.writeFile("a.md", "one")
        let a = sandbox.url("a.md")
        let watch = try #require(await Watch.start(a), "clause 6.3: changes(of:) did not return within 2 s")
        defer { watch.cancel() }
        try await watch.expectReport("a first write, before cancelling", clause: "6.3") { try overwrite(a, "two") }
        let writer = Task.detached {
            var i = 0
            while !Task.isCancelled {
                i += 1
                try? overwrite(a, "write \(i)")
                try? await Task.sleep(for: .milliseconds(50))
            }
        }
        defer { writer.cancel() }
        await pause(0.6)
        watch.log.note("cancelling the watching task, while the file changes every 50 ms")
        watch.cancel()
        let ended = await poll(for: 1) { watch.log.ended }
        writer.cancel()
        #expect(ended, "clause 6.3: expected the loop to end within 1 s of cancelling while the file changes, it did not; timeline: \(watch.log.timeline)")
    }
}
