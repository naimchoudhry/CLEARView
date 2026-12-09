// clear-implements: viewer-window#16.2
// clear-implements: viewer-window#16.4
// clear-implements: viewer-window#16.5
// clear-implements: viewer-window#16.7
// clear-implements: viewer-window#16.8
// clear-implements: viewer-window#16.9
// clear-implements: viewer-window#16.10
// clear-implements: viewer-window#16.11
// clear-implements: viewer-window#16.12
// clear-implements: viewer-window#16.13
// clear-implements: viewer-window#16.14
// clear-implements: viewer-window#16.15
import AppKit
import EvidenceContract
import SwiftUI
import ViewerWindowContract

/// The sidebar's Tasks section: what remains to be done in a CLEAR project, as `clear/bin/clear todo` last wrote it,
/// under a line saying how current the list is, with a Refresh button; or that it is being read, or why it can't be.
/// A task's buttons carry it out once the person has confirmed what will run; nothing here runs a program or writes a
/// file itself: the model runs the project's `clear/bin/clear` (16.8).
struct ViewerTasksList: View {
    let model: any ViewerModeling

    var body: some View {
        switch model.tasks {
        case .notRead, .reading:
            ProgressView("Reading the list…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed(let message):
            ContentUnavailableView {
                Label(message.title, systemImage: "exclamationmark.triangle")
            } description: {
                Text(verbatim: message.text)
            } actions: {
                if model.isRefreshingTasks {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Button("Refresh") { model.refreshTasks() }
                }
            }
        case .noList:
            VStack(spacing: 0) {
                TasksListNote(list: nil, model: model)
                TasksListMessage(text: "Refresh to list what remains to be done")
            }
        case .noRepository:
            VStack(spacing: 0) {
                TasksListNote(list: nil, holdsRepository: false, model: model)
                TasksListMessage(text: "Open a git clone of the project to list what remains to be done")
            }
        case .read(let list):
            VStack(spacing: 0) {
                TasksListNote(list: list, model: model)
                if list.tasks.isEmpty {
                    TasksListMessage(text: "Nothing is outstanding")
                } else {
                    TaskGroupsList(list: list, model: model)
                }
            }
        }
    }
}

/// The line above the groups saying how current the list is, with the Refresh button, or "Updating…" while the list
/// is refreshed (16.9, 16.15): a heading, not a row, so it can't be selected or reached with the arrow keys. Its
/// shortcut menu stops allowing the project's `clear/bin/clear` to run (16.10).
private struct TasksListNote: View {
    let list: EvidenceTaskList?
    /// False in a folder with no git repository, where `clear/bin/clear` can't run, so there is no Refresh (16.15).
    var holdsRepository = true
    let model: any ViewerModeling

    var body: some View {
        HStack(spacing: 6) {
            if !holdsRepository {
                EvidenceStateLabel(label: ViewerTaskLabels.noRepositoryNote, symbol: "info.circle")
                Spacer(minLength: 4)
            } else if model.isRefreshingTasks {
                EvidenceStateLabel(label: ViewerEvidenceLabel(text: "Updating…",
                                                              help: "Bringing the list up to date with "
                                                                  + ViewerTaskLabels.listCommand,
                                                              tone: .quiet),
                                   symbol: "arrow.clockwise")
                Spacer(minLength: 4)
                ProgressView()
                    .controlSize(.small)
            } else {
                let note = ViewerTaskLabels.listNote(list)
                EvidenceStateLabel(label: note, symbol: note.tone == .warning ? "exclamationmark.triangle.fill"
                                                                              : list == nil ? "info.circle" : "checkmark.circle")
                Spacer(minLength: 4)
                Button {
                    model.refreshTasks()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.borderless)
                .help("Refresh the list with \(ViewerTaskLabels.listCommand)")
                .accessibilityLabel("Refresh")
            }
        }
        .frame(maxWidth: .infinity, minHeight: 18, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 2)
        .contentShape(Rectangle())
        .contextMenu {
            if model.isClearAllowed {
                Button("Don't Run This Project's clear") { model.setClearAllowed(false) }
            }
        }
    }
}

/// What the section says in place of its sections.
private struct TasksListMessage: View {
    let text: String

