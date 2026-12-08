import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract
import MarkdownViewContract

// Requirements 8, 11 and 15: the toolbar's Open in Xcode button in Edit in Markdown Studio's place (8.8, 15.9), and that
// the window changes no evidence file and hands it to no app but Xcode (15.13). The Markdown Studio editor is
// `FullHarness.editor`, Xcode is `FullHarness.xcode`, both `FakeEditor`s.

private let testPath = EvidenceSample.testFile
private let oraclePath = EvidenceSample.oracleFile

@MainActor
private func clearProject(markdownStudio: Bool = true, xcode: Bool = true) async -> FullHarness {
    await FullHarness.evidenceProject(markdownStudioInstalled: markdownStudio, xcodeInstalled: xcode)
}

private func paths(_ editor: FakeEditor) -> [[String]] { editor.requests.map { $0.map(\.path) } }

// MARK: 8.8

// clear-clause: viewer-window#8.8
@Test("viewer-window#8.8: while a test's file page is shown the Edit in Markdown Studio button is hidden, and a listed file shown after it enables it again")
func evEditButtonHiddenOnEvidence() async {
    let h = await clearProject()
    #expect(h.model.editButton == .enabled, "clause 8.8: instrument fault: expected README.md shown with the button .enabled, got \(h.model.editButton)")
    await h.model.showEvidence(.test(EvidenceSample.t1)).value
    #expect(h.model.editButton == .hidden, "clause 8.8: a test's file shown: expected .hidden, got \(h.model.editButton)")
    await h.model.select("README.md").value
    #expect(h.model.editButton == .enabled, "clause 8.8: README.md selected: expected .enabled, got \(h.model.editButton)")
    await h.model.openEvidenceInNewTab(.test(EvidenceSample.t2)).value
    #expect(h.model.editButton == .hidden, "clause 8.8: a test's file shown in a new tab: expected .hidden, got \(h.model.editButton)")
    await h.model.selectTab(h.tabID(0)).value
    #expect(h.model.editButton == .enabled, "clause 8.8: back on the tab showing README.md: expected .enabled, got \(h.model.editButton)")
    await h.model.selectTab(h.tabID(1)).value
    #expect(h.model.editButton == .hidden, "clause 8.8: back on the evidence tab: expected .hidden, got \(h.model.editButton)")
}

// clear-clause: viewer-window#8.8
@Test("viewer-window#8.8: must not show the button while an evidence file's page is shown, and pressing it then asks no editor for anything")
func evEditMustNotOnEvidence() async {
    for installed in [true, false] {
        let h = await clearProject(markdownStudio: installed)
        await h.model.showEvidence(.test(EvidenceSample.t1)).value
        #expect(h.model.editButton == .hidden, "clause 8.8: Markdown Studio installed \(installed), a test's file shown: expected .hidden, got \(h.model.editButton)")
        await h.model.editInMarkdownStudio().value
        #expect(h.editor.requests.isEmpty, "clause 8.8: pressing the button with an evidence file's page shown: expected Markdown Studio not asked, got \(paths(h.editor))")
        #expect(h.xcode.requests.isEmpty, "clause 8.8: pressing Edit in Markdown Studio's button must not ask Xcode, got \(paths(h.xcode))")
    }
}

// MARK: 15.9

// clear-clause: viewer-window#15.9
@Test("viewer-window#15.9: with Xcode installed and an evidence file's page shown the button is enabled, and pressing it asks Xcode once to open that file")
func evXcodeEnabledAndOpens() async {
    let h = await clearProject()
    await h.model.showEvidence(.test(EvidenceSample.t1)).value
    #expect(h.model.xcodeButton == .enabled, "clause 15.9: Xcode installed, \(testPath) shown: expected .enabled, got \(h.model.xcodeButton)")
    await h.model.openInXcode().value
    let expected = "/tmp/P/\(testPath)"
    #expect(h.xcode.requests.count == 1, "clause 15.9: expected Xcode asked once, got \(h.xcode.requests.count) time(s): \(paths(h.xcode))")
    #expect(h.xcode.requests.first?.allSatisfy(\.isFileURL) == true && paths(h.xcode) == [[expected]], "clause 15.9: expected one request holding file://\(expected), got \(paths(h.xcode))")
    #expect(h.editor.requests.isEmpty, "clause 15.9: expected Markdown Studio not asked, got \(paths(h.editor))")
}

