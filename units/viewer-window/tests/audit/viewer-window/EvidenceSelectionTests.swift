import Testing

// CV-17: how the Evidence list marks its selected row (15.21). The selection and its drawing are the view's, so it is
// judged by eye in the running app.

// clear-clause: viewer-window#15.21
// clear-needs: app
@Test("viewer-window#15.21: in the running app, the selected row of a spec, a clause or a test is marked by a light tint of the accent colour behind it, grey while the list lacks keyboard focus or the window is not the active one, and its text, symbols and labels keep their colours",
      .disabled("NOT RUN: needs app (contract gap: the selection and its drawing are the view's, the model has no selected row): open a demo CLEAR project in the app (one spec with a clause that has a test, a clause with no test, a clause whose report result is PASS checked by hand, and a spec with a Gate 2 approval) and choose Evidence in the sidebar. Click the PASS clause checked by hand: its row shows a light tint of the accent colour behind it (a pale wash, not the solid accent colour); its ID and statement show in the primary colour (black in light mode, white in dark mode), PASS in green and \"By hand\" with its hand symbol in grey, as on an unselected row. Click the clause with no test: the tint moves to its row and the orange triangle and \"No tests\" stay orange. Click a test under a clause: its row shows the tint, its name in the primary colour and its comment and \"Needs …\" line in grey. Click a spec's row: its row shows the tint, its name in the primary colour, and its Gate 2 label keeps its colour (green checkmark, orange exclamation mark or grey text). Press Down and Up: the tint moves to the row below and above, each time as before. Then click in the page: the tint on the selected row turns grey and stays on that row, the row's text, symbols and labels keep the same colours; click the row again: the tint is the accent colour's again; make another window the active one: the tint is grey, and active again: the accent's. Check by eye that no selected row, in any of those cases, is the solid accent colour (coral) with white text, which is how the table draws a selection of its own, and that the tint looks the same as the selected task's in the Tasks section (16.7). Change the system accent colour (System Settings > Appearance): the tint follows it. A measurement of the row's background (zoom on a screenshot) differs from the sidebar's own background in each case"))
func evidenceSelectionTint() {}

// clear-clause: viewer-window#15.21
// clear-needs: app
@Test("viewer-window#15.21: in the running app, Must not: no selected row of the Evidence list is drawn in the accent colour with its text in white",
      .disabled("NOT RUN: needs app: with the demo project's Evidence list showing, select in turn a spec row, a PASS clause row checked by hand, a FAIL or NOT RUN clause row, a clause row with the \"No tests\" flag and a test row, with the list focused (click it) and unfocused (click in the page): in none of the ten cases is the row a solid block of the accent colour, and in none does its text turn white: PASS stays green, FAIL red, NOT RUN and \"No tests\" orange, \"By hand\" and the secondary lines grey, the ID and statement of a clause and the name of a test in the primary colour; zoom on a screenshot of a selected row and compare its background with a pure accent-colour swatch: the row is clearly lighter"))
func evidenceSelectionNotSolid() {}

// clear-clause: viewer-window#15.21
// clear-needs: app
@Test("viewer-window#15.21: example: in the running app, clicking a clause whose result is PASS and that was checked by hand marks its row with a light tint of the accent colour, its ID and statement in the primary colour, PASS in green and \"By hand\" in grey; clicking in the page then turns the tint grey",
      .disabled("NOT RUN: needs app: in the demo project with Evidence chosen, whose report gives a clause PASS with product_check person (so its row shows PASS and \"By hand\"), click that clause's row: it shows a light tint of the accent colour, its ID and the start of its statement in the primary colour, \"PASS\" in green and \"By hand\" with the hand symbol in grey; then click anywhere in the page text: the tint of that row turns grey, with the same text colours as before"))
func evidenceSelectionExample() {}