    var body: some View {
        Text(text)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// A small button that puts a command on the general pasteboard, then shows a green checkmark for 1.5 seconds
/// (16.4).
private struct CopyCommandButton: View {
    let command: String
    /// When the last click copied the command, while its checkmark shows; a click in that time starts it again.
    @State private var copiedAt: Date?

    var body: some View {
        let copied = copiedAt != nil
        Button {
            ViewerTaskLabels.copy(command, to: .general)
            copiedAt = .now
            AccessibilityNotification.Announcement("Copied").post()
        } label: {
            // Both symbols stay in place, so that the button keeps its size and the command beside it doesn't move.
            ZStack {
                Image(systemName: "doc.on.doc")
                    .opacity(copied ? 0 : 1)
                Image(systemName: "checkmark")
                    .fontWeight(.semibold)
                    .foregroundStyle(ViewerTaskLabels.green)
                    .opacity(copied ? 1 : 0)
                    .symbolEffect(.bounce, value: copiedAt)
            }
            .animation(.easeInOut(duration: 0.15), value: copied)
        }
        .buttonStyle(.borderless)
        .help(copied ? "Copied" : "Copy “\(command)”")
        .accessibilityLabel("Copy Command")
        .task(id: copiedAt) {
            guard copiedAt != nil else { return }
            try? await Task.sleep(for: .seconds(1.5))
            if !Task.isCancelled { copiedAt = nil }
        }
    }
}

/// An action of a task that the person chose, to confirm before it runs (16.12).
private struct ChosenAction: Identifiable {
    let task: EvidenceTask
    let action: EvidenceTaskAction
    /// Its place among the task's actions.
    let index: Int

    var id: String { "\(task.id)\n\(index)" }
}

/// A section for each kind with tasks, each under its title with its count. A click shows a task in the current tab,
/// and ⌘-click or a double-click in a new tab; Up and Down only select, and Return shows the selected task (16.5,
/// 16.7). The selected task is marked with a light tint, not the table's own selection (16.7). A task's buttons and
/// menu items ask first, in a sheet, and the model carries out what the person confirms (16.11–16.13).
private struct TaskGroupsList: View {
    let list: EvidenceTaskList
    let model: any ViewerModeling
    @Environment(\.appearsActive) private var appearsActive
    @State private var selection: String?
    /// The task the last plain click showed, and when: a double-click's first click.
    @State private var lastClick: (id: String, time: Date)?
    /// Whether the list has keyboard focus, which any click in it gives it, as the Files list's (16.7).
    @FocusState private var isListFocused: Bool
    /// The action whose sheet is shown.
    @State private var confirming: ChosenAction?
    /// The action the person confirmed, with the note, carried out once its sheet has gone: a question about allowing
    /// the project (16.10) can then be asked in a sheet of its own.
    @State private var confirmed: (choice: ChosenAction, note: String?)?

    var body: some View {
        List(selection: selectionBinding) {
            ForEach(ViewerTaskLabels.groups(list)) { group in
                Section {
                    ForEach(group.tasks) { task in
                        TaskRow(task: task, model: model) { index in choose(task, index) }
                            .background(TasksListNoHighlight())
                            .tag(task.id)
                            .listRowBackground(selectionTint(task))
                    }
                } header: {
                    HStack {
                        Text(group.title)
                        Spacer(minLength: 4)
                        Text("\(group.tasks.count)")
                            .monospacedDigit()
                    }
                }
            }
        }
        .listStyle(.sidebar)
        .focused($isListFocused)
        .simultaneousGesture(TapGesture().onEnded { isListFocused = true })
        // Right and Left change nothing here: the list has no rows to open or close (16.7).
        .onKeyPress(keys: [.leftArrow, .rightArrow]) { _ in .handled }
        .contextMenu(forSelectionType: String.self) { ids in
            if let task = ids.first.flatMap(task(withID:)) {
                if let command = task.command {
                    Button("Copy Command") { ViewerTaskLabels.copy(command, to: .general) }
                }
                if !isBusy(task) {
                    ForEach(Array(task.actions.enumerated()), id: \.offset) { index, action in
                        if let title = ViewerTaskLabels.actionTitle(action.kind) {
                            Button(title) { choose(task, index) }
                        }
                    }
                }
            }
        } primaryAction: { ids in
            guard let task = ids.first.flatMap(task(withID:)) else { return }
            if NSApp.currentEvent?.type == .keyDown {
                // Return shows the selected task, as a click does (16.7).
                lastClick = nil
                model.showTask(task)
            } else if let lastClick, lastClick.id == task.id,
                      Date().timeIntervalSince(lastClick.time) <= NSEvent.doubleClickInterval {
                model.openTaskInNewTabFromDoubleClick(task)
            } else {
                model.openTaskInNewTab(task)
            }
        }
        .sheet(item: $confirming, onDismiss: carryOutConfirmed) { choice in
            TaskConfirmationSheet(confirmation: ViewerTaskLabels.confirmation(choice.action, of: choice.task,
                                                                              inFolder: folderName),
                                  tint: ViewerTaskLabels.actionTint(choice.action.kind)) { note in
                confirmed = (choice, note)
                confirming = nil
            } cancel: {
                confirming = nil
            }
        }
    }

    /// A click shows the task it selects; Up and Down only select (16.7).
    private var selectionBinding: Binding<String?> {
        Binding(get: { selection }, set: { id in
            if NSEvent.modifierFlags.contains(.command) {
                // ⌘-clicking the selected task deselects it: that task is the one to open.
                if let opened = (id ?? selection).flatMap(task(withID:)) {
                    model.openTaskInNewTab(opened)
                    selection = opened.id
                }
                return
            }
            selection = id
            guard let task = id.flatMap(task(withID:)), Self.isClick else { return }
            lastClick = (task.id, Date())
            model.showTask(task)
        })
    }

    /// The selected task's mark: a light tint of the accent colour while the list has keyboard focus in the active
    /// window, and grey otherwise, so that its text and buttons keep their colours (16.7).
    @ViewBuilder private func selectionTint(_ task: EvidenceTask) -> some View {
        if selection == task.id {
            RoundedRectangle(cornerRadius: 8)
                .fill(isListFocused && appearsActive ? AnyShapeStyle(.tint.opacity(0.18)) : AnyShapeStyle(.quaternary))
                .padding(.horizontal, 10)
        }
    }

    /// The opened folder's name, which the sheet names as where the command runs (16.12).
    private var folderName: String {
        if case .open(let tree) = model.state { tree.root.lastPathComponent } else { "" }
    }

    private func task(withID id: String) -> EvidenceTask? {
        list.tasks.first { $0.id == id }
    }

    /// Whether one of the task's actions runs or waits, when none of them is offered (16.11).
    private func isBusy(_ task: EvidenceTask) -> Bool {
        model.runningTask == task.id || model.waitingTasks.contains(task.id)
    }

    private func choose(_ task: EvidenceTask, _ index: Int) {
        guard task.actions.indices.contains(index), !isBusy(task) else { return }
        confirming = ChosenAction(task: task, action: task.actions[index], index: index)
    }

    private func carryOutConfirmed() {
        guard let confirmed else { return }
        self.confirmed = nil
        model.perform(confirmed.choice.action, of: confirmed.choice.task, note: confirmed.note)
    }

    /// Whether the event being handled is a click, not a key.
    private static var isClick: Bool {
        switch NSApp.currentEvent?.type {
        case .leftMouseDown, .leftMouseUp, .leftMouseDragged: true
        default: false
        }
    }
}

/// A task: its kind's symbol, what it is, why it is outstanding, and the command that clears it, cut in the middle
/// when it doesn't fit, with a button that copies it (16.2, 16.4); under them, a button for each of its actions, or,
/// while one of them runs or waits, "Running…" with Stop, or "Waiting…" (16.11, 16.13).
private struct TaskRow: View {
    let task: EvidenceTask
    let model: any ViewerModeling
    let choose: (Int) -> Void

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(ViewerTaskLabels.title(task))
                    .lineLimit(2)
                Text(task.why)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                if let command = task.command {
                    HStack(spacing: 4) {
                        Text(command)
                            .font(.caption.monospaced())
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .help(command)
                        Spacer(minLength: 0)
                        CopyCommandButton(command: command)
                    }
                }
                actions
            }
        } icon: {
            Image(systemName: ViewerTaskLabels.symbol(task.kind))
        }
        .labelStyle(FirstLineIconLabelStyle())
    }

