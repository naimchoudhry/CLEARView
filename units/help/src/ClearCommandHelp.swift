// clear-implements: help#5.2
// clear-implements: help#5.4
import HelpContract
import SwiftUI

/// The CLEAR Command window's content: what a CLEAR project's `clear/bin/clear` is, how to run it, a table of its
/// subcommands as CLEAR 0.8 names them, each linked to its details: what it does, what it changes, and its options,
/// written as Markdown for the Markdown view.
nonisolated enum ClearCommandHelp {
    /// What running a subcommand changes, from nothing to a record that is never rewritten.
    enum Impact {
        case readsOnly
        case runsTests
        case writesTodo
        case writesReport
        case makesSandbox
        case writesPersonRecord
        case writesQualification

        var title: String {
            switch self {
            case .readsOnly: "Reads only"
            case .runsTests: "Builds and tests, writes no record"
            case .writesTodo: "Writes clear/todo.json"
            case .writesReport: "Writes a report record"
            case .makesSandbox: "Makes a sandbox folder"
            case .writesPersonRecord: "Writes your record, kept for good"
            case .writesQualification: "Writes a qualification record"
            }
        }

        /// A marker that says at a glance how far its effect reaches.
        var marker: String {
            switch self {
            case .readsOnly: "👁️"
            case .runsTests: "🔨"
            case .makesSandbox: "📦"
            case .writesTodo, .writesReport, .writesQualification: "📝"
            case .writesPersonRecord: "✍️"
            }
        }
    }

    struct Option: Hashable {
        let name: String
        let text: String
    }

    /// One subcommand: its name as `capabilities` lists it, its usage after `clear/bin/clear`, and its details.
    struct Subcommand: Identifiable {
        var id: String { name }
        let name: String
        let usage: String
        /// One line, for the summary table.
        let summary: String
        /// What it does, in full.
        let details: String
        let impact: Impact
        /// What it changes, in words.
        let impactDetails: String
        let runBy: String
        /// Two hours for the runs that build and test, ten minutes for the rest (`CLEAR_TIME_LIMIT` overrides).
        let longRun: Bool
        let options: [Option]
        let example: String
        let exampleNote: String
    }

    struct Group: Identifiable {
        var id: String { title }
        let title: String
        let subcommands: [Subcommand]
    }

    static let baseOption = Option(name: "--base REF",
                                   text: "The commit to compare with: a branch, tag or commit. Without it, `main`. A "
                                       + "name that isn't a commit stops the command before it does anything.")

    static let groups: [Group] = [
        Group(title: "Where things stand", subcommands: [
            Subcommand(
                name: "status", usage: "status [spec]",
                summary: "Each spec's state, and what its release waits for.",
                details: "Judges each spec on its reports on the `clear-records` branch, worked out again from the files "
                    + "in front of it: CURRENT (the latest report matches the spec's five fingerprints and passes), "
                    + "STALE (something it covers changed since), BLOCKED (a run on the same fingerprints failed a "
                    + "test) or UNCERTIFIED (no report yet). For each spec it says what the release waits for: the "
                    + "auditor's observations, a person's hand checks, or nothing. Run it at the start of a session, "
                    + "before relying on a spec.",
                impact: .readsOnly, impactDetails: "Reads the specs, the code and `clear-records`; changes nothing.",
                runBy: "Anyone", longRun: false,
                options: [Option(name: "spec", text: "Only this spec, such as `help`. Without it, every spec.")],
                example: "clear/bin/clear status viewer-window",
                exampleNote: "Shows whether viewer-window is current and which clauses still wait for a check."),
            Subcommand(
                name: "todo", usage: "todo [--base REF]",
                summary: "What remains to be done, for you and for an agent.",
                details: "Lists what remains, worked out as `status` and `check-pr` work it out: the person's tasks "
                    + "(Gate approvals, hand checks, process deltas to sign) and an agent's (reports to run, findings "
                    + "to answer, observations to make, backlog), each with the `clear/bin/clear` arguments that carry "
                    + "it out. It prints the list and writes it to `clear/todo.json`, which CLEARView's Tasks section "
                    + "shows. Run it again after a change: the Tasks section says when the list may be out of date.",
                impact: .writesTodo,
                impactDetails: "Writes `clear/todo.json`, which git ignores; nothing else changes.",
                runBy: "Anyone; CLEARView's Refresh runs it", longRun: false,
                options: [Option(name: "--base REF", text: "The release base that hand checks and approvals are "
                    + "counted from. Without it, `main`.")],
                example: "clear/bin/clear todo",
                exampleNote: "Brings the Tasks section up to date."),
            Subcommand(
                name: "ledger", usage: "ledger <spec>",
                summary: "The spec's deltas, in order, with their approvals.",
                details: "Builds the spec's ledger from its delta files and the approval records: each change to its "
                    + "clauses, numbered in the order it was merged, with its kind (add, supersede, clarify, retire, "
                    + "move), the clauses it touched and who approved it at each gate.",
                impact: .readsOnly, impactDetails: "Reads the deltas and `clear-records`; changes nothing.",
                runBy: "Anyone", longRun: false,
                options: [Option(name: "spec", text: "The spec whose ledger to show. Required.")],
                example: "clear/bin/clear ledger help",
                exampleNote: "Lists every delta of the help spec, from CV-5 on."),
            Subcommand(
                name: "radius", usage: "radius <spec>",
                summary: "What a change to the spec can reach.",
                details: "Lists the units that implement the spec, and the units and app files that use their "
                    + "contracts. A delta states its expected radius in words; this shows the actual one, for the "
                    + "people at the gates to compare.",
                impact: .readsOnly, impactDetails: "Reads the code's tags and imports; changes nothing.",
                runBy: "Anyone, at Gate 1 and Gate 2", longRun: false,
                options: [Option(name: "spec", text: "The spec whose radius to show. Required.")],
                example: "clear/bin/clear radius view-options",
                exampleNote: "Shows the view-options unit and everything that uses its contract."),
            Subcommand(
                name: "fingerprint", usage: "fingerprint <spec>",
                summary: "The spec's five fingerprints.",
                details: "Prints the hashes that a report is filed under: the spec (its requirements and deltas), its "
                    + "contracts, its evidence, its units' code, and the environment (toolchain and pinned command "
                    + "version). A report counts only while all five still match; any change makes the spec STALE.",
                impact: .readsOnly, impactDetails: "Hashes files; changes nothing.",
                runBy: "Anyone; the auditor and the command itself", longRun: false,
                options: [Option(name: "spec", text: "The spec to fingerprint. Required.")],
                example: "clear/bin/clear fingerprint markdown-view",
                exampleNote: "Shows why markdown-view's report is, or isn't, still current."),
            Subcommand(
                name: "capabilities", usage: "capabilities",
                summary: "What the command offers, as JSON.",
                details: "Prints, as JSON with a format number, the CLEAR version, the command's own version, its "
                    + "subcommands and its checks, and which checks only report. Tools outside the repository use "
                    + "only what it lists: CLEARView runs it to show this page's list and before running a task.",
                impact: .readsOnly, impactDetails: "Prints only.",
                runBy: "Tools such as CLEARView", longRun: false,
                options: [],
                example: "clear/bin/clear capabilities",
                exampleNote: "Prints `{\"format\": 1, \"clear\": \"0.5\", …}`."),
        ]),
        Group(title: "Checking a change", subcommands: [
            Subcommand(
                name: "check-pr", usage: "check-pr [--base REF] [--own]",
                summary: "Every check on a change, before it merges.",
                details: "Runs every check in order (clause IDs, deltas, tags, roles, provenance, docs, hygiene, the "
                    + "command's interface, the evidence of the specs the change touches on a fresh seed, process, "
                    + "and approvals) on the change from the base to HEAD, and prints a summary. There is no CI, so "
                    + "run it before every merge. When the change edits the command itself, the base's copy of the "
                    + "command runs the checks, so a change can't choose the checks that judge it.",
                impact: .runsTests,
                impactDetails: "Builds the code and runs the evidence; writes no record. A failed check exits non-zero "
                    + "and names the clause, file or commit at fault.",
                runBy: "Anyone, before a merge", longRun: true,
                options: [baseOption,
                          Option(name: "--own", text: "Run the change's own copy of the command instead of the "
                              + "base's, to try a change to the command. Its verdict doesn't stand for the merge.")],
                example: "clear/bin/clear check-pr --base main",
                exampleNote: "Checks everything on this branch since main."),
            Subcommand(
                name: "ids", usage: "ids [--base REF]",
                summary: "Clause IDs are unique and changed only by deltas.",
                details: "Checks the clause IDs against the base: no ID is used twice, none is removed without a "
                    + "tombstone (SUPERSEDED, RETIRED or MOVED), and no clause's text changed without a delta that "
                    + "names it.",
                impact: .readsOnly, impactDetails: "Reads the specs at HEAD and at the base; changes nothing.",
                runBy: "The drafter, and check-pr", longRun: false,
                options: [baseOption],
                example: "clear/bin/clear ids",
                exampleNote: "Flags a clause edited in place, which needs a supersede or clarify delta."),
            Subcommand(
                name: "tags", usage: "tags",
                summary: "Code tags cite live clauses.",
                details: "Checks the tags in the code and evidence: every `clear-implements` and `clear-clause` names "
                    + "a live clause, there is one clause per `clear-implements` line, every source file carries at "
                    + "least one, and `clear-needs` names only needs the runner knows (display, network, app).",
                impact: .readsOnly, impactDetails: "Reads the code; changes nothing.",
                runBy: "The builder, and check-pr", longRun: false,
                options: [],
                example: "clear/bin/clear tags",
                exampleNote: "Flags a tag that still cites a superseded clause."),
            Subcommand(
                name: "examples", usage: "examples <spec>",
                summary: "A delta's Examples agree with the other clauses.",
                details: "Runs each Example in the spec's deltas through the oracles and property tests the spec already "
                    + "has, and lists any Example that another clause rejects, so a contradiction is caught before "
                    + "Gate 1 instead of in the evidence.",
                impact: .readsOnly, impactDetails: "Runs the spec's oracles; writes nothing.",
                runBy: "The drafter, before Gate 1", longRun: false,
                options: [Option(name: "spec", text: "The spec whose Examples to check. Required.")],
                example: "clear/bin/clear examples help",
                exampleNote: "Lists any Example in help's deltas that another clause contradicts."),
            Subcommand(
                name: "selftest", usage: "selftest [--keep]",
                summary: "Tests the command itself.",
                details: "Works in a clone of the repository that it makes and then removes. It shows that each check "
                    + "passes a good change and rejects a bad one (such as a builder's edit to evidence, or a tag "
                    + "citing a tombstone), that each subcommand `capabilities` lists runs, and that a run past its "
                    + "time limit or stopped part way leaves nothing running. Every change to the command must pass it.",
                impact: .runsTests, impactDetails: "Works only in its clone; the repository and its records don't change.",
                runBy: "The toolsmith", longRun: true,
                options: [Option(name: "--keep", text: "Keep the clone afterwards, to look at what a failing check did.")],
                example: "clear/bin/clear selftest",
                exampleNote: "Run after any change to clear/bin/clear."),
        ]),
        Group(title: "Evidence and reports", subcommands: [
            Subcommand(
                name: "evidence", usage: "evidence [spec] [--seed N] [-v]",
                summary: "Runs the evidence and gives each clause's result.",
                details: "Builds the code and runs the auditor's tests for a spec, or for every spec, and gives each "
                    + "clause its result: PASS, FAIL, NOT RUN (a need this runner lacks, such as the running app, so "
                    + "it is checked on the built app instead) or BACKLOG (no evidence yet). Property tests take a "
                    + "fresh random seed, printed so a failure can be re-run.",
                impact: .runsTests, impactDetails: "Builds and tests; writes no record. Use `report` for one that counts.",
                runBy: "The builder, while working", longRun: true,
                options: [Option(name: "spec", text: "Only this spec. Without it, every spec, one line each."),
                          Option(name: "--seed N", text: "Re-run with a recorded seed, such as one a failure printed."),
                          Option(name: "-v, --verbose", text: "With several specs, list every clause's result, not "
                              + "one summary line per spec.")],
                example: "clear/bin/clear evidence help --seed 10945748754293",
                exampleNote: "Re-runs help's evidence on the seed a failure printed."),
            Subcommand(
                name: "report", usage: "report [spec ...]",
                summary: "Runs the evidence and records each spec's report.",
                details: "Runs the evidence as `evidence` does and writes each named spec's report, or every spec's, to "
                    + "the `clear-records` branch, filed under its five fingerprints. Only these reports count for "
                    + "`status` and a release. A run whose evidence doesn't build writes no report, and a failed test "
                    + "can't be re-run until it passes: it has to be fixed.",
                impact: .writesReport,
                impactDetails: "Adds a commit to the local `clear-records` branch; push it to share. Records are never "
                    + "rewritten.",
                runBy: "An agent or a person; CLEARView's Run… runs it", longRun: true,
                options: [Option(name: "spec ...", text: "The specs to report on. Without any, every spec.")],
                example: "clear/bin/clear report help viewer-window",
                exampleNote: "Brings two stale specs back to CURRENT once their evidence passes."),
            Subcommand(
                name: "matrix", usage: "matrix --release TAG [--json]",
                summary: "A release's traceability.",
                details: "For a release tag: each live clause, its evidence and result in the report for those files, "
                    + "the files that implement it, the deltas that made it with their commits and approvals, and its "
                    + "hand check, for auditors and quality reviews.",
                impact: .readsOnly, impactDetails: "Reads the release and its records; changes nothing.",
                runBy: "Anyone, at a release", longRun: false,
                options: [Option(name: "--release TAG", text: "The release tag, such as `v2.1.2`. Required."),
                          Option(name: "--json", text: "Print JSON instead of a table.")],
                example: "clear/bin/clear matrix --release v2.1.2",
                exampleNote: "The traceability of release 2.1.2."),
            Subcommand(
                name: "worktree auditor", usage: "worktree auditor <spec>... --export DIR",
                summary: "A sandbox for the auditor, without the code.",
                details: "Copies into a folder what the evidence auditor may see: the role files, the platform facts, "
                    + "the named specs and their deltas, the contracts and the existing evidence, with stub "
                    + "implementations that only satisfy the contracts. Never the real code, so the auditor writes its "
                    + "tests from the clauses alone.",
                impact: .makesSandbox, impactDetails: "Writes the folder given by --export; the repository doesn't change.",
                runBy: "The agent coordinating an audit", longRun: false,
                options: [Option(name: "spec...", text: "One or more specs to audit."),
                          Option(name: "--export DIR", text: "The folder to make the sandbox in. Required.")],
                example: "clear/bin/clear worktree auditor help --export ~/tmp/help-audit",
                exampleNote: "A sandbox for writing help's evidence."),
            Subcommand(
                name: "qualify", usage: "qualify <model>",
                summary: "Measures a candidate auditor model.",
                details: "Runs a candidate auditor model against the qualification set (past changes with planted "
                    + "defects, unrequested behaviour and text aimed at the auditor) and records how many it catches, "
                    + "before the process owner approves the model for the auditor role.",
                impact: .writesQualification, impactDetails: "Records the model's catch rate.",
                runBy: "The process owner", longRun: true,
                options: [Option(name: "model", text: "The model to qualify. Required.")],
                example: "clear/bin/clear qualify claude-sonnet-5-5",
                exampleNote: "Measures a model before approving it as an auditor."),
        ]),
        Group(title: "Your records", subcommands: [
            Subcommand(
                name: "approve", usage: "approve <ticket> --spec SPEC --as ROLE[,ROLE…] [--gate 1|2] [--note TEXT]",
                summary: "Records your Gate 1 or Gate 2 approval.",
                details: "Records a person's approval of a change on `clear-records`: Gate 1 approves the spec change "
                    + "(the delta) before it is built, Gate 2 the evidence once it passes. The record holds your git "
                    + "name, the time and the change's hashes, so a later edit makes it out of date. An approval in a "
                    + "chat isn't a gate: only these records count.",
                impact: .writesPersonRecord,
                impactDetails: "Adds a record to `clear-records` that is never rewritten. A person runs it, never an "
                    + "agent.",
                runBy: "You", longRun: false,
                options: [Option(name: "ticket", text: "The change's ticket, such as `CV-18`."),
                          Option(name: "--spec SPEC", text: "The spec the approval is for. Required."),
                          Option(name: "--as ROLE[,ROLE…]", text: "The capacity you approve in: `spec`, `product` or "
                              + "`evidence`. At Tier 2 and 3 one approval may name several, such as `spec,product`. "
                              + "Required."),
                          Option(name: "--gate 1|2", text: "Which gate. Without it, Gate 1."),
                          Option(name: "--note TEXT", text: "A note kept with the record.")],
                example: "clear/bin/clear approve CV-18 --spec help --as spec --gate 1",
                exampleNote: "Approves help's spec change for CV-18 at Gate 1."),
            Subcommand(
                name: "handcheck",
                usage: "handcheck <spec>#<id> --result pass|fail --note TEXT [--shown TIME --answered TIME]",
                summary: "Records your check of a clause on the built app.",
                details: "Records a person's check, on the build that will ship, of a NOT RUN clause: one its tests "
                    + "can't reach, such as how a window looks. The check lasts until the clause or a file tagged with "
                    + "it changes, or five later releases have been tagged. When the clause was drawn from the "
                    + "auditor's observations, it also records the draw it answers.",
                impact: .writesPersonRecord,
                impactDetails: "Adds a record to `clear-records` that is never rewritten. A person runs it, never an "
                    + "agent.",
                runBy: "You", longRun: false,
                options: [Option(name: "<spec>#<id>", text: "The clause, such as `viewer-window#16.7`."),
                          Option(name: "--result pass|fail", text: "What you saw. Required. A fail stands until a "
                              + "passing check is recorded."),
                          Option(name: "--note TEXT", text: "What you did and saw, such as the build. Required, and "
                              + "not blank."),
                          Option(name: "--shown TIME --answered TIME", text: "When the clause was put in front of "
                              + "you and when you answered, in UTC, such as `2026-12-22T10:00:00Z`; together or not at "
                              + "all. CLEARView gives them for you. `clear status` counts checks answered within 5 "
                              + "seconds of being shown.")],
                example: "clear/bin/clear handcheck help#1.3 --result pass --note \"1.5.1 (12): one window\"",
                exampleNote: "Records that Version History opens one window."),
            Subcommand(
                name: "renew", usage: "renew <spec> --finding FILE",
                summary: "Renews hand checks a backward check clears.",
                details: "At Tier 2 and 3, renews with one record the lapsed hand checks of a spec that the "
                    + "auditor's backward check, in the finding FILE, says still hold: checks that lapsed only because "
                    + "a file with no clause tag changed, such as the project's settings. It refuses a clause whose "
                    + "check lapsed for any other cause. A renewed check still lapses after five releases, as before.",
                impact: .writesPersonRecord,
                impactDetails: "Adds a record to `clear-records` that is never rewritten. A person runs it, never an "
                    + "agent.",
                runBy: "You", longRun: false,
                options: [Option(name: "spec", text: "The spec whose hand checks to renew."),
                          Option(name: "--finding FILE", text: "The auditor's finding that clears them, such as "
                              + "`specs/help/findings/CV-26.md`. Required.")],
                example: "clear/bin/clear renew help --finding specs/help/findings/CV-26.md",
                exampleNote: "Renews the hand checks of help that CV-26's backward check clears."),
            Subcommand(
                name: "sign", usage: "sign <delta>",
                summary: "Records your approval of a process delta.",
                details: "Records the process owner's approval of a process delta in `clear/deltas/`: your git name, "
                    + "the time, and the hash of the delta and of each file its `files:` line names. It edits no file. "
                    + "A later edit to any of those files waits for a new signature.",
                impact: .writesPersonRecord,
                impactDetails: "Adds a record to `clear-records` that is never rewritten. A person runs it, never an "
                    + "agent.",
                runBy: "You, as process owner", longRun: false,
                options: [Option(name: "delta", text: "The process delta, such as `clear/deltas/PROC-21.md`.")],
                example: "clear/bin/clear sign clear/deltas/PROC-21.md",
                exampleNote: "Signs PROC-21."),
        ]),
    ]

    static var allSubcommands: [Subcommand] { groups.flatMap(\.subcommands) }

    /// The groups the page shows: only the subcommands the project's command lists, when it lists them.
    static func shownGroups(_ listing: ClearCommandListing) -> [Group] {
        guard let offered = offeredSubcommands(listing) else { return groups }
        return groups.compactMap { group in
            let shown = group.subcommands.filter { offered.contains($0.name) }
            return shown.isEmpty ? nil : Group(title: group.title, subcommands: shown)
        }
    }

    /// The subcommands the project's command lists, or nil when the page lists every one CLEAR 0.8 names.
    static func offeredSubcommands(_ listing: ClearCommandListing) -> [String]? {
        if case .lists(_, let subcommands) = listing { subcommands } else { nil }
    }

    /// Those it lists that CLEAR 0.8 doesn't name.
    static func ownSubcommands(_ listing: ClearCommandListing) -> [String] {
        let known = Set(allSubcommands.map(\.name))
        return (offeredSubcommands(listing) ?? []).filter { !known.contains($0) }
    }

    /// Those CLEAR 0.8 names that it leaves out.
    static func missingSubcommands(_ listing: ClearCommandListing) -> [String] {
        guard let offered = offeredSubcommands(listing) else { return [] }
        return allSubcommands.map(\.name).filter { !offered.contains($0) }
    }

    static func stateLine(_ listing: ClearCommandListing) -> String {
        let everyOne = "so this lists every subcommand CLEAR 0.8 names."
        switch listing {
        case .noProject:
            return "The viewer window in front has no CLEAR project open, \(everyOne)"
        case .notAllowed(let project):
            return "CLEARView isn't allowed to run **\(project)**'s `clear/bin/clear`, \(everyOne) Allow it in the "
                + "Tasks section to see only the subcommands its command offers."
        case .checking(let project):
            return "Asking **\(project)**'s command what it offers…"
        case .lists(let project, let subcommands):
            return "**\(project)**'s command offers \(subcommands.count) subcommands, as its `capabilities` lists "
                + "them. Only those are shown."
        case .listsNothing(let project):
            return "**\(project)**'s command doesn't say what it offers (its `capabilities` didn't succeed, as in a "
                + "command from before CLEAR 0.5), \(everyOne)"
        case .unreadable(let project, let reason):
            return "CLEARView couldn't ask **\(project)**'s command what it offers: \(reason) This lists every "
                + "subcommand CLEAR 0.8 names."
        }
    }

    /// The project the page is about, or nil.
    static func project(_ listing: ClearCommandListing) -> String? {
        switch listing {
        case .noProject: nil
        case .notAllowed(let project), .checking(let project), .lists(let project, _), .listsNothing(let project),
             .unreadable(let project, _): project
        }
    }
}

