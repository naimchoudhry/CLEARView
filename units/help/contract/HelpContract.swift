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

    public static let clearCommandWindowID = "clear-command"
    public static let clearCommandWindowTitle = "CLEAR Command"
    public static let clearCommandDefaultWidth = 760.0
    public static let clearCommandDefaultHeight = 800.0
    public static let clearCommandMinWidth = 480.0
    public static let clearCommandMinHeight = 400.0
}

/// What the CLEAR Command window knows of the command of the project in the viewer window in front (help#5.2).
nonisolated public enum ClearCommandListing: Hashable, Sendable {
    /// The viewer window in front has no CLEAR project open, or there is none.
    case noProject
    /// The person doesn't allow the project's `clear/bin/clear` to run, so it hasn't been asked.
    case notAllowed(project: String)
    /// Its `clear/bin/clear capabilities` runs or waits for its turn.
    case checking(project: String)
    /// The subcommands its `clear/bin/clear capabilities` lists, each as written, in their order.
    case lists(project: String, subcommands: [String])
    /// Its `capabilities` didn't succeed, as in a command from before CLEAR 0.5.
    case listsNothing(project: String)
    /// Its command couldn't be run or asked, and why.
    case unreadable(project: String, reason: String)
}

/// The Help menu's items, in order, with a divider before What is CLEAR? (help#1.4).
nonisolated public enum HelpMenuItem: String, CaseIterable, Sendable {
    case guide
    case syntaxReference
    case keyboardShortcuts
    case whatIsCLEAR
    case clearCommand
    case versionHistory

    public var title: String {
        switch self {
        case .guide: "CLEARView Guide"
        case .syntaxReference: "Markdown Syntax Reference"
        case .keyboardShortcuts: "Keyboard Shortcuts"
        case .whatIsCLEAR: "What is CLEAR?"
        case .clearCommand: "CLEAR Command Help"
        case .versionHistory: "Version History"
        }
    }

    /// The window the item opens, other than the guide's.
    public var windowID: String? {
        switch self {
        case .clearCommand: HelpWindows.clearCommandWindowID
        case .versionHistory: HelpWindows.versionHistoryWindowID
        default: nil
        }
    }

    /// The guide section the item opens, or nil for CLEAR Command Help and Version History.
    public var sectionID: String? {
        switch self {
        case .guide: GuideSectionID.welcome
        case .syntaxReference: GuideSectionID.syntax
        case .keyboardShortcuts: GuideSectionID.shortcuts
        case .whatIsCLEAR: GuideSectionID.whatIsCLEAR
        case .clearCommand, .versionHistory: nil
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
    /// The Version History page: a title, the running version, then each release, newest first (help#4.15).
    static func versionHistoryMarkdown(currentVersion: String) -> String

    /// The guide window's content. `render` shows Markdown read-only at the app's zoom (the Markdown view, wired by
    /// the app).
    static func makeGuideView(navigation: any GuideNavigating, render: @escaping (String) -> AnyView) -> AnyView
    static func makeVersionHistoryView(markdown: String, render: @escaping (String) -> AnyView) -> AnyView
    /// The Help menu's items, replacing the standard Help menu. `openWindow` opens a window by id, or brings it to
    /// the front (help#1.2–#1.4).
    static func makeHelpMenuItems(navigation: any GuideNavigating, openWindow: @escaping (String) -> Void) -> AnyView
    /// The same, with CLEAR Command Help shown only while `showsClearCommand` is true: while the viewer window in front
    /// has a CLEAR project open (help#5.1).
    static func makeHelpMenuItems(navigation: any GuideNavigating, showsClearCommand: @escaping () -> Bool,
                                  openWindow: @escaping (String) -> Void) -> AnyView

    /// The CLEAR Command window's content: the page for what `listing` gives, shown by `render`, the Markdown view at
    /// the app's zoom. `check` asks the project's command what it offers, as the window opens and as the project in
    /// front changes or comes to be allowed (help#5.2).
    static func makeClearCommandView(listing: @escaping () -> ClearCommandListing, check: @escaping () -> Void,
                                     render: @escaping (String) -> AnyView) -> AnyView
    /// The CLEAR Command page as Markdown for `listing`: what the command is and how to run it, a table of its
    /// subcommands, each linked to its section, and each subcommand's details, impact and options (help#5.3).
    static func clearCommandMarkdown(_ listing: ClearCommandListing) -> String
}
