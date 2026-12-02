import Foundation

/// The Markdown converter and code tokenizer from Markdown Studio 2.0, copied unmodified.
///
/// - `markdown.js` defines one global, `Markdown`, with `Markdown.toHTML(markdown) -> String`.
/// - `syntax.js` defines one global, `Syntax`, with `Syntax.language(name)`, `Syntax.tokenize(code, language)` and
///   `Syntax.TYPES`.
///
/// Their `clear-implements` tags cite Markdown Studio's own specs (markdown-conversion, syntax-colouring,
/// web-content-safety), not CLEARView's.
public enum MarkdownStudioScripts {
    /// The source of `markdown.js`.
    public static var converterSource: String { resource("markdown") }
    /// The source of `syntax.js`.
    public static var tokenizerSource: String { resource("syntax") }

    private static func resource(_ name: String) -> String {
        guard let url = Bundle.module.url(forResource: name, withExtension: "js", subdirectory: "Resources"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return "" }
        return text
    }
}
