// clear-implements: viewer-window#10.3
// clear-implements: viewer-window#10.5
// clear-implements: viewer-window#10.6
// clear-implements: viewer-window#10.8
// clear-implements: viewer-window#10.10
import AppKit
import SwiftUI
import ViewerWindowContract

/// The window's tabs above the detail pane, drawn as macOS draws its own window tabs, which Markdown Studio uses: the
/// tabs side by side on a grey track, all of one width, every title in the primary colour; the current tab a white
/// pill, the others the track's grey; a close button on the tab under the pointer while there is more than one; and a
/// round New Tab button at the end.
struct ViewerTabBar: View {
    let model: any ViewerModeling
    @State private var hoveredTabID: ViewerTab.ID?

    var body: some View {
        HStack(spacing: 6) {
            GeometryReader { geometry in
                let tabs = model.tabs
                let tabsWidth = geometry.size.width - 2 * ViewerTabBarLook.trackInset
                let tabWidth = tabsWidth / CGFloat(max(tabs.count, 1))
                let titleWidth = ViewerTabTitle.width(tabsWidth: tabsWidth, tabCount: tabs.count)
                HStack(spacing: 0) {
                    ForEach(tabs) { tab in
                        ViewerTabButton(tab: tab, isCurrent: tab.id == model.currentTabID,
                                        isHovered: tab.id == hoveredTabID, canClose: tabs.count > 1,
                                        titleWidth: titleWidth, model: model) { isHovered in
                            if isHovered {
                                hoveredTabID = tab.id
                            } else if hoveredTabID == tab.id {
                                hoveredTabID = nil
                            }
                        }
                        .frame(width: tabWidth)
                    }
                }
                .padding(ViewerTabBarLook.trackInset)
                .background {
                    dividers(tabs: tabs, tabWidth: tabWidth, height: geometry.size.height)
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

    /// A line between two tabs where neither is the current tab or the one under the pointer, as macOS draws them.
    private func dividers(tabs: [ViewerTab], tabWidth: CGFloat, height: CGFloat) -> some View {
        Path { path in
            for index in tabs.indices.dropFirst() {
                let pair = [tabs[index - 1].id, tabs[index].id]
                guard !pair.contains(where: { $0 == model.currentTabID || $0 == hoveredTabID }) else { continue }
                let x = (ViewerTabBarLook.trackInset + tabWidth * CGFloat(index)).rounded()
                path.addRect(CGRect(x: x - 0.5, y: (height - ViewerTabBarLook.dividerHeight) / 2, width: 1,
                                    height: ViewerTabBarLook.dividerHeight))
            }
        }
        .fill(ViewerTabBarLook.divider)
    }
}

private struct ViewerTabButton: View {
    let tab: ViewerTab
    let isCurrent: Bool
    let isHovered: Bool
    let canClose: Bool
    let titleWidth: Double
    let model: any ViewerModeling
    let onHover: (Bool) -> Void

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
