---
kind: add
clauses: { add: ["1.1", "1.2", "1.3", "2.1", "2.2", "2.3", "2.4", "2.5", "2.6", "2.7", "3.1", "3.2", "3.3", "4.1", "4.2", "4.3"] }
ticket: CV-5
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.1. The owner asked (2026-12-05) for full Help menu guides like Markdown Studio's, with a version
history. This new spec takes Markdown Studio's help clauses, adapted to CLEARView. The guide's chapter on using
the app is CLEARView's own. Its Markdown Syntax chapter is Markdown Studio's, cut to what a viewer shows. 2.6 is
new: the shortcuts page lists every shortcut.

Contract: new, `units/help/contract/HelpContract.swift`.

Expected radius: the new help unit, its sandbox stub, its targets in `units/Package.swift`, app/ (the Help menu and
the two windows), and `README.md` (`visible: true`). The windows show their Markdown through markdown-view. Version
History shows the app's version, which the release sets to 1.1 (build 2) in `CLEARView.xcodeproj/project.pbxproj`.

Open questions for Gate 1:
- 2.3: the guide is rendered by CLEARView's Markdown view, so its images and links work as in a document: web links
  open in the browser, and links to other files do nothing, as the guide has no opened folder.
- Clarified after the first evidence run (2026-12-05):
  - 2.1: the Guide is the app's window scene "CLEARView Guide"; the title bar shows the section's title (2.3).
  - 3.2: "ignoring case" is Foundation's `.caseInsensitive` search, the same in every locale, which folds case in
    full: "STRASSE" finds "Straße". Markdown Studio uses `localizedCaseInsensitiveContains`, which depends on the
    locale (Turkish dotless i).
- From the audit: the white space 3.2 trims is the tab and the space separators, not line breaks; an empty chapter
  never shows; the release list grows by hand with each release (4.2); a bundle value that isn't a string reads as
  missing (4.3).
- From the second audit:
  - 3.2: "the same in every locale" has automatic evidence only where the evidence runs in a Turkish locale, as
    `filterGuide` takes no locale; elsewhere a hand check covers it.
  - 3.2: as Foundation's search does, "s" alone doesn't find "ß", and an accent written as one character or as a
    letter and a combining mark is the same text.
  - 3.2: for a chapter with no sections, a blank query, which lists every chapter, and "an empty chapter never
    shows" disagree. The guide has no such chapter (2.5), and there is no Example.
  - 4.3: that a bundle value that isn't a string reads as missing has no evidence.

Backward check (`findings/CV-5.md`), as answered in this change:
- Flag 1: the guide now says the project search finds the Markdown files that cite a clause (specs, deltas and
  findings), and that the tags in code and tests aren't searched.
- Flag 2 (hiding the sidebar): the sidebar button and dragging the divider away come with macOS's split view,
  which the window uses. CLEARView has no code of its own for them.
- Flag 3 (the Window menu): the guide now says the Window menu lists the open windows by their titles, as macOS
  does, with the titles viewer-window#6.1 gives.
- Flag 4 (⌘H and ⌘Q): the rows are gone, and 2.6 now says the standard items macOS gives every app are left out,
  as in Markdown Studio's guide.
- Flags 5 to 7 (the Markdown Syntax chapter): the chapter is Markdown Studio's. It describes the converter,
  stylesheet and tokenizer that markdown-view#1.1, #2.1 and #2.3 take whole. Fixing each statement with an Example
  is left for Gate 1.
- Flag 8 (a closed `details`): markdown-view#6.2 now says text that isn't shown for now is searched, and that its
  matches stay hidden until it is shown. Its evidence auditor added a test.
- Flags 9 to 11 (outside radius): the radius above now names `units/Package.swift`, `README.md` and the version.
- Flag 12 (2.6): the evidence auditor replaced the substring check with one that reads the page's table: each
  shortcut is a cell of its own, with what it does in the same row, and no row gives a standard macOS shortcut.
- Flags 13 to 15 (3.3; 1.1 and 1.2; 2.1, 2.2 and 4.1): the app's wiring, the menu and the windows' sizes are hand
  checks, in `docs/hand-checks.md`.
- Flag 16 (4.3): the evidence auditor added tests for values that aren't strings.
- Open 1: `app/CLEARViewApp.swift` now cites 1.2 and 1.3, and `app/AppServices.swift` 2.4 and 4.2.
- Open 2: 2.6 now says which shortcuts are listed: those of the app's own menu items.
- Open 3: the Window menu lists the Guide and Version History, as SwiftUI does for a `Window` scene, and as
  Markdown Studio's Window menu does. No clause; left as it is.
