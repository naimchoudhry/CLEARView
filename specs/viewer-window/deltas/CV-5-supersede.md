---
kind: supersede
clauses: { supersede: ["7.1"], add: ["3.7", "9.1", "9.2", "9.3", "9.4", "9.5", "9.6", "9.7", "9.8", "9.9", "9.10", "10.1", "10.2", "10.3", "10.4", "10.5", "10.6", "10.7", "10.8", "10.9", "10.10", "10.11", "11.1", "12.1", "12.2", "12.3", "12.4", "12.5", "12.6", "12.7", "12.8", "13.1", "13.2", "13.3", "13.4", "13.5", "13.6", "13.7", "13.8", "13.9", "13.10"] }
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
  - gains `makeModel(…searcher:)`, `makeWindows`, the File, Find and Window menu items, and the tab title's
    fitting: `fittedTabTitle` and `tabTitleWidth`;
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
- 10.10: the current tab and the + button are glass on macOS 26 and later, and a raised fill on macOS 15.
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
  and reacts when pressed.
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
