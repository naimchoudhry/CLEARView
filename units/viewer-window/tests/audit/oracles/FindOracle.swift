import Foundation
import MarkdownViewContract
import ProjectFilesContract

/// The find bar's and the project search's texts and moves, written from viewer-window#12.5, #13.3 and #13.6 alone.
nonisolated enum FindOracle {
    /// 13.6: what the end of the find field shows.
    static func description(query: String, result: MarkdownFindResult) -> String {
        if let error = result.error { return error }
        if query.isEmpty { return "" }
        if result.count == 0 { return "No matches" }
        if let current = result.current { return "\(current + 1) of \(result.count)" }
        return result.count == 1 ? "1 match" : "\(result.count) matches"
    }

    /// 13.3: the index Find Next asks the page to make current, or nil when it asks nothing.
    static func next(count: Int, current: Int?, wraps: Bool) -> Int? {
        guard count > 0 else { return nil }
        guard let current else { return 0 }
        if current + 1 < count { return current + 1 }
        return wraps ? 0 : nil
    }

    /// 13.3: the index Find Previous asks the page to make current, or nil when it asks nothing.
    static func previous(count: Int, current: Int?, wraps: Bool) -> Int? {
        guard count > 0 else { return nil }
        guard let current else { return count - 1 }
        if current > 0 { return current - 1 }
        return wraps ? count - 1 : nil
    }

    /// 12.5: the line above the results.
    static func summary(text: String, results: [ProjectSearchFileResult]) -> String {
        if text.isEmpty { return "" }
        let files = results.count
        if files == 0 { return "No matches" }
        let matches = results.reduce(0) { $0 + $1.lines.reduce(0) { $0 + $1.matches.count } }
        return "\(matches) match\(matches == 1 ? "" : "es") in \(files) file\(files == 1 ? "" : "s")"
    }

    /// 12.6: the match index made current for a click on `line` (nil: the file's row), where the page holds `count`.
    static func clickedMatch(lines: [ProjectSearchLine], line: Int?, pageCount: Int) -> Int? {
        guard let line else { return nil }
        guard let position = lines.firstIndex(where: { $0.number == line }) else { return nil }
        let before = lines[..<position].reduce(0) { $0 + $1.matches.count }
        return min(before, pageCount - 1)
    }
}
