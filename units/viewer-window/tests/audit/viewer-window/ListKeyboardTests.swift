import Testing

// Requirement 5 (5.16) and Requirement 12 (12.10): a click in the sidebar's Files list or in the project search's
// results gives it keyboard focus, and then the arrow keys move through it. Keyboard focus is the view's, which the
// contract doesn't expose: the keys select through `select`, `setFolder` and `openSearchResult`, as a click does
// (5.10, 5.2, 12.6), which Requirements 5 and 12's other tests already cover. Every Example and Must not of these two
// clauses is therefore a hand check in the running app.

// MARK: 5.16

// clear-clause: viewer-window#5.16
// clear-needs: app
@Test("viewer-window#5.16: in the running app, clicking a row after the page was clicked gives the list focus, and Down selects the next row",
      .disabled("NOT RUN: needs app: with the page clicked last and README.md selected, click docs's row: docs shows selected in the accent colour (not grey) and its page is shown; press Down: specs is selected and its page shown"))
func filesClickThenDownByHand() {}

// clear-clause: viewer-window#5.16
// clear-needs: app
@Test("viewer-window#5.16: in the running app, clicking the selected row and pressing Up selects and shows the row above",
      .disabled("NOT RUN: needs app: with the page clicked last, click the already selected row, then press Up: the row above is selected and shown (the page does not scroll instead). Also try the click on a folder's disclosure triangle and on the empty space below the rows: each gives the list focus, so Up and Down move the selection"))
func filesClickSelectedThenUpByHand() {}

// clear-clause: viewer-window#5.16
// clear-needs: app
@Test("viewer-window#5.16: in the running app, Right opens a closed folder and Left closes it or goes up to the folder holding a file",
      .disabled("NOT RUN: needs app: with clear closed and selected and the list focused: press Right: clear opens; press Down: the first file clear holds in list order is selected and shown (files come first, in Finder's name order: in CLEARView's own folder, the first row under clear, not clear/rules.md); press Left: clear is selected and its page shown; press Left again: clear closes"))
func filesRightLeftByHand() {}

// clear-clause: viewer-window#5.16
// clear-needs: app
@Test("viewer-window#5.16: in the running app, a key that has nowhere to go changes nothing",
      .disabled("NOT RUN: needs app: with the list focused: press Up on the first row, Down on the last row, and Left on README.md or on a closed specs, which no folder holds: the selection, the open folders and the page do not change"))
func filesKeysAtTheEdgesByHand() {}

// clear-clause: viewer-window#5.16
// clear-needs: app
@Test("viewer-window#5.16: in the running app, Must not: the list takes no focus without a click in it",
      .disabled("NOT RUN: needs app: with the page clicked last (the list not focused), make another tab current, then click a link in the page that leads to another listed file (5.11): the page keeps keyboard focus, the list does not, and Up and Down scroll the page and do not change the selection."))
func filesNoFocusWithoutClickByHand() {}

// MARK: 12.10

// clear-clause: viewer-window#12.10
// clear-needs: app
@Test("viewer-window#12.10: in the running app, Down moves from a result's line to the next file's row, then to its line",
      .disabled("NOT RUN: needs app: with results for a.md (line 1) and b.md (line 3) and the page clicked last: click a.md's line 1: the line shows selected in the accent colour, a.md is shown and its match is current; press Down: b.md's row is selected, b.md is shown and its first match is current; press Down: its line 3 is selected and shown; press Up twice: the selection goes back to b.md's row, then to a.md's line 1"))
func resultsClickThenDownByHand() {}

// clear-clause: viewer-window#12.10
// clear-needs: app
@Test("viewer-window#12.10: in the running app, Right and Left do nothing in the results",
      .disabled("NOT RUN: needs app: with the results focused after a click, press Right and Left: the selection and the page do not change; press Up on the first result and Down on the last: nothing changes"))
func resultsRightLeftByHand() {}

// clear-clause: viewer-window#12.10
// clear-needs: app
@Test("viewer-window#12.10: in the running app, Must not: the results take no focus when they change while typing",
      .disabled("NOT RUN: needs app: after a click in the results, click the search field and type: the text goes into the field, which keeps focus as the results change on each keystroke; the results never take the keys while you type. Press Shift-Command-F with the results focused: the cursor goes into the search field"))
func resultsNoFocusWhileTypingByHand() {}
