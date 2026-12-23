// clear-implements: viewer-window#5.2
// clear-implements: viewer-window#5.9
// clear-implements: viewer-window#5.10
// clear-implements: viewer-window#5.13
// clear-implements: viewer-window#5.15
// clear-implements: viewer-window#5.16
// clear-implements: viewer-window#8.5
// clear-implements: viewer-window#8.6
// clear-implements: viewer-window#8.7
// clear-implements: viewer-window#10.4
// clear-implements: viewer-window#10.5
// clear-implements: viewer-window#12.2
// clear-implements: viewer-window#12.3
// clear-implements: viewer-window#12.5
// clear-implements: viewer-window#12.6
// clear-implements: viewer-window#12.9
// clear-implements: viewer-window#12.10
// clear-implements: viewer-window#12.14
// clear-implements: viewer-window#12.15
// clear-implements: viewer-window#12.16
// clear-implements: viewer-window#18.7
import AppKit
import ProjectFilesContract
import SwiftUI
import ViewerWindowContract

/// The sidebar: a control choosing between its sections, Files, Evidence and Tasks in a CLEAR project, and Search,
/// and the section chosen; Evidence and Tasks start with whose they are when they show the main checkout's.
struct ViewerSidebar: View {
    let model: any ViewerModeling
    /// Opens the main checkout from the line that says whose Evidence and Tasks a worktree shows (18.7).
    let windows: any ViewerWindowsModeling

    var body: some View {
        VStack(spacing: 0) {
            SidebarSectionPicker(modes: model.sidebarModes,
                                 mode: Binding(get: { model.sidebarMode }, set: { model.sidebarMode = $0 }))
            switch model.sidebarMode {
            case .files:
                ViewerFileList(model: model)
            case .evidence:
                ViewerSectionsNote(model: model, windows: windows)
                ViewerEvidenceList(model: model)
            case .tasks:
                ViewerSectionsNote(model: model, windows: windows)
                ViewerTasksList(model: model)
            case .search:
                ProjectSearchSection(model: model)
            }
        }
        // The control stays at the top of the sidebar whatever its section shows, a message as much as a list (12.15).
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

/// Whether the click being handled was made with ⌘ held, as the click itself says, not the keyboard's state as the
/// list handles it: the same for a person's ⌘-click, and true too for one that a tool makes, holding ⌘ only in the
/// click (10.4, 15.6, 16.5).
@MainActor var isCommandClick: Bool {
    (NSApp.currentEvent?.modifierFlags ?? NSEvent.modifierFlags).contains(.command)
}

/// Symbols for the sections in one pill across the sidebar, as Xcode's navigator bar has its tools: each in the
/// middle of its part, the chosen one in the accent colour on a grey circle, the others in the primary colour.
private struct SidebarSectionPicker: View {
    let modes: [ViewerSidebarMode]
    @Binding var mode: ViewerSidebarMode

    /// The grey circle behind the chosen symbol.
    private static let chosen = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? .white.withAlphaComponent(0.12) : .black.withAlphaComponent(0.075)
    })

    var body: some View {
        HStack(spacing: 0) {
            ForEach(modes, id: \.self) { section in
                switch section {
                case .files: button(.files, symbol: "folder", help: "Files")
                case .evidence: button(.evidence, symbol: "checkmark.diamond", help: "Evidence")
                case .tasks: button(.tasks, symbol: "checklist", help: "Tasks")
                case .search: button(.search, symbol: "magnifyingglass", help: "Search")
                }
            }
        }
        .padding(2)
        .modifier(SidebarSectionPill())
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
    }

    private func button(_ section: ViewerSidebarMode, symbol: String, help: String) -> some View {
        Button {
            mode = section
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 15))
                .frame(width: 26, height: 26)
                .background {
                    if mode == section {
                        Circle().fill(Self.chosen)
                    }
                }
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(mode == section ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
        .help(help)
        .accessibilityLabel(help)
        .accessibilityAddTraits(mode == section ? .isSelected : [])
    }
}

/// The pill behind the symbols: glass on macOS 26 and later, as Xcode's navigator bar is, and before that the
/// window's material with a hairline edge.
private struct SidebarSectionPill: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26, *) {
            content.glassEffect(.regular, in: Capsule())
        } else {
            content
                .background(.regularMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(.separator, lineWidth: 0.5))
        }
    }
}

