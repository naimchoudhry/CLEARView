import Foundation

/// What help#5.3 says the CLEAR Command page keeps and names when the listing gives `subcommands`, worked out from
/// the clause alone.
struct ClearCommandExpectation {
    /// The commands the page keeps, in the page's order.
    let kept: [String]
    /// The group titles that keep at least one command, in order.
    let groupTitles: [String]
    /// What the command lists that the page doesn't name, in the listing's order, without repeats.
    let own: [String]
    /// What the page names that the command doesn't list, in the page's order.
    let notListed: [String]

    init(subcommands: [String]) {
        let listed = Set(subcommands)
        kept = ClearCommandCatalog.all.filter(listed.contains)
        groupTitles = ClearCommandCatalog.groups.filter { group in group.commands.contains(where: listed.contains) }.map(\.title)
        var seen = Set<String>()
        let known = Set(ClearCommandCatalog.all)
        own = subcommands.filter { !known.contains($0) && seen.insert($0).inserted }
        notListed = ClearCommandCatalog.all.filter { !listed.contains($0) }
    }
}
