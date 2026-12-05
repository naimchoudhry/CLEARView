import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import MarkdownViewContract

// Requirements 6 and 7: the title, the app.

// clear-clause: viewer-window#6.1
@Test("viewer-window#6.1: an open folder titles the window with the project's name")
func titleFolder() async {
    let h = Harness()
    await h.openFolder(url("/tmp/P"), name: "Markdown Studio", files: ["README.md"])
    #expect(h.model.windowTitle == "Markdown Studio", "clause 6.1: expected \"Markdown Studio\", got \(h.model.windowTitle)")
}

// clear-clause: viewer-window#6.1
@Test("viewer-window#6.1: an open single file titles the window with the file's name")
func titleSingleFile() async {
    let h = Harness()
    let file = url("/tmp/P/notes.md")
    h.scanner.gate.set(file, .success(TreeOracle.singleFileTree(folder: url("/tmp/P"), fileName: "notes.md")))
    await h.model.open([file]).value
    #expect(h.model.windowTitle == "notes.md", "clause 6.1: expected \"notes.md\", got \(h.model.windowTitle)")
}

// clear-clause: viewer-window#6.1
@Test("viewer-window#6.1: while loading, the title is the folder's name")
func titleLoading() async {
    let h = Harness()
    let root = url("/tmp/P")
    h.stage(folder: root, name: "Markdown Studio", files: ["README.md"])
    h.scanner.gate.hold(root)
    let task = h.model.open([root])
    await waitForScan(h, root, clause: "6.1")
    #expect(h.model.windowTitle == "P", "clause 6.1: expected \"P\" while loading, got \(h.model.windowTitle)")
    h.scanner.gate.release(root)
    await task.value
}

// clear-clause: viewer-window#6.1
@Test("viewer-window#6.1: with nothing open the title is CLEARView")
func titleNothingOpen() {
    let h = Harness()
    #expect(h.model.windowTitle == "CLEARView", "clause 6.1: expected \"CLEARView\", got \(h.model.windowTitle)")
}

// clear-clause: viewer-window#6.1
@Test("viewer-window#6.1: after a failed open the title is CLEARView")
func titleFailed() async {
    let h = Harness()
    let root = url("/tmp/Locked")
    h.scanner.gate.set(root, .failure(.unreadable))
    await h.model.open([root]).value
    #expect(h.model.windowTitle == "CLEARView", "clause 6.1: expected \"CLEARView\", got \(h.model.windowTitle)")
}

// clear-clause: viewer-window#6.2
@Test("viewer-window#6.2: with a folder open the subtitle is the selected file's relative path")
func subtitleFolder() async {
    let h = Harness()
    await h.openFolder(url("/tmp/P"), files: ["README.md", "specs/a/requirements.md"])
    await h.model.select("specs/a/requirements.md").value
    #expect(h.model.windowSubtitle == "specs/a/requirements.md", "clause 6.2: expected \"specs/a/requirements.md\", got \(h.model.windowSubtitle)")
    await h.model.select("README.md").value
    #expect(h.model.windowSubtitle == "README.md", "clause 6.2: expected \"README.md\", got \(h.model.windowSubtitle)")
}

// clear-clause: viewer-window#6.2
@Test("viewer-window#6.2: with a single file, nothing selected or nothing open the subtitle is empty")
func subtitleEmpty() async {
    let h = Harness()
    #expect(h.model.windowSubtitle == "", "clause 6.2: expected \"\" with nothing open, got \(h.model.windowSubtitle)")
    let file = url("/tmp/P/notes.md")
    h.scanner.gate.set(file, .success(TreeOracle.singleFileTree(folder: url("/tmp/P"), fileName: "notes.md")))
    await h.model.open([file]).value
    #expect(h.model.windowSubtitle == "", "clause 6.2: expected \"\" for a single file, got \(h.model.windowSubtitle)")
    await h.openFolder(url("/tmp/Q"), files: ["a.md"])
    await h.model.select(nil).value
    #expect(h.model.windowSubtitle == "", "clause 6.2: expected \"\" with nothing selected, got \(h.model.windowSubtitle)")
    let gone = url("/tmp/Gone")
    h.scanner.gate.set(gone, .failure(.notFound))
    await h.model.open([gone]).value
    #expect(h.model.windowSubtitle == "", "clause 6.2: expected \"\" after a failed open, got \(h.model.windowSubtitle)")
}

// clear-clause: viewer-window#6.1, viewer-window#6.2
@Test("viewer-window#6.2: property: title and subtitle follow the open tree and the selection")
func titleSubtitleProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 62)
    for round in 0..<120 {
        let h = Harness()
        let files = TreeGenerator.randomFiles(&rng)
        let tree = await h.openFolder(url("/tmp/P"), name: "Project \(round)", files: files)
        let listed = TreeOracle.allFiles(tree.items).map(\.relativePath)
        #expect(h.model.windowTitle == "Project \(round)", "clause 6.1: round \(round): expected the project name, got \(h.model.windowTitle) \(seedNote(rng))")
        for _ in 0..<5 {
            let pick: String? = Bool.random(using: &rng) ? nil : listed.randomElement(using: &rng)
            await h.model.select(pick).value
            #expect(h.model.windowSubtitle == (pick ?? ""),
                    "clause 6.2: round \(round), selected \(describe(pick)): expected subtitle \(describe(pick ?? "")), got \(h.model.windowSubtitle) \(seedNote(rng))")
        }
    }
}

