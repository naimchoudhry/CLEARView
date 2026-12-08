// clear-implements: viewer-window#10.3
// clear-implements: viewer-window#10.5
// clear-implements: viewer-window#10.6
// clear-implements: viewer-window#10.8
// clear-implements: viewer-window#10.10
// clear-implements: viewer-window#10.12
// clear-implements: viewer-window#10.13
// clear-implements: viewer-window#10.14
import AppKit
import SwiftUI
import ViewerWindowContract

/// The window's tabs above the detail pane, drawn as macOS draws its own window tabs, which Markdown Studio uses: the
/// tabs side by side on a grey track, all of one width, every title in the primary colour; the current tab a white
/// pill, the others the track's grey; a close button on the tab under the pointer while there is more than one; and a
/// round New Tab button at the end. As macOS's own tabs can, a tab can be dragged along the bar to another place, and
/// has a shortcut menu.
struct ViewerTabBar: View {
    let model: any ViewerModeling
    let windows: any ViewerWindowsModeling
    @State private var hoveredTabID: ViewerTab.ID?
    /// The tab being dragged along the bar, while one is (10.12).
    @State private var drag: ViewerTabDrag?

    var body: some View {
        HStack(spacing: 6) {
            GeometryReader { geometry in
                let tabs = model.tabs
                let tabsWidth = geometry.size.width - 2 * ViewerTabBarLook.trackInset
                let tabWidth = tabsWidth / CGFloat(max(tabs.count, 1))
                let titleWidth = ViewerTabTitle.width(tabsWidth: tabsWidth, tabCount: tabs.count)
                // A drag the tabs no longer match, as when a tab has closed during it, moves nothing.
                let activeDrag = drag.flatMap { $0.matches(tabs) ? $0 : nil }
                HStack(spacing: 0) {
                    // The enumerated tabs are a collection only from macOS 26.
                    ForEach(Array(tabs.enumerated()), id: \.element.id) { index, tab in
                        let isDragged = tab.id == activeDrag?.id
                        ViewerTabButton(tab: tab, index: index, tabCount: tabs.count,
                                        isCurrent: tab.id == model.currentTabID, isHovered: tab.id == hoveredTabID,
                                        titleWidth: titleWidth, model: model, windows: windows) { isHovered in
                            if isHovered {
                                hoveredTabID = tab.id
                            } else if hoveredTabID == tab.id {
                                hoveredTabID = nil
                            }
                        }
                        .frame(width: tabWidth)
                        .offset(x: activeDrag?.offset(ofTabAt: index, tabWidth: tabWidth) ?? 0)
                        // The dragged tab keeps up with the pointer, while the tabs it passes slide aside.
                        .transaction { transaction in
                            if isDragged { transaction.animation = nil }
                        }
                        .zIndex(isDragged ? 1 : 0)
                        .gesture(dragGesture(for: tab, at: index, tabWidth: tabWidth, tabCount: tabs.count))
                    }
                }
                .animation(.smooth(duration: 0.2), value: activeDrag?.target)
                .padding(ViewerTabBarLook.trackInset)
                .background {
                    dividers(order: activeDrag?.order(of: tabs) ?? tabs.map(\.id), skipping: activeDrag?.id,
                             tabWidth: tabWidth, height: geometry.size.height)
                }
                .background {
                    Capsule()
                        .fill(ViewerTabBarLook.track)
                        .strokeBorder(ViewerTabBarLook.trackRim, lineWidth: 0.5)
                }
            }
            .frame(height: ViewerTabBarLook.trackHeight)
            ViewerNewTabButton(model: model)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
    }

    /// Dragging a tab moves it with the pointer, and letting it go moves it to the place it has reached (10.12). A
    /// click, which moves less than the drag's minimum, still makes the tab current.
    private func dragGesture(for tab: ViewerTab, at index: Int, tabWidth: CGFloat, tabCount: Int) -> some Gesture {
        DragGesture(minimumDistance: 4, coordinateSpace: .global)
            .onChanged { value in
                var moving = drag.flatMap { $0.id == tab.id && $0.startLocation == value.startLocation ? $0 : nil }
                    ?? ViewerTabDrag(id: tab.id, startIndex: index, tabCount: tabCount,
                                     startLocation: value.startLocation)
                moving.move(by: value.translation.width, tabWidth: tabWidth)
                drag = moving
            }
            .onEnded { _ in
                guard let moving = drag, moving.id == tab.id else { return }
                withAnimation(.smooth(duration: 0.2)) {
                    if moving.matches(model.tabs) { model.moveTab(moving.id, to: moving.target) }
                    drag = nil
                }
            }
    }

    /// A line between two tabs where neither is the current tab, the one under the pointer or the one being dragged,
    /// as macOS draws them.
    private func dividers(order: [ViewerTab.ID], skipping draggedID: ViewerTab.ID?, tabWidth: CGFloat,
                          height: CGFloat) -> some View {
        Path { path in
            for index in order.indices.dropFirst() {
                let pair = [order[index - 1], order[index]]
                guard !pair.contains(where: { $0 == model.currentTabID || $0 == hoveredTabID || $0 == draggedID })
                else { continue }
                let x = (ViewerTabBarLook.trackInset + tabWidth * CGFloat(index)).rounded()
                path.addRect(CGRect(x: x - 0.5, y: (height - ViewerTabBarLook.dividerHeight) / 2, width: 1,
                                    height: ViewerTabBarLook.dividerHeight))
            }
        }
        .fill(ViewerTabBarLook.divider)
    }
}

/// A tab being dragged along the tab bar: which, from where, and the place among the tabs it would go if let go now
/// (10.12). The model's tabs stay in their order until it is let go.
private struct ViewerTabDrag {
    let id: ViewerTab.ID
    let startIndex: Int
    let tabCount: Int
    /// Where the pointer went down, which tells one drag from the next.
    let startLocation: CGPoint
    private(set) var translation: CGFloat = 0
    private(set) var target: Int

