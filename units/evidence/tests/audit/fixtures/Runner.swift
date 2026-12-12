import Foundation
import EvidenceContract
import Evidence

/// A user defaults suite of its own, in a temporary folder of its own (never `~/Library/Preferences`, never
/// `UserDefaults.standard`), removed when the value goes away.
final class TestDefaults {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("clear-audit-defaults-\(UUID().uuidString)", isDirectory: true)
    let name: String
    let defaults: UserDefaults

    init() {
        try! FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        name = dir.appendingPathComponent("suite").path
        defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
    }

    deinit {
        UserDefaults(suiteName: name)?.removePersistentDomain(forName: name)
        try? FileManager.default.removeItem(at: dir)
    }

    func runner() -> any EvidenceClearRunning { EvidenceUnit.makeClearRunner(defaults: defaults) }
}

/// The path as `realpath(3)` gives it: links resolved, no `/` at the end.
func realPath(_ path: String) -> String {
    var buffer = [CChar](repeating: 0, count: Int(PATH_MAX) + 1)
    guard realpath(path, &buffer) != nil else { return path }
    return String(decoding: buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
}

/// A temporary folder for folders, links and files that a test makes around its projects; removed when it goes away.
final class Scratch {
    let root: URL

    init() {
        root = FileManager.default.temporaryDirectory.appendingPathComponent("evidence-audit-runner-\(UUID().uuidString)", isDirectory: true)
        try! FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    deinit { try? FileManager.default.removeItem(at: root) }

    func url(_ name: String) -> URL { root.appendingPathComponent(name) }

    @discardableResult
    func folder(_ name: String) -> URL {
        let url = url(name)
        try! FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    func link(_ name: String, to target: URL) {
        try! FileManager.default.createSymbolicLink(at: url(name), withDestinationURL: target)
    }

    func exists(_ name: String) -> Bool { FileManager.default.fileExists(atPath: url(name).path) }
}

extension Project {
    var clearPath: String { "clear/bin/clear" }

    /// Writes `clear/bin/clear` as an executable script (`#!/bin/sh` and the body), permissions 0o755.
    func writeClear(_ body: String, mode: Int = 0o755) {
        write(clearPath, "#!/bin/sh\n" + body + "\n")
        try! FileManager.default.setAttributes([.posixPermissions: mode], ofItemAtPath: url(clearPath).path)
    }
}

/// What a run gave: the run, or the error.
func runResult(_ runner: any EvidenceClearRunning, _ arguments: [String], in folder: URL) async -> Result<EvidenceClearRun, EvidenceError> {
    do { return .success(try await runner.run(arguments, in: folder)) } catch { return .failure(error) }
}

/// Whether a process with this pid exists (a zombie counts, as for `kill(pid, 0)`).
nonisolated func processExists(_ pid: Int32) -> Bool { kill(pid, 0) == 0 || errno != ESRCH }

/// Kills, by pid, whatever of the recorded processes is left, when it goes away (or when asked), so that no test leaves a process
/// running, even when it fails.
nonisolated final class PidCleanup: @unchecked Sendable {
    private let lock = NSLock()
    private var pids: Set<Int32> = []

    func add(_ pid: Int32) { lock.lock(); pids.insert(pid); lock.unlock() }

    func killAll() {
        lock.lock()
        let all = pids
        lock.unlock()
        for pid in all where pid > 1 && processExists(pid) { kill(pid, SIGKILL) }
    }

    deinit { killAll() }
}

/// A pid a script wrote to a file, once it has.
func readPid(_ url: URL) -> Int32? {
    guard let data = try? Data(contentsOf: url), let text = String(data: data, encoding: .utf8) else { return nil }
    return Int32(text.trimmingCharacters(in: .whitespacesAndNewlines))
}

/// Polls `condition` until it holds or `seconds` pass; true if it held.
func poll(seconds: Double, _ condition: () -> Bool) async -> Bool {
    let end = ContinuousClock.now.advanced(by: .seconds(seconds))
    while ContinuousClock.now < end {
        if condition() { return true }
        try? await Task.sleep(for: .milliseconds(20))
    }
    return condition()
}

/// Splits a duration into seconds.
func seconds(_ duration: Duration) -> Double {
    Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
}
