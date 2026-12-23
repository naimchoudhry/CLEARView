import Foundation
import Testing
import HelpContract
import Help

// help#4.1 (view), #4.3, #4.18: Version History.

private let months = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

private func releaseHeadings(_ markdown: String) -> [String] {
    markdown.components(separatedBy: "\n").filter { $0.hasPrefix("## ") }
}

private func versionNumbers(of heading: String) -> [Int] {
    let text = heading.dropFirst(3).components(separatedBy: " — ")[0]
    return text.split(separator: ".").map { Int($0) ?? -1 }
}

// clear-clause: help#4.18
@Test("help#4.18: example: the page for 1.5.6 (17) starts with the title, the running version and the 1.5.6 release")
func versionPageStarts() {
    let page = HelpUnit.versionHistoryMarkdown(currentVersion: "1.5.6 (17)")
    let prefix = "# Version History\n\nYou're using CLEARView **1.5.6 (17)**.\n\n## 1.5.6 — December 2026"
    #expect(page.hasPrefix(prefix), "clause 4.18: expected the page to start with \(prefix.debugDescription), got \(String(page.prefix(prefix.count + 10)).debugDescription)")
}

// clear-clause: help#4.18
@Test("help#4.18: example: the release headings run 1.5.6, 1.5.5, 1.5.4, 1.5.3, 1.5.2, 1.5.1, 1.5, 1.4.2, 1.4.1, 1.4, 1.3, 1.2.2, 1.2.1, 1.2, 1.1.2, 1.1 then 1.0")
func versionReleaseHeadings() {
    let headings = releaseHeadings(HelpUnit.versionHistoryMarkdown(currentVersion: "1.5.6 (17)"))
    let expected = ["## 1.5.6 — December 2026", "## 1.5.5 — December 2026", "## 1.5.4 — December 2026", "## 1.5.3 — December 2026", "## 1.5.2 — December 2026", "## 1.5.1 — December 2026", "## 1.5 — December 2026", "## 1.4.2 — December 2026", "## 1.4.1 — December 2026", "## 1.4 — December 2026", "## 1.3 — December 2026", "## 1.2.2 — December 2026", "## 1.2.1 — December 2026", "## 1.2 — December 2026", "## 1.1.2 — December 2026", "## 1.1 — December 2026", "## 1.0 — December 2026"]
    #expect(headings.prefix(expected.count).elementsEqual(expected), "clause 4.18: expected the first headings \(expected), got \(headings)")
}

