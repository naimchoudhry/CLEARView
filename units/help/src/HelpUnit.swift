// clear-implements: help#1.2
// clear-implements: help#1.3
// clear-implements: help#1.4
// clear-implements: help#2.3
// clear-implements: help#2.4
// clear-implements: help#2.5
// clear-implements: help#3.2
// clear-implements: help#4.3
// clear-implements: help#4.13
// clear-implements: help#5.1
import HelpContract
import SwiftUI

/// Replaces the default Help menu with links into the in-app guide.
struct HelpMenuItems: View {
    let navigation: any GuideNavigating
    /// Whether CLEAR Command Help shows: while the viewer window in front has a CLEAR project open.
    var showsClearCommand: () -> Bool = { false }
    /// Opens a window by id, bringing it to the front if it's open.
    let openWindow: (String) -> Void

    var body: some View {
        let showsClearCommand = showsClearCommand()
        ForEach(HelpMenuItem.allCases.filter { $0 != .clearCommand || showsClearCommand }, id: \.self) { item in
            if item == .whatIsCLEAR { Divider() }
            Button(item.title) { choose(item) }
                .keyboardShortcut(item.keyEquivalent.map { KeyboardShortcut(KeyEquivalent($0)) })
        }
    }

    private func choose(_ item: HelpMenuItem) {
        if let sectionID = item.sectionID {
            navigation.selection = sectionID
            openWindow(HelpWindows.guideWindowID)
        } else if let windowID = item.windowID {
            openWindow(windowID)
        }
    }
}

/// The help unit: the Help menu, the CLEARView Guide and Version History.
public enum HelpUnit: HelpEntryPoint {
    public static var guideChapters: [GuideChapter] { GuideContent.chapters }

    public static func guideSection(id: String?) -> GuideSection? {
        GuideContent.section(id: id)
    }

    public static func displayedGuideSection(for selection: String?) -> GuideSection {
        GuideContent.displayed(for: selection)
    }

    public static func filterGuide(_ chapters: [GuideChapter], query: String) -> [GuideChapter] {
        GuideContent.filtered(chapters, query: query)
    }

    public static func makeGuideNavigation() -> any GuideNavigating {
        GuideNavigation()
    }

    public static func versionText(bundleInfo: [String: Any]?) -> String {
        VersionHistory.currentVersion(bundleInfo: bundleInfo)
    }

    public static func versionHistoryMarkdown(currentVersion: String) -> String {
        VersionHistory.markdown(currentVersion: currentVersion)
    }

    public static func makeGuideView(navigation: any GuideNavigating, render: @escaping (String) -> AnyView) -> AnyView {
        AnyView(GuideView(navigation: navigation, render: render))
    }

    public static func makeVersionHistoryView(markdown: String, render: @escaping (String) -> AnyView) -> AnyView {
        AnyView(VersionHistoryView(markdown: markdown, render: render))
    }

    public static func makeHelpMenuItems(navigation: any GuideNavigating, openWindow: @escaping (String) -> Void) -> AnyView {
        AnyView(HelpMenuItems(navigation: navigation, openWindow: openWindow))
    }

    public static func makeHelpMenuItems(navigation: any GuideNavigating, showsClearCommand: @escaping () -> Bool,
                                         openWindow: @escaping (String) -> Void) -> AnyView {
        AnyView(HelpMenuItems(navigation: navigation, showsClearCommand: showsClearCommand, openWindow: openWindow))
    }

    public static func clearCommandMarkdown(_ listing: ClearCommandListing) -> String {
        ClearCommandHelp.markdown(listing)
    }

    public static func makeClearCommandView(listing: @escaping () -> ClearCommandListing, check: @escaping () -> Void,
                                            render: @escaping (String) -> AnyView) -> AnyView {
        AnyView(ClearCommandView(listing: listing, check: check, render: render))
    }
}
