import Foundation

/// Runs `/usr/bin/git` in temporary repositories, to make fixtures. The evidence reader never does.
nonisolated enum Git {
    struct Failure: Error, CustomStringConvertible { let description: String }

    static let environment: [String: String] = [
        "PATH": "/usr/bin:/bin",
        "HOME": NSTemporaryDirectory(),
        "GIT_CONFIG_GLOBAL": "/dev/null",
        "GIT_CONFIG_SYSTEM": "/dev/null",
        "GIT_AUTHOR_NAME": "Audit", "GIT_AUTHOR_EMAIL": "audit@example.invalid",
        "GIT_COMMITTER_NAME": "Audit", "GIT_COMMITTER_EMAIL": "audit@example.invalid",
        "GIT_TERMINAL_PROMPT": "0",
    ]

    @discardableResult
    static func run(_ args: [String], in dir: URL, stdin: String? = nil, env: [String: String] = [:]) throws -> String {
        var inputFile: URL?
        if let stdin {
            let file = FileManager.default.temporaryDirectory.appendingPathComponent("git-in-\(UUID().uuidString)")
            try Data(stdin.utf8).write(to: file)
            inputFile = file
        }
        defer { if let inputFile { try? FileManager.default.removeItem(at: inputFile) } }
        // evidence#5.1's no-spawn check lowers this process's process limit for a moment; a fixture's spawn then fails
        // with EAGAIN, so it waits and tries again.
        var attempt = 0
        while true {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
            process.arguments = args
            process.currentDirectoryURL = dir
            process.environment = environment.merging(env) { $1 }
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            if let inputFile { process.standardInput = try FileHandle(forReadingFrom: inputFile) } else { process.standardInput = FileHandle.nullDevice }
            do { try process.run() } catch let error as NSError where error.domain == NSPOSIXErrorDomain && error.code == Int(EAGAIN) {
                attempt += 1
                guard attempt <= 100 else {
                    throw Failure(description: "git \(args.joined(separator: " ")) couldn't start for 5 s (EAGAIN): this process's process limit is still lowered, so no program can start")
                }
                Thread.sleep(forTimeInterval: 0.05)
                continue
            }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            return try finish(process, data, args)
        }
    }

    private static func finish(_ process: Process, _ data: Data, _ args: [String]) throws -> String {
        let output = String(decoding: data, as: UTF8.self)
        guard process.terminationStatus == 0 else {
            throw Failure(description: "git \(args.joined(separator: " ")) failed (\(process.terminationStatus)): \(output)")
        }
        return output
    }
}

extension Project {
    @discardableResult
    func git(_ args: [String]) throws -> String { try Git.run(args, in: root) }

    /// `git init` in the project folder, with automatic gc off.
    func initGit(sha256: Bool = false) throws {
        try git(["init", "-q", "-b", "main"] + (sha256 ? ["--object-format=sha256"] : []))
        try git(["config", "gc.auto", "0"])
    }

    /// Makes `refs/heads/<branch>` a commit whose tree holds exactly `files` (paths with `/`), on top of the branch's
    /// previous commit if it has one. Uses plumbing only and leaves no index behind.
    @discardableResult
    func commitRecords(_ files: [String: String], branch: String = "clear-records", in repo: URL? = nil) throws -> String {
        let dir = repo ?? root
        let scratch = FileManager.default.temporaryDirectory.appendingPathComponent("records-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: scratch, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: scratch) }
        let paths = files.keys.sorted()
        var blobFiles: [String] = []
        for (i, path) in paths.enumerated() {
            let file = scratch.appendingPathComponent("b\(i)")
            try Data(files[path]!.utf8).write(to: file)
            blobFiles.append(file.path)
        }
        let hashes = try Git.run(["hash-object", "-w", "--stdin-paths"], in: dir, stdin: blobFiles.joined(separator: "\n") + "\n")
            .split(separator: "\n").map(String.init)
        guard hashes.count == paths.count else { throw Git.Failure(description: "hash-object gave \(hashes.count) hashes for \(paths.count) files") }
        let indexEnv = ["GIT_INDEX_FILE": scratch.appendingPathComponent("index").path]
        let info = zip(hashes, paths).map { "100644 \($0)\t\($1)" }.joined(separator: "\n") + "\n"
        try Git.run(["update-index", "--add", "--index-info"], in: dir, stdin: info, env: indexEnv)
        let tree = try Git.run(["write-tree"], in: dir, env: indexEnv).trimmingCharacters(in: .whitespacesAndNewlines)
        var args = ["commit-tree", tree, "-m", "records"]
        if let parent = try? Git.run(["rev-parse", "--verify", "--quiet", "refs/heads/\(branch)"], in: dir)
            .trimmingCharacters(in: .whitespacesAndNewlines), !parent.isEmpty {
            args += ["-p", parent]
        }
        let commit = try Git.run(args, in: dir).trimmingCharacters(in: .whitespacesAndNewlines)
        try Git.run(["update-ref", "refs/heads/\(branch)", commit], in: dir)
        return commit
    }
}

extension Project {
    /// The pack object types (6 = delta by offset, 7 = delta by object name) of every object in every pack.
    func packObjectTypes(gitDir: String = ".git") throws -> [Int] {
        let packs = url("\(gitDir)/objects/pack")
        let names = (try? FileManager.default.contentsOfDirectory(atPath: packs.path)) ?? []
        var types: [Int] = []
        for idx in names where idx.hasSuffix(".idx") {
            let listing = try Git.run(["verify-pack", "-v", packs.appendingPathComponent(idx).path], in: root)
            let bytes = try Data(contentsOf: packs.appendingPathComponent(idx.replacingOccurrences(of: ".idx", with: ".pack")))
            for line in listing.split(separator: "\n") {
                let fields = line.split(separator: " ", omittingEmptySubsequences: true)
                guard fields.count >= 5, ["blob", "tree", "commit", "tag"].contains(String(fields[1])),
                      let offset = Int(fields[4]), offset < bytes.count else { continue }
                types.append(Int((bytes[offset] >> 4) & 7))
            }
        }
        return types
    }
}
