import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract
import MarkdownViewContract

// Requirement 15, CV-11's backward check: a listed Markdown file under tests/audit (15.13), a New Tab on an evidence
// file that can't be read (15.17), a test whose file can't be read (15.6) and Xcode failing to open a file (15.9).

private let testPath = EvidenceSample.testFile
private let notes = "units/u/tests/audit/fixtures/notes.md"
private let more = "units/u/tests/audit/fixtures/more.md"
private let solo = "units/u/tests/audit/a/solo.md"
private let direct = "units/u/tests/audit/direct.md"
private let notEvidence = ["units/u/tests/unit/Other.md", "units/u/tests/auditor/Other.md", "units/u/src/Other.md"]

/// The Files list's files for the 15.13 tests: README.md first, markdown files in and next to `tests/audit`, and with
/// `clear/rules.md` when `clear` is true.
private func files(clear: Bool) -> [String] {
    ["README.md"] + (clear ? ["clear/rules.md"] : []) + [notes, more, solo, direct] + notEvidence
}

private func paths(_ editor: FakeEditor) -> [[String]] { editor.requests.map { $0.map(\.path) } }

private func cantRead(_ name: String, _ text: String) -> ViewerMessage {
    ViewerMessage(title: "Can't Read “\(name)”", text: text, offersOpenButton: false)
}

// MARK: 15.13

// clear-clause: viewer-window#15.13
@Test("viewer-window#15.13: example: a listed Markdown file under tests/audit in a CLEAR project has no Edit in Markdown Studio button, item or Edit All Files")
func zoneMarkdownInCLEARProject() async {
    let h = await FullHarness.evidenceProject(files: files(clear: true))
    // The instrument: a listed file outside the evidence is offered, and the tree really lists the evidence ones.
    #expect(h.model.editMenuItem(for: "README.md") == .editFile, "clause 15.13: instrument fault: expected README.md's item .editFile, got \(h.model.editMenuItem(for: "README.md"))")
    #expect(h.model.editButton == .enabled, "clause 15.13: instrument fault: expected README.md shown with the button .enabled, got \(h.model.editButton)")
    for path in [notes, more, solo, direct] {
        #expect(TreeOracle.allFiles(h.tree?.items ?? []).contains { $0.relativePath == path }, "clause 15.13: instrument fault: expected the tree to list \(path)")
    }

    for path in [notes, more, solo, direct] {
        await h.model.select(path).value
        #expect(h.model.selection == path, "clause 15.13: instrument fault: expected \(path) selected, got \(describe(h.model.selection))")
        #expect(h.model.editButton == .hidden, "clause 15.13: \(path) listed and shown in a CLEAR project: expected the Edit in Markdown Studio button .hidden, got \(h.model.editButton)")
        #expect(h.model.editMenuItem(for: path) == .hidden, "clause 15.13: \(path): expected no Edit in Markdown Studio item, got \(h.model.editMenuItem(for: path))")
        await h.model.editInMarkdownStudio().value
        await h.model.editInMarkdownStudio(path).value
    }
    for folder in ["units/u/tests/audit/fixtures", "units/u/tests/audit/a", "units/u/tests/audit"] {
        #expect(h.model.editMenuItem(for: folder) == .hidden, "clause 15.13: \(folder) holds only evidence files: expected no Edit All Files item, got \(h.model.editMenuItem(for: folder))")
        await h.model.editInMarkdownStudio(folder).value
    }
    #expect(h.editor.requests.isEmpty, "clause 15.13: expected Markdown Studio asked for nothing for evidence files, got \(paths(h.editor))")

    // What isn't under tests/audit is still offered.
    #expect(h.model.editMenuItem(for: "README.md") == .editFile, "clause 15.13: README.md: expected .editFile, got \(h.model.editMenuItem(for: "README.md"))")
    for path in notEvidence {
        #expect(h.model.editMenuItem(for: path) == .editFile, "clause 15.13: \(path) isn't under tests/audit: expected .editFile, got \(h.model.editMenuItem(for: path))")
    }
    for folder in ["units/u/tests/unit", "units/u/tests/auditor"] {
        #expect(h.model.editMenuItem(for: folder) == .editAllFiles, "clause 15.13: \(folder) isn't under tests/audit: expected .editAllFiles, got \(h.model.editMenuItem(for: folder))")
    }
    await h.model.select("README.md").value
    #expect(h.model.editButton == .enabled, "clause 15.13: README.md shown after an evidence file: expected the button .enabled, got \(h.model.editButton)")
    await h.model.select("units/u/tests/unit/Other.md").value
    #expect(h.model.editButton == .enabled, "clause 15.13: a listed file next to tests/audit shown: expected the button .enabled, got \(h.model.editButton)")
}

// clear-clause: viewer-window#15.13
@Test("viewer-window#15.13: example: the same file in a tree that doesn't list clear/rules.md is offered Edit in Markdown Studio")
func zoneMarkdownOutsideCLEARProject() async {
    let h = await FullHarness.evidenceProject(files: files(clear: false))
    await h.model.select(notes).value
    #expect(h.model.selection == notes, "clause 15.13: instrument fault: expected \(notes) selected, got \(describe(h.model.selection))")
    #expect(h.model.editButton == .enabled, "clause 15.13: \(notes) shown, no clear/rules.md: expected the button .enabled, got \(h.model.editButton)")
    #expect(h.model.editMenuItem(for: notes) == .editFile, "clause 15.13: \(notes), no clear/rules.md: expected .editFile, got \(h.model.editMenuItem(for: notes))")
    #expect(h.model.editMenuItem(for: "units/u/tests/audit/fixtures") == .editAllFiles, "clause 15.13: the folder of two such files, no clear/rules.md: expected .editAllFiles, got \(h.model.editMenuItem(for: "units/u/tests/audit/fixtures"))")
    await h.model.editInMarkdownStudio().value
    #expect(paths(h.editor) == [["/tmp/P/\(notes)"]], "clause 15.13: expected the button to ask Markdown Studio for \(notes) outside a CLEAR project, got \(paths(h.editor))")
}

