// clear-implements: viewer-window#16.8
// clear-implements: viewer-window#16.9
// clear-implements: viewer-window#16.10
// clear-implements: viewer-window#16.16
// clear-implements: viewer-window#16.17
// clear-implements: viewer-window#16.23
// clear-implements: viewer-window#16.25
// clear-implements: viewer-window#16.26
// clear-implements: viewer-window#16.27
// clear-implements: viewer-window#17.1
// clear-implements: viewer-window#18.8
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
        perform(action, of: task, note: note, shown: nil)
    }

    @discardableResult func perform(_ action: EvidenceTaskAction, of task: EvidenceTask, note: String?, shown: Date?)
        -> Task<Void, Never> {
        let answered = Date()
        // An action of a kind the Viewer doesn't know is never offered, so it is never confirmed (16.8, 16.25).
        guard ViewerTaskLabels.actionTitle(action.kind) != nil else { return Task {} }
        var arguments = action.arguments
        if action.note != nil {
            // The note field's text goes after the arguments, and only one that the sheet's confirming button takes
            // (16.26, 16.27).
            guard let note, ViewerTaskLabels.takesNote(note) else { return Task {} }
            arguments.append(note)
        }
        if action.times, let shown {
            // When the clause was put in front of the person, and when they answered, in UTC (16.27).
            arguments += ["--shown", Self.utcTime(shown), "--answered", Self.utcTime(answered)]
        }
        return ask(.action(task.id, arguments))
    }

    /// A time in UTC, to the second, as `YYYY-MM-DDTHH:MM:SSZ` (16.27).
    static func utcTime(_ date: Date) -> String {
        date.formatted(.iso8601.year().month().day().time(includingFractionalSeconds: false).timeZone(separator: .omitted))
    }

    /// For the CLEAR Command window: once the project is allowed, asks its command in its turn what it can do. It never
    /// asks whether to allow the project; until it is allowed, nothing runs.
    @discardableResult func checkClearCapabilities() -> Task<Void, Never> {
        guard !hasClosed, case .open(let tree) = state, isCLEARProject, tasks != .noRepository,
              clear.isAllowed(tree.root), !isCheckingClearCapabilities else { return Task {} }
        return enqueue(.capabilities, in: tree.root)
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
    /// the order they were asked for (16.13). A refresh joins the one that hasn't finished, if there is one: one of
    /// this window's, as each window has a model of its own, and never an action's own refresh, which runs in the
    /// action's turn (16.23).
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
        case .capabilities: isCheckingClearCapabilities = true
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
                let ended = await carryOut(arguments, in: root, generation: generation)
                guard generation == clearGeneration else { return }
                if waitingTasks.isEmpty {
                    // The last action waiting refreshes the list once, for its own run and those whose refresh was
                    // put off, the task still "Running…" (16.27).
                    if ended.changedList || refreshPutOff {
                        refreshesUnderWay += 1
                        await refresh(in: root)
                        guard generation == clearGeneration else { return }
                        refreshesUnderWay -= 1
                    }
                } else {
                    // Another action waits: its turn comes first, and the refresh later (16.27).
                    if ended.changedList { refreshPutOff = true }
                    if ended.succeeded { finishedTasks.insert(id) }
                }
                runningTask = nil
            case .capabilities:
                await checkCapabilities(in: root)
                guard generation == clearGeneration else { return }
                isCheckingClearCapabilities = false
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

    /// Asks the project's `clear/bin/clear` what it can do, and keeps what it lists: whether `arguments` may run, or the
    /// subcommand it lacks for them, or nil when the run was stopped (16.17). A command that can't be run at all runs
    /// the arguments, as it did before, so that their run says why.
    private func ask(about arguments: [String], in root: URL) async -> CapabilitiesAnswer? {
        let ran: Result<EvidenceClearRun, EvidenceError>
        do throws(EvidenceError) {
            ran = .success(try await clear.run(["capabilities"], in: root))
        } catch {
            ran = .failure(error)
        }
        guard !Task.isCancelled, !hasClosed else { return nil }
        switch ran {
        case .success(let run):
            let listed = evidenceReader.capabilities(status: run.status, output: run.output)
            clearCapabilities = listed
            return ViewerTaskLabels.lacking(arguments, in: listed).map(CapabilitiesAnswer.lacks) ?? .runs
        case .failure(.stopped):
            return nil
        case .failure:
            return .runs
        }
    }

    /// Runs `clear/bin/clear capabilities` and keeps what it lists, or why it couldn't run.
    private func checkCapabilities(in root: URL) async {
        // Nothing runs in a folder with no repository (16.16), which the Tasks list may not have read yet.
        guard await evidenceReader.holdsRepository(root), !Task.isCancelled, !hasClosed else { return }
        let ran: Result<EvidenceClearRun, EvidenceError>
        do throws(EvidenceError) {
            ran = .success(try await clear.run(["capabilities"], in: root))
        } catch {
            ran = .failure(error)
        }
        guard !Task.isCancelled, !hasClosed else { return }
        switch ran {
        case .success(let run):
            clearCapabilities = evidenceReader.capabilities(status: run.status, output: run.output)
            clearCapabilitiesFailure = nil
        case .failure(.stopped):
            break
        case .failure(let error):
            clearCapabilitiesFailure = ViewerMessages.whyNotRun(error)
        }
    }

    /// Asks the command what it can do, then runs `clear/bin/clear todo`, when it can, and reads the list again; an
    /// alert says why when the run doesn't succeed (16.9), and the line, when the command has no `todo` (16.17).
    private func refresh(in root: URL) async {
        switch await ask(about: ["todo"], in: root) {
        case nil:
            return
        case .lacks(let subcommand)?:
            // The list stays as it was read; the refresh counts as one that ended with its alert (16.16, 16.17).
            tasksLack = subcommand
            lastRefreshFailed = true
            return
        case .runs?:
            tasksLack = nil
        }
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
        refreshPutOff = false
        await readTasks().value
        guard !Task.isCancelled, !hasClosed else { return }
        // The list as now read shows what the actions changed, so it hides none of their tasks (16.27).
        finishedTasks = []
    }

    /// Runs a task's action, which Stop can stop, and says how it ended: whether it may have changed the list, which
    /// then wants refreshing, and whether it succeeded. An alert says why when the run didn't succeed or couldn't
    /// start, but not when it was stopped (16.27).
    private func carryOut(_ arguments: [String], in root: URL, generation: Int) async -> ActionEnd {
        let clear = clear
        let run = Task { [weak self] () -> ActionRun in
            // First what the command can do, then the action, only when it can: Stop stops either (16.13, 16.17).
            guard let self else { return .stopped }
            switch await ask(about: arguments, in: root) {
            case nil: return .stopped
            case .lacks(let subcommand)?: return .lacks(subcommand)
            case .runs?: break
            }
            do throws(EvidenceError) {
                return .ran(.success(try await clear.run(arguments, in: root)))
            } catch {
                return .ran(.failure(error))
            }
        }
        actionRun = run
        let outcome = await run.value
        guard generation == clearGeneration, !Task.isCancelled, !hasClosed else { return ActionEnd() }
        actionRun = nil
        let ran: Result<EvidenceClearRun, EvidenceError>
        switch outcome {
        case .stopped:
            // It was stopped before the action ran, so the list hasn't changed.
            return ActionEnd()
        case .lacks(let subcommand):
            alert = ViewerMessages.cantCarryOutTask(ViewerTaskLabels.lacksActionText(subcommand))
            return ActionEnd()
        case .ran(let result):
            ran = result
        }
        switch ran {
        case .success(let run) where run.status == 0:
            return ActionEnd(changedList: true, succeeded: true)
        case .failure(.stopped):
            return ActionEnd(changedList: true)
        case .success(let run):
            alert = ViewerMessages.cantCarryOutTask(ViewerMessages.lastLines(of: run.output))
            return ActionEnd(changedList: true)
        case .failure(let error):
            // It never ran, so the list hasn't changed.
            alert = ViewerMessages.cantCarryOutTask(ViewerMessages.whyNotRun(error))
            return ActionEnd()
        }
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
        finishedTasks = []
        refreshPutOff = false
        refreshesUnderWay = 0
        isCheckingClearCapabilities = false
        askedToRun = []
        clearPermissionQuestion = nil
    }
}

/// A run of the project's `clear/bin/clear` that was asked for: a refresh of the list, or a task's action, by the
/// task's id, with the arguments it runs with (16.9, 16.13).
enum ClearRequest {
    case refresh
    case action(EvidenceTask.ID, [String])
    case capabilities
}

/// What the command's capabilities say of arguments about to run: they run, or it lacks their subcommand (16.17).
enum CapabilitiesAnswer {
    case runs
    case lacks(String)
}

/// How an action's turn ended: whether its run may have changed the list, as one that ran, failed or was stopped while
/// running may, and whether it succeeded (16.27).
struct ActionEnd {
    var changedList = false
    var succeeded = false
}

/// How a task's action ended: it ran, or the command lacks its subcommand, or it was stopped before it ran (16.13,
/// 16.17).
enum ActionRun {
    case ran(Result<EvidenceClearRun, EvidenceError>)
    case lacks(String)
    case stopped
}
