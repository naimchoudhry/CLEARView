// clear-implements: viewer-window#5.1
// clear-implements: viewer-window#5.2
// clear-implements: viewer-window#5.3
// clear-implements: viewer-window#10.4
// clear-implements: viewer-window#10.5
// clear-implements: viewer-window#12.1
// clear-implements: viewer-window#12.2
// clear-implements: viewer-window#12.3
// clear-implements: viewer-window#12.5
// clear-implements: viewer-window#12.6
import AppKit
import ProjectFilesContract
import SwiftUI
import ViewerWindowContract

/// The sidebar: a control choosing between its two sections, Files and Search, and the section chosen.
struct ViewerSidebar: View {
    let model: any ViewerModeling

    var body: some View {
        VStack(spacing: 0) {
            SidebarSectionPicker(mode: Binding(get: { model.sidebarMode }, set: { model.sidebarMode = $0 }))
            Divider()
            switch model.sidebarMode {
            case .files:
                ViewerFileList(model: model)
            case .search:
                ProjectSearchSection(model: model)
            }
        }
    }
}

/// Symbols for the two sections, as Xcode's navigator has them, the chosen one in the accent colour.
private struct SidebarSectionPicker: View {
    @Binding var mode: ViewerSidebarMode

    var body: some View {
        HStack(spacing: 14) {
            button(.files, symbol: "folder", help: "Files")
            button(.search, symbol: "magnifyingglass", help: "Search")
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
    }

    private func button(_ section: ViewerSidebarMode, symbol: String, help: String) -> some View {
        Button {
            mode = section
        } label: {
            Image(systemName: symbol)
                .frame(width: 24, height: 20)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .foregroundStyle(mode == section ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
        .help(help)
        .accessibilityLabel(help)
        .accessibilityAddTraits(mode == section ? .isSelected : [])
    }
}

/// The opened tree under a heading with the project's name. A click shows a file in the current tab; a ⌘-click, a
/// double-click or Open in New Tab opens it in a new tab.
private struct ViewerFileList: View {
    let model: any ViewerModeling
    /// The file the last plain click showed, and when: a double-click's first click.
    @State private var lastClick: (path: String, time: Date)?

    var body: some View {
        ScrollViewReader { proxy in
            List(selection: selection) {
                if let tree = openTree {
                    Section(tree.name) {
                        ForEach(tree.items) { item in
                            ViewerSidebarRow(item: item, model: model)
                        }
                    }
                }
            }
            .listStyle(.sidebar)
            .contextMenu(forSelectionType: String.self) { paths in
                if let path = paths.first {
                    Button("Open in New Tab") { model.openInNewTab(path) }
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
            if NSEvent.modifierFlags.contains(.command) {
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

/// The project search: its field, with the options menu at its start, the summary, and the results, each file
/// followed by its lines.
private struct ProjectSearchSection: View {
    let model: any ViewerModeling
    @FocusState private var isFieldFocused: Bool
    @State private var clickedRow: ResultRow?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            field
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
                ForEach(model.projectSearchResults) { result in
                    ResultFileRow(result: result)
                        .tag(ResultRow(path: result.file.relativePath, line: nil))
                    ForEach(result.lines, id: \.number) { line in
                        ResultLineRow(line: line)
                            .tag(ResultRow(path: result.file.relativePath, line: line.number))
                    }
                }
            }
            .listStyle(.sidebar)
            .onChange(of: clickedRow) { _, row in
                if let row { model.openSearchResult(row.path, line: row.line) }
            }
            .onChange(of: model.projectSearchResults) {
                clickedRow = nil
            }
        }
        .onChange(of: model.focusedField, initial: true) { _, field in
            guard field == .project else { return }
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
