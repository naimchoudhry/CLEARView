// clear-implements: help#4.1
// clear-implements: help#4.3
// clear-implements: help#4.17
import HelpContract
import SwiftUI

/// Help ▸ Version History: what changed in each release, newest first.
struct VersionHistoryView: View {
    let markdown: String
    /// Shows Markdown read-only at the app's zoom (the Markdown view, wired by the app).
    let render: (String) -> AnyView

    var body: some View {
        render(markdown)
            .frame(minWidth: HelpWindows.versionHistoryMinWidth, minHeight: HelpWindows.versionHistoryMinHeight)
    }
}

enum VersionHistory {
    /// The version of this copy of the app, as shown in About CLEARView.
    static func currentVersion(bundleInfo info: [String: Any]?) -> String {
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(version) (\(build))"
    }

    static func markdown(currentVersion: String) -> String {
        "# Version History\n\nYou're using CLEARView **\(currentVersion)**.\n\n" + releases
    }

    private static let releases = #"""
    ## 1.5.6 — December 2026

    - **Fixed:** A file that takes a while to draw, such as `clear/bin/clear`, now shows the empty page with "Loading…" and a spinner until it appears. Before, the file before it stayed on screen for a second or two.

    ## 1.5.5 — December 2026

    - **The clear folder's files:** In a project's `clear` folder, the sidebar now lists every file, not only Markdown ones, and shows each as a page of its text: `VERSION`, the YAML and JSON settings and records, and the CLEAR command, `clear/bin/clear`, in Python's colours. Before, only the folder's Markdown files were listed.
    - **Loading:** A file that takes a moment to show, such as `clear/bin/clear`, now shows an empty page with "Loading…" and a spinner, not the file before it.
    - **Fixed:** Control-clicking a word on a page no longer offers Search with Google, which opened your browser.

    ## 1.5.4 — December 2026

    - **Faster hand checks in a row:** When you record several hand checks, or carry out other tasks, one after another, the Tasks list is now brought up to date once, after the last, and each task leaves the list as soon as it's done. Before, each one waited for the list to be brought up to date after the one before.
    - **CLEAR 0.8 tasks:** A renewal in the Tasks list has a **Renew…** button, in green, which renews with one record the hand checks a backward check clears. Recording a hand check in a project on CLEAR 0.8 also records when its sheet appeared and when you clicked, and **Record Pass**, like **Record Failure**, now waits for your note. The CLEAR Command window lists `renew` and CLEAR 0.8's subcommands.

    ## 1.5.3 — December 2026

    - **Every match shows in yellow:** Finding text in a list item with a nested list under it, such as a clause chosen in the Tasks or Evidence list, now shows it in yellow. Before, the find bar counted the match and the page scrolled to it, but some matches had no colour.
    - **The menus follow the window in front:** A window showing the open panel, or another sheet, now counts as the one in front as soon as you come back to it, so the menus act on it. Before, they went on acting on the window you came from until the panel was closed.
    - **The Guide has no shortcut:** Help ▸ CLEARView Guide opens the Guide, and ⌘?, which macOS keeps for itself, no longer stands beside it.
    - **Find in Project from a hidden sidebar:** With the sidebar hidden, ⇧⌘F now shows the sidebar with the cursor in its search field, so you can type at once. Before, the field had to be clicked first.
    - **A window after a crash or a force quit:** CLEARView now opens as usual the next time. Before, it opened with no window, or with only the Help windows that had been open.

    ## 1.5.2 — December 2026

    - **Open a worktree:** File ▸ Open Worktree lists the worktrees of the opened folder's git repository, its main checkout and each linked worktree made with `git worktree add`, such as those agents work in under `.claude/worktrees`, by folder and branch. Choose one to open it in a new window. The same list is a click away on the line at the foot of the sidebar, which names the window's branch, and the window's subtitle now starts with the branch, so two windows on two worktrees can be told apart. CLEARView reads the list again each time you come back to the window.
    - **A worktree shows its main checkout's Evidence and Tasks:** A worktree that isn't a CLEAR project, such as one made from a commit before the project adopted CLEAR, now lists its main checkout's Evidence and Tasks, for reading, under a line that says whose they are, with an Open button that opens the main checkout.
    - **A CLEAR project is titled with its folder's name:** A CLEAR project's window, and its sidebar's heading, now show its folder's name rather than its README's first heading, and a worktree of one shows its main checkout's folder's name, so every window of a project has one title and the branch in the subtitle tells them apart.

    ## 1.5.1 — December 2026