    @ViewBuilder private var actions: some View {
        if model.runningTask == task.id {
            HStack(spacing: 6) {
                ProgressView()
                    .controlSize(.mini)
                Text("Running…")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 4)
                Button("Stop") { model.stopRunningTask() }
                    .controlSize(.small)
            }
            .padding(.top, 2)
        } else if model.waitingTasks.contains(task.id) {
            Text("Waiting…")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.top, 2)
        } else {
            let known = task.actions.indices.filter { ViewerTaskLabels.actionTitle(task.actions[$0].kind) != nil }
            if !known.isEmpty {
                HStack(spacing: 6) {
                    ForEach(known, id: \.self) { index in
                        TaskActionButton(kind: task.actions[index].kind) { choose(index) }
                    }
                }
                .padding(.top, 2)
            }
        }
    }
}

/// An action's button: green for one that records a yes, red for a failed hand check, the accent colour for a
/// signature, and plain for the others (16.11).
private struct TaskActionButton: View {
    let kind: EvidenceTaskActionKind
    let action: () -> Void

    var body: some View {
        let button = Button(ViewerTaskLabels.actionTitle(kind) ?? "", action: action)
            .controlSize(.small)
        if let fill = ViewerTaskLabels.actionFill(kind) {
            button.buttonStyle(FilledButtonStyle(fill: fill))
        } else {
            button
        }
    }
}

