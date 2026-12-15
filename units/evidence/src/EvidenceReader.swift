// clear-implements: evidence#1.1
// clear-implements: evidence#1.2
// clear-implements: evidence#1.4
// clear-implements: evidence#2.3
// clear-implements: evidence#2.4
// clear-implements: evidence#3.2
// clear-implements: evidence#4.1
// clear-implements: evidence#5.1
// clear-implements: evidence#6.4
// clear-implements: evidence#6.5
// clear-implements: evidence#8.1
// clear-implements: evidence#9.1
import EvidenceContract
import Foundation

/// Reads a CLEAR project's evidence off the main actor, only reading files (evidence#5.1).
nonisolated struct EvidenceReader: EvidenceReading {
    func index(of folder: URL) async throws(EvidenceError) -> EvidenceIndex {
        try await Self.indexOffTheMainActor(folder)
    }

    func file(_ relativePath: String, in folder: URL) async throws(EvidenceError) -> EvidenceFile {
        try await Self.fileOffTheMainActor(relativePath, folder)
    }

    func tasks(of folder: URL) async throws(EvidenceError) -> EvidenceTaskList? {
        try await Self.tasksOffTheMainActor(folder)
    }

    func capabilities(status: Int32, output: String) -> EvidenceCapabilities {
        Capabilities.read(status: status, output: output)
    }

    func worktrees(of folder: URL) async -> [EvidenceWorktree] {
        await Self.worktreesOffTheMainActor(folder)
    }

    @concurrent private static func worktreesOffTheMainActor(_ url: URL) async -> [EvidenceWorktree] {
        GitWorktrees.read(in: url)
    }

    @concurrent private static func tasksOffTheMainActor(_ url: URL) async throws(EvidenceError) -> EvidenceTaskList? {
        try TasksList.read(in: ProjectFolder(url: url))
    }

    func holdsRepository(_ folder: URL) async -> Bool {
        await Self.holdsRepositoryOffTheMainActor(folder)
    }

    /// Looks for `.git` in the folder itself only, as `GitRepository.commonDirectory(in:)` does before reading records
    /// (evidence#2.1, #6.4); what it names isn't read.
    @concurrent private static func holdsRepositoryOffTheMainActor(_ url: URL) async -> Bool {
        FileManager.default.fileExists(atPath: url.appending(path: ".git").path(percentEncoded: false))
    }

    @concurrent private static func indexOffTheMainActor(_ url: URL) async throws(EvidenceError) -> EvidenceIndex {
        let folder = ProjectFolder(url: url)
        guard folder.isFile("clear/rules.md") else { throw .notACLEARProject }
        var texts: [(name: String, folder: String, text: SpecText)] = []
        for spec in folder.specFolders() {
            let path = "\(spec.path)/requirements.md"
            do {
                texts.append((spec.name, spec.path, SpecText(String(decoding: try folder.data(path), as: UTF8.self))))
            } catch {
                throw .unreadable("\(path) can't be read.")
            }
        }
        let records = Records.read(folder: url, specs: texts.map(\.name))
        var unitTests: [String: [TaggedTest]] = [:]
        var specs: [EvidenceSpec] = []
        for (name, path, text) in texts {
            var units: [String] = []
            for unit in text.units where !units.contains(unit) {
                units.append(unit)
            }
            var tests: [String: [EvidenceTest]] = [:]
            for unit in units {
                if unitTests[unit] == nil {
                    unitTests[unit] = try AuditTests.tests(of: unit, in: folder)
                }
                for tagged in unitTests[unit] ?? [] {
                    var cited: Set<String> = []
                    for ref in tagged.refs where ref.spec == name && cited.insert(ref.id).inserted {
                        tests[ref.id, default: []].append(tagged.test)
                    }
                }
            }
            let report = records.reports[name]
            let clauses = text.clauses.filter { !$0.isTombstone }.map { clause in
                EvidenceClause(id: clause.id, statement: clause.statement,
                               tests: (tests[clause.id] ?? []).sorted(by: Self.inFileOrder),
                               result: report?.results[clause.id])
            }
            let fingerprint = try EvidenceFingerprint.of(spec: name, units: text.units, in: folder)
            specs.append(EvidenceSpec(name: name, requirementsPath: "\(path)/requirements.md", tier: text.tier,
                                      units: text.units, clauses: clauses, report: report?.report,
                                      evidenceFingerprint: fingerprint,
                                      gate2: gate2(tier: text.tier, approval: records.approvals[name],
                                                   fingerprint: fingerprint)))
        }
        return EvidenceIndex(specs: specs, records: records.state)
    }

    /// Gate 2 is for Tiers 0 to 2; an approval is current while it records the evidence as it is (evidence#2.4, #3.2).
    private static func gate2(tier: Int, approval: EvidenceApproval?, fingerprint: String) -> EvidenceGate2 {
        guard tier <= 2 else { return .notApplicable }
        guard let approval else { return .none }
        return approval.evidenceFingerprint == fingerprint ? .current(approval) : .lapsed(approval)
    }

    /// By their files' paths, then their lines (evidence#1.2).
    private static func inFileOrder(_ lhs: EvidenceTest, _ rhs: EvidenceTest) -> Bool {
        lhs.file == rhs.file ? lhs.line < rhs.line : Paths.byBytes(lhs.file, rhs.file)
    }

    @concurrent private static func fileOffTheMainActor(_ relativePath: String, _ url: URL) async throws(EvidenceError)
        -> EvidenceFile {
        guard let audit = EvidenceUses.auditFolder(of: relativePath) else { throw .notAnEvidenceFile }
        let folder = ProjectFolder(url: url)
        let data: Data
        do {
            data = try folder.data(relativePath)
        } catch {
            throw .unreadable(folder.isFile(relativePath) ? "\(relativePath) can't be read."
                : "\(relativePath) doesn't exist.")
        }
        let text = String(decoding: data, as: UTF8.self)
        return EvidenceFile(path: relativePath, text: text,
                            uses: EvidenceUses.uses(of: relativePath, text: text, audit: audit, in: folder))
    }
}
