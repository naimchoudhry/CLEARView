import Foundation
import Testing
import EvidenceContract
import Evidence

/// Input from outside for Requirement 6: the list file, its `inputs`, and git's own files. Random input never crashes the
/// reader nor breaks a clause.
@Suite("evidence#6 fuzz")
struct TaskFuzzTests {
    nonisolated static let asciiPool = ["", "a", "Gate 1 for CV-1", "x y", "specs/a/b.md", "CV-12", "No approval"]
    nonisolated static let kinds = ["gate1", "gate2", "handcheck", "process", "report", "findings", "backlog", "lint"]
    nonisolated static let printable = Array(",{}[]\":0123456789abcdefghijklmnopqrstuvwxyz -_".utf8)

    /// A valid list in pretty JSON with ASCII strings and no escapes.
    static func base(_ rng: inout SplitMix64) -> String {
        let tasks = (0..<rng.int(0...5)).map { n in
            TaskModel(id: "t\(n)", forWord: rng.pick(["person", "agent"]), kind: rng.pick(kinds), what: rng.pick(asciiPool), why: rng.pick(asciiPool),
                      spec: rng.chance(50) ? rng.pick(asciiPool) : nil, ticket: rng.chance(30) ? rng.pick(asciiPool) : nil, clause: nil, path: nil,
                      command: rng.chance(30) ? rng.pick(asciiPool) : nil,
                      actions: rng.chance(60) ? (0..<rng.int(0...3)).map { _ in
                          ActionModel(action: rng.pick(["approve", "pass", "fail", "sign", "run", "lint", ""]), args: (0..<rng.int(0...4)).map { _ in rng.pick(asciiPool) },
                                      note: rng.chance(50) ? rng.pick(asciiPool) : nil)
                      } : nil)
        }
        return Tasks.list(tasks, writtenAt: rng.pick(["2026-12-08T21:04:05Z", "x", ""]), nulls: rng.chance(50))
    }