    init(id: ViewerTab.ID, startIndex: Int, tabCount: Int, startLocation: CGPoint) {
        self.id = id
        self.startIndex = startIndex
        self.tabCount = tabCount
        self.startLocation = startLocation
        target = startIndex
    }

    func matches(_ tabs: [ViewerTab]) -> Bool {
        tabs.count == tabCount && tabs.indices.contains(startIndex) && tabs[startIndex].id == id
    }

    /// Follows the pointer: the tab would go to the place its middle is over.
    mutating func move(by translation: CGFloat, tabWidth: CGFloat) {
        guard tabWidth > 0 else { return }
        self.translation = translation
        let middle = (CGFloat(startIndex) + 0.5) * tabWidth + translation
        target = min(max(Int((middle / tabWidth).rounded(.down)), 0), tabCount - 1)
    }

    /// How far the tab at `index` is drawn from its place: the dragged tab with the pointer, kept on the track, and
    /// each tab it has passed one place towards where it started.
    func offset(ofTabAt index: Int, tabWidth: CGFloat) -> CGFloat {
        if index == startIndex {
            let lowest = -CGFloat(startIndex) * tabWidth
            let highest = CGFloat(tabCount - 1 - startIndex) * tabWidth
            return min(max(translation, lowest), highest)
        }
        if startIndex < index, index <= target { return -tabWidth }
        if target <= index, index < startIndex { return tabWidth }
        return 0
    }

    /// The tabs' ids in the order the bar shows them, the dragged tab in the place it would go.
    func order(of tabs: [ViewerTab]) -> [ViewerTab.ID] {
        var ids = tabs.map(\.id)
        ids.insert(ids.remove(at: startIndex), at: target)
        return ids
    }
}

private struct ViewerTabButton: View {
    let tab: ViewerTab
    let index: Int
    let tabCount: Int
    let isCurrent: Bool
    let isHovered: Bool
    let titleWidth: Double
    let model: any ViewerModeling
    let windows: any ViewerWindowsModeling
    let onHover: (Bool) -> Void

    /// A window's only tab can't close, or move to a window of its own (10.6, 10.13).
    private var canClose: Bool {
        tabCount > 1
    }