extension ClearCommandHelp {
    /// The top heading, which every section's Back to top link leads to.
    static let title = "The CLEAR Command"

    /// The page as Markdown: the overview, a table of the subcommands, each linked to its section (help#5.2, #5.4).
    static func markdown(_ listing: ClearCommandListing) -> String {
        let shown = shownGroups(listing)
        var lines: [String] = ["# \(title)", ""]
        lines += [
            "Every CLEAR project keeps its own command at `clear/bin/clear`. Each CLEAR check is one of its "
                + "subcommands, and agents and people run the same ones and get the same answers. It needs only git, "
                + "Python and the project's toolchain; it calls no model and needs no network, so the same files give "
                + "the same verdict. A failed check exits non-zero and names the clause, file or commit at fault.",
            "",
            "Run it in Terminal from anywhere in the project's repository:",
            "",
            "```",
            "clear/bin/clear <subcommand> [options]",
            "```",
            "",
            "Add `--help` after a subcommand for its exact arguments: the usages here are CLEAR 0.8's, and a "
                + "project's command may add its own. Runs that build and test (`evidence`, `report`, `check-pr`, "
                + "`selftest`) stop after two hours, the rest after ten minutes, or after `CLEAR_TIME_LIMIT` seconds. "
                + "Stop a run with Ctrl-C: everything it started ends with it, and it writes no record. A run also "
                + "stops when more than 64 processes run under it or it fills more than 4 GB of disk "
                + "(`CLEAR_MAX_PROCESSES`, `CLEAR_MAX_DISK_GB`), and one that records something or builds waits for "
                + "another such run in the same folder to end.",
            "",
            "In CLEARView, the Tasks section runs `todo` and each task's action for you, once you allow the project. "
                + "Approving, recording or renewing a hand check and signing are yours: an agent never does them.",
            "",
            "> " + stateLine(listing),
            "",
            "## Commands at a glance",
            "",
            "Click a command for what it does, what it changes and its options.",
            "",
        ]
        for group in shown {
            lines += ["**\(group.title)**", "", "| Command | What it does | Impact |", "|---|---|---|"]
            for subcommand in group.subcommands {
                lines.append("| [`\(subcommand.name)`](#\(anchor(subcommand.name))) | \(cell(subcommand.summary)) | "
                    + "\(subcommand.impact.marker) \(subcommand.impact.title) |")
            }
            lines.append("")
        }
        for group in shown {
            lines += ["## \(group.title)", ""]
            for subcommand in group.subcommands {
                lines += section(subcommand)
            }
        }
        let own = ownSubcommands(listing)
        if !own.isEmpty {
            lines += ["## The project's own subcommands", "",
                      "CLEAR 0.8 doesn't name these; `clear/bin/clear <subcommand> --help` says how to use each: "
                          + own.map { "`\($0)`" }.joined(separator: ", ") + ".", ""]
        }
        let missing = missingSubcommands(listing)
        if !missing.isEmpty {
            lines += ["## Not in this project's command", "",
                      "CLEAR 0.8 names these, but this project's command leaves them out: "
                          + missing.map { "`\($0)`" }.joined(separator: ", ") + ".", ""]
        }
        while lines.last == "" { lines.removeLast() }
        return lines.joined(separator: "\n") + "\n"
    }

