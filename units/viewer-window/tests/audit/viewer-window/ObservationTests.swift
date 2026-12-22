import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract
import MarkdownViewContract

// CV-16: the product-check label of an Evidence clause (15.19), the auditor's observation (15.20), the steps of a hand check's
// sheet and its sign text (16.26), and the eye of a hand check's row (16.21). The text of a file is `ObservationSample.text`.

private let obs = ObservationSample.path

private func clause(_ result: EvidenceResult?) -> EvidenceClause {
    EvidenceClause(id: "1.1", statement: "THE Viewer SHALL show a thing.", tests: [], result: result)
}

private func passing(_ check: EvidenceProductCheck?) -> EvidenceClause {
    clause(EvidenceResult(outcome: .pass, notes: "n", productCheck: check))
}

private func label(_ text: String, _ help: String, _ symbol: String, _ observation: String? = nil) -> ViewerProductCheckLabel {
    ViewerProductCheckLabel(text: text, help: help, symbol: symbol, observation: observation)
}

// MARK: 15.19

// clear-clause: viewer-window#15.19
@Test("viewer-window#15.19: example: a PASS clause checked by a person gives By hand, by the auditor with the observation gives Observed and that file, by team gives By team")
func productLabelCheckedExamples() {
    let person = ViewerWindowUnit.evidenceProductCheckLabel(passing(EvidenceProductCheck(checkedBy: .person, waitsFor: nil, observation: nil)))
    let expectedPerson = label("By hand", "Checked by a person on the built product", "hand.point.up.left")
    #expect(person == expectedPerson, "clause 15.19: checked by a person: expected \(describe(expectedPerson)), got \(describe(person as Any))")
    let auditor = ViewerWindowUnit.evidenceProductCheckLabel(passing(EvidenceProductCheck(checkedBy: .auditor, waitsFor: nil, observation: obs)))
    let expectedAuditor = label("Observed", "Observed by the auditor on the built product, in specs/a/observed/1.5-11.md. Click to see the observation.", "eye", obs)
    #expect(auditor == expectedAuditor, "clause 15.19: checked by the auditor: expected \(describe(expectedAuditor)), got \(describe(auditor as Any))")
    let team = ViewerWindowUnit.evidenceProductCheckLabel(passing(EvidenceProductCheck(checkedBy: .other("team"), waitsFor: nil, observation: nil)))
    let expectedTeam = label("By team", "Checked by team on the built product", "circle")
    #expect(team == expectedTeam, "clause 15.19: checked by team: expected \(describe(expectedTeam)), got \(describe(team as Any))")
}

// clear-clause: viewer-window#15.19
@Test("viewer-window#15.19: the auditor's observation without a file gives the help \"Observed by the auditor on the built product\", with no full stop, and no observation")
func productLabelObservedWithoutFile() {
    let actual = ViewerWindowUnit.evidenceProductCheckLabel(passing(EvidenceProductCheck(checkedBy: .auditor, waitsFor: nil, observation: nil)))
    let expected = label("Observed", "Observed by the auditor on the built product", "eye")
    #expect(actual == expected, "clause 15.19: expected \(describe(expected)), got \(describe(actual as Any))")
    #expect(actual?.help.hasSuffix(".") == false, "clause 15.19: expected the help without a full stop, got \(describe(actual?.help as Any))")
}

// clear-clause: viewer-window#15.19
@Test("viewer-window#15.19: example: a NOT RUN clause checked by no one gives Waits for the auditor, a person or W with an hourglass; waiting for no one, or with no product check, gives nil")
func productLabelWaitsExamples() {
    func result(_ check: EvidenceProductCheck?) -> EvidenceClause { clause(EvidenceResult(outcome: .notRun, notes: "", productCheck: check)) }
    let auditor = ViewerWindowUnit.evidenceProductCheckLabel(result(EvidenceProductCheck(checkedBy: nil, waitsFor: .auditor, observation: nil)))
    let expectedAuditor = label("Waits for the auditor", "Not checked on the built product yet: it waits for the auditor", "hourglass")
    #expect(auditor == expectedAuditor, "clause 15.19: waiting for the auditor: expected \(describe(expectedAuditor)), got \(describe(auditor as Any))")
    let person = ViewerWindowUnit.evidenceProductCheckLabel(result(EvidenceProductCheck(checkedBy: nil, waitsFor: .person, observation: nil)))
    let expectedPerson = label("Waits for a person", "Not checked on the built product yet: it waits for a person", "hourglass")
    #expect(person == expectedPerson, "clause 15.19: waiting for a person: expected \(describe(expectedPerson)), got \(describe(person as Any))")
    let other = ViewerWindowUnit.evidenceProductCheckLabel(result(EvidenceProductCheck(checkedBy: nil, waitsFor: .other("W"), observation: nil)))
    let expectedOther = label("Waits for W", "Not checked on the built product yet: it waits for W", "hourglass")
    #expect(other == expectedOther, "clause 15.19: waiting for W: expected \(describe(expectedOther)), got \(describe(other as Any))")
    let neither = ViewerWindowUnit.evidenceProductCheckLabel(result(EvidenceProductCheck(checkedBy: nil, waitsFor: nil, observation: nil)))
    #expect(neither == nil, "clause 15.19: waiting for no one either: expected nil, got \(describe(neither as Any))")
    let none = ViewerWindowUnit.evidenceProductCheckLabel(result(nil))
    #expect(none == nil, "clause 15.19: no product check: expected nil, got \(describe(none as Any))")
}

