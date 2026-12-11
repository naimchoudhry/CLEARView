// clear-implements: viewer-window#15.20
// clear-implements: viewer-window#16.19
// clear-implements: viewer-window#16.21
import EvidenceContract
import Foundation
import MarkdownViewContract
import ProjectFilesContract
import ViewerWindowContract

/// The auditor's observations: a clause's observation shown in a tab, and the steps a hand check's sheet shows.
extension ViewerModel {
    @discardableResult func showObservation(_ clause: String, in path: String) -> Task<Void, Never> {
        observation(clause, in: path) { [weak self] target in self?.showInCurrentTab(target) ?? Task {} }
    }

    @discardableResult func openObservationInNewTab(_ clause: String, in path: String) -> Task<Void, Never> {
        observation(clause, in: path) { [weak self] target in self?.openInNewTab(target) ?? Task {} }
    }

    /// Reads the observation file at `path`, which the tree lists, then shows it as a link to it shows it (5.11), the
    /// find bar holding the clause's heading, or the clause when the file holds no observation of it (15.20).
    private func observation(_ clause: String, in path: String,
                             show: @escaping (EvidenceTarget) -> Task<Void, Never>) -> Task<Void, Never> {
        guard currentIndex != nil, case .file(let file)? = listedItem(path) else { return Task {} }
        let reader = reader
        return Task { [weak self] in
            let text = try? await reader.read(file.url)
            guard let self, !hasClosed, case .file? = listedItem(path) else { return }
            let heading = text.flatMap { ViewerObservations.observation(of: clause, in: $0)?.heading } ?? clause
            expandedFolders.formUnion(Self.folders(holding: path))
            await show(EvidenceTarget(item: .file(file), search: MarkdownFindSearch(query: heading))).value
        }
    }

    func taskSteps(_ task: EvidenceTask) async -> ViewerTaskSteps {
        guard case .open(let tree) = state, let clause = task.clause else { return .none }
        if let path = task.path, case .file(let file)? = listedItem(path),
           let text = try? await reader.read(file.url),
           let observation = ViewerObservations.observation(of: clause, in: text) {
            return .observation(observation.text)
        }
        guard let spec = task.spec else { return .none }
        let index: EvidenceIndex?
        if case .read(let read) = evidence {
            index = read
        } else {
            index = try? await evidenceReader.index(of: tree.root)
        }
        let tests = index?.specs.first { $0.name == spec }?.clauses.first { $0.id == clause }?.tests ?? []
        let steps = tests.filter(\.isDisabled).compactMap(\.steps)
        return steps.isEmpty ? .none : .tests(steps)
    }
}

/// The auditor's observation of a clause in an observation file (15.20).
enum ViewerObservations {
    /// The lines after the first that reads `## <clause> pass` or `## <clause> fail`, with nothing after it but spaces
    /// and tabs, up to the next that starts `## ` or the end, without the blank lines, those of nothing but spaces and
    /// tabs, at either end; nil when no line reads so.
    static func observation(of clause: String, in text: String) -> ViewerClauseObservation? {
        let lines = text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
        let headings = lines.map(withoutEndingSpace)
        guard let start = headings.firstIndex(where: { $0 == "## \(clause) pass" || $0 == "## \(clause) fail" }) else {
            return nil
        }
        var body = lines[(start + 1)...].prefix { !$0.hasPrefix("## ") }
        while let first = body.first, withoutEndingSpace(first).isEmpty {
            body = body.dropFirst()
        }
        while let last = body.last, withoutEndingSpace(last).isEmpty {
            body = body.dropLast()
        }
        return ViewerClauseObservation(heading: String(headings[start].dropFirst(3)), text: body.joined(separator: "\n"))
    }

    /// The line without the spaces and tabs at its end.
    private static func withoutEndingSpace(_ line: Substring) -> Substring {
        var line = line
        while let last = line.last, last == " " || last == "\t" {
            line = line.dropLast()
        }
        return line
    }
}
