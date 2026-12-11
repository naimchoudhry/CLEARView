// clear-implements: evidence#8.1
import EvidenceContract
import Foundation

/// What `clear/bin/clear capabilities` printed, read as format 1 (evidence#8.1).
nonisolated enum Capabilities {
    static func read(status: Int32, output: String) -> EvidenceCapabilities {
        guard status == 0 else { return .listsNothing }
        let json: JSONValue
        do {
            json = try JSONValue.parse(output)
        } catch .tooDeep {
            return .unreadable("What clear/bin/clear capabilities printed nests arrays or objects more than "
                + "\(JSONValue.deepest) deep, past what CLEARView reads.")
        } catch {
            return .unreadable("What clear/bin/clear capabilities printed isn't JSON.")
        }
        guard case .object(let object) = json else {
            return .unreadable("What clear/bin/clear capabilities printed isn't a JSON object.")
        }
        guard case .number(let written)? = object["format"] else {
            return .unreadable("clear/bin/clear capabilities doesn't give its format as a number.")
        }
        guard Double(written) == 1 else {
            return .unreadable("clear/bin/clear capabilities is in format \(written); CLEARView reads format 1.")
        }
        guard case .array(let entries)? = object["subcommands"] else {
            return .unreadable("clear/bin/clear capabilities gives no list of subcommands.")
        }
        var subcommands: [String] = []
        for entry in entries {
            guard case .string(let name) = entry else {
                return .unreadable("clear/bin/clear capabilities lists \(entry.shown) as a subcommand, which isn't a "
                    + "string.")
            }
            subcommands.append(name)
        }
        return .lists(subcommands)
    }
}