// clear-clause: viewer-window#15.19
@Test("viewer-window#15.19: Must not: a clause whose report row has no product_check, or that has no result, shows no label, whatever its outcome and notes")
func productLabelNotShownWithoutCheck() {
    let outcomes: [EvidenceOutcome] = [.pass, .fail, .notRun]
    for outcome in outcomes {
        let withNotes = ViewerWindowUnit.evidenceProductCheckLabel(clause(EvidenceResult(outcome: outcome, notes: "checked by hand by Sam on 2026-12-08 (needs app)")))
        #expect(withNotes == nil, "clause 15.19: \(outcome) with no product_check: expected no label, got \(describe(withNotes as Any))")
    }
    let noResult = ViewerWindowUnit.evidenceProductCheckLabel(clause(nil))
    #expect(noResult == nil, "clause 15.19: no result: expected no label, got \(describe(noResult as Any))")
}

// clear-clause: viewer-window#15.19
@Test("viewer-window#15.19: property: over generated checks and outcomes the label follows the clause's words, who checked wins over who is waited for, and the observation is only for Observed")
func productLabelProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 15190)
    let words = ["team", "ci", "Sam", "é", "a b", "x"]
    let files: [String?] = [nil, obs, "specs/b/observed/2.0-1.md", "a b.md", ""]
    func checker(_ rng: inout SplitMix64) -> EvidenceChecker? {
        switch Int.random(in: 0...3, using: &rng) {
        case 0: nil
        case 1: .person
        case 2: .auditor
        default: .other(words.randomElement(using: &rng)!)
        }
    }
    let outcomes: [EvidenceOutcome] = [.pass, .fail, .notRun]
    for round in 0..<150 {
        let check = EvidenceProductCheck(checkedBy: checker(&rng), waitsFor: checker(&rng), observation: files.randomElement(using: &rng)!)
        let outcome = outcomes.randomElement(using: &rng)!
        let subject = clause(EvidenceResult(outcome: outcome, notes: "notes \(round)", productCheck: check))
        let expected = ObservationOracle.label(subject)
        let actual = ViewerWindowUnit.evidenceProductCheckLabel(subject)
        #expect(actual == expected, "clause 15.19: round \(round): \(check): expected \(describe(expected as Any)), got \(describe(actual as Any)) \(seedNote(rng))")
        if check.checkedBy != .auditor, let actual {
            #expect(actual.observation == nil, "clause 15.19: round \(round): \(check): expected no observation outside Observed, got \(describe(actual.observation as Any)) \(seedNote(rng))")
        }
    }
}

// clear-clause: viewer-window#15.19
// clear-needs: app
@Test("viewer-window#15.19: example: in the running app, the Evidence list shows By hand, Observed and Waits for a person after the results of a demo report's clauses, in grey with symbols and help tags",
      .disabled("NOT RUN: needs app: open a demo CLEAR project (a folder with clear/, specs/ and units/) whose latest report for one spec has three clauses, one checked by a person (product_check by person), one observed by the auditor (by auditor, with its observation file named) and one NOT RUN waiting for a person (waits person), and whose clear/bin/clear is the project's own; choose Evidence in the sidebar and open that spec's row: each of the three clauses shows, after its result, in grey, \"By hand\" with a hand, \"Observed\" with an eye, and \"Waits for a person\" with an hourglass; hover each to see its help tag (\"Checked by a person on the built product\", \"Observed by the auditor on the built product, in\" and the file, then \"Click to see the observation.\", and \"Not checked on the built product yet: it waits for a person\"); a clause observed by the auditor whose report names no observation file shows the help tag \"Observed by the auditor on the built product\", with no full stop and no \"Click to see the observation.\"; a clause whose report row has no product_check shows nothing after its result; make the sidebar narrow: the clause's ID stays whole and its statement gives way"))
