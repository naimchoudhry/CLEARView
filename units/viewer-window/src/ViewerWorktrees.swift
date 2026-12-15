// clear-implements: viewer-window#18.2
// clear-implements: viewer-window#18.3
// clear-implements: viewer-window#18.4
// clear-implements: viewer-window#18.5
// clear-implements: viewer-window#18.7
import EvidenceContract
import SwiftUI
import ViewerWindowContract

/// How a worktree is named: what it has checked out, and its title in a menu.
nonisolated enum ViewerWorktreeLabels {
    /// A branch's name, "detached at 1a2b3c4" for a commit, and nothing when it is unknown.
    static func label(_ head: EvidenceWorktreeHead) -> String {
        switch head {
        case .branch(let name): name
        case .detached(let commit): "detached at \(commit)"
        case .unknown: ""
        }
    }

    /// Its folder's name, then its label when it has one, then "(missing)" when its folder is gone.
    static func title(_ worktree: EvidenceWorktree) -> String {
        let label = label(worktree.head)
        return worktree.folder.lastPathComponent + (label.isEmpty ? "" : " — \(label)")
            + (worktree.isMissing ? " (missing)" : "")
    }
}

/// The worktrees as menu items: the main checkout, a line, then the linked worktrees, the one the window shows
/// ticked and a missing one dimmed. Choosing one opens it in a new window.
struct ViewerWorktreeItems: View {
    let worktrees: [EvidenceWorktree]
    let windows: any ViewerWindowsModeling

    var body: some View {
        ForEach(worktrees.filter(\.isMain)) { item($0) }
        if worktrees.contains(where: \.isMain), worktrees.contains(where: { !$0.isMain }) {
            Divider()
        }
        ForEach(worktrees.filter { !$0.isMain }) { item($0) }
    }

    private func item(_ worktree: EvidenceWorktree) -> some View {
        Toggle(ViewerWorktreeLabels.title(worktree),
               isOn: Binding(get: { worktree.isAskedAbout }, set: { _ in windows.openWorktree(worktree) }))
            .help(worktree.folder.path(percentEncoded: false))
            .disabled(worktree.isMissing)
    }
}

/// File ▸ Open Worktree: the worktrees the window in front holds; dimmed while it holds none.
struct ViewerWorktreeMenu: View {
    let windows: any ViewerWindowsModeling

    var body: some View {
        let worktrees = windows.frontModel?.worktrees ?? []
        Menu("Open Worktree") {
            ViewerWorktreeItems(worktrees: worktrees, windows: windows)
        }
        .disabled(worktrees.isEmpty)
    }
}

/// The line at the foot of the sidebar: a branch symbol and what the opened folder has checked out, which is a menu
/// of the worktrees. Nothing while the window holds none.
struct ViewerWorktreeLine: View {
    let model: any ViewerModeling
    let windows: any ViewerWindowsModeling

    var body: some View {
        if !model.worktrees.isEmpty {
            let label = model.worktrees.first(where: \.isAskedAbout).map { ViewerWorktreeLabels.label($0.head) } ?? ""
            VStack(spacing: 0) {
                Divider()
                Menu {
                    ViewerWorktreeItems(worktrees: model.worktrees, windows: windows)
                } label: {
                    Label(label.isEmpty ? "No branch" : label, systemImage: "arrow.triangle.branch")
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .foregroundStyle(.secondary)
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .foregroundStyle(.secondary)
                .help("Open a worktree of this repository")
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
            }
        }
    }
}

/// The line that starts the Evidence and Tasks sections while they show the main checkout's: whose they are, and a
/// button that opens it (18.7). A heading, not a row.
struct ViewerSectionsNote: View {
    let model: any ViewerModeling
    let windows: any ViewerWindowsModeling

    var body: some View {
        if let main = model.sectionsCheckout {
            HStack(spacing: 6) {
                Text(verbatim: "From " + ViewerWorktreeLabels.title(main))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer(minLength: 4)
                Button("Open") { windows.openWorktree(main) }
                    .buttonStyle(.borderless)
                    .controlSize(.small)
                    .help("Open " + main.folder.path(percentEncoded: false))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.top, 2)
            .padding(.bottom, 2)
        }
    }
}
