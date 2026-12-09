import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 7.3: stopping a run whose task is cancelled. Every script here is the test's own; each test kills, by pid, whatever
/// of it is left when it ends, even when it fails.
@Suite("evidence#7.3")
struct ClearRunnerStopTests {
    typealias RunOutcome = Result<EvidenceClearRun, EvidenceError>

    /// A project with an allowed runner and the files its script writes pids to.
    final class Rig {
        let project = Project()
        let scratch = Scratch()
        let box = TestDefaults()
        let cleanup = PidCleanup()
        let runner: any EvidenceClearRunning
        var watchdog: Task<Void, Never>?

        init(script: (Rig) -> String) {
            runner = box.runner()
            project.writeClear(script(self))
            runner.setAllowed(true, for: project.root)
            // If something never ends, this kills it after a while, so that the awaiting test goes on and fails by itself.
            let cleanup = cleanup
            watchdog = Task.detached {
                try? await Task.sleep(for: .seconds(25))
                if !Task.isCancelled { cleanup.killAll() }
            }
        }

        deinit {
            watchdog?.cancel()
            cleanup.killAll()
        }

        func file(_ name: String) -> URL { scratch.url(name) }

        /// Starts the run in a task of its own, off the main actor.
        func start(_ arguments: [String] = []) -> Task<RunOutcome, Never> {
            let runner = runner, root = project.root
            return Task.detached { () -> RunOutcome in
                do throws(EvidenceError) { return .success(try await runner.run(arguments, in: root)) } catch { return .failure(error) }
            }
        }

        /// Waits for the pid files to hold pids, and records them for cleanup. Gives the pids by name.
        func pids(_ names: [String], seconds: Double = 8) async -> [String: Int32] {
            var found: [String: Int32] = [:]
            _ = await poll(seconds: seconds) {
                for name in names where found[name] == nil { if let pid = readPid(file(name)) { found[name] = pid; cleanup.add(pid) } }
                return found.count == names.count
            }
            return found
        }

        /// Polls until the processes are all gone, or `seconds` pass; the names of those still there.
        func stillRunning(_ pids: [String: Int32], within seconds: Double) async -> [String] {
            _ = await poll(seconds: seconds) { pids.values.allSatisfy { !processExists($0) } }
            return pids.filter { processExists($0.value) }.map(\.key).sorted()
        }
    }

    // clear-clause: evidence#7.3
    @Test("evidence#7.3: example: a script that starts sleep 60 and waits; cancelling 1 second in ends the run within 2 seconds, stopped, with neither running")
    func exampleCancel() async throws {
        let rig = Rig { rig in
            "echo $$ > '\(rig.file("script").path)'\n/bin/sleep 60 &\necho $! > '\(rig.file("child").path)'\nwait"
        }
        let began = ContinuousClock.now
        let task = rig.start()
        let pids = await rig.pids(["script", "child"])
        guard pids.count == 2 else {
            task.cancel()
            Issue.record("instrument fault: the script never wrote its pid and its child's pid (got \(pids))")
            return
        }
        #expect(pids["script"] != pids["child"], "instrument fault: expected the script and its child to have different pids, got \(pids)")
        let wait = 1.0 - seconds(ContinuousClock.now - began)
        if wait > 0 { try await Task.sleep(for: .seconds(wait)) }
        let cancelled = ContinuousClock.now
        task.cancel()
        let result = await task.value
        let took = seconds(ContinuousClock.now - cancelled)
        #expect(result == .failure(.stopped), "clause 7.3: expected the run to say it was stopped (.stopped), got \(result)")
        #expect(took <= 2.0, "clause 7.3: expected the run to end within 2 seconds of the cancellation, took \(took) s")
        let left = await rig.stillRunning(pids, within: max(0, 2.0 - took))
        #expect(left.isEmpty, "clause 7.3: expected neither the script nor sleep to still run within 2 seconds of the cancellation, still running: \(left) (\(pids))")
    }

    // clear-clause: evidence#7.3
    @Test("evidence#7.3: the script gets SIGTERM first: a script that handles it runs its handler and ends by itself")
    func sigtermFirst() async throws {
        let rig = Rig { rig in
            "trap 'echo got-term > \"\(rig.file("term").path)\"; exit 0' TERM\necho $$ > '\(rig.file("script").path)'\n/bin/sleep 60 &\necho $! > '\(rig.file("child").path)'\nwait"
        }
        let task = rig.start()
        let pids = await rig.pids(["script", "child"])
        guard pids.count == 2 else {
            task.cancel()
            Issue.record("instrument fault: the script never wrote its pids (got \(pids))")
            return
        }
        try await Task.sleep(for: .milliseconds(300))   // the trap is set before the pid is written; this is for the wait to begin
        let cancelled = ContinuousClock.now
        task.cancel()
        let result = await task.value
        let took = seconds(ContinuousClock.now - cancelled)
        #expect(result == .failure(.stopped), "clause 7.3: expected the run to say it was stopped (.stopped), got \(result)")
        #expect(rig.scratch.exists("term"), "clause 7.3: expected the script's SIGTERM handler to have run (SIGTERM is sent first), but it didn't")
        #expect(took <= 2.0, "clause 7.3: expected a script that ends on SIGTERM to end the run within 2 seconds, took \(took) s")
        let left = await rig.stillRunning(pids, within: 2)
        #expect(left.isEmpty, "clause 7.3: expected nothing still running once the run was stopped, still running: \(left)")
    }

