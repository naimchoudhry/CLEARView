// clear-implements: viewer-window#1.1
// clear-implements: viewer-window#1.2
// clear-implements: viewer-window#1.3
// clear-implements: viewer-window#2.2
// clear-implements: viewer-window#2.3
// clear-implements: viewer-window#2.4
// clear-implements: viewer-window#2.5
// clear-implements: viewer-window#3.1
// clear-implements: viewer-window#3.2
// clear-implements: viewer-window#3.3
// clear-implements: viewer-window#3.4
// clear-implements: viewer-window#3.5
// clear-implements: viewer-window#3.6
// clear-implements: viewer-window#4.1
// clear-implements: viewer-window#5.2
// clear-implements: viewer-window#5.3
// clear-implements: viewer-window#5.4
// clear-implements: viewer-window#5.5
// clear-implements: viewer-window#5.6
// clear-implements: viewer-window#5.7
// clear-implements: viewer-window#5.8
// clear-implements: viewer-window#6.1
// clear-implements: viewer-window#6.2
// clear-implements: viewer-window#8.1
// clear-implements: viewer-window#8.2
// clear-implements: viewer-window#8.3
// clear-implements: viewer-window#8.4
import Foundation
import MarkdownViewContract
import Observation
import ProjectFilesContract
import ViewerWindowContract

/// The window's state: what is open, what is selected, which folders are open, and what the detail pane shows.
@Observable
final class ViewerModel: ViewerModeling {
    private(set) var state: ViewerState = .nothingOpen
    private(set) var selection: String?
    private(set) var expandedFolders: Set<String> = []
    private(set) var detail: ViewerDetail = .message(ViewerMessages.nothingOpen)
    var isOpenPanelShown = false
    var alert: ViewerMessage?
    /// Whether Markdown Studio was installed when last checked: when the model was made, and each time a file was
    /// shown.
    private var markdownStudioIsInstalled: Bool

    @ObservationIgnored private let scanner: any ProjectScanning
    @ObservationIgnored private let reader: any ProjectFileReading
    @ObservationIgnored private let watcher: any ProjectFileWatching
    @ObservationIgnored private let editor: any ViewerFileEditing
    @ObservationIgnored private var hasBeenAskedToOpen = false
    /// Each open and each read gets a number; a result whose number is no longer the latest is never shown.
    @ObservationIgnored private var openNumber = 0
    @ObservationIgnored private var readNumber = 0
    @ObservationIgnored private var scanTask: Task<Void, Never>?
    @ObservationIgnored private var readTask: Task<Void, Never>?
    @ObservationIgnored private var watchTask: Task<Void, Never>?
    @ObservationIgnored private var openedURL: URL?
    @ObservationIgnored private var accessedURL: URL?
    @ObservationIgnored private var listedFiles: [String: ProjectFile] = [:]
    @ObservationIgnored private var listedFolders: Set<String> = []

    init(scanner: any ProjectScanning, reader: any ProjectFileReading, watcher: any ProjectFileWatching,
         editor: any ViewerFileEditing) {
        self.scanner = scanner
        self.reader = reader
        self.watcher = watcher
        self.editor = editor
        markdownStudioIsInstalled = editor.isAvailable
    }

    var editButton: ViewerEditButton {
        guard markdownStudioIsInstalled else { return .hidden }
        if case .document = detail { return .enabled }
        return .disabled
    }

    var windowTitle: String {
        switch state {
        case .nothingOpen, .failed:
            "CLEARView"
        case .loading(let url):
            url.lastPathComponent
        case .open(let tree):
            tree.kind == .folder ? tree.name : tree.firstFile?.name ?? tree.name
        }
    }

    var windowSubtitle: String {
        guard case .open(let tree) = state, tree.kind == .folder else { return "" }
        return selection ?? ""
    }

    func appDidFinishLaunching() {
        if !hasBeenAskedToOpen {
            isOpenPanelShown = true
        }
    }

    func showOpenPanel() {
        isOpenPanelShown = true
    }

    @discardableResult func open(_ urls: [URL]) -> Task<Void, Never> {
        guard let url = urls.first else { return Task {} }
        hasBeenAskedToOpen = true
        scanTask?.cancel()
        readTask?.cancel()
        openNumber += 1
        readNumber += 1
        let number = openNumber
        beginAccessing(url)
        openedURL = url
        state = .loading(url)
        selection = nil
        watch(nil)
        expandedFolders = []
        listedFiles = [:]
        listedFolders = []
        detail = .message(ViewerMessages.opening(url))
        let task = Task {
            do throws(ProjectFilesError) {
                let tree = try await scanner.scan(url)
                guard number == openNumber else { return }
                await present(tree)
            } catch {
                guard number == openNumber else { return }
                state = .failed(url, error)
                detail = .message(ViewerMessages.cantOpen(url, error))
            }
        }
        scanTask = task
        return task
    }

    @discardableResult func select(_ relativePath: String?) -> Task<Void, Never> {
        guard case .open(let tree) = state else { return Task {} }
        guard let relativePath else {
            readTask?.cancel()
            readNumber += 1
            selection = nil
            watch(nil)
            detail = .message(tree.items.isEmpty ? ViewerMessages.noMarkdownFiles(openedURL ?? tree.root)
                                                 : ViewerMessages.noFileSelected)
            return Task {}
        }
        guard let file = listedFiles[relativePath] else { return Task {} }
        selection = relativePath
        watch(file)
        return read(file)
    }