/// The opened tree under a heading with the project's name. A click shows a file, or a folder's page, in the current
/// tab; a ⌘-click, a double-click or Open in New Tab opens it in a new tab, and Show in Finder shows it in Finder.
/// While Markdown Studio is installed, the shortcut menu also opens a file, or a folder's own files, in it.
private struct ViewerFileList: View {
    let model: any ViewerModeling
    /// The file or folder the last plain click showed, and when: a double-click's first click.
    @State private var lastClick: (path: String, time: Date)?
    /// Whether the list has keyboard focus, which any click in it gives it, so the arrow keys then move through its
    /// rows. Built with the macOS 27 SDK, a sidebar list doesn't take focus when clicked, as it did with macOS 15's.
    @FocusState private var isListFocused: Bool

    var body: some View {
        ScrollViewReader { proxy in
            List(selection: selection) {
                if let tree = openTree {
                    let isCLEARProject = ViewerFolderSymbol.isCLEARProject(tree)
                    // The heading is the window's title for the folder (5.15, 6.5).
                    Section(tree.kind == .folder ? model.windowTitle : tree.name) {
                        ForEach(tree.items) { item in
                            ViewerSidebarRow(item: item, isCLEARProject: isCLEARProject, model: model)
                        }
                    }
                }
            }
            .listStyle(.sidebar)
            .focused($isListFocused)
            .simultaneousGesture(TapGesture().onEnded { isListFocused = true })
            .contextMenu(forSelectionType: String.self) { paths in
                if let path = paths.first {
                    Button("Open in New Tab") { model.openInNewTab(path) }
                    Divider()
                    Button("Show in Finder") { model.showInFinder(path) }
                    switch model.editMenuItem(for: path) {
                    case .hidden:
                        EmptyView()
                    case .editFile:
                        Button("Edit in Markdown Studio") { model.editInMarkdownStudio(path) }
                    case .editAllFiles:
                        Button("Edit All Files in Markdown Studio") { model.editInMarkdownStudio(path) }
                    }
                }
            } primaryAction: { paths in
                guard let path = paths.first else { return }
                if let lastClick, lastClick.path == path,
                   Date().timeIntervalSince(lastClick.time) <= NSEvent.doubleClickInterval {
                    model.openInNewTabFromDoubleClick(path)
                } else {
                    model.openInNewTab(path)
                }
            }
            // Another tab made current: its file's row comes into view.
            .onChange(of: model.selection) { _, selection in
                if let selection { proxy.scrollTo(selection) }
            }
        }
        // Each opened tree gets a list of its own: a list that swaps one tree's rows for another's can leave the
        // earlier tree's selected row drawn under the new rows.
        .id(openTree)
    }

    private var openTree: ProjectTree? {
        if case .open(let tree) = model.state { tree } else { nil }
    }

    private var selection: Binding<String?> {
        Binding(get: { model.selection }, set: { path in
            if isCommandClick {
                // ⌘-clicking the selected row deselects it: that row is the one to open.
                if let path = path ?? model.selection { model.openInNewTab(path) }
                return
            }
            lastClick = path.map { ($0, Date()) }
            model.select(path)
        })
    }
}

private struct ViewerSidebarRow: View {
    let item: ProjectItem
    /// Whether the opened tree is a CLEAR project's, whose folders have symbols of their own.
    let isCLEARProject: Bool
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
                    ViewerSidebarRow(item: item, isCLEARProject: isCLEARProject, model: model)
                }
            } label: {
                Label {
                    Text(folder.name)
                } icon: {
                    // Each symbol takes the plain folder symbol's room, as in Finder's sidebar, so a taller symbol
                    // doesn't make its row taller than the others.
                    Image(systemName: ViewerFolderSymbol.plain)
                        .hidden()
                        .overlay {
                            Image(systemName: ViewerFolderSymbol.symbol(of: folder.relativePath,
                                                                        isCLEARProject: isCLEARProject))
                        }
                }
                .tag(folder.relativePath)
            }
        }
    }
}

/// Each folder's symbol in the sidebar. In a CLEAR project, CLEAR's folders have symbols of their own, by the kind
/// of folder each is (`ViewerFolderKind`); every other folder has the plain folder symbol.
enum ViewerFolderSymbol {
    static let plain = "folder"

