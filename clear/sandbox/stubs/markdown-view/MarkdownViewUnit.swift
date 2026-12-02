// Stub for the auditor's sandbox: satisfies the contract so the evidence compiles. Not the implementation.
import Foundation
import SwiftUI
import MarkdownViewContract

public enum MarkdownViewUnit: MarkdownViewEntryPoint {
    public static func makePage(configuration: MarkdownViewConfiguration) async -> any MarkdownPageHosting { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeView(document: MarkdownDocument, configuration: MarkdownViewConfiguration) -> AnyView { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func linkTarget(forHref href: String, inDocumentAt relativePath: String) -> MarkdownLinkTarget { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func navigationDecision(for url: URL, pageHasLoaded: Bool) -> MarkdownNavigationDecision { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func fileResponse(for url: URL, root: URL?) -> MarkdownFileResponse { fatalError("stub: the auditor's sandbox has no implementation") }
}
