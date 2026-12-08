import Foundation
import AppKit
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import MarkdownViewContract

// Requirement 8: editing in Markdown Studio (clauses 8.2 to 8.4 and 8.8; 8.5 to 8.7 are in EditMenuTests.swift; the evidence file cases of 8.8 are in EvidenceXcodeTests.swift).

// clear-clause: viewer-window#8.8
@Test("viewer-window#8.8: with Markdown Studio installed the button is disabled unless a file is shown")
func editButtonStates() async {
    let h = WatchHarness(markdownStudioInstalled: true)
    #expect(h.model.editButton == .disabled, "clause 8.8: a new model: expected .disabled, got \(h.model.editButton)")
    await h.openFolder(url("/tmp/P"), files: ["README.md"])
    #expect(h.model.detail == h.document("text of /tmp/P/README.md", "README.md"), "clause 8.8: instrument fault: expected README.md shown, got \(describe(h.model.detail))")
    #expect(h.model.editButton == .enabled, "clause 8.8: README.md shown: expected .enabled, got \(h.model.editButton)")

    let failing = WatchHarness(markdownStudioInstalled: true)
    failing.reader.gate.set(url("/tmp/P/README.md"), .failure(.notFound))
    await failing.openFolder(url("/tmp/P"), files: ["README.md"])
    #expect(failing.model.detail == .message(ViewerOracle.cantReadNotFound("README.md")), "clause 8.8: instrument fault: expected the Can't Read message, got \(describe(failing.model.detail))")
    #expect(failing.model.editButton == .disabled, "clause 8.8: the reader threw .notFound: expected .disabled, got \(failing.model.editButton)")

    let loading = WatchHarness(markdownStudioInstalled: true)
    loading.stage(folder: url("/tmp/P"), files: ["README.md"])
    loading.scanner.gate.hold(url("/tmp/P"))
    let opening = loading.model.open([url("/tmp/P")])
    _ = await waitUntil(clause: "8.8", "the scanner was asked for /tmp/P") { loading.scanner.gate.callCount(url("/tmp/P")) >= 1 }
    #expect(loading.model.state == .loading(url("/tmp/P")), "clause 8.8: instrument fault: expected loading, got \(describe(loading.model.state))")
    #expect(loading.model.editButton == .disabled, "clause 8.8: while loading: expected .disabled, got \(loading.model.editButton)")
    loading.scanner.gate.release(url("/tmp/P"))
    await opening.value
}

// clear-clause: viewer-window#8.8
@Test("viewer-window#8.8: with Markdown Studio not installed the button is hidden, whatever is shown")
func editButtonHiddenWhenNotInstalled() async {
    let h = WatchHarness(markdownStudioInstalled: false)
    #expect(h.model.editButton == .hidden, "clause 8.8: a new model: expected .hidden, got \(h.model.editButton)")
    await h.openFolder(url("/tmp/P"), files: ["README.md", "b.md"])
    #expect(h.model.editButton == .hidden, "clause 8.8: a file shown: expected .hidden, got \(h.model.editButton)")
    await h.model.select(nil).value
    #expect(h.model.editButton == .hidden, "clause 8.8: no file selected: expected .hidden, got \(h.model.editButton)")
    h.reader.gate.set(url("/tmp/P/b.md"), .failure(.unreadable))
    await h.model.select("b.md").value
    #expect(h.model.editButton == .hidden, "clause 8.8: a read failed: expected .hidden, got \(h.model.editButton)")
    // The model that watches nothing and finds no Markdown Studio.
    let plain = Harness()
    #expect(plain.model.editButton == .hidden, "clause 8.8: makeModel(scanner:reader:): expected .hidden, got \(plain.model.editButton)")
    await plain.openFolder(url("/tmp/P"), files: ["README.md"])
    #expect(plain.model.editButton == .hidden, "clause 8.8: makeModel(scanner:reader:) with a file shown: expected .hidden, got \(plain.model.editButton)")
}

