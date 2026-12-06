# Findings: CV-5 · 2026-12-05
Auditor: Sonnet 5.5 in Claude Code (desktop app), separate sub-agent session, fresh session

Scope: spec `help` (new in CV-5): `units/help/src/*.swift`, `units/help/contract/HelpContract.swift`, the sandbox stub, the Help wiring in `app/CLEARViewApp.swift` and `app/AppServices.swift`, the version in `CLEARView.xcodeproj/project.pbxproj`, and the behaviours `GuideContent.swift` describes, checked against every spec in `specs/`. Evidence read: `units/help/tests/audit/`. Nothing was built or run.

## Behaviour map
| File | Behaviour | Clause |
|---|---|---|
| `units/help/contract/HelpContract.swift:44-57` | window ids, titles, default and minimum sizes, search prompt | help#2.1, #3.1, #4.1 |
| `units/help/contract/HelpContract.swift:60-87` | Help menu items: four titles in order, section ids, ⌘? on the guide only | help#1.1, #1.2 |
| `units/help/contract/HelpContract.swift:89-93` | one shared `GuideNavigating` selection | help#2.4 |
| `units/help/src/HelpUnit.swift:14-35` | Help menu items: divider before Version History, ⌘? on the guide; a guide item sets the shared selection and opens the guide window; Version History opens its window | help#1.1, #1.2, #1.3 |
| `units/help/src/HelpUnit.swift:39-75` | entry point: chapters, section lookup, displayed section, filter, navigation, version text, page, views | help#2.3, #2.4, #2.5, #3.2, #4.2, #4.3 |
| `units/help/src/GuideView.swift:12-15` | the navigation starts at "welcome" | help#2.4 |
| `units/help/src/GuideView.swift:25-36` | split view; sidebar lists each chapter with its sections (symbol and title); search field with the prompt; sidebar width min 200, ideal 240 | help#2.1, #2.2, #3.1 |
| `units/help/src/GuideView.swift:37-41, 51-53` | the detail shows the selected section's Markdown through the app's renderer, with its title as the window title; no or unknown selection shows the first section; the selection is read from the shared navigation, not from the filtered list | help#2.3, #3.3 |
| `units/help/src/GuideView.swift:55-76` | search: trim the tab and Zs at both ends, empty lists all, else title-or-Markdown `.caseInsensitive` match, order kept, empty chapters dropped | help#3.2 |
| `units/help/src/GuideContent.swift:17-27` | two chapters "app" and "markdown", ids, order | help#2.5 |
| `units/help/src/GuideContent.swift` (sections) | 14 + 13 sections with the ids, titles, symbols of 2.5; each Markdown starts with "# " | help#2.5 |
| `units/help/src/GuideContent.swift:322-349` | Keyboard Shortcuts page with the shortcuts and what they do | help#2.6 |
| `units/help/src/GuideContent.swift` (prose) | what the guide says the app does | see Flags |
| `units/help/src/VersionHistory.swift:8-17` | Version History view: Markdown through the renderer, minimum 480 × 400 | help#4.1 |
| `units/help/src/VersionHistory.swift:21-25` | "<short version> (<build>)", "?" for a missing or non-string value | help#4.3 |
| `units/help/src/VersionHistory.swift:27-53` | page: title, running version, releases 1.1 then 1.0 as "## <version> — <Month Year>", each with a list | help#4.2 |
| `app/CLEARViewApp.swift:38-55` | `Window` scenes "CLEARView Guide" (guide, 960 × 700) and "Version History" (version-history, 720 × 760) | help#2.1, #4.1 |
| `app/CLEARViewApp.swift:47,53` | `.handlesExternalEvents(matching: [])` on both help windows, so Finder hand-offs don't go to them | viewer-window#9.3 (no help clause; see Open) |
| `app/CLEARViewApp.swift:85-95` | `CommandGroup(replacing: .help)` with the unit's items; opens a window by id | help#1.1, #1.2, #1.3 |
| `app/AppServices.swift:51-53` | one navigation for the app; page built from the bundle's version | help#2.4, #4.2, #4.3 |
| `app/AppServices.swift:75-83` | `renderReadOnly`: Markdown at the app's zoom, no root, link-to-file does nothing, a path per text so a new section starts at the top | help#2.3, #4.1; markdown-view#1.8; view-options#1.1 |
| `CLEARView.xcodeproj/project.pbxproj` (4 lines) | MARKETING_VERSION 1.0 → 1.1, CURRENT_PROJECT_VERSION 1 → 2 (what 4.3 reads; the clause's examples use "1.1 (2)") | no clause sets the number (see Flags, radius) |
| `units/Package.swift` | `Help`, `HelpContract`, `HelpAudit` targets and the library product | none (build wiring; see Flags, radius) |
| `clear/sandbox/stubs/help/HelpUnit.swift` | contract stub, all `fatalError` | none needed (stub) |

## Flags
Guide text with no clause, or against one (each is a statement in `GuideContent.swift` about the app):
- FLAG (no clause; contradicts viewer-window#12 and project-files#8) `units/help/src/GuideContent.swift:298`: "Search the project for a clause's id ... to find every file that cites it: specs, deltas, findings, and the tags in the code and tests." The project search covers only the Markdown files the tree lists (viewer-window#12.4, project-files#2.1), so tags in code and test files are never found. Suggest: reword to Markdown files only (specs, deltas, findings), or add a clause that says otherwise.
- FLAG (no clause) `units/help/src/GuideContent.swift:104`: "Click the sidebar button in the toolbar ... or drag the divider all the way to the left" hides the sidebar. No clause gives a sidebar toggle or drag-to-hide (viewer-window#7.4 gives only the 180–420 width; #12.2 only mentions a hidden sidebar). Suggest: add a clause, or drop the sentence.
- FLAG (no clause) `units/help/src/GuideContent.swift:144`: "The Window menu lists the open windows by project name." No clause on the Window menu's window list (viewer-window#6.1 titles the windows only). Suggest: add a clause, or drop the sentence.
- FLAG (no clause) `units/help/src/GuideContent.swift:347-348`: ⌘H (Hide CLEARView) and ⌘Q (Quit CLEARView) are listed as the app's shortcuts. No clause gives these menu items. Suggest: say in 2.6 that the standard app-menu shortcuts are listed, or drop the rows.
- FLAG (no clause) `units/help/src/GuideContent.swift:537-549` (Bullet styles: disc, circle, square by bullet character; "changing the bullet character starts a new list"): markdown-view#1.1 and #2.1 only say "Markdown Studio 2.0's converter and stylesheet". Suggest: add a clause with an example, or drop the section.
- FLAG (no clause) `units/help/src/GuideContent.swift:638` ("It appears as a tooltip"), `:646` (`www.` becomes a link automatically), `:437` (setext headings), `:516` (underscores inside words), `:901` ("Other inline HTML tags are shown as text"), `:905` (HTML comments hidden): converter and stylesheet behaviours that markdown-view#1.1 reaches only through "Markdown Studio 2.0's converter". No example in any spec fixes them. Suggest: add a clause that the guide's Markdown Syntax chapter describes what the converter does, with examples for each, or trim the chapter to what the specs fix.
- FLAG (no clause) `units/help/src/GuideContent.swift:752-762`: the list of supported code languages, short names (`py`, `js`, `ts`, `sh`, `yml`) and "in Xcode's colours with a matching Dark Mode palette". markdown-view#2.3 says "a language that Markdown Studio's tokenizer knows" and "Markdown Studio's syntax colours" and gives only Swift, JavaScript and two colour pairs. Suggest: add examples for the list, or say "the languages Markdown Studio's tokenizer knows".
- FLAG (no clause) `units/help/src/GuideContent.swift:367`: a closed `<details>` block's text "is found by the find bar but stays hidden until you open it". markdown-view#6.2 excludes only `noscript` and `template` text and says nothing about hidden text or revealing a match. Suggest: add an example to markdown-view#6.2, or drop the sentence.

Radius (the delta lists the help unit, its stub, and `app/`):
- FLAG (outside radius) `CLEARView.xcodeproj/project.pbxproj` (MARKETING_VERSION and CURRENT_PROJECT_VERSION, both configurations): the version bump to 1.1 (2) is outside the listed radius, and no clause sets the app's version. Suggest: name it in the delta's radius, or add a clause (4.3's examples use "1.1 (2)").
- FLAG (outside radius) `README.md`: new Help text and shortcut rows, outside the listed radius. The delta says `visible: true` ("user docs change"), so this is probably intended. Suggest: name README.md in the radius.
- FLAG (outside radius) `units/Package.swift`: adds the Help targets; build wiring outside the listed radius. Suggest: name it in the radius.

Evidence weaker than the clause:
- FLAG (evidence weaker than clause) `units/help/tests/audit/help/GuideStructureTests.swift:176-181` (help#2.6): the check is `markdown.contains(shortcut)`. "⌘W" is inside "⇧⌘W", "⌘G" inside "⇧⌘G", and "⌘F" inside "⇧⌘F", so dropping the ⌘W, ⌘G or ⌘F row still passes. The clause also asks for "what it does", which no test checks. Suggest: match table rows (shortcut and action) instead of substrings.
- FLAG (evidence weaker than clause) `units/help/tests/audit/help/SearchTests.swift:337-345` (help#3.3): `filterLeavesNavigationAlone` calls `filterGuide`, which never sees the selection, so it passes whatever the view does. A `GuideView` that cleared the selection when the search hid it would still pass. The two view checks are NOT RUN (hand checks). Suggest: host `GuideView` with a recording renderer, set the search text, and check the rendered section.
- FLAG (evidence weaker than clause) `units/help/tests/audit/help/MenuTests.swift:8-26` (help#1.1, #1.2): the tests read `HelpMenuItem` only. Nothing reaches `HelpMenuItems` (`HelpUnit.swift:14-35`: the divider, `choose`) or `HelpCommands` (`CLEARViewApp.swift:85-95`). Concrete breaks that pass: remove `CommandGroup(replacing: .help)` (the standard "CLEARView Help" item stays), drop the `navigation.selection = sectionID` line, or open `versionHistoryWindowID` for a guide item. "Must not keep the standard item" is checked only as "the enum has no such title". The running-app checks are NOT RUN.
- FLAG (evidence weaker than clause) `units/help/tests/audit/help/WindowTests.swift:12-18, 30-38, 56-68` (help#2.1, #2.2, #4.1): constants and non-empty titles only. Changing `.defaultSize(...)` in `app/CLEARViewApp.swift:48,54`, `navigationSplitViewColumnWidth(min: 200, ...)` at `GuideView.swift:36`, or `minWidth/minHeight` at `VersionHistory.swift:15` passes. 2.2 is checked as "titles are not empty", so a sidebar that showed no symbols or the wrong order passes (order is covered through 2.5 only on the data). The running-app checks are NOT RUN.
- FLAG (evidence weaker than clause) `units/help/tests/audit/help/VersionHistoryTests.swift` (help#4.3): "a value that isn't a string reads as missing" has no test (`VersionHistory.swift:22-23` uses `as? String`). The delta already says so. Suggest: add `["CFBundleVersion": 2]` → "? (?)" style cases.

Tags (no flag):
- FLAG (untagged): none. Every new implementation file carries `clear-implements:` tags, one clause per line, and each cited clause is implemented there. Gaps in coverage are under Open.
- FLAG (tombstone): none. No test or tag cites a superseded or retired clause; `help` has none, and the tags I read cite only live clauses.

## Open
- The tags omit clauses the file implements: `app/CLEARViewApp.swift` (tags 1.1, 2.1, 4.1) holds `HelpCommands`, which opens the windows for 1.2 and 1.3; `app/AppServices.swift` (tags 2.3, 4.3) makes the one app-wide navigation (2.4) and the page (4.2). Should these be tagged, or is the unit's tag enough?
- 2.6 says "every keyboard shortcut the app's menus give". Does that include macOS's own app and Window menu items? The guide lists ⌘H and ⌘Q but not ⌘M (Minimize), ⌥⌘H (Hide Others) or the Zoom and Full Screen shortcuts, so it is neither "only the app's own" nor "all".
- SwiftUI adds a Window menu item for each `Window` scene ("CLEARView Guide", "Version History"). No clause covers those items; the guide's Windows section (`:144`) says the Window menu lists windows by project name. Is a help window meant to be listed there?
- 3.3: with a SwiftUI `List(selection:)`, a selected row that a search filters out may or may not cause the binding to be set to nil on macOS. The code assumes not (`GuideView.swift:26,45`); only the NOT RUN hand check covers it.
- 3.2: the clause says an empty chapter never shows, while a blank query lists "every chapter". The delta already records this, and the guide has no empty chapter. Nothing to do unless one is added.
- `.handlesExternalEvents(matching: [])` on the two help windows (`CLEARViewApp.swift:47,53`) is mapped to viewer-window#9.3 (Finder hand-offs go to viewer windows only). No help clause says the help windows ignore them. Add a line to 2.1 or 4.1, or leave it with 9.3?
- The release notes (`VersionHistory.swift:32-52`) list behaviours of 1.1 and 1.0; each one I checked is covered by a clause in viewer-window, project-files, markdown-view or view-options. 4.2 asks only for "what the release brought", so their wording is content.
- The guide's "Links to a part of a page ... do nothing" (`:249`, `:365`, `:668`) and the Help windows' links to files (the delta's open question: `root: nil`, `onOpenLocalFile` does nothing) agree with markdown-view#4.1 and the delta. No action; noted so the Gate 1 reader sees the guide has no file links.
