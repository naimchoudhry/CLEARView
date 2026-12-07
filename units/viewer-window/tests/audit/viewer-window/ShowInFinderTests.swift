import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract

// Requirement 5: Show in Finder (5.13).

// clear-clause: viewer-window#5.13
@Test("viewer-window#5.13: Show in Finder on a listed file asks the revealer once for it, and changes nothing else")
func showInFinderFile() async {
    let h = RevealHarness()
    await h.openFolder(files: ["README.md", "specs/a/requirements.md"])
    let before = h.snapshot
    let expandedBefore = h.model.expandedFolders
    #expect(h.tabsText == "[README.md*]", "clause 5.13: instrument fault: expected the tabs [README.md*], got \(h.tabsText)")
    #expect(h.model.selection == "README.md", "clause 5.13: instrument fault: expected selection README.md, got \(describe(h.model.selection))")
    h.model.showInFinder("specs/a/requirements.md")
    #expect(h.revealer.revealed.count == 1, "clause 5.13: expected the revealer asked once, got \(h.revealer.revealed.count) times: \(h.revealedPaths)")
    #expect(h.revealer.revealed.map(\.isFileURL).allSatisfy { $0 }, "clause 5.13: expected a file URL, got \(h.revealer.revealed)")
    #expect(h.revealedPaths == ["/tmp/P/specs/a/requirements.md"], "clause 5.13: expected the path /tmp/P/specs/a/requirements.md, got \(h.revealedPaths)")
    #expect(h.tabsText == "[README.md*]", "clause 5.13: expected the tabs [README.md*], got \(h.tabsText)")
    #expect(h.model.selection == "README.md", "clause 5.13: expected selection README.md, got \(describe(h.model.selection))")
    #expect(h.model.expandedFolders == expandedBefore, "clause 5.13: expected expandedFolders \(expandedBefore.sorted()), got \(h.model.expandedFolders.sorted())")
    #expect(h.snapshot == before, "clause 5.13: expected the state \(before), got \(h.snapshot)")
}

// clear-clause: viewer-window#5.13
@Test("viewer-window#5.13: Show in Finder on a listed folder asks the revealer once for the folder")
func showInFinderFolder() async {
    let h = RevealHarness()
    await h.openFolder(files: ["README.md", "specs/a/requirements.md"])
    h.model.showInFinder("specs")
    #expect(h.revealer.revealed.count == 1, "clause 5.13: expected the revealer asked once, got \(h.revealer.revealed.count) times: \(h.revealedPaths)")
    #expect(h.revealer.revealed.map(\.isFileURL).allSatisfy { $0 }, "clause 5.13: expected a file URL, got \(h.revealer.revealed)")
    #expect(h.revealedPaths == ["/tmp/P/specs"], "clause 5.13: expected the path /tmp/P/specs, got \(h.revealedPaths)")
}

// clear-clause: viewer-window#5.13
@Test("viewer-window#5.13: Show in Finder on a single opened file asks for that file")
func showInFinderSingleFile() async {
    let h = RevealHarness()
    await h.openFile(in: url("/tmp/Q"), named: "notes.md")
    h.model.showInFinder("notes.md")
    #expect(h.revealer.revealed.count == 1, "clause 5.13: expected the revealer asked once, got \(h.revealer.revealed.count) times: \(h.revealedPaths)")
    #expect(h.revealer.revealed.map(\.isFileURL).allSatisfy { $0 }, "clause 5.13: expected a file URL, got \(h.revealer.revealed)")
    #expect(h.revealedPaths == ["/tmp/Q/notes.md"], "clause 5.13: expected the path /tmp/Q/notes.md, got \(h.revealedPaths)")
}

// clear-clause: viewer-window#5.13
@Test("viewer-window#5.13: Show in Finder on a path that isn't listed doesn't ask the revealer")
func showInFinderUnlisted() async {
    let h = RevealHarness()
    await h.openFolder(files: ["README.md", "specs/a/requirements.md"])
    let before = h.snapshot
    for path in ["nope.md", "nope"] {
        h.model.showInFinder(path)
        #expect(h.revealer.revealed.isEmpty, "clause 5.13: showInFinder(\(path)), not listed: expected the revealer not asked, got \(h.revealedPaths)")
    }
    #expect(h.snapshot == before, "clause 5.13: expected the state \(before), got \(h.snapshot)")
}

// clear-clause: viewer-window#5.13
@Test("viewer-window#5.13: Show in Finder with nothing open doesn't ask the revealer")
func showInFinderNothingOpen() {
    let h = RevealHarness()
    h.model.showInFinder("README.md")
    #expect(h.revealer.revealed.isEmpty, "clause 5.13: showInFinder(README.md) with nothing open: expected the revealer not asked, got \(h.revealedPaths)")
}

