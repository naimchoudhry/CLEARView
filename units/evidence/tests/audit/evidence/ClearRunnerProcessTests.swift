import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 7.2's rules that CV-12's backward check added: no link on the way to the file, the status of a run a signal ended, no other
/// open file, every signal at its default, and output read as `String(decoding:as:)` reads it. Every test runs only the scripts it wrote
/// into its own temporary folders.
@Suite("evidence#7.2 process")
struct ClearRunnerProcessTests {
    typealias Setup = ClearRunnerRunTests.Setup

    func writeScript(_ url: URL, _ body: String) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("#!/bin/sh\n\(body)\n".utf8).write(to: url)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: url.path)
    }

    // MARK: links

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: example: an allowed folder whose clear or clear/bin folder is a link to a folder elsewhere holding the script runs nothing and says there is no such file")
    func exampleLinkedFolders() async throws {
        let scratch = Scratch()
        let marker = scratch.url("ran")
        let body = ": > '\(marker.path)'\necho ran"
        // A folder elsewhere with bin/clear in it.
        let elsewhere = scratch.folder("elsewhere")
        try writeScript(elsewhere.appendingPathComponent("bin/clear"), body)
        let box = TestDefaults(), runner = box.runner()

        // The control: the same script in real folders runs, so that a refusal below is the link's.
        let control = Project(rules: false)
        try writeScript(control.url("clear/bin/clear"), body)
        runner.setAllowed(true, for: control.root)
        let ran = await runResult(runner, [], in: control.root)
        #expect(ran == .success(EvidenceClearRun(status: 0, output: "ran\n")), "instrument fault: expected the control script in real folders to run, got \(ran)")
        try FileManager.default.removeItem(at: marker)

        // `clear` a link to a folder elsewhere.
        let clearLinked = Project(rules: false)
        try FileManager.default.createSymbolicLink(at: clearLinked.url("clear"), withDestinationURL: elsewhere)
        // `clear/bin` a link to a folder elsewhere.
        let binLinked = Project()
        try FileManager.default.createSymbolicLink(at: binLinked.url("clear/bin"), withDestinationURL: elsewhere.appendingPathComponent("bin"))
        // `clear` a link to a folder inside the project; `clear/bin` a link to a folder next to it.
        let insideClear = Project(rules: false)
        try writeScript(insideClear.url("real-clear/bin/clear"), body)
        try FileManager.default.createSymbolicLink(atPath: insideClear.url("clear").path, withDestinationPath: "real-clear")
        let insideBin = Project()
        try writeScript(insideBin.url("clear/real-bin/clear"), body)
        try FileManager.default.createSymbolicLink(atPath: insideBin.url("clear/bin").path, withDestinationPath: "real-bin")
        // Both links, and a link that leads nowhere.
        let both = Project(rules: false)
        try FileManager.default.createSymbolicLink(at: both.url("clear"), withDestinationURL: scratch.folder("via"))
        try FileManager.default.createSymbolicLink(at: scratch.url("via/bin"), withDestinationURL: elsewhere.appendingPathComponent("bin"))
        let nowhere = Project(rules: false)
        try FileManager.default.createSymbolicLink(atPath: nowhere.url("clear").path, withDestinationPath: "missing-folder")

        let cases: [(String, Project)] = [("clear a link to a folder elsewhere", clearLinked), ("clear/bin a link to a folder elsewhere", binLinked),
                                          ("clear a link to a folder in the project", insideClear), ("clear/bin a link to a folder beside it", insideBin),
                                          ("clear and clear/bin both links", both), ("clear a link that leads nowhere", nowhere)]
        for (label, project) in cases {
            runner.setAllowed(true, for: project.root)
            let result = await runResult(runner, ["x"], in: project.root)
            #expect(result == .failure(.noClearCommand), "clause 7.2: expected .noClearCommand for \(label), got \(result)")
            #expect(!scratch.exists("ran"), "clause 7.2: expected nothing to run for \(label), but the script ran (a marker file shows it)")
        }
    }

    // MARK: the status of a run that a signal ended

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: example: a script that ends itself with kill -TERM $$ gives the status 143")
    func exampleKillTerm() async throws {
        let s = Setup(script: "kill -TERM $$")
        let result = await s.run()
        #expect(result == .success(EvidenceClearRun(status: 143, output: "")), "clause 7.2: expected the status 143 (128 plus SIGTERM's 15) and no output, got \(result)")
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: the status of a run that a signal ended is 128 plus the signal's number, with what it wrote first")
    func statusBySignal() async throws {
        let signals: [(String, Int32)] = [("HUP", SIGHUP), ("TERM", SIGTERM), ("KILL", SIGKILL), ("USR1", SIGUSR1), ("USR2", SIGUSR2), ("ALRM", SIGALRM), ("PIPE", SIGPIPE)]
        for (name, number) in signals {
            let s = Setup(script: "echo before-\(name)\necho err >&2\nkill -\(name) $$\necho never")
            let result = await s.run()
            #expect(result == .success(EvidenceClearRun(status: 128 + number, output: "before-\(name)\nerr\n")),
                    "clause 7.2: expected the status \(128 + number) (128 plus \(name)'s \(number)) and the output written before, got \(result)")
        }
        // Not a signal: an exit with the same number, or above 128, is just a status.
        for code in [129, 143, 200] {
            let s = Setup(script: "exit \(code)")
            let result = await s.run()
            #expect(result == .success(EvidenceClearRun(status: Int32(code), output: "")), "clause 7.2: expected the status \(code) for a script that exits with it, got \(result)")
        }
    }

    // MARK: no other open file

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: none of the app's other open files: a script can neither write to nor read from a file the test process holds open, and the file is unchanged")
    func noOtherOpenFiles() async throws {
        let scratch = Scratch()
        let writable = scratch.url("writable.txt"), readable = scratch.url("readable.txt")
        try Data("original contents\n".utf8).write(to: writable)
        try Data("secret contents\n".utf8).write(to: readable)
        let writeFD = open(writable.path, O_WRONLY), readFD = open(readable.path, O_RDONLY)
        guard writeFD >= 0, readFD >= 0 else { Issue.record("instrument fault: couldn't open the files (\(writeFD), \(readFD))"); return }
        defer { close(writeFD); close(readFD) }
        // Open without close-on-exec, so that only the runner can keep them from the script.
        _ = fcntl(writeFD, F_SETFD, 0)
        _ = fcntl(readFD, F_SETFD, 0)
        #expect(fcntl(writeFD, F_GETFD) & FD_CLOEXEC == 0 && fcntl(readFD, F_GETFD) & FD_CLOEXEC == 0, "instrument fault: couldn't clear close-on-exec on the held files")
        let s = Setup(script: "{ echo hacked >&\(writeFD); } 2>/dev/null\necho \"write=$?\"\n{ /bin/cat <&\(readFD); } 2>/dev/null\necho \"read=$?\"")
        let result = await s.run()
        guard case .success(let run) = result else { Issue.record("clause 7.2: expected a run, got \(result)"); return }
        #expect(run.output.contains("write=") && run.output.contains("read="), "clause 7.2: expected the script to run to its end, got \(run.output.debugDescription)")
        #expect(!run.output.contains("write=0"), "clause 7.2: expected the write to the app's descriptor \(writeFD) to fail, but it worked: \(run.output.debugDescription)")
        #expect(!run.output.contains("read=0") && !run.output.contains("secret"), "clause 7.2: expected the read from the app's descriptor \(readFD) to fail, got \(run.output.debugDescription)")
        let after = try String(contentsOf: writable, encoding: .utf8)
        #expect(after == "original contents\n", "clause 7.2: expected the file the app holds open to be as it was, got \(after.debugDescription)")
    }

    // MARK: signals at their defaults

    /// Ignores `signals` in this process while `body` runs, and puts each back as it was.
    func whileIgnoring(_ signals: [Int32], _ body: () async -> Void) async {
        typealias Handler = @convention(c) (Int32) -> Void
        var before: [Int32: Handler?] = [:]
        for number in signals { before[number] = signal(number, SIG_IGN) }
        let undone = signals.map { signal($0, SIG_IGN) }
        #expect(undone.allSatisfy { $0 != nil && unsafeBitCast($0, to: Int.self) == unsafeBitCast(SIG_IGN, to: Int.self) }, "instrument fault: the signals weren't ignored here")
        await body()
        for number in signals { signal(number, before[number] ?? nil) }
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: example: with SIGINT ignored in the app, a script that sends itself SIGINT ends with the status 130")
    func exampleSigint() async throws {
        let s = Setup(script: "kill -INT $$\necho survived")
        var result: Result<EvidenceClearRun, EvidenceError>?
        await whileIgnoring([SIGINT]) { result = await s.run() }
        #expect(result == .success(EvidenceClearRun(status: 130, output: "")), "clause 7.2: expected the status 130 (SIGINT at its default action in the script), got \(String(describing: result))")
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: every signal is at its default action: with SIGPIPE, SIGHUP, SIGUSR1, SIGUSR2 and SIGALRM ignored in the app too, a script that sends itself one ends by it")
    func signalsAtDefault() async throws {
        let signals: [(String, Int32)] = [("PIPE", SIGPIPE), ("HUP", SIGHUP), ("USR1", SIGUSR1), ("USR2", SIGUSR2), ("ALRM", SIGALRM), ("INT", SIGINT)]
        var results: [String: Result<EvidenceClearRun, EvidenceError>] = [:]
        await whileIgnoring(signals.map(\.1)) {
            for (name, _) in signals {
                let s = Setup(script: "kill -\(name) $$\necho survived-\(name)")
                results[name] = await s.run()
            }
        }
        for (name, number) in signals {
            #expect(results[name] == .success(EvidenceClearRun(status: 128 + number, output: "")), "clause 7.2: expected the status \(128 + number) for a script sending itself SIG\(name) while the app ignores it, got \(String(describing: results[name]))")
        }
    }

    // MARK: output as String(decoding:as:) reads it

    static func printfScript(_ bytes: [UInt8]) -> String { "printf '" + bytes.map { String(format: "\\%03o", $0) }.joined() + "'" }

    static let replacement = "\u{FFFD}"

    /// Sequences with the text that Unicode's rule gives: each maximal invalid sequence one U+FFFD.
    static let sequences: [(label: String, bytes: [UInt8], text: String)] = [
        ("61 E2 9C 62: a three-byte sequence cut off after two", [0x61, 0xE2, 0x9C, 0x62], "a\u{FFFD}b"),
        ("61 F0 9F 62: a four-byte sequence cut off after two", [0x61, 0xF0, 0x9F, 0x62], "a\u{FFFD}b"),
        ("61 F0 9F 99 62: a four-byte sequence cut off after three", [0x61, 0xF0, 0x9F, 0x99, 0x62], "a\u{FFFD}b"),
        ("61 C3 62: a two-byte sequence cut off after one", [0x61, 0xC3, 0x62], "a\u{FFFD}b"),
        ("61 E2 62: a three-byte sequence cut off after one", [0x61, 0xE2, 0x62], "a\u{FFFD}b"),
        ("61 F0 62: a four-byte sequence cut off after one", [0x61, 0xF0, 0x62], "a\u{FFFD}b"),
        ("ED A0 80: a surrogate", [0xED, 0xA0, 0x80], "\u{FFFD}\u{FFFD}\u{FFFD}"),
        ("ED BF BF: the last surrogate", [0xED, 0xBF, 0xBF], "\u{FFFD}\u{FFFD}\u{FFFD}"),
        ("E0 80 80: overlong", [0xE0, 0x80, 0x80], "\u{FFFD}\u{FFFD}\u{FFFD}"),
        ("E0 9F 80: overlong", [0xE0, 0x9F, 0x80], "\u{FFFD}\u{FFFD}\u{FFFD}"),
        ("F0 80 80 80: overlong", [0xF0, 0x80, 0x80, 0x80], "\u{FFFD}\u{FFFD}\u{FFFD}\u{FFFD}"),
        ("C0 AF: overlong", [0xC0, 0xAF], "\u{FFFD}\u{FFFD}"),
        ("C1 BF: overlong", [0xC1, 0xBF], "\u{FFFD}\u{FFFD}"),
        ("F4 90 80 80: above U+10FFFF", [0xF4, 0x90, 0x80, 0x80], "\u{FFFD}\u{FFFD}\u{FFFD}\u{FFFD}"),
        ("F5 80 80 80: a lead byte that never starts", [0xF5, 0x80, 0x80, 0x80], "\u{FFFD}\u{FFFD}\u{FFFD}\u{FFFD}"),
        ("80 80: two stray continuation bytes", [0x80, 0x80], "\u{FFFD}\u{FFFD}"),
        ("61 E2 9C: cut off at the end", [0x61, 0xE2, 0x9C], "a\u{FFFD}"),
        ("F0 9F 99: cut off at the end", [0xF0, 0x9F, 0x99], "\u{FFFD}"),
        ("C2: cut off at the end", [0xC2], "\u{FFFD}"),
        ("E2 82 E2 82 AC: a cut-off sequence, then a euro sign", [0xE2, 0x82, 0xE2, 0x82, 0xAC], "\u{FFFD}€"),
        ("E2 9C 93 9C: a good sequence then a stray continuation byte", [0xE2, 0x9C, 0x93, 0x9C], "✓\u{FFFD}"),
        ("C3 28: a lead byte then ASCII", [0xC3, 0x28], "\u{FFFD}("),
        ("F1 80 80 41: a cut-off sequence then A", [0xF1, 0x80, 0x80, 0x41], "\u{FFFD}A"),
        ("FF FE: two bytes that never occur", [0xFF, 0xFE], "\u{FFFD}\u{FFFD}"),
        ("F8 88 80 80 80: a five-byte form", [0xF8, 0x88, 0x80, 0x80, 0x80], "\u{FFFD}\u{FFFD}\u{FFFD}\u{FFFD}\u{FFFD}"),
        ("F0 9F 99 82 80: an emoji then a stray continuation byte", [0xF0, 0x9F, 0x99, 0x82, 0x80], "🙂\u{FFFD}"),
    ]

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: example: the bytes 61 E2 9C 62, a sequence cut off, give a, one U+FFFD, b")
    func exampleCutOffSequence() async throws {
        let s = Setup(script: Self.printfScript([0x61, 0xE2, 0x9C, 0x62]))
        let result = await s.run()
        #expect(result == .success(EvidenceClearRun(status: 0, output: "a\u{FFFD}b")), "clause 7.2: expected \"a\\u{FFFD}b\" (one U+FFFD for the cut-off sequence), got \(result)")
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: each maximal invalid sequence is one U+FFFD, as Unicode's rule and String(decoding:as:) read it, so replacing each bad byte with its own fails")
    func maximalInvalidSequences() async throws {
        for (label, bytes, text) in Self.sequences {
            #expect(Utf8Oracle.decode(bytes) == text && String(decoding: bytes, as: UTF8.self) == text, "instrument fault: expected the oracle and String(decoding:as:) to read \(label) as \(text.debugDescription), got \(Utf8Oracle.decode(bytes).debugDescription) and \(String(decoding: bytes, as: UTF8.self).debugDescription)")
            let s = Setup(script: Self.printfScript(bytes))
            let result = await s.run()
            #expect(result == .success(EvidenceClearRun(status: 0, output: text)), "clause 7.2: expected \(text.debugDescription) for \(label), got \(result)")
        }
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: output is read as a whole: a character or an invalid sequence written in two pieces, on either stream, is read as it would be in one")
    func sequencesAcrossWrites() async throws {
        let cases: [(String, String, String)] = [
            ("a valid sequence split between two writes", Self.printfScript([0x61, 0xE2]) + "\n/bin/sleep 0.3\n" + Self.printfScript([0x9C, 0x93, 0x62]), "a✓b"),
            ("a valid sequence split between standard output and standard error", Self.printfScript([0x61, 0xF0, 0x9F]) + "\n/bin/sleep 0.3\n" + Self.printfScript([0x99, 0x82, 0x62]) + " >&2", "a🙂b"),
            ("an invalid sequence split between two writes", Self.printfScript([0x61, 0xE2]) + "\n/bin/sleep 0.3\n" + Self.printfScript([0x9C, 0x62]), "a\u{FFFD}b"),
            ("an invalid sequence of three bytes split in three writes", Self.printfScript([0xED]) + "\n/bin/sleep 0.2\n" + Self.printfScript([0xA0]) + " >&2\n/bin/sleep 0.2\n" + Self.printfScript([0x80]), "\u{FFFD}\u{FFFD}\u{FFFD}"),
            ("a cut-off sequence at the very end", Self.printfScript([0x61, 0xE2, 0x9C]), "a\u{FFFD}"),
        ]
        for (label, script, text) in cases {
            let s = Setup(script: script)
            let result = await s.run()
            #expect(result == .success(EvidenceClearRun(status: 0, output: text)), "clause 7.2: expected \(text.debugDescription) for \(label), got \(result)")
        }
    }

    // clear-clause: evidence#7.2
    @Test("evidence#7.2: fuzz: any bytes a script writes are read as Unicode's rule reads them, each maximal invalid sequence one U+FFFD")
    func fuzzOutputSequences() async throws {
        var rng = seededGenerator(75)
        let seed = rng.seed
        let edge: [UInt8] = [0x00, 0x0A, 0x41, 0x7F, 0x80, 0x8F, 0x90, 0x9F, 0xA0, 0xBF, 0xC0, 0xC1, 0xC2, 0xDF, 0xE0, 0xE1, 0xEC, 0xED, 0xEE, 0xEF, 0xF0, 0xF1, 0xF3, 0xF4, 0xF5, 0xF8, 0xFE, 0xFF]
        let valid: [[UInt8]] = [[0xC3, 0xA9], [0xE2, 0x9C, 0x93], [0xF0, 0x9F, 0x99, 0x82], [0xED, 0x9F, 0xBF], [0xEE, 0x80, 0x80], [0xF4, 0x8F, 0xBF, 0xBF], [0xF0, 0x90, 0x80, 0x80], [0xE0, 0xA0, 0x80]]
        let scratch = Scratch()
        var invalid = 0
        for round in 0..<110 {
            // Four rounds in five start with a byte that can't be read, so that at least 88 outputs hold invalid bytes whatever the seed.
            var bytes: [UInt8] = round % 5 != 4 ? [0xFF] : []
            for _ in 0..<rng.int(0...40) {
                switch rng.int(0...9) {
                case 0...3: bytes.append(rng.pick(edge))
                case 4...6: bytes += rng.pick(valid)
                case 7: bytes += Array(rng.pick(valid).prefix(rng.int(1...3)))   // cut off
                default: bytes.append(UInt8(rng.int(0...255)))
                }
            }
            bytes = bytes.filter { $0 != 0 }   // a NUL is a legal character, but a shell variable can't hold one; the payload is a file
            let want = String(decoding: bytes, as: UTF8.self)
            if Utf8Oracle.decode(bytes) != want { Issue.record("instrument fault (seed \(seed), round \(round)): the oracle read \(bytes.map { String($0, radix: 16) }) as \(Utf8Oracle.decode(bytes).debugDescription), String(decoding:as:) as \(want.debugDescription)"); continue }
            if want.contains("\u{FFFD}") { invalid += 1 }
            let payload = scratch.url("payload-\(round)")
            try Data(bytes).write(to: payload)
            let s = Setup(script: "/bin/cat '\(payload.path)'" + (rng.chance(40) ? " >&2" : ""))
            let result = await s.run()
            #expect(result == .success(EvidenceClearRun(status: 0, output: want)), "clause 7.2 (seed \(seed), round \(round)): expected \(want.debugDescription) for the bytes \(bytes.map { String($0, radix: 16) }), got \(result)")
        }
        #expect(invalid > 60, "instrument fault (seed \(seed)): only \(invalid) generated outputs held invalid bytes")
    }
}
