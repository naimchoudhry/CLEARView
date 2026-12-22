import HelpContract

/// The listings the evidence of help#5.4 asks the page for.
enum ClearCommandListings {
    static let notAllowed = ClearCommandListing.notAllowed(project: "P")
    static let noProject = ClearCommandListing.noProject
    static let checking = ClearCommandListing.checking(project: "P")
    static let listsNothing = ClearCommandListing.listsNothing(project: "P")
    static let unreadable = ClearCommandListing.unreadable(project: "P", reason: "No command.")
    static func lists(_ subcommands: [String]) -> ClearCommandListing { .lists(project: "P", subcommands: subcommands) }

    /// Every listing that doesn't give the subcommands the command lists: the page then holds every command.
    static let withoutSubcommands: [(String, ClearCommandListing)] = [
        ("noProject", noProject), ("notAllowed", notAllowed), ("checking", checking), ("listsNothing", listsNothing), ("unreadable", unreadable),
    ]
}
