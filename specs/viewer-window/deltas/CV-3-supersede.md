---
kind: supersede
clauses: { supersede: ["7.5"], add: ["7.6"] }
ticket: CV-3
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: a bug fix for 8.2, found in the owner's hand checks on 2026-12-05. A file from a folder chosen in the open panel
opened Locked in Markdown Studio, which said it didn't have permission to write to it. Markdown Studio is sandboxed,
and macOS gives it no more access to a file CLEARView hands it than CLEARView has. Under 7.5 the open panel gave
CLEARView read-only access. A folder handed over by `open` gave CLEARView read-write access, and Markdown Studio
could save. The owner chose (2026-12-05) to give CLEARView read-write access to what the user opens (7.6), rather
than keep files from the open panel Locked in Markdown Studio.

Expected radius: `Support/CLEARView.entitlements`. No contract or unit code changes.

Regression evidence: the entitlements test cites 7.6 and the clause it violated, 8.2. Saving a file from a folder
chosen in the open panel is part of 8.2's hand check (`docs/hand-checks.md`).

Open questions for Gate 1:
- CLEARView still never writes, but the sandbox no longer makes sure of it: only its code does, and backward checks
  look for code that does more than the clauses ask. Should a clause say so, with evidence that opening, reading and
  watching a folder leave it unchanged? The backward check suggests one (flags 1 and 2); this delta doesn't add it.
  The owner chose (2026-12-05) to add it, as CV-4: project-files#7.1 and markdown-view#5.1.
- 2.5's Decided note still names "(7.5)". 7.5's tombstone points to 7.6, and 2.5's rule is unchanged, so it's left
  as it is.

Backward check (`findings/CV-3.md`), as answered in this change:
- Flags 1 and 2: the auditor read all of `units/*/src/`, `app/` and `vendor/` and found no code that writes, moves or
  deletes a file, so the README's "CLEARView never changes a file" is true of the code. No clause states it; whether
  to add one is the first open question above.
- Open 1: 2.5's note, as above.
- Open 2: saving a file from a folder chosen in the open panel is 8.2's hand check, which the owner records.
- Open 5: the evidence reads the source entitlements, not the signed app. `codesign -d --entitlements -` on the
  installed app shows `user-selected.read-write` (2026-12-05), and 8.2's hand check uses that app.
