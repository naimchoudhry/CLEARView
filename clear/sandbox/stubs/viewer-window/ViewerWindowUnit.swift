// Stub for the auditor's sandbox: satisfies the contract so the evidence compiles. Not the implementation.
import Foundation
import SwiftUI
import UniformTypeIdentifiers
import MarkdownViewContract
import ProjectFilesContract
import ViewerWindowContract

public enum ViewerWindowUnit: ViewerWindowEntryPoint {
    public static var openPanelContentTypes: [UTType] { fatalError("stub: the auditor's sandbox has no implementation") }
    public static var openPanelAllowsMultipleSelection: Bool { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading, watcher: any ProjectFileWatching, editor: any ViewerFileEditing) -> any ViewerModeling { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading) -> any ViewerModeling { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeMarkdownStudioEditor() -> any ViewerFileEditing { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeWindowView(model: any ViewerModeling, documentView: @escaping ViewerDocumentViewMaker) -> AnyView { fatalError("stub: the auditor's sandbox has no implementation") }
}
