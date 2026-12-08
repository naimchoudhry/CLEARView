import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import EvidenceContract

// Requirement 15, clause 15.15: the line above the Evidence list's specs that says why the index's records weren't
// read, through the entry point's `evidenceRecordsNote`. Where the line stands, that a heading can't be selected, and
// that an index with no specs shows none are for a hand check (the entry point takes only the records).

// clear-clause: viewer-window#15.15
@Test("viewer-window#15.15: example: records that were read give no line, and each reason they weren't gives its words, tone and help tag")
func recordsNoteExample() {
    let read = ViewerWindowUnit.evidenceRecordsNote(.read)
    #expect(read == nil, "clause 15.15: .read: expected nil, got \(describe(read))")

    let cases: [(EvidenceRecords, ViewerEvidenceLabel)] = [
        (.noRepository, ViewerEvidenceLabel(text: "No git repository", help: "The opened folder holds no .git, so the list shows no reports or approvals", tone: .quiet)),
        (.noRecordsBranch, ViewerEvidenceLabel(text: "No clear-records branch", help: "The repository has no clear-records branch, so the list shows no reports or approvals", tone: .quiet)),
        (.unreadable("A git object on clear-records is damaged."), ViewerEvidenceLabel(text: "Can't read clear-records", help: "A git object on clear-records is damaged.", tone: .warning)),
    ]
    for (records, expected) in cases {
        let got = ViewerWindowUnit.evidenceRecordsNote(records)
        #expect(got == expected, "clause 15.15: \(records): expected \(describe(expected)), got \(describe(got))")
    }
}

// clear-clause: viewer-window#15.15
@Test("viewer-window#15.15: only an unreadable branch is orange; the others are in the secondary colour")
func recordsNoteTones() {
    #expect(ViewerWindowUnit.evidenceRecordsNote(.noRepository)?.tone == .quiet, "clause 15.15: .noRepository: expected .quiet, got \(describe(ViewerWindowUnit.evidenceRecordsNote(.noRepository)?.tone))")
    #expect(ViewerWindowUnit.evidenceRecordsNote(.noRecordsBranch)?.tone == .quiet, "clause 15.15: .noRecordsBranch: expected .quiet, got \(describe(ViewerWindowUnit.evidenceRecordsNote(.noRecordsBranch)?.tone))")
    #expect(ViewerWindowUnit.evidenceRecordsNote(.unreadable("x"))?.tone == .warning, "clause 15.15: .unreadable: expected .warning, got \(describe(ViewerWindowUnit.evidenceRecordsNote(.unreadable("x"))?.tone))")
}

// clear-clause: viewer-window#15.15
@Test("viewer-window#15.15: property: an unreadable branch's help tag is the reader's reason exactly as it gives it, whatever it holds")
func recordsNoteReasonProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 1515)
    let pieces = ["a", "Z", " ", "\n", "é", "日本", "“", "'", "%", "\\", "clear-records", ".", "🙂", "\t"]
    for round in 0..<100 {
        let reason = (0..<Int.random(in: 0...12, using: &rng)).map { _ in pieces.randomElement(using: &rng)! }.joined()
        let got = ViewerWindowUnit.evidenceRecordsNote(.unreadable(reason))
        let expected = ViewerEvidenceLabel(text: "Can't read clear-records", help: reason, tone: .warning)
        #expect(got == expected, "clause 15.15: round \(round), reason \(reason.debugDescription): expected \(describe(expected)), got \(describe(got)) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#15.15
// clear-needs: app
@Test("viewer-window#15.15: in the running app a copy of a CLEAR project without its .git folder shows No git repository above its specs, and No report on each clause",
      .disabled("NOT RUN: needs app: open a copy of a CLEAR project with its .git folder removed and choose Evidence: the line \"No git repository\" in grey stands above the first spec, can't be selected, opened or reached with the arrow keys, and each clause shows \"No report\"; an index with no specs shows no such line"))
func recordsNoteInRunningApp() {}
