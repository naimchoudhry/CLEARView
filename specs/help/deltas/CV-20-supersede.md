---
kind: supersede
clauses: { supersede: ["1.4", "2.6"], add: ["1.5", "2.11"] }
ticket: CV-20
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: ⌘? doesn't open the Guide, though the Help menu, the Guide and the README give it. The observing auditors saw
it on 1.5 (11) and 1.5.2 (13): no shortcut beside CLEARView Guide, and nothing opened when it was pressed. The
cause, found on 2026-12-16 on macOS 27.0.1: the first time the Help menu is opened, macOS takes ⌘? off the menu's
item for good, in a bare SwiftUI test app as in CLEARView, and System Settings gives the same keys (⇧⌘/) to its own
Show Help menu. The owner chose (2026-12-16) to give the Guide no shortcut, over ⌥⌘/, which kept its place in the
test app.

1.5 is 1.4 without the shortcut, and says that no item of the Help menu has one. 2.11 is 2.6 without the Help
menu's shortcuts, and keeps ⌘? out of the whole Guide, whose Welcome section also gives it.

Contract: `HelpMenuItem.keyEquivalent` goes, as no item has a shortcut. Its one use is in `HelpUnit.swift`, and the
evidence of 1.4 reads it, so the help unit and its tests don't compile until the builder and the auditor have
followed. The doc comment cites 1.5 instead of 1.4, as will the `clear-implements` tags.

Expected radius: the Help menu's items (`HelpUnit.swift`); the Guide's Keyboard Shortcuts section, whose Help table
goes, and the tip that ends its Welcome section, which can name Help ▸ CLEARView Guide instead (`GuideContent.swift`);
Version History's 1.5.3 entry, with the 1.1 entry's mention of ⌘? left as what that release brought
(`VersionHistory.swift`); the tag in `app/CLEARViewApp.swift`; the README's Help built in feature and its shortcuts
table; `docs/hand-checks.md`; and the auditor's tests for 1.5 and 2.11, which follow those of 1.4 and 2.6.

Product checks: help#1.5 (needs app: the Help menu's items, opened twice), help#2.11 (needs app: the menus' shortcuts beside the page's).

Version: part of CLEARView 1.5.3 (14), not yet released. The owner first chose (2026-12-16) to release CV-21 without
this, then, as the observing auditor couldn't check 1.4's ⌘?, to add it, with viewer-window CV-22. Version History's
clause, 4.15 (CV-21-supersede), already names 1.5.3 and stays as it is.

Open questions for Gate 1:
- The new tags lapse the checks of every clause tagged in `HelpUnit.swift`, `GuideContent.swift` and
  `app/CLEARViewApp.swift`.

Backward check (`findings/CV-20.md`), answered (2026-12-16). No behaviour without a clause.
- Flag, evidence weaker than clause (no test reads the menu's shortcuts): the auditor added a test that presses ⌘? on
  the Help menu's items in a window, after a button with that shortcut has answered it.
- Flag, evidence weaker than clause (2.11's test covers the guide alone): as the clause has it. Version History isn't
  a section of the guide, and names ⌘? to say that it is gone.