    func setFolder(_ relativePath: String, expanded: Bool) {
        guard listedFolders.contains(relativePath) else { return }
        if expanded {
            expandedFolders.insert(relativePath)
        } else {
            expandedFolders.remove(relativePath)
        }
    }

    @discardableResult func openLinkedFile(_ relativePath: String) -> Task<Void, Never> {
        guard case .open = state, let file = listedFiles[relativePath] else { return Task {} }
        expandedFolders.formUnion(Self.folders(holding: relativePath))
        selection = relativePath
        watch(file)
        return read(file)
    }

    @discardableResult func editInMarkdownStudio() -> Task<Void, Never> {
        guard editButton == .enabled, case .document(let document) = detail,
              let file = listedFiles[document.relativePath]
        else { return Task {} }
        return Task {
            do {
                try await editor.edit(file.url)
            } catch {
                alert = ViewerMessages.cantEdit(file, error)
            }
        }
    }

    private func present(_ tree: ProjectTree) async {
        state = .open(tree)
        index(tree.items)
        guard let first = tree.firstFile else {
            detail = .message(ViewerMessages.noMarkdownFiles(openedURL ?? tree.root))
            return
        }
        selection = first.relativePath
        expandedFolders = Self.folders(holding: first.relativePath)
        watch(first)
        await read(first).value
    }

    /// Reads the file now; only the latest read's result is shown. Each file shown checks again whether Markdown
    /// Studio is installed.
    private func read(_ file: ProjectFile) -> Task<Void, Never> {
        readTask?.cancel()
        readNumber += 1
        let number = readNumber
        let task = Task {
            do throws(ProjectFilesError) {
                let text = try await reader.read(file.url)
                guard number == readNumber else { return }
                markdownStudioIsInstalled = editor.isAvailable
                detail = .document(MarkdownDocument(text: text, relativePath: file.relativePath))
            } catch {
                guard number == readNumber else { return }
                detail = .message(ViewerMessages.cantRead(file, error))
            }
        }
        readTask = task
        return task
    }

    /// Watches the selected file, and only that file, reading it again each time it changes.
    private func watch(_ file: ProjectFile?) {
        watchTask?.cancel()
        watchTask = nil
        guard let file else { return }
        let changes = watcher.changes(of: file.url)
        watchTask = Task { [weak self] in
            for await _ in changes {
                guard let self, selection == file.relativePath else { return }
                await read(file).value
            }
        }
    }

    private func index(_ items: [ProjectItem]) {
        for item in items {
            switch item {
            case .file(let file):
                listedFiles[file.relativePath] = file
            case .folder(let folder):
                listedFolders.insert(folder.relativePath)
                index(folder.items)
            }
        }
    }

    /// The folders that hold a path: `specs/a/x.md` → `specs`, `specs/a`.
    private static func folders(holding relativePath: String) -> Set<String> {
        let names = relativePath.split(separator: "/").dropLast()
        return Set(names.indices.map { names[...$0].joined(separator: "/") })
    }

    /// A URL from the open panel is security-scoped: the app may read it only while it says it is using it.
    private func beginAccessing(_ url: URL) {
        accessedURL?.stopAccessingSecurityScopedResource()
        accessedURL = url.startAccessingSecurityScopedResource() ? url : nil
    }
}

/// What the detail pane says when it has no document to show.
enum ViewerMessages {
    static let nothingOpen = ViewerMessage(title: "No Folder Open", text: "Choose a folder or a Markdown file to view.",
                                           offersOpenButton: true)
    static let noFileSelected = ViewerMessage(title: "No File Selected", text: "Select a file in the sidebar.",
                                              offersOpenButton: false)

    static func opening(_ url: URL) -> ViewerMessage {
        ViewerMessage(title: "Opening “\(url.lastPathComponent)”…", text: "", offersOpenButton: false)
    }

    static func noMarkdownFiles(_ folder: URL) -> ViewerMessage {
        ViewerMessage(title: "No Markdown Files", text: "\(folder.lastPathComponent) has no .md or .markdown files.",
                      offersOpenButton: true)
    }

    static func cantOpen(_ url: URL, _ error: ProjectFilesError) -> ViewerMessage {
        let text = switch error {
        case .unreadable: "CLEARView doesn't have permission to read it."
        case .notFound: "It no longer exists."
        case .notMarkdown: "It isn't a folder or a Markdown file."
        case .cancelled: "Opening it was cancelled."
        }
        return ViewerMessage(title: "Can't Open “\(url.lastPathComponent)”", text: text, offersOpenButton: true)
    }

    static func cantRead(_ file: ProjectFile, _ error: ProjectFilesError) -> ViewerMessage {
        let text = error == .unreadable ? "CLEARView doesn't have permission to read it."
                                        : "It may have been moved or deleted since the folder was opened."
        return ViewerMessage(title: "Can't Read “\(file.name)”", text: text, offersOpenButton: false)
    }

    static func cantEdit(_ file: ProjectFile, _ error: any Error) -> ViewerMessage {
        ViewerMessage(title: "Can't Open “\(file.name)” in Markdown Studio", text: error.localizedDescription,
                      offersOpenButton: false)
    }
}
