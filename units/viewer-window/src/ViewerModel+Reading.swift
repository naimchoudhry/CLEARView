// clear-implements: viewer-window#5.5
// clear-implements: viewer-window#5.6
// clear-implements: viewer-window#5.8
// clear-implements: viewer-window#5.10
// clear-implements: viewer-window#5.17
// clear-implements: viewer-window#8.4
// clear-implements: viewer-window#14.1
// clear-implements: viewer-window#14.5
// clear-implements: viewer-window#15.6
// clear-implements: viewer-window#15.8
// clear-implements: viewer-window#15.9
// clear-implements: viewer-window#15.16
// clear-implements: viewer-window#15.17
import EvidenceContract
import Foundation
import MarkdownViewContract
import ProjectFilesContract
import ViewerWindowContract

/// Reading what a tab shows, now: a file, a folder's page or an evidence file; only the latest read is shown, and the
/// current tab's file is watched.
extension ViewerModel {
    /// Reads a file, makes a folder's page, or reads an evidence file, now into its tab.
    func load(_ item: ShownItem, intoTab id: ViewerTab.ID) -> Task<Void, Never> {
        switch item {
        case .file(let file): read(file, intoTab: id)
        case .folder(let folder): makePage(of: folder, intoTab: id)
        case .evidence(let path): readEvidenceFile(path, intoTab: id)
        }
    }

    /// Reads the file now into its tab; only the latest read's result is shown, and only while the tab still shows the
    /// file. Each file shown checks again whether Markdown Studio is installed.
    private func read(_ file: ProjectFile, intoTab id: ViewerTab.ID) -> Task<Void, Never> {
        cancelRead()
        let number = readNumber
        let task = Task {
            let detail: ViewerDetail
            do throws(ProjectFilesError) {
                let text = try await reader.read(file.url)
                // A file that isn't Markdown, such as the CLEAR folder's, is shown as its text on a page (5.17).
                detail = .document(ViewerEvidencePageMarkdown.isMarkdown(file.name)
                    ? MarkdownDocument(text: text, relativePath: file.relativePath)
                    : ViewerEvidencePageMarkdown.textDocument(relativePath: file.relativePath, text: text))
            } catch {
                detail = .message(ViewerMessages.cantRead(file, error))
            }
            guard number == readNumber, let index = index(ofTab: id), openTabs[index].shown == .file(file) else {
                return
            }
            if case .document = detail {
                markdownStudioIsInstalled = editor.isAvailable
            }
            openTabs[index].detail = detail
        }
        readTask = task
        return task
    }

    /// Makes a folder's page now into its tab, reading each file it lists for its summary. As with a file, only the
    /// latest read's result is shown, and only while the tab still shows the folder (14.1).
    private func makePage(of folder: ProjectFolder, intoTab id: ViewerTab.ID) -> Task<Void, Never> {
        cancelRead()
        let number = readNumber
        let isCLEARProject = isCLEARProject
        let task = Task {
            let page = await ViewerFolderPageMaker.page(of: folder, isCLEARProject: isCLEARProject) { file in
                try? await reader.read(file.url)
            }
            guard number == readNumber, let index = index(ofTab: id), openTabs[index].shown == .folder(folder) else {
                return
            }
            openTabs[index].detail = .folder(page)
        }
        readTask = task
        return task
    }

    /// Reads an evidence file now into its tab, as `read` reads a listed file; each one shown checks again whether
    /// Xcode is installed (15.8, 15.9).
    private func readEvidenceFile(_ path: String, intoTab id: ViewerTab.ID) -> Task<Void, Never> {
        cancelRead()
        guard case .open(let tree) = state else { return Task {} }
        let number = readNumber
        let task = Task {
            let detail: ViewerDetail
            do throws(EvidenceError) {
                detail = .evidenceFile(try await evidenceReader.file(path, in: tree.root))
            } catch {
                detail = .message(ViewerMessages.cantReadEvidenceFile(path, error))
            }
            guard number == readNumber, let index = index(ofTab: id), openTabs[index].shown == .evidence(path) else {
                return
            }
            if case .evidenceFile = detail {
                xcodeIsInstalled = xcode.isAvailable
            }
            openTabs[index].detail = detail
        }
        readTask = task
        return task
    }

    func cancelRead() {
        readTask?.cancel()
        readNumber += 1
    }

    /// Watches the current tab's listed file or evidence file, and only that file, reading it again each time it
    /// changes (5.8, 15.16). A folder's page watches nothing.
    func watch(_ item: ShownItem?) {
        watchTask?.cancel()
        watchTask = nil
        guard let item, !hasClosed, let url = watchedURL(of: item) else { return }
        let changes = watcher.changes(of: url)
        watchTask = Task { [weak self] in
            for await _ in changes {
                guard let self, let id = currentTabID, currentTab?.shown == item else { return }
                await load(item, intoTab: id).value
            }
        }
    }

    /// The file a tab's item is read from, while a tree is open: a listed file's own, or an evidence file's in the
    /// opened folder; nil for a folder's page.
    private func watchedURL(of item: ShownItem) -> URL? {
        guard case .open(let tree) = state else { return nil }
        return switch item {
        case .file(let file): file.url
        case .evidence(let path): tree.root.appending(path: path, directoryHint: .notDirectory)
        case .folder: nil
        }
    }
}
