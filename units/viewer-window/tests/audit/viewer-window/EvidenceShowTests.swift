import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract
import MarkdownViewContract

// Requirements 10 and 15: showing the Evidence list's rows in tabs (10.15, 15.6, 15.7), following a link on an evidence
// file's page (15.10) and making such a tab again (15.17). The tab bar's "[a, b*]" is `FullHarness.tabsText`.

private let testPath = EvidenceSample.testFile
private let oraclePath = EvidenceSample.oracleFile
private let reqA = "specs/a/requirements.md"
private let root = url("/tmp/P")

/// What the window shows of its tabs, for "nothing changes".
private struct Shown: Equatable {
    let tabs: [ViewerTab]
    let current: Int?
    let detail: ViewerDetail
    let selection: String?
    let subtitle: String
    let findBar: ViewerFindBar
    let folders: Set<String>
    let mode: ViewerSidebarMode
}

@MainActor
private func shown(_ h: FullHarness) -> Shown {
    Shown(tabs: h.model.tabs, current: h.model.currentTabID, detail: h.model.detail, selection: h.model.selection,
          subtitle: h.model.windowSubtitle, findBar: h.model.findBar, folders: h.model.expandedFolders, mode: h.model.sidebarMode)
}

/// A CLEAR project open with the Evidence section chosen and its index read, the tabs [README.md*].
@MainActor
private func evidenceOpen() async -> FullHarness {
    let h = await FullHarness.evidenceProject()
    await h.chooseEvidence(clause: "15.6")
    #expect(h.tabsText == "[README.md*]", "instrument fault: expected the tabs [README.md*], got \(h.tabsText)")
    return h
}

// MARK: 10.15

// clear-clause: viewer-window#10.15
@Test("viewer-window#10.15: a tab can show an evidence file's page, and the window then has that one tab")
func evTabShowsEvidenceFile() async {
    let h = await evidenceOpen()
    await h.model.showEvidence(.test(EvidenceSample.t1)).value
    #expect(h.tabsText == "[\(testPath)*]", "clause 10.15: expected the tabs [\(testPath)*], got \(h.tabsText)")
    #expect(h.model.detail == .evidenceFile(EvidenceSample.file()), "clause 10.15: expected detail .evidenceFile for \(testPath), got \(describe(h.model.detail))")
    #expect(h.model.tabs.first?.detail == .evidenceFile(EvidenceSample.file()), "clause 10.15: expected the tab's detail to be the evidence file's page, got \(describe(h.model.tabs.first?.detail))")
}

// clear-clause: viewer-window#10.15
@Test("viewer-window#10.15: a window's tabs can show a file, a folder's page, an evidence file's page and nothing at once, and opening another folder replaces them with one")
func evTabsMixed() async {
    let h = await FullHarness.evidenceProject()
    await h.model.select("specs").value
    await h.model.newTab().value
    await h.model.select(nil).value
    await h.model.openEvidenceInNewTab(.test(EvidenceSample.t1)).value
    #expect(h.tabsText == "[specs, -, \(testPath)*]", "clause 10.15: expected one tab each for a folder, nothing and the evidence file, [specs, -, \(testPath)*], got \(h.tabsText)")
    let kinds = h.model.tabs.map { tab -> String in
        switch tab.detail {
        case .folder: "folder"
        case .evidenceFile: "evidence"
        case .message: "message"
        case .document: "document"
        }
    }
    #expect(Set(kinds) == ["folder", "message", "evidence"], "clause 10.15: expected the tabs to show a folder's page, a message and an evidence file's page, got \(kinds)")
    // Opening another folder: no tabs while it loads, then one.
    let q = url("/tmp/Q")
    h.stage(folder: q, files: ["x.md"])
    h.scanner.gate.hold(q)
    let opening = h.model.open([q])
    await h.waitScanned(q, clause: "10.15")
    #expect(h.model.tabs.isEmpty, "clause 10.15: while /tmp/Q loads: expected tabs [], got \(h.tabsText)")
    h.scanner.gate.release(q)
    await opening.value
    #expect(h.tabsText == "[x.md*]", "clause 10.15: opening /tmp/Q: expected the tabs [x.md*], got \(h.tabsText)")
}

