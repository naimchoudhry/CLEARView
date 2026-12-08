---
kind: add
clauses: { add: ["10.12", "10.13", "10.14"] }
ticket: CV-9
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.2.2. The owner asked (2026-12-08) for CLEARView's tabs to do what Markdown Studio's do: move when
dragged along the tab bar (10.12), and offer a shortcut menu (10.13) of Close Tab, Close Other Tabs and Move Tab to
New Window (10.14). Markdown Studio's tabs are macOS's own window tabs, which CLEARView can't use (9.7), so its own
tab bar does these itself. The owner chose (2026-12-08) to leave out the menu's Show All Tabs, macOS's tab overview.

Contract:
- `ViewerModeling` gains `moveTab(_:to:)`, `closeOtherTabs(_:)`, `movedTab(_:)`, and `open(_:)` for a moved tab.
- New: `ViewerMovedTab`, what a new window opens for a moved tab: the folder or file the tab's window opened, and
  the file or folder the tab shows.
- `ViewerWindowsModeling` gains `moveTabToNewWindow(_:of:)`.

Expected radius: viewer-window (contract, model, window set, the tab bar, and the window's view, which hands the
window set to the tab bar). The sandbox stub stubs only the entry point, which doesn't change. help lists the release
in Version History (help CV-9-supersede), and its Guide describes dragging tabs and the tab menu. The release sets
the app's version, 1.2.2 (build 6), in `CLEARView.xcodeproj/project.pbxproj`, which makes every hand check stale, so
`docs/hand-checks.md` lists them all again, with 10.12, 10.13 and 10.14 among them; README's What's new, Features and
How it's built change with it.

Open questions for Gate 1:
- 10.12: dragging a tab that isn't current leaves it not current; a click makes a tab current (10.10).
- 10.12: a tab moves only along its own window's tab bar. It can't be dragged out into a window of its own, or into
  another window's tab bar, as macOS's own tabs can; Move Tab to New Window (10.14) gives a tab a window of its own.
- 10.13: with one tab, the menu's three items show dimmed, as macOS's own tab menu dims what it can't do and File ▸
  Close Tab is dimmed (10.9), rather than left out, as Edit All Files in Markdown Studio is for a folder with no files
  of its own (8.5).
- 10.13: the items are only in a tab's shortcut menu. The menu bar doesn't gain them, though macOS's Window menu has
  Move Tab to New Window for its own tabs.
- 10.14: the new window opens the folder or file again: the tab's page starts at the top, its find bar hidden, and
  the window's sidebar and project search start as a newly opened window's do.

Backward check (`findings/CV-9.md`), answered (2026-12-08):
- Flag, no clause (no line beside the dragged tab): 10.10's rule. The dragged tab moves with the pointer, so it is
  the tab under the pointer for the whole drag, and 10.10 draws no line beside that tab. The code names the dragged
  tab as well as the hovered one so that this holds however the pointer's hover is reported during a drag.
- Flag, no clause (`matches`, `minimumDistance: 4`): part of a drag. A press that moves less than 4 points is a
  click, which makes the tab current (10.10). When the tabs change during a drag (one closed or opened from the
  keyboard), the place it was over is gone, so the bar draws the tab back in its place. The check read that such a
  drag moves nothing; letting go still moved the tab by the old places, so `ViewerTabBar` now checks `matches`
  when the drag ends too, and it moves nothing, as drawn.
- Flag, evidence weaker than clause (a folder tab's open folders): 10.14's folder Example now moves `specs/a`, with
  `expandedFolders` {`specs`}, and the auditor's tests check it, for the move and for `open`.
- Flag, evidence weaker than clause (a tab showing neither): a new Example runs `movedTab` and `moveTabToNewWindow`
  on the tabs [README.md, -*], and the auditor's tests check it.
- Flag, evidence weaker than clause (the menu): accepted. The menu, its dimming and the accessibility actions are
  the view's, which the evidence runner can't read, so 10.12's and 10.13's running-app Examples are hand checks
  (`docs/hand-checks.md`).
- Open, `movedTab` nil for a closed window or one with no opened URL, and `moveTabToNewWindow` for a model not in
  the set: part of "the tab's window". A closed window's model has left the set (9.6), and a window has tabs only
  while a folder or file is open (10.1), so neither has a tab menu to choose from; the checks keep such calls from
  acting.
- Open, "from the top, with its find bar hidden" only in the Decided note: 10.14 now says it, with an Example for
  the find bar (tested) and the running-app Example for the page (a hand check). It stays a Gate 1 question above.
- Open, `ViewerWindowView.swift` not tagged 10.12–10.14: left. It hands the window set to the tab bar as it hands
  the model, and adds no behaviour of its own; the tab bar, which carries the drag and the menu, is tagged, and the
  radius names the view.
- Open, the tabs sliding aside held only by a hand check: so the running-app Example says, as for 10.10's look. It
  has since been seen in the installed app, a drag held part way (`docs/hand-checks.md`), and the owner's check
  covers it.
- Open, `.disabled` items and left-out actions: meant, as 10.13 says. A menu item can show dimmed; an
  accessibility action can only be offered or not, so the element offers them while there is more than one tab, as
  10.10 offers Close Tab.
