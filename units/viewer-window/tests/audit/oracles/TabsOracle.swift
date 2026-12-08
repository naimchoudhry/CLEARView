import Foundation

/// The tab list written from viewer-window Requirement 10 alone: a plain array of files and the index of the current
/// tab. Each tab has a token so the evidence can follow it through the operations (10.15: ids are never reused).
nonisolated struct TabListOracle {
    struct Tab: Equatable { var token: Int; var file: String? }

    private(set) var tabs: [Tab]
    private(set) var current: Int
    private var nextToken: Int
    let listed: Set<String>

    init(first: String?, listed: Set<String>) {
        tabs = [Tab(token: 0, file: first)]
        current = 0
        nextToken = 1
        self.listed = listed
    }

    var currentFile: String? { tabs[current].file }

    /// 10.2: a click on a listed file or folder, or on nothing, and a link followed to a listed file or folder.
    mutating func select(_ file: String?) {
        if let file { guard listed.contains(file) else { return } }
        tabs[current].file = file
    }

    /// 10.3.
    mutating func newTab() {
        tabs.insert(Tab(token: take(), file: tabs[current].file), at: current + 1)
        current += 1
    }

    /// 10.4: a ⌘-click or Open in New Tab.
    mutating func openInNewTab(_ file: String) {
        guard listed.contains(file) else { return }
        tabs.insert(Tab(token: take(), file: file), at: current + 1)
        current += 1
    }

    /// 10.4: `select(file)` and then the double-click: the current tab shows again what it showed before.
    mutating func doubleClick(_ file: String) { openInNewTab(file) }

    /// 10.5, for a tab other than the current one.
    mutating func selectTab(_ index: Int) { current = index }

    /// 10.6.
    mutating func closeTab(_ index: Int) {
        guard tabs.count > 1 else { return }
        tabs.remove(at: index)
        if index == current { current = min(index, tabs.count - 1) } else if index < current { current -= 1 }
    }

    /// 10.7.
    mutating func showNext() { current = (current + 1) % tabs.count }
    mutating func showPrevious() { current = (current + tabs.count - 1) % tabs.count }

    var text: String {
        "[" + tabs.enumerated().map { ($1.file ?? "-") + ($0 == current ? "*" : "") }.joined(separator: ", ") + "]"
    }

    /// 10.8: the path of the file or folder in the opened folder, or "No File".
    static func title(of file: String?) -> String { file ?? "No File" }

    private mutating func take() -> Int { defer { nextToken += 1 }; return nextToken }
}