// clear-clause: viewer-window#15.9
@Test("viewer-window#15.9: with Xcode not installed the button is disabled and pressing it asks nothing; with a listed file shown it is hidden")
func evXcodeNotInstalledAndHidden() async {
    let h = await clearProject(xcode: false)
    await h.model.showEvidence(.test(EvidenceSample.t1)).value
    #expect(h.model.xcodeButton == .disabled, "clause 15.9: Xcode not installed, \(testPath) shown: expected .disabled, got \(h.model.xcodeButton)")
    await h.model.openInXcode().value
    #expect(h.xcode.requests.isEmpty, "clause 15.9: Xcode not installed: expected Xcode not asked, got \(paths(h.xcode))")
    await h.model.select("README.md").value
    #expect(h.model.xcodeButton == .hidden, "clause 15.9: README.md shown, Xcode not installed: expected .hidden, got \(h.model.xcodeButton)")

    let installed = await clearProject()
    #expect(installed.model.xcodeButton == .hidden, "clause 15.9: README.md shown, Xcode installed: expected .hidden, got \(installed.model.xcodeButton)")
}

// clear-clause: viewer-window#15.9
@Test("viewer-window#15.9: must not show the button, or ask Xcode, while a listed file or folder, a message or nothing is shown")
func evXcodeMustNotElsewhere() async {
    let h = await clearProject()
    func check(_ what: String) async {
        #expect(h.model.xcodeButton == .hidden, "clause 15.9: \(what): expected .hidden, got \(h.model.xcodeButton)")
        await h.model.openInXcode().value
        #expect(h.xcode.requests.isEmpty, "clause 15.9: \(what): expected Xcode not asked, got \(paths(h.xcode))")
    }
    await check("a listed file shown")
    await h.model.select("specs").value
    await check("a folder's page shown")
    await h.model.select(nil).value
    await check("no file selected")
    await h.model.showEvidence(.spec("a")).value
    await check("a spec's requirements.md shown")
    await h.model.showEvidence(.clause(spec: "a", id: "1.1")).value
    await check("a clause's requirements.md shown")
    h.reader.gate.set(h.fileURL("README.md"), .failure(.notFound))
    await h.model.select("README.md").value
    await check("the Can't Read message shown")

    let empty = FullHarness(evidence: EvidenceSample.reader())
    #expect(empty.model.xcodeButton == .hidden, "clause 15.9: a new model: expected .hidden, got \(empty.model.xcodeButton)")
    await empty.model.openInXcode().value
    #expect(empty.xcode.requests.isEmpty, "clause 15.9: a new model: expected Xcode not asked, got \(paths(empty.xcode))")
    let slow = url("/tmp/Slow")
    empty.stage(folder: slow, files: EvidenceSample.files)
    empty.scanner.gate.hold(slow)
    let opening = empty.model.open([slow])
    await empty.waitScanned(slow, clause: "15.9")
    #expect(empty.model.xcodeButton == .hidden, "clause 15.9: while loading: expected .hidden, got \(empty.model.xcodeButton)")
    await empty.model.openInXcode().value
    empty.scanner.gate.release(slow)
    await opening.value
    #expect(empty.xcode.requests.isEmpty, "clause 15.9: while loading: expected Xcode not asked, got \(paths(empty.xcode))")
    let gone = url("/tmp/Gone")
    empty.scanner.gate.set(gone, .failure(.notFound))
    await empty.model.open([gone]).value
    #expect(empty.model.xcodeButton == .hidden, "clause 15.9: after a failed open: expected .hidden, got \(empty.model.xcodeButton)")
    await empty.model.openInXcode().value
    #expect(empty.xcode.requests.isEmpty, "clause 15.9: after a failed open: expected Xcode not asked, got \(paths(empty.xcode))")
}

// clear-clause: viewer-window#15.9
@Test("viewer-window#15.9: Xcode is asked for the file shown now, not for one shown before")
func evXcodeAsksForShownFile() async {
    let h = await clearProject()
    await h.model.showEvidence(.test(EvidenceSample.t1)).value
    await h.model.openLinkedFile(oraclePath).value
    await h.model.openInXcode().value
    #expect(paths(h.xcode) == [["/tmp/P/\(oraclePath)"]], "clause 15.9: the oracle's page shown after the test's: expected one request [/tmp/P/\(oraclePath)], got \(paths(h.xcode))")
    await h.model.showEvidence(.test(EvidenceSample.t3)).value
    await h.model.openInXcode().value
    #expect(paths(h.xcode) == [["/tmp/P/\(oraclePath)"], ["/tmp/P/\(EvidenceSample.otherTestFile)"]], "clause 15.9: another test's file shown: expected a second request for \(EvidenceSample.otherTestFile), got \(paths(h.xcode))")
}

