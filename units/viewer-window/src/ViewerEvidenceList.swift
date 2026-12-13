// clear-implements: viewer-window#12.14
// clear-implements: viewer-window#15.1
// clear-implements: viewer-window#15.2
// clear-implements: viewer-window#15.3
// clear-implements: viewer-window#15.4
// clear-implements: viewer-window#15.5
// clear-implements: viewer-window#15.6
// clear-implements: viewer-window#15.7
// clear-implements: viewer-window#15.12
// clear-implements: viewer-window#15.13
// clear-implements: viewer-window#15.15
// clear-implements: viewer-window#15.19
// clear-implements: viewer-window#15.20
// clear-implements: viewer-window#15.21
import AppKit
import EvidenceContract
import SwiftUI
import ViewerWindowContract

/// The sidebar's Evidence section: the evidence index, each spec opening to its clauses and each clause to its tests,
/// below a line saying why when its records weren't read; or that it is being read, or why it can't be.
struct ViewerEvidenceList: View {
    let model: any ViewerModeling

    var body: some View {
        switch model.evidence {
        case .notRead, .reading:
            ProgressView("Reading the evidence…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed(let message):
            ContentUnavailableView(message.title, systemImage: "exclamationmark.triangle", description: Text(message.text))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .read(let index) where index.specs.isEmpty:
            ContentUnavailableView("No Specs", systemImage: "checkmark.diamond",
                                   description: Text("No folder in specs holds a requirements.md."))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .read(let index):
            VStack(spacing: 0) {
                if let note = ViewerEvidenceLabels.recordsNote(index.records) {
                    EvidenceRecordsNote(note: note)
                }
                EvidenceIndexList(specs: index.specs, model: model)
            }
        }
    }
}

/// The line above the specs saying why the list shows no reports or approvals (15.15): a heading, not a row, so it
/// can't be selected or reached with the arrow keys.
private struct EvidenceRecordsNote: View {
    let note: ViewerEvidenceLabel

    var body: some View {
        EvidenceStateLabel(label: note,
                           symbol: note.tone == .warning ? "exclamationmark.triangle.fill" : "info.circle")
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 2)
    }
}

/// A row of the list: a spec, a clause, or a test under the clause it's listed under, as a test that cites several
/// clauses has a row under each.
private struct EvidenceRowID: Hashable {
    let row: ViewerEvidenceRow
    /// The rows it's listed under, as `expandedEvidence` names them: a clause's spec, and a test's spec and clause,
    /// `<spec>#<id>`.
    let holders: [String]
}

/// The specs, their clauses and their tests. A click shows a row in the current tab, and ⌘-click or a double-click
/// in a new tab; the rows have no shortcut menu, as nothing here changes evidence (15.13).
private struct EvidenceIndexList: View {
    let specs: [EvidenceSpec]
    let model: any ViewerModeling
    @State private var selection: EvidenceRowID?
    /// The row the last plain click showed, and when: a double-click's first click.
    @State private var lastClick: (row: EvidenceRowID, time: Date)?
    /// Whether the list has keyboard focus, which any click in it gives it, as the Files list's (15.12).
    @FocusState private var isListFocused: Bool

    var body: some View {
        List(selection: selectionBinding) {
            ForEach(specs) { spec in
                EvidenceSpecRow(spec: spec, model: model)
            }
        }
        .listStyle(.sidebar)
        .environment(\.evidenceRowMark, EvidenceRowMarkState(selected: selectionBinding.wrappedValue,
                                                              focused: isListFocused))
        .focused($isListFocused)
        .simultaneousGesture(TapGesture().onEnded { isListFocused = true })
        .contextMenu(forSelectionType: EvidenceRowID.self) { _ in
        } primaryAction: { rows in
            guard let row = rows.first else { return }
            if let lastClick, lastClick.row == row,
               Date().timeIntervalSince(lastClick.time) <= NSEvent.doubleClickInterval {
                model.openEvidenceInNewTabFromDoubleClick(row.row)
            } else {
                model.openEvidenceInNewTab(row.row)
            }
        }
    }