/// A small button filled in a colour, its title in white. `.borderedProminent` would do, but the sidebar's vibrancy
/// blends its fill with what's behind it, which in Dark Mode washes green and red out to pastels that white can't be
/// read on; a fill drawn here keeps its colour.
private struct FilledButtonStyle: ButtonStyle {
    let fill: AnyShapeStyle
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline)
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(fill.opacity(configuration.isPressed ? 0.75 : 1), in: .rect(cornerRadius: 5))
            .opacity(isEnabled ? 1 : 0.5)
    }
}

/// What the Viewer asks before it carries out an action: the task, what will run and where, the note that goes after
/// the command for a hand check, and Cancel and the confirming button, the default, which waits for a note of one
/// line (16.12).
private struct TaskConfirmationSheet: View {
    let confirmation: ViewerTaskConfirmation
    /// The confirming button's colour, as the action's button has it, or nil for the accent colour (16.11, 16.12).
    let tint: Color?
    let confirm: (String?) -> Void
    let cancel: () -> Void
    @State private var note: String

    init(confirmation: ViewerTaskConfirmation, tint: Color?, confirm: @escaping (String?) -> Void,
         cancel: @escaping () -> Void) {
        self.confirmation = confirmation
        self.tint = tint
        self.confirm = confirm
        self.cancel = cancel
        _note = State(initialValue: confirmation.note ?? "")
    }

    private var canConfirm: Bool {
        confirmation.note == nil || ViewerTaskLabels.takesNote(note)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: confirmation.title)
                .font(.headline)
            Text(verbatim: confirmation.text)
                .fixedSize(horizontal: false, vertical: true)
            Text(verbatim: confirmation.command)
                .font(.body.monospaced())
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(8)
                .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 6))
            if confirmation.note != nil {
                TextField("Note", text: $note, prompt: Text("Your note"))
                    .onSubmit {
                        if canConfirm { confirm(note) }
                    }
            }
            HStack {
                Spacer()
                Button("Cancel", action: cancel)
                    .keyboardShortcut(.cancelAction)
                Button(confirmation.confirmTitle) {
                    confirm(confirmation.note == nil ? nil : note)
                }
                .keyboardShortcut(.defaultAction)
                .tint(tint)
                .disabled(!canConfirm)
            }
        }
        .padding(20)
        .frame(width: 560)
    }
}

/// The question asked before the Viewer first runs a project's `clear/bin/clear` for a click: Cancel, the default, runs
/// nothing, and Allow allows the project and goes on (16.10).
struct ClearPermissionSheet: View {
    let folderName: String
    let answer: (Bool) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Run this project's clear command?")
                .font(.headline)
            Text(verbatim: ViewerTaskLabels.permissionText(folderName))
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button("Allow") { answer(true) }
                Button("Cancel") { answer(false) }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 420)
        .onExitCommand { answer(false) }
    }
}