    /// A CLEAR project's tree lists its rules, `clear/rules.md`.
    static func isCLEARProject(_ tree: ProjectTree) -> Bool {
        tree.items.contains { item in
            guard case .folder(let folder) = item, folder.relativePath == "clear" else { return false }
            return folder.items.contains { item in
                if case .file(let file) = item { file.relativePath == "clear/rules.md" } else { false }
            }
        }
    }

    static func symbol(of relativePath: String, isCLEARProject: Bool) -> String {
        guard isCLEARProject else { return plain }
        return ViewerFolderKind.of(relativePath)?.symbol ?? plain
    }
}

/// The project search: its field, with the options menu at its start, the summary, and the results, each file
/// followed by its lines.
private struct ProjectSearchSection: View {
    let model: any ViewerModeling
    @FocusState private var isFieldFocused: Bool
    /// Whether the field is on screen: while the sidebar is hidden, the field can't take keyboard focus (12.16).
    @State private var isFieldOnScreen = false
    @State private var clickedRow: ResultRow?
    /// Whether the results have keyboard focus, which any click in them gives them, as the Files list's.
    @FocusState private var isResultsFocused: Bool
    /// The results' rows, made again only when the results change.
    @State private var resultItems: [ResultItem]

    init(model: any ViewerModeling) {
        self.model = model
        // The section shows the results it appears with at once, rather than an empty list for its first render.
        _resultItems = State(initialValue: ResultItem.items(of: model.projectSearchResults))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            field
                .background(ViewerOnScreen(isOnScreen: $isFieldOnScreen))
                .padding(.horizontal, 8)
                .padding(.top, 8)
            if let error = model.projectSearchError {
                Text(error)
                    .font(.callout)
                    .foregroundStyle(.red)
                    .padding(.horizontal, 12)
            } else if !model.projectSearchSummary.isEmpty {
                Text(model.projectSearchSummary)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 12)
            }
            List(selection: $clickedRow) {
                ForEach(resultItems) { item in
                    ResultItemRow(item: item)
                        .tag(item.id)
                }
            }
            .listStyle(.sidebar)
            .focused($isResultsFocused)
            .simultaneousGesture(TapGesture().onEnded { isResultsFocused = true })
            .onChange(of: clickedRow) { _, row in
                if let row { model.openSearchResult(row.path, line: row.line) }
            }
            .onChange(of: model.projectSearchResults) { _, results in
                resultItems = ResultItem.items(of: results)
                clickedRow = nil
            }
        }
        .onChange(of: model.focusedField == .project && isFieldOnScreen, initial: true) { _, takesFocus in
            guard takesFocus else { return }
            isFieldFocused = true
            model.focusedField = nil
        }
    }

    private var field: some View {
        HStack(spacing: 6) {
            SearchOptionsMenu(matchCase: queryBinding(\.matchCase),
                              usesRegularExpression: queryBinding(\.usesRegularExpression),
                              wrapsAround: nil,
                              mode: Binding(get: { model.projectSearch.mode.rawValue },
                                            set: { raw in
                                                if let mode = ProjectSearchMode(rawValue: raw) {
                                                    queryBinding(\.mode).wrappedValue = mode
                                                }
                                            }))
            TextField("Search in Files", text: queryBinding(\.text))
                .textFieldStyle(.plain)
                .focused($isFieldFocused)
            if !model.projectSearch.text.isEmpty {
                Button("Clear", systemImage: "xmark.circle.fill") { queryBinding(\.text).wrappedValue = "" }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(.background, in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.separator))
    }

    /// One of the project search's settings, changing which searches again.
    private func queryBinding<Value>(_ keyPath: WritableKeyPath<ProjectSearchQuery, Value>) -> Binding<Value> {
        Binding(get: { model.projectSearch[keyPath: keyPath] }, set: { value in
            var query = model.projectSearch
            query[keyPath: keyPath] = value
            model.setProjectSearch(query)
        })
    }
}

/// A clicked result: a file's row (`line` nil) or one of its lines.
private struct ResultRow: Hashable {
    let path: String
    let line: Int?
}

/// A row of the results: a file, or one of its lines.
private struct ResultItem: Identifiable {
    enum Content {
        case file(ProjectSearchFileResult)
        case line(ProjectSearchLine)
    }

    /// The file's path and the line's number. Line numbers alone repeat from file to file, and rows sharing an
    /// identity showed one file's lines under another.
    let id: ResultRow
    let content: Content