private enum Step: CustomStringConvertible {
    case select(String?), showTest, showClause, showSpec, newTab, link(String), pressXcode, pressEdit, nextTab
    var description: String {
        switch self {
        case .select(let f): "select(\(f ?? "nil"))"
        case .showTest: "showEvidence(test)"
        case .showClause: "showEvidence(clause)"
        case .showSpec: "showEvidence(spec)"
        case .newTab: "newTab()"
        case .link(let f): "openLinkedFile(\(f))"
        case .pressXcode: "openInXcode()"
        case .pressEdit: "editInMarkdownStudio()"
        case .nextTab: "showNextTab()"
        }
    }
}

// clear-clause: viewer-window#15.9, viewer-window#8.8, viewer-window#15.13
@Test("viewer-window#15.9: property: after any run of actions the buttons follow what is shown, and only the shown evidence file is ever handed to Xcode")
func evXcodeProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 159)
    let tests = [EvidenceSample.t1, EvidenceSample.t2, EvidenceSample.t3]
    for round in 0..<100 {
        let h = await clearProject()
        var trace: [String] = []
        for step in 0..<8 {
            let choice: Step = [Step.select("README.md"), .select("specs"), .select(nil), .select("specs/a/requirements.md"), .showTest, .showClause, .showSpec,
                                .newTab, .link(oraclePath), .link("README.md"), .pressXcode, .pressEdit, .nextTab].randomElement(using: &rng)!
            trace.append(choice.description)
            let xcodeBefore = h.xcode.requests.count, editBefore = h.editor.requests.count
            switch choice {
            case .select(let f): await h.model.select(f).value
            case .showTest: await h.model.showEvidence(.test(tests.randomElement(using: &rng)!)).value
            case .showClause: await h.model.showEvidence(.clause(spec: "a", id: "1.1")).value
            case .showSpec: await h.model.showEvidence(.spec(["a", "b"].randomElement(using: &rng)!)).value
            case .newTab: await h.model.newTab().value
            case .link(let f): await h.model.openLinkedFile(f).value
            case .pressXcode: await h.model.openInXcode().value
            case .pressEdit: await h.model.editInMarkdownStudio().value
            case .nextTab: await h.model.showNextTab().value
            }
            let note = "round \(round) step \(step) after \(trace.joined(separator: ", ")) \(seedNote(rng))"
            let evidenceShown = h.shownEvidencePath
            #expect(h.model.xcodeButton == (evidenceShown != nil ? .enabled : .hidden), "clause 15.9: \(note): shown \(describe(evidenceShown)): expected xcodeButton \(evidenceShown != nil ? ".enabled" : ".hidden"), got \(h.model.xcodeButton)")
            if evidenceShown != nil {
                #expect(h.model.editButton == .hidden, "clause 8.8: \(note): an evidence file's page shown: expected editButton .hidden, got \(h.model.editButton)")
            }
            if case .pressXcode = choice {
                let expected = evidenceShown.map { [["/tmp/P/\($0)"]] } ?? []
                let got = Array(paths(h.xcode).dropFirst(xcodeBefore))
                #expect(got == expected, "clause 15.9: \(note): expected Xcode asked \(expected), got \(got)")
            } else {
                #expect(h.xcode.requests.count == xcodeBefore, "clause 15.9: \(note): expected Xcode not asked by anything but its button, got \(paths(h.xcode))")
            }
            if case .pressEdit = choice, evidenceShown != nil {
                #expect(h.editor.requests.count == editBefore, "clause 15.13: \(note): expected Markdown Studio not asked for an evidence file, got \(paths(h.editor))")
            }
        }
    }
}

// clear-clause: viewer-window#15.9
// clear-needs: app
@Test("viewer-window#15.9: in the running app, with a test's file shown, the toolbar's last button reads Open in Xcode and pressing it opens the file in Xcode",
      .disabled("NOT RUN: needs app: with Xcode installed and a test's file shown from the Evidence list, the toolbar's last button, after Find, reads \"Open in Xcode\" with a hammer symbol, and pressing it opens the file in Xcode; with README.md shown the button is gone and Edit in Markdown Studio is in its place"))
