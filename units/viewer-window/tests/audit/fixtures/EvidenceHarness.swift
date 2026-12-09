import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract
import MarkdownViewContract

/// Helpers for the Evidence section's tests (viewer-window, Requirement 15).
extension FullHarness {
    /// A harness whose model reads `evidence`, with `/tmp/P` open listing `files`, which include `clear/rules.md`.
    @MainActor
    static func evidenceProject(files: [String] = EvidenceSample.files, evidence: FakeEvidence = EvidenceSample.reader(),
                                markdownStudioInstalled: Bool = true, xcodeInstalled: Bool = true,
                                clear: FakeClear? = nil) async -> FullHarness {
        let h = FullHarness(markdownStudioInstalled: markdownStudioInstalled, evidence: evidence, xcodeInstalled: xcodeInstalled,
                            clear: clear)
        await h.openFolder(url("/tmp/P"), files: files)
        return h
    }

    /// Chooses the Evidence section and waits until the model shows the index it read.
    @MainActor
    @discardableResult
    func chooseEvidence(clause: String) async -> Bool {
        model.sidebarMode = .evidence
        return await waitUntil(clause: clause, "the sidebar shows Evidence with an index read; evidence is \(describe(model.evidence)), mode \(model.sidebarMode)") {
            if case .read = model.evidence { return model.sidebarMode == .evidence }
            return false
        }
    }

    /// Waits until the evidence reader was asked for the index `count` times.
    @MainActor
    @discardableResult
    func waitIndexReadings(_ count: Int, clause: String) async -> Bool {
        await waitUntil(clause: clause, "the evidence reader was asked for the index \(count) time(s); asked \(evidence.indexReadings)") {
            evidence.indexReadings >= count
        }
    }

    /// The opened folder's evidence file page, as the reader gives it for `path`.
    func evidencePage(_ path: String = EvidenceSample.testFile) -> ViewerDetail {
        .evidenceFile(EvidenceSample.file(path))
    }

    /// Whether the current tab shows an evidence file's page for `path`.
    var shownEvidencePath: String? {
        if case .evidenceFile(let file) = model.detail { return file.path }
        return nil
    }
}