// MARK: 15.6

// clear-clause: viewer-window#15.6
@Test("viewer-window#15.6: clicking a test shows its file's page in the current tab with the find bar holding func and its function")
func evShowTest() async {
    let h = await evidenceOpen()
    await h.model.showEvidence(.test(EvidenceSample.t1)).value
    #expect(h.tabsText == "[\(testPath)*]", "clause 15.6: expected the tabs [\(testPath)*], got \(h.tabsText)")
    #expect(h.model.detail == .evidenceFile(EvidenceSample.file()), "clause 15.6: expected detail .evidenceFile with the reader's file, got \(describe(h.model.detail))")
    #expect(h.model.selection == testPath, "clause 15.6: expected selection \(testPath), got \(describe(h.model.selection))")
    #expect(h.model.windowSubtitle == testPath, "clause 15.6: expected windowSubtitle \(testPath), got \(h.model.windowSubtitle)")
    #expect(h.model.findBar.isShown, "clause 15.6: expected the find bar shown")
    #expect(h.model.findBar.search == findSearch("func aOneByHand"), "clause 15.6: expected the search func aOneByHand with the default options, got \(describe(h.model.findBar.search))")
    #expect(h.evidence.fileCalls == [FakeEvidence.FileCall(path: testPath, folder: "/tmp/P")], "clause 15.6: expected the reader asked once for \(testPath) in /tmp/P, got \(h.evidence.fileCalls)")
    #expect(h.model.sidebarMode == .evidence, "clause 15.6: expected the sidebar to stay on Evidence, got \(h.model.sidebarMode)")
}

// clear-clause: viewer-window#15.6
@Test("viewer-window#15.6: the page's match for the test's func line is made current once the page has loaded")
func evShowTestMatchCurrent() async {
    let h = await evidenceOpen()
    await h.model.showEvidence(.test(EvidenceSample.t1)).value
    let page = await h.attachPageToCurrentTab(matches: 1, current: 0)
    #expect(page.findCalls == [findSearch("func aOneByHand")], "clause 15.6: expected the page asked to find func aOneByHand once, got \(describe(page.findCalls))")
    #expect(page.selectCalls.isEmpty, "clause 15.6: the find came to the first match current: expected no selectMatch, got \(page.selectCalls)")
    #expect(h.model.findMatchDescription == "1 of 1", "clause 15.6: expected the find bar to show 1 of 1, got \(h.model.findMatchDescription)")

    let again = await evidenceOpen()
    await again.model.showEvidence(.test(EvidenceSample.t2)).value
    let later = await again.attachPageToCurrentTab(matches: 3, current: 2)
    #expect(later.findCalls == [findSearch("func aTwo")], "clause 15.6: expected the page asked to find func aTwo, got \(describe(later.findCalls))")
    #expect(later.selectCalls == [0], "clause 15.6: the page's selection lies after the first match: expected selectMatch(0), got \(later.selectCalls)")
}

// clear-clause: viewer-window#15.6
@Test("viewer-window#15.6: a test with no function shows its page with the find bar as it was")
func evShowTestNoFunction() async {
    let h = await evidenceOpen()
    #expect(EvidenceSample.t3.function == nil, "instrument fault: expected the sample test to have no function")
    let hiddenBefore = h.model.findBar
    await h.model.showEvidence(.test(EvidenceSample.t3)).value
    #expect(h.shownEvidencePath == EvidenceSample.otherTestFile, "clause 15.6: expected the page of \(EvidenceSample.otherTestFile), got \(describe(h.model.detail))")
    #expect(h.model.findBar == hiddenBefore, "clause 15.6: a hidden bar: expected it as it was \(describe(hiddenBefore)), got \(describe(h.model.findBar))")

    await h.model.hideFindBar().value
    await h.model.showEvidence(.test(EvidenceSample.t1)).value
    await h.model.setFindSearch(findSearch("zzz")).value
    let before = h.model.findBar
    #expect(before.isShown && before.search.query == "zzz", "instrument fault: expected the bar shown with zzz, got \(describe(before))")
    await h.model.showEvidence(.test(EvidenceSample.t3)).value
    #expect(h.model.findBar.isShown && h.model.findBar.search == findSearch("zzz"), "clause 15.6: a shown bar holding zzz: expected it as it was, got \(describe(h.model.findBar))")
}

