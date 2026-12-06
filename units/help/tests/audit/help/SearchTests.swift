import Foundation
import Testing
import HelpContract
import Help

// help#3.2: searching the guide.

private func sec(_ id: String, _ title: String, _ markdown: String) -> GuideSection {
    GuideSection(id: id, title: title, symbol: "star", markdown: markdown)
}

private let s1 = sec("s1", "Links", "Use brackets")
private let s2 = sec("s2", "Tables", "Pipes")
private let s3 = sec("s3", "Code", "Fenced links")
private let chapterA = GuideChapter(id: "A", title: "A", sections: [s1, s2])
private let chapterB = GuideChapter(id: "B", title: "B", sections: [s3])
private let abChapters = [chapterA, chapterB]

private func shape(_ chapters: [GuideChapter]) -> String {
    chapters.map { "\($0.id)[\($0.sections.map(\.id).joined(separator: ","))]" }.joined(separator: " ")
}

private func filtered(_ chapters: [GuideChapter], _ query: String) -> String {
    shape(HelpUnit.filterGuide(chapters, query: query))
}

// clear-clause: help#3.2
@Test("help#3.2: example: links, padded PIPES, zzz and the empty query")
func searchExampleABC() {
    #expect(filtered(abChapters, "links") == "A[s1] B[s3]", "clause 3.2: \"links\": expected A[s1] B[s3], got \(filtered(abChapters, "links"))")
    #expect(filtered(abChapters, "  PIPES ") == "A[s2]", "clause 3.2: \"  PIPES \": expected A[s2], got \(filtered(abChapters, "  PIPES "))")
    #expect(filtered(abChapters, "zzz") == "", "clause 3.2: \"zzz\": expected nothing, got \(filtered(abChapters, "zzz"))")
    #expect(filtered(abChapters, "") == "A[s1,s2] B[s3]", "clause 3.2: \"\": expected A[s1,s2] B[s3], got \(filtered(abChapters, ""))")
}

// clear-clause: help#3.2
@Test("help#3.2: example: cafe does not match café, CAFÉ does")
func searchExampleAccents() {
    let chapters = [GuideChapter(id: "C", title: "C", sections: [sec("c1", "Drinks", "A café menu")])]
    #expect(filtered(chapters, "cafe") == "", "clause 3.2: \"cafe\": expected nothing, got \(filtered(chapters, "cafe"))")
    #expect(filtered(chapters, "CAFÉ") == "C[c1]", "clause 3.2: \"CAFÉ\": expected C[c1], got \(filtered(chapters, "CAFÉ"))")
}

// clear-clause: help#3.2
@Test("help#3.2: example: STRASSE matches Straße, and ss matches ß (full case folding)")
func searchExampleFullCaseFolding() {
    let street = [GuideChapter(id: "S", title: "S", sections: [sec("t1", "Straße", "A street"), sec("t2", "Strasbourg", "A city")])]
    #expect(filtered(street, "STRASSE") == "S[t1]", "clause 3.2: \"STRASSE\": expected S[t1], got \(filtered(street, "STRASSE"))")
    let sharp = [GuideChapter(id: "E", title: "E", sections: [sec("e1", "Eszett", "The letter ß"), sec("e2", "Plain s", "One s, then another s")])]
    #expect(filtered(sharp, "ss") == "E[e1]", "clause 3.2: \"ss\": expected E[e1], got \(filtered(sharp, "ss"))")
}

