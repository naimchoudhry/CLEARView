---
kind: add
clauses: { add: ["1.1", "2.1", "2.2", "2.3", "2.4", "2.5", "2.6", "2.7", "2.8", "2.9", "2.10", "2.11", "3.1", "3.2", "3.3", "3.4", "3.5", "4.1", "4.2", "4.3", "5.1", "5.2", "5.3"] }
ticket: CV-1
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.0, a Mac app that shows every Markdown file of a CLEAR project, or any folder, in one window. The
owner asked (2026-12-02) for a prompt for a folder on launch, a sidebar of the folders that hold `.md` files with
collapsible folders, the first file selected, opening a single `.md` file, and the window titled with the project's
name when it can be worked out from the folder.

Expected radius: project-files (new unit), units/Package.swift.

Open questions for Gate 1 (drafted as shown; change any of them before approving):
- 1.1: `.markdown` files count as well as `.md`.
- 2.3–2.5: hidden files and folders, packages and symbolic links are left out.
- 2.6: within a folder, files come before folders, so a project's root files (README.md…) come first and the first
  file is the first of them.
- 4.1: the project's name comes from the README's first level-one heading, then an Xcode workspace or project,
  then `Package.swift`, then `package.json`, then the folder's name.