    /// The selection, given to the list only while its row is listed: a list whose selected row is closed away can
    /// later leave that row's highlight on the row that takes its place. Opening its rows again selects it again.
    private var selectionBinding: Binding<EvidenceRowID?> {
        let listed = selection.flatMap { row in row.holders.allSatisfy(model.expandedEvidence.contains) ? row : nil }
        return Binding(get: { listed }, set: { row in
            if isCommandClick {
                // ⌘-clicking the selected row deselects it: that row is the one to open.
                if let opened = row ?? listed {
                    model.openEvidenceInNewTab(opened.row)
                    selection = opened
                }
                return
            }
            selection = row
            lastClick = row.map { ($0, Date()) }
            if let row {
                model.showEvidence(row.row)
            }
        })
    }
}

/// The selected row, while the list shows it, and whether the list has keyboard focus: what each row needs to mark
/// itself (15.21).
private struct EvidenceRowMarkState {
    var selected: EvidenceRowID?
    var focused = false
}

private extension EnvironmentValues {
    @Entry var evidenceRowMark = EvidenceRowMarkState()
}

private extension View {
    /// Tags the view as the row `id`, and marks it while it is selected (15.21).
    func evidenceRow(_ id: EvidenceRowID) -> some View {
        modifier(EvidenceRowMark(id: id))
    }
}

/// A row's tag, and its mark while it is selected: a light tint of the accent colour while the list has keyboard
/// focus in the active window, and grey otherwise, in place of the table's own selection, so that its text, symbols
/// and labels keep their colours (15.21), as the Tasks list marks its selected task (16.7).
private struct EvidenceRowMark: ViewModifier {
    let id: EvidenceRowID
    @Environment(\.evidenceRowMark) private var mark
    @Environment(\.appearsActive) private var appearsActive

    func body(content: Content) -> some View {
        content
            .background(EvidenceListNoHighlight())
            .tag(id)
            .listRowBackground(tint)
    }

    @ViewBuilder private var tint: some View {
        if mark.selected == id {
            RoundedRectangle(cornerRadius: 8)
                .fill(mark.focused && appearsActive ? AnyShapeStyle(.tint.opacity(0.18)) : AnyShapeStyle(.quaternary))
                .padding(.horizontal, 10)
        }
    }
}

/// A spec: its name and its Gate 2 state, opening to its clauses.
private struct EvidenceSpecRow: View {
    let spec: EvidenceSpec
    let model: any ViewerModeling

    var body: some View {
        DisclosureGroup(isExpanded: Binding(get: { model.expandedEvidence.contains(spec.name) },
                                            set: { model.setEvidenceRow(spec.name, expanded: $0) })) {
            ForEach(spec.clauses) { clause in
                EvidenceClauseRow(spec: spec.name, clause: clause, model: model)
            }
        } label: {
            HStack(spacing: 6) {
                Label(spec.name, systemImage: "list.bullet.rectangle")
                    .lineLimit(1)
                Spacer(minLength: 4)
                if let gate2 = ViewerEvidenceLabels.gate2(spec.gate2) {
                    EvidenceStateLabel(label: gate2, symbol: Self.symbol(of: spec.gate2))
                }
            }
            .evidenceRow(EvidenceRowID(row: .spec(spec.name), holders: []))
        }
    }

    /// A green checkmark for a current approval and an orange exclamation mark for a lapsed one (15.2).
    private static func symbol(of gate2: EvidenceGate2) -> String? {
        switch gate2 {
        case .current: "checkmark.circle.fill"
        case .lapsed: "exclamationmark.circle.fill"
        case .none, .notApplicable: nil
        }
    }
}

/// A clause: its ID, its statement on one line, the No tests flag and its result, opening to its tests.
private struct EvidenceClauseRow: View {
    let spec: String
    let clause: EvidenceClause
    let model: any ViewerModeling

    private var key: String { "\(spec)#\(clause.id)" }

    var body: some View {
        if clause.tests.isEmpty {
            label
        } else {
            DisclosureGroup(isExpanded: Binding(get: { model.expandedEvidence.contains(key) },
                                                set: { model.setEvidenceRow(key, expanded: $0) })) {
                ForEach(clause.tests) { test in
                    EvidenceTestRow(test: test)
                        .evidenceRow(EvidenceRowID(row: .test(test), holders: [spec, key]))
                }
            } label: {
                label
            }
        }
    }

