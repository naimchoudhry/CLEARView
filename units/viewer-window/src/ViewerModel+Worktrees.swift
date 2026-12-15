// clear-implements: viewer-window#12.15
// clear-implements: viewer-window#18.1
// clear-implements: viewer-window#18.6
import EvidenceContract
import Foundation
import ProjectFilesContract

/// The worktrees of the opened folder's git repository: read when the folder opens and each time the window becomes
/// the key window, as agents add and remove them while the app is open.
extension ViewerModel {
    /// Asks the evidence reader for the opened folder's worktrees again, showing what it read last until then. A
    /// single file, and a window with no folder open, has none.
    @discardableResult func readWorktrees() -> Task<Void, Never> {
        guard !hasClosed, case .open(let tree) = state, tree.kind == .folder else { return Task {} }
        worktreesNumber += 1
        let number = worktreesNumber
        return Task {
            let read = await evidenceReader.worktrees(of: tree.root)
            // An answer for a folder that is no longer the one open is never shown.
            guard number == worktreesNumber, !hasClosed, worktrees != read else { return }
            let shown = sectionsFolder
            worktrees = read
            // The sections come and go with the main checkout they show (12.15, 18.6): what was read for the one
            // shown before goes, and a section still shown reads the new one's.
            guard sectionsFolder != shown else { return }
            forgetEvidence()
            forgetTasks()
            leaveSectionsIfNotOffered()
            switch sidebarMode {
            case .evidence: await readEvidence().value
            case .tasks: await readTasks().value
            case .files, .search: break
            }
            watchTasksWhileShown()
        }
    }

    /// Another folder is opening: the earlier one's worktrees go at once.
    func forgetWorktrees() {
        worktreesNumber += 1
        worktrees = []
    }
}
