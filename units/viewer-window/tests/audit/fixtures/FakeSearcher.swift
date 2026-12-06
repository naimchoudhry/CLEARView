import Foundation
import Synchronization
import ProjectFilesContract

/// A project searcher under the test's control: records each call (the query and the listed files' relative paths),
/// answers with what the test chose for that query, can hold a call back until the test releases it, and notices
/// cancellation of a held call. A call is identified by its whole query, so "cat" and "cat" with Match Case differ.
nonisolated final class FakeSearcher: ProjectSearching {
    typealias Answer = Result<[ProjectSearchFileResult], ProjectSearchError>

    struct Call: Equatable, Sendable {
        let query: ProjectSearchQuery
        let paths: [String]
    }

    private struct State {
        var calls: [Call] = []
        var answers: [ProjectSearchQuery: Answer] = [:]
        var held: Set<ProjectSearchQuery> = []
        var waiters: [ProjectSearchQuery: [CheckedContinuation<Void, Never>]] = [:]
        var cancelled: [ProjectSearchQuery] = []
        var finished: [ProjectSearchQuery] = []
    }

    private let state = Mutex(State())
    private let fallbackBox = Mutex<@Sendable (ProjectSearchQuery, [ProjectFile]) -> Answer>({ _, _ in .success([]) })

    /// What queries with no answer chosen by `set` answer with (by default, no matches).
    func setFallback(_ fallback: @escaping @Sendable (ProjectSearchQuery, [ProjectFile]) -> Answer) {
        fallbackBox.withLock { $0 = fallback }
    }

    /// What `query` answers with, from now on (a held call answers with what is set when it is released).
    func set(_ query: ProjectSearchQuery, _ answer: Answer) {
        state.withLock { $0.answers[query] = answer }
    }

    /// Calls for `query` made from now on wait until `release(query)`.
    func hold(_ query: ProjectSearchQuery) {
        state.withLock { _ = $0.held.insert(query) }
    }

    func release(_ query: ProjectSearchQuery) {
        let resumed: [CheckedContinuation<Void, Never>] = state.withLock { s in
            s.held.remove(query)
            return s.waiters.removeValue(forKey: query) ?? []
        }
        for continuation in resumed { continuation.resume() }
    }

    var calls: [Call] { state.withLock { $0.calls } }
    func callCount(_ query: ProjectSearchQuery) -> Int { state.withLock { $0.calls.filter { $0.query == query }.count } }
    func cancelledCount(_ query: ProjectSearchQuery) -> Int { state.withLock { $0.cancelled.filter { $0 == query }.count } }
    var cancelledTotal: Int { state.withLock { $0.cancelled.count } }

    func search(_ query: ProjectSearchQuery, in files: [ProjectFile]) async throws(ProjectSearchError)
        -> [ProjectSearchFileResult] {
        state.withLock { $0.calls.append(Call(query: query, paths: files.map(\.relativePath))) }
        await withTaskCancellationHandler {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                let mustResumeNow: Bool = state.withLock { s in
                    if s.held.contains(query) {
                        s.waiters[query, default: []].append(continuation)
                        return false
                    }
                    return true
                }
                if mustResumeNow { continuation.resume() }
            }
        } onCancel: {
            state.withLock { $0.cancelled.append(query) }
        }
        let fallback = fallbackBox.withLock { $0 }
        let answer: Answer = state.withLock { s in
            s.finished.append(query)
            return s.answers[query] ?? fallback(query, files)
        }
        return try answer.get()
    }
}
