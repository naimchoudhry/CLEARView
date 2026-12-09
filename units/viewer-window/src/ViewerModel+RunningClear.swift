// clear-implements: viewer-window#16.8
// clear-implements: viewer-window#16.9
// clear-implements: viewer-window#16.10
// clear-implements: viewer-window#16.11
// clear-implements: viewer-window#16.12
// clear-implements: viewer-window#16.13
// clear-implements: viewer-window#16.16
import EvidenceContract
import Foundation

/// Running the project's `clear/bin/clear`: asking whether the project is allowed, refreshing the list, and carrying
/// out a task's action, one run at a time.
extension ViewerModel {
    var isRefreshingTasks: Bool {
        refreshesUnderWay > 0
    }

    var isClearAllowed: Bool {
        _ = allowedChanges
        guard case .open(let tree) = state else { return false }
        return clear.isAllowed(tree.root)
    }

    func setClearAllowed(_ allowed: Bool) {
        guard !hasClosed, case .open(let tree) = state else { return }
        clear.setAllowed(allowed, for: tree.root)
        allowedChanges += 1
        if !allowed {
            // Don't Run This Project's clear: what runs stops and what waits goes, as when another folder opens (16.10).
            stopClearRuns()
        }
    }

    @discardableResult func refreshTasks() -> Task<Void, Never> {
        ask(.refresh)
    }

    @discardableResult func perform(_ action: EvidenceTaskAction, of task: EvidenceTask, note: String?)
        -> Task<Void, Never> {
        // An action of a kind the Viewer doesn't know is never offered, so it is never confirmed (16.8, 16.11).
        guard ViewerTaskLabels.actionTitle(action.kind) != nil else { return Task {} }
        var arguments = action.arguments
        if action.note != nil {
            // The note field's text goes last, and only one that the sheet's confirming button takes (16.12, 16.13).
            guard let note, ViewerTaskLabels.takesNote(note) else { return Task {} }
            arguments.append(note)
        }
        return ask(.action(task.id, arguments))
    }

    func stopRunningTask() {
        actionRun?.cancel()
    }

    @discardableResult func answerClearPermissionQuestion(allow: Bool) -> Task<Void, Never> {
        guard clearPermissionQuestion != nil else { return Task {} }
        clearPermissionQuestion = nil
        let asked = askedToRun
        askedToRun = []
        guard allow, !hasClosed, case .open(let tree) = state, isCLEARProject else { return Task {} }
        setClearAllowed(true)
        let runs = asked.map { enqueue($0, in: tree.root) }
        return Task {
            for run in runs {
                await run.value
            }
        }
    }

    /// Runs what was asked for in its turn once the project is allowed; until it is, asks whether to allow it, and
    /// runs nothing (16.10). In a folder that the reader last said holds no git repository, it neither asks nor runs
    /// (16.16).
    private func ask(_ request: ClearRequest) -> Task<Void, Never> {
        guard !hasClosed, case .open(let tree) = state, isCLEARProject, tasks != .noRepository else { return Task {} }
        guard clear.isAllowed(tree.root) else {
            askedToRun.append(request)
            clearPermissionQuestion = tree.root.lastPathComponent
            return Task {}
        }
        return enqueue(request, in: tree.root)
    }

