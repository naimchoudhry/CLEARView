---
kind: add
clauses: { add: ["5.13"] }
ticket: CV-6
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.1.2. The owner asked (2026-12-07) for Show in Finder in the sidebar's shortcut menu, which held
only Open in New Tab, opening a Finder window or tab that shows where the file is (5.13). The front matter moves to
`clear: 0.3` (PROC-2).

Contract:
- New: `ViewerFileRevealing`, which asks Finder to show a file or folder.
- `ViewerModeling` gains `showInFinder(_:)`.
- `ViewerWindowEntryPoint` gains `makeModel(…revealer:)` and `makeFinderRevealer()`. The models the other
  `makeModel`s make show nothing in Finder.

Expected radius: viewer-window (contract, model, sidebar, entry point and a Finder revealer), its sandbox stub, and
app/ (passing Finder's revealer to each window's model). help lists the release in Version History (help
CV-6-supersede), and its Guide names Show in Finder. The release sets the app's version, 1.1.2 (build 3), in
`CLEARView.xcodeproj/project.pbxproj`, which makes every hand check stale, so `docs/hand-checks.md` lists them all
again, with 5.13 among them.

Open questions for Gate 1:
- 5.13: Show in Finder is only in the Files section's shortcut menu, not on the project search's results, on the
  tabs, or in the File menu.
- 5.13: the sidebar lists what the folder held when it was opened (project-files), so a file deleted since is still
  listed, and Show in Finder asks Finder for a file that isn't there.

Backward check (`findings/CV-6.md`), answered (2026-12-07):
- Flag, no clause (the shorter `makeModel`s show nothing in Finder): the spec's preamble now names the six-argument
  `makeModel` and says what each shorter form leaves out.
- Flag, outside radius (the version in `project.pbxproj`): release housekeeping named in the radius, as for 1.1 in
  CV-5. No clause sets the version; `clear/rules.md` (Project docs) does.
- Flag, evidence weaker than clause (the menu's order, and Finder itself): both stay hand checks. As for 10.4's
  shortcut menu, `swift test` can't read a hosted SwiftUI view's menu, and a test that called Finder would open
  Finder windows on every run.
- Flag, evidence weaker than clause ("nothing open" only on a fresh model): 5.13's Must not now names a folder still
  loading and one that failed to open, with an Example, and the evidence covers both.
- Open, the closed-window guard: `showInFinder` does nothing once the window has closed, as `editInMarkdownStudio`
  doesn't (9.6). A closed window has no menu, so nothing observable depends on it.
- Open, Finder from the sandbox: seen working in the installed 1.1.2 (build 3) on 2026-12-07, for a file and a
  folder (the "Seen" in `docs/hand-checks.md`). The owner's hand check is the record.
- Open, `paths.first`: the sidebar selects one row at a time, so its menu always acts on one path, as Open in New
  Tab does.
- Open, front matter: project-files, markdown-view and view-options move to `clear: 0.3` with their next deltas
  (PROC-2).
