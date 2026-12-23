// clear-implements: viewer-window#1.1
// clear-implements: viewer-window#1.3
// clear-implements: viewer-window#2.1
// clear-implements: viewer-window#2.2
// clear-implements: viewer-window#3.4
// clear-implements: viewer-window#3.6
// clear-implements: viewer-window#3.7
// clear-implements: viewer-window#3.8
// clear-implements: viewer-window#5.11
// clear-implements: viewer-window#6.4
// clear-implements: viewer-window#6.5
// clear-implements: viewer-window#7.4
// clear-implements: viewer-window#8.2
// clear-implements: viewer-window#8.3
// clear-implements: viewer-window#8.8
// clear-implements: viewer-window#9.1
// clear-implements: viewer-window#9.3
// clear-implements: viewer-window#9.4
// clear-implements: viewer-window#9.6
// clear-implements: viewer-window#9.8
// clear-implements: viewer-window#9.11
// clear-implements: viewer-window#10.2
// clear-implements: viewer-window#10.11
// clear-implements: viewer-window#11.2
// clear-implements: viewer-window#12.2
// clear-implements: viewer-window#13.7
// clear-implements: viewer-window#13.8
// clear-implements: viewer-window#13.10
// clear-implements: viewer-window#14.2
// clear-implements: viewer-window#15.8
// clear-implements: viewer-window#15.9
// clear-implements: viewer-window#15.10
// clear-implements: viewer-window#15.11
// clear-implements: viewer-window#16.10
// clear-implements: viewer-window#18.5
import AppKit
import MarkdownViewContract
import ProjectFilesContract
import SwiftUI
import ViewerWindowContract

/// A viewer window: the model the window set gives it when it opens, shown by `ViewerWindowContent`.
struct ViewerWindowView: View {
    let windows: any ViewerWindowsModeling
    let documentView: ViewerDocumentViewMaker
    let toolbarItems: AnyView
    @State private var window: WindowModel?

    var body: some View {
        Group {
            if let model = window?.model {
                ViewerWindowContent(model: model, windows: windows, documentView: documentView,
                                    toolbarItems: toolbarItems)
            } else {
                Color.clear
            }
        }
        .onAppear {
            if window == nil { window = WindowModel(windows: windows) }
        }
    }
}

/// A window's model, held for as long as SwiftUI keeps the window's state, and closed with it. SwiftUI can move a
/// window's content into a new window and close the first, as it does at launch, so neither `onDisappear` nor
/// AppKit's closing of a window marks the end of a viewer window.
private final class WindowModel {
    let model: any ViewerModeling
    private let windows: any ViewerWindowsModeling

    init(windows: any ViewerWindowsModeling) {
        self.windows = windows
        model = windows.modelForNewWindow()
    }

    isolated deinit {
        windows.close(model)
    }
}

/// The window's content: the sidebar, and beside it the tab bar, the current tab's find bar and the tabs' panes, under
/// a toolbar. It tells the window set when the window comes to the front, and opens the windows the set asks for.
private struct ViewerWindowContent: View {
    let model: any ViewerModeling
    let windows: any ViewerWindowsModeling
    let documentView: ViewerDocumentViewMaker
    let toolbarItems: AnyView
    @State private var columnVisibility = NavigationSplitViewVisibility.all
    @Environment(\.appearsActive) private var appearsActive
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            // The branch, and the worktrees to open, at the foot of every section: under the section's list, which
            // ends above it, so that no row shows through the line (18.5).
            VStack(spacing: 0) {
                ViewerSidebar(model: model, windows: windows)
                ViewerWorktreeLine(model: model, windows: windows)
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 260, max: 420)
        } detail: {
            ViewerDetailArea(model: model, windows: windows, documentView: documentView, toolbarItems: toolbarItems)
        }
        .navigationTitle(model.windowTitle)
        .navigationSubtitle(model.windowSubtitle)
        .fileImporter(isPresented: Binding(get: { model.isOpenPanelShown }, set: { model.isOpenPanelShown = $0 }),
                      allowedContentTypes: ViewerWindowUnit.openPanelContentTypes,
                      allowsMultipleSelection: ViewerWindowUnit.openPanelAllowsMultipleSelection) { result in
            if case .success(let urls) = result {
                model.open(urls)
            }
        }
        .alert(model.alert?.title ?? "",
               isPresented: Binding(get: { model.alert != nil }, set: { if !$0 { model.alert = nil } }),
               presenting: model.alert) { _ in
            Button("OK") {}
        } message: { alert in
            Text(alert.text)
        }
        // Asked before the project's clear/bin/clear first runs for a click (16.10).
        .sheet(isPresented: Binding(get: { model.clearPermissionQuestion != nil },
                                    set: { if !$0, model.clearPermissionQuestion != nil {
                                        model.answerClearPermissionQuestion(allow: false)
                                    } })) {
            ClearPermissionSheet(folderName: model.clearPermissionQuestion ?? "") { allow in
                model.answerClearPermissionQuestion(allow: allow)
            }
        }
        // Find in Project… shows the sidebar if it's hidden.
        .onChange(of: model.focusedField == .project, initial: true) { _, wantsProjectSearch in
            if wantsProjectSearch { columnVisibility = .all }
        }
        .onChange(of: appearsActive, initial: true) { _, isKey in
            (windows as? ViewerWindows)?.windowOf(model, isKey: isKey)
            if isKey {
                windows.activate(model)
                model.windowDidBecomeKey()
            }
        }
        // With a sheet on the window, `appearsActive` stays false when it comes to the front (9.11).
        .background(ViewerWindowFront { windows.activate(model) })
        .onChange(of: requestedWindows, initial: true) {
            while (windows as? ViewerWindows)?.takeWindowRequest() == true {
                openWindow(id: ViewerWindowNames.windowGroupID)
            }
        }
    }

    private var requestedWindows: Int {
        (windows as? ViewerWindows)?.windowRequests ?? 0
    }
}