    /// Puts a run of the project's `clear/bin/clear` after those asked for before it, so that one runs at a time, in
    /// the order they were asked for (16.13). A refresh joins the one that hasn't finished, if there is one.
    func enqueue(_ request: ClearRequest, in root: URL) -> Task<Void, Never> {
        if case .refresh = request, let refreshJob {
            return refreshJob.task
        }
        clearJobNumber += 1
        let number = clearJobNumber
        let generation = clearGeneration
        let previous = lastClearJob
        switch request {
        case .refresh: refreshesUnderWay += 1
        case .action(let id, _): waitingTasks.append(id)
        }
        let job = Task { [weak self] in
            await previous?.value
            guard let self, generation == clearGeneration, !Task.isCancelled else { return }
            switch request {
            case .refresh:
                await refresh(in: root)
                guard generation == clearGeneration else { return }
                refreshesUnderWay -= 1
                if refreshJob?.number == number {
                    refreshJob = nil
                }
            case .action(let id, let arguments):
                // The task waits once for each of its actions still to run.
                if let waiting = waitingTasks.firstIndex(of: id) {
                    waitingTasks.remove(at: waiting)
                }
                runningTask = id
                await carryOut(arguments, in: root, generation: generation)
                guard generation == clearGeneration else { return }
                runningTask = nil
            }
            clearJobs[number] = nil
        }
        clearJobs[number] = job
        lastClearJob = job
        if case .refresh = request {
            refreshJob = (number, job)
        }
        return job
    }

    /// Runs `clear/bin/clear todo`, then reads the list again; an alert says why when the run doesn't succeed (16.9).
    private func refresh(in root: URL) async {
        let ran: Result<EvidenceClearRun, EvidenceError>
        do throws(EvidenceError) {
            ran = .success(try await clear.run(["todo"], in: root))
        } catch {
            ran = .failure(error)
        }
        guard !Task.isCancelled, !hasClosed else { return }
        switch ran {
        case .success(let run) where run.status == 0:
            lastRefreshFailed = false
        case .failure(.stopped):
            break
        case .success(let run):
            alert = ViewerMessages.cantRefreshTasks(ViewerMessages.lastLines(of: run.output))
            lastRefreshFailed = true
        case .failure(let error):
            alert = ViewerMessages.cantRefreshTasks(ViewerMessages.whyNotRun(error))
            lastRefreshFailed = true
        }
        await readTasks().value
    }

    /// Runs a task's action, which Stop can stop, and once it has run, refreshes the list; an alert says why when the
    /// run didn't succeed or couldn't start, but not when it was stopped (16.13).
    private func carryOut(_ arguments: [String], in root: URL, generation: Int) async {
        let clear = clear
        let run = Task { () -> Result<EvidenceClearRun, EvidenceError> in
            do throws(EvidenceError) {
                return .success(try await clear.run(arguments, in: root))
            } catch {
                return .failure(error)
            }
        }
        actionRun = run
        let ran = await run.value
        guard generation == clearGeneration, !Task.isCancelled, !hasClosed else { return }
        actionRun = nil
        switch ran {
        case .success(let run) where run.status == 0:
            break
        case .failure(.stopped):
            break
        case .success(let run):
            alert = ViewerMessages.cantCarryOutTask(ViewerMessages.lastLines(of: run.output))
        case .failure(let error):
            // It never ran, so the list hasn't changed.
            alert = ViewerMessages.cantCarryOutTask(ViewerMessages.whyNotRun(error))
            return
        }
        refreshesUnderWay += 1
        await refresh(in: root)
        guard generation == clearGeneration else { return }
        refreshesUnderWay -= 1
    }

    /// Stops what runs and drops what waits, and the question asked for it: the window is closing or opening something
    /// else (16.13), the project is no longer allowed (16.10), or the folder holds no git repository (16.16). What was
    /// stopped is still waited for, so that one runs at a time.
    func stopClearRuns() {
        clearGeneration += 1
        actionRun?.cancel()
        actionRun = nil
        for job in clearJobs.values {
            job.cancel()
        }
        clearJobs = [:]
        refreshJob = nil
        runningTask = nil
        waitingTasks = []
        refreshesUnderWay = 0
        askedToRun = []
        clearPermissionQuestion = nil
    }
}

/// A run of the project's `clear/bin/clear` that was asked for: a refresh of the list, or a task's action, by the
/// task's id, with the arguments it runs with (16.9, 16.13).
enum ClearRequest {
    case refresh
    case action(EvidenceTask.ID, [String])
}