    static func section(_ subcommand: Subcommand) -> [String] {
        var lines = ["### \(subcommand.name)", "",
                     "```", "clear/bin/clear \(subcommand.usage)", "```", "",
                     subcommand.details, "",
                     "- **Impact:** \(subcommand.impact.marker) \(subcommand.impact.title). \(subcommand.impactDetails)",
                     "- **Run by:** \(subcommand.runBy)",
                     "- **Time limit:** \(subcommand.longRun ? "two hours" : "ten minutes")", ""]
        if subcommand.options.isEmpty {
            lines += ["**Options:** none.", ""]
        } else {
            lines += ["**Options**", ""]
            lines += subcommand.options.map { "- `\($0.name)` — \($0.text)" }
            lines.append("")
        }
        lines += ["**Example**", "", "```", subcommand.example, "```", "", subcommand.exampleNote, "",
                  "[↑ Back to top](#\(anchor(title)))", ""]
        return lines
    }

    /// The id the Markdown view gives a heading with this text, as GitHub does (markdown-view#7.1).
    static func anchor(_ heading: String) -> String {
        String(heading.lowercased().unicodeScalars.filter {
            CharacterSet.alphanumerics.contains($0) || $0 == " " || $0 == "-" || $0 == "_"
        }.map { $0 == " " ? "-" : Character($0) })
    }

    /// Text safe in a table cell: a `|` would end the cell.
    static func cell(_ text: String) -> String {
        text.replacingOccurrences(of: "|", with: "\\|")
    }
}

/// The CLEAR Command window: the page for the project in the viewer window in front, asking its command what it
/// offers as the window opens, and again when another project comes to the front or the project is allowed.
struct ClearCommandView: View {
    let listing: () -> ClearCommandListing
    let check: () -> Void
    let render: (String) -> AnyView

    var body: some View {
        let listing = listing()
        render(ClearCommandHelp.markdown(listing))
            .frame(minWidth: HelpWindows.clearCommandMinWidth, minHeight: HelpWindows.clearCommandMinHeight)
            .navigationTitle(ClearCommandHelp.project(listing).map { "CLEAR Command — \($0)" }
                ?? HelpWindows.clearCommandWindowTitle)
            .task(id: checkKey(listing)) { check() }
    }

    /// Changes when another project comes to the front, and when the project is allowed.
    private func checkKey(_ listing: ClearCommandListing) -> String {
        let notAllowed = if case .notAllowed = listing { true } else { false }
        return "\(ClearCommandHelp.project(listing) ?? "")|\(notAllowed)"
    }
}