func productLabelInApp() {}

// MARK: 15.20

private let clauseText = ObservationSample.text

// clear-clause: viewer-window#15.20
@Test("viewer-window#15.20: example: clauseObservation of 1.1 in the file text gives the heading 1.1 pass and the text of its two lines; of 1.12 gives 1.12 fail; of 1.2 gives nil")
func observationExamples() {
    let first = ViewerWindowUnit.clauseObservation("1.1", in: clauseText)
    let expectedFirst = ViewerClauseObservation(heading: "1.1 pass", text: "Steps: Opened the demo.\nSeen: Its page.")
    #expect(first == expectedFirst, "clause 15.20: of 1.1: expected \(describe(expectedFirst)), got \(describe(first as Any))")
    let second = ViewerWindowUnit.clauseObservation("1.12", in: clauseText)
    let expectedSecond = ViewerClauseObservation(heading: "1.12 fail", text: "Seen: Nothing.")
    #expect(second == expectedSecond, "clause 15.20: of 1.12: expected \(describe(expectedSecond)), got \(describe(second as Any))")
    let none = ViewerWindowUnit.clauseObservation("1.2", in: clauseText)
    #expect(none == nil, "clause 15.20: of 1.2: expected nil, got \(describe(none as Any))")
}

// clear-clause: viewer-window#15.20
@Test("viewer-window#15.20: example: a heading that reads 1.1 passed or ### 1.1 pass, or has other white space than spaces and tabs after it (a no-break space), is no observation of 1.1")
func observationOtherHeadings() {
    for text in ["## 1.1 passed\nSeen.\n", "### 1.1 pass\nSeen.\n", "# 1.1 pass\nSeen.\n", "## 1.1  pass\nSeen.\n", " ## 1.1 pass\nSeen.\n", "## 1.1 PASS\nSeen.\n", "## 1.1\nSeen.\n", "", "## 1.1 pass\u{A0}\nSeen.\n", "## 1.1 pass \u{A0}\nSeen.\n", "## 1.1 pass\u{2003}\nSeen.\n", "## 1.1 pass\u{3000}\nSeen.\n", "## 1.1 pass x\nSeen.\n"] {
        let actual = ViewerWindowUnit.clauseObservation("1.1", in: text)
        #expect(actual == nil, "clause 15.20: in \(describe(text)): expected nil, got \(describe(actual as Any))")
    }
}

// clear-clause: viewer-window#15.20
@Test("viewer-window#15.20: example: a heading with spaces and tabs after it, \"## 1.1 pass \\t\", is the observation of 1.1, and its heading is given without them")
func observationHeadingTrailingSpaces() {
    let expected = ViewerClauseObservation(heading: "1.1 pass", text: "Seen: It.")
    let cases: [(String, String)] = [
        ("## 1.1 pass \t\nSeen: It.\n", "the Example: a space and a tab"),
        ("## 1.1 pass \nSeen: It.\n", "one space"),
        ("## 1.1 pass\t\nSeen: It.\n", "one tab"),
        ("## 1.1 pass   \t \t\nSeen: It.\n", "several of both"),
        ("## 1.1 pass \t", "no line after it"),
    ]
    for (text, what) in cases {
        let actual = ViewerWindowUnit.clauseObservation("1.1", in: text)
        let want = what == "no line after it" ? ViewerClauseObservation(heading: "1.1 pass", text: "") : expected
        #expect(actual == want, "clause 15.20: \(what): in \(describe(text)): expected \(describe(want)), got \(describe(actual as Any))")
    }
    let fail = ViewerWindowUnit.clauseObservation("1.12", in: "## 1.12 fail  \nSeen: Nothing.\n")
    let expectedFail = ViewerClauseObservation(heading: "1.12 fail", text: "Seen: Nothing.")
    #expect(fail == expectedFail, "clause 15.20: a fail heading with spaces after it: expected \(describe(expectedFail)), got \(describe(fail as Any))")
    let first = ViewerWindowUnit.clauseObservation("1.1", in: "## 1.1 passed\nX\n## 1.1 pass \t\nA\n")
    let expectedFirst = ViewerClauseObservation(heading: "1.1 pass", text: "A")
    #expect(first == expectedFirst, "clause 15.20: a passed heading is skipped, the one with spaces after it found: expected \(describe(expectedFirst)), got \(describe(first as Any))")
    let ends = ViewerWindowUnit.clauseObservation("1.1", in: "## 1.1 pass \nA\n## 1.2 pass \t\nB\n")
    #expect(ends?.text == "A", "clause 15.20: a later ## heading with spaces after it ends the observation: expected the text A, got \(describe(ends as Any))")
}

