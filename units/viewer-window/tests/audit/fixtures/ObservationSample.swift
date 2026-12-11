import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract

/// The auditor's observations and the hand check they belong to, as the Examples of viewer-window#15.19, #15.20, #16.19 and
/// #16.21 give them: the file `specs/a/observed/1.5-11.md`, the clause a#1.1 with disabled tests that have steps, and a hand
/// check of a#1.1 whose path names that file.
nonisolated enum ObservationSample {
    static let path = "specs/a/observed/1.5-11.md"
    static let text = "---\nbuild: 1.5 (11)\n---\n## 1.1 pass\nSteps: Opened the demo.\nSeen: Its page.\n\n## 1.12 fail\nSeen: Nothing.\n"

    /// The project's listed files: the Tasks sample's, and the observation file.
    static let files = TaskSample.files + [path]

    /// a#1.1's tests: t1 disabled with steps, t2 not disabled, t3 disabled with steps (viewer-window#16.19's Example).
    static let t1 = EvidenceTest(name: "a#1.1: one by hand", file: EvidenceSample.testFile, line: 12, function: "aOneByHand", needs: ["app"],
                                 isDisabled: true, comment: nil, steps: "Open the demo.")
    static let t2 = EvidenceTest(name: "a#1.1: two", file: EvidenceSample.testFile, line: 30, function: "aTwo", needs: [],
                                 isDisabled: false, comment: nil, steps: nil)
    static let t3 = EvidenceTest(name: "a#1.1: three by hand", file: EvidenceSample.otherTestFile, line: 5, function: "aThree", needs: ["app"],
                                 isDisabled: true, comment: nil, steps: "Close it.")

    static func index(tests: [EvidenceTest] = [t1, t2, t3]) -> EvidenceIndex {
        let clause = EvidenceClause(id: "1.1", statement: "THE Viewer SHALL show a thing.", tests: tests,
                                    result: EvidenceResult(outcome: .notRun, notes: ""))
        let specA = EvidenceSpec(name: "a", requirementsPath: "specs/a/requirements.md", tier: 2, units: ["u"], clauses: [clause],
                                 report: nil, evidenceFingerprint: "f1", gate2: .none)
        return EvidenceIndex(specs: [specA, EvidenceSample.specB], records: .read)
    }

    /// A hand check of a#1.1, with `path` as its path.
    static func handCheck(path: String? = ObservationSample.path, spec: String? = "a", clause: String? = "1.1") -> EvidenceTask {
        TaskSample.task("handcheck a 1.1", .person, .handCheck, what: "Hand check a#1.1", spec: spec, clause: clause, path: path,
                        actions: [TaskSample.pass, TaskSample.fail])
    }

    /// A reader that gives `index`, the sample files and `list`.
    static func reader(index: EvidenceIndex = ObservationSample.index(), list: EvidenceTaskList? = TaskSample.sampleList) -> FakeEvidence {
        let reader = EvidenceSample.reader(index: index)
        reader.setTasks(list)
        return reader
    }

    /// A project listing `files` (the observation file among them), whose observation file holds `text`.
    @MainActor
    static func project(evidence: FakeEvidence = ObservationSample.reader(), clear: FakeClear? = nil, text: String? = ObservationSample.text,
                        files: [String] = ObservationSample.files) async -> FullHarness {
        let h = await FullHarness.evidenceProject(files: files, evidence: evidence, clear: clear)
        if let text { h.reader.gate.set(h.fileURL(path), .success(text)) }
        return h
    }
}
