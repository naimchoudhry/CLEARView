// clear-implements: viewer-window#1.1
// clear-implements: viewer-window#1.3
// clear-implements: viewer-window#2.1
// clear-implements: viewer-window#2.2
// clear-implements: viewer-window#3.3
// clear-implements: viewer-window#3.4
// clear-implements: viewer-window#3.6
// clear-implements: viewer-window#5.1
// clear-implements: viewer-window#5.2
// clear-implements: viewer-window#5.3
// clear-implements: viewer-window#5.4
// clear-implements: viewer-window#6.1
// clear-implements: viewer-window#6.2
// clear-implements: viewer-window#7.4
// clear-implements: viewer-window#8.1
// clear-implements: viewer-window#8.2
// clear-implements: viewer-window#8.3
import MarkdownViewContract
import ProjectFilesContract
import SwiftUI
import ViewerWindowContract

/// The window's content: the sidebar of Markdown files, the detail pane beside it, and the open panel.
struct ViewerWindowView: View {
    let model: any ViewerModeling
    let documentView: ViewerDocumentViewMaker

    var body: some View {
        NavigationSplitView {
            ViewerSidebar(model: model)
                .navigationSplitViewColumnWidth(min: 180, ideal: 260, max: 420)
        } detail: {
            ViewerDetailPane(model: model, documentView: documentView)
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
    }
}

/// The opened tree under a heading with the project's name; folders open and close, files can be selected.
private struct ViewerSidebar: View {
    let model: any ViewerModeling

    var body: some View {
        List(selection: Binding(get: { model.selection }, set: { model.select($0) })) {
            if let tree = openTree {
                Section(tree.name) {
                    ForEach(tree.items) { item in
                        ViewerSidebarRow(item: item, model: model)
                    }
                }
            }
        }
        .listStyle(.sidebar)
        // Each opened tree gets a list of its own: a list that swaps one tree's rows for another's can leave the
        // earlier tree's selected row drawn under the new rows.
        .id(openTree)
    }

    private var openTree: ProjectTree? {
        if case .open(let tree) = model.state { tree } else { nil }
    }
}

private struct ViewerSidebarRow: View {
    let item: ProjectItem
    let model: any ViewerModeling

    var body: some View {
        switch item {
        case .file(let file):
            Label(file.name, systemImage: "doc.text")
                .tag(file.relativePath)
        case .folder(let folder):
            DisclosureGroup(isExpanded: Binding(get: { model.expandedFolders.contains(folder.relativePath) },
                                                set: { model.setFolder(folder.relativePath, expanded: $0) })) {
                ForEach(folder.items) { item in
                    ViewerSidebarRow(item: item, model: model)
                }
            } label: {
                Label(folder.name, systemImage: "folder")
            }
        }
    }
}

/// The selected document, or a message saying why there isn't one, under a toolbar that offers to edit the document
/// in Markdown Studio when it's installed.
private struct ViewerDetailPane: View {
    let model: any ViewerModeling
    let documentView: ViewerDocumentViewMaker

    var body: some View {
        content
            .toolbar {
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
            }
    }

    @ViewBuilder private var content: some View {
        switch model.detail {
        case .document(let document):
            if case .open(let tree) = model.state {
                documentView(document, tree.root) { path in
                    model.openLinkedFile(path)
                }
            }
        case .message(let message):
            if case .loading = model.state {
                ProgressView(message.title)
            } else {
                ContentUnavailableView {
                    Label(message.title, systemImage: symbol)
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

    private var symbol: String {
        switch model.state {
        case .nothingOpen: "folder"
        case .loading: "hourglass"
        case .failed: "exclamationmark.triangle"
        case .open(let tree): tree.items.isEmpty ? "doc.questionmark" : model.selection == nil ? "sidebar.left" : "exclamationmark.triangle"
        }
    }
}