func evXcodeInRunningApp() {}

// MARK: 15.12

// clear-clause: viewer-window#15.12
// clear-needs: app
@Test("viewer-window#15.12: in the running app a click in the Evidence list gives it keyboard focus, and the arrow keys move through it as through the Files list",
      .disabled("NOT RUN: needs app (contract gap: the model has no selected Evidence row or key handling, which are the view's): after a click in the page and then on a spec in the Evidence list, Right opens it, Down selects its first clause and shows its requirements.md at that clause, and Left selects the spec again; Up and Down also move over open clauses' tests and show each as a click does; Left on a closed row that another holds selects that row; Right on an open row changes nothing"))
func evListKeys() {}

// clear-clause: viewer-window#15.12
// clear-needs: app
@Test("viewer-window#15.12: must not take keyboard focus without a click in the list",
      .disabled("NOT RUN: needs app (contract gap: keyboard focus of the Evidence list is the view's): with the cursor in the page or in the search field, choose Evidence, change the index (come back to the window, 15.11) and show rows by other means: the list doesn't take keyboard focus until it is clicked"))
func evListFocusMustNot() {}

// MARK: 15.13

// clear-clause: viewer-window#15.13
@Test("viewer-window#15.13: the window offers no command that edits an evidence file or hands it to Markdown Studio or Finder")
func evChangesNoEvidenceFile() async {
    let h = await clearProject()
    await h.model.showEvidence(.test(EvidenceSample.t1)).value
    for path in [testPath, oraclePath, EvidenceSample.otherTestFile, "units/u/tests/audit/a", "units/u/tests/audit"] {
        #expect(h.model.editMenuItem(for: path) == .hidden, "clause 15.13: \(path): expected no Markdown Studio item, got \(h.model.editMenuItem(for: path))")
        await h.model.editInMarkdownStudio(path).value
        h.model.showInFinder(path)
    }
    await h.model.editInMarkdownStudio().value
    #expect(h.editor.requests.isEmpty, "clause 15.13: expected Markdown Studio asked for nothing, got \(paths(h.editor))")
    #expect(h.xcode.requests.isEmpty, "clause 15.13: expected Xcode asked for nothing until Open in Xcode is pressed, got \(paths(h.xcode))")
    #expect(h.revealer.revealed.isEmpty, "clause 15.13: expected Finder asked for nothing, got \(h.revealer.revealed.map(\.path))")
    #expect(h.model.alert == nil, "clause 15.13: expected no alert, got \(describe(h.model.alert))")
}

// clear-clause: viewer-window#15.13
@Test("viewer-window#15.13: must not hand an evidence file to any app but Xcode, through any row, tab or link of the Evidence list")
func evMustNotHandOver() async {
    let h = await clearProject()
    await h.chooseEvidence(clause: "15.13")
    let rows: [ViewerEvidenceRow] = [.spec("a"), .spec("b"), .clause(spec: "a", id: "1.1"), .clause(spec: "b", id: "2.1"),
                                     .test(EvidenceSample.t1), .test(EvidenceSample.t2), .test(EvidenceSample.t3)]
    for row in rows {
        await h.model.showEvidence(row).value
        await h.model.openEvidenceInNewTab(row).value
        await h.model.openEvidenceInNewTabFromDoubleClick(row).value
    }
    await h.model.openLinkedFile(oraclePath).value
    #expect(h.editor.requests.isEmpty, "clause 15.13: expected Markdown Studio asked for nothing, got \(paths(h.editor))")
    #expect(h.xcode.requests.isEmpty, "clause 15.13: expected Xcode asked for nothing without its button, got \(paths(h.xcode))")
    #expect(h.revealer.revealed.isEmpty, "clause 15.13: expected Finder asked for nothing, got \(h.revealer.revealed.map(\.path))")
    #expect(h.model.alert == nil, "clause 15.13: expected no alert, got \(describe(h.model.alert))")
}

// clear-clause: viewer-window#15.13
// clear-needs: app
@Test("viewer-window#15.13: in the running app the Evidence list's rows have no shortcut menu, and a test's file shows Open in Xcode and no Edit in Markdown Studio",
      .disabled("NOT RUN: needs app: Control-click a spec, a clause and a test in the Evidence list: no menu shows; with a test's file shown the toolbar offers Open in Xcode and no Edit in Markdown Studio; no command or key edits, renames, moves or deletes the file"))
func evNoMenuInRunningApp() {}
