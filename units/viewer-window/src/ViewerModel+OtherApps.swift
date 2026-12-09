// clear-implements: viewer-window#5.13
// clear-implements: viewer-window#8.2
// clear-implements: viewer-window#8.3
// clear-implements: viewer-window#8.5
// clear-implements: viewer-window#8.6
// clear-implements: viewer-window#8.7
// clear-implements: viewer-window#8.8
// clear-implements: viewer-window#15.9
// clear-implements: viewer-window#15.13
import Foundation
import ProjectFilesContract
import ViewerWindowContract

/// Markdown Studio, Xcode and Finder: the toolbar's Edit in Markdown Studio and Open in Xcode buttons, and the
/// sidebar's shortcut menu.
extension ViewerModel {
    /// Hidden while an evidence file's page is shown, which Open in Xcode replaces (8.8).
    var editButton: ViewerEditButton {
        guard markdownStudioIsInstalled else { return .hidden }
        switch detail {
        case .document(let document): return isEvidence(document.relativePath) ? .hidden : .enabled
        case .evidenceFile: return .hidden
        case .message, .folder: return .disabled
        }
    }

    /// Shown only while an evidence file's page is shown (15.9).
    var xcodeButton: ViewerEditButton {
        guard case .evidenceFile = detail else { return .hidden }
        return xcodeIsInstalled ? .enabled : .disabled
    }

    @discardableResult func editInMarkdownStudio() -> Task<Void, Never> {
        guard !hasClosed, editButton == .enabled, case .document(let document) = detail,
              let file = listedFiles[document.relativePath]
        else { return Task {} }
        return Task {
            do {
                try await editor.edit([file.url])
            } catch {
                alert = ViewerMessages.cantEdit(file, error)
            }
        }
    }

    func showInFinder(_ relativePath: String) {
        guard !hasClosed, case .open(let tree) = state, let item = listedItem(relativePath) else { return }
        switch item {
        case .file(let file):
            revealer.reveal(file.url)
        case .folder(let folder):
            revealer.reveal(tree.root.appending(path: folder.relativePath, directoryHint: .isDirectory))
        case .evidence:
            // An evidence file's page isn't a listed item: the Files list never asks for one.
            break
        }
    }

    func editMenuItem(for relativePath: String) -> ViewerEditMenuItem {
        guard markdownStudioIsInstalled, case .open = state, let item = listedItem(relativePath) else { return .hidden }
        switch item {
        case .file(let file):
            return isEvidence(file.relativePath) ? .hidden : .editFile
        case .folder(let folder):
            // A shortcut menu leaves out what it can't do, rather than dimming it (8.5).
            return editableFiles(listedDirectlyIn: folder).isEmpty ? .hidden : .editAllFiles
        case .evidence:
            // Never listed: no evidence file is offered to Markdown Studio (15.13).
            return .hidden
        }
    }

    /// Whether a listed file is evidence, in a `units/<unit>/tests/audit` folder of a CLEAR project (evidence#4.1):
    /// whatever its type, it is the auditor's, so it is never offered to Markdown Studio (15.13).
    private func isEvidence(_ relativePath: String) -> Bool {
        guard isCLEARProject else { return false }
        let names = relativePath.split(separator: "/", omittingEmptySubsequences: false)
        return names.count > 4 && names[0] == "units" && names[2] == "tests" && names[3] == "audit"
    }

    /// The files listed directly in `folder` that Edit All Files hands to Markdown Studio: all but evidence (8.6, 15.13).
    private func editableFiles(listedDirectlyIn folder: ProjectFolder) -> [ProjectFile] {
        Self.files(listedDirectlyIn: folder).filter { !isEvidence($0.relativePath) }
    }

    @discardableResult func editInMarkdownStudio(_ relativePath: String) -> Task<Void, Never> {
        guard !hasClosed, editMenuItem(for: relativePath) != .hidden, let item = listedItem(relativePath) else {
            return Task {}
        }
        switch item {
        case .file(let file):
            return Task {
                do {
                    try await editor.edit([file.url])
                } catch {
                    alert = ViewerMessages.cantEdit(file, error)
                }
            }
        case .folder(let folder):
            // The folder's own files in one request, as Finder asks an app to open several files at once (8.7).
            let urls = editableFiles(listedDirectlyIn: folder).map(\.url)
            return Task {
                do {
                    try await editor.edit(urls)
                } catch {
                    alert = ViewerMessages.cantEditFiles(in: folder, error)
                }
            }
        case .evidence:
            return Task {}
        }
    }

    @discardableResult func openInXcode() -> Task<Void, Never> {
        guard !hasClosed, xcodeButton == .enabled, case .open(let tree) = state, case .evidenceFile(let file) = detail
        else { return Task {} }
        let url = tree.root.appending(path: file.path, directoryHint: .notDirectory)
        return Task {
            do {
                try await xcode.edit([url])
            } catch {
                alert = ViewerMessages.cantOpenInXcode(file, error)
            }
        }
    }
}