// clear-clause: viewer-window#15.6
@Test("viewer-window#15.6: command-click on a test shows its page in a new tab after the current one")
func evShowTestNewTab() async {
    let h = await evidenceOpen()
    await h.model.openEvidenceInNewTab(.test(EvidenceSample.t1)).value
    #expect(h.tabsText == "[README.md, \(testPath)*]", "clause 15.6: expected the tabs [README.md, \(testPath)*], got \(h.tabsText)")
    #expect(h.model.tabs.first?.detail == h.document("README.md"), "clause 15.6: expected the first tab still showing README.md, got \(describe(h.model.tabs.first?.detail))")
    #expect(h.model.findBar.isShown && h.model.findBar.search == findSearch("func aOneByHand"), "clause 15.6: expected the new tab's find bar shown with func aOneByHand, got \(describe(h.model.findBar))")
}

// clear-clause: viewer-window#15.6
@Test("viewer-window#15.6: double-clicking a test shows its page in a new tab and the first tab shows again what it showed")
func evShowTestDoubleClick() async {
    let h = await evidenceOpen()
    await h.model.showEvidence(.test(EvidenceSample.t1)).value
    await h.model.openEvidenceInNewTabFromDoubleClick(.test(EvidenceSample.t1)).value
    #expect(h.tabsText == "[README.md, \(testPath)*]", "clause 15.6: expected the tabs [README.md, \(testPath)*], got \(h.tabsText)")
    #expect(h.model.tabs.first?.detail == h.document("README.md"), "clause 15.6: expected the first tab to show README.md again, got \(describe(h.model.tabs.first?.detail))")
    #expect(h.model.detail == .evidenceFile(EvidenceSample.file()), "clause 15.6: expected the current tab to show the evidence file's page, got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#15.6
// clear-needs: app
@Test("viewer-window#15.6: in the running app clicking a test of viewer-window#5.14 shows ListKeyboardTests.swift at the test's func line, 1 of 1",
      .disabled("NOT RUN: needs app: with the CLEARView project open and Evidence shown, click a test of viewer-window#5.14: ListKeyboardTests.swift shows with the test's func line highlighted and in view, and the find bar reads \"1 of 1\""))
func evShowTestInRunningApp() {}

// MARK: 15.7

// clear-clause: viewer-window#15.7
@Test("viewer-window#15.7: clicking a clause shows its spec's requirements.md in the current tab with the find bar holding [id]")
func evShowClause() async {
    let h = await evidenceOpen()
    await h.model.showEvidence(.clause(spec: "a", id: "1.1")).value
    #expect(h.tabsText == "[\(reqA)*]", "clause 15.7: expected the tabs [\(reqA)*], got \(h.tabsText)")
    #expect(h.model.detail == h.document(reqA), "clause 15.7: expected the Markdown document of \(reqA), got \(describe(h.model.detail))")
    #expect(h.model.selection == reqA, "clause 15.7: expected selection \(reqA), got \(describe(h.model.selection))")
    #expect(h.model.findBar.isShown, "clause 15.7: expected the find bar shown")
    #expect(h.model.findBar.search == findSearch("[1.1]"), "clause 15.7: expected the search [1.1] with the default options, got \(describe(h.model.findBar.search))")
    #expect(h.readCount(reqA) == 1, "clause 15.7: expected the reader asked once for \(reqA), got \(h.readCount(reqA))")
    #expect(h.model.sidebarMode == .evidence, "clause 15.7: expected the sidebar to stay on Evidence, got \(h.model.sidebarMode)")
}

// clear-clause: viewer-window#15.7
@Test("viewer-window#15.7: the page's match for [id] is made current once the page has loaded")
func evShowClauseMatchCurrent() async {
    let h = await evidenceOpen()
    await h.model.showEvidence(.clause(spec: "a", id: "1.1")).value
    let page = await h.attachPageToCurrentTab(matches: 2, current: 1)
    #expect(page.findCalls == [findSearch("[1.1]")], "clause 15.7: expected the page asked to find [1.1] once, got \(describe(page.findCalls))")
    #expect(page.selectCalls == [0], "clause 15.7: the find came to the second match: expected selectMatch(0), got \(page.selectCalls)")
}

// clear-clause: viewer-window#15.7
@Test("viewer-window#15.7: clicking a spec shows its requirements.md with the find bar as it was")
func evShowSpec() async {
    let h = await evidenceOpen()
    let before = h.model.findBar
    await h.model.showEvidence(.spec("a")).value
    #expect(h.tabsText == "[\(reqA)*]", "clause 15.7: expected the tabs [\(reqA)*], got \(h.tabsText)")
    #expect(h.model.detail == h.document(reqA), "clause 15.7: expected the Markdown document of \(reqA), got \(describe(h.model.detail))")
    #expect(h.model.findBar == before, "clause 15.7: a hidden bar: expected it as it was \(describe(before)), got \(describe(h.model.findBar))")
    await h.model.showEvidence(.clause(spec: "b", id: "2.1")).value
    await h.model.setFindSearch(findSearch("keep")).value
    await h.model.showEvidence(.spec("a")).value
    #expect(h.model.findBar.isShown && h.model.findBar.search == findSearch("keep"), "clause 15.7: a shown bar holding keep: expected it as it was, got \(describe(h.model.findBar))")
    #expect(h.model.selection == reqA, "clause 15.7: expected selection \(reqA), got \(describe(h.model.selection))")
}

// clear-clause: viewer-window#15.7
@Test("viewer-window#15.7: command-click and double-click on a clause or a spec show requirements.md in a new tab")
func evShowSpecNewTab() async {
    let h = await evidenceOpen()
    await h.model.openEvidenceInNewTab(.clause(spec: "a", id: "1.1")).value
    #expect(h.tabsText == "[README.md, \(reqA)*]", "clause 15.7: command-click on a clause: expected the tabs [README.md, \(reqA)*], got \(h.tabsText)")
    #expect(h.model.findBar.isShown && h.model.findBar.search == findSearch("[1.1]"), "clause 15.7: expected the new tab's find bar shown with [1.1], got \(describe(h.model.findBar))")

    let spec = await evidenceOpen()
    await spec.model.openEvidenceInNewTab(.spec("b")).value
    #expect(spec.tabsText == "[README.md, specs/b/requirements.md*]", "clause 15.7: command-click on a spec: expected the tabs [README.md, specs/b/requirements.md*], got \(spec.tabsText)")

    let double = await evidenceOpen()
    await double.model.showEvidence(.clause(spec: "a", id: "1.1")).value
    await double.model.openEvidenceInNewTabFromDoubleClick(.clause(spec: "a", id: "1.1")).value
    #expect(double.tabsText == "[README.md, \(reqA)*]", "clause 15.7: double-click on a clause: expected the tabs [README.md, \(reqA)*], got \(double.tabsText)")
    #expect(double.model.tabs.first?.detail == double.document("README.md"), "clause 15.7: expected the first tab to show README.md again, got \(describe(double.model.tabs.first?.detail))")
}

// MARK: 15.10

// clear-clause: viewer-window#15.10
@Test("viewer-window#15.10: a link to a file the page uses shows that file's page in the current tab with the find bar hidden")
func evLinkToUsedFile() async {
    let h = await evidenceOpen()
    await h.model.showEvidence(.test(EvidenceSample.t1)).value
    #expect(h.model.findBar.isShown, "instrument fault: expected the find bar shown on the test's page")
    await h.model.openLinkedFile(oraclePath).value
    #expect(h.model.detail == .evidenceFile(EvidenceSample.file(oraclePath, text: "enum AOracle {}\n", uses: [])), "clause 15.10: expected detail .evidenceFile for AOracle.swift, got \(describe(h.model.detail))")
    #expect(h.tabsText == "[\(oraclePath)*]", "clause 15.10: expected the tabs [\(oraclePath)*], got \(h.tabsText)")
    #expect(h.model.selection == oraclePath, "clause 15.10: expected selection \(oraclePath), got \(describe(h.model.selection))")
    #expect(!h.model.findBar.isShown, "clause 15.10: expected the find bar hidden, got \(describe(h.model.findBar))")

    let other = await evidenceOpen()
    await other.model.openEvidenceInNewTab(.test(EvidenceSample.t2)).value
    await other.model.openLinkedFile(oraclePath).value
    #expect(other.tabsText == "[README.md, \(oraclePath)*]", "clause 15.10: expected only the current tab to change, tabs [README.md, \(oraclePath)*], got \(other.tabsText)")
}

// clear-clause: viewer-window#15.10
@Test("viewer-window#15.10: a link to anything else changes nothing, even to a file the tree lists")
func evLinkToOtherChangesNothing() async {
    let h = await evidenceOpen()
    await h.model.showEvidence(.test(EvidenceSample.t1)).value
    let before = shown(h)
    let reads = h.evidence.fileCalls.count, readmeReads = h.readCount("README.md")
    for link in ["README.md", reqA, "specs", "units/u/tests/audit/fixtures/Other.swift", "units/u/tests/audit/oracles/Other.swift", "nope", "", testPath] {
        await h.model.openLinkedFile(link).value
        #expect(shown(h) == before, "clause 15.10: a link to \"\(link)\": expected nothing to change, got tabs \(h.tabsText), detail \(describe(h.model.detail))")
    }
    #expect(h.evidence.fileCalls.count == reads && h.readCount("README.md") == readmeReads, "clause 15.10: expected nothing read for those links, the evidence reader asked \(h.evidence.fileCalls.count - reads) more time(s) and README.md \(h.readCount("README.md") - readmeReads)")
    // The oracle's page uses nothing, so even the page it was reached from is not a link it leads to.
    await h.model.openLinkedFile(oraclePath).value
    let atOracle = shown(h)
    await h.model.openLinkedFile(testPath).value
    #expect(shown(h) == atOracle, "clause 15.10: on the oracle's page, a link to \(testPath), which it doesn't use: expected nothing to change, got tabs \(h.tabsText)")
}

// clear-clause: viewer-window#15.10
@Test("viewer-window#15.10: property: a link changes the page exactly when it is one of the page's Uses files")
func evLinkProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 1510)
    let candidates = [oraclePath, "units/u/tests/audit/fixtures/F.swift", "README.md", reqA, "specs", "units/u/tests/audit/oracles/AOracle.swift/", "../AOracle.swift", "x"]
    for round in 0..<100 {
        let evidence = EvidenceSample.reader()
        let usesFixture = Bool.random(using: &rng)
        let uses = usesFixture ? [oraclePath, "units/u/tests/audit/fixtures/F.swift"] : [oraclePath]
        evidence.setFile(testPath, .success(EvidenceSample.file(uses: uses)))
        let h = await FullHarness.evidenceProject(evidence: evidence)
        await h.model.showEvidence(.test(EvidenceSample.t1)).value
        let before = shown(h)
        let link = candidates.randomElement(using: &rng)!
        await h.model.openLinkedFile(link).value
        if uses.contains(link) {
            #expect(h.shownEvidencePath == link && !h.model.findBar.isShown, "clause 15.10: round \(round): a link to the used file \(link): expected its page with the find bar hidden, got \(describe(h.model.detail)) \(seedNote(rng))")
        } else {
            #expect(shown(h) == before, "clause 15.10: round \(round): a link to \(link), which the page doesn't use: expected nothing to change, got tabs \(h.tabsText) \(seedNote(rng))")
        }
    }
}