// clear-clause: viewer-window#8.8
@Test("viewer-window#8.8: must not show the button while Markdown Studio isn't installed")
func mustNotShowButtonWhenNotInstalled() async {
    var rng = SplitMix64.fromEnvironment(offset: 81)
    for round in 0..<60 {
        let h = WatchHarness(markdownStudioInstalled: false)
        let files = TreeGenerator.randomFiles(&rng)
        let tree = await h.openFolder(url("/tmp/P"), files: files)
        let listed = TreeOracle.allFiles(tree.items).map(\.relativePath)
        for step in 0..<8 {
            let choice = Int.random(in: 0..<4, using: &rng)
            switch choice {
            case 0: await h.model.select(nil).value
            case 1:
                let file = listed.randomElement(using: &rng)!
                if Bool.random(using: &rng) { h.reader.gate.set(url("/tmp/P/\(file)"), .failure(.notFound)) }
                await h.model.select(file).value
            case 2: await h.model.open([url("/tmp/Missing\(step)")]).value
            default: await h.openFolder(url("/tmp/P"), files: files)
            }
            #expect(h.model.editButton == .hidden, "clause 8.8: round \(round) step \(step) (action \(choice)), files \(files): expected .hidden, got \(h.model.editButton) \(seedNote(rng))")
        }
    }
}

// clear-clause: viewer-window#8.8
// clear-needs: app
@Test("viewer-window#8.8: the toolbar shows the button at its right-hand end, with a pencil and the words, dimmed while no file is shown",
      .disabled("NOT RUN: needs app: with Markdown Studio installed, the window's toolbar shows the button at its right-hand end, above the detail pane, with a pencil symbol and the words \"Edit in Markdown Studio\", dimmed while no file is shown"))
func editButtonInRunningApp() {}

// clear-clause: viewer-window#8.2
@Test("viewer-window#8.2: pressing the button asks the editor once to open the shown file")
func editAsksEditor() async {
    let h = WatchHarness()
    await h.openFolder(url("/tmp/P"), files: ["specs/a/requirements.md"])
    #expect(h.model.detail == h.document("text of /tmp/P/specs/a/requirements.md", "specs/a/requirements.md"), "clause 8.2: instrument fault: expected requirements.md shown, got \(describe(h.model.detail))")
    await h.model.editInMarkdownStudio().value
    let expected = "/tmp/P/specs/a/requirements.md"
    let paths = h.editor.requests.map { $0.map(\.path) }
    #expect(h.editor.requests.count == 1, "clause 8.2: expected the editor asked once, got \(h.editor.requests.count) time(s): \(paths)")
    #expect(h.editor.requests.first?.count == 1, "clause 8.2: expected one request holding one URL, got \(paths)")
    #expect(h.editor.requests.first?.allSatisfy(\.isFileURL) == true && paths == [[expected]],
            "clause 8.2: expected one request holding file://\(expected), got \(paths)")
}

// clear-clause: viewer-window#8.2
@Test("viewer-window#8.2: with nothing open, or a message shown, pressing the button doesn't ask the editor")
func editNothingShown() async {
    let h = WatchHarness()
    await h.model.editInMarkdownStudio().value
    #expect(h.editor.requests.isEmpty, "clause 8.2: nothing open: expected no request, got \(h.editor.requests)")
    h.reader.gate.set(url("/tmp/P/a.md"), .failure(.notFound))
    await h.openFolder(url("/tmp/P"), files: ["a.md"])
    #expect(h.model.detail == .message(ViewerOracle.cantReadNotFound("a.md")), "clause 8.2: instrument fault: expected the Can't Read message, got \(describe(h.model.detail))")
    await h.model.editInMarkdownStudio().value
    #expect(h.editor.requests.isEmpty, "clause 8.2: Can't Read “a.md” shown: expected no request, got \(h.editor.requests)")
}

