import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import EvidenceContract

// Requirement 15: how a row of the Evidence list words and colours a state (15.2 to 15.5), through the entry point's
// `evidenceGate2Label`, `evidenceResultLabel`, `evidenceFlag` and `evidenceTestNote`. What the rows look like (symbols,
// colours drawn, the clause's statement cut to a line) is for a hand check.

private let sam = EvidenceApproval(ticket: "CV-10", by: "Sam", at: "2026-12-08T11:02:25Z", evidenceFingerprint: "abc")

private func clause(_ outcome: EvidenceOutcome?, notes: String = "", tests: [EvidenceTest] = []) -> EvidenceClause {
    EvidenceClause(id: "1.1", statement: "s", tests: tests, result: outcome.map { EvidenceResult(outcome: $0, notes: notes) })
}

// MARK: 15.2

// clear-clause: viewer-window#15.2
@Test("viewer-window#15.2: a spec's Gate 2 state reads current, lapsed, none, or nothing for a Tier 3 spec, with a help tag naming the approval")
func evGate2Labels() {
    let current = ViewerWindowUnit.evidenceGate2Label(.current(sam))
    let expectedCurrent = ViewerEvidenceLabel(text: "Gate 2 current", help: "Approved as evidence for CV-10 by Sam on 2026-12-08", tone: .good)
    #expect(current == expectedCurrent, "clause 15.2: .current: expected \(describe(expectedCurrent)), got \(describe(current))")
    let lapsed = ViewerWindowUnit.evidenceGate2Label(.lapsed(sam))
    let expectedLapsed = ViewerEvidenceLabel(text: "Gate 2 lapsed", help: "Approved as evidence for CV-10 by Sam on 2026-12-08. The evidence has changed since.", tone: .warning)
    #expect(lapsed == expectedLapsed, "clause 15.2: .lapsed: expected \(describe(expectedLapsed)), got \(describe(lapsed))")
    let none = ViewerWindowUnit.evidenceGate2Label(.none)
    let expectedNone = ViewerEvidenceLabel(text: "No Gate 2 approval", help: "clear-records holds no Gate 2 approval for this spec", tone: .quiet)
    #expect(none == expectedNone, "clause 15.2: .none: expected \(describe(expectedNone)), got \(describe(none))")
    let tier3 = ViewerWindowUnit.evidenceGate2Label(.notApplicable)
    #expect(tier3 == nil, "clause 15.2: .notApplicable: expected nil, got \(describe(tier3))")
}