    private var label: some View {
        HStack(spacing: 6) {
            // The ID is never cut: the statement gives way to the labels after it.
            Text(clause.id)
                .fontWeight(.semibold)
                .monospacedDigit()
                .fixedSize()
            Text(clause.statement)
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: 4)
            if let flag = ViewerEvidenceLabels.flag(clause) {
                EvidenceStateLabel(label: flag, symbol: "exclamationmark.triangle.fill")
            }
            EvidenceStateLabel(label: ViewerEvidenceLabels.result(clause), symbol: nil)
            if let check = ViewerEvidenceLabels.productCheck(clause) {
                productCheck(check)
            }
        }
        .evidenceRow(EvidenceRowID(row: .clause(spec: spec, id: clause.id), holders: [spec]))
    }

    /// Who checked the clause on the built product, or whom it waits for, after its result (15.19); "Observed" shows
    /// the auditor's observation, in a new tab for ⌘-click (15.20).
    @ViewBuilder private func productCheck(_ check: ViewerProductCheckLabel) -> some View {
        let label = EvidenceStateLabel(label: ViewerEvidenceLabel(text: check.text, help: check.help, tone: .quiet),
                                       symbol: check.symbol)
        if let path = check.observation {
            Button {
                if isCommandClick {
                    model.openObservationInNewTab(clause.id, in: path)
                } else {
                    model.showObservation(clause.id, in: path)
                }
            } label: {
                label
            }
            .buttonStyle(.plain)
        } else {
            label
        }
    }
}

/// A test: its name, and under it in the secondary colour its comment and, when it's disabled, what it needs. Its
/// diamond is centred on that text and starts where its clause's ID does, though the outline sets the row a level
/// further in.
private struct EvidenceTestRow: View {
    let test: EvidenceTest

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 1) {
                Text(test.name)
                    .lineLimit(3)
                if let comment = test.comment {
                    Text(comment)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                if let note = ViewerEvidenceLabels.testNote(test) {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        } icon: {
            Image(systemName: "diamond")
        }
        .labelStyle(CentredIconLabelStyle())
        .padding(.leading, -sidebarOutlineIndent)
    }
}

/// Stops the Evidence list's table drawing its own selection, a block of the accent colour that turns the row's text
/// white, so that the selected row can mark itself with a light tint and keep its colours (15.21). It sits behind each
/// row, finds the table above it, and does it again on each update, in case the list sets its table up again. It
/// takes no clicks. The Tasks list has its own, as a change to that file lapses the hand checks of all its clauses.
private struct EvidenceListNoHighlight: NSViewRepresentable {
    final class Marker: NSView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            removeHighlight()
        }

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        func removeHighlight() {
            var view = superview
            while let current = view, !(current is NSTableView) { view = current.superview }
            if let table = view as? NSTableView, table.selectionHighlightStyle != .none {
                table.selectionHighlightStyle = .none
            }
        }
    }

    func makeNSView(context: Context) -> Marker { Marker() }

    func updateNSView(_ marker: Marker, context: Context) {
        marker.removeHighlight()
    }
}

/// How far a sidebar list sets each level of its outline in from the one above: 12 points at every sidebar icon size,
/// the indentation of the outline view AppKit draws the list with (seen with a probe on macOS 27).
private let sidebarOutlineIndent: CGFloat = 12

/// A label with its icon at the text's size, centred on its title, in the colours the sidebar gives its labels' icons.
private struct CentredIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            SidebarLabelIcon(icon: configuration.icon)
            configuration.title
        }
    }
}

/// An icon coloured as the sidebar colours its labels' icons, which a label style of its own doesn't get: the accent
/// colour in the active window, white on a selected row of the focused list, and grey in a window that isn't active.
struct SidebarLabelIcon: View {
    let icon: LabelStyleConfiguration.Icon
    @Environment(\.appearsActive) private var appearsActive
    @Environment(\.backgroundProminence) private var prominence

    var body: some View {
        icon.foregroundStyle(prominence == .increased ? AnyShapeStyle(.primary)
                             : appearsActive ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
    }
}

/// A state's words in its colour, after its symbol, if it has one, with its help tag.
struct EvidenceStateLabel: View {
    let label: ViewerEvidenceLabel
    let symbol: String?

    var body: some View {
        HStack(spacing: 3) {
            if let symbol {
                Image(systemName: symbol)
            }
            Text(label.text)
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(Self.style(of: label.tone))
        .lineLimit(1)
        .fixedSize()
        .help(label.help)
    }

    private static func style(of tone: ViewerEvidenceTone) -> AnyShapeStyle {
        switch tone {
        case .good: AnyShapeStyle(.green)
        case .bad: AnyShapeStyle(.red)
        case .warning: AnyShapeStyle(.orange)
        case .quiet: AnyShapeStyle(.secondary)
        }
    }
}
