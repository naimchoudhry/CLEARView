import Foundation
import Synchronization
import ProjectFilesContract

/// Shared behaviour of the fake scanner and reader: records the URLs asked for, answers with what the test chose,
/// can hold a call back until the test releases it, and notices cancellation of a held call.
nonisolated final class CallGate<Value: Sendable>: Sendable {
    private struct State {
        var results: [String: Result<Value, ProjectFilesError>] = [:]
        var held: Set<String> = []
        var waiters: [String: [CheckedContinuation<Void, Never>]] = [:]
        var calls: [String] = []
        var cancelled: [String] = []
        var finished: [String] = []
    }

    private let state = Mutex(State())
    private let fallback: @Sendable (URL) -> Result<Value, ProjectFilesError>

    init(fallback: @escaping @Sendable (URL) -> Result<Value, ProjectFilesError>) {
        self.fallback = fallback
    }

    private static func key(_ url: URL) -> String { url.path }

    /// What `url` answers with, from now on (a held call answers with what is set when it is released).
    func set(_ url: URL, _ result: Result<Value, ProjectFilesError>) {
        state.withLock { $0.results[Self.key(url)] = result }
    }

    /// Calls for `url` made from now on wait until `release(url)`.
    func hold(_ url: URL) {
        state.withLock { _ = $0.held.insert(Self.key(url)) }
    }

    func release(_ url: URL) {
        let key = Self.key(url)
        let resumed: [CheckedContinuation<Void, Never>] = state.withLock { s in
            s.held.remove(key)
            return s.waiters.removeValue(forKey: key) ?? []
        }
        for continuation in resumed { continuation.resume() }
    }

    /// Every URL path asked for, in order.
    var calls: [String] { state.withLock { $0.calls } }
    func callCount(_ url: URL) -> Int { state.withLock { $0.calls.filter { $0 == Self.key(url) }.count } }
    /// How many calls for `url` were cancelled while they ran.
    func cancelledCount(_ url: URL) -> Int { state.withLock { $0.cancelled.filter { $0 == Self.key(url) }.count } }
    func finishedCount(_ url: URL) -> Int { state.withLock { $0.finished.filter { $0 == Self.key(url) }.count } }

    func answer(_ url: URL) async throws(ProjectFilesError) -> Value {
        let key = Self.key(url)
        state.withLock { $0.calls.append(key) }
        await withTaskCancellationHandler {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                let mustResumeNow: Bool = state.withLock { s in
                    if s.held.contains(key) {
                        s.waiters[key, default: []].append(continuation)
                        return false
                    }
                    return true
                }
                if mustResumeNow { continuation.resume() }
            }
        } onCancel: {
            state.withLock { $0.cancelled.append(key) }
        }
        let result: Result<Value, ProjectFilesError> = state.withLock { s in
            s.finished.append(key)
            return s.results[key] ?? fallback(url)
        }
        return try result.get()
    }
}

nonisolated final class FakeScanner: ProjectScanning {
    let gate = CallGate<ProjectTree>(fallback: { _ in .failure(.notFound) })

    func scan(_ url: URL) async throws(ProjectFilesError) -> ProjectTree {
        try await gate.answer(url)
    }
}

nonisolated final class FakeReader: ProjectFileReading {
    /// Unless the test chose otherwise, a file reads as `text of <path>`.
    let gate = CallGate<String>(fallback: { url in .success("text of \(url.path)") })

    func read(_ url: URL) async throws(ProjectFilesError) -> String {
        try await gate.answer(url)
    }
}
