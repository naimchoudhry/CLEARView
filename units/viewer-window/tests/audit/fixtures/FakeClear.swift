import Foundation
import Synchronization
import EvidenceContract

/// What happened, in order, across the fakes of one test (the clear runner's runs, the evidence reader's readings of the
/// tasks list).
nonisolated final class EventLog: Sendable {
    private let events = Mutex<[String]>([])
    func add(_ event: String) { events.withLock { $0.append(event) } }
    var all: [String] { events.withLock { $0 } }
    /// The last `count` events.
    func suffix(_ count: Int) -> [String] { Array(all.suffix(count)) }
}

/// A clear runner under the test's control (viewer-window, Requirements 16.16 and 16.8 to 16.10, 16.27, and 16.17). It runs no
/// program. It allows the folders the test chose, records each `setAllowed` call, and records each run's arguments and
/// folder in the order the runs began. A run gives what the test chose for its first argument (success with no output
/// unless said otherwise), and can be held until the test lets it go; a held run whose task is cancelled ends with
/// `EvidenceError.stopped`, as evidence#7.3 says.
///
/// Since CV-16 (16.17) the Viewer runs `capabilities` before each refresh's and each action's run. So that the tests of
/// 16.9, 16.10, 16.27 and 16.16, which are about the runs of `todo` and of actions, keep saying what they say, `runs`,
/// `arguments`, `runCount`, `finishedCount`, `stoppedRuns`, `release(at:)`, `holdEverything()` and the event log of
/// `log(to:)` are about the runs that are not `capabilities`; the `capabilities` runs are read with `everyRun`,
/// `everyArguments`, `capabilitiesRuns`, `capabilitiesStopped`, `holdCapabilities()` and the log of `logEverything(to:)`.
/// Unless the test chose otherwise a `capabilities` run exits with 2, as a command from before CLEAR 0.5 does, and so
/// lists nothing: the Viewer then runs what it was about to run, as before.
nonisolated final class FakeClear: EvidenceClearRunning {
    struct Run: Equatable, Sendable {
        let arguments: [String]
        let folder: String
        /// Whether the folder was allowed when the run was asked for.
        let allowedWhenAsked: Bool
    }

    struct AllowCall: Equatable, Sendable {
        let allowed: Bool
        let folder: String
    }

    private final class Hold: Sendable {
        private struct State {
            var continuation: CheckedContinuation<Void, Never>?
            var done = false
        }
        private let state = Mutex(State())

        func wait() async {
            await withTaskCancellationHandler {
                await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                    let now: Bool = state.withLock { s in
                        if s.done { return true }
                        s.continuation = continuation
                        return false
                    }
                    if now { continuation.resume() }
                }
            } onCancel: {
                finish()
            }
        }

        func finish() {
            let continuation: CheckedContinuation<Void, Never>? = state.withLock { s in
                s.done = true
                let c = s.continuation
                s.continuation = nil
                return c
            }
            continuation?.resume()
        }
    }

    private struct State {
        var allowed: Set<String>
        var allowCalls: [AllowCall] = []
        var runs: [Run] = []
        var holds: [Hold?] = []
        var stopped: [Int] = []
        var finished: [Int] = []
        var results: [String: Result<EvidenceClearRun, EvidenceError>] = [:]
        var holding: Set<String> = []
        var holdingAll = false
        var active = 0
        var maxActive = 0
        var log: EventLog?
        var everyLog: EventLog?
        /// Every run, `capabilities` included, in the order the runs began.
        var every: [Run] = []
        var capabilitiesHolds: [Hold?] = []
        var capabilitiesStopped: [Int] = []
        var capabilitiesFinished = 0
        var holdingCapabilities = false
    }

    private let state: Mutex<State>

    /// A runner that allows exactly the folders at these paths.
    init(allowing paths: [String] = []) {
        state = Mutex(State(allowed: Set(paths)))
    }

    // MARK: Controls

    /// What a run whose first argument is `first` gives from now on; `nil` for the default (status 0, no output).
    func setResult(_ result: Result<EvidenceClearRun, EvidenceError>?, forFirstArgument first: String) {
        state.withLock { $0.results[first] = result }
    }

    func setRun(status: Int32, output: String, forFirstArgument first: String) {
        setResult(.success(EvidenceClearRun(status: status, output: output)), forFirstArgument: first)
    }

    func setError(_ error: EvidenceError, forFirstArgument first: String) {
        setResult(.failure(error), forFirstArgument: first)
    }

    /// Runs whose first argument is `first`, asked for from now on, wait until `release(at:)`, `releaseAll()` or their
    /// task's cancellation.
    func hold(_ first: String) { _ = state.withLock { $0.holding.insert(first) } }

    /// Every run that is not `capabilities`, asked for from now on, waits.
    func holdEverything() { state.withLock { $0.holdingAll = true } }

    /// The `capabilities` runs asked for from now on wait until `releaseCapabilities(at:)`, `releaseAll()` or their task's
    /// cancellation.
    func holdCapabilities() { state.withLock { $0.holdingCapabilities = true } }

    /// Lets the nth `capabilities` run (from 0, in the order they began) go on, if it is held.
    func releaseCapabilities(at index: Int) {
        let hold: Hold? = state.withLock { s in s.capabilitiesHolds.indices.contains(index) ? s.capabilitiesHolds[index] : nil }
        hold?.finish()
    }

    /// What `capabilities` prints from now on: the status 0 and the JSON object CLEAR 0.5's command prints, listing
    /// `subcommands`.
    func setCapabilities(_ subcommands: [String]) {
        let list = subcommands.map { "\"\($0)\"" }.joined(separator: ", ")
        setRun(status: 0, output: "{\"format\": 1, \"clear\": \"0.5\", \"command\": \"0.5.0\", \"subcommands\": [\(list)], \"checks\": [], \"report_only\": []}\n",
               forFirstArgument: "capabilities")
    }

    /// `capabilities` exits with 2, as the default, as a command from before CLEAR 0.5 does.
    func setNoCapabilities() { setResult(nil, forFirstArgument: "capabilities") }

    /// Lets the nth run (from 0, in the order the runs began) go on, if it is held.
    func release(at index: Int) {
        let hold: Hold? = state.withLock { s in s.holds.indices.contains(index) ? s.holds[index] : nil }
        hold?.finish()
    }

    /// Stops holding, and lets every held run go on.
    func releaseAll() {
        let holds: [Hold] = state.withLock { s in
            s.holding = []
            s.holdingAll = false
            s.holdingCapabilities = false
            return s.holds.compactMap { $0 } + s.capabilitiesHolds.compactMap { $0 }
        }
        for hold in holds { hold.finish() }
    }

    /// Records each run that is not `capabilities`, as "start: <arguments>" and "end: <arguments>".
    func log(to log: EventLog) { state.withLock { $0.log = log } }

    /// Records every run, `capabilities` included, in the same words.
    func logEverything(to log: EventLog) { state.withLock { $0.everyLog = log } }

    func allow(_ path: String, _ allowed: Bool = true) {
        state.withLock { s in
            if allowed { s.allowed.insert(path) } else { s.allowed.remove(path) }
        }
    }

    // MARK: Records

    var runs: [Run] { state.withLock { $0.runs } }
    /// The arguments of each run, in order.
    var arguments: [[String]] { state.withLock { $0.runs.map(\.arguments) } }
    var allowCalls: [AllowCall] { state.withLock { $0.allowCalls } }
    /// How many runs began and how many ended (by a result or by `.stopped`).
    var runCount: Int { state.withLock { $0.runs.count } }
    var finishedCount: Int { state.withLock { $0.finished.count } }
    /// The runs (by their index) that ended with `.stopped`.
    var stoppedRuns: [Int] { state.withLock { $0.stopped } }
    /// The most runs that were under way at once.
    var maxActive: Int { state.withLock { $0.maxActive } }
    var activeCount: Int { state.withLock { $0.active } }
    func allowedPaths() -> Set<String> { state.withLock { $0.allowed } }

    /// Every run, `capabilities` included, in the order the runs began (16.17).
    var everyRun: [Run] { state.withLock { $0.every } }
    var everyArguments: [[String]] { state.withLock { $0.every.map(\.arguments) } }
    /// The `capabilities` runs, and how many began and ended.
    var capabilitiesRuns: [Run] { state.withLock { $0.every.filter { $0.arguments == ["capabilities"] } } }
    var capabilitiesCount: Int { state.withLock { $0.every.filter { $0.arguments == ["capabilities"] }.count } }
    var capabilitiesFinishedCount: Int { state.withLock { $0.capabilitiesFinished } }
    /// The `capabilities` runs (by their index among them) that ended with `.stopped`.
    var capabilitiesStopped: [Int] { state.withLock { $0.capabilitiesStopped } }

    // MARK: EvidenceClearRunning

    func isAllowed(_ folder: URL) -> Bool { state.withLock { $0.allowed.contains(folder.path) } }

    func setAllowed(_ allowed: Bool, for folder: URL) {
        state.withLock { s in
            s.allowCalls.append(AllowCall(allowed: allowed, folder: folder.path))
            if allowed { s.allowed.insert(folder.path) } else { s.allowed.remove(folder.path) }
        }
    }

    func run(_ arguments: [String], in folder: URL) async throws(EvidenceError) -> EvidenceClearRun {
        if arguments == ["capabilities"] { return try await runCapabilities(in: folder) }
        let first = arguments.first ?? ""
        let (index, hold, result, log, everyLog): (Int, Hold?, Result<EvidenceClearRun, EvidenceError>, EventLog?, EventLog?) = state.withLock { s in
            let index = s.runs.count
            let run = Run(arguments: arguments, folder: folder.path, allowedWhenAsked: s.allowed.contains(folder.path))
            s.runs.append(run)
            s.every.append(run)
            s.active += 1
            s.maxActive = max(s.maxActive, s.active)
            let hold: Hold? = (s.holdingAll || s.holding.contains(first)) ? Hold() : nil
            s.holds.append(hold)
            return (index, hold, s.results[first] ?? .success(EvidenceClearRun(status: 0, output: "")), s.log, s.everyLog)
        }
        log?.add("start: " + arguments.joined(separator: " "))
        everyLog?.add("start: " + arguments.joined(separator: " "))
        var wasStopped = false
        if let hold {
            await hold.wait()
            wasStopped = Task.isCancelled
        }
        state.withLock { s in
            s.active -= 1
            s.finished.append(index)
            if wasStopped { s.stopped.append(index) }
        }
        log?.add("end: " + arguments.joined(separator: " "))
        everyLog?.add("end: " + arguments.joined(separator: " "))
        if wasStopped { throw .stopped }
        return try result.get()
    }

    /// A run of `capabilities` (viewer-window#16.17): recorded among every run, and not among the others.
    private func runCapabilities(in folder: URL) async throws(EvidenceError) -> EvidenceClearRun {
        let (index, hold, result, everyLog): (Int, Hold?, Result<EvidenceClearRun, EvidenceError>, EventLog?) = state.withLock { s in
            let index = s.capabilitiesHolds.count
            s.every.append(Run(arguments: ["capabilities"], folder: folder.path, allowedWhenAsked: s.allowed.contains(folder.path)))
            s.active += 1
            s.maxActive = max(s.maxActive, s.active)
            let hold: Hold? = (s.holdingCapabilities || s.holding.contains("capabilities")) ? Hold() : nil
            s.capabilitiesHolds.append(hold)
            let fallback = EvidenceClearRun(status: 2, output: "clear: error: argument command: invalid choice: 'capabilities'")
            return (index, hold, s.results["capabilities"] ?? .success(fallback), s.everyLog)
        }
        everyLog?.add("start: capabilities")
        var wasStopped = false
        if let hold {
            await hold.wait()
            wasStopped = Task.isCancelled
        }
        state.withLock { s in
            s.active -= 1
            s.capabilitiesFinished += 1
            if wasStopped { s.capabilitiesStopped.append(index) }
        }
        everyLog?.add("end: capabilities")
        if wasStopped { throw .stopped }
        return try result.get()
    }
}