/// The tab bar, the current tab's find bar, and every tab's pane, the current one in front. Panes that aren't current
/// keep their pages, scrolled where they were.
private struct ViewerDetailArea: View {
    let model: any ViewerModeling
    let windows: any ViewerWindowsModeling
    let documentView: ViewerDocumentViewMaker
    let toolbarItems: AnyView

    var body: some View {
        VStack(spacing: 0) {
            if !model.tabs.isEmpty {
                ViewerTabBar(model: model, windows: windows)
                Divider()
            }
            if model.findBar.isShown {
                ViewerFindBarView(model: model)
                Divider()
            }
            panes
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                toolbarItems
                Button("Find", systemImage: "magnifyingglass") {
                    model.toggleFindBar()
                }
                .help("Show or hide Find (⌘F)")
            }
            if model.editButton != .hidden {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        model.editInMarkdownStudio()
                    } label: {
                        Label("Edit in Markdown Studio", systemImage: "square.and.pencil")
                            .labelStyle(.titleAndIcon)
                    }
                    .disabled(model.editButton == .disabled)
                }
            }
            // In Edit in Markdown Studio's place while an evidence file's page is shown (15.9).
            if model.xcodeButton != .hidden {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        model.openInXcode()
                    } label: {
                        Label("Open in Xcode", systemImage: "hammer")
                            .labelStyle(.titleAndIcon)
                    }
                    .disabled(model.xcodeButton == .disabled)
                }
            }
        }
    }

    @ViewBuilder private var panes: some View {
        if model.tabs.isEmpty {
            if case .message(let message) = model.detail {
                ViewerMessageView(message: message, model: model)
            }
        } else {
            ZStack {
                ForEach(model.tabs) { tab in
                    let isCurrent = tab.id == model.currentTabID
                    ViewerTabPane(tab: tab, model: model, documentView: documentView)
                        .opacity(isCurrent ? 1 : 0)
                        .allowsHitTesting(isCurrent)
                        .accessibilityHidden(!isCurrent)
                }
            }
        }
    }
}

/// A tab's pane: its document, its folder's page or its evidence file's page, in its own page, or a message. Files,
/// folders' pages and evidence files' pages share the page, as a tab moves from one to another.
private struct ViewerTabPane: View {
    let tab: ViewerTab
    let model: any ViewerModeling
    let documentView: ViewerDocumentViewMaker

    var body: some View {
        if let document, case .open(let tree) = model.state {
            let id = tab.id
            documentView(ViewerDocumentRequest(
                document: document, root: tree.root,
                onOpenLocalFile: { path in model.openLinkedFile(path) },
                onFinderReady: { page in model.pageDidLoad(page, inTab: id) },
                onFindResult: { result in model.pageDidFind(result, inTab: id) }))
        } else if case .message(let message) = tab.detail {
            ViewerMessageView(message: message, model: model)
        }
    }

    /// The document the page shows: the file's, or the folder's page or the evidence file's page as Markdown (14.2,
    /// 15.8).
    private var document: MarkdownDocument? {
        switch tab.detail {
        case .document(let document): document
        case .folder(let page): ViewerFolderPageMarkdown.document(for: page)
        case .evidenceFile(let file): ViewerEvidencePageMarkdown.document(for: file)
        case .message: nil
        }
    }
}

/// A message in place of a document, with its symbol, or progress while something is being opened, with Cancel once
/// it has taken 5 seconds.
private struct ViewerMessageView: View {
    let message: ViewerMessage
    let model: any ViewerModeling

    var body: some View {
        if message.text.isEmpty {
            VStack(spacing: 16) {
                ProgressView(message.title)
                if model.isOpeningSlowly {
                    Text(ViewerMessages.openingSlowly)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Button("Cancel") { model.cancelOpening() }
                }
            }
            .padding()
        } else {
            ContentUnavailableView {
                Label(message.title, systemImage: ViewerMessages.symbol(for: message))
            } description: {
                Text(message.text)
            } actions: {
                if message.offersOpenButton {
                    Button("Open…") { model.showOpenPanel() }
                }
            }
        }
    }
}
