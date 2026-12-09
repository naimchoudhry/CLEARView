// clear-implements: evidence#7.1
// clear-implements: evidence#7.2
// clear-implements: evidence#7.3
import Darwin
import EvidenceContract
import Foundation

/// Runs a CLEAR project's own `clear/bin/clear`, only in a folder the person allows, and keeps those folders in its
/// user defaults (evidence, Requirement 7). It is the only part of the app that starts a program.
nonisolated final class ClearRunner: EvidenceClearRunning, @unchecked Sendable {
    /// Where the allowed folders are kept (evidence#7.1).
    static let key = "ClearAllowedFolders"
    /// How long a stopped run has to end after SIGTERM before its process group is sent SIGKILL (evidence#7.3).
    static let grace: Duration = .seconds(5)

    /// Safe to use from any thread, as UserDefaults is.
    private let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    func isAllowed(_ folder: URL) -> Bool {
        allowedPaths.contains(Self.resolvedPath(folder))
    }

    func setAllowed(_ allowed: Bool, for folder: URL) {
        let path = Self.resolvedPath(folder)
        var paths = allowedPaths.filter { $0 != path }
        if allowed {
            paths.append(path)
        }
        defaults.set(paths, forKey: Self.key)
    }

    func run(_ arguments: [String], in folder: URL) async throws(EvidenceError) -> EvidenceClearRun {
        guard isAllowed(folder) else { throw .notAllowed }
        let folderPath = Self.resolvedPath(folder)
        let tool = folderPath + "/clear/bin/clear"
        // Neither the script nor the folders that hold it may be a link, so that only a file in the project runs.
        guard Self.isEntry(folderPath + "/clear", S_IFDIR), Self.isEntry(folderPath + "/clear/bin", S_IFDIR),
              Self.isEntry(tool, S_IFREG) else { throw .noClearCommand }
        return try await Self.execute(tool, arguments, in: folderPath)
    }

    private var allowedPaths: [String] {
        defaults.stringArray(forKey: Self.key) ?? []
    }

    /// Whether `path` is an entry of the kind `type`, itself and not a link to one (evidence#7.2).
    private static func isEntry(_ path: String, _ type: mode_t) -> Bool {
        var info = stat()
        return lstat(path, &info) == 0 && info.st_mode & S_IFMT == type
    }

    /// `folder`'s path with links resolved and no `/` at the end, as allowed folders are kept (evidence#7.1). A folder
    /// that doesn't exist keeps the names below the nearest folder above it that does, which is resolved.
    static func resolvedPath(_ folder: URL) -> String {
        var url = folder.standardizedFileURL
        var names: [String] = []
        while true {
            if let real = realpath(url.path(percentEncoded: false), nil) {
                defer { free(real) }
                return names.reversed().reduce(String(cString: real)) { path, name in
                    path == "/" ? "/" + name : path + "/" + name
                }
            }
            let parent = url.deletingLastPathComponent()
            guard parent.path(percentEncoded: false) != url.path(percentEncoded: false) else { break }
            names.append(url.lastPathComponent)
            url = parent
        }
        let path = folder.standardizedFileURL.path(percentEncoded: false)
        return path.count > 1 && path.hasSuffix("/") ? String(path.dropLast()) : path
    }

    /// Starts `tool` with `arguments` in `folder`, in a process group of its own, with its standard output and error
    /// on one pipe and no input, and waits for it to end; or, if the calling task is cancelled first, stops it
    /// (evidence#7.2, #7.3). Off the caller's actor, as it reads what the program writes until it ends.
    @concurrent
    private static func execute(_ tool: String, _ arguments: [String],
                                in folder: String) async throws(EvidenceError) -> EvidenceClearRun {
        var ends: [Int32] = [0, 0]
        guard pipe(&ends) == 0 else { throw .couldNotRun(String(cString: strerror(errno))) }
        let (readEnd, writeEnd) = (ends[0], ends[1])
        defer { close(readEnd) }

        var actions: posix_spawn_file_actions_t?
        posix_spawn_file_actions_init(&actions)
        defer { posix_spawn_file_actions_destroy(&actions) }
        posix_spawn_file_actions_addopen(&actions, 0, "/dev/null", O_RDONLY, 0)
        posix_spawn_file_actions_adddup2(&actions, writeEnd, 1)
        posix_spawn_file_actions_adddup2(&actions, writeEnd, 2)
        posix_spawn_file_actions_addchdir_np(&actions, folder)

        var attributes: posix_spawnattr_t?
        posix_spawnattr_init(&attributes)
        defer { posix_spawnattr_destroy(&attributes) }
        // A process group of its own, so that stopping it stops what it started (evidence#7.3); every signal at its
        // default and unblocked, and no file of the app's left open in it but the three above (evidence#7.2).
        posix_spawnattr_setflags(&attributes, Int16(POSIX_SPAWN_SETPGROUP | POSIX_SPAWN_SETSIGDEF
                                                        | POSIX_SPAWN_SETSIGMASK | POSIX_SPAWN_CLOEXEC_DEFAULT))
        posix_spawnattr_setpgroup(&attributes, 0)
        var every = sigset_t()
        sigfillset(&every)
        posix_spawnattr_setsigdefault(&attributes, &every)
        var none = sigset_t()
        sigemptyset(&none)
        posix_spawnattr_setsigmask(&attributes, &none)

        let argv: [UnsafeMutablePointer<CChar>?] = ([tool] + arguments).map { strdup($0) } + [nil]
        let environment = ProcessInfo.processInfo.environment.map { strdup("\($0.key)=\($0.value)") } + [nil]
        defer { (argv + environment).forEach { free($0) } }
        var pid: pid_t = 0
        let started = posix_spawn(&pid, tool, &actions, &attributes, argv, environment)
        close(writeEnd)
        guard started == 0 else { throw .couldNotRun(String(cString: strerror(started))) }

        _ = fcntl(readEnd, F_SETFL, fcntl(readEnd, F_GETFL) | O_NONBLOCK)
        var output: [UInt8] = []
        var buffer = [UInt8](repeating: 0, count: 65_536)
        var status: Int32 = 0
        var ended = false
        var pause: Duration = .milliseconds(5)
        while true {
            var read = false
            while true {
                let count = buffer.withUnsafeMutableBytes { Darwin.read(readEnd, $0.baseAddress, $0.count) }
                guard count > 0 else { break }
                output.append(contentsOf: buffer[..<count])
                read = true
            }
            if ended {
                break  // What it wrote before it ended has now been read.
            }
            let waited = waitpid(pid, &status, WNOHANG)
            if waited == pid || (waited == -1 && errno == ECHILD) {
                if waited == -1 {
                    status = 0xFF00  // Ended, but how isn't known: reported as the status 255.
                }
                ended = true
                continue
            }
            pause = read ? .milliseconds(5) : min(pause * 2, .milliseconds(100))
            do {
                try await Task.sleep(for: pause)
            } catch {
                await stop(pid)
                throw .stopped
            }
        }
        return EvidenceClearRun(status: exitStatus(status), output: text(output))
    }

    /// Stops a run: SIGTERM to its process group, and SIGKILL if the program or anything it started is still there 5
    /// seconds later; then waits until they have all ended (evidence#7.3). In a task of its own, which nothing cancels,
    /// so that it can wait after the calling task was cancelled.
    private static func stop(_ pid: pid_t) async {
        await Task.detached {
            kill(-pid, SIGTERM)
            let clock = ContinuousClock()
            let deadline = clock.now + grace
            var status: Int32 = 0
            var reaped = false
            var killed = false
            while true {
                if !reaped {
                    let waited = waitpid(pid, &status, WNOHANG)
                    reaped = waited == pid || (waited == -1 && errno == ECHILD)
                }
                if reaped && kill(-pid, 0) == -1 && errno == ESRCH {
                    return
                }
                if !killed && clock.now >= deadline {
                    kill(-pid, SIGKILL)
                    killed = true
                } else if killed && clock.now >= deadline + grace {
                    return  // SIGKILL can't be caught: what's left is only waiting to be reaped by its parent.
                }
                try? await Task.sleep(for: .milliseconds(20))
            }
        }.value
    }

    /// The exit status of a program that `waitpid` reports as `status`: its own, or 128 plus the signal that ended it
    /// (evidence#7.2).
    private static func exitStatus(_ status: Int32) -> Int32 {
        let signal = status & 0x7F
        return signal == 0 ? (status >> 8) & 0xFF : 128 + signal
    }

    /// `bytes` as UTF-8 text, with each maximal invalid sequence read as one U+FFFD, as a file is read
    /// (evidence#7.2, project-files#5.2).
    static func text(_ bytes: [UInt8]) -> String {
        String(decoding: bytes, as: UTF8.self)
    }
}