// MARK: 15.17

// clear-clause: viewer-window#15.17
@Test("viewer-window#15.17: a new tab on an evidence file's page shows that file's page, read again")
func evNewTabOnEvidence() async {
    let h = await evidenceOpen()
    await h.model.showEvidence(.test(EvidenceSample.t1)).value
    let reads = h.evidence.fileReadings(testPath)
    await h.model.newTab().value
    #expect(h.tabsText == "[\(testPath), \(testPath)*]", "clause 15.17: expected the tabs [\(testPath), \(testPath)*], got \(h.tabsText)")
    #expect(h.model.detail == .evidenceFile(EvidenceSample.file()), "clause 15.17: expected the new tab's detail .evidenceFile for \(testPath), got \(describe(h.model.detail))")
    #expect(h.evidence.fileReadings(testPath) == reads + 1, "clause 15.17: expected the reader asked for \(testPath) again (\(reads + 1) readings), got \(h.evidence.fileReadings(testPath))")
}

// clear-clause: viewer-window#15.17
@Test("viewer-window#15.17: a moved tab says whether it shows an evidence file, and a new model opens it as that file's page with the find bar hidden")
func evMovedTabOpens() async {
    let evidence = EvidenceSample.reader()
    let h = await FullHarness.evidenceProject(evidence: evidence)
    await h.model.openEvidenceInNewTab(.test(EvidenceSample.t1)).value
    #expect(h.tabsText == "[README.md, \(testPath)*]", "instrument fault: expected the tabs [README.md, \(testPath)*], got \(h.tabsText)")
    let moved = h.model.movedTab(h.tabID(1))
    #expect(moved == ViewerMovedTab(url: root, relativePath: testPath, isEvidenceFile: true), "clause 15.17: expected the evidence tab's moved tab (/tmp/P, \(testPath), isEvidenceFile true), got \(describe(moved))")
    #expect(moved?.isEvidenceFile == true, "clause 15.17: expected isEvidenceFile true, got \(describe(moved?.isEvidenceFile))")
    let listed = h.model.movedTab(h.tabID(0))
    #expect(listed?.isEvidenceFile == false && listed?.relativePath == "README.md", "clause 15.17: a listed file's moved tab: expected README.md with isEvidenceFile false, got \(describe(listed))")

    guard let moved else { return }
    let second = FullHarness(evidence: evidence)
    second.stage(folder: root, files: EvidenceSample.files)
    await second.model.open(moved).value
    #expect(second.tabsText == "[\(testPath)*]", "clause 15.17: expected the new model's tabs [\(testPath)*], got \(second.tabsText)")
    #expect(second.model.detail == .evidenceFile(EvidenceSample.file()), "clause 15.17: expected the new model to show \(testPath)'s page, got \(describe(second.model.detail))")
    #expect(!second.model.findBar.isShown, "clause 15.17: expected the new model's find bar hidden, got \(describe(second.model.findBar))")
    #expect(second.model.selection == testPath, "clause 15.17: expected selection \(testPath), got \(describe(second.model.selection))")
}

