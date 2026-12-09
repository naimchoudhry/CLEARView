// clear-implements: viewer-window#9.6
// clear-implements: viewer-window#16.13
// clear-implements: viewer-window#16.16

/// Closing the window: nothing is read, watched, scanned, searched or run for it after that.
extension ViewerModel {
    func windowDidClose() {
        hasClosed = true
        for task in [scanTask, readTask, watchTask, searchTask, evidenceTask, tasksTask, tasksWatchTask,
                     slowOpeningTimer] {
            task?.cancel()
        }
        scanTask = nil
        readTask = nil
        watchTask = nil
        searchTask = nil
        evidenceTask = nil
        tasksTask = nil
        tasksWatchTask = nil
        tasksWatchedURL = nil
        slowOpeningTimer = nil
        openNumber += 1
        readNumber += 1
        searchNumber += 1
        evidenceNumber += 1
        tasksNumber += 1
        pages = [:]
        pendingResults = [:]
        stopClearRuns()
    }
}