// clear-clause: viewer-window#15.20
@Test("viewer-window#15.20: the observation is the lines after the first heading of the clause up to the next ## line or the end, without the blank lines at either end")
func observationBounds() {
    let cases: [(String, String, String)] = [
        ("## 1.1 pass\n\n\nA\n\nB\n\n\n## 1.2 pass\nC\n", "A\n\nB", "blank lines at both ends go, the one inside stays"),
        ("## 1.1 fail\nA", "A", "to the end with no final line break"),
        ("## 1.1 pass\n## 1.2 pass\nC\n", "", "no lines at all"),
        ("## 1.1 pass\n\n\n## 1.2 pass\nC\n", "", "only blank lines"),
        ("## 1.1 pass\nA\n### sub\nB\n## 1.2 pass\n", "A\n### sub\nB", "a ### line doesn't end it"),
        ("## 1.1 pass\nA\n##B\nC\n", "A\n##B\nC", "## without a space doesn't end it"),
        ("## 1.1 fail\nA\n## 1.1 pass\nB\n", "A", "the first heading of the clause wins"),
        ("## 1.2 pass\nX\n## 1.1 pass\nA\n", "A", "later in the file"),
        ("## 1.1 pass\n\t\nSeen: It.\n \t\n", "Seen: It.", "the Example: lines of a tab, and of a space and a tab, at the ends are blank"),
        ("## 1.1 pass\n  \n \t \nA\n\t\t\n \n", "A", "lines of only spaces and tabs at both ends go"),
        ("## 1.1 pass\nA\n \t\nB\n", "A\n \t\nB", "a blank line inside stays as it is"),
        ("## 1.1 pass\n\u{A0}\nA\n", "\u{A0}\nA", "a line holding a no-break space is not blank"),
        ("## 1.1 pass\nA\n \u{A0}\n", "A\n \u{A0}", "a line holding a space and a no-break space is not blank"),
    ]
    for (text, expected, what) in cases {
        let actual = ViewerWindowUnit.clauseObservation("1.1", in: text)
        #expect(actual?.text == expected, "clause 15.20: \(what): in \(describe(text)): expected the text \(describe(expected)), got \(describe(actual as Any))")
    }
    let fail = ViewerWindowUnit.clauseObservation("1.1", in: "## 1.1 fail\nA\n")
    #expect(fail?.heading == "1.1 fail", "clause 15.20: expected the heading 1.1 fail, got \(describe(fail as Any))")
}

// clear-clause: viewer-window#15.20
@Test("viewer-window#15.20: property: over generated files, the observation of each clause is what the clause says, found at the first of its headings")
func observationProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 15200)
    let ids = ["1.1", "1.12", "1.2", "2.1", "10.3"]
    let bodies = ["", "Steps: a", "Seen: b", "  indented", "\t", " \t ", "\u{A0}", " \u{A0}", "---", "# one", "### three", "##x", "text ## inside"]
    for round in 0..<150 {
        var lines: [String] = []
        for _ in 0..<Int.random(in: 0...12, using: &rng) {
            switch Int.random(in: 0...3, using: &rng) {
            case 0: lines.append("## \(ids.randomElement(using: &rng)!) \(["pass", "fail", "passed", "PASS", ""].randomElement(using: &rng)!)\(["", "", " ", "\t", " \t ", "\u{A0}", " \u{A0}", "\u{2003}"].randomElement(using: &rng)!)")
            case 1: lines.append("## other")
            default: lines.append(bodies.randomElement(using: &rng)!)
            }
        }
        let text = lines.joined(separator: "\n") + (Bool.random(using: &rng) ? "\n" : "")
        for id in ids {
            let expected = ObservationOracle.observation(id, in: text)
            let actual = ViewerWindowUnit.clauseObservation(id, in: text)
            #expect(actual == expected, "clause 15.20: round \(round): of \(id) in \(describe(text)): expected \(describe(expected as Any)), got \(describe(actual as Any)) \(seedNote(rng))")
        }
    }
}

