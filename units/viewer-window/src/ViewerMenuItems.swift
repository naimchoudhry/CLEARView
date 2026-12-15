// clear-implements: viewer-window#7.2
// clear-implements: viewer-window#9.2
// clear-implements: viewer-window#9.4
// clear-implements: viewer-window#9.5
// clear-implements: viewer-window#9.9
// clear-implements: viewer-window#10.9
// clear-implements: viewer-window#12.2
// clear-implements: viewer-window#13.9
// clear-implements: viewer-window#18.3
import AppKit
import SwiftUI
import ViewerWindowContract

/// File menu: New Window, New Tab, Open…, Close Tab and Close Window. ⌘W closes a tab while the window in front has
/// more than one, and the window otherwise. With no viewer window open, Open… opens one, which shows the open panel.
struct ViewerFileMenuItems: View {
    let windows: any ViewerWindowsModeling
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        // While no viewer window is the key window, as when the guide is, Close Tab and Close Window each close the
        // key window (9.5), so neither is dimmed.
        let keyModel = (windows as? ViewerWindows)?.keyModel
        let hasTabsToClose = keyModel.map { $0.tabs.count > 1 } ?? true
        Button("New Window") {
            openWindow(id: ViewerWindowNames.windowGroupID)
        }
        .keyboardShortcut("n")
        Button("New Tab") {
            windows.frontModel?.newTab()
        }
        .keyboardShortcut("t")
        Button("Open…") {
            if let front = windows.frontModel {
                front.showOpenPanel()
            } else {
                // Only a Help window is open: a new viewer window shows the open panel at once (9.2).
                openWindow(id: ViewerWindowNames.windowGroupID)
            }
        }
        .keyboardShortcut("o")
        ViewerWorktreeMenu(windows: windows)
        Divider()
        Button("Close Tab") {
            closeTab()
        }
        .keyboardShortcut(hasTabsToClose ? KeyboardShortcut("w") : nil)
        .disabled(!hasTabsToClose)
        Button("Close Window") {
            NSApp.keyWindow?.performClose(nil)
        }
        .keyboardShortcut(hasTabsToClose ? KeyboardShortcut("w", modifiers: [.command, .shift]) : KeyboardShortcut("w"))
    }

    /// Closes the current tab of the key viewer window; while another window is the key window, such as the guide,
    /// closes that window.
    private func closeTab() {
        guard let model = (windows as? ViewerWindows)?.keyModel, let id = model.currentTabID else {
            NSApp.keyWindow?.performClose(nil)
            return
        }
        model.closeTab(id)
    }
}

/// Edit ▸ Find, in place of the standard text-finding items. Each item acts on the viewer window in front.
struct ViewerFindMenuItems: View {
    let windows: any ViewerWindowsModeling

    var body: some View {
        Menu("Find") {
            Button("Find…") { windows.frontModel?.toggleFindBar() }
                .keyboardShortcut("f")
            Button("Find Next") { windows.frontModel?.findNext() }
                .keyboardShortcut("g")
            Button("Find Previous") { windows.frontModel?.findPrevious() }
                .keyboardShortcut("g", modifiers: [.command, .shift])
            Button("Hide Find Bar") { windows.frontModel?.hideFindBar() }
            Divider()
            Button("Find in Project…") { windows.frontModel?.showProjectSearch() }
                .keyboardShortcut("f", modifiers: [.command, .shift])
        }
    }
}

/// Window menu: Show Next Tab and Show Previous Tab, acting on the viewer window in front.
struct ViewerTabMenuItems: View {
    let windows: any ViewerWindowsModeling

    var body: some View {
        Button("Show Next Tab") { windows.frontModel?.showNextTab() }
            .keyboardShortcut("]", modifiers: [.command, .shift])
        Button("Show Previous Tab") { windows.frontModel?.showPreviousTab() }
            .keyboardShortcut("[", modifiers: [.command, .shift])
    }
}