// clear-clause: viewer-window#15.2
@Test("viewer-window#15.2: property: an approval's ticket, person and day are in the help tag, and lapsed adds that the evidence has changed")
func evGate2Property() {
    var rng = SplitMix64.fromEnvironment(offset: 152)
    for round in 0..<100 {
        let approval = EvidenceSample.randomApproval(&rng)
        let day = String(approval.at.prefix(10))
        let base = "Approved as evidence for \(approval.ticket) by \(approval.by) on \(day)"
        let current = ViewerWindowUnit.evidenceGate2Label(.current(approval))
        #expect(current == ViewerEvidenceLabel(text: "Gate 2 current", help: base, tone: .good), "clause 15.2: round \(round), \(approval.at): .current: expected \"Gate 2 current\", .good, help \"\(base)\"; got \(describe(current)) \(seedNote(rng))")
        let lapsed = ViewerWindowUnit.evidenceGate2Label(.lapsed(approval))
        #expect(lapsed == ViewerEvidenceLabel(text: "Gate 2 lapsed", help: base + ". The evidence has changed since.", tone: .warning), "clause 15.2: round \(round), \(approval.at): .lapsed: expected \"Gate 2 lapsed\", .warning, help \"\(base). The evidence has changed since.\"; got \(describe(lapsed)) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#15.2
// clear-needs: app
@Test("viewer-window#15.2: in the running app each spec shows its Gate 2 state with its symbol and colour, and help shows none",
      .disabled("NOT RUN: needs app: with the CLEARView project open and Evidence shown, viewer-window shows its Gate 2 state beside its name with a green checkmark (current), an orange exclamation mark (lapsed) or the secondary colour (none); hovering it shows a help tag naming the ticket, the person and the day; help, a Tier 3 spec, shows no state"))
func evGate2InRunningApp() {}

// MARK: 15.3

// clear-clause: viewer-window#15.3
@Test("viewer-window#15.3: a clause's result reads PASS, FAIL, NOT RUN, BACKLOG, the other result as written, or No report, with the notes as its help tag")
func evResultLabels() {
    let notes = "checked by hand by Sam on 2026-12-08 (needs app)"
    let cases: [(EvidenceOutcome, String, ViewerEvidenceTone)] = [(.pass, "PASS", .good), (.fail, "FAIL", .bad), (.notRun, "NOT RUN", .warning),
                                                                  (.backlog, "BACKLOG", .quiet), (.other("SKIPPED"), "SKIPPED", .quiet)]
    for (outcome, text, tone) in cases {
        let actual = ViewerWindowUnit.evidenceResultLabel(clause(outcome, notes: notes))
        let expected = ViewerEvidenceLabel(text: text, help: notes, tone: tone)
        #expect(actual == expected, "clause 15.3: \(outcome): expected \(describe(expected)), got \(describe(actual))")
    }
    let none = ViewerWindowUnit.evidenceResultLabel(clause(nil))
    let expectedNone = ViewerEvidenceLabel(text: "No report", help: "No report on clear-records lists this clause", tone: .quiet)
    #expect(none == expectedNone, "clause 15.3: no result: expected \(describe(expectedNone)), got \(describe(none))")
}

// clear-clause: viewer-window#15.3
@Test("viewer-window#15.3: property: any other result shows as written in the secondary colour, and every result's notes are its help tag")
func evResultProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 153)
    for round in 0..<100 {
        let word = EvidenceSample.randomWord(&rng, letters: "ABCDEFGHIJKLMNOPQRSTUVWXYZ _-")
        let notes = EvidenceSample.randomWord(&rng) + " " + EvidenceSample.randomWord(&rng)
        let other = ViewerWindowUnit.evidenceResultLabel(clause(.other(word), notes: notes))
        #expect(other == ViewerEvidenceLabel(text: word, help: notes, tone: .quiet), "clause 15.3: round \(round): .other(\"\(word)\"): expected the text as written, .quiet, help \"\(notes)\"; got \(describe(other)) \(seedNote(rng))")
        for outcome in [EvidenceOutcome.pass, .fail, .notRun, .backlog] {
            let label = ViewerWindowUnit.evidenceResultLabel(clause(outcome, notes: notes))
            #expect(label.help == notes, "clause 15.3: round \(round): \(outcome): expected the notes \"\(notes)\" as the help tag, got \"\(label.help)\" \(seedNote(rng))")
        }
    }
}

// clear-clause: viewer-window#15.3
// clear-needs: app
@Test("viewer-window#15.3: in the running app each clause row shows its ID, the start of its statement and its result in its colour",
      .disabled("NOT RUN: needs app: with Evidence shown and a spec open, each clause row shows its ID, then its statement cut to one line, then its result: PASS in green, FAIL in red, NOT RUN in orange, anything else in the secondary colour, or No report in the secondary colour; hovering the result shows its notes"))
func evResultInRunningApp() {}

// MARK: 15.4

// clear-clause: viewer-window#15.4
@Test("viewer-window#15.4: a clause no test is tagged with is flagged No tests, and one with a test isn't")
func evFlag() {
    let flag = ViewerWindowUnit.evidenceFlag(clause(.pass))
    let expected = ViewerEvidenceLabel(text: "No tests", help: "No audit test is tagged with this clause", tone: .warning)
    #expect(flag == expected, "clause 15.4: a clause with no tests: expected \(describe(expected)), got \(describe(flag))")
    let tested = ViewerWindowUnit.evidenceFlag(clause(.pass, tests: [EvidenceSample.t1]))
    #expect(tested == nil, "clause 15.4: a clause with a test: expected nil, got \(describe(tested))")
}