// clear-clause: viewer-window#15.20
@Test("viewer-window#15.20: fuzz: odd texts (line endings, odd unicode, very long lines, no line breaks) never crash clauseObservation")
func observationFuzz() {
    var rng = SplitMix64.fromEnvironment(offset: 15201)
    let pieces = ["## 1.1 pass", "\r\n", "\n", "\r", "é", "\u{0}", "\u{FEFF}", "## ", "1.1", " pass", String(repeating: "x", count: 5000), "\u{2028}", "🙂", "## 1.1 fail\r"]
    for round in 0..<200 {
        let text = (0..<Int.random(in: 0...30, using: &rng)).map { _ in pieces.randomElement(using: &rng)! }.joined()
        let actual = ViewerWindowUnit.clauseObservation("1.1", in: text)
        if let actual {
            #expect(actual.heading == "1.1 pass" || actual.heading == "1.1 fail", "clause 15.20: round \(round): expected a heading 1.1 pass or fail, got \(describe(actual.heading)) \(seedNote(rng))")
        }
    }
}

@MainActor
private func observed(text: String? = ObservationSample.text, files: [String] = ObservationSample.files) async -> FullHarness {
    let h = await ObservationSample.project(text: text, files: files)
    await h.model.select("README.md").value
    return h
}

// clear-clause: viewer-window#15.20
@Test("viewer-window#15.20: example: showObservation of 1.1 in a listed file shows it in the current tab with the find bar shown holding 1.1 pass; with a path the tree doesn't list nothing changes")
func showObservationExample() async {
    let h = await observed()
    #expect(h.tabsText == "[README.md*]", "instrument fault: expected the tabs [README.md*], got \(h.tabsText)")
    let before = (h.model.tabs, h.model.currentTabID, h.model.detail, h.model.selection, h.model.findBar)
    let gone = "specs/a/observed/gone.md"
    #expect(await finishes(h.model.showObservation("1.1", in: gone), clause: "15.20", "showObservation of an unlisted path"), "clause 15.20: showObservation never finished")
    let after = (h.model.tabs, h.model.currentTabID, h.model.detail, h.model.selection, h.model.findBar)
    #expect(before == after, "clause 15.20: an unlisted path: expected nothing to change, got the tabs \(h.tabsText), selection \(describe(h.model.selection as Any))")
    #expect(await finishes(h.model.showObservation("1.1", in: obs), clause: "15.20", "showObservation of a listed path"), "clause 15.20: showObservation never finished")
    #expect(h.tabsText == "[\(obs)*]", "clause 15.20: expected the tabs [\(obs)*], got \(h.tabsText)")
    #expect(h.model.selection == obs, "clause 15.20: expected the selection \(obs), got \(describe(h.model.selection as Any))")
    #expect(h.model.findBar.isShown && h.model.findBar.search == findSearch("1.1 pass"), "clause 15.20: expected the find bar shown holding 1.1 pass, got \(describe(h.model.findBar))")
}

// clear-clause: viewer-window#15.20
@Test("viewer-window#15.20: the find bar holds the observation's heading, 1.12 fail for 1.12, and just the clause when the file holds no observation of it")
func showObservationHeadings() async {
    let h = await observed()
    for (id, search) in [("1.12", "1.12 fail"), ("1.1", "1.1 pass"), ("1.3", "1.3"), ("1.2", "1.2")] {
        await h.model.select("README.md").value
        #expect(await finishes(h.model.showObservation(id, in: obs), clause: "15.20", "showObservation of \(id)"), "clause 15.20: showObservation of \(id) never finished")
        #expect(h.model.findBar.isShown && h.model.findBar.search == findSearch(search), "clause 15.20: of \(id): expected the find bar shown holding \(search), got \(describe(h.model.findBar))")
        #expect(h.model.selection == obs, "clause 15.20: of \(id): expected the selection \(obs), got \(describe(h.model.selection as Any))")
    }
}

// clear-clause: viewer-window#15.20
@Test("viewer-window#15.20: a listed file that can't be read leaves the find bar holding the clause alone, as for a file with no observation of it")
func showObservationUnreadable() async {
    let h = await observed()
    h.reader.gate.set(h.fileURL(obs), .failure(.notFound))
    for id in ["1.1", "1.12"] {
        await h.model.select("README.md").value
        #expect(await finishes(h.model.showObservation(id, in: obs), clause: "15.20", "showObservation of \(id) in an unreadable file"), "clause 15.20: showObservation of \(id) never finished")
        #expect(h.model.findBar.isShown && h.model.findBar.search == findSearch(id), "clause 15.20: of \(id) in a file that can't be read: expected the find bar shown holding \(id), got \(describe(h.model.findBar))")
    }
}

