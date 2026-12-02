// clear-implements: viewer-window#2.1
import Foundation
import ProjectFilesContract
import SwiftUI
import UniformTypeIdentifiers
import ViewerWindowContract

/// The viewer-window unit: CLEARView's window and the model behind it.
public enum ViewerWindowUnit: ViewerWindowEntryPoint {
    /// One folder or one Markdown file. A package isn't a folder, and plain text isn't Markdown.
    public static var openPanelContentTypes: [UTType] {
        [.folder, UTType("net.daringfireball.markdown") ?? UTType(importedAs: "net.daringfireball.markdown",
                                                                   conformingTo: .plainText)]
    }

    public static var openPanelAllowsMultipleSelection: Bool {
        false
    }

    public static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading) -> any ViewerModeling {
        ViewerModel(scanner: scanner, reader: reader)
    }

    public static func makeWindowView(model: any ViewerModeling, documentView: @escaping ViewerDocumentViewMaker)
        -> AnyView
    {
        AnyView(ViewerWindowView(model: model, documentView: documentView))
    }
}