    - **CLEAR Command help:** With a CLEAR project open, Help ▸ CLEAR Command Help opens a page about the project's `clear/bin/clear`: what it is and how to run it, a table of its commands, each linked to its section, and for each what it does, what it changes, who runs it, its options and an example. Once you've allowed the project, it lists only what its command offers. The page follows the app's zoom and Dark Mode.
    - **Links within a document:** A link to a heading in the same document, such as `[Usage](#usage)`, now scrolls to it, with headings given the same ids as on GitHub, so a document's table of contents works.
    - **An Evidence row you select is easy to read:** The Evidence list now marks the selected spec, clause or test with a light tint of the accent colour, as the Tasks list marks its selected task, so PASS stays green and By hand grey. Before, the row turned the accent colour, and those labels barely showed on it.

    ## 1.5 — December 2026

    - **Asks a project's command what it can do:** Before it runs a project's `clear/bin/clear`, CLEARView now asks it what it can do, with `clear capabilities`, and runs only what it lists. When it lists no `todo`, the Tasks list says No todo, with no alert; when it lacks what a task runs, an alert says so, and nothing runs. A command from before CLEAR 0.5, which can't say what it can do, runs as before, with a note under the line.
    - **The auditor's observations:** Under CLEAR 0.5 the auditor checks some clauses on the built app and writes down what it did and saw. The Tasks list shows those it has still to observe under Observations, with nothing for you to do, and a hand check drawn from them shows an eye that opens the observation.
    - **A hand check's steps:** Passed… and Failed… now show what to do, under Steps: the auditor's observation, or the steps of the tests that wait for the check.
    - **Who checked a clause on the built app:** In the Evidence list, a clause checked on the built app says By hand, Observed or Waits for a person after its result. Click Observed to see the observation.
    - **Sign… says what it records:** Its sheet says that signing records your approval of the delta, and of the files it names, as they are now, and, for a delta changed since it was signed, who signed it and when.

    ## 1.4.2 — December 2026

    - **A search that runs too long stops:** With Regular Expression on, a project search whose expression keeps matching one line for 5 seconds, as some expressions can for ever, now stops and says Search took too long, in red where the summary goes. Before, such a search never finished, and kept a processor busy until CLEARView quit.
    - **Typing on stops a search at once:** A newer search now stops the one before it at once, even in the middle of matching a line. Before, a search caught in a long match ran on after you had typed more, and enough of them stopped CLEARView from loading anything else.

    ## 1.4.1 — December 2026

    - **Tasks in a folder with no git repository:** In a folder with no `.git`, such as a project downloaded from GitHub as a ZIP, the Tasks list now says No git repository, and CLEARView runs nothing there, as `clear/bin/clear` needs a git clone of the project. Before, it ran `clear/bin/clear`, which stopped with an error.
    - **A failed refresh shows its alert once:** When the Tasks list can't be brought up to date, an alert says why, once: the list then waits for a click on Refresh before it tries again. Before, closing the alert brought the list up to date again, so the same alert came back each time.

    ## 1.4 — December 2026

    - **Tasks, in a CLEAR project:** A new sidebar section, between Evidence and Search, lists what remains to be done, as the project's `clear/bin/clear todo` writes it, grouped by kind: Gate 1, Gate 2, Hand checks and To sign, waiting on you, then Reports, Findings and Backlog, waiting on an agent. Each task names what it's about, says why it's outstanding and shows the command that clears it, with a button to copy it that shows a checkmark once it has, and a click shows the clause or file it's about. A line at the top says whether the list is up to date, with a Refresh button.
    - **Check tasks off:** Approve… and Passed… in green, Failed… in red, Sign… and Run… under a task carry it out, after showing the exact command and where it runs. CLEARView runs the project's own `clear/bin/clear`, one command at a time, and only in a project you allow; then the list brings itself up to date.
    - **No longer sandboxed:** CLEARView now runs outside the App Sandbox, so that it can run a project's `clear/bin/clear`, which needs git and Python. It changes no file itself, and runs no program but that, in a project you allow. Its settings move out of the sandbox's folder with it, so the zoom and Dark Mode start from their defaults once, after the update.

    ## 1.3 — December 2026

    - **Why there are no reports:** When the Evidence list can't read a project's records, a line above its specs says why: No git repository, No clear-records branch, or Can't read clear-records, with the reason in its help tag. Before, every clause just showed No report.
    - **Test files update as they're saved:** A test file shown from the Evidence list updates when it's saved, as a Markdown file does, so a test edited in Xcode shows its new text where you were reading.
    - **Moving a test file's tab:** Move Tab to New Window on a test file that can no longer be read says so in the new window, as New Tab does, rather than showing another file.

    ## 1.2.2 — December 2026

