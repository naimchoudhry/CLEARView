import Foundation

/// How a tab's title is fitted, written from viewer-window#10.8's words alone.
nonisolated enum TabTitleOracle {
    /// The clause's steps, in order: the whole title; else "…/" and as many whole names from the end as fit, at least
    /// the holding folder's name and the file's name; else "…", as much of the end of the holding folder's name as
    /// fits, "/" and the file's name; else the file's name alone, even if that doesn't fit. A title with no folder in
    /// it shows whole.
    static func fitted(_ title: String, width: Double, measure: (String) -> Double) -> String {
        let names = names(title)
        if names.count < 2 || measure(title) <= width { return title }
        if names.count > 2 {
            for count in stride(from: names.count - 1, through: 2, by: -1) {
                let candidate = "…/" + names.suffix(count).joined(separator: "/")
                if measure(candidate) <= width { return candidate }
            }
        }
        let folder = names[names.count - 2], file = names[names.count - 1]
        for length in stride(from: folder.count, through: 0, by: -1) {
            let candidate = "…" + String(folder.suffix(length)) + "/" + file
            if measure(candidate) <= width { return candidate }
        }
        return file
    }

    /// "an equal share of the tabs' width, or the whole width while there are no tabs, less 48 points".
    static func room(tabsWidth: Double, tabCount: Int) -> Double { tabsWidth / Double(max(tabCount, 1)) - 48 }

    /// Whether `result` is one of the clause's four forms of `title`, so that no file name is cut or left out and no
    /// folder name but the holding folder's is cut (the Must not).
    static func isLegalForm(_ result: String, of title: String) -> Bool {
        let all = names(title)
        if result == title { return true }
        guard all.count >= 2, let file = all.last else { return false }
        if result == file { return true }
        guard result.hasPrefix("…") else { return false }
        let rest = String(result.dropFirst())
        if rest.hasPrefix("/") {
            let kept = names(String(rest.dropFirst()))
            return kept.count >= 1 && kept == Array(all.suffix(kept.count)) && (kept.count >= 2 || kept == [file])
        }
        let parts = names(rest)
        guard parts.count == 2, parts[1] == file, !parts[0].isEmpty else { return false }
        return all[all.count - 2].hasSuffix(parts[0])
    }

    /// The title's names, for the checks that a name is never cut.
    static func names(_ title: String) -> [String] {
        title.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
    }

    static func countMeasure(_ text: String) -> Double { Double(text.count) }

    /// A measure with uneven characters, as a proportional font has: narrow i and l, wide é and m.
    static func proportionalMeasure(_ text: String) -> Double {
        text.reduce(0.0) { sum, c in
            switch c {
            case "i", "l", "j", ".", "/": sum + 0.5
            case "é", "m", "W": sum + 1.5
            default: sum + 1
            }
        }
    }
}
