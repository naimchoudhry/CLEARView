---
kind: fix
clauses: { fix: ["2.4"] }
ticket: CV-28
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: the observing auditor found, on 1.5.5 (16) (2026-12-23), that Control-clicking a word on a page offers Search
with Google, which opens the default browser: a command that opens something, which 2.4 rules out. WebKit adds it
to the menu of any selected text. The page's menu filter removes the eleven commands 2.4 names, by WebKit's
identifiers, and not this one (`WKMenuItemIdentifierSearchWeb`). The owner chose to fix it in 1.5.5 (2026-12-23).

Missed: 2.4's only check was by hand, its Example a link's menu, and no observation before 1.5.5 Control-clicked a
word of plain text, so the menu that holds Search with Google was never opened. The fix adds a test that runs the
page's menu filter on a menu holding it.

Contract: none changes.

Expected radius: `units/markdown-view/src/MarkdownPage.swift` (the menu filter's list of identifiers); the
auditor's test for 2.4; Version History's 1.5.5 entry and the README's What's new.

Product checks: web-content-safety#2.4 observe (needs app: the menu of a word of plain text, of a link and of an image)

Hazards:
- H1: doesn't apply, each page's menu is filtered the same way in every tab and window.
- H2: doesn't apply, the menu is the same in any folder.
- H3: 2.4: the change takes an item out of a context menu that WebKit makes; WebKit's other items, such as Look Up
  and Translate, stay, as they open nothing outside the app's own panels.
- H4: doesn't apply, the menu is AppKit's, not page text.
- H5: doesn't apply, the menu's focus is as before.
- H6: doesn't apply, nothing runs `clear/bin/clear`.
- H7: doesn't apply, nothing on disk is read.
- H8: doesn't apply, the menu doesn't depend on the page's size.
- H9: doesn't apply, no actions are queued.
- H10: 2.4: VoiceOver and the keyboard reach the same menu, without Search with Google.

Version: CLEARView 1.5.5 (16), as the owner chose (2026-12-23).

Open questions for Gate 1:
- WebKit's other items stay as they are; any other the owner finds that opens something comes out the same way.