// clear-clause: help#3.2
@Test("help#3.2: ignoring case is Foundation's .caseInsensitive search: full folding, whole characters only, accents count")
func searchFoldsCaseAsFoundationDoes() {
    // Each result is what Foundation's .caseInsensitive search (no locale) gives, observed 2026-12-05.
    let cases: [(text: String, query: String, listed: Bool)] = [
        ("Grüße", "GRÜSSE", true),
        ("MASSE", "maße", true), // ß in the query finds ss in the text
        ("Fuß", "s", false), // no match inside the folded "ss" of one ß
        ("Fuß", "FUẞ", true), // capital sharp s
        ("ΟΔΟΣ", "οδος", true), // final sigma folds to sigma
        ("Kelvin", "\u{212A}ELVIN", true), // Kelvin sign
        ("ſtraße", "STRASSE", true), // long s
        ("ﬁle", "FILE", true), // fi ligature
        ("cafe\u{301}", "cafe", false), // a combining accent counts
        ("cafe\u{301}", "CAFÉ", true), // composed and decomposed é are the same text
        ("Links", "LINKS", true), // not Turkish casing, in any locale
        ("Links", "LİNKS", false),
        ("Links", "lınks", false),
    ]
    for (index, item) in cases.enumerated() {
        let reference = item.text.range(of: item.query, options: .caseInsensitive) != nil
        #expect(reference == item.listed, "instrument fault: Foundation's .caseInsensitive search now gives \(reference) for \(item.query.debugDescription) in \(item.text.debugDescription), not \(item.listed); clause 3.2 defers to it, so re-derive this case")
        let chapters = [GuideChapter(id: "F", title: "F", sections: [sec("f\(index)", "", item.text)])]
        let expected = item.listed ? "F[f\(index)]" : ""
        let actual = filtered(chapters, item.query)
        #expect(actual == expected, "clause 3.2: \(item.query.debugDescription) in \(item.text.debugDescription): expected \(expected.isEmpty ? "nothing" : expected), got \(actual.isEmpty ? "nothing" : actual)")
    }
}

// clear-clause: help#3.2
@Test("help#3.2: example: no-break and ideographic spaces trim, a white-space-only query lists all, inner double space does not match")
func searchExampleUnicodeSpaces() {
    #expect(filtered(abChapters, "\u{00A0}pipes\u{3000}") == "A[s2]", "clause 3.2: expected A[s2], got \(filtered(abChapters, "\u{00A0}pipes\u{3000}"))")
    #expect(filtered(abChapters, "\u{2003}\t") == "A[s1,s2] B[s3]", "clause 3.2: expected A[s1,s2] B[s3], got \(filtered(abChapters, "\u{2003}\t"))")
    #expect(filtered(abChapters, "use  brackets") == "", "clause 3.2: expected nothing, got \(filtered(abChapters, "use  brackets"))")
}

// clear-clause: help#3.2
@Test("help#3.2: every space separator and the tab trims at either end")
func searchTrimsEverySeparator() {
    let separators: [Unicode.Scalar] = ["\u{0020}", "\u{00A0}", "\u{1680}", "\u{2000}", "\u{2001}", "\u{2002}", "\u{2003}", "\u{2004}", "\u{2005}", "\u{2006}", "\u{2007}", "\u{2008}", "\u{2009}", "\u{200A}", "\u{202F}", "\u{205F}", "\u{3000}", "\t"]
    for separator in separators {
        let space = String(Character(separator))
        let hex = String(separator.value, radix: 16)
        #expect(filtered(abChapters, "\(space)pipes\(space)") == "A[s2]", "clause 3.2: U+\(hex) around \"pipes\": expected A[s2], got \(filtered(abChapters, "\(space)pipes\(space)"))")
        #expect(filtered(abChapters, "\(space)\(space)") == "A[s1,s2] B[s3]", "clause 3.2: only U+\(hex): expected all, got \(filtered(abChapters, "\(space)\(space)"))")
    }
}

// clear-clause: help#3.2
@Test("help#3.2: only the tab and the space separators trim: line breaks and the zero width space do not")
func searchKeepsLineBreaks() {
    // Line breaks, and U+200B, a format character (not a space separator) that Foundation's CharacterSet.whitespaces holds.
    let kept = ["\n", "\r", "\r\n", "\u{000B}", "\u{000C}", "\u{0085}", "\u{2028}", "\u{2029}", "\u{200B}"]
    for character in kept {
        let name = character.unicodeScalars.map { "U+" + String($0.value, radix: 16, uppercase: true) }.joined(separator: " ")
        // No section holds these, so a query that keeps one finds nothing.
        #expect(filtered(abChapters, "\(character)pipes\(character)") == "", "clause 3.2: \(name) around \"pipes\" is not trimmed: expected nothing, got \(filtered(abChapters, "\(character)pipes\(character)"))")
        #expect(filtered(abChapters, " \(character)\t") == "", "clause 3.2: \(name) inside padding is the search text: expected nothing, got \(filtered(abChapters, " \(character)\t"))")
    }
}

