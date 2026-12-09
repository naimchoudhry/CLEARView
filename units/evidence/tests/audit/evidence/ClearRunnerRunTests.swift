import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 7.2: running `clear/bin/clear`. Every test runs only the script it wrote into its own temporary project.
@Suite("evidence#7.2")
struct ClearRunnerRunTests {
    /// A project with its own allowed runner.
    struct Setup {
        let project = Project()
        let box = TestDefaults()
        let runner: any EvidenceClearRunning

        init(script: String? = nil, allowed: Bool = true) {
            runner = box.runner()
            if let script { project.writeClear(script) }
            if allowed { runner.setAllowed(true, for: project.root) }
        }

        func run(_ arguments: [String] = []) async -> Result<EvidenceClearRun, EvidenceError> { await runResult(runner, arguments, in: project.root) }
    }

    /// The script that prints how many arguments it got, then each on a line of its own.
    static let echoArgs = "printf '%s\\n' \"$#\"\nfor a in \"$@\"; do printf '%s\\n' \"$a\"; done"

    static func echoed(_ arguments: [String]) -> String { "\(arguments.count)\n" + arguments.map { $0 + "\n" }.joined() }

    /// The files a project holds, to see that a run left no others.
    static func fileNames(_ project: Project) -> Set<String> { Set(project.filesOnDisk().keys) }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: example: a script that writes each argument on a line, then err to standard error, and exits with 3")
    func exampleArguments() async throws {
        let s = Setup(script: "for a in \"$@\"; do printf '%s\\n' \"$a\"; done\necho err >&2\nexit 3")
        let result = await s.run(["a b", "--x", "$HOME", ""])
        let want = EvidenceClearRun(status: 3, output: "a b\n--x\n$HOME\n\nerr\n")
        #expect(result == .success(want), "clause 7.2: expected \(want), got \(result)")
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: example: a folder that isn't allowed runs nothing and says it isn't allowed")
    func exampleNotAllowed() async throws {
        let scratch = Scratch()
        let marker = scratch.url("ran")
        let s = Setup(script: ": > '\(marker.path)'", allowed: false)
        let result = await s.run(["x"])
        #expect(result == .failure(.notAllowed), "clause 7.2: expected .notAllowed for a folder that isn't allowed, got \(result)")
        #expect(!scratch.exists("ran"), "clause 7.2: expected nothing to run in a folder that isn't allowed, but the script ran")
        // Once allowed it runs; once stopped it doesn't again.
        s.runner.setAllowed(true, for: s.project.root)
        let allowed = await s.run()
        #expect(allowed == .success(EvidenceClearRun(status: 0, output: "")), "instrument fault: expected the allowed folder's script to run with status 0 and no output, got \(allowed)")
        try FileManager.default.removeItem(at: marker)
        s.runner.setAllowed(false, for: s.project.root)
        let stopped = await s.run()
        #expect(stopped == .failure(.notAllowed), "clause 7.2: expected .notAllowed after the folder was stopped, got \(stopped)")
        #expect(!scratch.exists("ran"), "clause 7.2: expected nothing to run after the folder was stopped, but the script ran")
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: only the folder itself is allowed: a folder inside an allowed one runs nothing")
    func insideAllowedFolder() async throws {
        let scratch = Scratch()
        let s = Setup(script: "echo outer")
        let inner = Project(rules: true, adopting: s.project.url("sub"))
        inner.writeClear(": > '\(scratch.url("ran").path)'")
        let result = await runResult(s.runner, [], in: inner.root)
        #expect(result == .failure(.notAllowed), "clause 7.2: expected .notAllowed for a folder inside an allowed one, got \(result)")
        #expect(!scratch.exists("ran"), "clause 7.2: expected nothing to run in a folder inside an allowed one, but the script ran")
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: example: an allowed folder with no clear/bin/clear runs nothing and says there is no such file")
    func exampleNoFile() async throws {
        let none = Setup()
        let a = await none.run(["x"])
        #expect(a == .failure(.noClearCommand), "clause 7.2: expected .noClearCommand for an allowed folder with no clear/bin/clear, got \(a)")
        // Other files in its place aren't it.
        let other = Setup()
        other.project.writeClear("echo wrong")
        try FileManager.default.moveItem(at: other.project.url("clear/bin/clear"), to: other.project.url("clear/bin/clear.sh"))
        other.project.write("clear/clear", "#!/bin/sh\necho wrong\n")
        other.project.write("bin/clear", "#!/bin/sh\necho wrong\n")
        let b = await other.run()
        #expect(b == .failure(.noClearCommand), "clause 7.2: expected .noClearCommand when only other files are named like it, got \(b)")
        // A folder in its place isn't a file.
        let folder = Setup()
        folder.project.write("clear/bin/clear/inner", "x")
        let c = await folder.run()
        #expect(c == .failure(.noClearCommand), "clause 7.2: expected .noClearCommand when clear/bin/clear is a folder, got \(c)")
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: example: a clear/bin/clear that is a link to another script runs nothing and says there is no such file")
    func exampleLinkedScript() async throws {
        let scratch = Scratch()
        let target = scratch.url("elsewhere.sh")
        try Data("#!/bin/sh\n: > '\(scratch.url("ran").path)'\necho linked\n".utf8).write(to: target)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: target.path)
        let s = Setup()
        try FileManager.default.createDirectory(at: s.project.url("clear/bin"), withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: s.project.url("clear/bin/clear"), withDestinationURL: target)
        let a = await s.run()
        #expect(a == .failure(.noClearCommand), "clause 7.2: expected .noClearCommand for a link to another script, got \(a)")
        // A link to a file inside the project, and one that leads nowhere.
        try FileManager.default.removeItem(at: s.project.url("clear/bin/clear"))
        s.project.writeClear(": > '\(scratch.url("ran").path)'", mode: 0o755)
        try FileManager.default.moveItem(at: s.project.url("clear/bin/clear"), to: s.project.url("clear/bin/real"))
        try FileManager.default.createSymbolicLink(atPath: s.project.url("clear/bin/clear").path, withDestinationPath: "real")
        let b = await s.run()
        #expect(b == .failure(.noClearCommand), "clause 7.2: expected .noClearCommand for a link to a file in the same folder, got \(b)")
        try FileManager.default.removeItem(at: s.project.url("clear/bin/clear"))
        try FileManager.default.createSymbolicLink(atPath: s.project.url("clear/bin/clear").path, withDestinationPath: "missing")
        let c = await s.run()
        #expect(c == .failure(.noClearCommand), "clause 7.2: expected .noClearCommand for a link that leads nowhere, got \(c)")
        #expect(!scratch.exists("ran"), "clause 7.2: expected no linked script to run, but one did")
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: a file that can't be started runs nothing and says it couldn't be started")
    func couldNotRun() async throws {
        let scratch = Scratch()
        let ran = scratch.url("ran")
        func isCouldNotRun(_ r: Result<EvidenceClearRun, EvidenceError>) -> Bool {
            if case .failure(.couldNotRun(let why)) = r { return !why.isEmpty }
            return false
        }
        let notExecutable = Setup()
        notExecutable.project.writeClear(": > '\(ran.path)'", mode: 0o644)
        let a = await notExecutable.run()
        #expect(isCouldNotRun(a), "clause 7.2: expected .couldNotRun with a reason for a file that isn't executable, got \(a)")
        let badInterpreter = Setup()
        badInterpreter.project.write("clear/bin/clear", "#!/nonexistent/interpreter-for-audit\n: > '\(ran.path)'\n")
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: badInterpreter.project.url("clear/bin/clear").path)
        let b = await badInterpreter.run()
        #expect(isCouldNotRun(b), "clause 7.2: expected .couldNotRun with a reason for a script whose interpreter doesn't exist, got \(b)")
        #expect(!scratch.exists("ran"), "clause 7.2: expected nothing to run for a file that couldn't be started, but the script ran")
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: example: a script that writes the bytes 0x61 0xFF 0x62 gives the output a, U+FFFD, b")
    func exampleInvalidUTF8() async throws {
        let s = Setup(script: "printf 'a\\377b'")
        let result = await s.run()
        #expect(result == .success(EvidenceClearRun(status: 0, output: "a\u{FFFD}b")), "clause 7.2: expected the output \"a\\u{FFFD}b\", got \(result)")
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: each lone byte that isn't UTF-8 is one U+FFFD, on standard output and standard error alike, and valid text is kept")
    func invalidBytes() async throws {
        let s = Setup(script: "printf 'ok \\303\\251 \\360\\237\\231\\202 \\377\\376 x\\200y\\n'\nprintf '\\300\\n' >&2")
        let result = await s.run()
        let want = "ok é 🙂 \u{FFFD}\u{FFFD} x\u{FFFD}y\n\u{FFFD}\n"
        #expect(result == .success(EvidenceClearRun(status: 0, output: want)), "clause 7.2: expected the output \(want.debugDescription), got \(result)")
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: the file is run as a program with the folder as its working folder, the app's environment and no input")
    func environmentAndInput() async throws {
        let name = "CLEAR_AUDIT_7_2_\(UUID().uuidString.prefix(8))"
        let value = "value-\(UUID().uuidString)"
        setenv(name, value, 1)
        defer { unsetenv(name) }
        let s = Setup(script: "pwd -P\nprintf '%s\\n' \"$\(name)\"\nprintf '%s\\n' \"$PATH\"\nprintf '%s\\n' \"$HOME\"\nif read line; then echo got-input; else echo no-input; fi\nprintf '%s\\n' \"$0\"")
        let result = await s.run()
        let env = ProcessInfo.processInfo.environment
        guard case .success(let run) = result else { Issue.record("clause 7.2: expected a run, got \(result)"); return }
        let lines = run.output.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        #expect(run.status == 0, "clause 7.2: expected the status 0, got \(run.status) with output \(run.output.debugDescription)")
        #expect(lines.count >= 6, "clause 7.2: expected six lines of output, got \(run.output.debugDescription)")
        guard lines.count >= 6 else { return }
        #expect(lines[0] == realPath(s.project.root.path), "clause 7.2: expected the working folder \(realPath(s.project.root.path)), got \(lines[0])")
        #expect(lines[1] == value, "clause 7.2: expected the app's environment variable \(name) to be \(value), got \(lines[1].debugDescription)")
        #expect(lines[2] == (env["PATH"] ?? ""), "clause 7.2: expected the app's PATH \(env["PATH"] ?? ""), got \(lines[2])")
        #expect(lines[3] == (env["HOME"] ?? ""), "clause 7.2: expected the app's HOME \(env["HOME"] ?? ""), got \(lines[3])")
        #expect(lines[4] == "no-input", "clause 7.2: expected no input (the end of input at once), got \(lines[4])")
        #expect(lines[5].hasSuffix("clear/bin/clear"), "clause 7.2: expected the program to be run as clear/bin/clear, got \(lines[5])")
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: must not run the file through a shell: it is the app's own child, and no argument is read as shell syntax")
    func notThroughAShell() async throws {
        let s = Setup(script: "printf '%s\\n' \"$PPID\"\n" + Self.echoArgs)
        let arguments = ["$(touch made-by-substitution)", "`touch made-by-backticks`", "; touch made-after-semicolon", "&& touch made-after-and", "| touch made-by-pipe",
                         "> made-by-redirect", "*", "?", "~", "$HOME", "${HOME}", "'quoted'", "\"double\"", "a\\ b", "{a,b}", "#not-a-comment", "\\n", "-n", "--", "*.md", "[a-z]*"]
        s.project.write("a.md", "x")
        let before = Self.fileNames(s.project)
        let result = await s.run(arguments)
        let want = "\(getpid())\n" + Self.echoed(arguments)
        #expect(result == .success(EvidenceClearRun(status: 0, output: want)), "clause 7.2: expected the file run directly as the app's child (parent \(getpid())) with each argument as given, got \(result)")
        #expect(Self.fileNames(s.project) == before, "clause 7.2: expected no file made by a shell reading an argument, got \(Self.fileNames(s.project).subtracting(before))")
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: must not join, split or change an argument: spaces, empty, non-ASCII, long and line-broken arguments arrive as given")
    func argumentsUnchanged() async throws {
        let s = Setup(script: Self.echoArgs)
        let long = String(repeating: "x y ", count: 5000)
        let cases: [[String]] = [[], [""], ["", ""], [" "], ["a b"], ["a", "b"], ["a  b", " c ", "d\te"], ["é", "e\u{301}", "🙂", "日本語"], ["line\nbreak", "\n", "a\n\nb"],
                                 ["--note", "Checked by hand in the running app"], [long], Array(repeating: "same", count: 50), ["-", "--", "---", "-x", "--x=y"]]
        for arguments in cases {
            let result = await s.run(arguments)
            let want = Self.echoed(arguments)
            #expect(result == .success(EvidenceClearRun(status: 0, output: want)), "clause 7.2: expected the arguments \(arguments.map { $0.prefix(30) }) to arrive as given, got \(result.map { $0.output.prefix(60) })")
        }
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: property: generated argument lists arrive as given, and no file is made by their text")
    func propertyArguments() async throws {
        let s = Setup(script: Self.echoArgs)
        let pool = ["", " ", "a", "a b", "--x", "--result", "pass", "$HOME", "$(touch P1)", "`touch P2`", "; touch P3", "& touch P4", "| touch P5", "> P6", "*", "?", "~", "'", "\"", "\\", "é", "🙂",
                    "tab\t", "a\nb", "%s", "%d", "-n", "-e", "--", "{a,b}", "#", "!", "a#1.1", "CV-12", "x=y"]
        var rng = seededGenerator(72)
        let seed = rng.seed
        s.project.write("a.md", "x")
        let before = Self.fileNames(s.project)
        for round in 0..<110 {
            let arguments = (0..<rng.int(0...8)).map { _ in rng.chance(80) ? rng.pick(pool) : String((0..<rng.int(0...12)).map { _ in Character(Unicode.Scalar(UInt8(rng.int(32...126)))) }) }
            let result = await s.run(arguments)
            let want = Self.echoed(arguments)
            #expect(result == .success(EvidenceClearRun(status: 0, output: want)), "clause 7.2 (seed \(seed), round \(round)): expected the output \(want.debugDescription) for \(arguments.debugDescription), got \(result)")
        }
        #expect(Self.fileNames(s.project) == before, "clause 7.2 (seed \(seed)): expected no file made by an argument's text, got \(Self.fileNames(s.project).subtracting(before))")
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: the exit status is given, and the run waits for the script to end")
    func statusAndWaiting() async throws {
        for code in [0, 1, 2, 3, 42, 126, 255] {
            let s = Setup(script: "exit \(code)")
            let result = await s.run()
            #expect(result == .success(EvidenceClearRun(status: Int32(code), output: "")), "clause 7.2: expected the status \(code) and no output, got \(result)")
        }
        let slow = Setup(script: "echo first\n/bin/sleep 1\necho last")
        let start = ContinuousClock.now
        let result = await slow.run()
        let took = seconds(ContinuousClock.now - start)
        #expect(result == .success(EvidenceClearRun(status: 0, output: "first\nlast\n")), "clause 7.2: expected the run to wait for the script's end and give both lines, got \(result)")
        #expect(took >= 0.9, "clause 7.2: expected the run to take as long as the script (about 1 s), took \(took) s")
        // A script's own failure is a status, not an error.
        let failing = Setup(script: "echo bad >&2\nexit 1")
        let failed = await failing.run()
        #expect(failed == .success(EvidenceClearRun(status: 1, output: "bad\n")), "clause 7.2: expected a script that exits with 1 to give the status 1 and its output, got \(failed)")
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: standard output and standard error come together, in the order written")
    func interleaved() async throws {
        var lines: [String] = [], want = ""
        for i in 1...40 {
            if i % 3 == 0 { lines.append("echo err\(i) >&2"); want += "err\(i)\n" } else { lines.append("echo out\(i)"); want += "out\(i)\n" }
        }
        let s = Setup(script: lines.joined(separator: "\n"))
        for round in 0..<5 {
            let result = await s.run()
            #expect(result == .success(EvidenceClearRun(status: 0, output: want)), "clause 7.2 (round \(round)): expected the lines in the order written \(want.debugDescription), got \(result)")
        }
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: a lot of output on both streams doesn't stop the run, and all of it is given")
    func largeOutput() async throws {
        let s = Setup(script: "/usr/bin/head -c 400000 /dev/zero | /usr/bin/tr '\\0' x\n/usr/bin/head -c 200000 /dev/zero | /usr/bin/tr '\\0' y >&2")
        let result = await s.run()
        guard case .success(let run) = result else { Issue.record("clause 7.2: expected a run, got \(result)"); return }
        #expect(run.status == 0, "clause 7.2: expected the status 0, got \(run.status)")
        #expect(run.output.count == 600_000, "clause 7.2: expected 600000 characters of output, got \(run.output.count)")
        #expect(run.output.filter { $0 == "x" }.count == 400_000 && run.output.filter { $0 == "y" }.count == 200_000, "clause 7.2: expected 400000 x and 200000 y in the output")
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: a folder allowed through a link runs the project's file, and each folder runs only its own")
    func throughLinkAndOwn() async throws {
        let scratch = Scratch(), box = TestDefaults(), runner = box.runner()
        let one = Project(rules: true, adopting: scratch.folder("one")), two = Project(rules: true, adopting: scratch.folder("two"))
        one.writeClear("echo one"); two.writeClear("echo two")
        scratch.link("via-one", to: one.root)
        runner.setAllowed(true, for: scratch.url("via-one"))
        let a = await runResult(runner, [], in: one.root)
        let b = await runResult(runner, [], in: scratch.url("via-one"))
        let c = await runResult(runner, [], in: two.root)
        #expect(a == .success(EvidenceClearRun(status: 0, output: "one\n")), "clause 7.2: expected the folder allowed through a link to run its own file, got \(a)")
        #expect(b == .success(EvidenceClearRun(status: 0, output: "one\n")), "clause 7.2: expected the link to run the project's file, got \(b)")
        #expect(c == .failure(.notAllowed), "clause 7.2: expected the other folder, not allowed, to run nothing, got \(c)")
        runner.setAllowed(true, for: two.root)
        let d = await runResult(runner, [], in: two.root)
        #expect(d == .success(EvidenceClearRun(status: 0, output: "two\n")), "clause 7.2: expected the second folder to run its own file once allowed, got \(d)")
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: fuzz: any lone bytes that aren't UTF-8 that a script writes among valid text are each one U+FFFD, and the run always ends")
    func fuzzOutputBytes() async throws {
        var rng = seededGenerator(73)
        let seed = rng.seed
        // Whole characters and lone bytes that can never start or continue a sequence (or that stand alone, after text).
        let characters: [(bytes: [UInt8], text: String)] = [([0x61], "a"), ([0x0A], "\n"), ([0x20], " "), ([0x7E], "~"), ([0x01], "\u{1}"), ([0xC3, 0xA9], "é"), ([0xE2, 0x9C, 0x93], "✓"),
                                                            ([0xF0, 0x9F, 0x99, 0x82], "🙂"), ([0xFF], "\u{FFFD}"), ([0xFE], "\u{FFFD}"), ([0xC0], "\u{FFFD}"),
                                                            ([0xC1], "\u{FFFD}"), ([0xF8], "\u{FFFD}"), ([0x80], "\u{FFFD}"), ([0xBF], "\u{FFFD}")]
        let scratch = Scratch()
        var invalidSeen = 0
        for round in 0..<110 {
            var bytes: [UInt8] = [], want = ""
            // Each round starts with one byte that isn't UTF-8, so that at least 110 are seen whatever the seed.
            for i in 0..<rng.int(1...60) {
                let choice = i == 0 ? rng.pick(characters.filter { $0.text == "\u{FFFD}" }) : rng.pick(characters)
                bytes += choice.bytes
                want += choice.text
                if choice.text == "\u{FFFD}" { invalidSeen += 1 }
            }
            let payload = scratch.url("payload-\(round)")
            try Data(bytes).write(to: payload)
            let toStandardError = rng.chance(40)
            let s = Setup(script: "/bin/cat '\(payload.path)'" + (toStandardError ? " >&2" : ""))
            let result = await s.run()
            #expect(result == .success(EvidenceClearRun(status: 0, output: want)), "clause 7.2 (seed \(seed), round \(round)): expected \(want.debugDescription) for the bytes \(bytes.map { String($0, radix: 16) }), got \(result)")
        }
        #expect(invalidSeen > 100, "instrument fault (seed \(seed)): only \(invalidSeen) bytes that aren't UTF-8 were generated")
    }
}
