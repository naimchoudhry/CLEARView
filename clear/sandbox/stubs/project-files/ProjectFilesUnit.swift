// Stub for the auditor's sandbox: satisfies the contract so the evidence compiles. Not the implementation.
import Foundation
import ProjectFilesContract

public enum ProjectFilesUnit: ProjectFilesEntryPoint {
    public static func makeScanner() -> any ProjectScanning { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeReader() -> any ProjectFileReading { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeWatcher() -> any ProjectFileWatching { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeSearcher() -> any ProjectSearching { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func isMarkdownFileName(_ name: String) -> Bool { fatalError("stub: the auditor's sandbox has no implementation") }
}