// clear-clause: viewer-window#15.17
@Test("viewer-window#15.17: moving an evidence tab to a new window opens that file's page there and closes the tab in its own window")
func evMoveEvidenceTabToNewWindow() async {
    let evidence = EvidenceSample.reader()
    let w = WindowsHarness()
    w.makeHarness = { FullHarness(evidence: evidence) }
    w.prepare = { $0.stage(folder: root, files: EvidenceSample.files) }
    w.windows.appDidFinishLaunching()
    let m = w.windows.modelForNewWindow()
    guard let h = w.harness(m) else { return }
    await h.openFolder(root, files: EvidenceSample.files)
    await m.openEvidenceInNewTab(.test(EvidenceSample.t1)).value
    #expect(h.tabsText == "[README.md, \(testPath)*]", "instrument fault: expected the tabs [README.md, \(testPath)*], got \(h.tabsText)")
    await w.windows.moveTabToNewWindow(h.tabID(1), of: m).value
    #expect(h.tabsText == "[README.md*]", "clause 15.17: expected the first window's tabs [README.md*], got \(h.tabsText)")
    guard w.windows.models.count == 2 else {
        Issue.record("clause 15.17: expected models to hold 2 models, got \(w.windows.models.count)")
        return
    }
    let second = w.windows.models[1]
    #expect(FullHarness.text(of: second) == "[\(testPath)*]", "clause 15.17: expected the second window's tabs [\(testPath)*], got \(FullHarness.text(of: second))")
    #expect(second.detail == .evidenceFile(EvidenceSample.file()), "clause 15.17: expected the second window to show \(testPath)'s page, got \(describe(second.detail))")
    #expect(!second.findBar.isShown, "clause 15.17: expected the second window's find bar hidden, got \(describe(second.findBar))")
}