// clear-clause: help#3.2
@Test("help#3.2: matches the title or the Markdown, ignoring case, in chapter and section order, leaving out empty chapters")
func searchMatchesTitleOrMarkdownInOrder() {
    #expect(filtered(abChapters, "TABLES") == "A[s2]", "clause 3.2: title match: expected A[s2], got \(filtered(abChapters, "TABLES"))")
    #expect(filtered(abChapters, "BRACKETS") == "A[s1]", "clause 3.2: text match: expected A[s1], got \(filtered(abChapters, "BRACKETS"))")
    #expect(filtered(abChapters, "e") == "A[s1,s2] B[s3]", "clause 3.2: \"e\": expected A[s1,s2] B[s3], got \(filtered(abChapters, "e"))")
    #expect(filtered(abChapters, "fenced") == "B[s3]", "clause 3.2: chapter A has no match: expected B[s3], got \(filtered(abChapters, "fenced"))")
    let kept = HelpUnit.filterGuide(abChapters, query: "links")
    #expect(kept.map(\.title) == ["A", "B"], "clause 3.2: expected chapter titles kept [A, B], got \(kept.map(\.title))")
    #expect(kept.first?.sections == [s1], "clause 3.2: expected the matching section unchanged")
}

// clear-clause: help#3.2
@Test("help#3.2: must not match ignoring accents")
func searchIgnoresNoAccentFolding() {
    let chapters = [GuideChapter(id: "C", title: "C", sections: [sec("c1", "Résumé", "naïve façade")])]
    for query in ["resume", "RESUME", "naive", "facade"] {
        #expect(filtered(chapters, query) == "", "clause 3.2: \"\(query)\" must not match accented text: expected nothing, got \(filtered(chapters, query))")
    }
    #expect(filtered(chapters, "RÉSUMÉ") == "C[c1]", "clause 3.2: \"RÉSUMÉ\": expected C[c1], got \(filtered(chapters, "RÉSUMÉ"))")
    #expect(filtered(chapters, "naïve") == "C[c1]", "clause 3.2: \"naïve\": expected C[c1], got \(filtered(chapters, "naïve"))")
    let plain = [GuideChapter(id: "P", title: "P", sections: [sec("p1", "Cafe", "resume")])]
    #expect(filtered(plain, "café") == "", "clause 3.2: \"café\" must not match \"Cafe\": expected nothing, got \(filtered(plain, "café"))")
    // The same words with combining accents (decomposed): a query must not stop before the accent and match.
    let decomposed = [GuideChapter(id: "D", title: "D", sections: [sec("d1", "Re\u{301}sume\u{301}", "nai\u{308}ve fac\u{327}ade")])]
    for query in ["resume", "RESUME", "sume", "naive", "nai", "facade", "fac"] {
        #expect(filtered(decomposed, query) == "", "clause 3.2: \"\(query)\" must not match text with combining accents: expected nothing, got \(filtered(decomposed, query))")
    }
    #expect(filtered(decomposed, "RE\u{301}SUME\u{301}") == "D[d1]", "clause 3.2: the decomposed query in capitals: expected D[d1], got \(filtered(decomposed, "RE\u{301}SUME\u{301}"))")
}

// clear-clause: help#3.2
@Test("help#3.2: must not reorder by relevance")
func searchKeepsOrderNotRelevance() {
    let weak = sec("w", "Zebra", "mentions pipes once")
    let strong = sec("x", "Pipes", "pipes pipes pipes")
    let chapters = [GuideChapter(id: "A", title: "A", sections: [weak, strong]), GuideChapter(id: "B", title: "B", sections: [sec("y", "Pipes everywhere", "pipes")])]
    #expect(filtered(chapters, "pipes") == "A[w,x] B[y]", "clause 3.2: expected A[w,x] B[y], got \(filtered(chapters, "pipes"))")
}