// clear-clause: viewer-window#15.20
@Test("viewer-window#15.20: a file whose heading has a no-break space after it holds no observation the Viewer can find: the find bar holds the clause alone")
func showObservationNoBreakSpaceHeading() async {
    let h = await observed(text: "## 1.1 pass\u{A0}\nSeen: It.\n")
    #expect(await finishes(h.model.showObservation("1.1", in: obs), clause: "15.20", "showObservation"), "clause 15.20: showObservation never finished")
    #expect(h.model.findBar.isShown && h.model.findBar.search == findSearch("1.1"), "clause 15.20: heading with a no-break space after it: expected the find bar shown holding 1.1, got \(describe(h.model.findBar))")
    let spaced = await observed(text: "## 1.1 pass \t\nSeen: It.\n")
    #expect(await finishes(spaced.model.showObservation("1.1", in: obs), clause: "15.20", "showObservation"), "clause 15.20: showObservation never finished")
    #expect(spaced.model.findBar.isShown && spaced.model.findBar.search == findSearch("1.1 pass"), "clause 15.20: heading with a space and a tab after it: expected the find bar holding 1.1 pass, got \(describe(spaced.model.findBar))")
}

// clear-clause: viewer-window#15.20
@Test("viewer-window#15.20: openObservationInNewTab shows the file in a new tab with the find bar holding the heading, and leaves the first tab as it was; an unlisted path opens no tab")
func openObservationInNewTab() async {
    let h = await observed()
    #expect(await finishes(h.model.openObservationInNewTab("1.1", in: "specs/a/observed/gone.md"), clause: "15.20", "openObservationInNewTab of an unlisted path"), "clause 15.20: never finished")
    #expect(h.tabsText == "[README.md*]", "clause 15.20: an unlisted path: expected the tabs [README.md*], got \(h.tabsText)")
    #expect(await finishes(h.model.openObservationInNewTab("1.12", in: obs), clause: "15.20", "openObservationInNewTab"), "clause 15.20: never finished")
    #expect(h.tabsText == "[README.md, \(obs)*]", "clause 15.20: expected the tabs [README.md, \(obs)*], got \(h.tabsText)")
    #expect(h.model.findBar.isShown && h.model.findBar.search == findSearch("1.12 fail"), "clause 15.20: expected the find bar shown holding 1.12 fail, got \(describe(h.model.findBar))")
}

// clear-clause: viewer-window#15.20
// clear-needs: app
@Test("viewer-window#15.20: example: in the running app, clicking Observed on an observed clause shows its observation file, scrolled to the clause's heading, with the find bar holding it",
      .disabled("NOT RUN: needs app: open a demo CLEAR project whose latest report marks a clause of spec a as observed by the auditor, naming the file specs/a/observed/1.5-11.md, and whose file holds a heading \"## 1.1 pass\" for it among others; choose Evidence in the sidebar, open spec a and click \"Observed\" in that clause's row: the current tab shows specs/a/observed/1.5-11.md, scrolled so the heading \"1.1 pass\" is in view, and the find bar is open holding \"1.1 pass\" with that match current; go back to the README tab and ⌘-click \"Observed\": the file opens in a new tab with the find bar holding the same; in a project whose report names a file that is not in the folder, clicking \"Observed\" changes nothing; a clause the file has no heading for shows the file with the find bar holding just the clause, such as \"1.3\""))
func observationInApp() {}

// MARK: 16.21

private func handCheck(path: String?) -> EvidenceTask { ObservationSample.handCheck(path: path) }

// clear-clause: viewer-window#16.21
@Test("viewer-window#16.21: example: showObservation of 1.1 in the path of a hand check of a#1.1 shows the file in the current tab with the find bar holding 1.1 pass, as the eye of its row does")
func eyeShowsObservation() async {
    let h = await observed()
    let task = handCheck(path: obs)
    #expect(task.spec == "a" && task.clause == "1.1" && task.path == obs, "instrument fault: expected the task to name a#1.1 and \(obs)")
    #expect(await finishes(h.model.showObservation(task.clause!, in: task.path!), clause: "16.21", "showObservation"), "clause 16.21: showObservation never finished")
    #expect(h.tabsText == "[\(obs)*]", "clause 16.21: expected the tabs [\(obs)*], got \(h.tabsText)")
    #expect(h.model.findBar.isShown && h.model.findBar.search == findSearch("1.1 pass"), "clause 16.21: expected the find bar shown holding 1.1 pass, got \(describe(h.model.findBar))")
}