// clear-clause: viewer-window#15.17
@Test("viewer-window#15.17: when the evidence file can no longer be read a new window's tab says so, naming the file, and keeps the file's path")
func evMovedTabUnreadable() async {
    let evidence = EvidenceSample.reader()
    let h = await FullHarness.evidenceProject(evidence: evidence)
    await h.model.openEvidenceInNewTab(.test(EvidenceSample.t1)).value
    guard let moved = h.model.movedTab(h.tabID(1)) else {
        Issue.record("instrument fault: expected a moved tab for the second of two tabs")
        return
    }
    evidence.setFile(testPath, .failure(.unreadable("Gone")))
    let second = FullHarness(evidence: evidence)
    second.stage(folder: root, files: EvidenceSample.files)
    let readsBefore = evidence.fileReadings(testPath)
    await second.model.open(moved).value
    let expected = ViewerDetail.message(ViewerMessage(title: "Can't Read “ATests.swift”", text: "Gone", offersOpenButton: false))
    #expect(second.tabsText == "[\(testPath)*]", "clause 15.17: expected the new model's tabs [\(testPath)*], keeping the file's path, got \(second.tabsText)")
    #expect(second.model.detail == expected, "clause 15.17: expected the message Can't Read “ATests.swift” with the text Gone, got \(describe(second.model.detail))")
    #expect(second.model.detail != second.document("README.md"), "clause 15.17: must not show what opening the folder shows (README.md), got \(describe(second.model.detail))")
    #expect(evidence.fileReadings(testPath) == readsBefore + 1, "clause 15.17: expected the reader asked once more for \(testPath) (\(readsBefore + 1) readings), got \(evidence.fileReadings(testPath))")
}