// clear-clause: viewer-window#7.1
// clear-needs: app
@Test("viewer-window#7.1: the app has one window and quits when it is closed",
      .disabled("NOT RUN: needs app: launch CLEARView, open a folder, check there is a single window (File ▸ Open… replaces its content, no second window), then close the window and check the app quits"))
func oneWindowQuitsOnClose() {}

// clear-clause: viewer-window#7.2
// clear-needs: app
@Test("viewer-window#7.2: File ▸ Open… with ⌘O shows the open panel",
      .disabled("NOT RUN: needs app: the File menu has Open… with the shortcut ⌘O; choosing it and pressing ⌘O each show the open panel"))
func openMenuItem() {}

// clear-clause: viewer-window#7.3
// clear-needs: app
@Test("viewer-window#7.3: the app opens what Finder hands it without becoming the default Markdown app",
      .disabled("NOT RUN: needs app: drop a folder on CLEARView's Dock icon (it opens); Open With ▸ CLEARView on a .md file opens it; double-clicking a .md file still opens it in its default app"))
func finderHandOff() {}

// clear-clause: viewer-window#2.5
// clear-needs: app
@Test("viewer-window#2.5: the opened item stays accessible while open, and the one opened before is given up",
      .disabled("NOT RUN: needs app: in the running sandboxed app, open a folder from the open panel: its files are listed and shown and its images load; open a second folder, then the first again through the open panel, and the first shows again"))
func securityScope() {}

// clear-clause: viewer-window#7.4
// clear-needs: app
@Test("viewer-window#7.4: the app's look: window size, sidebar width, accent colour, icon, message symbols",
      .disabled("NOT RUN: needs app: launch with nothing to open: window 1100 × 760 points, can't be made smaller than 640 × 400; sidebar 260 points wide, resizable between 180 and 420; folder symbol above \"No Folder Open\"; selected sidebar row in #D97757 (#E08A6D in dark appearance); CLEARView icon in the Dock; the empty-folder message shows a document with a question mark, \"No File Selected\" a sidebar symbol, and a failed open or read a warning triangle"))
func appLook() {}

// clear-clause: viewer-window#1.1, viewer-window#2.1, viewer-window#2.2
// clear-needs: app
@Test("viewer-window#2.2: the window presents the open panel from the model",
      .disabled("NOT RUN: needs app: at launch with nothing to open, and after File ▸ Open… or ⌘O, the open panel appears; it lets you choose one folder or one Markdown file, not several, and not a .txt file or an app; closing it without choosing leaves the window as it was and a second File ▸ Open… shows it again"))
func windowPresentsOpenPanel() {}

// clear-clause: viewer-window#1.3, viewer-window#3.3, viewer-window#3.4
// clear-needs: app
@Test("viewer-window#3.4: the Open… button shows on messages that offer it and shows the open panel when pressed",
      .disabled("NOT RUN: needs app: the Open… button shows under \"No Folder Open\", \"No Markdown Files\" and \"Can't Open …\" messages, and not under \"No File Selected\", \"Can't Read …\" or \"Opening …\"; pressing it shows the open panel"))
func openButtonInWindow() {}

// clear-clause: viewer-window#1.2
// clear-needs: app
@Test("viewer-window#1.2: when Finder launches the app to open a folder, the open panel never appears",
      .disabled("NOT RUN: needs app: quit CLEARView, then open a folder with it from Finder (Open With) or `open -a CLEARView <folder>`; the folder opens and the open panel never appears, not even briefly"))
func launchedToOpenNoPanelInApp() {}

// clear-clause: viewer-window#7.6, viewer-window#8.2
@Test("viewer-window#7.6: the entitlements are exactly sandbox, user-selected read-write and network client")
func entitlements() throws {
    // Walk up from this file to the repository root, which holds Support/CLEARView.entitlements.
    var dir = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    var file: URL?
    for _ in 0..<10 {
        let candidate = dir.appendingPathComponent("Support/CLEARView.entitlements")
        if FileManager.default.fileExists(atPath: candidate.path) { file = candidate; break }
        dir = dir.deletingLastPathComponent()
    }
    guard let file else {
        Issue.record("clause 7.6: Support/CLEARView.entitlements not found above \(#filePath)")
        return
    }
    let data = try Data(contentsOf: file)
    let plist = try PropertyListSerialization.propertyList(from: data, options: [], format: nil)
    guard let dict = plist as? [String: Any] else {
        Issue.record("clause 7.6: expected the entitlements to be a dictionary, got \(describe(plist))")
        return
    }
    let expectedKeys: Set<String> = ["com.apple.security.app-sandbox", "com.apple.security.files.user-selected.read-write",
                                     "com.apple.security.network.client"]
    #expect(Set(dict.keys) == expectedKeys, "clause 7.6: expected exactly \(expectedKeys.sorted()), got \(dict.keys.sorted())")
    for key in expectedKeys {
        #expect((dict[key] as? Bool) == true, "clause 7.6: expected \(key) true, got \(describe(dict[key] as Any))")
    }
}
