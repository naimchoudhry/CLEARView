import Foundation

/// The page of a file that isn't a Markdown file, written from viewer-window#5.17 alone.
nonisolated enum TextFileOracle {
    /// The language of the code block, or nil for none. For a name with no extension whose first line
    /// starts with `#!`, the words are those after the `#!`, between spaces, tabs and `/`; a python word wins over a
    /// shell word.
    static func language(name: String, text: String) -> String? {
        let lower = name.lowercased()
        for (ext, language) in [(".yaml", "yaml"), (".yml", "yaml"), (".json", "json"), (".swift", "swift"), (".py", "python"), (".sh", "bash")]
        where lower.hasSuffix(ext) { return language }
        guard !name.contains(".") else { return nil }
        // The first line ends at the first line break; CR LF is one `Character`, and a newline.
        let first = String(text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).first ?? "")
        guard first.hasPrefix("#!") else { return nil }
        let words = first.dropFirst(2).split { $0 == " " || $0 == "\t" || $0 == "/" }.map(String.init)
        if words.contains(where: { $0.hasPrefix("python") }) { return "python" }
        if words.contains(where: { ["sh", "bash", "zsh"].contains($0) }) { return "bash" }
        return nil
    }
}