// clear-clause: help#3.2
@Test("help#3.2: must not remove white space from inside the text")
func searchKeepsInnerWhiteSpace() {
    #expect(filtered(abChapters, "usebrackets") == "", "clause 3.2: \"usebrackets\": expected nothing, got \(filtered(abChapters, "usebrackets"))")
    #expect(filtered(abChapters, "use brackets") == "A[s1]", "clause 3.2: \"use brackets\": expected A[s1], got \(filtered(abChapters, "use brackets"))")
    #expect(filtered(abChapters, "use\u{00A0}brackets") == "", "clause 3.2: no-break space inside is not a plain space: expected nothing, got \(filtered(abChapters, "use\u{00A0}brackets"))")
    #expect(filtered(abChapters, "use   brackets") == "", "clause 3.2: three inner spaces: expected nothing, got \(filtered(abChapters, "use   brackets"))")
}

// clear-clause: help#3.2
@Test("help#3.2: an empty or white-space-only query returns the chapters unchanged")
func searchEmptyReturnsEverything() {
    for query in ["", " ", "\t", "\u{3000}\u{00A0}\u{2003} \t"] {
        let result = HelpUnit.filterGuide(abChapters, query: query)
        #expect(result == abChapters, "clause 3.2: query \(query.debugDescription): expected all chapters unchanged, got \(shape(result))")
    }
    let real = HelpUnit.guideChapters
    #expect(HelpUnit.filterGuide(real, query: "  ") == real, "clause 3.2: expected the whole guide for a blank query")
}

// clear-clause: help#3.2
@Test("help#3.2: no chapters in, no chapters out")
func searchNoChapters() {
    #expect(HelpUnit.filterGuide([], query: "x").isEmpty, "clause 3.2: expected [] for no chapters")
    #expect(HelpUnit.filterGuide([], query: "").isEmpty, "clause 3.2: expected [] for no chapters and an empty query")
}

// MARK: Property tests against the oracle

// Letters whose case folds in full or unusually (ß ẞ ſ, the Kelvin sign, sigmas, Turkish i's), a decomposed é, and white space.
private let alphabet: [Character] = ["a", "b", "e", "k", "l", "n", "s", "i", "p", "L", "K", "E", "S", "I", "é", "É", "e\u{301}", "ï", "ß", "ẞ", "ſ", "\u{212A}", "ı", "İ", "σ", "ς", "Σ", "|", ".", "-", " ", " ", "\u{00A0}", "\u{3000}", "\n", "\t"]
private let paddings: [Character] = [" ", "\u{00A0}", "\u{2003}", "\u{3000}", "\t", "\u{2009}", "\u{202F}"]

private func randomText(_ rng: inout SplitMix64, length: ClosedRange<Int>) -> String {
    String((0 ..< Int.random(in: length, using: &rng)).map { _ in alphabet.randomElement(using: &rng)! })
}

private func randomChapters(_ rng: inout SplitMix64) -> [GuideChapter] {
    var number = 0
    return (0 ..< Int.random(in: 0 ... 4, using: &rng)).map { c in
        let sections = (0 ..< Int.random(in: 1 ... 4, using: &rng)).map { _ -> GuideSection in
            number += 1
            return sec("s\(number)", randomText(&rng, length: 0 ... 8), randomText(&rng, length: 0 ... 30))
        }
        return GuideChapter(id: "c\(c)", title: "Chapter \(c)", sections: sections)
    }
}

private func swapCase(_ text: String, _ rng: inout SplitMix64) -> String {
    String(text.map { character -> Character in
        guard Bool.random(using: &rng) else { return character }
        let swapped = character.isUppercase ? character.lowercased() : character.uppercased()
        return swapped.count == 1 ? Character(swapped) : character
    })
}

