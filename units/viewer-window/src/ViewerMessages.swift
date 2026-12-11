// clear-implements: viewer-window#1.3
// clear-implements: viewer-window#3.3
// clear-implements: viewer-window#3.4
// clear-implements: viewer-window#3.6
// clear-implements: viewer-window#3.7
// clear-implements: viewer-window#5.6
// clear-implements: viewer-window#5.12
// clear-implements: viewer-window#7.4
// clear-implements: viewer-window#8.3
// clear-implements: viewer-window#8.6
// clear-implements: viewer-window#8.7
// clear-implements: viewer-window#15.1
// clear-implements: viewer-window#15.6
// clear-implements: viewer-window#15.9
// clear-implements: viewer-window#15.16
// clear-implements: viewer-window#15.17
// clear-implements: viewer-window#15.18
// clear-implements: viewer-window#16.9
// clear-implements: viewer-window#16.13
// clear-implements: viewer-window#16.20
import EvidenceContract
import Foundation
import ProjectFilesContract
import ViewerWindowContract

/// What the detail pane says when it has no document to show.
enum ViewerMessages {
    static let nothingOpen = ViewerMessage(title: "No Folder Open", text: "Choose a folder or a Markdown file to view.",
                                           offersOpenButton: true)
    static let noFileSelected = ViewerMessage(title: "No File Selected", text: "Select a file in the sidebar.",
                                              offersOpenButton: false)

    /// A folder or file being opened. It has no text: the pane shows it as progress.
    static func opening(_ url: URL) -> ViewerMessage {
        opening(named: url.lastPathComponent)
    }

    static func opening(named name: String) -> ViewerMessage {
        ViewerMessage(title: "Opening “\(name)”…", text: "", offersOpenButton: false)
    }

    /// Shown under the progress, with Cancel, once opening has taken 5 seconds (viewer-window#3.7).
    static let openingSlowly = "CLEARView is looking for Markdown files in every folder inside it. "
        + "A whole disk can take minutes."

    static func noMarkdownFiles(_ folder: URL) -> ViewerMessage {
        ViewerMessage(title: "No Markdown Files", text: "\(folder.lastPathComponent) has no .md or .markdown files.",
                      offersOpenButton: true)
    }

    static func cantOpen(_ url: URL, _ error: ProjectFilesError) -> ViewerMessage {
        let text = switch error {
        case .unreadable: "CLEARView doesn't have permission to read it."
        case .notFound: "It no longer exists."
        case .notMarkdown: "It isn't a folder or a Markdown file."
        case .cancelled: "Opening it was cancelled."
        }
        return ViewerMessage(title: "Can't Open “\(url.lastPathComponent)”", text: text, offersOpenButton: true)
    }

    static func cantRead(_ file: ProjectFile, _ error: ProjectFilesError) -> ViewerMessage {
        let text = error == .unreadable ? "CLEARView doesn't have permission to read it."
                                        : "It may have been moved or deleted since the folder was opened."
        return ViewerMessage(title: "Can't Read “\(file.name)”", text: text, offersOpenButton: false)
    }

    static func cantEdit(_ file: ProjectFile, _ error: any Error) -> ViewerMessage {
        ViewerMessage(title: "Can't Open “\(file.name)” in Markdown Studio", text: error.localizedDescription,
                      offersOpenButton: false)
    }

    static func cantEditFiles(in folder: ProjectFolder, _ error: any Error) -> ViewerMessage {
        ViewerMessage(title: "Can't Open the Files in “\(folder.name)” in Markdown Studio",
                      text: error.localizedDescription, offersOpenButton: false)
    }

    /// Why the Evidence section can't list the evidence (15.1).
    static func cantReadEvidence(_ error: EvidenceError) -> ViewerMessage {
        ViewerMessage(title: "Can't Read the Evidence", text: reason(error), offersOpenButton: false)
    }

    static func cantReadTasks(_ error: EvidenceError) -> ViewerMessage {
        ViewerMessage(title: "Can't Read the List", text: reason(error), offersOpenButton: false)
    }

    /// `clear/bin/clear todo` didn't succeed: the last 20 lines of what it wrote, or why it didn't run (16.9).
    static func cantRefreshTasks(_ text: String) -> ViewerMessage {
        ViewerMessage(title: "Couldn't refresh the Tasks list", text: text, offersOpenButton: false)
    }

    /// An action's run didn't succeed: the last 20 lines of what it wrote, or why it couldn't start (16.13).
    static func cantCarryOutTask(_ text: String) -> ViewerMessage {
        ViewerMessage(title: "Couldn't carry out the task", text: text, offersOpenButton: false)
    }

    /// The last 20 lines of what a run wrote. The line break that ends what it wrote starts no line.
    static func lastLines(of output: String) -> String {
        var lines = output.split(omittingEmptySubsequences: false) { $0 == "\n" || $0 == "\r\n" }
        if lines.count > 1, lines.last?.isEmpty == true {
            lines.removeLast()
        }
        return lines.suffix(20).joined(separator: "\n")
    }

    /// Why the project's `clear/bin/clear` didn't run (16.9, 16.13).
    static func whyNotRun(_ error: EvidenceError) -> String {
        reason(error)
    }

    static func cantReadEvidenceFile(_ relativePath: String, _ error: EvidenceError) -> ViewerMessage {
        ViewerMessage(title: "Can't Read “\(ViewerModel.name(of: relativePath))”", text: reason(error),
                      offersOpenButton: false)
    }

    static func cantOpenInXcode(_ file: EvidenceFile, _ error: any Error) -> ViewerMessage {
        ViewerMessage(title: "Can't Open “\(ViewerModel.name(of: file.path))” in Xcode", text: error.localizedDescription,
                      offersOpenButton: false)
    }

    private static func reason(_ error: EvidenceError) -> String {
        switch error {
        case .notACLEARProject: "The folder no longer holds clear/rules.md."
        case .notAnEvidenceFile: "It isn't in a units/<unit>/tests/audit folder."
        case .unreadable(let reason): reason
        case .notAllowed: "CLEARView isn't allowed to run this project's clear/bin/clear."
        case .noClearCommand: "This project has no clear/bin/clear to run."
        case .couldNotRun(let reason): "clear/bin/clear couldn't be started: \(reason)."
        case .stopped: "It was stopped."
        }
    }

    /// The symbol a message shows above its title (viewer-window#7.4).
    static func symbol(for message: ViewerMessage) -> String {
        if message == nothingOpen { return "folder" }
        if message == noFileSelected { return "sidebar.left" }
        if message.title == "No Markdown Files" { return "doc.questionmark" }
        return "exclamationmark.triangle"
    }
}