// clear-clause: viewer-window#16.21
// clear-needs: app
@Test("viewer-window#16.21: example: in the running app, a hand check drawn from the auditor's observations shows an eye after Passed and Failed, whose help tag names its clause; clicking it shows the observation file at the clause's heading",
      .disabled("NOT RUN: needs app: open a demo CLEAR project, allowed to run its clear/bin/clear, whose Tasks list holds a hand check of spec a, clause 1.1, whose path names the listed file specs/a/observed/1.5-11.md, and another hand check with no path; choose Tasks in the sidebar: the first hand check's row shows an eye button after Passed… and Failed…, and hovering it shows \"Show the auditor's observation of a#1.1\"; the other hand check shows no eye; click the eye: the current tab shows the observation file with the find bar holding \"1.1 pass\"; right-click the first hand check: its menu holds \"Show Observation\" after its actions, and choosing it does the same; VoiceOver reads the eye as \"Observation\"; a hand check whose path names a file the folder doesn't list shows no eye; the eye is a plain button, as Run… is: it has no filled background (the green and red buttons of Passed… and Failed… do, and Run… on another task does not), only the eye symbol, coloured as the other plain buttons are"))
func eyeInApp() {}

// MARK: 16.26, steps and sign text

// clear-clause: viewer-window#16.26
@Test("viewer-window#16.26: example: taskSteps of a hand check of a#1.1 whose path names the observation gives .observation of its lines; with no path gives .tests of the steps of the disabled tests in the index's order; with neither gives .none")
func taskStepsExamples() async {
    let h = await ObservationSample.project()
    let observation = await h.model.taskSteps(handCheck(path: obs))
    #expect(observation == .observation("Steps: Opened the demo.\nSeen: Its page."), "clause 16.26: with the observation's path: expected .observation of the clause's lines, got \(describe(observation))")
    let tests = await h.model.taskSteps(handCheck(path: nil))
    #expect(tests == .tests(["Open the demo.", "Close it."]), "clause 16.26: with no path: expected .tests([Open the demo., Close it.]), got \(describe(tests))")
    let neither = await ObservationSample.project(evidence: ObservationSample.reader(index: ObservationSample.index(tests: [ObservationSample.t2])))
    let none = await neither.model.taskSteps(handCheck(path: nil))
    #expect(none == .none, "clause 16.26: with no observation and no test with steps: expected .none, got \(describe(none))")
}

// clear-clause: viewer-window#16.26
@Test("viewer-window#16.26: the observation wins over the tests; a path the tree doesn't list, or a file with no observation of the clause, falls back to the tests, then to none")
func taskStepsFallbacks() async {
    let h = await ObservationSample.project()
    let expectedTests = ViewerTaskSteps.tests(["Open the demo.", "Close it."])
    let unlisted = await h.model.taskSteps(handCheck(path: "specs/a/observed/gone.md"))
    #expect(unlisted == expectedTests, "clause 16.26: a path the tree doesn't list: expected the tests' steps, got \(describe(unlisted))")
    let other = ObservationSample.handCheck(path: obs, spec: "a", clause: "1.3")
    let otherSteps = await h.model.taskSteps(other)
    #expect(otherSteps == .none, "clause 16.26: a file with no observation of the clause 1.3, and no tests of it: expected .none, got \(describe(otherSteps))")
    let plain = await ObservationSample.project(text: "no headings here\n")
    let noHeading = await plain.model.taskSteps(handCheck(path: obs))
    #expect(noHeading == expectedTests, "clause 16.26: a file with no observation of 1.1: expected the tests' steps, got \(describe(noHeading))")
}