- Open 4 (3.3): a hand check.
- Open 5 to 8: as the findings note; no change.
- The evidence passes with the evidence auditor's new tests (2026-12-05).

After the backward check, the guide and the version history gained the owner's 2026-12-06 changes to viewer-window
(3.7, 9.9, 10.8 and 10.10; see its CV-5 delta). Their backward check (`findings/CV-5-2.md`), as answered in this
change:
- Flag 1 (no clause: what the Window menu shows): the guide now says only that the Window menu lists the open
  windows, as in any Mac app (Open 3 above).
- Open 1: the guide now says that File ▸ Open… opens a new window while only the guide or Version History is open,
  as viewer-window#9.9 says.
- Open 2 (closing a tab with the pointer): the guide also gives File ▸ Close Tab (⌘W). No change.
- Open 3 (Escape and ⌘-click in the shortcut tables): 2.6 asks for every shortcut of the app's own menu items; the
  two keys that aren't menu items are extra, which 2.6 doesn't rule out. Left as it is.
- Open 4: 3.7 needs only the offer of Cancel. No change.

After that, the owner asked (2026-12-06) for the Help menu to explain what CLEAR is, and whether the CLEAR site's
pages could show in the guide. They can't as written: they are self-contained web pages with their own styles,
scripts and drawings, which the guide's Markdown view keeps out (web-content-safety), and their links between their
own sections would go nowhere. The owner chose (2026-12-06) a guide section that ends with links to the site, over
a menu item that only opens the site, as part of 1.1:
- 1.1 and 1.2 now list "What is CLEAR?" after the divider, just above "Version History", opening the new section
  "what-is-clear". It was first listed second, after "CLEARView Guide"; the owner then asked (2026-12-06) for it to
  move below the divider;
- 2.5 adds the section "What is CLEAR?" before "CLEAR Projects";
- 2.7 adds what the section holds: what CLEAR is, then links to the site's overview and reference, which open in
  the default browser as any web link in a document does (markdown-view#4.2).

Contract: `HelpMenuItem` gains `.whatIsCLEAR`, between `.keyboardShortcuts` and `.versionHistory`, with the menu's
divider now before it, and `GuideSectionID` gains `whatIsCLEAR`. The Help menu lists every item in order, so `app/`
doesn't change.
- Open question for Gate 1: the section's text is the app's own summary of CLEAR 1.3, so it doesn't change when
  the site does; the links always lead to the site's latest pages.
- From the audit of these: the menu's and the guide's tests now expect What is CLEAR? (1.1, 1.2 and 2.5), and new
  tests check 2.7's Example; that its links open in the browser is a hand check, as the contract can't reach the
  browser. The auditor asked:
  - whether the closing list must be bulleted: yes, 2.7 now says so;
  - whether the addresses are compared as written: yes, 2.7's Example now says so;
  - what the links' text and the section's wording must be: neither is fixed, as the guide's prose is content.
- The evidence passes with the evidence auditor's updated and new tests and hand checks (2026-12-06).

Fourth backward check (`findings/CV-5-4.md`), as answered in this change:
- Flag 1 (the divider has no test): no test can reach the menu's divider, which SwiftUI draws, so it stays with
  1.1's hand check, which names it, before What is CLEAR?. The evidence auditor's hand check names it too.
- Flag 2 (2.7's "say what CLEAR is"): 2.7 now has an Example: the section's first paragraph after its heading
  starts with "CLEAR is ". The evidence auditor's test checks it.
- Flag 3 (the guide's folder lines): the guide's Folder pages section now says that in a CLEAR project a spec's
  line is the start of its requirements, and one of CLEAR's folders with no README has the first sentence of what
  it's for (viewer-window#14.4).
- Open 1: the guide, the README, Version History and viewer-window's Requirement 14 now say that the page of each
  of CLEAR's own folders says what the folder is for (viewer-window#14.5).
- Open 2: each delta here opens with its reasons ("Why: …"), and a requirements file opens its requirements, so
  both sentences stand. A spec named `deltas` is left aside.
- Open 3 (CI): the section describes CLEAR as the CLEAR site does; this project, which has no CI, runs the same
  checks locally. Left as it is.
- Open 4: the guide's Tabs, Find in a Tab and Live Updates sections now name folder pages where they apply.
- Open 5: the hand checks of 1.1 and 2.7 are the person's to record. "With ... hand checks" above means the
  evidence holds them, not that they were done.
- Open 6: the radius below names `docs/hand-checks.md`.
- The evidence passes with the evidence auditor's updated test and hand check (2026-12-06).

Expected radius: help (`GuideContent`, `VersionHistory`), its evidence, and `docs/hand-checks.md`.
