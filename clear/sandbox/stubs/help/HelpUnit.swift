// Stub for the auditor's sandbox: satisfies the contract so the evidence compiles. Not the implementation.
import Foundation
import SwiftUI
import HelpContract

public enum HelpUnit: HelpEntryPoint {
    public static var guideChapters: [GuideChapter] { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func guideSection(id: String?) -> GuideSection? { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func displayedGuideSection(for selection: String?) -> GuideSection { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func filterGuide(_ chapters: [GuideChapter], query: String) -> [GuideChapter] { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeGuideNavigation() -> any GuideNavigating { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func versionText(bundleInfo: [String: Any]?) -> String { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func versionHistoryMarkdown(currentVersion: String) -> String { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeGuideView(navigation: any GuideNavigating, render: @escaping (String) -> AnyView) -> AnyView { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeVersionHistoryView(markdown: String, render: @escaping (String) -> AnyView) -> AnyView { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeHelpMenuItems(navigation: any GuideNavigating, openWindow: @escaping (String) -> Void) -> AnyView { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeHelpMenuItems(navigation: any GuideNavigating, showsClearCommand: @escaping () -> Bool, openWindow: @escaping (String) -> Void) -> AnyView { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeClearCommandView(listing: @escaping () -> ClearCommandListing, check: @escaping () -> Void, render: @escaping (String) -> AnyView) -> AnyView { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func clearCommandMarkdown(_ listing: ClearCommandListing) -> String { fatalError("stub: the auditor's sandbox has no implementation") }
}
