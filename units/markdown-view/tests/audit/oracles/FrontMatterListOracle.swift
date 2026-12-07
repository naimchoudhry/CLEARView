import Foundation

/// The listing rule of markdown-view#1.11, written from the clause alone. It takes the lines between the front
/// matter's first and closing lines and gives the entries the `dl` lists, each a name and a value.
///
/// "A line that starts with none of a space, a tab, `#` and `-`, and has a `:` with a space, a tab or the line's end
/// after it, starts a field: its name is the text before the first such `:`, and its value the rest, without spaces
/// or tabs at its ends. A line that starts with a space, a tab or `-` adds a line to the entry before it; the added
/// lines lose the indent they all share, and an empty value with lines added is just those lines. A blank line is
/// passed over. Any other line ... is an entry of its own with an empty name."
nonisolated enum FrontMatterListOracle {
    struct Entry: Equatable { var name: String; var value: String; var added: [String] = [] }

    static func isSpaceOrTab(_ c: Character) -> Bool { c == " " || c == "\t" }

    /// The text without spaces or tabs at its ends (and no other white space).
    static func trim(_ text: Substring) -> String {
        var s = text
        while let f = s.first, isSpaceOrTab(f) { s.removeFirst() }
        while let l = s.last, isSpaceOrTab(l) { s.removeLast() }
        return String(s)
    }

    /// The field a line starts, if it starts one.
    static func field(_ line: String) -> (name: String, value: String)? {
        guard let first = line.first, !isSpaceOrTab(first), first != "#", first != "-" else { return nil }
        let chars = Array(line)
        for i in chars.indices where chars[i] == ":" {
            if i + 1 == chars.count || isSpaceOrTab(chars[i + 1]) {
                return (String(chars[0..<i]), trim(Substring(String(chars[(i + 1)...]))))
            }
        }
        return nil
    }

    static func entries(of lines: [String]) -> [(name: String, value: String)] {
        var entries: [Entry] = []
        for line in lines {
            guard let first = line.first else { continue }   // a blank line is passed over
            if let f = field(line) {
                entries.append(Entry(name: f.name, value: f.value))
            } else if (isSpaceOrTab(first) || first == "-"), !entries.isEmpty {
                entries[entries.count - 1].added.append(line)
            } else {
                entries.append(Entry(name: "", value: trim(Substring(line))))
            }
        }
        return entries.map { entry in
            guard !entry.added.isEmpty else { return (entry.name, entry.value) }
            let shared = entry.added.map { $0.prefix(while: isSpaceOrTab).count }.min() ?? 0
            let lines = entry.added.map { String($0.dropFirst(shared)) }
            return (entry.name, ((entry.value.isEmpty ? [] : [entry.value]) + lines).joined(separator: "\n"))
        }
    }
}