    - **Move tabs, and a menu for each tab:** Drag a tab along the tab bar to put it in another place. Control-click a tab for Close Tab, Close Other Tabs and Move Tab to New Window, which opens the tab in a window of its own.
    - **Arrow keys in the sidebar:** Click a file or folder in the sidebar, then press Up and Down to show the one above or below, and Right and Left to open and close a folder. Up and Down step through the project search's results too. Before, the keys went to the page.
    - **Evidence, in a CLEAR project:** A new sidebar section, between Files and Search, lists each spec's clauses and the audit tests tagged with each, with each spec's Gate 2 state, each clause's result in its report, and a flag on each clause that no test checks. Click a test to show its file at the test, in Swift's colours, and Open in Xcode to open it there. CLEARView only shows the evidence: it never changes it.

    ## 1.2.1 — December 2026

    - **Edit in Markdown Studio from the sidebar:** Control-click a file and choose Edit in Markdown Studio to edit it there, or Control-click a folder and choose Edit All Files in Markdown Studio to open every file in it, but none in its subfolders. Both are offered while Markdown Studio is installed.

    ## 1.2 — December 2026

    - **Front matter:** a file that starts with front matter, as every CLEAR spec and delta does, shows its fields in a panel at the top, names beside values, the way Markdown Studio 2.1 shows them. Before, its lines ran together in one heading under a rule.
    - **Folder pages:** a file's summary passes over its front matter exactly as the file's page does.

    ## 1.1.2 — December 2026

    - **Show in Finder:** Control-click a file or folder in the sidebar and choose Show in Finder to see it in Finder, selected in the folder that holds it.

    ## 1.1 — December 2026

    - **Windows:** File ▸ New Window (⌘N) opens another window, which asks for a folder straight away, so you can read several projects side by side.
    - **Tabs:** each window can have several files open at once. A click in the sidebar shows a file in the current tab; ⌘-click or double-click opens it in a new tab. File ▸ New Tab (⌘T), Close Tab (⌘W), and Window ▸ Show Next Tab (⇧⌘]) and Show Previous Tab (⇧⌘[). The sidebar highlights the current tab's file. Each tab shows as much of its file's path as fits, in a tab bar that looks like macOS's own window tabs.
    - **Search the project:** the sidebar's new Search section finds text in every Markdown file in the folder, listing the files and lines that match as you type. Click a line to show it, highlighted. Edit ▸ Find ▸ Find in Project… (⇧⌘F). Files and Search sit in a pill at the top of the sidebar, as Xcode's navigator bar has its tools.
    - **Find in a tab:** ⌘F shows a find bar above the document. It highlights every match, and ⌘G and ⇧⌘G (or Return and ⇧Return) move between them.
    - Both searches offer Match Case, Regular Expression, and Contains, Starts With, Whole Word or Ends With.
    - **Zoom:** Zoom In and Zoom Out buttons in the toolbar, View ▸ Zoom In (⌘+), Zoom Out (⌘−) and Actual Size (⌘0), and pinch to zoom on the trackpad, from 70% to 300%. CLEARView remembers the zoom.
    - **Dark Mode:** a menu in the toolbar and View ▸ Dark Mode: On, Off or System Default.
    - **Help:** the CLEARView Guide (⌘?), with a Markdown syntax reference and the keyboard shortcuts, and this Version History.
    - **Large folders:** opening a very large folder, such as a whole disk, offers Cancel after 5 seconds.
    - **CLEAR's folders:** in a CLEAR project, each of CLEAR's folders has an icon of its own in the sidebar: the rules and roles, the docs and notes, the specs, each spec, its deltas and findings, and the policies.
    - **Folder pages:** click a folder to see what it holds: each file with the opening sentences of its first paragraph, and each folder inside with a line about it, every name a link. In a CLEAR project, the page of each of CLEAR's folders first says what it's for.
    - **What is CLEAR?:** Help ▸ What is CLEAR? explains the way of building software that CLEARView is made for, with links to the CLEAR site.

    ## 1.0 — December 2026

    The first release.

    - Open a folder or a single Markdown file, browse its Markdown files in a sidebar of collapsible folders, and read each one rendered beside it, the way Markdown Studio's rendered pane shows it.
    - Hidden folders, such as Kiro's `.kiro` and GitHub's `.github`, are listed with the rest. Only `.git` is left out.
    - The project's name in the title bar, from its README's first heading, its Xcode project, its package or its folder.
    - Links to other Markdown files in the project show them; web and mail links open in your browser or mail app.
    - The shown file updates by itself when it changes on disk, and stays scrolled where you were.
    - Edit in Markdown Studio: when it's installed, a toolbar button opens the shown file in Markdown Studio.
    """#
}