/// A label with its icon on its title's first line, in the colours the sidebar gives its labels' icons.
private struct FirstLineIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            SidebarLabelIcon(icon: configuration.icon)
            configuration.title
        }
    }
}

/// Stops the Tasks list's table drawing its own selection, a block of the accent colour that turns the row's text and
/// buttons white, so that the selected task can mark itself with a light tint and keep its colours (16.7). It sits
/// behind each row, finds the table above it, and does it again on each update, in case the list sets its table up
/// again. It takes no clicks.
private struct TasksListNoHighlight: NSViewRepresentable {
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

/// How the Tasks list groups, marks and words the list and its actions, writes a command, and copies one (16.2,
/// 16.4, 16.10 to 16.12, 16.14, 16.15).
enum ViewerTaskLabels {
    /// The command that writes the list (16.15).
    static let listCommand = "clear/bin/clear todo"

    /// The line's words in a folder with no git repository, where `clear/bin/clear` can't run (16.15): the Evidence
    /// list's words for it (15.15), with what they mean here.
    static let noRepositoryNote = ViewerEvidenceLabel(
        text: "No git repository",
        help: "The opened folder holds no .git, so clear/bin/clear can't list what remains to be done", tone: .quiet)

    /// Whether a note can go after an action's command: it holds more than white space, on one line (16.12, 16.13).
    static func takesNote(_ note: String) -> Bool {
        !note.allSatisfy(\.isWhitespace) && !note.contains(where: \.isNewline)
    }

    /// The sections' titles, in their order: the person's kinds, then an agent's, then the kinds the Viewer doesn't
    /// know (16.14).
    private static let sectionTitles = ["Gate 1", "Gate 2", "Hand checks", "To sign", "Reports", "Findings", "Backlog",
                                        "Other"]

    /// A section for each kind with tasks, in `sectionTitles`' order, each holding its tasks in the list's order
    /// (16.14).
    static func groups(_ list: EvidenceTaskList) -> [ViewerTaskGroup] {
        sectionTitles.compactMap { title in
            let tasks = list.tasks.filter { sectionTitle($0.kind) == title }
            return tasks.isEmpty ? nil : ViewerTaskGroup(title: title, tasks: tasks)
        }
    }

    /// The title of the section that lists a task of `kind` (16.14).
    private static func sectionTitle(_ kind: EvidenceTaskKind) -> String {
        switch kind {
        case .gate1: "Gate 1"
        case .gate2: "Gate 2"
        case .handCheck: "Hand checks"
        case .processDelta: "To sign"
        case .report: "Reports"
        case .findings: "Findings"
        case .backlog: "Backlog"
        case .other: "Other"
        }
    }

    /// What a task's row names under its kind's section: its subject, or its what when it has no subject or one that
    /// holds nothing but white space (16.2).
    static func title(_ task: EvidenceTask) -> String {
        if let subject = task.subject, !subject.allSatisfy(\.isWhitespace) { subject } else { task.what }
    }

    /// The symbol of a task's kind (16.2).
    static func symbol(_ kind: EvidenceTaskKind) -> String {
        switch kind {
        case .gate1: "checkmark.seal"
        case .gate2: "checkmark.diamond"
        case .handCheck: "hand.point.up.left"
        case .processDelta: "signature"
        case .report: "doc.text.magnifyingglass"
        case .findings: "exclamationmark.bubble"
        case .backlog: "tray"
        case .other: "circle"
        }
    }

    /// How current the list is, or that there is none yet (16.15).
    static func listNote(_ list: EvidenceTaskList?) -> ViewerEvidenceLabel {
        guard let list else {
            return ViewerEvidenceLabel(text: "No list yet", help: "Refresh to write the list with \(listCommand)",
                                       tone: .quiet)
        }
        guard list.isOutOfDate else {
            return ViewerEvidenceLabel(text: "Up to date", help: "Written by \(listCommand) at \(list.writtenAt)",
                                       tone: .quiet)
        }
        return ViewerEvidenceLabel(text: "Out of date",
                                   help: "Files or branches have changed since \(listCommand) wrote this list at "
                                       + "\(list.writtenAt). Refresh to bring it up to date.",
                                   tone: .warning)
    }