// clear-clause: help#4.18
@Test("help#4.18: every release heading is \"## <version> — <Month Year>\", newest first")
func versionHeadingsWellFormedAndOrdered() {
    let headings = releaseHeadings(HelpUnit.versionHistoryMarkdown(currentVersion: "1.1 (2)"))
    #expect(!headings.isEmpty, "clause 4.18: expected at least one release heading, got none")
    var previous: [Int]?
    for heading in headings {
        let parts = heading.dropFirst(3).components(separatedBy: " — ")
        #expect(parts.count == 2, "clause 4.18: expected \"## <version> — <Month Year>\", got \(heading.debugDescription)")
        guard parts.count == 2 else { continue }
        let date = parts[1].split(separator: " ")
        #expect(date.count == 2 && months.contains(String(date[0])) && date[1].count == 4 && Int(date[1]) != nil, "clause 4.18: expected a \"Month Year\" date, got \(parts[1].debugDescription)")
        let numbers = versionNumbers(of: heading)
        #expect(!numbers.contains(-1) && !numbers.isEmpty, "clause 4.18: expected a dotted version number, got \(parts[0].debugDescription)")
        if let previous { #expect(numbers.lexicographicallyPrecedes(previous), "clause 4.18: expected newest first, got \(numbers) after \(previous)") }
        previous = numbers
    }
}

// clear-clause: help#4.18
@Test("help#4.18: each release lists what it brought")
func versionReleasesHaveContent() {
    let lines = HelpUnit.versionHistoryMarkdown(currentVersion: "1.1 (2)").components(separatedBy: "\n")
    var index = 0
    while index < lines.count {
        guard lines[index].hasPrefix("## ") else { index += 1; continue }
        var end = index + 1
        while end < lines.count, !lines[end].hasPrefix("## ") { end += 1 }
        let body = lines[(index + 1) ..< end].filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        #expect(!body.isEmpty, "clause 4.18: expected release \(lines[index].debugDescription) to list what it brought, got an empty body")
        index = end
    }
}

// clear-clause: help#4.18
@Test("help#4.18: property: the layout holds for any running version text, which appears once in bold; the releases do not depend on it")
func versionLayoutProperty() {
    let seed = AuditSeed.make()
    var rng = SplitMix64(seed: seed)
    let characters = Array("0123456789.() ?abcxyzé*_#")
    let baseline = releaseHeadings(HelpUnit.versionHistoryMarkdown(currentVersion: "1.1 (2)"))
    for iteration in 0 ..< 200 {
        let version = String((0 ..< Int.random(in: 1 ... 12, using: &rng)).map { _ in characters.randomElement(using: &rng)! })
        let page = HelpUnit.versionHistoryMarkdown(currentVersion: version)
        let prefix = "# Version History\n\nYou're using CLEARView **\(version)**.\n\n## "
        #expect(page.hasPrefix(prefix), "clause 4.18: seed \(seed), iteration \(iteration), version \(version.debugDescription): expected the page to start with \(prefix.debugDescription), got \(String(page.prefix(prefix.count + 10)).debugDescription)")
        // Compare the releases only when the version text itself adds no heading lines.
        #expect(Array(releaseHeadings(page).suffix(baseline.count)) == baseline, "clause 4.18: seed \(seed), iteration \(iteration), version \(version.debugDescription): the release headings changed")
    }
}

// clear-clause: help#4.1
// clear-needs: display
@Test("help#4.1: the Version History view shows the page it is given through the app's renderer",
      .enabled(if: AuditEnvironment.provides("display")))
func versionHistoryViewRendersMarkdown() async {
    let markdown = HelpUnit.versionHistoryMarkdown(currentVersion: "1.1 (2)")
    let recorder = RenderRecorder()
    let seen = await recorder.host(HelpUnit.makeVersionHistoryView(markdown: markdown, render: recorder.render)) { $0 == markdown }
    #expect(seen, "clause 4.1: the Version History view never passed the page to the renderer (rendered \(recorder.markdowns.map(\.count)) characters)")
}

// clear-clause: help#4.1
// clear-needs: app
@Test("help#4.1: the page is read-only and follows the app's zoom and appearance",
      .disabled("NOT RUN: needs app: open Version History: text cannot be edited; zoom (⌘+, ⌘−, ⌘0) and dark mode change the page"))
func versionHistoryReadOnlyInRunningApp() {}

// clear-clause: help#4.3
@Test("help#4.3: version and build from the bundle info")
func versionTextBoth() {
    let text = HelpUnit.versionText(bundleInfo: ["CFBundleShortVersionString": "1.1", "CFBundleVersion": "2"])
    #expect(text == "1.1 (2)", "clause 4.3: expected \"1.1 (2)\", got \(text.debugDescription)")
}

// clear-clause: help#4.3
@Test("help#4.3: a missing build is \"?\", and a missing bundle is \"? (?)\"")
func versionTextMissing() {
    let noBuild = HelpUnit.versionText(bundleInfo: ["CFBundleShortVersionString": "1.1"])
    #expect(noBuild == "1.1 (?)", "clause 4.3: expected \"1.1 (?)\", got \(noBuild.debugDescription)")
    let none = HelpUnit.versionText(bundleInfo: nil)
    #expect(none == "? (?)", "clause 4.3: expected \"? (?)\", got \(none.debugDescription)")
}

// clear-clause: help#4.3
@Test("help#4.3: a missing version is \"?\" and an empty dictionary is \"? (?)\"")
func versionTextMissingVersion() {
    let noVersion = HelpUnit.versionText(bundleInfo: ["CFBundleVersion": "7"])
    #expect(noVersion == "? (7)", "clause 4.3: expected \"? (7)\", got \(noVersion.debugDescription)")
    let empty = HelpUnit.versionText(bundleInfo: [:])
    #expect(empty == "? (?)", "clause 4.3: expected \"? (?)\", got \(empty.debugDescription)")
    let unrelated = HelpUnit.versionText(bundleInfo: ["CFBundleName": "CLEARView"])
    #expect(unrelated == "? (?)", "clause 4.3: expected \"? (?)\" when neither key is present, got \(unrelated.debugDescription)")
}

// clear-clause: help#4.3
@Test("help#4.3: a bundle value that isn't a string reads as missing")
func versionTextNonStringIsMissing() {
    let numberBuild = HelpUnit.versionText(bundleInfo: ["CFBundleShortVersionString": "1.1", "CFBundleVersion": 2])
    #expect(numberBuild == "1.1 (?)", "clause 4.3: expected \"1.1 (?)\" for a numeric build, got \(numberBuild.debugDescription)")
    let numberVersion = HelpUnit.versionText(bundleInfo: ["CFBundleShortVersionString": 1.1, "CFBundleVersion": "2"])
    #expect(numberVersion == "? (2)", "clause 4.3: expected \"? (2)\" for a numeric version, got \(numberVersion.debugDescription)")
    let both = HelpUnit.versionText(bundleInfo: ["CFBundleShortVersionString": ["1.1"], "CFBundleVersion": true])
    #expect(both == "? (?)", "clause 4.3: expected \"? (?)\" when neither value is a string, got \(both.debugDescription)")
}

// clear-clause: help#4.3
@Test("help#4.3: property: any version and build strings give \"<version> (<build>)\", whichever is missing gives \"?\"")
func versionTextProperty() {
    let seed = AuditSeed.make()
    var rng = SplitMix64(seed: seed)
    let characters = Array("0123456789.abcxyz-")
    func randomVersion(_ rng: inout SplitMix64) -> String {
        String((0 ..< Int.random(in: 1 ... 8, using: &rng)).map { _ in characters.randomElement(using: &rng)! })
    }
    for iteration in 0 ..< 200 {
        var info: [String: Any] = ["CFBundleName": "CLEARView"]
        let version = Bool.random(using: &rng) ? randomVersion(&rng) : nil
        let build = Bool.random(using: &rng) ? randomVersion(&rng) : nil
        if let version { info["CFBundleShortVersionString"] = version }
        if let build { info["CFBundleVersion"] = build }
        let expected = "\(version ?? "?") (\(build ?? "?"))"
        let actual = HelpUnit.versionText(bundleInfo: info)
        #expect(actual == expected, "clause 4.3: seed \(seed), iteration \(iteration), info \(info): expected \(expected.debugDescription), got \(actual.debugDescription)")
    }
}