// clear-clause: viewer-window#16.26
@Test("viewer-window#16.26: the steps of each disabled test are given in the index's order, whatever the tests' files, names or lines, and tests that are not disabled or have no steps give none")
func taskStepsProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 16190)
    let stepPool = ["Open the demo.", "Close it.", "Click Refresh; see a list.", "é and 🙂", "line one", "a: b"]
    for round in 0..<60 {
        var tests: [EvidenceTest] = []
        var expected: [String] = []
        for n in 0..<Int.random(in: 0...6, using: &rng) {
            let disabled = Bool.random(using: &rng)
            let steps: String? = Bool.random(using: &rng) ? stepPool.randomElement(using: &rng)! : nil
            tests.append(EvidenceTest(name: "a#1.1: t\(round)-\(n)", file: n.isMultiple(of: 2) ? EvidenceSample.testFile : EvidenceSample.otherTestFile,
                                      line: Int.random(in: 1...400, using: &rng), function: nil, needs: disabled ? ["app"] : [],
                                      isDisabled: disabled, comment: nil, steps: disabled ? steps : nil))
            if disabled, let steps { expected.append(steps) }
        }
        let h = await ObservationSample.project(evidence: ObservationSample.reader(index: ObservationSample.index(tests: tests)))
        let actual = await h.model.taskSteps(handCheck(path: nil))
        let want: ViewerTaskSteps = expected.isEmpty ? .none : .tests(expected)
        #expect(actual == want, "clause 16.26: round \(round): expected \(describe(want)), got \(describe(actual)) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#16.26
@Test("viewer-window#16.26: example: taskConfirmation of the sign action of PROC-20, whose why says it changed, gives the new text, the why as its detail and the button Sign; of an approve action it gives no detail")
func signConfirmationExample() {
    let sign = EvidenceTaskAction(kind: .sign, arguments: ["sign", "clear/deltas/PROC-20-x.md"], note: nil)
    let why = "Changed since Sam signed it on 2026-12-10"
    let task = TaskSample.task("process PROC-20", .person, .processDelta, what: "Sign PROC-20", why: why, actions: [sign])
    let actual = ViewerWindowUnit.taskConfirmation(sign, of: task, inFolder: "P")
    let expected = ViewerTaskConfirmation(title: "Sign PROC-20",
                                          text: "CLEARView will run this in P. It records your approval of the delta, and of the files it names, as they are now, with your name, as git's user.name gives it.",
                                          command: "clear/bin/clear sign clear/deltas/PROC-20-x.md", confirmTitle: "Sign", note: nil, detail: why)
    #expect(actual == expected, "clause 16.26: expected \(describe(expected)), got \(describe(actual))")
    let gate = TaskSample.gateTask
    let approve = ViewerWindowUnit.taskConfirmation(TaskSample.approve, of: gate, inFolder: "P")
    #expect(approve.detail == nil, "clause 16.26: an approve action: expected no detail, got \(describe(approve.detail as Any))")
}

// clear-clause: viewer-window#16.26
@Test("viewer-window#16.26: Must not: any kind but sign gives a detail, whatever the task's why holds")
func detailOnlyForSign() {
    let kinds: [(EvidenceTaskActionKind, [String])] = [(.approve, ["approve", "x"]), (.pass, ["handcheck", "a#1.1", "--note"]), (.fail, ["handcheck", "a#1.1", "--note"]),
                                                     (.run, ["report"]), (.other("lint"), []), (.other("sign"), ["sign"]), (.other(""), [])]
    for (kind, arguments) in kinds {
        let action = EvidenceTaskAction(kind: kind, arguments: arguments, note: nil)
        let task = TaskSample.task("t", .person, .gate1, what: "w", why: "Changed since Sam signed it", actions: [action])
        let actual = ViewerWindowUnit.taskConfirmation(action, of: task, inFolder: "P")
        #expect(actual.detail == nil, "clause 16.26: the action \(kind): expected no detail, got \(describe(actual.detail as Any))")
    }
}

// clear-clause: viewer-window#16.26
// clear-needs: app
@Test("viewer-window#16.26: example: in the running app, the sheets of Approve, Failed, Sign and Passed show what the clause says: the detail of a sign, and the steps of a hand check",
      .disabled("NOT RUN: needs app: open a demo CLEAR project, allowed to run its clear/bin/clear, whose Tasks list holds a Gate 1 task, a hand check of spec a, clause 1.1, whose path names the listed file specs/a/observed/1.5-11.md (holding \"## 1.1 pass\" then a line \"Seen: Its page.\"), a second hand check with no path whose clause has a NOT RUN test that gives steps, and a process delta changed since it was signed; click Approve… on the Gate 1 task: the sheet shows its title, text and command with Cancel and a green Approve, and Cancel closes it with the task as it was; click Failed… on a hand check: the note is empty, and Record Failure, in red, is disabled until something is typed; click Sign… on the process delta: under the text the sheet shows \"Changed since\", its signer and the day, in grey; click Passed… on the first hand check: under \"Steps\" the sheet shows \"The auditor's observation:\" and the lines \"Seen: Its page.\", and the note holds what the list gives, which is empty from CLEAR 0.8's command on, so that Record Pass is disabled until something is typed; the text of each hand check's sheet ends \"It also records, in UTC, when this sheet appeared and when you confirm it.\"; click Renew… on a renewal: the sheet shows with Renew in green; on the second, under \"Steps\", the steps of its NOT RUN test, one paragraph each; while the steps are read the sheet says \"Reading the steps…\"; for a hand check whose observation file holds an observation of 40 or more lines, click Passed…: under \"Steps\" the box is no taller than about 220 points (a little more than a third of a laptop screen), the lines scroll inside it when they are taller (scroll with the trackpad: the first and last lines come into view), the sheet's command, note field and the Cancel and Record Pass buttons all stay in view below it, and none is pushed off the sheet; a short observation, or the NOT RUN steps, shows a box only as tall as its text; drag across some of the steps with the mouse to select words and press ⌘C: the selection shows highlighted, and pasting it in another app (a text editor, the note field) gives those words; the text can't be changed by typing"))
func sheetInApp() {}