    /// Each file, followed by its lines.
    static func items(of results: [ProjectSearchFileResult]) -> [ResultItem] {
        results.flatMap { result in
            let path = result.file.relativePath
            return [ResultItem(id: ResultRow(path: path, line: nil), content: .file(result))]
                + result.lines.map { ResultItem(id: ResultRow(path: path, line: $0.number), content: .line($0)) }
        }
    }
}

/// A result's row: one view, whichever it shows, so the list can identify its rows from their items alone.
private struct ResultItemRow: View {
    let item: ResultItem

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            switch item.content {
            case .file(let result):
                ResultFileRow(result: result)
            case .line(let line):
                ResultLineRow(line: line)
            }
        }
    }
}

/// A file holding matches: its name, its folder's path and how many matches it holds.
private struct ResultFileRow: View {
    let result: ProjectSearchFileResult

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "doc.text")
                .foregroundStyle(.secondary)
            Text(result.file.name)
                .lineLimit(1)
            Text(folder)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.head)
            Spacer(minLength: 4)
            Text("\(result.lines.reduce(0) { $0 + $1.matches.count })")
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .padding(.horizontal, 6)
                .background(.quaternary, in: Capsule())
        }
    }

    private var folder: String {
        result.file.relativePath.split(separator: "/").dropLast().joined(separator: "/")
    }
}

/// A line holding matches: its number, and its text with the matches highlighted.
private struct ResultLineRow: View {
    let line: ProjectSearchLine

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text("\(line.number)")
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(minWidth: 22, alignment: .trailing)
            Text(Self.snippet(of: line))
                .lineLimit(1)
        }
        .padding(.leading, 14)
    }

    /// The line's text from just before its first match, so the match shows in a narrow sidebar, with each match in
    /// the find highlight's colours.
    static func snippet(of line: ProjectSearchLine) -> AttributedString {
        let units = Array(line.text.utf16)
        let indent = units.prefix { $0 == 0x20 || $0 == 0x09 }.count
        var start = indent
        if let first = line.matches.first?.lowerBound, first - start > 40 {
            start = first - 16
            if start < units.count, UTF16.isTrailSurrogate(units[start]) { start += 1 }
        }
        func text(_ range: Range<Int>) -> String {
            String(decoding: units[range.clamped(to: 0..<units.count)], as: UTF16.self)
        }
        var snippet = AttributedString(start > indent ? "…" : "")
        var position = start
        for match in line.matches where match.upperBound > position {
            let lower = max(match.lowerBound, position)
            snippet += AttributedString(text(position..<lower))
            var found = AttributedString(text(lower..<match.upperBound))
            found.backgroundColor = Color(red: 1, green: 200 / 255, blue: 0)
            found.foregroundColor = Color(red: 31 / 255, green: 35 / 255, blue: 40 / 255)
            snippet += found
            position = match.upperBound
        }
        snippet += AttributedString(text(position..<max(position, units.count)))
        return snippet
    }
}

/// A search field's options: Match Case, Regular Expression and, for the find bar, Wrap Around; then the mode. Its
/// symbol is filled while Regular Expression is on.
struct SearchOptionsMenu: View {
    @Binding var matchCase: Bool
    @Binding var usesRegularExpression: Bool
    let wrapsAround: Binding<Bool>?
    /// The mode's raw value, shared by the find bar's and the project search's modes.
    @Binding var mode: String

    static let modes: [(rawValue: String, title: String)] = [
        ("contains", "Contains"), ("startsWith", "Starts With"), ("wholeWord", "Whole Word"), ("endsWith", "Ends With"),
    ]

    var body: some View {
        Menu {
            Toggle("Match Case", isOn: $matchCase)
            Toggle("Regular Expression", isOn: $usesRegularExpression)
            if let wrapsAround {
                Toggle("Wrap Around", isOn: wrapsAround)
            }
            Divider()
            Picker("Match", selection: $mode) {
                ForEach(Self.modes, id: \.rawValue) { mode in
                    Text(mode.title).tag(mode.rawValue)
                }
            }
            .pickerStyle(.inline)
        } label: {
            Image(systemName: usesRegularExpression ? "magnifyingglass.circle.fill" : "magnifyingglass")
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.visible)
        .fixedSize()
        .help("Search options")
    }
}