private func randomQuery(_ rng: inout SplitMix64, chapters: [GuideChapter]) -> String {
    let pad = { (rng: inout SplitMix64) -> String in String((0 ..< Int.random(in: 0 ... 3, using: &rng)).map { _ in paddings.randomElement(using: &rng)! }) }
    let sections = chapters.flatMap(\.sections)
    switch Int.random(in: 0 ..< 5, using: &rng) {
    case 0, 1:
        // A slice of real text, case-flipped, padded.
        guard let section = sections.randomElement(using: &rng) else { return randomText(&rng, length: 0 ... 4) }
        let source = Array(Bool.random(using: &rng) ? section.title : section.markdown)
        guard !source.isEmpty else { return pad(&rng) }
        let from = Int.random(in: 0 ..< source.count, using: &rng)
        let to = Int.random(in: from ..< source.count, using: &rng) + 1
        return pad(&rng) + swapCase(String(source[from ..< to]), &rng) + pad(&rng)
    case 2:
        return pad(&rng) // white space only (maybe empty)
    case 3:
        // A slice of real text with accents stripped or added.
        guard let section = sections.randomElement(using: &rng) else { return "e" }
        let text = section.markdown.replacingOccurrences(of: "é", with: "e").replacingOccurrences(of: "e", with: "é")
        let source = Array(text)
        guard !source.isEmpty else { return "é" }
        let from = Int.random(in: 0 ..< source.count, using: &rng)
        let to = Int.random(in: from ..< source.count, using: &rng) + 1
        return pad(&rng) + String(source[from ..< to]) + pad(&rng)
    default:
        return pad(&rng) + randomText(&rng, length: 0 ... 5) + pad(&rng)
    }
}

// clear-clause: help#3.2
@Test("help#3.2: property: filterGuide agrees with the clause oracle over generated chapters and queries")
func searchAgreesWithOracle() {
    let seed = AuditSeed.make()
    var rng = SplitMix64(seed: seed)
    for iteration in 0 ..< 500 {
        let chapters = randomChapters(&rng)
        let query = randomQuery(&rng, chapters: chapters)
        let expected = GuideSearchOracle.filter(chapters, query: query)
        let actual = HelpUnit.filterGuide(chapters, query: query)
        #expect(actual == expected, "clause 3.2: seed \(seed), iteration \(iteration), query \(query.debugDescription): expected \(shape(expected)), got \(shape(actual))")
    }
}

// clear-clause: help#3.2
@Test("help#3.2: property: results are an order-preserving subset, and a white-space padded query gives the same result as the bare one")
func searchSubsetAndPaddingInvariant() {
    let seed = AuditSeed.make()
    var rng = SplitMix64(seed: seed)
    for iteration in 0 ..< 300 {
        let chapters = randomChapters(&rng)
        let core = randomText(&rng, length: 1 ... 4)
        let bare = HelpUnit.filterGuide(chapters, query: core)
        let padded = HelpUnit.filterGuide(chapters, query: "\u{00A0}\t " + core + "\u{3000} ")
        // The padded query trims to the core only when the core has no outer separators of its own; compare with the oracle's trimmed text.
        let reference = HelpUnit.filterGuide(chapters, query: GuideSearchOracle.trimmed(core))
        #expect(padded == reference, "clause 3.2: seed \(seed), iteration \(iteration), core \(core.debugDescription): padding changed the result: expected \(shape(reference)), got \(shape(padded))")
        // Subset in order.
        var chapterIndex = 0
        for chapter in bare {
            while chapterIndex < chapters.count, chapters[chapterIndex].id != chapter.id { chapterIndex += 1 }
            #expect(chapterIndex < chapters.count, "clause 3.2: seed \(seed), iteration \(iteration): result chapter \(chapter.id) is not in the input order")
            guard chapterIndex < chapters.count else { break }
            var sectionIndex = 0
            let source = chapters[chapterIndex].sections
            for section in chapter.sections {
                while sectionIndex < source.count, source[sectionIndex].id != section.id { sectionIndex += 1 }
                #expect(sectionIndex < source.count, "clause 3.2: seed \(seed), iteration \(iteration): result section \(section.id) is not in the input order")
                sectionIndex += 1
            }
            chapterIndex += 1
        }
    }
}

