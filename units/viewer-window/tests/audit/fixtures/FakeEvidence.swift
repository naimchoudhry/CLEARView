import Foundation
import Synchronization
import EvidenceContract

/// An evidence reader under the test's control (viewer-window, Requirement 15): answers the index and each file with
/// what the test chose, counts and records every reading, and can hold an index reading back until the test releases
/// it. Unless the test chose otherwise, a file reads as `text of <path>` and uses nothing.
nonisolated final class FakeEvidence: EvidenceReading {
    struct FileCall: Equatable, Sendable {
        let path: String
        let folder: String
    }

    private struct State {
        var index: Result<EvidenceIndex, EvidenceError>
        var files: [String: Result<EvidenceFile, EvidenceError>] = [:]
        var indexFolders: [String] = []
        var fileCalls: [FileCall] = []
        var holdingIndex = false
        var holdingFiles = false
        var heldFiles: [CheckedContinuation<Void, Never>?] = []
        var waiters: [CheckedContinuation<Void, Never>] = []
        var tasks: Result<EvidenceTaskList?, EvidenceError> = .success(nil)
        var taskFolders: [String] = []
        var holdingTasks = false
        var taskWaiters: [CheckedContinuation<Void, Never>] = []
        var logs: [EventLog] = []
        var holdsRepository = true
        var repositoryFolders: [String] = []
        var taskReadingsAtQuestion: [Int] = []
        var capabilitiesAnswer: EvidenceCapabilities?
        var capabilityReadings: [CapabilityReading] = []
    }

    /// What the Viewer gave `capabilities(status:output:)`: the status and the output of a run of `capabilities`.
    struct CapabilityReading: Equatable, Sendable {
        let status: Int32
        let output: String
    }

    private let state: Mutex<State>

    init(index: EvidenceIndex = EvidenceIndex(specs: [], records: .read)) {
        state = Mutex(State(index: .success(index)))
    }

    /// What the next index reading answers (a held one answers with what is set when it is released).
    func setIndex(_ result: Result<EvidenceIndex, EvidenceError>) { state.withLock { $0.index = result } }
    func setIndex(_ index: EvidenceIndex) { setIndex(.success(index)) }

    /// What the next reading of the remaining tasks list answers: a list, no list (nil, the default) or an error (a held
    /// reading answers with what is set when it is released).
    func setTasks(_ result: Result<EvidenceTaskList?, EvidenceError>) { state.withLock { $0.tasks = result } }
    func setTasks(_ list: EvidenceTaskList?) { setTasks(.success(list)) }

    /// What every reading of what a run of `capabilities` printed answers from now on (evidence#8.1), whatever it was given:
    /// the answer chosen, or, for nil (the default), what the fake reads from it itself: status 0 and an object with
    /// `format` 1 and `subcommands` an array of strings list those strings; any other status lists nothing; anything else
    /// else can't be read.
    func setCapabilities(_ answer: EvidenceCapabilities?) { state.withLock { $0.capabilitiesAnswer = answer } }

    /// What the Viewer gave `capabilities(status:output:)`, in order: its status and output.
    var capabilityReadings: [CapabilityReading] { state.withLock { $0.capabilityReadings } }

    /// Whether the folder holds a git repository, as the next questions (evidence#6.4) are answered: true unless the test
    /// says otherwise.
    func setHoldsRepository(_ holds: Bool) { state.withLock { $0.holdsRepository = holds } }

    /// The folders' paths the reader was asked about (`holdsRepository(_:)`), in order, and, for each question, how many
    /// readings of the tasks list had begun when it was asked.
    var repositoryQuestions: [String] { state.withLock { $0.repositoryFolders } }
    var taskReadingsAtQuestions: [Int] { state.withLock { $0.taskReadingsAtQuestion } }

    /// Records each reading of the tasks list, as "read", in `log`, once it has been let go.
    func log(to log: EventLog) { state.withLock { $0.logs.append(log) } }

    /// Task-list readings made from now on wait until `releaseTasks()`.
    func holdTasks() { state.withLock { $0.holdingTasks = true } }

    func releaseTasks() {
        let resumed: [CheckedContinuation<Void, Never>] = state.withLock { s in
            s.holdingTasks = false
            let waiting = s.taskWaiters
            s.taskWaiters = []
            return waiting
        }
        for continuation in resumed { continuation.resume() }
    }

    /// How many times the tasks list was read, and the folders' paths it was read for, in order.
    var taskReadings: Int { state.withLock { $0.taskFolders.count } }
    var taskFolders: [String] { state.withLock { $0.taskFolders } }

    func setFile(_ path: String, _ result: Result<EvidenceFile, EvidenceError>) {
        state.withLock { $0.files[path] = result }
    }

    /// Index readings made from now on wait until `releaseIndex()`.
    func holdIndex() { state.withLock { $0.holdingIndex = true } }

    func releaseIndex() {
        let resumed: [CheckedContinuation<Void, Never>] = state.withLock { s in
            s.holdingIndex = false
            let waiting = s.waiters
            s.waiters = []
            return waiting
        }
        for continuation in resumed { continuation.resume() }
    }

    /// File readings made from now on wait until released, each on its own: `heldFileReadings` counts those waiting, and
    /// `releaseFileReading(at:)` lets the nth held reading (from 0, in the order they began) go on.
    func holdFiles() { state.withLock { $0.holdingFiles = true } }
    var heldFileReadings: Int { state.withLock { $0.heldFiles.count } }

    func releaseFileReading(at index: Int) {
        let continuation: CheckedContinuation<Void, Never>? = state.withLock { s in
            guard s.heldFiles.indices.contains(index) else { return nil }
            let held = s.heldFiles[index]
            s.heldFiles[index] = nil
            return held
        }
        continuation?.resume()
    }

    /// Stops holding, and lets every reading still waiting go on.
    func releaseAllFiles() {
        let waiting: [CheckedContinuation<Void, Never>] = state.withLock { s in
            s.holdingFiles = false
            let all = s.heldFiles.compactMap { $0 }
            s.heldFiles = s.heldFiles.map { _ in nil }
            return all
        }
        for continuation in waiting { continuation.resume() }
    }

    /// How many times the index was read, and the folders' paths it was read for, in order.
    var indexReadings: Int { state.withLock { $0.indexFolders.count } }
    var indexFolders: [String] { state.withLock { $0.indexFolders } }
    var fileCalls: [FileCall] { state.withLock { $0.fileCalls } }
    func fileReadings(_ path: String) -> Int { state.withLock { $0.fileCalls.filter { $0.path == path }.count } }

    func index(of folder: URL) async throws(EvidenceError) -> EvidenceIndex {
        state.withLock { $0.indexFolders.append(folder.path) }
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            let mustWait: Bool = state.withLock { s in
                if s.holdingIndex {
                    s.waiters.append(continuation)
                    return true
                }
                return false
            }
            if !mustWait { continuation.resume() }
        }
        let result: Result<EvidenceIndex, EvidenceError> = state.withLock { $0.index }
        return try result.get()
    }

    func capabilities(status: Int32, output: String) -> EvidenceCapabilities {
        let chosen: EvidenceCapabilities? = state.withLock { s in
            s.capabilityReadings.append(CapabilityReading(status: status, output: output))
            return s.capabilitiesAnswer
        }
        if let chosen { return chosen }
        guard status == 0 else { return .listsNothing }
        guard let data = output.data(using: .utf8),
              let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              (object["format"] as? NSNumber)?.intValue == 1, let names = object["subcommands"] as? [String] else {
            return .unreadable("The fake reader couldn't read \(output.debugDescription) as format 1")
        }
        return .lists(names)
    }

    func holdsRepository(_ folder: URL) async -> Bool {
        state.withLock { s in
            s.repositoryFolders.append(folder.path)
            s.taskReadingsAtQuestion.append(s.taskFolders.count)
            return s.holdsRepository
        }
    }

    func tasks(of folder: URL) async throws(EvidenceError) -> EvidenceTaskList? {
        state.withLock { $0.taskFolders.append(folder.path) }
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            let mustWait: Bool = state.withLock { s in
                if s.holdingTasks {
                    s.taskWaiters.append(continuation)
                    return true
                }
                return false
            }
            if !mustWait { continuation.resume() }
        }
        let (result, logs): (Result<EvidenceTaskList?, EvidenceError>, [EventLog]) = state.withLock { ($0.tasks, $0.logs) }
        for log in logs { log.add("read") }
        return try result.get()
    }

    func file(_ relativePath: String, in folder: URL) async throws(EvidenceError) -> EvidenceFile {
        state.withLock { $0.fileCalls.append(FileCall(path: relativePath, folder: folder.path)) }
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            let hold: Bool = state.withLock { s in
                if s.holdingFiles { s.heldFiles.append(continuation); return true }
                return false
            }
            if !hold { continuation.resume() }
        }
        let result: Result<EvidenceFile, EvidenceError> = state.withLock { s in
            return s.files[relativePath] ?? .success(EvidenceFile(path: relativePath, text: "text of \(relativePath)", uses: []))
        }
        return try result.get()
    }
}
