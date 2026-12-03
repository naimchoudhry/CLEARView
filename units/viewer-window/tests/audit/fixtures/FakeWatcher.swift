import Foundation
import Synchronization
import ProjectFilesContract

/// A file watcher under the test's control: records each `changes(of:)` call by URL path, records when each returned
/// sequence ends, and lets a test yield a report for a URL.
nonisolated final class FakeWatcher: ProjectFileWatching {
    private struct Sequence {
        let path: String
        let continuation: AsyncStream<Void>.Continuation
        var ended = false
    }

    private struct State {
        var sequences: [Int: Sequence] = [:]
        var nextID = 0
        var calls: [String] = []
    }

    private let state = Mutex(State())

    func changes(of url: URL) -> AsyncStream<Void> {
        let path = url.path
        return AsyncStream<Void> { continuation in
            let id: Int = state.withLock { s in
                let id = s.nextID
                s.nextID += 1
                s.calls.append(path)
                s.sequences[id] = Sequence(path: path, continuation: continuation)
                return id
            }
            continuation.onTermination = { [self] _ in
                state.withLock { s in s.sequences[id]?.ended = true }
            }
        }
    }

    /// Every URL path `changes(of:)` was called with, in order.
    var calls: [String] { state.withLock { $0.calls } }
    func callCount(_ url: URL) -> Int { state.withLock { $0.calls.filter { $0 == url.path }.count } }

    /// The paths that have a sequence that hasn't ended.
    var watchedPaths: Set<String> {
        state.withLock { s in Set(s.sequences.values.filter { !$0.ended }.map(\.path)) }
    }

    /// How many sequences for `url` haven't ended.
    func liveCount(_ url: URL) -> Int {
        state.withLock { s in s.sequences.values.filter { !$0.ended && $0.path == url.path }.count }
    }

    /// How many sequences for `url` have ended.
    func endedCount(_ url: URL) -> Int {
        state.withLock { s in s.sequences.values.filter { $0.ended && $0.path == url.path }.count }
    }

    /// Yields one report to every sequence for `url` that hasn't ended; returns how many got it.
    @discardableResult
    func report(_ url: URL) -> Int {
        let live: [AsyncStream<Void>.Continuation] = state.withLock { s in
            s.sequences.values.filter { !$0.ended && $0.path == url.path }.map(\.continuation)
        }
        for continuation in live { continuation.yield(()) }
        return live.count
    }
}
