// clear-implements: evidence#5.1
// clear-implements: evidence#6.2
// clear-implements: evidence#6.5
// clear-implements: evidence#6.6
import EvidenceContract
import Foundation

/// The remaining tasks list that `clear/bin/clear todo` writes to `clear/todo.json`, read as it is written: the reader
/// works out no task (evidence#6.5), only whether what the list was worked out from has changed since (evidence#6.2).
nonisolated enum TasksList {
    static let path = "clear/todo.json"

    /// The list in `folder`, or nil when it holds no `clear/todo.json` (evidence#6.5).
    static func read(in folder: ProjectFolder) throws(EvidenceError) -> EvidenceTaskList? {
        guard folder.isFile("clear/rules.md") else { throw .notACLEARProject }
        guard FileManager.default.fileExists(atPath: folder.url(of: path).path(percentEncoded: false)) else {
            return nil
        }
        let data: Data
        do {
            data = try folder.data(path)
        } catch {
            throw .unreadable("\(path) can't be read.")
        }
        guard let text = String(data: data, encoding: .utf8) else { throw .unreadable("\(path) isn't UTF-8 text.") }
        let json: JSONValue
        do {
            json = try JSONValue.parse(text)
        } catch .tooDeep {
            throw .unreadable("\(path) nests arrays or objects more than \(JSONValue.deepest) deep, "
                + "past what CLEARView reads.")
        } catch {
            throw .unreadable("\(path) isn't JSON.")
        }
        guard case .object(let list) = json else { throw .unreadable("\(path) doesn't hold a JSON object.") }
        guard let format = list["format"] else { throw .unreadable("\(path) doesn't give its format.") }
        guard case .number(let written) = format else {
            throw .unreadable("\(path) gives its format as \(format.shown), which isn't a number; "
                + "CLEARView reads format 1.")
        }
        guard Double(written) == 1 else {
            throw .unreadable("\(path) is in format \(written); CLEARView reads format 1.")
        }
        guard case .string(let writtenAt)? = list["written_at"] else {
            throw .unreadable("\(path) doesn't say when it was written (written_at).")
        }
        guard case .array(let entries)? = list["tasks"] else { throw .unreadable("\(path) has no list of tasks.") }
        var tasks: [EvidenceTask] = []
        var ids: Set<String> = []
        for (index, entry) in entries.enumerated() {
            let task = try self.task(entry, number: index + 1)
            guard ids.insert(task.id).inserted else {
                throw .unreadable("Two tasks in \(path) have the id \"\(task.id)\".")
            }
            tasks.append(task)
        }
        return EvidenceTaskList(writtenAt: writtenAt, tasks: tasks, isOutOfDate: isOutOfDate(list["inputs"], in: folder))
    }

    /// A task as written: its five strings, the others where they are strings (evidence#6.5), and its actions
    /// (evidence#6.6).
    private static func task(_ entry: JSONValue, number: Int) throws(EvidenceError) -> EvidenceTask {
        guard case .object(let fields) = entry else {
            throw .unreadable("Task \(number) in \(path) isn't a JSON object.")
        }
        func text(_ name: String) -> String? {
            if case .string(let value)? = fields[name] { value } else { nil }
        }
        var strings: [String: String] = [:]
        for name in ["id", "for", "kind", "what", "why"] {
            guard let value = text(name) else {
                throw .unreadable("Task \(number) in \(path) has no \(name).")
            }
            strings[name] = value
        }
        let owner: EvidenceTaskOwner
        switch strings["for"] {
        case "person": owner = .person
        case "agent": owner = .agent
        default:
            throw .unreadable("Task \(number) in \(path) is for \"\(strings["for"] ?? "")\", "
                + "which is neither \"person\" nor \"agent\".")
        }
        return EvidenceTask(id: strings["id"] ?? "", waitsOn: owner, kind: kind(strings["kind"] ?? ""),
                            what: strings["what"] ?? "", subject: text("subject"), why: strings["why"] ?? "",
                            spec: text("spec"), ticket: text("ticket"), clause: text("clause"), path: text("path"),
                            command: text("command"), actions: try actions(fields["actions"], task: number))
    }

    /// A task's actions as written, in the file's order, or none when it has no `actions` (evidence#6.6).
    private static func actions(_ value: JSONValue?, task number: Int) throws(EvidenceError) -> [EvidenceTaskAction] {
        guard let value else { return [] }
        guard case .array(let entries) = value else {
            throw .unreadable("Task \(number) in \(path) gives its actions as \(value.shown), which isn't a list.")
        }
        var actions: [EvidenceTaskAction] = []
        for (index, entry) in entries.enumerated() {
            let action = "Action \(index + 1) of task \(number) in \(path)"
            guard case .object(let fields) = entry else { throw .unreadable("\(action) isn't a JSON object.") }
            guard case .string(let name)? = fields["action"] else { throw .unreadable("\(action) has no action.") }
            guard case .array(let items)? = fields["args"] else {
                throw .unreadable("\(action) has no list of arguments (args).")
            }
            var arguments: [String] = []
            for item in items {
                guard case .string(let argument) = item else {
                    throw .unreadable("\(action) has an argument, \(item.shown), that isn't a string.")
                }
                arguments.append(argument)
            }
            let note: String? = if case .string(let text)? = fields["note"] { text } else { nil }
            // Only `"times": true` asks for the times; anything else there is false, not unreadable (evidence#6.6).
            let times = if case .bool(true)? = fields["times"] { true } else { false }
            actions.append(EvidenceTaskAction(kind: actionKind(name), arguments: arguments, note: note, times: times))
        }
        return actions
    }

    private static func actionKind(_ text: String) -> EvidenceTaskActionKind {
        switch text {
        case "approve": .approve
        case "pass": .pass
        case "fail": .fail
        case "renew": .renew
        case "sign": .sign
        case "run": .run
        default: .other(text)
        }
    }

    private static func kind(_ text: String) -> EvidenceTaskKind {
        switch text {
        case "gate1": .gate1
        case "gate2": .gate2
        case "handcheck": .handCheck
        case "process": .processDelta
        case "report": .report
        case "observe": .observe
        case "findings": .findings
        case "backlog": .backlog
        default: .other(text)
        }
    }

    /// Whether the files or branches the list was worked out from have changed since it was written: it is when the
    /// list records no `inputs` as `clear/bin/clear todo` writes them, when the files its paths name no longer have
    /// its fingerprint, or when a branch it names no longer names the commit it records, as written (evidence#6.2).
    private static func isOutOfDate(_ inputs: JSONValue?, in folder: ProjectFolder) -> Bool {
        guard case .object(let inputs)? = inputs,
              case .array(let items)? = inputs["paths"],
              case .string(let recorded)? = inputs["fingerprint"],
              case .object(let refs)? = inputs["refs"] else { return true }
        var paths: [String] = []
        for item in items {
            guard case .string(let path) = item else { return true }
            paths.append(path)
        }
        guard let fingerprint = try? EvidenceFingerprint.of(files: files(named: paths, in: folder), in: folder),
              fingerprint == recorded else { return true }
        let repository = try? GitRepository.commonDirectory(in: folder.url)
        for (name, value) in refs {
            let commit = repository.flatMap { GitRepository.commitName(ofBranch: name, in: $0) }
            switch value {
            case .null:
                if commit != nil { return true }
            case .string(let recorded):
                if commit != recorded { return true }
            default:
                return true
            }
        }
        return false
    }

    /// Each file that is one of `paths` or under one that is a folder, once, leaving out `.DS_Store` files and
    /// anything in a `.build` or `xcuserdata` folder (evidence#6.2). A path names a file or a folder as 3.1 writes a
    /// path, by the names the folder stores, one slash apart: on a volume that ignores case, `B.txt` doesn't name the
    /// file stored as `b.txt`, and `specs/`, `./specs` and `/specs` name nothing.
    static func files(named paths: [String], in folder: ProjectFolder) -> [String] {
        var listings: [String: [String]] = [:]
        var files: Set<String> = []
        for given in paths {
            guard let path = storedPath(given, in: folder, listings: &listings) else { continue }
            if folder.isFile(path) {
                files.insert(path)
            } else if folder.isDirectory(path) {
                files.formUnion(folder.files(under: path))
            }
        }
        return files.filter(isCounted).sorted(by: Paths.byBytes)
    }

    /// `path` with each of its names as its folder lists it, matched as Swift compares text; nil when a name is
    /// empty or not listed. `listings` keeps each folder's names, read once.
    private static func storedPath(_ path: String, in folder: ProjectFolder,
                                   listings: inout [String: [String]]) -> String? {
        var stored = ""
        for name in path.split(separator: "/", omittingEmptySubsequences: false) {
            guard !name.isEmpty else { return nil }
            if listings[stored] == nil {
                let location = folder.url(of: stored).path(percentEncoded: false)
                listings[stored] = (try? FileManager.default.contentsOfDirectory(atPath: location)) ?? []
            }
            guard let match = listings[stored]?.first(where: { $0 == name }) else { return nil }
            stored = stored.isEmpty ? match : stored + "/" + match
        }
        return stored.isEmpty ? nil : stored
    }

    private static func isCounted(_ path: String) -> Bool {
        let parts = path.split(separator: "/")
        guard let name = parts.last, name != ".DS_Store" else { return false }
        return !parts.dropLast().contains { $0 == ".build" || $0 == "xcuserdata" }
    }
}
