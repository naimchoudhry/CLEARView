import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import EvidenceContract

// Requirement 15, clause 15.18: the texts of the Can't Read message for the reader's errors, whichever way the Viewer
// meets them: showing a test (15.6), a report from the watcher (15.16) and making the tab again (15.17).

private let testPath = EvidenceSample.testFile
private let notAProject = "The folder no longer holds clear/rules.md."
private let notEvidence = "It isn't in a units/<unit>/tests/audit folder."

private func cantRead(_ text: String) -> ViewerDetail {
    .message(ViewerMessage(title: "Can't Read “ATests.swift”", text: text, offersOpenButton: false))
}

@MainActor
private func shownTest(_ error: EvidenceError) async -> FullHarness {
    let evidence = EvidenceSample.reader()
    evidence.setFile(testPath, .failure(error))
    let h = await FullHarness.evidenceProject(evidence: evidence)
    await h.model.showEvidence(.test(EvidenceSample.t1)).value
    return h
}

// clear-clause: viewer-window#15.18
@Test("viewer-window#15.18: example: not a CLEAR project says the folder no longer holds clear/rules.md, and not an evidence file says it isn't in a units/<unit>/tests/audit folder")
func errorTextsExample() async {
    let a = await shownTest(.notACLEARProject)
    #expect(a.model.detail == cantRead(notAProject), "clause 15.18: .notACLEARProject: expected the message Can't Read “ATests.swift” with the text \(notAProject.debugDescription), got \(describe(a.model.detail))")
    let b = await shownTest(.notAnEvidenceFile)
    #expect(b.model.detail == cantRead(notEvidence), "clause 15.18: .notAnEvidenceFile: expected the message Can't Read “ATests.swift” with the text \(notEvidence.debugDescription), got \(describe(b.model.detail))")
}

// clear-clause: viewer-window#15.18
@Test("viewer-window#15.18: the same texts show when a new tab, a moved tab or the watcher meets the error")
func errorTextsOtherWays() async {
    for (error, text) in [(EvidenceError.notACLEARProject, notAProject), (.notAnEvidenceFile, notEvidence), (.unreadable("Gone"), "Gone")] {
        // New Tab (15.17).
        let evidence = EvidenceSample.reader()
        let h = await FullHarness.evidenceProject(evidence: evidence)
        await h.model.showEvidence(.test(EvidenceSample.t1)).value
        evidence.setFile(testPath, .failure(error))
        await h.model.newTab().value
        #expect(h.model.detail == cantRead(text), "clause 15.18: New Tab, \(error): expected the text \(text.debugDescription), got \(describe(h.model.detail))")

        // Move Tab to New Window (15.17).
        let source = EvidenceSample.reader()
        let from = await FullHarness.evidenceProject(evidence: source)
        await from.model.openEvidenceInNewTab(.test(EvidenceSample.t1)).value
        if let moved = from.model.movedTab(from.tabID(1)) {
            source.setFile(testPath, .failure(error))
            let second = FullHarness(evidence: source)
            second.stage(folder: url("/tmp/P"), files: EvidenceSample.files)
            await second.model.open(moved).value
            #expect(second.model.detail == cantRead(text), "clause 15.18: a moved tab, \(error): expected the text \(text.debugDescription), got \(describe(second.model.detail))")
        } else {
            Issue.record("instrument fault: expected a moved tab for the second of two tabs")
        }

        // A report from the watcher (15.16).
        let watched = EvidenceSample.reader()
        let w = await FullHarness.evidenceProject(evidence: watched)
        await w.model.showEvidence(.test(EvidenceSample.t1)).value
        guard await w.waitWatched([w.fileURL(testPath).path], clause: "15.18") else { continue }
        watched.setFile(testPath, .failure(error))
        w.watcher.report(w.fileURL(testPath))
        let expected = cantRead(text)
        _ = await waitUntil(clause: "15.18", "detail became the message with the text \(text.debugDescription); it is \(describe(w.model.detail))") { w.model.detail == expected }
        #expect(w.model.detail == expected, "clause 15.18: a watcher's report, \(error): expected the text \(text.debugDescription), got \(describe(w.model.detail))")
    }
}

// clear-clause: viewer-window#15.18
@Test("viewer-window#15.18: property: an unreadable file's message text is the reason the reader gives, whatever it holds")
func errorTextReasonProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 1518)
    let pieces = ["a", "Z", " ", "é", "日本", "“", "'", "%", "/", "clear/rules.md", "units/<unit>/tests/audit", ".", "🙂"]
    for round in 0..<100 {
        let reason = (0..<Int.random(in: 0...10, using: &rng)).map { _ in pieces.randomElement(using: &rng)! }.joined()
        let h = await shownTest(.unreadable(reason))
        #expect(h.model.detail == cantRead(reason), "clause 15.18: round \(round), reason \(reason.debugDescription): expected the message text to be the reason, got \(describe(h.model.detail)) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#15.18, viewer-window#15.17
@Test("viewer-window#15.18: a moved evidence tab opened in a folder whose tree doesn't list clear/rules.md says the folder no longer holds it, keeping the file's path")
func movedTabInFolderWithoutRules() async {
    let evidence = EvidenceSample.reader()
    let from = await FullHarness.evidenceProject(evidence: evidence)
    await from.model.openEvidenceInNewTab(.test(EvidenceSample.t1)).value
    guard let moved = from.model.movedTab(from.tabID(1)) else {
        Issue.record("instrument fault: expected a moved tab for the second of two tabs")
        return
    }
    // The reader still gives the file, so only the model's own check that the folder is a CLEAR project can say no.
    let files = EvidenceSample.files.filter { $0 != "clear/rules.md" }
    #expect(!files.contains("clear/rules.md"), "instrument fault: expected the staged tree not to list clear/rules.md")
    let second = FullHarness(evidence: evidence)
    second.stage(folder: url("/tmp/P"), files: files)
    await second.model.open(moved).value
    #expect(second.tabsText == "[\(testPath)*]", "clause 15.17: expected the new model's tabs [\(testPath)*], keeping the file's path, got \(second.tabsText)")
    #expect(second.model.detail == cantRead(notAProject), "clause 15.18: expected the message Can't Read “ATests.swift” with the text \(notAProject.debugDescription), got \(describe(second.model.detail))")
    #expect(second.model.detail != second.document("README.md"), "clause 15.17: must not show what opening the folder shows (README.md), got \(describe(second.model.detail))")
}