    // clear-clause: evidence#7.3
    @Test("evidence#7.3: a script that ignores SIGTERM is sent SIGKILL 5 seconds later, with what it started")
    func sigkillAfterFiveSeconds() async throws {
        let rig = Rig { rig in
            "trap '' TERM\necho $$ > '\(rig.file("script").path)'\n/bin/sleep 60 &\necho $! > '\(rig.file("child").path)'\nwait\nwait"
        }
        let task = rig.start()
        let pids = await rig.pids(["script", "child"])
        guard pids.count == 2 else {
            task.cancel()
            Issue.record("instrument fault: the script never wrote its pids (got \(pids))")
            return
        }
        try await Task.sleep(for: .milliseconds(300))
        let cancelled = ContinuousClock.now
        task.cancel()
        let result = await task.value
        let took = seconds(ContinuousClock.now - cancelled)
        #expect(result == .failure(.stopped), "clause 7.3: expected the run to say it was stopped (.stopped), got \(result)")
        // Instrument tolerance: SIGKILL goes 5 s after SIGTERM, so the run can't end much before that, nor long after.
        #expect(took >= 4.5, "clause 7.3: expected a script that ignores SIGTERM to be left 5 seconds before SIGKILL, but the run ended after \(took) s")
        #expect(took <= 8.0, "clause 7.3: expected SIGKILL about 5 seconds after SIGTERM (the run ending by 8 s), took \(took) s")
        let left = await rig.stillRunning(pids, within: 2)
        #expect(left.isEmpty, "clause 7.3: expected nothing still running once the run was stopped, still running: \(left)")
    }

    // clear-clause: evidence#7.3
    @Test("evidence#7.3: must not leave a program it started running: a subshell's sleep, started two levels down, is gone too")
    func grandchildStopped() async throws {
        let rig = Rig { rig in
            "echo $$ > '\(rig.file("script").path)'\n( /bin/sleep 60 & echo $! > '\(rig.file("grandchild").path)'; wait ) &\necho $! > '\(rig.file("subshell").path)'\n/bin/sleep 60 &\necho $! > '\(rig.file("child").path)'\nwait"
        }
        let task = rig.start()
        let pids = await rig.pids(["script", "subshell", "child", "grandchild"])
        guard pids.count == 4 else {
            task.cancel()
            Issue.record("instrument fault: the script never wrote its pids (got \(pids))")
            return
        }
        let cancelled = ContinuousClock.now
        task.cancel()
        let result = await task.value
        #expect(result == .failure(.stopped), "clause 7.3: expected the run to say it was stopped (.stopped), got \(result)")
        let left = await rig.stillRunning(pids, within: 2)
        #expect(left.isEmpty, "clause 7.3: expected none of the script, its subshell and their sleeps to still run \(seconds(ContinuousClock.now - cancelled)) s after the cancellation, still running: \(left)")
    }

    // clear-clause: evidence#7.3
    @Test("evidence#7.3: must not leave a program running once the run says it was stopped, whenever the task is cancelled while it runs")
    func cancelledAtAnyMoment() async throws {
        var rng = seededGenerator(74)
        let seed = rng.seed
        for round in 0..<8 {
            let rig = Rig { rig in
                "echo $$ > '\(rig.file("script").path)'\n( /bin/sleep 60 & echo $! > '\(rig.file("grandchild").path)'; wait ) &\n/bin/sleep 60 &\necho $! > '\(rig.file("child").path)'\nwait"
            }
            let task = rig.start()
            let script = await rig.pids(["script"])
            guard script.count == 1 else {
                task.cancel()
                Issue.record("instrument fault (seed \(seed), round \(round)): the script never wrote its pid")
                continue
            }
            // From the moment it runs to well after it has started its children.
            try await Task.sleep(for: .milliseconds(rng.int(0...400)))
            task.cancel()
            let result = await task.value
            #expect(result == .failure(.stopped), "clause 7.3 (seed \(seed), round \(round)): expected the run to say it was stopped (.stopped), got \(result)")
            // Whatever pids were written by now: none may still run once the run has said so.
            let known = await rig.pids(["script", "child", "grandchild"], seconds: 0.3)
            let left = await rig.stillRunning(known, within: 1.5)
            #expect(left.isEmpty, "clause 7.3 (seed \(seed), round \(round)): expected nothing still running after the run was stopped, still running: \(left) (\(known))")
        }
    }

    // clear-clause: evidence#7.3
    @Test("evidence#7.3: a run that ends by itself isn't stopped, and cancelling after it ended changes nothing")
    func notStoppedWhenFinished() async throws {
        let rig = Rig { _ in "echo done" }
        let task = rig.start()
        let result = await task.value
        task.cancel()
        #expect(result == .success(EvidenceClearRun(status: 0, output: "done\n")), "clause 7.3: expected a run that ended by itself to give its result, got \(result)")
        // A later run, in a task that isn't cancelled, still works.
        let again = await runResult(rig.runner, [], in: rig.project.root)
        #expect(again == .success(EvidenceClearRun(status: 0, output: "done\n")), "clause 7.3: expected a later run to give its result, got \(again)")
    }
}