    var body: some View {
        Text(ViewerTabTitle.fitted(tab.title, width: titleWidth, measure: ViewerTabTitle.measure))
            .font(.system(size: ViewerTabTitle.fontSize))
            .lineLimit(1)
            .truncationMode(.middle)
            .padding(.horizontal, ViewerTabTitle.inset / 2)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                if isCurrent {
                    // In Dark Mode the pill has a bright rim along its top and bottom, as macOS's has.
                    let rim = ViewerTabBarLook.currentTabRim
                    Capsule()
                        .fill(ViewerTabBarLook.currentTab)
                        .strokeBorder(LinearGradient(colors: [rim, rim.opacity(0.2), rim], startPoint: .top,
                                                     endPoint: .bottom), lineWidth: 1)
                } else if isHovered {
                    Capsule()
                        .fill(ViewerTabBarLook.hoveredTab)
                }
            }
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
                    .padding(.leading, 4)
                    .help("Close Tab")
                }
            }
            .contentShape(Capsule())
            .onHover(perform: onHover)
            .onTapGesture {
                model.selectTab(tab.id)
            }
            .help(tab.relativePath ?? "")
            // As in macOS's own tab menu, each item is dimmed while the window has one tab (10.13).
            .contextMenu {
                Button("Close Tab") {
                    model.closeTab(tab.id)
                }
                .disabled(!canClose)
                Button("Close Other Tabs") {
                    model.closeOtherTabs(tab.id)
                }
                .disabled(!canClose)
                Button("Move Tab to New Window") {
                    windows.moveTabToNewWindow(tab.id, of: model)
                }
                .disabled(!canClose)
            }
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
                    Button("Close Other Tabs") {
                        model.closeOtherTabs(tab.id)
                    }
                    Button("Move Tab to New Window") {
                        windows.moveTabToNewWindow(tab.id, of: model)
                    }
                }
                // A tab can't be dragged without a pointer (10.12).
                if index > 0 {
                    Button("Move Left") {
                        model.moveTab(tab.id, to: index - 1)
                    }
                }
                if index < tabCount - 1 {
                    Button("Move Right") {
                        model.moveTab(tab.id, to: index + 1)
                    }
                }
            }
    }
}

/// The round New Tab button at the end of the bar: grey as the track is, darker under the pointer and darker still
/// while pressed.
private struct ViewerNewTabButton: View {
    let model: any ViewerModeling
    @State private var isHovered = false

    var body: some View {
        Button {
            model.newTab()
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 13))
                .frame(width: ViewerTabBarLook.trackHeight, height: ViewerTabBarLook.trackHeight)
                .contentShape(Circle())
        }
        .buttonStyle(ViewerNewTabButtonStyle(isHovered: isHovered))
        .onHover { isHovered = $0 }
        .help("New Tab (⌘T)")
        .accessibilityLabel("New Tab")
    }
}

private struct ViewerNewTabButtonStyle: ButtonStyle {
    let isHovered: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isHovered || configuration.isPressed ? HierarchicalShapeStyle.primary : .secondary)
            .background {
                Circle()
                    .fill(ViewerTabBarLook.track)
                    .overlay {
                        if configuration.isPressed {
                            Circle().fill(ViewerTabBarLook.pressed)
                        } else if isHovered {
                            Circle().fill(ViewerTabBarLook.hoveredTab)
                        }
                    }
                    .overlay(Circle().strokeBorder(ViewerTabBarLook.trackRim, lineWidth: 0.5))
            }
    }
}

/// The tab bar's measures and colours, taken from macOS's own window tabs in light and Dark Mode.
private enum ViewerTabBarLook {
    static let trackHeight: CGFloat = 28
    /// The track's margin around the tabs.
    static let trackInset: CGFloat = 2
    static let dividerHeight: CGFloat = 16
    static let track = color(light: .black.withAlphaComponent(0.075), dark: .white.withAlphaComponent(0.12))
    static let trackRim = color(light: .black.withAlphaComponent(0.045), dark: .white.withAlphaComponent(0.09))
    static let currentTab = color(light: .white, dark: .white.withAlphaComponent(0.08))
    static let currentTabRim = color(light: .clear, dark: .white.withAlphaComponent(0.3))
    static let hoveredTab = color(light: .black.withAlphaComponent(0.05), dark: .white.withAlphaComponent(0.06))
    static let pressed = color(light: .black.withAlphaComponent(0.1), dark: .white.withAlphaComponent(0.12))
    static let divider = color(light: .black.withAlphaComponent(0.1), dark: .white.withAlphaComponent(0.14))

    private static func color(light: NSColor, dark: NSColor) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
        })
    }
}

/// A tab's title fitted to its room, by Markdown Studio's rule for its tab titles: the whole path; else "…/" and as
/// many whole names from its end as fit. Where only the file's name would be left, as much of its folder's name as
/// fits stays before it, as that is what tells two files of the same name apart.
enum ViewerTabTitle {
    static let fontSize: CGFloat = 13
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