    // clear-clause: evidence#6.5
    @Test("evidence#6.5: fuzz: a damaged list is read as the clause says or can't be read, and never crashes the reader")
    func fuzzListFile() async throws {
        var rng = seededGenerator(65)
        let seed = rng.seed
        var lists = 0, unreadable = 0
        for round in 0..<300 {
            var bytes = Array(Self.base(&rng).utf8)
            // A third of the rounds are left whole (readable) and a third are empty (unreadable), so that at least 100 of each
            // are seen whatever the seed; the rest are damaged as drawn.
            switch round % 3 == 0 ? -1 : round % 3 == 1 ? 1 : rng.int(0...9) {
            case -1: break
            case 0: bytes = rng.bytes(rng.int(0...120))
            case 1: bytes = []
            default:
                for _ in 0..<rng.int(0...3) where !bytes.isEmpty {
                    let at = rng.int(0...(bytes.count - 1))
                    switch rng.int(0...5) {
                    case 0: bytes.remove(at: at)
                    case 1: bytes[at] = rng.pick(Self.printable)
                    case 2: bytes.insert(rng.pick(Self.printable), at: at)
                    case 3: bytes = Array(bytes.prefix(at))
                    case 4: bytes.swapAt(at, rng.int(0...(bytes.count - 1)))
                    default: bytes.append(contentsOf: [rng.pick(Self.printable)])
                    }
                }
            }
            let data = Data(bytes)
            let p = Project()
            p.write(p.todoPath, data: data)
            let result = await p.tasksResult()
            let shown = String(decoding: data, as: UTF8.self).debugDescription
            switch (TaskListOracle.read(data), result) {
            case (.list(let writtenAt, let tasks), .success(let list?)):
                lists += 1
                #expect(list.writtenAt == writtenAt && list.tasks == tasks, "clause 6.5 (seed \(seed), round \(round)): expected \(writtenAt) with \(tasks) for \(shown), got \(list.writtenAt) with \(list.tasks)")
            case (.unreadable, .failure(.unreadable(let why))):
                unreadable += 1
                #expect(!why.isEmpty, "clause 6.5 (seed \(seed), round \(round)): expected a reason for \(shown), got none")
            case (let expected, let got):
                Issue.record("clause 6.5 (seed \(seed), round \(round)): expected \(expected) for \(shown), got \(got)")
            }
        }
        #expect(lists > 30 && unreadable > 30, "instrument fault (seed \(seed)): too few cases of each kind: \(lists) readable, \(unreadable) unreadable")
    }

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: fuzz: odd inputs never crash the reader, and never change the tasks it gives")
    func fuzzInputs() async throws {
        let rng = seededGenerator(66)
        let seed = rng.seed
        let values = [
            "null", "[]", "{}", "5", "\"text\"", "true", "{\"paths\": 5}", "{\"paths\": [], \"fingerprint\": 7, \"refs\": []}", "{\"paths\": [1, null, \"specs\"], \"fingerprint\": \"x\", \"refs\": {\"main\": 5}}",
            "{\"paths\": \"specs\", \"fingerprint\": \"empty\", \"refs\": \"main\"}", "{\"paths\": [\"\"], \"fingerprint\": \"empty\", \"refs\": {}}", "{\"paths\": [\"specs\", \"specs\"], \"fingerprint\": null}",
            "{\"paths\": [], \"fingerprint\": \"empty\", \"refs\": {\"\": null, \"a/../b\": \"x\", \"../../x\": null, \"x y\": \"0000\", \"é\": null, \"a//b\": \"c\", \"/abs\": null, \".\": null, \"..\": \"d\"}}",
            "{\"paths\": [\"/nonexistent-folder-for-audit\", \"specs/../units\", \"./specs\", \"specs/\", \"é\", \"a\\u0000b\"], \"fingerprint\": \"empty\", \"refs\": {}}",
            "{\"paths\": [[\"specs\"]], \"fingerprint\": [\"empty\"], \"refs\": {\"main\": [\"x\"], \"clear-records\": {}}}",
            "{\"refs\": {\"main\": null}}", "{\"fingerprint\": \"empty\"}", "{\"paths\": []}",
        ]
        var answered = 0
        for (n, value) in values.enumerated() {
            let p = try Self.repo()
            p.writeTodo("{\"format\": 1, \"written_at\": \"w\", \"tasks\": [{\"id\": \"x\", \"for\": \"agent\", \"kind\": \"report\", \"what\": \"w\", \"why\": \"v\"}], \"inputs\": \(value)}")
            let result = await p.tasksResult()
            switch result {
            case .success(let list?):
                #expect(list.tasks.map(\.id) == ["x"] && list.writtenAt == "w", "clause 6.5 (seed \(seed), inputs \(n) \(value)): expected the task x as written whatever its inputs, got \(list.tasks)")
                // And the answer, where the oracle can tell it from the clause.
                let inputs = TaskListOracle.parse(Array(value.unicodeScalars))
                if TaskInputsOracle.canTell(inputs) {
                    let want = TaskInputsOracle.isOutOfDate(inputs, files: p.filesOnDisk(), commits: try Self.commits(p))
                    #expect(list.isOutOfDate == want, "clause 6.2 (seed \(seed), inputs \(n) \(value)): expected out of date \(want), got \(list.isOutOfDate)")
                    answered += 1
                }
            case .failure(.unreadable): break
            default:
                Issue.record("clause 6.5 (seed \(seed), inputs \(n) \(value)): expected a list or .unreadable, got \(result)")
            }
        }
        #expect(answered >= 12, "instrument fault (seed \(seed)): the oracle answered only \(answered) of the odd inputs")
        // Branch names that no branch has, recorded null in a repository: no commit named, so not out of date.
        let p = try Self.repo()
        p.writeTodo(Tasks.list([TaskModel(id: "x")], inputs: Tasks.inputs(paths: [], fingerprint: "empty", refs: ["x y": nil, "é": nil, "no/such/branch": nil, "a.b": nil])))
        let absent = try await Self.outOfDate(p)
        #expect(!absent, "clause 6.2: expected branches that don't exist, recorded null, not to make the list out of date, got out of date")
    }

    static func outOfDate(_ p: Project) async throws -> Bool { try await p.list().isOutOfDate }

