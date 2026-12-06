---
kind: supersede
clauses: { supersede: ["5.3", "5.4", "5.7", "6.2", "7.1"], add: ["3.7", "5.9", "5.10", "5.11", "5.12", "6.3", "9.1", "9.2", "9.3", "9.4", "9.5", "9.6", "9.7", "9.8", "9.9", "9.10", "10.1", "10.2", "10.3", "10.4", "10.5", "10.6", "10.7", "10.8", "10.9", "10.10", "10.11", "11.1", "12.1", "12.2", "12.3", "12.4", "12.5", "12.6", "12.7", "12.8", "12.9", "13.1", "13.2", "13.3", "13.4", "13.5", "13.6", "13.7", "13.8", "13.9", "13.10", "14.1", "14.2", "14.3", "14.4", "14.5"] }
ticket: CV-5
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.1. The owner asked (2026-12-05) for:
1. File ▸ New, opening a new window for another folder, so that windows can show different content. 7.1 allowed
   one window. Requirement 9 allows any number, each with its own model.
2. Zoom buttons and Dark Mode buttons on the top bar, as in Markdown Studio (Requirement 11; the controls are
   view-options').
3. Tabs: several files open at once in each window. The sidebar stays the same and highlights the current tab's
   file when tabs are switched (Requirement 10).
4. Two searches:
   - a search across all files, in a second section of the sidebar, as in Xcode (Requirement 12);
   - a search within each tab, as in Markdown Studio, started with ⌘F (Requirement 13).

The owner chose (2026-12-05):
- the open panel at once in a new window (9.2);
- Xcode's way with tabs: a click shows the file in the current tab, and ⌘-click or a double-click opens it in a
  new tab (10.2, 10.4);
- Markdown Studio's full set of search options for both searches (12.3, 13.10).

Contract:
- `ViewerModeling` gains:
  - tabs: `tabs`, `currentTabID`, `newTab`, `openInNewTab`, `openInNewTabFromDoubleClick`, `selectTab`,
    `closeTab`, `showNextTab` and `showPreviousTab`;
  - the project search: `sidebarMode`, `projectSearch`, its results, summary and error, `setProjectSearch`,
    `showProjectSearch` and `openSearchResult`;
  - the find bar: `findBar`, `findMatchDescription`, `focusedField`, `toggleFindBar`, `hideFindBar`,
    `setFindSearch`, `setFindWrapsAround`, `findNext`, `findPrevious`, `pageDidLoad` and `pageDidFind`;
  - a slow open: `isOpeningSlowly` and `cancelOpening`;
  - `windowDidClose`.
- New: `ViewerWindowsModeling`, `ViewerTab`, `ViewerSidebarMode`, `ViewerFindBar`, `ViewerSearchField`,
  `ViewerDocumentRequest` and `ViewerWindowNames`.
- `ViewerWindowEntryPoint`:
  - gains `makeModel(…searcher:)`, `makeWindows`, the File, Find and Window menu items, the tab title's
    fitting (`fittedTabTitle` and `tabTitleWidth`) and a folder's symbol in the sidebar (`folderSymbol`);
  - `makeWindowView` now takes the window set, a document view maker that receives a `ViewerDocumentRequest`, and
    the app's toolbar items.

Expected radius: viewer-window (contract, model, window set, views and menu items), its sandbox stub, and app/
(the window group, the commands, the app delegate). It uses project-files' searcher (CV-5-add) and markdown-view's
finder (CV-5-supersede). The release also sets the app's version, 1.1 (build 2), in
`CLEARView.xcodeproj/project.pbxproj`, and lists its hand checks, this spec's among them, in
`docs/hand-checks.md`.

Open questions for Gate 1:
- 9.3: a folder that is already open in a window opens again in another window, rather than bringing that window
  to the front.
- 10.3: New Tab shows the current tab's file, as Xcode does. Safari shows an empty page.
- 10.4: a double-click's first click shows the file in the current tab, as any click does (10.2). The double-click
  then puts back the file that tab showed before. That file is shown again from its top: the place in it is lost.
- 10.5: switching tabs reads the tab's file again, as only the current tab's file is watched (5.8).
- 10.6: a window's only tab can't be closed. ⌘W then closes the window (9.5), as in Safari.
- 12.4: the project search runs on each keystroke, with no delay, and the searcher reads every listed file each
  time (project-files#8.1). How long a search takes in a large folder is to be measured; a short delay is the
  fallback.
- 12.6: the project search counts matches in the Markdown as written, and the find bar counts them in the page as
  shown (markdown-view#6.2), so the match made current is a near guess where the two differ, such as a match in a
  link's address, or in `**bold** text` across the markup.
- 12.6: the project search's ICU regular expression is handed to the find bar, which reads it as a JavaScript one
  (markdown-view#6.5); one that JavaScript can't read shows its error in the bar.
- 13.3: at the last match with Wrap Around off, Find Next does nothing. Markdown Studio beeps.
- Requirement 13 leaves out Markdown Studio's Find and Replace and Use Selection for Find (⌘E), which a viewer
  doesn't need.
- Clarified after the first evidence run (2026-12-05):
  - 9.1: the app quits when its last window closes, a Help window included.
  - 12.4: the results shown stay until the newest search's arrive, so the list doesn't flash empty as each letter
    is typed; a search that finishes after a newer one has started is never shown.
  - 12.6: a click on a file's row asks the page to `selectMatch(0)` only when the find's current match isn't
    already the first.
- From the audit:
  - 13.4 and 13.6: while the bar is hidden its result is `.none`, so with a query kept, `findMatchDescription`
    reads "No matches" until the page reports again.
  - 9.6: the window set's `close` also tells the model `windowDidClose()`.
  - 9.3: the order in which windows opened by Finder or the Dock at launch get their models has no evidence.
  - 12.7: a query typed while nothing is open is searched once a folder opens.
  - 13.2: showing the bar with an empty query doesn't ask the page to find.
  - 13.5: setting the search the bar already holds doesn't search again.
  - 12.6: a result opened in a tab whose page loads later is found once, for the result's search, not also for the
    bar's query (13.8).
  - 10.4: double-clicks beyond the Examples, such as on the row the current tab already shows, have no Examples.
  - Tab ids that no tab has are ignored by every tab command.
  - 12.4 and 12.5: while a newer search runs the results shown stay, but whether the summary, or an error shown,
    stays with them or follows the new text at once isn't stated.
  - 12.6: for a file's row whose page holds no matches, whether the page is asked to `selectMatch(0)` has no
    Example.
  - 9.1: quitting when the last window closes is decided in app/, so only the hand check covers it.
- Found testing the running app (2026-12-05):
  - 9.6: SwiftUI can move a window's content into a new window and close the first, as it does at launch. A
    window's model therefore closes when SwiftUI lets go of the window's state, not when its view disappears or
    AppKit closes a window.
  - 9.3 and 9.8: no scene takes the items Finder hands the app (`handlesExternalEvents`). Left to itself, SwiftUI
    opens windows of its own for them, or shows them in a Help window. Launched with items, SwiftUI then opens no
    window, so the app opens the window the first item waits for, through AppKit's request for an untitled window.
    It does the same when an item comes while no viewer window is open, as when only the Guide is.

Backward check (`findings/CV-5.md`), as answered in this change:
- Flags 1 and 2 (no clause: restored windows, and the app opening a window): 9.8 now says that the app restores no
  windows from an earlier launch. It also says that the app opens a viewer window when it has finished launching
  with items waiting and no window open, or when Finder hands it items while no viewer window is open, as when
  only a Help window is. Its new Example is a hand check.
- Flag 3 (no clause: the key window): 9.5 now says that while a Help window is the key window, Close Window and
  Close Tab each close that window, as ⌘W does in any Mac app, and 9.4 makes the exception. Its new Example is a
  hand check.
- Flag 4: 10.5 now says the current tab's row is scrolled into view.
- Flag 5: 12.5 now says how a result line is shortened.
- Flag 6: 10.10 and 12.1 now say what each tab, the + button and the two section buttons are called for
  accessibility.
- Flags 7 and 8 (outside radius): `units/Package.swift` is named in the view-options and help deltas, which add
  their targets to it, and the version in the radius above.
- Flag 9 (9.6): the evidence auditor added four tests that close a model only through the window set, and see its
  watch end and its held read, scan and search come to nothing.
- Flag 10 (12.4 and 13.5): each clause now has an Example for setting the search it already holds, which the
  evidence tests exactly. The two fuzz tests now need no call for it.
- Flag 11: `clear/rules.md` allows several clauses on one test's tag line. One clause per line is the rule for
  implementation tags.
- Flag 12: `app/CLEARViewApp.swift` now cites 9.3 and 9.8.
- Open 1 (⌘N while a Finder item waits): the window that comes first takes the item's model, and the other gets a
  new one, which shows the open panel. Either way there is a window for the item and one with the open panel.
- Open 2 (9.3 before launching finishes): as listed above, the order at launch has no evidence.
- Open 3 (the downcasts): the views reach the window set's own members (`keyModel`, `windowOf`, `windowRequests`
  and `takeWindowRequest`) through `ViewerWindows`, so another implementation of `ViewerWindowsModeling` would open
  no windows for waiting models. Left as it is: the app makes its window set through this unit's entry point.
- Open 4 (a cancelled search): a search is cancelled only when a newer one starts or the window closes, so the
  results shown stay until the newer search's arrive (12.4).
- Open 5 (10.9): yes; 10.9 now says Close Tab is dimmed, and ⌘W is Close Window's, while the window in front has
  one tab or none.
- Open 6 (⇧⌘F with nothing open): the Search section shows with its field focused, and shows nothing (12.8). No
  test.
- Open 7 (hand checks): they are in `docs/hand-checks.md`, for the owner to record before the release.
- Contract gaps the evidence auditor recorded: the new sentences of 9.4, 9.5 and 9.8 (all but the window set's own
  part), 10.5's scrolling, 10.9's dimming, the names in 10.10 and 12.1, and 12.5's shortening can't be checked
  through the contract, so they are hand checks. A function that gives a result line's shortened text would make
  12.5 testable.
- The evidence passes with the evidence auditor's new tests (2026-12-05).

After the backward check, the owner asked (2026-12-06) for four more changes, made in this change:
1. The two gaps found testing 1.1, now 9.9 and 9.10:
   - with only a Help window open, File ▸ Open… (⌘O) did nothing, as no viewer window could show the panel. It now
     opens a viewer window, which shows the panel at once, as New Window does;
   - an item Finder handed the app opened in the window showing the open panel, as the window opened at launch
     does, but the panel stayed up over it, and choosing in it would have replaced the item. Opening an item now
     closes the panel.
2. A warning before opening, or a Cancel once opening takes longer than about 5 seconds, as opening a disk's top
   folder scans every folder on it (3.7). After 5 seconds the progress message offers Cancel, which says at once
   that opening was cancelled (3.4).
3. A tab bar that looks more like Markdown Studio's, which uses macOS's own window tabs (10.10).
4. Tab titles showing as much of the file's path as possible, as tabs on `requirements.md` files in different
   folders all read "requirements.md" (10.8). The rule is Markdown Studio's with one step added, and 48 points in
   place of its 64; 10.8 says why.

Open questions for Gate 1, from these:
- 3.7: Cancel doesn't bring back what the window showed before the open; it says that opening was cancelled, with
  an Open… button.
- 3.7: a scan held up inside one folder, such as on a network disk that doesn't answer, goes on until that folder
  answers; the window says at once that opening was cancelled.
- 3.7: no warning comes before opening, the owner's other choice, as how long a folder takes isn't known until it
  has been scanned.
- 9.9: with no viewer window open, New Tab, Find… and Find in Project… still do nothing.
- 9.10: only the window that opens the item closes its panel. A window showing a folder and the panel (after ⌘O)
  keeps it, and the item opens in a new window (9.3).
- 10.8: two tabs whose paths differ only in what doesn't fit, such as `a/x/requirements.md` and
  `b/x/requirements.md` in a narrow window, still show the same title; the help tag shows the whole path.
- 10.10: the tab bar is drawn in fixed colours, taken from macOS 27's own tabs in light and Dark Mode, the same
  on every macOS version, so it doesn't follow Increase Contrast or a later macOS's look.
- 10.10: the tab bar looks the same whether or not its window is in front. macOS's own tabs dim their titles in a
  window that isn't, as in the capture 10.10's colours came from.
- From the audit of these (2026-12-06):
  - 3.7: the note and the Cancel button are drawn under `detail`'s progress message while `isOpeningSlowly` is
    true; `detail` itself stays the progress message (3.6), as 3.7's Examples say.
  - 10.8: a share of 48 points or less leaves a room of 0 or less, in which a title shows its file's name alone, or
    shows whole if it has no folder in it. With no tabs the room is the whole width less 48 (now an Example).
  - 10.8: a title is a listed file's path or "No File", so it never starts or ends with "/" or holds "//".
    `fittedTabTitle` gives back whole a title that holds one name or none.
  - 10.10: each tab's accessibility name is its whole title, not the fitted one (now in 10.10).
  - Contract gaps the evidence auditor recorded: 9.9 (File ▸ Open… with no viewer window), 3.7's note and Cancel
    button, and the tab bar's use of `fittedTabTitle` and `tabTitleWidth` in the system font at 13 points, with
    the help tag and the look (10.10), can't be checked through the contract, so they are hand checks. A member
    giving the note's text would make that part of 3.7 testable.
- The evidence passes with the evidence auditor's new tests (2026-12-06).

Backward check of these (`findings/CV-5-2.md`), as answered in this change:
- Flag 1 (two clauses on a test's tag line): `clear/rules.md` allows several clauses on one test's tag line, as
  answered for the first check.
- Flag 2 (no clause: the other tabs' look): 10.10 now says that each tab but the current one is outlined and
  faintly filled, more so under the pointer, with its title in the secondary colour, and that the + button is raised
  and reacts when pressed. (10.10's look has since changed again: see the last two sections.)
- Flag 3 (3.7's timing): the evidence auditor tightened the test: `isOpeningSlowly` must be true by 5.5 seconds
  after the open began, and not before 5. The test that cancels a slow open waits no longer than that either.
- Open 1 (9.5 against 10.9): 9.5 wins. While no viewer window is the key window, as when the Guide is, Close Tab is
  no longer dimmed, so Close Tab and Close Window each close the key window, with ⌘W and ⇧⌘W, whatever the viewer
  window behind it holds. 10.9 now makes that exception, 9.5 says ⌘W is Close Window's while Close Tab is dimmed,
  and 9.5's hand check now covers a viewer window with one tab.
- Open 2 (9.9 and a window with no model yet): a viewer window takes its model as its content first appears, so
  only a window still opening has none, for a moment. Left as it is.
- Open 3 (3.7 once the scan has returned): 3.7 is about the scan, which reads every folder and can take minutes.
  Once it returns, the folder is open with its tree (3.2), and its first file is read as any file is (Requirement 5);
  another file or folder can be opened meanwhile. Left as it is.
- Open 4: 10.8 now says each tab's room is a share of the width the tabs fill, and 10.10 that they fill the bar up
  to the + button.
- Open 5 (the look's sizes): a hand check, as the open questions above say.
- Open 6: the radius above now names `docs/hand-checks.md`.
- Open 8 (hand checks only): as listed above under the contract gaps; the hand checks are in `docs/hand-checks.md`.
- What it found in the guide's text is in `specs/help/findings/CV-5-2.md`, answered in the help delta.
- The evidence passes with the evidence auditor's tightened tests (2026-12-06).

After the second backward check, two more changes were made in this change (2026-12-06):
1. The owner found the current tab hard to tell from the others, and asked for the others to be grey, as Xcode
   and Markdown Studio show them, with every title in the same black. 10.10 now draws the tabs as macOS's own are
   drawn, measured from a capture of them: on one grey track, the current tab a white pill (in Dark Mode a lighter
   grey one with a bright rim), the others the track's grey, every title in the primary colour, a line between two
   tabs where neither is current or under the pointer, and a grey round + button. Neither uses glass any more.
2. Testing the project search, the owner found a result line shown under another file once the search changed.
   The list identified a line's row by its number alone, which repeats from file to file, so a row could show
   another file's line. Each row is now identified by its file's path and its line's number. As a bug fix, 12.9
   adds the case to 12.5, with an Example checked by hand, as the list can't be read through the contract.
- From the audit of these: 10.10's hand check now follows the new look. 12.9's regression test is a hand check
  citing 12.9 and 12.5, as `projectSearchResults` was already right and nothing in the contract reads which file's
  row a line is drawn under (a contract gap the evidence auditor recorded). A member giving the lines as drawn under
  each file would make it testable.
- The evidence passes with the evidence auditor's updated and new hand checks (2026-12-06).

Backward check of these (`findings/CV-5-3.md`), as answered in this change:
- Flag 1 (the hairline edge): 10.10 now says the track and the + button have a hairline edge.
- Flag 2 (the + sign): 10.10 now says the + is in the secondary colour and turns to the primary colour under the
  pointer. It is drawn in the regular weight, as the titles are.
- Open 1 (12.9's evidence): a hand check, as recorded above. Whether to add a member giving the lines as drawn under
  each file, which would make 12.9 testable, is for Gate 1. The installed app was checked by the lines' widths, as
  the Seen line says, and the words in the test window.
- Open 2 (the rows' copy): the Search section now starts with the rows of the results it appears with, not an
  empty list. After that its rows are made again when the results change, as Apple's SwiftUI guidance has it for a
  list derived from a model's data. Which search's results show (12.4) is unchanged.
- Open 3: no change.
- Open 4 (the measures): 10.10 gives the look, which the hand check compares with Markdown Studio's tabs. The
  measures are the code's, taken from a capture that wasn't kept, so a change that keeps 10.10's look is a tweak.
- Open 5: 10.10 now says the bar is in flat colours, none of it glass. The primary colour is black in Light Mode.
- Open 6 (a tab closed under the pointer): left as it is. The stale id hides no line, and the tab that takes its
  place shows its close button once the pointer moves.
- Open 7: the answer to the second check's Flag 2 now points to these sections.
- Open 8: 12.9 now has a blank line before it.
- Open 9: no change; the guide's Tabs text stays true.
- The evidence passes with the evidence auditor's updated hand check (2026-12-06).

After the third backward check, the owner asked (2026-12-06) for the folders of a CLEAR project to show what each is
for, and chose their symbols from a sheet of options. 5.9 adds them: while the opened tree lists `clear/rules.md`,
CLEAR's folders have folder icons of their own, chosen by the folder's path and then by its name, and every other
folder keeps the plain folder icon. `ViewerWindowEntryPoint` gains `folderSymbol`, which gives a folder's symbol, so
that the choice can be tested; the sidebar's use of it is a hand check.
- Open question for Gate 1: a CLEAR project is told by `clear/rules.md` alone, so a folder opened inside one, such
  as its `specs`, shows plain folder icons.
- From the audit of 5.9: its tests check `folderSymbol` against the Examples, against an oracle on random trees and
  with junk paths; the sidebar's use of it is a hand check, as the sidebar can't be read through the contract (a
  contract gap the evidence auditor recorded). The auditor asked:
  - whether `deltas` and `findings` match in any case: 5.9 now says in lower case only, as CLEAR names them. Only
    "notes" matches in any case, as such folders are named freely;
  - what `folderSymbol` gives for a path that isn't a folder of the tree: the path's symbol, as the contract says.
    The sidebar asks only for its own folders;
  - where `clear/rules.md` must be: at the tree's top, as listed. A `rules.md` deeper down, or `clear` without it,
    doesn't make a CLEAR project, as its tests pin.
- The evidence passes with the evidence auditor's new tests and hand check (2026-12-06).

After that, the owner asked (2026-12-06) for a click on a folder to show what the folder holds: it left the file
shown before. In a CLEAR project, the page first says what the folder is for; in any project, it lists the folder's
files, each with a brief summary, and each name opens its file. The owner chose (2026-12-06):
- the summary: the opening sentences of the file's first paragraph, after its title and front matter, up to about
  200 characters, by the same rule for every file (14.3);
- that the folders inside are listed too, after the files, each linked, with a line about it (14.4).

Requirement 14 adds the folder pages. As a folder is now something a tab can show, four clauses are superseded:
- 5.3 by 5.10: selecting a folder shows its page, where it changed nothing;
- 5.4 by 5.11: a link can lead to a folder, as a page's links do;
- 5.7 by 5.12: the detail pane asks for a file only while neither a file nor a folder is selected;
- 6.2 by 6.3: the subtitle is the path of the current tab's file or folder.

5.8 still cites 5.3 for how a file is shown, which 5.10 keeps as it was. 10.1–10.5, 10.8 and 12.6, added in this
change, now say "file or folder" where a tab can show either, and cite the new clauses: 10.4's Example of
`openInNewTab("specs")` changing nothing now opens the folder's page in a new tab.

Contract:
- `ViewerDetail` gains `.folder(ViewerFolderPage)`: the folder's path, what it is for, and its entries
  (`ViewerFolderEntry`: name, path, whether it is a folder, and its line).
- `ViewerWindowEntryPoint` gains `fileSummary` (14.3), `folderPurpose` (14.5) and `folderPageDocument` (14.2), so
  that each rule can be tested on its own.
- `selection`, `select`, `openLinkedFile`, `openInNewTab` and `openInNewTabFromDoubleClick` now take a folder's
  path too.

The page is a Markdown document shown in the tab's page (markdown-view), so it zooms, follows Dark Mode, finds with
⌘F and follows links as a document does. No file is watched while it shows, and the Edit in Markdown Studio button
is dimmed, as no file is shown (8.1).
- Open question for Gate 1: the page is made when it is shown, and not again while it shows. A change to a file's
  text shows on the page when the folder is shown again; a file added or removed shows only once the folder is
  opened again, as in the sidebar (5.8).
- Open question for Gate 1: on a CLEAR project's folders, the page's first paragraph is the app's own text about
  CLEAR (14.5), not read from the project, so it stays the same in every CLEAR project.
- From the audit of Requirement 14: the tests of 5.3, 5.4, 5.7 and 6.2 now cite 5.10, 5.11, 5.12 and 6.3 and cover
  folders, as do those of 10.2–10.5 and 10.8; new tests check 14.1–14.5 against their Examples, against oracles and
  on random trees. Which links a page follows, and its zoom, Dark Mode and find, are a hand check (14.2), as is the
  sidebar selecting a folder's row (5.10): the contract can read neither (contract gaps the evidence auditor
  recorded). The auditor asked:
  - how a page's items are separated: by one line break, as a tight list, as 14.2's Examples show; and whether a
    percent-encoding is in capitals: yes, as `%5B` is;
  - whether the start-of-line escapes apply to what the folder is for: yes, as 14.2 says of both;
  - where a long first sentence is cut: 14.3 now says at its last space within its first 200 characters, as its
    Example has it, and how it is cut with no space there, with Examples. A character is one as a person reads it
    (a Swift `Character`);
  - whether `&nbsp;` is white space: 14.3 now says no-break spaces are, and that a first line `---` with no line
    closing it is a thematic break, each with an Example;
  - whether 14.4's "the first sentence of what it is for" is the sentence 14.5 lists: yes.
- The evidence found a code span inside a link's text summarized as plain text: Foundation keeps no mark of a code
  span or emphasis inside a link, as with an image inside one. A link is now replaced by its text before the text
  is parsed, outside code spans and backslash escapes, which images now skip too.
- The evidence passes with the evidence auditor's new and updated tests and hand checks (2026-12-06).

After that, the owner asked (2026-12-06) for the sidebar's top bar to look like Xcode's, with the folder and
magnifying glass symbols in a pill, as Xcode's navigator bar has its tools, and then for the chosen symbol in the
accent colour. 12.1, added in this change, now draws the control as that bar is drawn: one pill across the
sidebar's width, of glass on macOS 26 and later, the two symbols side by side, each in the middle of its half, the
chosen one in the accent colour, as before, on a grey circle, and the other in the primary colour where it was
grey. The line under the control is gone, as Xcode has none. The choice itself, its help tags and its
accessibility are unchanged.

Expected radius: viewer-window (`ViewerSidebar`), 12.1's hand check, the guide's Sidebar section and
`docs/hand-checks.md`.

Fourth backward check (`findings/CV-5-4.md`, of 5.9, Requirement 14 and 12.1's pill), as answered in this change:
- Flag 1 (no clause: the pill before macOS 26): 12.1 now says it. Before macOS 26, which has no glass, the pill is
  the window's material with a hairline edge, and the hand check says so too.
- Flag 2 (tombstone): the contract's comments on the document view's request now cite 5.11, not 5.4.
- Flag 3 (markdown-view's 2.1 tests): answered in markdown-view's CV-5 delta. The two tests went missing during the
  colour-scheme work, which the owner had reverted, and the evidence auditor restored them.
- Open 1 (bare addresses): the page's renderer links a bare `http://`, `https://` or `www.` address, so a summary
  holding one made a link, which 14.2 rules out. 14.2 now escapes the `:` or `.` that would start one, with an
  Example, and the page does so. The evidence auditor asked whether `HTTP://` or `Www.` are escaped too: no, as
  written, since the renderer links only the lower-case forms.
- Open 2 (autolinks): in a paragraph, `<https://…>` keeps its address, as Foundation reads it as a link before tags
  are removed; 14.3 now has an Example. In an HTML block, where a browser shows nothing for it, it goes.
- Open 3 (the "Opening" placeholder): it's the progress message every read shows, for a file as for a folder, and
  no clause names it. Left as it is; a question for Gate 1 whether 10.4 should say it.
- Open 4 (which README): 14.4 now says the first of the folder's files, in the sidebar's order, named `README.md` or
  `README.markdown` in any letter case. Only a file named `requirements.md`, as written, is a spec's.
- Open 5 (a page's cost): a folder's page reads every file it lists, with no limit, each time its tab is shown. A
  read in flight for a tab that is no longer current is dropped, as the page is made again when the tab is shown
  (10.5). Left for Gate 1: whether 14.1 should limit the work.
- Open 6: 12.1 now says there is no line under the pill.
- Open 7: 10.10 now says a tab's help tag is its file's or folder's path, and so does its hand check.
- Open 8: help's changes are answered in its own delta, and markdown-view's in its.
- Open 9: the README and Version History now say that CLEAR's folders have icons of their own and that their pages
  say what they're for. A folder opened inside a CLEAR project stays a question for Gate 1, as above.
- Open 10: the README now names a CLEAR project's two steps for a folder's line.
- The evidence passes with the evidence auditor's new and updated tests and hand checks (2026-12-06).

Expected radius: viewer-window (`ViewerFolderPage`, the contract's comments), its evidence, the guide, the README,
Version History and `docs/hand-checks.md`.
