// clear-implements: viewer-window#13.2
// clear-implements: viewer-window#13.3
// clear-implements: viewer-window#13.4
// clear-implements: viewer-window#13.5
// clear-implements: viewer-window#13.6
// clear-implements: viewer-window#13.10
import MarkdownViewContract
import SwiftUI
import ViewerWindowContract

/// The current tab's find bar, as Markdown Studio's, without Replace: the field with its options menu, the result and
/// a clear button; Previous and Next; and Done.
struct ViewerFindBarView: View {
    let model: any ViewerModeling
    @FocusState private var isFieldFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
            field
            ControlGroup {
                Button("Previous", systemImage: "chevron.left") { model.findPrevious() }
                    .help("Find Previous (⇧⌘G)")
                Button("Next", systemImage: "chevron.right") { model.findNext() }
                    .help("Find Next (⌘G)")
            }
            .fixedSize()
            .disabled(model.findBar.result.count == 0)
            Spacer(minLength: 0)
            Button("Done") { model.hideFindBar() }
        }
        .controlSize(.regular)
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(.bar)
        .onChange(of: model.focusedField, initial: true) { _, field in
            guard field == .find else { return }
            isFieldFocused = true
            model.focusedField = nil
        }
    }

    private var field: some View {
        HStack(spacing: 6) {
            SearchOptionsMenu(matchCase: searchBinding(\.matchCase),
                              usesRegularExpression: searchBinding(\.usesRegularExpression),
                              wrapsAround: Binding(get: { model.findBar.wrapsAround },
                                                   set: { model.setFindWrapsAround($0) }),
                              mode: Binding(get: { model.findBar.search.mode.rawValue },
                                            set: { raw in
                                                if let mode = MarkdownFindMode(rawValue: raw) {
                                                    searchBinding(\.mode).wrappedValue = mode
                                                }
                                            }))
            TextField("Find", text: searchBinding(\.query))
                .textFieldStyle(.plain)
                .focused($isFieldFocused)
                .onSubmit { model.findNext() }
                .onKeyPress(.return, phases: .down) { press in
                    guard press.modifiers.contains(.shift) else { return .ignored }
                    model.findPrevious()
                    return .handled
                }
                .onExitCommand { model.hideFindBar() }
            Text(model.findMatchDescription)
                .font(.callout)
                .monospacedDigit()
                .foregroundStyle(model.findBar.result.error == nil ? Color.secondary : Color.red)
                .lineLimit(1)
                .fixedSize()
            if !model.findBar.search.query.isEmpty {
                Button("Clear", systemImage: "xmark.circle.fill") { searchBinding(\.query).wrappedValue = "" }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(.background, in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.separator))
        .frame(minWidth: 220, idealWidth: 360, maxWidth: 520)
    }

    /// One of the find bar's search settings, changing which searches the page again.
    private func searchBinding<Value>(_ keyPath: WritableKeyPath<MarkdownFindSearch, Value>) -> Binding<Value> {
        Binding(get: { model.findBar.search[keyPath: keyPath] }, set: { value in
            var search = model.findBar.search
            search[keyPath: keyPath] = value
            model.setFindSearch(search)
        })
    }
}
