import Foundation

/// Where a tab goes when it is moved (viewer-window#10.12), written from the clause alone: take the tab out and put it
/// back so that it is at `index` among the tabs, or at the nearer end for an index outside them. An id that is no
/// tab's moves nothing.
nonisolated enum TabMoveOracle {
    static func moved<T: Equatable>(_ tabs: [T], _ tab: T, to index: Int) -> [T] {
        guard let from = tabs.firstIndex(of: tab) else { return tabs }
        var rest = tabs
        rest.remove(at: from)
        rest.insert(tab, at: min(max(index, 0), rest.count))
        return rest
    }

    /// The tabs left after Close Other Tabs on `tab` (viewer-window#10.13): just that tab, or all of them while there
    /// is one tab or none has the id.
    static func othersClosed<T: Equatable>(_ tabs: [T], keeping tab: T) -> [T] {
        tabs.count > 1 && tabs.contains(tab) ? [tab] : tabs
    }
}
