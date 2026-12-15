// clear-implements: viewer-window#5.11
// clear-implements: viewer-window#10.4
// clear-implements: viewer-window#15.1
// clear-implements: viewer-window#16.5
// clear-implements: viewer-window#16.16
// clear-implements: viewer-window#16.17
// clear-implements: viewer-window#16.20
// clear-implements: viewer-window#18.6
// clear-implements: viewer-window#18.8
import EvidenceContract
import Foundation
import MarkdownViewContract
import ProjectFilesContract
import ViewerWindowContract

/// The Tasks section: the project's remaining tasks list, read and watched while it shows, and what a task is about
/// shown in a tab.
extension ViewerModel {
    @discardableResult func showTask(_ task: EvidenceTask) -> Task<Void, Never> {
        guard currentIndex != nil, let target = taskTarget(task) else { return Task {} }
        reveal(target)
        return showInCurrentTab(target.shown)
    }

    @discardableResult func openTaskInNewTab(_ task: EvidenceTask) -> Task<Void, Never> {
        guard currentIndex != nil, let target = taskTarget(task) else { return Task {} }
        reveal(target)
        return openInNewTab(target.shown)
    }

    @discardableResult func openTaskInNewTabFromDoubleClick(_ task: EvidenceTask) -> Task<Void, Never> {
        guard currentIndex != nil, let target = taskTarget(task) else { return Task {} }
        reveal(target)
        return openInNewTabFromDoubleClick(target.shown)
    }

    /// What a task shows: for a clause, its spec's `requirements.md` with `[<id>]` found, as a clause of the Evidence
    /// list shows it; else the listed file or folder at its path, as a link to it shows it; else its spec's
    /// `requirements.md`, with the sidebar on the Evidence list and the spec's row open (16.5). Nil when it names
    /// nothing the tree lists, and while the section shows the main checkout's, for reading (18.8).
    private func taskTarget(_ task: EvidenceTask) -> TaskTarget? {
        guard isCLEARProject else { return nil }
        if let spec = task.spec, let clause = task.clause, let file = specRequirementsFile(spec) {
            return TaskTarget(shown: EvidenceTarget(item: .file(file), search: MarkdownFindSearch(query: "[\(clause)]")))
        }
        if let path = task.path, let item = listedItem(path) {
            return TaskTarget(shown: EvidenceTarget(item: item, search: nil), linkedPath: path)
        }
        if let spec = task.spec, let file = specRequirementsFile(spec) {
            return TaskTarget(shown: EvidenceTarget(item: .file(file), search: nil), evidenceSpec: spec)
        }
        return nil
    }

    /// Opens the folders that hold a task's file or folder, as a link does (5.11), or moves the sidebar to the
    /// Evidence list with the task's spec open (15.1).
    private func reveal(_ target: TaskTarget) {
        if let path = target.linkedPath {
            expandedFolders.formUnion(Self.folders(holding: path))
        }
        if let spec = target.evidenceSpec {
            sidebarMode = .evidence
            expandedEvidence.insert(spec)
        }
    }

    /// A spec's `requirements.md`: from the evidence index read last, or else the listed one in a folder of `specs`
    /// named after the spec, the last in path order where two are, as the evidence reader finds specs (evidence#1.1).
    private func specRequirementsFile(_ spec: String) -> ProjectFile? {
        if let file = requirementsFile(of: spec) {
            return file
        }
        return listedFiles.values
            .filter { file in
                let names = file.relativePath.split(separator: "/")
                return names.count >= 3 && names.first == "specs" && names.last == "requirements.md"
                    && names[names.count - 2] == spec
            }
            .max { lhs, rhs in
                lhs.relativePath.split(separator: "/").lexicographicallyPrecedes(rhs.relativePath.split(separator: "/")) {
                    $0.utf8.lexicographicallyPrecedes($1.utf8)
                }
            }
    }

    /// Reads the opened project's remaining tasks list, or its main checkout's (18.6), showing that it is reading only
    /// until it has first been read, and then what it read last until the newest reading is in; in a folder with no git
    /// repository, it reads no list, and stops what runs and drops what waits (16.20, 16.16).
    @discardableResult func readTasks() -> Task<Void, Never> {
        guard !hasClosed, let folder = sectionsFolder else { return Task {} }
        tasksTask?.cancel()
        tasksNumber += 1
        let number = tasksNumber
        if tasks == .notRead {
            tasks = .reading
        }
        let task = Task {
            let read: ViewerTasks
            if await evidenceReader.holdsRepository(folder) {
                do throws(EvidenceError) {
                    read = try await evidenceReader.tasks(of: folder).map(ViewerTasks.read) ?? .noList
                } catch {
                    read = .failed(ViewerMessages.cantReadTasks(error))
                }
            } else {
                read = .noRepository
            }
            guard number == tasksNumber else { return }
            tasks = read
            if read == .noRepository {
                // Nothing may run in it, so what runs stops, and what waits and its question go, as when another
                // folder opens (16.16).
                stopClearRuns()
            }
        }
        tasksTask = task
        return task
    }

    /// Watches the project's `clear/todo.json` while the sidebar shows Tasks, and only then, reading the list again
    /// each time it changes (16.16).
    func watchTasksWhileShown() {
        var url: URL?
        if !hasClosed, sidebarMode == .tasks, let folder = sectionsFolder {
            url = folder.appending(path: "clear/todo.json", directoryHint: .notDirectory)
        }
        guard url != tasksWatchedURL else { return }
        tasksWatchTask?.cancel()
        tasksWatchTask = nil
        tasksWatchedURL = url
        guard let url else { return }
        let changes = watcher.changes(of: url)
        tasksWatchTask = Task { [weak self] in
            for await _ in changes {
                guard let self, !Task.isCancelled, sidebarMode == .tasks else { return }
                await readTasks().value
            }
        }
    }

    /// Drops the list read for the tree that was open, any reading still under way, the watch of its file, and whether
    /// a refresh there failed (16.16).
    func forgetTasks() {
        tasksTask?.cancel()
        tasksTask = nil
        tasksNumber += 1
        tasks = .notRead
        lastRefreshFailed = false
        clearCapabilities = nil
        clearCapabilitiesFailure = nil
        tasksLack = nil
        watchTasksWhileShown()
    }

    /// Reads the list, as choosing Tasks, opening a project and making the window key do, and then refreshes it when it
    /// is out of date or there is none, the project is allowed, no refresh runs or waits already, and none has ended
    /// with its alert since one last succeeded (16.16). The task finishes once the list has been read, and refreshed
    /// and read again if it was.
    @discardableResult func readTasksAndRefreshIfNeeded() -> Task<Void, Never> {
        let reading = readTasks()
        return Task { [weak self] in
            await reading.value
            // The main checkout's list is for reading: nothing runs for it here (18.8).
            guard let self, !hasClosed, sidebarMode == .tasks, case .open(let tree) = state, isCLEARProject,
                  !isRefreshingTasks, !lastRefreshFailed, clear.isAllowed(tree.root) else { return }
            switch tasks {
            case .noList: break
            case .read(let list) where list.isOutOfDate: break
            default: return
            }
            await enqueue(.refresh, in: tree.root).value
        }
    }
}

/// What a task shows, and where the sidebar shows it: the listed path whose folders open, or the spec whose row of
/// the Evidence list opens (16.5).
private struct TaskTarget {
    let shown: EvidenceTarget
    var linkedPath: String?
    var evidenceSpec: String?
}
