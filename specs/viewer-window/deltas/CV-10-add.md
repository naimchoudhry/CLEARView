---
kind: add
clauses: { add: ["5.14", "12.10"] }
ticket: CV-10
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: part of CLEARView 1.2.2. The owner reported (2026-12-08) that, browsing the sidebar's files and folders, the
arrow keys didn't move to the next or previous one, and asked for Right and Left to open and close a folder (5.14).
The owner chose (2026-12-08) to give the project search's results the same Up and Down (12.10), which had the same
fault, and to make this part of the unreleased 1.2.2 (build 6) rather than a version of its own.

Cause: built with the macOS 27 SDK, a SwiftUI sidebar list doesn't take keyboard focus when it's clicked, as it did
built with the macOS 15 SDK. After a click in the sidebar the page, or the search field, kept focus, and the arrow
keys went there. Once a list has focus, the keys are the list's own (macOS's outline view).

Contract: none.

Expected radius: viewer-window's sidebar view (`ViewerSidebar.swift`). The model doesn't change: the keys select
through the list's selection, as a click does (5.10, 12.6). help's Guide gains the keys in its lines on the sidebar
and in its keyboard shortcuts, and Version History's 1.2.2 entry gains a line; no help clause changes, as the
version stays 1.2.2 (6). README's What's new, Features and Keyboard shortcuts change with it, and
`docs/hand-checks.md` adds 5.14 and 12.10.

Open questions for Gate 1:
- 5.14: any click in the Files list gives it focus: on a row, the selected row, a folder's disclosure triangle, or
  the space below the rows.
- 5.14: Left on a file or a closed folder at the top of the tree, which no folder holds, changes nothing, as Up on
  the first row and Down on the last do.
- 12.10: Up and Down step over files' rows and lines alike, and a file's row shows its first match (12.6). Right and
  Left do nothing in the results, which have no folders.
- 5.14, 12.10: only a click gives a list focus. ⇧⌘F still puts the cursor in the search field (12.2), and Tab moves
  focus as before.

Backward check (`findings/CV-10.md`), answered (2026-12-08):
- Flag, no clause (the Guide's sidebar keys in Keyboard Shortcuts): accepted as the Guide's wording. help#2.6 asks
  the section for every shortcut of the app's menus and doesn't limit it to those, and the section already lists
  ⌘-click and double-click; the Guide's lines are content (help#2.5), as in CV-6 to CV-9.
- Flag, evidence weaker than clause (every test a hand check): accepted. Keyboard focus is the view's, which the
  contract doesn't expose, so both clauses declare their Examples as hand checks, and `docs/hand-checks.md` lists
  them. Claude has since seen every Example in the installed 1.2.2 (6), with real clicks; only the owner's checks
  count.
- Open, the keys are the outline view's own: as 5.14's Decided note says. In the installed app, Left on
  `clear/rules.md` selected `clear` and showed its page, and Up, Down and Left at the edges changed nothing; the
  hand checks hold it.
- Open, Right and Left in the results: meant. 12.10 now says they change nothing. ⇧⌘F putting the cursor in the
  search field is 12.2's, which the hand check only uses.
- Open, the tap gesture and 5.10's double-click and the shortcut menu: they keep working. The gesture is
  simultaneous, so the list still gets every click; in the installed app a double-click opened a new tab, and in a
  test copy linked like it, the shortcut menu showed and a disclosure triangle opened its folder. Their own clauses'
  hand checks (8.5, 10.4, 5.13) look at them again.
- Open, help's text tied to no clause: meant, as the radius says; no help clause changes.