    /// The commits that `main` and `clear-records` name in a project made by `repo()`.
    static func commits(_ p: Project) throws -> [String: String] {
        var out: [String: String] = [:]
        for name in ["main", "clear-records"] { out[name] = try p.git(["rev-parse", "refs/heads/\(name)"]).trimmingCharacters(in: .whitespacesAndNewlines) }
        return out
    }

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: fuzz: generated inputs, right and wrong in every part, are answered as the clause says")
    func fuzzInputsAnswered() async throws {
        var rng = seededGenerator(68)
        let seed = rng.seed
        let paths: [(json: String, plain: [String]?)] = [("[\"specs\"]", ["specs"]), ("[]", []), ("[\"specs\", \"clear/rules.md\"]", ["specs", "clear/rules.md"]), ("[\"clear\"]", ["clear"]),
                                                          ("[\"nope\"]", ["nope"]), ("[\"specs\", 1]", nil), ("\"specs\"", nil), ("null", nil), ("{}", nil), ("[null]", nil), ("[[\"specs\"]]", nil), ("[true]", nil)]
        var outOfDate = 0, current = 0, shapeFaults = 0
        for round in 0..<150 {
            let p = try Self.repo()
            if rng.chance(50) { try p.git(["pack-refs", "--all"]) }
            let commits = try Self.commits(p)
            let main = commits["main"]!, records = commits["clear-records"]!
            // So that every seed gives enough cases of each answer, a third of the rounds are made well formed, in turn
            // current, out of date by its fingerprint and out of date by its refs, and a third wrong in shape; the rest
            // are as drawn.
            let kind = round % 3, variant = (round / 3) % 3
            let wellFormed = kind == 0, wrongShape = kind == 1
            var pick = rng.pick(paths)
            if wellFormed { pick = rng.pick(Array(paths[0..<5])) }
            if wrongShape && variant == 0 { pick = rng.pick(Array(paths[5...])) }
            let right = TaskInputsOracle.fingerprint(paths: pick.plain ?? [], files: p.filesOnDisk())
            func quoted(_ text: String) -> String { "\"\(text)\"" }
            let refsChoices: [String?] = [
                "{\"main\": \(quoted(main)), \"clear-records\": \(quoted(records))}", "{\"main\": \(quoted(main)), \"clear-records\": \(quoted(records))}",
                "{\"main\": \(quoted(main))}", "{\"main\": \(quoted(main.uppercased())), \"clear-records\": \(quoted(records))}", "{\"main\": null, \"clear-records\": \(quoted(records))}",
                "{\"main\": \(quoted(main)), \"clear-records\": null}", "{\"main\": \(quoted(records))}", "{}", "{\"nope\": null}", "{\"nope\": \(quoted(main))}",
                "{\"main\": 1}", "{\"main\": \(quoted(main)), \"clear-records\": []}", "[]", "null", "\"main\"", nil,
            ]
            var refs = rng.pick(refsChoices)
            let both = "{\"main\": \(quoted(main)), \"clear-records\": \(quoted(records))}"
            if wellFormed { refs = variant == 2 ? "{\"main\": \(quoted(records))}" : both }
            if wrongShape && variant == 1 { refs = "[]" }
            var parts: [String] = []
            let drawnPaths = rng.chance(95)
            if drawnPaths || wellFormed || wrongShape { parts.append("\"paths\": \(pick.json)") }
            let drawnOdd = rng.chance(8)
            let drawnText = rng.pick([right, right, right, "empty", "000000000000", nil] as [String?])
            if wrongShape && variant == 2 {
                parts.append("\"fingerprint\": \(rng.pick(["5", "null", "[]", "true", "{}"]))")
            } else if wellFormed {
                parts.append("\"fingerprint\": \(quoted(variant == 1 ? "000000000000" : right))")
            } else if drawnOdd {
                parts.append("\"fingerprint\": \(rng.pick(["5", "null", "[]", "true", "{}"]))")
            } else if let text = drawnText {
                parts.append("\"fingerprint\": \(quoted(text))")
            }
            if let refs { parts.append("\"refs\": \(refs)") }
            parts.shuffle(using: &rng)
            let value = "{" + parts.joined(separator: ", ") + "}"
            // Sometimes the files change after the list was recorded.
            let changes = rng.chance(30)
            if changes && !(wellFormed && variant == 0) { p.write("specs/a/requirements.md", p.read("specs/a/requirements.md") + "- [9.9] THE A SHALL change.\n") }
            p.writeTodo("{\"format\": 1, \"written_at\": \"w\", \"tasks\": [{\"id\": \"x\", \"for\": \"agent\", \"kind\": \"report\", \"what\": \"w\", \"why\": \"v\"}], \"inputs\": \(value)}")
            let inputs = TaskListOracle.parse(Array(value.unicodeScalars))
            guard TaskInputsOracle.canTell(inputs) else { Issue.record("instrument fault (seed \(seed), round \(round)): the oracle can't tell \(value)"); continue }
            let want = TaskInputsOracle.isOutOfDate(inputs, files: p.filesOnDisk(), commits: commits)
            if !TaskInputsOracle.shapeIsValid(inputs) { shapeFaults += 1 } else if want { outOfDate += 1 } else { current += 1 }
            let result = await p.tasksResult()
            guard case .success(let list?) = result else {
                Issue.record("clause 6.2 (seed \(seed), round \(round)): expected a list whatever its inputs (\(value)), got \(result)")
                continue
            }
            #expect(list.tasks.map(\.id) == ["x"], "clause 6.5 (seed \(seed), round \(round)): expected the task x as written, got \(list.tasks.map(\.id))")
            #expect(list.isOutOfDate == want, "clause 6.2 (seed \(seed), round \(round)): expected out of date \(want) for the inputs \(value), got \(list.isOutOfDate)")
        }
        // By construction there are 50 well formed rounds that are current or out of date (17 current), and 50 wrong in shape.
        #expect(outOfDate > 20 && current > 5 && shapeFaults > 10, "instrument fault (seed \(seed)): too few cases of each answer: out of date \(outOfDate), current \(current), wrong shape \(shapeFaults)")
    }

