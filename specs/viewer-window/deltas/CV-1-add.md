---
kind: add
clauses: { add: ["1.1", "1.2", "1.3", "2.1", "2.2", "2.3", "2.4", "2.5", "3.1", "3.2", "3.3", "3.4", "3.5", "3.6", "4.1", "5.1", "5.2", "5.3", "5.4", "5.5", "5.6", "5.7", "6.1", "6.2", "7.1", "7.2", "7.3", "7.4", "7.5"] }
ticket: CV-1
tier: 2
emergency: false
visible: true
---
Why: CLEARView 1.0's window, as the owner asked (2026-12-02): prompt for a folder or Markdown file on launch, list
the folders holding Markdown files in a sidebar with collapsible folders, select the first file and show it
rendered beside the sidebar; open a single file so both panes show it; and title the window with the project's
name.

Expected radius: viewer-window (new unit), app/, Support/ (Info.plist, entitlements), CLEARView.xcodeproj,
install.sh, units/Package.swift.

Open questions for Gate 1:
- 3.2: folders start closed, except those holding the first file.
- 3.6: while something loads, the sidebar is empty and the detail pane shows progress, rather than keeping what
  was open before.
- 5.4: a link to another listed Markdown file selects it in the sidebar.
- 7.1: one window; opening something replaces what it shows, and closing it quits the app.
- Files aren't watched: a file is read again each time it is selected, and a folder is scanned again only when it
  is opened again.
- 2.5 and 7.5: the app is sandboxed, reading only what the user opens; it can't follow a link to a Markdown file
  outside the opened folder.
- 7.3: the app imports the Markdown type itself, so Finder offers it even where no other app declares the type.
- 7.4: the window, sidebar, accent colour and icon follow Markdown Studio's look.
- The bundle identifier is `com.example.CLEARView`, a placeholder until the owner picks one; changing it later
  resets the app's saved window size and position.