    /// An action's button and menu item title, or nil for a kind the Viewer doesn't know (16.11).
    static func actionTitle(_ kind: EvidenceTaskActionKind) -> String? {
        switch kind {
        case .approve: "Approve…"
        case .pass: "Passed…"
        case .fail: "Failed…"
        case .sign: "Sign…"
        case .run: "Run…"
        case .other: nil
        }
    }

    /// An action's colour, for its button and its sheet's confirming button: green for an approval and a hand check
    /// that passed, red for one that failed, and nil for the others, whose confirming button, the default, is in the
    /// accent colour (16.11, 16.12). Both are the same in light and Dark Mode, dark enough for a white title: the
    /// sidebar's own green and red in light mode.
    static func actionTint(_ kind: EvidenceTaskActionKind) -> Color? {
        switch kind {
        case .approve, .pass: green
        case .fail: red
        case .sign, .run, .other: nil
        }
    }

    /// An action's button's fill: its colour, or for a signature the accent colour, as its sheet's confirming button
    /// has; nil, a plain button, for a run and the others (16.11).
    static func actionFill(_ kind: EvidenceTaskActionKind) -> AnyShapeStyle? {
        switch kind {
        case .sign: AnyShapeStyle(.tint)
        default: actionTint(kind).map { AnyShapeStyle($0) }
        }
    }

    /// Also the copy button's checkmark (16.4).
    static let green = Color(red: 0, green: 157 / 255, blue: 42 / 255)
    private static let red = Color(red: 209 / 255, green: 29 / 255, blue: 1 / 255)

    /// What the Viewer asks before it runs `action` of `task` in the folder named `folderName` (16.12).
    static func confirmation(_ action: EvidenceTaskAction, of task: EvidenceTask,
                             inFolder folderName: String) -> ViewerTaskConfirmation {
        let runs = "CLEARView will run this in \(folderName)"
        let (text, confirmTitle) = switch action.kind {
        case .approve: ("\(runs). It records your approval.", "Approve")
        case .pass: ("\(runs), with your note after it. It records that the hand check passed.", "Record Pass")
        case .fail:
            ("\(runs), with your note after it. It records that the hand check failed: say what you saw.",
             "Record Failure")
        case .sign:
            ("\(runs). It signs the delta with your name, as git's user.name gives it, and today's date.", "Sign")
        case .run: ("\(runs). It runs the evidence and records the report, which can take a few minutes.", "Run")
        case .other: ("\(runs).", "Run")
        }
        return ViewerTaskConfirmation(title: task.what, text: text, command: commandLine(action.arguments),
                                      confirmTitle: confirmTitle, note: action.note)
    }

    /// "clear/bin/clear", then each argument after a space: as it is when it isn't empty, holds only the ASCII letters
    /// and digits and `@%+=:,./#_-`, and doesn't start with `#` or `=`; otherwise between single quotes, with each `'`
    /// in it written `'\''` (16.12).
    static func commandLine(_ arguments: [String]) -> String {
        (["clear/bin/clear"] + arguments.map(shellWord)).joined(separator: " ")
    }

    private static let bareScalars = Set(("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
                                          + "@%+=:,./#_-").unicodeScalars)

    private static func shellWord(_ argument: String) -> String {
        if !argument.isEmpty, !argument.hasPrefix("#"), !argument.hasPrefix("="),
           argument.unicodeScalars.allSatisfy(bareScalars.contains) {
            return argument
        }
        var word = "'"
        for scalar in argument.unicodeScalars {
            if scalar == "'" {
                word += "'\\''"
            } else {
                word.unicodeScalars.append(scalar)
            }
        }
        return word + "'"
    }

    /// The text of the question asked before the project's `clear/bin/clear` first runs (16.10).
    static func permissionText(_ folderName: String) -> String {
        "CLEARView runs clear/bin/clear in \(folderName) to bring the Tasks list up to date and to carry out the tasks "
            + "you check off. It's a script in the project, so allow it only for a project you trust."
    }

    /// Puts the command on the pasteboard as plain text, in place of what it held (16.4).
    static func copy(_ command: String, to pasteboard: NSPasteboard) {
        pasteboard.clearContents()
        pasteboard.setString(command, forType: .string)
    }
}