// clear-clause: viewer-window#15.4
@Test("viewer-window#15.4: property: a clause is flagged exactly when it has no tests, whatever its result")
func evFlagProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 154)
    let flag = ViewerEvidenceLabel(text: "No tests", help: "No audit test is tagged with this clause", tone: .warning)
    for round in 0..<100 {
        let tests = (0..<Int.random(in: 0...3, using: &rng)).map { _ in EvidenceSample.randomTest(&rng) }
        let outcomes: [EvidenceOutcome?] = [nil, .pass, .fail, .notRun, .backlog, .other("x")]
        let c = clause(outcomes.randomElement(using: &rng)!, tests: tests)
        let actual = ViewerWindowUnit.evidenceFlag(c)
        #expect(actual == (tests.isEmpty ? flag : nil), "clause 15.4: round \(round): \(tests.count) test(s): expected \(tests.isEmpty ? "the No tests flag" : "nil"), got \(describe(actual)) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#15.4
// clear-needs: app
@Test("viewer-window#15.4: in the running app a clause no test cites shows an orange triangle and No tests",
      .disabled("NOT RUN: needs app: in a demo CLEAR project with a clause that no audit test cites, with Evidence shown and its spec open, the clause's row shows an orange warning triangle and \"No tests\" beside its result; hovering shows \"No audit test is tagged with this clause\""))
func evFlagInRunningApp() {}

// MARK: 15.5

// clear-clause: viewer-window#15.5
@Test("viewer-window#15.5: a disabled test's note is what it needs in name order, or Not run, and an enabled test has none")
func evTestNote() {
    let both = EvidenceTest(name: "n", file: "f", line: 1, function: nil, needs: ["display", "app"], isDisabled: true, comment: nil)
    #expect(ViewerWindowUnit.evidenceTestNote(both) == "Needs app, display", "clause 15.5: a disabled test needing {display, app}: expected \"Needs app, display\", got \(describe(ViewerWindowUnit.evidenceTestNote(both)))")
    let neither = EvidenceTest(name: "n", file: "f", line: 1, function: nil, needs: [], isDisabled: true, comment: nil)
    #expect(ViewerWindowUnit.evidenceTestNote(neither) == "Not run", "clause 15.5: a disabled test needing nothing: expected \"Not run\", got \(describe(ViewerWindowUnit.evidenceTestNote(neither)))")
    let enabled = EvidenceTest(name: "n", file: "f", line: 1, function: nil, needs: [], isDisabled: false, comment: nil)
    #expect(ViewerWindowUnit.evidenceTestNote(enabled) == nil, "clause 15.5: a test that isn't disabled: expected nil, got \(describe(ViewerWindowUnit.evidenceTestNote(enabled)))")
    let enabledNeeding = EvidenceTest(name: "n", file: "f", line: 1, function: nil, needs: ["app"], isDisabled: false, comment: nil)
    #expect(ViewerWindowUnit.evidenceTestNote(enabledNeeding) == nil, "clause 15.5: an enabled test that names a need: expected nil, got \(describe(ViewerWindowUnit.evidenceTestNote(enabledNeeding)))")
}

// clear-clause: viewer-window#15.5
@Test("viewer-window#15.5: property: a disabled test's needs are listed in name order after Needs, whatever the set")
func evTestNoteProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 155)
    for round in 0..<100 {
        let test = EvidenceSample.randomTest(&rng, disabled: true)
        let expected = test.needs.isEmpty ? "Not run" : "Needs " + test.needs.sorted().joined(separator: ", ")
        let actual = ViewerWindowUnit.evidenceTestNote(test)
        #expect(actual == expected, "clause 15.5: round \(round), needs \(test.needs.sorted()): expected \"\(expected)\", got \(describe(actual)) \(seedNote(rng))")
        let enabled = EvidenceSample.randomTest(&rng, disabled: false)
        #expect(ViewerWindowUnit.evidenceTestNote(enabled) == nil, "clause 15.5: round \(round), needs \(enabled.needs.sorted()): an enabled test: expected nil, got \(describe(ViewerWindowUnit.evidenceTestNote(enabled))) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#15.5
// clear-needs: app
@Test("viewer-window#15.5: in the running app a test's row shows its comment under its name, and the tests of viewer-window#5.14 show Needs app",
      .disabled("NOT RUN: needs app: with the CLEARView project open, Evidence shown, viewer-window and its clause 5.14 open: each test row shows its name and, under it in the secondary colour, its comment when it has one; the tests of 5.14 each show \"Needs app\" under their names"))
func evTestNoteInRunningApp() {}