// clear-clause: viewer-window#8.2
@Test("viewer-window#8.2: must not ask while no file is shown, or for any file but the shown one")
func editMustNotAskWrongly() async {
    let h = WatchHarness()
    // No file shown: loading, no markdown files, no file selected, failed open.
    h.stage(folder: url("/tmp/L"), files: ["l.md"])
    h.scanner.gate.hold(url("/tmp/L"))
    let loading = h.model.open([url("/tmp/L")])
    _ = await waitUntil(clause: "8.2", "the scanner was asked for /tmp/L") { h.scanner.gate.callCount(url("/tmp/L")) >= 1 }
    await h.model.editInMarkdownStudio().value
    #expect(h.editor.requests.isEmpty, "clause 8.2: while loading: expected no request, got \(h.editor.requests)")
    h.scanner.gate.release(url("/tmp/L"))
    await loading.value

    await h.openFolder(url("/tmp/Empty"), files: [])
    await h.model.editInMarkdownStudio().value
    #expect(h.editor.requests.isEmpty, "clause 8.2: no Markdown files: expected no request, got \(h.editor.requests)")

    await h.model.open([url("/tmp/Gone")]).value
    await h.model.editInMarkdownStudio().value
    #expect(h.editor.requests.isEmpty, "clause 8.2: failed open: expected no request, got \(h.editor.requests)")

    await h.openFolder(url("/tmp/P"), files: ["a.md", "b.md"])
    await h.model.select(nil).value
    await h.model.editInMarkdownStudio().value
    #expect(h.editor.requests.isEmpty, "clause 8.2: no file selected: expected no request, got \(h.editor.requests)")

    // Only the shown file, whichever was shown before.
    await h.model.select("b.md").value
    await h.model.select("a.md").value
    await h.model.editInMarkdownStudio().value
    #expect(h.editor.requests.map { $0.map(\.path) } == [["/tmp/P/a.md"]], "clause 8.2: a.md shown after b.md: expected one request [[/tmp/P/a.md]], got \(h.editor.requests.map { $0.map(\.path) })")
    await h.openFolder(url("/tmp/Q"), files: ["q.md"])
    await h.model.editInMarkdownStudio().value
    #expect(h.editor.requests.map { $0.map(\.path) } == [["/tmp/P/a.md"], ["/tmp/Q/q.md"]], "clause 8.2: q.md shown after another folder: expected requests [[/tmp/P/a.md], [/tmp/Q/q.md]], got \(h.editor.requests.map { $0.map(\.path) })")
}

// clear-clause: viewer-window#8.2
// clear-needs: app
@Test("viewer-window#8.2: pressing the button opens the file in Markdown Studio, which comes to the front",
      .disabled("NOT RUN: needs app: press the button with a file shown; the file opens in Markdown Studio, which comes to the front; an edit saved there shows in CLEARView (5.8)"))
func editInRunningApp() {}

// clear-clause: viewer-window#8.3
@Test("viewer-window#8.3: when Markdown Studio can't open the file an alert names the file and gives the reason")
func editFailureAlert() async {
    let h = WatchHarness()
    await h.openFolder(url("/tmp/P"), files: ["a.md"])
    #expect(h.model.alert == nil, "clause 8.3: instrument fault: expected no alert before pressing, got \(describe(h.model.alert))")
    h.editor.failEdits(with: "The application can't be opened.")
    await h.model.editInMarkdownStudio().value
    let expected = ViewerMessage(title: "Can't Open “a.md” in Markdown Studio", text: "The application can't be opened.", offersOpenButton: false)
    #expect(h.model.alert == expected, "clause 8.3: expected \(describe(expected)), got \(describe(h.model.alert))")
    h.model.alert = nil
    #expect(h.model.alert == nil, "clause 8.3: expected the alert dismissed by setting nil, got \(describe(h.model.alert))")
}

// clear-clause: viewer-window#8.4
@Test("viewer-window#8.4: the Markdown Studio editor is available exactly when macOS knows its bundle identifier")
func editorAvailability() {
    let expected = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.example.MarkdownStudio") != nil
    let actual = ViewerWindowUnit.makeMarkdownStudioEditor().isAvailable
    #expect(actual == expected, "clause 8.4: expected isAvailable \(expected) (macOS \(expected ? "knows" : "doesn't know") com.example.MarkdownStudio), got \(actual)")
}

// clear-clause: viewer-window#8.4
@Test("viewer-window#8.4: availability is checked when the model is made and each time a file is shown")
func availabilityCheckedWhenFileShown() async {
    let h = WatchHarness(markdownStudioInstalled: false)
    #expect(h.model.editButton == .hidden, "clause 8.4: not installed when the model is made: expected .hidden, got \(h.model.editButton)")
    h.editor.isAvailable = true
    #expect(h.model.editButton == .hidden, "clause 8.4: installed since, no file shown yet: expected .hidden, got \(h.model.editButton)")
    await h.openFolder(url("/tmp/P"), files: ["README.md"])
    #expect(h.model.detail == h.document("text of /tmp/P/README.md", "README.md"), "clause 8.4: instrument fault: expected README.md shown, got \(describe(h.model.detail))")
    #expect(h.model.editButton == .enabled, "clause 8.4: a file shown after it was installed: expected .enabled, got \(h.model.editButton)")
}
