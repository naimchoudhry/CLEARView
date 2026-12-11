import Foundation
import ViewerWindowContract
import EvidenceContract

/// Slow, obviously correct readings of Requirement 16's rules, written from the clauses alone.
nonisolated enum TaskOracle {
    /// 16.20's sections, in their order: each kind's title and the kind it holds. Every other kind goes under "Other".
    static let sections: [(title: String, kind: EvidenceTaskKind?)] = [
        ("Gate 1", .gate1), ("Gate 2", .gate2), ("Hand checks", .handCheck), ("To sign", .processDelta),
        ("Reports", .report), ("Observations", .observe), ("Findings", .findings), ("Backlog", .backlog), ("Other", nil),
    ]

    /// 16.20: a section for each kind that has tasks, in the clause's order, each holding its tasks in the list's order.
    static func groups(_ list: EvidenceTaskList) -> [(title: String, tasks: [EvidenceTask])] {
        func known(_ kind: EvidenceTaskKind) -> Bool { if case .other = kind { false } else { true } }
        var out: [(title: String, tasks: [EvidenceTask])] = []
        for (title, kind) in sections {
            let tasks = list.tasks.filter { task in kind.map { task.kind == $0 } ?? !known(task.kind) }
            if !tasks.isEmpty { out.append((title, tasks)) }
        }
        return out
    }

    /// 16.18: a task's title is its subject, or its what when it has no subject or one holding nothing but white space.
    static func title(_ task: EvidenceTask) -> String {
        if let subject = task.subject, subject.contains(where: { !$0.isWhitespace }) { return subject }
        return task.what
    }

    /// 16.18's symbols.
    static func symbol(_ kind: EvidenceTaskKind) -> String {
        switch kind {
        case .gate1: "checkmark.seal"
        case .gate2: "checkmark.diamond"
        case .handCheck: "hand.point.up.left"
        case .processDelta: "signature"
        case .report: "doc.text.magnifyingglass"
        case .observe: "eye"
        case .findings: "exclamationmark.bubble"
        case .backlog: "tray"
        case .other: "circle"
        }
    }

    /// 16.5: what a click on `task` shows, given the files the tree lists.
    enum Shown: Equatable {
        /// A spec's `requirements.md` at a clause: the find bar holds "[clause]"; the sidebar stays.
        case clause(file: String, find: String)
        /// A listed file or folder, as a link to it shows it.
        case path(String)
        /// A spec in the Evidence list: the sidebar moves to Evidence, the spec's row opens.
        case spec(name: String, file: String)
        case nothing
    }

    static func shown(_ task: EvidenceTask, listed: Set<String>) -> Shown {
        if let spec = task.spec, let clause = task.clause { return .clause(file: "specs/\(spec)/requirements.md", find: "[\(clause)]") }
        if let path = task.path, listed.contains(path) { return .path(path) }
        if let spec = task.spec { return .spec(name: spec, file: "specs/\(spec)/requirements.md") }
        return .nothing
    }
}