// clear-clause: viewer-window#15.17
@Test("viewer-window#15.17: moving an evidence tab to a new window when its file can no longer be read shows the Can't Read message there, not README.md")
func evMoveUnreadableEvidenceTabToNewWindow() async {
    let evidence = EvidenceSample.reader()
    let w = WindowsHarness()
    w.makeHarness = { FullHarness(evidence: evidence) }
    w.prepare = { $0.stage(folder: root, files: EvidenceSample.files) }
    w.windows.appDidFinishLaunching()
    let m = w.windows.modelForNewWindow()
    guard let h = w.harness(m) else { return }
    await h.openFolder(root, files: EvidenceSample.files)
    await m.openEvidenceInNewTab(.test(EvidenceSample.t1)).value
    #expect(h.tabsText == "[README.md, \(testPath)*]", "instrument fault: expected the tabs [README.md, \(testPath)*], got \(h.tabsText)")
    evidence.setFile(testPath, .failure(.unreadable("Gone")))
    await w.windows.moveTabToNewWindow(h.tabID(1), of: m).value
    #expect(h.tabsText == "[README.md*]", "clause 15.17: expected the first window's tabs [README.md*], got \(h.tabsText)")
    guard w.windows.models.count == 2 else {
        Issue.record("clause 15.17: expected models to hold 2 models, got \(w.windows.models.count)")
        return
    }
    let second = w.windows.models[1]
    let expected = ViewerDetail.message(ViewerMessage(title: "Can't Read “ATests.swift”", text: "Gone", offersOpenButton: false))
    #expect(FullHarness.text(of: second) == "[\(testPath)*]", "clause 15.17: expected the second window's tabs [\(testPath)*], got \(FullHarness.text(of: second))")
    #expect(second.detail == expected, "clause 15.17: expected the second window to show the message Can't Read “ATests.swift” with the text Gone, got \(describe(second.detail))")
}
