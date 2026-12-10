// clear-contract: help
import Foundation
import SwiftUI

// The Help menu, the CLEARView Guide window and the Version History window (help), as in Markdown Studio.

/// One page of the guide, written in Markdown.
nonisolated public struct GuideSection: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    /// The sidebar's SF Symbol.
    public let symbol: String
    public let markdown: String

    public init(id: String, title: String, symbol: String, markdown: String) {
        self.id = id
        self.title = title
        self.symbol = symbol
        self.markdown = markdown
    }
}

/// A group of sections in the guide's sidebar.
nonisolated public struct GuideChapter: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let sections: [GuideSection]

    public init(id: String, title: String, sections: [GuideSection]) {
        self.id = id
        self.title = title
        self.sections = sections
    }
}

/// Section ids the Help menu opens (help#1.2).
nonisolated public enum GuideSectionID {
    public static let welcome = "welcome"
    public static let whatIsCLEAR = "what-is-clear"
    public static let syntax = "syntax"
    public static let shortcuts = "shortcuts"
}

/// The help windows and their text (help#2.1, #3.1, #4.1).
nonisolated public enum HelpWindows {
    public static let guideWindowID = "guide"
    public static let guideWindowTitle = "CLEARView Guide"
    public static let guideDefaultWidth = 960.0
    public static let guideDefaultHeight = 700.0
    public static let searchPrompt = "Search the Guide"

    public static let versionHistoryWindowID = "version-history"
    public static let versionHistoryWindowTitle = "Version History"
    public static let versionHistoryDefaultWidth = 720.0
    public static let versionHistoryDefaultHeight = 760.0
    public static let versionHistoryMinWidth = 480.0
    public static let versionHistoryMinHeight = 400.0
}

/// The Help menu's items, in order, with a divider before What is CLEAR? (help#1.1).
nonisolated public enum HelpMenuItem: String, CaseIterable, Sendable {
    case guide
    case syntaxReference
    case keyboardShortcuts
    case whatIsCLEAR
    case versionHistory

    public var title: String {
        switch self {
        case .guide: "CLEARView Guide"
        case .syntaxReference: "Markdown Syntax Reference"
        case .keyboardShortcuts: "Keyboard Shortcuts"
        case .whatIsCLEAR: "What is CLEAR?"
        case .versionHistory: "Version History"
        }
    }

    /// The guide section the item opens, or nil for Version History.
    public var sectionID: String? {
        switch self {
        case .guide: GuideSectionID.welcome
        case .syntaxReference: GuideSectionID.syntax
        case .keyboardShortcuts: GuideSectionID.shortcuts
        case .whatIsCLEAR: GuideSectionID.whatIsCLEAR
        case .versionHistory: nil
        }
    }

    /// ⌘? for the guide; the others have no shortcut.
    public var keyEquivalent: Character? { self == .guide ? "?" : nil }
}

/// Which guide section the guide window shows. One for the app, shared by the Help menu and the guide window
/// (help#2.4).
public protocol GuideNavigating: AnyObject, Observable {
    var selection: String? { get set }
}

/// The entry point the evidence and `app/` call: `public enum HelpUnit: HelpEntryPoint` in `src/`.
public protocol HelpEntryPoint {
    /// The guide, in sidebar order (help#2.5).
    static var guideChapters: [GuideChapter] { get }
    /// The section with `id`, or nil.
    static func guideSection(id: String?) -> GuideSection?
    /// The section the guide shows for `selection`: that section, or the first section of the first chapter
    /// (help#2.3).
    static func displayedGuideSection(for selection: String?) -> GuideSection
    /// The sidebar's search: chapters keep only the sections whose title or text contains `query` (help#3.2).
    static func filterGuide(_ chapters: [GuideChapter], query: String) -> [GuideChapter]

    /// Starts at the welcome section (help#2.4).
    static func makeGuideNavigation() -> any GuideNavigating

    /// "version (build)" from a bundle's info dictionary (`CFBundleShortVersionString`, `CFBundleVersion`), with "?"
    /// for any that's missing, such as "1.1 (2)" (help#4.3).
    static func versionText(bundleInfo: [String: Any]?) -> String
    /// The Version History page: a title, the running version, then each release, newest first (help#4.11).
    static func versionHistoryMarkdown(currentVersion: String) -> String

    /// The guide window's content. `render` shows Markdown read-only at the app's zoom (the Markdown view, wired by
    /// the app).
    static func makeGuideView(navigation: any GuideNavigating, render: @escaping (String) -> AnyView) -> AnyView
    static func makeVersionHistoryView(markdown: String, render: @escaping (String) -> AnyView) -> AnyView
    /// The Help menu's items, replacing the standard Help menu. `openWindow` opens a window by id, or brings it to
    /// the front (help#1.1–#1.3).
    static func makeHelpMenuItems(navigation: any GuideNavigating, openWindow: @escaping (String) -> Void) -> AnyView
}
