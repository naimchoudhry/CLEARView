// clear-implements: project-files#6.1
// clear-implements: project-files#6.2
// clear-implements: project-files#6.3
// clear-implements: project-files#7.1
import Foundation
import ProjectFilesContract

/// Watches a file by looking at it twice a second, in the task that iterates its changes and only while it does, so
/// cancelling that task stops the looking. Looking sees every change, whoever makes it and however it's made (written
/// in place, or a new file moved into its place).
nonisolated struct ProjectFileWatcher: ProjectFileWatching {
    /// Well inside the 2 seconds a change may take to be reported.
    static let interval: Duration = .milliseconds(500)

    func changes(of url: URL) -> AsyncStream<Void> {
        // The first look is taken now, so a change made as soon as this returns is still seen.
        let file = WatchedFile(path: url.path(percentEncoded: false))
        return AsyncStream(unfolding: { await file.nextChange() })
    }
}

/// A watched path and what it held at the last look. Only whether it changed matters, so changes made since the last
/// report, however many, are reported once.
private actor WatchedFile {
    private let path: String
    private var last: FileStamp

    init(path: String) {
        self.path = path
        last = FileStamp(path: path)
    }

    /// Returns once the path holds something else than at the last look, or nil once the iterating task is cancelled.
    func nextChange() async -> Void? {
        while !Task.isCancelled {
            let now = FileStamp(path: path)
            if now != last {
                last = now
                return ()
            }
            try? await Task.sleep(for: ProjectFileWatcher.interval, tolerance: .milliseconds(100))
        }
        return nil
    }
}

/// What a path holds: whether there's a file, which file it is, its size, and when it was last written. A file moved
/// into the path's place is another file, even with the same size and date.
nonisolated struct FileStamp: Equatable {
    var exists = false
    var device: dev_t = 0
    var inode: ino_t = 0
    var size: off_t = 0
    var modifiedSeconds = 0
    var modifiedNanoseconds = 0

    init(path: String) {
        var info = stat()
        guard stat(path, &info) == 0 else { return }
        exists = true
        device = info.st_dev
        inode = info.st_ino
        size = info.st_size
        modifiedSeconds = info.st_mtimespec.tv_sec
        modifiedNanoseconds = info.st_mtimespec.tv_nsec
    }
}
