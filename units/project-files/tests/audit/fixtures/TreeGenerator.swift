import Foundation

/// A generated folder tree, described independently of the disk.
enum ModelNode {
    case markdown(String)
    case other(String)
    case folder(String, [ModelNode])
    case package(String, [ModelNode])
    case fileLink(String)      // symbolic link to a Markdown file outside the scanned folder
    case folderLink(String)    // symbolic link to a folder outside it
    case loopLink(String)      // symbolic link back to the scanned folder itself

    var name: String {
        switch self {
        case .markdown(let n), .other(let n), .folder(let n, _), .package(let n, _),
             .fileLink(let n), .folderLink(let n), .loopLink(let n): n
        }
    }
}

struct TreeGenerator {
    var rng: SplitMix64
    /// Odd characters in names (spaces, %, #, accents, emoji).
    var odd = false
    var maxDepth = 3

    init(seed: UInt64, odd: Bool = false) {
        rng = SplitMix64(seed: seed)
        self.odd = odd
    }

    static let words = ["a", "B", "c", "Docs", "spec", "REV", "x", "Zeta", "alpha", "notes", "my file", "guide", "Z", "m", "deltas"]
    static let oddParts = ["%", "#", " ", "é", "日本", "😀", "'", "(1)", "&", "+", "?", "=", "~", "@", "[x]"]

    mutating func stem() -> String {
        var s = rng.pick(Self.words)
        switch rng.int(0...9) {
        case 4...6: s += String(rng.int(1...12))
        case 7...8: s += "-" + String(rng.int(1...12))
        default: break
        }
        if odd && rng.chance(60) { s += rng.pick(Self.oddParts) + rng.pick(["", "b", "7"]) }
        return s
    }

    mutating func tree() -> [ModelNode] { level(depth: 0) }

    mutating func level(depth: Int) -> [ModelNode] {
        var used: [String] = []
        var nodes: [ModelNode] = []
        let count = rng.int(0...(depth == 0 ? 7 : 5))
        for _ in 0..<count {
            let roll = rng.int(0...99)
            var name = stem()
            let node: ModelNode
            switch roll {
            case 0..<38:
                name += rng.pick([".md", ".md", ".MD", ".markdown", ".Markdown"])
                node = .markdown(name)
            case 38..<50:
                name += rng.pick([".txt", ".png", "", ".mdx", ".md.txt", ".swift"])
                node = .other(name)
            case 50..<72 where depth < maxDepth:
                name += rng.pick(["", "", "", ".xcassets", ".docc"])
                node = .folder(name, level(depth: depth + 1))
            case 72..<80 where depth < maxDepth:
                name += rng.pick([".app", ".bundle", ".xcodeproj"])
                node = .package(name, level(depth: depth + 1) + [.markdown("inside.md")])
            case 80..<86:
                name += rng.pick([".md", ".txt"])
                node = .fileLink(name)
            case 86..<91: node = .folderLink(name)
            case 91..<94: node = .loopLink(name)
            case 94..<100 where depth < maxDepth:
                name = "." + name
                if rng.chance(50) {
                    name += ".md"
                    node = .markdown(name)
                } else {
                    node = .folder(name, level(depth: depth + 1) + [.markdown("z.md")])
                }
            default:
                name += ".txt"
                node = .other(name)
            }
            let finalName = node.name
            if used.contains(where: { $0.lowercased() == finalName.lowercased() || $0.localizedStandardCompare(finalName) == .orderedSame }) {
                continue
            }
            used.append(finalName)
            nodes.append(node)
        }
        return nodes
    }
}