// clear-clause: help#3.2
@Test("help#3.2: property over the real guide: a section's own title, in any case and padding, finds that section")
func searchFindsRealSectionsByTitle() {
    let seed = AuditSeed.make()
    var rng = SplitMix64(seed: seed)
    let chapters = HelpUnit.guideChapters
    let all = chapters.flatMap(\.sections)
    for iteration in 0 ..< 200 {
        let section = all.randomElement(using: &rng)!
        let query = " " + swapCase(section.title, &rng) + "\u{2003}"
        let ids = HelpUnit.filterGuide(chapters, query: query).flatMap(\.sections).map(\.id)
        #expect(ids.contains(section.id), "clause 3.2: seed \(seed), iteration \(iteration), query \(query.debugDescription): expected \(section.id) among the results, got \(ids)")
        let expected = GuideSearchOracle.filter(chapters, query: query)
        #expect(HelpUnit.filterGuide(chapters, query: query) == expected, "clause 3.2: seed \(seed), iteration \(iteration), query \(query.debugDescription): expected \(shape(expected)), got \(shape(HelpUnit.filterGuide(chapters, query: query)))")
    }
}

// clear-clause: help#3.2
@Test("help#3.2: fuzz: arbitrary query strings never crash and keep the result inside the input")
func searchFuzz() {
    let seed = AuditSeed.make()
    var rng = SplitMix64(seed: seed)
    let chapters = HelpUnit.guideChapters
    let known = Set(chapters.flatMap(\.sections).map(\.id))
    for iteration in 0 ..< 200 {
        let scalars = (0 ..< Int.random(in: 0 ... 12, using: &rng)).compactMap { _ in Unicode.Scalar(UInt32.random(in: 0 ... 0x2FFF, using: &rng)) }
        let query = String(String.UnicodeScalarView(scalars))
        let result = HelpUnit.filterGuide(chapters, query: query)
        for section in result.flatMap(\.sections) {
            #expect(known.contains(section.id), "clause 3.2: seed \(seed), iteration \(iteration), query \(query.debugDescription): result holds unknown section \(section.id)")
        }
        #expect(result.allSatisfy { !$0.sections.isEmpty }, "clause 3.2: seed \(seed), iteration \(iteration): expected no empty chapters in the result, got \(shape(result))")
    }
}

// clear-clause: help#3.2
// clear-needs: app
@Test("help#3.2: the search ignores case the same way in every locale",
      .disabled("NOT RUN: needs app: launch CLEARView in Turkish (open -a CLEARView --args -AppleLanguages '(tr)' -AppleLocale tr_TR), open the guide and search LINKS: Links and Links & Images are listed, as in English; paste LİNKS (capital I with a dot, U+0130): neither is listed, as in English"))
func searchSameInEveryLocaleInRunningApp() {}

// clear-clause: help#3.3
// clear-needs: app
@Test("help#3.3: a search that hides the selected section keeps showing it, selection unchanged",
      .disabled("NOT RUN: needs app: show Tables, type links in the search field: the sidebar no longer lists Tables, but the page still shows Tables and the window title is unchanged; clear the search: Tables is highlighted again"))
func searchKeepsSelectionInRunningApp() {}

// clear-clause: help#3.3
// clear-needs: app
@Test("help#3.3: a search never changes the selection or clears the page",
      .disabled("NOT RUN: needs app: type a query with no matches (zzz): the page still shows the selected section; type, then delete the text: the selection never moved"))
func searchNeverChangesSelectionInRunningApp() {}

// clear-clause: help#3.3
@Test("help#3.3: filtering the guide never touches the navigation's selection")
func filterLeavesNavigationAlone() {
    let navigation = HelpUnit.makeGuideNavigation()
    navigation.selection = "tables"
    _ = HelpUnit.filterGuide(HelpUnit.guideChapters, query: "links")
    #expect(navigation.selection == "tables", "clause 3.3: expected the selection \"tables\" after a search, got \(String(describing: navigation.selection))")
    let shown = HelpUnit.displayedGuideSection(for: navigation.selection)
    #expect(shown.id == "tables", "clause 3.3: expected Tables still shown, got \(shown.id)")
}
