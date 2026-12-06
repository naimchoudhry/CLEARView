// clear-implements: viewer-window#10.3
// clear-implements: viewer-window#10.5
// clear-implements: viewer-window#10.6
// clear-implements: viewer-window#10.8
// clear-implements: viewer-window#10.10
import AppKit
import SwiftUI
import ViewerWindowContract

/// The window's tabs above the detail pane, drawn as macOS draws its own window tabs, which Markdown Studio uses: a
/// capsule per tab, all of one width, the current one raised; a close button on the tab under the pointer while there
/// is more than one; and a round New Tab button at the end.
struct ViewerTabBar: View {
    let model: any ViewerModeling

    var body: some View {
        HStack(spacing: 6) {
            GeometryReader { geometry in
                let tabs = model.tabs
                let tabWidth = geometry.size.width / CGFloat(max(tabs.count, 1))
                let titleWidth = ViewerTabTitle.width(tabsWidth: geometry.size.width, tabCount: tabs.count)
                HStack(spacing: 0) {
                    ForEach(tabs) { tab in
                        ViewerTabButton(tab: tab, isCurrent: tab.id == model.currentTabID,
                                        canClose: tabs.count > 1, titleWidth: titleWidth, model: model)
                            .frame(width: tabWidth)
                    }
                }
            }
            .frame(height: ViewerTabTitle.tabHeight)
            Button {
                model.newTab()
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 13))
                    .frame(width: ViewerTabTitle.tabHeight, height: ViewerTabTitle.tabHeight)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .modifier(ViewerTabRaised(shape: Circle(), interactive: true))
            .help("New Tab (⌘T)")
            .accessibilityLabel("New Tab")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
    }
}

private struct ViewerTabButton: View {
    let tab: ViewerTab
    let isCurrent: Bool
    let canClose: Bool
    let titleWidth: Double
    let model: any ViewerModeling
    @State private var isHovered = false

    var body: some View {
        Text(ViewerTabTitle.fitted(tab.title, width: titleWidth, measure: ViewerTabTitle.measure))
            .font(.system(size: ViewerTabTitle.fontSize))
            .lineLimit(1)
            .truncationMode(.middle)
            .foregroundStyle(isCurrent ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
            .padding(.horizontal, ViewerTabTitle.inset / 2)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                if !isCurrent {
                    Capsule()
                        .fill(Color.primary.opacity(isHovered ? 0.08 : 0.03))
                        .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
                }
            }
            .modifier(ViewerTabRaised(shape: Capsule(), interactive: false, isRaised: isCurrent))
            .overlay(alignment: .leading) {
                if canClose && isHovered {
                    Button {
                        model.closeTab(tab.id)
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 9, weight: .semibold))
                            .frame(width: 16, height: 16)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .padding(.leading, 6)
                    .help("Close Tab")
                }
            }
            .contentShape(Capsule())
            .onHover { isHovered = $0 }
            .onTapGesture {
                model.selectTab(tab.id)
            }
            .help(tab.relativePath ?? "")
            // One element per tab: pressing it selects the tab, as a click does, and closing it is an action of its
            // own. Combined with its close button, pressing the tab would close it.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(tab.title)
            .accessibilityAddTraits(isCurrent ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction {
                model.selectTab(tab.id)
            }
            .accessibilityActions {
                if canClose {
                    Button("Close Tab") {
                        model.closeTab(tab.id)
                    }
                }
            }
    }
}

/// The current tab and the New Tab button stand out as macOS's own tab bar has them: glass, or before macOS 26 a
/// raised fill.
private struct ViewerTabRaised<S: Shape>: ViewModifier {
    let shape: S
    let interactive: Bool
    var isRaised = true

    func body(content: Content) -> some View {
        if !isRaised {
            content
        } else if #available(macOS 26, *) {
            content.glassEffect(interactive ? .regular.interactive() : .regular, in: shape)
        } else {
            content.background {
                shape.fill(.background)
                    .shadow(color: .black.opacity(0.18), radius: 1, y: 0.5)
                    .overlay(shape.stroke(Color.primary.opacity(0.12), lineWidth: 0.5))
            }
        }
    }
}

/// A tab's title fitted to its room, by Markdown Studio's rule for its tab titles: the whole path; else "…/" and as
/// many whole names from its end as fit. Where only the file's name would be left, as much of its folder's name as
/// fits stays before it, as that is what tells two files of the same name apart.
enum ViewerTabTitle {
    static let fontSize: CGFloat = 13
    static let tabHeight: CGFloat = 24
    /// Each tab's room for its close button, and the same again on the other side, so the title stays centred.
    static let inset = 48.0

    static func width(tabsWidth: Double, tabCount: Int) -> Double {
        tabsWidth / Double(max(tabCount, 1)) - inset
    }

    static func fitted(_ title: String, width: Double, measure: (String) -> Double) -> String {
        func fits(_ text: String) -> Bool { measure(text) <= width }
        if fits(title) { return title }
        let names = title.split(separator: "/").map(String.init)
        guard names.count > 1, let fileName = names.last else { return title }
        var wholeNames: String?
        for count in 2..<names.count {
            let candidate = "…/" + names.suffix(count).joined(separator: "/")
            guard fits(candidate) else { break }
            wholeNames = candidate
        }
        if let wholeNames { return wholeNames }
        let folder = names[names.count - 2]
        for length in stride(from: folder.count, through: 0, by: -1) {
            let candidate = "…" + folder.suffix(length) + "/" + fileName
            if fits(candidate) { return candidate }
        }
        return fileName
    }

    /// A title's width in the tab bar's font.
    static func measure(_ text: String) -> Double {
        NSAttributedString(string: text, attributes: [.font: NSFont.systemFont(ofSize: fontSize)]).size().width
    }
}