    static func repo() throws -> Project {
        let p = Project()
        p.specA()
        try p.initGit()
        try p.commitRecords(["a/reports/r.json": "{}\n"])
        try p.commitRecords(["x": "y"], branch: "main")
        return p
    }

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: fuzz: damaged git files never crash the reader, give no error, and leave the tasks as written")
    func fuzzGitFiles() async throws {
        var rng = seededGenerator(67)
        let seed = rng.seed
        for round in 0..<30 {
            let p = try Self.repo()
            let main = try p.git(["rev-parse", "refs/heads/main"]).trimmingCharacters(in: .whitespacesAndNewlines)
            let records = try p.git(["rev-parse", "refs/heads/clear-records"]).trimmingCharacters(in: .whitespacesAndNewlines)
            if rng.chance(50) { try p.git(["pack-refs", "--all"]) }
            p.writeTodo(Tasks.list([TaskModel(id: "x")], inputs: Tasks.inputs(paths: ["specs"], fingerprint: TaskInputsOracle.fingerprint(paths: ["specs"], files: p.filesOnDisk()), refs: ["main": main, "clear-records": records, "nope": nil])))
            for target in [".git/packed-refs", ".git/refs/heads/main", ".git/refs/heads/clear-records", ".git/HEAD", ".git/config"] where rng.chance(60) {
                let file = p.url(target)
                guard FileManager.default.fileExists(atPath: file.path) else { continue }
                switch rng.int(0...4) {
                case 0: try? FileManager.default.removeItem(at: file)
                case 1: try? Data().write(to: file)
                case 2: try? Data(rng.bytes(rng.int(1...100))).write(to: file)
                case 3: try? Data(((try? Data(contentsOf: file)) ?? Data()).prefix(rng.int(0...30))).write(to: file)
                default: try? FileManager.default.removeItem(at: file); try? FileManager.default.createDirectory(at: file, withIntermediateDirectories: true)
                }
            }
            let result = await p.tasksResult()
            guard case .success(let list?) = result else {
                Issue.record("clause 6.2 (seed \(seed), round \(round)): expected a list whatever git's files hold (a branch that can't be read names no commit), got \(result)")
                continue
            }
            #expect(list.tasks.map(\.id) == ["x"], "clause 6.5 (seed \(seed), round \(round)): expected the task x as written, got \(list.tasks.map(\.id))")
        }
    }
}