// MARK: 15.17

// clear-clause: viewer-window#15.17
@Test("viewer-window#15.17: a new tab on an evidence file's page whose file can no longer be read shows the Can't Read message, naming the file, and keeps the file's path")
func evNewTabUnreadable() async {
    let h = await FullHarness.evidenceProject()
    await h.model.showEvidence(.test(EvidenceSample.t1)).value
    #expect(h.model.detail == .evidenceFile(EvidenceSample.file()), "clause 15.17: instrument fault: expected the page shown first, got \(describe(h.model.detail))")
    let reads = h.evidence.fileReadings(testPath)
    h.evidence.setFile(testPath, .failure(.unreadable("Permission denied")))
    await h.model.newTab().value
    #expect(h.tabsText == "[\(testPath), \(testPath)*]", "clause 15.17: expected the tabs [\(testPath), \(testPath)*], the new tab keeping the file's path, got \(h.tabsText)")
    #expect(h.evidence.fileReadings(testPath) == reads + 1, "clause 15.17: expected the reader asked for \(testPath) again (\(reads + 1) readings), got \(h.evidence.fileReadings(testPath))")
    #expect(h.model.detail == .message(cantRead("ATests.swift", "Permission denied")), "clause 15.17: expected the new tab to show the Can't Read message with the reason, got \(describe(h.model.detail))")
}

// MARK: 15.6

// clear-clause: viewer-window#15.6
@Test("viewer-window#15.6: example: a test whose file can't be read shows Can't Read naming the file, with the reader's reason, in the current tab or a new one")
func evShowTestUnreadable() async {
    let evidence = EvidenceSample.reader()
    evidence.setFile(testPath, .failure(.unreadable("Permission denied")))
    let h = await FullHarness.evidenceProject(evidence: evidence)
    await h.chooseEvidence(clause: "15.6")
    let expected = ViewerDetail.message(cantRead("ATests.swift", "Permission denied"))
    await h.model.showEvidence(.test(EvidenceSample.t1)).value
    #expect(h.model.detail == expected, "clause 15.6: expected the message titled Can't Read “ATests.swift” with the text Permission denied, got \(describe(h.model.detail))")
    #expect(h.model.sidebarMode == .evidence, "clause 15.6: expected the sidebar left as it is (Evidence), got \(h.model.sidebarMode)")

    evidence.setFile(testPath, .failure(.unreadable("Disk is gone")))
    await h.model.openEvidenceInNewTab(.test(EvidenceSample.t2)).value
    #expect(h.model.detail == .message(cantRead("ATests.swift", "Disk is gone")), "clause 15.6: expected a new tab to show the message with its own reason Disk is gone, got \(describe(h.model.detail))")

    evidence.setFile(testPath, .success(EvidenceSample.file()))
    await h.model.showEvidence(.test(EvidenceSample.t1)).value
    #expect(h.model.detail == .evidenceFile(EvidenceSample.file()), "clause 15.6: expected the page once the file reads again, got \(describe(h.model.detail))")
}

// MARK: 15.9

// clear-clause: viewer-window#15.9
@Test("viewer-window#15.9: example: when Xcode can't open the file an alert names the file and gives the editor's reason, with no Open button")
func evXcodeFailureAlert() async {
    let h = await FullHarness.evidenceProject()
    await h.model.showEvidence(.test(EvidenceSample.t1)).value
    #expect(h.model.alert == nil, "clause 15.9: instrument fault: expected no alert before pressing the button, got \(describe(h.model.alert))")
    h.xcode.failEdits(with: "The application can't be opened.")
    await h.model.openInXcode().value
    let expected = ViewerMessage(title: "Can't Open “ATests.swift” in Xcode", text: "The application can't be opened.", offersOpenButton: false)
    #expect(paths(h.xcode) == [["/tmp/P/\(testPath)"]], "clause 15.9: expected Xcode asked once for the shown file, got \(paths(h.xcode))")
    #expect(h.model.alert == expected, "clause 15.9: expected the alert \(expected), got \(describe(h.model.alert))")
    h.model.alert = nil
    #expect(h.model.alert == nil, "clause 15.9: expected setting alert to nil to dismiss it, got \(describe(h.model.alert))")

    // It names the file shown.
    await h.model.openLinkedFile(EvidenceSample.oracleFile).value
    h.xcode.failEdits(with: "Xcode is busy.")
    await h.model.openInXcode().value
    let other = ViewerMessage(title: "Can't Open “AOracle.swift” in Xcode", text: "Xcode is busy.", offersOpenButton: false)
    #expect(h.model.alert == other, "clause 15.9: expected the alert \(other) for the oracle's page, got \(describe(h.model.alert))")
    #expect(h.editor.requests.isEmpty, "clause 15.9: expected Markdown Studio never asked, got \(paths(h.editor))")
}
