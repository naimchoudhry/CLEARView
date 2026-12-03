---
kind: supersede
clauses: { supersede: ["2.3"], add: ["2.12"] }
ticket: CV-2
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: the owner asked (2026-12-03) for Markdown files in hidden folders to be listed too, since Kiro keeps a
project's specs and steering files in `.kiro`. 2.3 skipped every hidden file and folder; 2.12 lists them like any
others, except `.git`.

Expected radius: project-files (the scanner's src). The project's name (4.1) is unchanged: `ProjectNameFinder`
keeps leaving hidden entries out.

Open questions for Gate 1 (drafted as shown; change any of them before approving):
- Only `.git` is skipped. Other hidden folders that can hold Markdown nobody wrote for the project, such as
  SwiftPM's `.build` (dependencies' READMEs) or a Python `.venv`, are listed when they hold Markdown files, as
  `node_modules` already is.
- Hidden Markdown files are listed as well as hidden folders. Finder's order puts a name starting with `.` before
  letters, so a hidden file at the top, such as `.notes.md`, is listed and selected before `README.md`.
- Raised by the evidence auditor: 3.5 still says "2.3 and 2.4 don't apply to the item itself", and 4.1 still names
  hidden entries "(2.3)". 2.3's tombstone points to 2.12, and 4.1's rule is unchanged. 3.5 is read as covering
  2.12's `.git` rule too, so choosing a `.git` folder itself lists its Markdown files. Superseding 3.5 and 4.1 only
  to name 2.12 would change no behaviour, so they're left as they are.
- Raised by the evidence auditor: `.git` is matched exactly, so a folder named `.GIT` is listed.

Evidence: with hidden folders listed, one run of the 2.7 fuzz test failed (seed 81985836991335). Its generated tree
put `Z.MD` and `z.md` in one folder, which APFS keeps as one file, so the oracle expected a file the disk couldn't
hold. The evidence auditor fixed the generator: no two names in a folder are equal ignoring letter case and Unicode
normalization. The scanner was right.
