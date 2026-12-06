---
kind: supersede
clauses: { supersede: ["2.2"], add: ["2.4", "2.5", "6.1", "6.2", "6.3", "6.4", "6.5", "6.6", "6.7", "6.8", "6.9", "6.10", "6.11"] }
ticket: CV-5
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.1. The owner asked (2026-12-05) for:
- zoom buttons and pinch to zoom as in Markdown Studio. The page shows at the app's zoom (2.4).
- Dark Mode buttons as in Markdown Studio. 2.2 followed the system's appearance only. 2.5 follows the window, which
  follows the app's Dark Mode setting.
- a search within each tab, as in Markdown Studio, started with ⌘F. The page finds text in what it shows
  (Requirement 6), and the window's find bar drives it (viewer-window, Requirement 13). The owner chose
  (2026-12-05) Markdown Studio's full set of search options.

The rules for finding follow Markdown Studio's rendered pane (its find-replace, Requirements 9–12), without
replacing, which a read-only viewer doesn't do.

Contract:
- `MarkdownViewConfiguration` gains `zoom`, `onFinderReady` and `onFindResult`.
- New: `MarkdownFinding` (`show`, `find` and `selectMatch`), `MarkdownFindSearch`, `MarkdownFindMode` and
  `MarkdownFindResult`.
- `MarkdownPageHosting` now refines `MarkdownFinding`, which declares its `show`.
- `MarkdownPageNames` gains the two highlight names.

Expected radius: markdown-view (contract, `MarkdownPage`, `MarkdownPageView`, `page.html` and `view.js`), its consumers
viewer-window and app/, and the help unit, whose windows show their Markdown through this view.

Open questions for Gate 1:
- 6.1: the page has no folded sections, so a match is always revealed by scrolling alone. A match inside a closed
  `details` element is found and highlighted, but stays hidden until the element is opened.
- 6.2: text hidden by a style attribute, such as `<span style="display:none">`, is still searched, as in Markdown
  Studio.
- 6.5: JavaScript's regular expressions differ from the project search's ICU ones (project-files#8.4). A pattern
  valid in one can be invalid in the other.
- 6.8: after another document is shown, no match is current, so the find bar shows "N matches". Find Next then goes
  to the first match (viewer-window#13.5).
- Clarified after the first evidence run (2026-12-05):
  - 2.4: the column's widest width scales with the zoom (a narrow view still limits the column), and an infinite
    zoom shows the page at 1, as 0 does.
  - 6.2: the Must not is about a literal query with no "\n" in it.
  - 6.4: the mode is part of the search, as in project-files#8.3 and Markdown Studio: "aaa" ends with "aa".
  - 6.5: a query has to be valid on its own, before the mode's brackets go around it.
  - 6.8: when no match remains, no match is current.
  - 6.9: where a match's range starts and ends when it takes in a "\n" added between blocks.
  - 6.10: a page made by `makePage` also hands itself to `onFinderReady`.
- Clarified after the second evidence run (2026-12-05): 2.4's fourth Example reads the zoom of the web view inside
  the view, as the contract hands out no web view (`MarkdownFinding` has none).
- From the audit:
  - The 2.5 test uses a window that isn't on screen. The tests that run calls at once now start them with
    `Task.immediate` where macOS has it, so they no longer rely on the order tasks run in on the main actor.
  - 6.3 and 6.5: how an empty match is passed over, for a pattern such as "a??" or "|a", isn't stated; the
    evidence avoids such patterns.
  - 6.5: the evidence compares a whole error with JavaScript's own message for `new RegExp(query, 'mu')`; the
    Examples check only how it starts.
  - 6.9: a boundary between blocks lies before the "\n" added there, so a match that ends at the end of
    `#document` ends at `#document` after its last child, not inside the last element.
  - 6.10: the evidence also expects no page to be handed over before the first `show`.

Backward check (`findings/CV-5.md`), as answered in this change:
- Flag 1 (no clause): 6.7 now says what a failed call gives. When the page's script can't be called for a `find`
  or `selectMatch`, or its result can't be read, the view returns `.none` for that call and reports it. This has no
  evidence: the contract gives no way to make the page's script fail.
- Flag 2 (untagged): `MarkdownPageView.swift` no longer cites 2.5 and 6.10, which `page.html` and
  `MarkdownPage.swift` implement.
- Flag 3 (6.2, `template`): the evidence auditor added a test that searches a document with text inside a
  `template`. The guard in `view.js` can't be reached, as a `template`'s content isn't among its child nodes, but
  the behaviour now has evidence.
- Raised by help's backward check: 6.2 now says that text that isn't shown for now, such as the inside of a closed
  `details` element, is searched: its matches count, and stay hidden until it is shown, as the guide says. The
  evidence auditor added a test for it.
- Open 1 (6.5 and 6.8): a search whose expression is invalid isn't active, so a later `show` searches nothing and
  reports nothing, and the find bar keeps showing the error until the query changes. Left as it is, for Gate 1.
- Open 2 (6.9's colours): a hand check, in `docs/hand-checks.md`, for the owner to record.
- Open 3 (6.1): a collapsed caret counts as a selection, so the first match at or after it becomes current. The
  page can't have a caret outside `#document` today. Left as it is.
- Open 4 (6.2, text hidden by a style attribute): searched, as listed above. The evidence tests it only against
  its own walker.
- Open 5 (6.8, a new root): as the clause says.
- Open 6: `clear/rules.md` allows several clauses on one test's tag line. One clause per line is the rule for
  implementation tags.
- Open 7: the contract's comments now cite 6.4 for the modes and 6.5 for regular expressions.
- The evidence passes with the evidence auditor's new tests (2026-12-05).

Fourth backward check (`findings/CV-5-4.md`), as answered in this change:
- Flag 1 (2.1's tests removed): not meant. The two tests went missing during the colour-scheme work, which the
  owner had reverted, and the revert didn't bring them back. The evidence auditor restored them, so 2.1's computed
  style and its centred column have evidence again.
- Open 1: as above, the removal wasn't deliberate.
- Open 2: with 2.1's tests back, a broken `max-width` fails 2.1 itself; `ZoomTests`' check of the column stays an
  instrument check for 2.4.
- Open 3: agreed: the colours moved into constants, with the same values.
- Open 4: as answered for the first check, several clauses on a test's tag line are allowed.
- The evidence passes with the two tests restored (2026-12-06), so 2.1 has three tests again.