// clear-clause: viewer-window#5.13
@Test("viewer-window#5.13: must not: nothing but the chosen file or folder is asked for, and nothing is asked for what isn't listed")
func showInFinderMustNot() async {
    let h = RevealHarness()
    await h.openFolder(files: ["README.md", "specs/a/requirements.md", "specs/b/x.md"])
    await h.model.select("specs/b/x.md").value
    await h.model.newTab().value
    h.model.setFolder("specs/a", expanded: false)
    let before = h.snapshot
    for path in ["", "/", "specs/", "specs/zzz", "README.md/", "../README.md", "specs/../README.md", "/tmp/P/README.md", "specs/a/requirements", "nope"] {
        h.model.showInFinder(path)
    }
    #expect(h.revealer.revealed.isEmpty, "clause 5.13: expected no ask for unlisted paths, got \(h.revealedPaths)")
    h.model.showInFinder("specs/a")
    h.model.showInFinder("README.md")
    #expect(h.revealedPaths == ["/tmp/P/specs/a", "/tmp/P/README.md"], "clause 5.13: expected exactly the chosen paths [/tmp/P/specs/a, /tmp/P/README.md], got \(h.revealedPaths)")
    #expect(h.snapshot == before, "clause 5.13: expected the tabs, selection and open folders unchanged (\(before)), got \(h.snapshot)")
}

// clear-clause: viewer-window#5.13
@Test("viewer-window#5.13: Show in Finder while another folder loads, and after it failed to open, doesn't ask the revealer")
func showInFinderLoadingAndFailed() async {
    let h = RevealHarness()
    await h.openFolder(files: ["README.md", "specs/a/requirements.md"])
    let q = url("/tmp/Q")
    h.scanner.gate.hold(q)
    h.scanner.gate.set(q, .failure(.notFound))
    let task = h.model.open([q])
    _ = await waitUntil(clause: "5.13", "the scanner was asked for /tmp/Q") { h.scanner.gate.callCount(q) >= 1 }
    for path in ["README.md", "specs/a/requirements.md", "specs"] {
        h.model.showInFinder(path)
        #expect(h.revealer.revealed.isEmpty, "clause 5.13: showInFinder(\(path)) while /tmp/Q loads: expected the revealer not asked, got \(h.revealedPaths)")
    }
    h.scanner.gate.release(q)
    _ = await finishes(task, clause: "5.13", "opening /tmp/Q, which fails with .notFound")
    for path in ["README.md", "specs/a/requirements.md", "specs"] {
        h.model.showInFinder(path)
        #expect(h.revealer.revealed.isEmpty, "clause 5.13: showInFinder(\(path)) after /tmp/Q failed to open: expected the revealer not asked, got \(h.revealedPaths)")
    }
}

// clear-clause: viewer-window#5.13
@Test("viewer-window#5.13: property: every listed file and folder is revealed by its own path, and the model's state is unchanged")
func showInFinderProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 513)
    for round in 0..<120 {
        let h = RevealHarness()
        let files = TreeGenerator.randomFiles(&rng)
        let tree = await h.openFolder(files: files)
        let listed = TreeOracle.allFiles(tree.items).map(\.relativePath) + TreeOracle.allFolders(tree.items)
        let before = h.snapshot
        var expected: [String] = []
        for _ in 0..<10 {
            let path = listed.randomElement(using: &rng)!
            expected.append("/tmp/P/" + path)
            h.model.showInFinder(path)
            h.model.showInFinder(path + "-unlisted")
        }
        #expect(h.revealedPaths == expected, "clause 5.13: round \(round), files \(files): expected \(expected), got \(h.revealedPaths) \(seedNote(rng))")
        #expect(h.snapshot == before, "clause 5.13: round \(round), files \(files): expected the state \(before), got \(h.snapshot) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#5.13
// clear-needs: app
@Test("viewer-window#5.13: the shortcut menu offers Show in Finder after Open in New Tab, below a divider, and Finder shows the item",
      .disabled("NOT RUN: needs app: (1) Control-click a file in the sidebar: the shortcut menu shows Open in New Tab, a divider, then Show in Finder; choosing Show in Finder brings Finder to the front showing the file's folder with the file selected. (2) Control-click a folder and choose Show in Finder: Finder shows the folder selected in the folder that holds it. (3) Afterwards the tabs, the selected row and the open folders in the CLEARView window are as before"))
func showInFinderInRunningApp() {}
