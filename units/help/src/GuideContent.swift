// clear-implements: help#2.3
// clear-implements: help#2.5
// clear-implements: help#2.7
// clear-implements: help#2.9
// clear-implements: help#2.10
// clear-implements: help#2.11
import Foundation
import HelpContract

/// The content of the Help ▸ CLEARView Guide window, written in Markdown.
enum GuideContent {
    static let welcomeID = GuideSectionID.welcome
    static let syntaxID = GuideSectionID.syntax
    static let shortcutsID = GuideSectionID.shortcuts

    static func section(id: GuideSection.ID?) -> GuideSection? {
        chapters.lazy.flatMap(\.sections).first { $0.id == id }
    }

    static let chapters: [GuideChapter] = [
        GuideChapter(id: "app", title: "Using CLEARView", sections: [
            welcome, opening, sidebar, tabs, windows, search, find, view, linksImages, updates, editing, whatIsCLEAR,
            clear, shortcuts, tips,
        ]),
        GuideChapter(id: "markdown", title: "Markdown Syntax", sections: [
            syntax, headings, paragraphs, emphasis, lists, links, images, code, quotes, tables, rules, html, escaping,
        ]),
    ]

    // MARK: - Using CLEARView

    static let welcome = GuideSection(id: welcomeID, title: "Welcome", symbol: "hand.wave", markdown: #"""
    # Welcome to CLEARView

    CLEARView is a Mac app for reading all the Markdown files in a project in one window. Open a folder, and the sidebar lists every Markdown file in it, inside the folders that lead to it. Click a file to read it, rendered the way Markdown Studio's rendered pane shows it.

    It's made for CLEAR projects, with their specs, deltas and findings, and it's just as good for any folder of `.md` files.

    ## Getting started

    1. Choose **File ▸ Open…** (⌘O), and choose a folder or a single Markdown file.
    2. Click a file in the sidebar to read it. The first file is shown straight away.
    3. ⌘-click a file to open it in a new tab, and ⌘F to find text in it.

    CLEARView changes none of your files itself. To edit a file, open it in Markdown Studio with the button at the right of the toolbar, or from its shortcut menu in the sidebar.

    ## Where to go next

    - **The Sidebar** and **Tabs** explain how to move around a project.
    - **Searching the Project** and **Finding in a Tab** cover the two searches.
    - **What is CLEAR?** explains the way of building software that CLEARView is made for.
    - **Markdown Syntax** (in the sidebar) is a complete reference, with examples.

    > Tip: choose **Help ▸ CLEARView Guide** at any time to open this guide, and use the search field in its sidebar to find a topic.
    """#)

    static let opening = GuideSection(id: "opening", title: "Opening a Folder or File", symbol: "folder", markdown: #"""
    # Opening a Folder or File

    ## Ways to open

    - **File ▸ Open…** (⌘O) shows the open panel. Choose one folder, or one `.md` or `.markdown` file.
    - When CLEARView starts on its own, it shows the open panel straight away.
    - In Finder, Control-click a folder or a Markdown file and choose **Open With ▸ CLEARView**, or drop it on CLEARView's icon in the Dock. CLEARView doesn't make itself the default app for Markdown files.
    - **File ▸ New Window** (⌘N) opens another window, which shows the open panel at once. See **Windows**.

    Opening something in a window replaces what it showed before, and closes its tabs.

    Opening a very large folder, such as a whole disk, can take a while, as CLEARView looks for Markdown files in every folder inside it. After 5 seconds the window offers **Cancel**.

    ## What's listed

    The sidebar lists every Markdown file in the folder, at any depth, inside the folders that lead to it. In a project's `clear` folder, it lists every file, not only Markdown ones: `VERSION`, the YAML and JSON files, and the CLEAR command itself, `clear/bin/clear`.

    - Hidden files and folders, such as Kiro's `.kiro` and GitHub's `.github`, are listed like any others, except hidden files in the `clear` folder, such as Finder's `.DS_Store`.
    - A file that isn't Markdown shows as a page with its name, its path and its text, coloured for YAML, JSON, Swift, Python and shell scripts.
    - A file that takes a moment to show, such as the long `clear/bin/clear`, shows an empty page with "Loading…" and a spinner until it's ready.
    - The `.git` folder, folders without listed files, packages (such as `.xcodeproj` and `.app`) and symbolic links are left out.
    - In each folder, its files come first, then its folders, each in Finder's name order.

    ## The title bar

    The window is named after the project: the first `#` heading in its README, or else its Xcode workspace or project, its `Package.swift` or `package.json` name, or the folder's own name. Below the name is the path of the file in the current tab.

    ## A single file

    Open one Markdown file to read it on its own: the sidebar lists just that file, and the title bar shows its name. Links to other files and images next to it work as they do in a folder.

    ## When something can't be opened

    If CLEARView can't open what you chose, the window says why, such as "It no longer exists", with an **Open…** button to choose something else.
    """#)

    static let sidebar = GuideSection(id: "sidebar", title: "The Sidebar", symbol: "sidebar.left", markdown: #"""
    # The Sidebar

    The sidebar has two sections, or four in a CLEAR project. Choose between them with the symbols in the pill at its top, as in Xcode's navigator bar. The chosen one is in the accent colour, on a grey circle.

    - **Files** (the folder symbol) lists the project's Markdown files. Each window starts here.
    - **Evidence** (the checkmark in a diamond), only in a CLEAR project, lists each spec's clauses and the audit tests that check them. See **CLEAR Projects**.
    - **Tasks** (the checklist), only in a CLEAR project, lists what remains to be done in it. See **CLEAR Projects**.
    - **Search** (the magnifying glass) searches the text of every file. See **Searching the Project**.

    ## Moving around the files

    - Open and close a folder with its disclosure triangle. Folders inside it stay as you left them.
    - After a click in the sidebar, press **Up** and **Down** to show the file or folder above or below, **Right** to open a folder and **Left** to close it. On a file, **Left** goes up to the folder that holds it.
    - **Click** a file to show it in the current tab, or a folder to show its page there.
    - **⌘-click** a file or folder, **double-click** it, or Control-click it and choose **Open in New Tab**, to show it in a new tab. See **Tabs**.
    - Control-click a file or folder and choose **Show in Finder** to see it in Finder, selected in the folder that holds it.
    - Control-click a file and choose **Edit in Markdown Studio**, or a folder and choose **Edit All Files in Markdown Studio**, to edit it, or the files in it, in Markdown Studio. See **Editing in Markdown Studio**.

    The file or folder in the current tab is highlighted. When you switch tabs, the highlight moves to that tab's file or folder, and the folders that hold it open so you can see it. The other folders stay as they are.

    ## Folder pages

    Click a folder to see what it holds. Its page lists the folder's files, each with the opening sentences of its first paragraph, then the folders inside it, each with a line from its README, or else a count of what it holds. Click a name on the page to show that file or folder.

    In a CLEAR project, the page of each of CLEAR's own folders first says what the folder is for. On a page, a spec's line is the start of its requirements, and one of CLEAR's folders with no README has the first sentence of what it's for. See **CLEAR Projects**.

    ## CLEAR projects

    When the folder is a CLEAR project, one with a `clear/rules.md` file, CLEAR's own folders have icons that show what they're for:

    - `clear`, the rules: a seal with a check mark. Its `roles`: two people.
    - `docs`: a book. Any folder whose name ends in "notes": a note.
    - `specs`: stacked layers. Each spec in it: a clipboard. `specs/policies`: a shield.
    - Each `deltas` folder: a triangle, the Greek letter delta. Each `findings` folder: a magnifying glass.

    Every other folder has the plain folder icon.

    ## Showing and hiding the sidebar

    Click the sidebar button in the toolbar, above the sidebar, or drag the divider all the way to the left. Drag the divider to make the sidebar wider or narrower.
    """#)

    static let tabs = GuideSection(id: "tabs", title: "Tabs", symbol: "rectangle.topthird.inset.filled", markdown: #"""
    # Tabs

    Each window can have several files open at once, each in a tab of its own. The tab bar sits above the document, and looks like macOS's own window tabs.

    Each tab shows the path of its file, or of its folder for a folder's page, as much of it as fits, so tabs on files of the same name in different folders can be told apart. Hold the pointer over a tab to see the whole path.

    ## Opening tabs

    - **File ▸ New Tab** (⌘T) adds a tab showing the same file or folder page as the current tab, just after it. Then click another file in the sidebar to show it there.
    - **⌘-click** or **double-click** a file or folder in the sidebar, or Control-click it and choose **Open in New Tab**, to open it in a new tab.
    - The **+** button at the end of the tab bar does what New Tab does.

    A click in the sidebar, or on a link to another file or a folder, always shows it in the current tab.

    ## Moving between tabs

    - Click a tab.
    - **Window ▸ Show Next Tab** (⇧⌘]) and **Show Previous Tab** (⇧⌘[) go around the tabs in order.

    Each tab keeps its place: switching away and back shows its file where you left it. Making a tab current reads its file again, or makes its folder's page again, so a change made while the tab was in the background shows.

    ## Putting tabs in order

    Drag a tab along the tab bar to put it in another place: the other tabs move aside to make room for it. Dragging a tab doesn't make it the current tab. A tab stays in its window's tab bar; to give it a window of its own, use **Move Tab to New Window**.

    ## Closing tabs

    Hold the pointer over a tab and click the close button at its start, or choose **File ▸ Close Tab** (⌘W). A window always keeps one tab: with one tab left, ⌘W closes the window.

    ## A tab's shortcut menu

    Control-click a tab for:

    - **Close Tab**, which closes it.
    - **Close Other Tabs**, which closes every other tab in the window.
    - **Move Tab to New Window**, which opens the tab's file or folder page in a new window, on the same folder or file, and closes the tab here. The new window shows it from the top, with its find bar hidden.

    While a window has one tab, the three are dimmed.

    ## Each tab's find bar

    Each tab has its own find bar, with its own search. See **Finding in a Tab**.
    """#)

    static let windows = GuideSection(id: "windows", title: "Windows", symbol: "macwindow.on.rectangle", markdown: #"""
    # Windows

    Open as many windows as you like, each showing its own folder or file, with its own tabs, sidebar and searches.

    - **File ▸ New Window** (⌘N) opens a new window and shows the open panel. Cancel it to leave the window empty, with an **Open…** button.
    - **File ▸ Open…** (⌘O) while only this guide or Version History is open opens a new window with the open panel.
    - Folders and files from Finder open in the front window if it's empty, or else in a new window.
    - **File ▸ Open Worktree** lists the worktrees of the opened folder's git repository: its main checkout, then each linked worktree made with `git worktree add`, by its folder's name and the branch it has checked out, the one this window shows ticked. Choose one to open its folder in a new window. The line at the foot of the sidebar names this window's branch, and a click on it lists the same worktrees. The window's subtitle starts with the branch too, so two windows on two worktrees can be told apart.
    - A worktree that isn't a CLEAR project, such as one made from a commit before the project adopted CLEAR, lists its main checkout's Evidence and Tasks, for reading: a line at the top of each says whose they are, with an **Open** button that opens the main checkout in a window of its own, where you can show its files and check its tasks off.
    - Control-click a tab and choose **Move Tab to New Window** to give the tab a window of its own. See **Tabs**.
    - **File ▸ Close Window** (⇧⌘W) closes the front window. When the last window closes, CLEARView quits.
    - The **Window** menu lists the open windows, as in any Mac app.

    Menu commands, such as **File ▸ Open…** and **Edit ▸ Find**, act on the front window.
    """#)

    static let search = GuideSection(id: "search", title: "Searching the Project", symbol: "doc.text.magnifyingglass", markdown: #"""
    # Searching the Project

    The sidebar's **Search** section finds text in every Markdown file of the project at once.

    ## Searching

    1. Click the magnifying glass at the top of the sidebar, or choose **Edit ▸ Find ▸ Find in Project…** (⇧⌘F).
    2. Type in the search field. The results appear as you type.

    The results list each file that holds a match, with its folder and its number of matches, and under it each line that holds one, with its line number. Matches are highlighted. The line above the results counts them, such as "12 matches in 3 files".

    ## Showing a result

    Click a line to show its file in the current tab, with the tab's find bar holding the same search, every match highlighted and that match made current. Click a file's row to show the file at its first match. The sidebar stays on the search, so you can go through the results one by one. After a click in the results, press **Up** and **Down** to show the result above or below.

    ## Options

    Click the magnifying glass at the start of the field for:

    | Option | What it does |
    | --- | --- |
    | Match Case | Matches only the same letter case. Off, "cat" also finds "Cat" and "CAT". |
    | Regular Expression | Reads the text as a regular expression (ICU syntax, as in Xcode), such as `clause \d+\.\d+`. |
    | Contains | Finds the text anywhere. |
    | Starts With | Only where no letter, number or `_` comes just before it. |
    | Whole Word | Only where none comes just before or just after it. |
    | Ends With | Only where none comes just after it. |

    The magnifying glass is filled while Regular Expression is on. An invalid expression shows "Invalid regular expression" in red, and one that keeps matching a single line for 5 seconds stops the search and shows "Search took too long" in red.

    ## What's searched

    - The Markdown as written, line by line: so `**bold**` is searched with its asterisks, and a link's address is searched as well as its text.
    - The files the sidebar lists. Files added to the folder since it was opened aren't searched: open the folder again to include them.
    - Each search reads the files afresh, so the results are as the files are now.

    When you open another folder in the window, the search runs again in it.
    """#)

    static let find = GuideSection(id: "find", title: "Finding in a Tab", symbol: "magnifyingglass", markdown: #"""
    # Finding in a Tab

    Each tab has a find bar for searching the file or folder page it shows.

    ## Finding

    1. Choose **Edit ▸ Find ▸ Find…** (⌘F), or click **Find** in the toolbar. The find bar appears above the document.
    2. Type what to find. Every match is highlighted in pale yellow, and the current one in strong yellow. The end of the field shows where you are, such as "2 of 5".
    3. Press **Return** or ⌘G for the next match, and **⇧Return** or ⇧⌘G for the previous one, or use the arrow buttons. The page scrolls to show the match.
    4. Click **Done**, press **Escape**, or press ⌘F again to hide the bar. It keeps its search for next time.

    ## Options

    Click the magnifying glass at the start of the field for **Match Case**, **Regular Expression**, **Wrap Around**, and **Contains**, **Starts With**, **Whole Word** or **Ends With**, as in **Searching the Project**. With Wrap Around on (as it starts), Find Next goes on from the last match to the first.

    Regular expressions here use JavaScript's syntax, with `^` and `$` matching at the start and end of each line and paragraph.

    ## What's searched

    The find bar searches the text as it's shown: "bold text" finds **bold** text, whatever its formatting. Each paragraph, heading, list item and table cell is a line of its own, and so is each name and value in front matter, so a search doesn't run from one into the next. A link's address isn't searched, only its text.

    ## As the file changes

    When the file changes on disk, or you show another file in the tab, the find bar keeps its search, and the highlights follow the new text.
    """#)

    static let view = GuideSection(id: "view", title: "Zoom & Dark Mode", symbol: "plus.magnifyingglass", markdown: #"""
    # Zoom & Dark Mode

    ## Zoom

    Make every page larger or smaller, from 70% to 300%:

    - The **Zoom Out** and **Zoom In** buttons in the toolbar. Hover over one to see the current zoom.
    - **View ▸ Zoom In** (⌘+ or ⌘=), **Zoom Out** (⌘−) and **Actual Size** (⌘0).
    - **Pinch** on the trackpad, in any window. The zoom settles on a whole percentage, and snaps to 100% when you're close.

    The zoom is one setting for the whole app, including this guide, and CLEARView remembers it.

    ## Dark Mode

    Choose from the **Dark Mode** menu in the toolbar, or **View ▸ Dark Mode**:

    | Choice | What it does |
    | --- | --- |
    | On | Always dark. |
    | System Default | Follows **System Settings ▸ Appearance**. |
    | Off | Always light. |

    The choice applies to every window at once, and CLEARView remembers it.
    """#)

    static let linksImages = GuideSection(id: "links-images", title: "Links & Images", symbol: "link", markdown: #"""
    # Links & Images

    ## Links

    - A link to another Markdown file in the project, such as `[Rules](../clear/rules.md)`, shows that file in the current tab and highlights it in the sidebar.
    - A web link opens in your browser, and a mail link in your mail app.
    - A link to a heading in the same document, such as `[Usage](#usage)`, scrolls to it. Each heading gets the same id as on GitHub: its text in lower case, with spaces made `-` and punctuation left out, so `## What's new?` is `#whats-new`. A repeated heading gets `-1`, `-2` and so on.
    - Other links do nothing, including links to a part of another page and links to files that the sidebar doesn't list.

    A relative address starts at the folder of the document it's in. One starting with `/` starts at the opened folder, as on GitHub.

    ## Images

    - Images in the project folder show, with relative addresses resolved like links. A path can't reach above the opened folder.
    - Images from `https` web addresses show when you're online. Plain `http` addresses don't load.
    - Images written inline as `data:` addresses show too.

    ## Safe by design

    Scripts in documents never run, a page can't navigate away or open windows, and it can load only the files inside the opened folder.
    """#)

    static let updates = GuideSection(id: "updates", title: "Live Updates", symbol: "arrow.clockwise", markdown: #"""
    # Live Updates

    CLEARView always shows the latest version of the file in the current tab. When the file changes on disk, saved from Markdown Studio or any other app, the new version shows within a second or two, scrolled where you were.

    - Making another tab current reads its file again, or makes its folder's page again, so a change made while it was in the background shows.
    - Files added to or removed from the folder show in the sidebar when you open the folder again.
    - The project search reads the files each time it runs. Its results don't change by themselves: change the search to run it again.
    """#)

    static let editing = GuideSection(id: "editing", title: "Editing in Markdown Studio", symbol: "square.and.pencil", markdown: #"""
    # Editing in Markdown Studio

    CLEARView changes no file itself: in a CLEAR project you allow, only the project's own `clear/bin/clear` writes, for a task you check off (see **Checking tasks off**). When Markdown Studio is installed, the **Edit in Markdown Studio** button at the right of the toolbar opens the file in the current tab in it, ready to edit.

    Each time you save in Markdown Studio, the new version shows in CLEARView (see **Live Updates**).

    You can also start from the sidebar, without showing the file first:

    - Control-click a file and choose **Edit in Markdown Studio** to open it in Markdown Studio.
    - Control-click a folder and choose **Edit All Files in Markdown Studio** to open every file in it, in the sidebar's order. Files in its subfolders aren't opened. A folder whose files are all in its subfolders doesn't offer it.

    Markdown Studio puts each file it opens in a new tab or a new window, as its **File ▸ Open Documents In** setting says.

    The button is dimmed while no file is shown. The button and both menu items are hidden while Markdown Studio isn't installed, and in a CLEAR project for the files in a unit's `tests/audit` folder, which are the auditor's evidence. If Markdown Studio can't open a file, CLEARView says why.
    """#)

    static let whatIsCLEAR = GuideSection(id: GuideSectionID.whatIsCLEAR, title: "What is CLEAR?", symbol: "questionmark.circle", markdown: #"""
    # What is CLEAR?

    CLEAR is a way of building software that AI agents write and maintain. When agents write the code, nobody reads every line, so the question changes from "is this code well made?" to "who decided what it must do, and who checked that it does?" CLEAR answers with a record kept beside the code: people approve what the code must do, an independent auditor checks that it does, and every decision stays in the project long after the chat that made it is gone.

    ## Five principles

    CLEAR is named after its five principles:

    - **Clause-anchored contracts.** Each feature has a spec of numbered clauses, such as `[2.4]`, written once in a form that people can approve and tools can check. A clause's ID is never renumbered or reused: a removed clause leaves a one-line tombstone.
    - **Ledgered change.** A clause changes only through a delta: one file per change, saying why it was made and which clauses it adds, supersedes or retires. The deltas are the spec's history.
    - **Explicit, local units.** Each feature's contract, code and tests live in one folder, so a change loads that folder, not the whole codebase.
    - **Audited independently.** An auditor writes the tests from the clauses alone, without seeing the code, so the tests can't share its mistakes. A backward check then flags anything a change does that no clause asks for.
    - **Regenerable, not repaired.** The code is disposable, like a compiler's output: any unit can be rebuilt from its clauses, contract and tests, which are what you keep.

    ## How a change flows

    1. A drafter writes the change as a delta, and a person approves what it asks for.
    2. An auditor writes tests from the clauses, and a person checks that they would catch a broken clause.
    3. A builder writes the code until the tests pass.
    4. The auditor checks that the change does only what its clauses say, and a person reviews the result.

    CI runs the tests, signs the report and records each approval, so no agent certifies its own work.

    ## Reading a CLEAR project

    CLEARView is made for reading CLEAR projects, whose specs, deltas and findings are Markdown files. **CLEAR Projects** says what each of CLEAR's folders is for, and clicking one in the sidebar shows its page.

    ## Learn more

    The CLEAR site tells the whole story. These links open in your web browser:

    - [From SOLID to CLEAR](https://naimchoudhry.github.io/CLEAR-Principles/): an overview of the problems CLEAR solves, its five principles and how a change flows.
    - [CLEAR Code Principles](https://naimchoudhry.github.io/CLEAR-Principles/CLEAR-Code-Principles.html): the full reference, with every rule.
    """#)

    static let clear = GuideSection(id: "clear", title: "CLEAR Projects", symbol: "checkmark.seal", markdown: #"""
    # CLEAR Projects

    CLEARView is made for reading projects built under CLEAR, where each feature has a spec of numbered clauses. New to CLEAR? See **What is CLEAR?**

    ## What each folder is for

    Click one of CLEAR's folders to see its page. It starts by saying what the folder is for, then lists what it holds:

    - `clear` explains the process: its rules, its roles and the process's own deltas.
    - `specs` lists each spec with the start of its requirements, and a spec's page lists its `requirements.md`, `deltas` and `findings`.
    - A `deltas` folder's page lists each change with the start of its reasons.

    ## Reading a spec

    - Each spec's folder lists its files first, then its folders, so `requirements.md` sits right above `deltas` and `findings`.
    - Hidden folders are listed, so specs kept in a `.kiro` folder show too.
    - The front matter at the top of each spec and delta, its lines of `name: value`, shows as a panel of its fields, names beside values.
    - Links between specs, such as a delta's link to its spec, show the linked file in the current tab.
    - Open a spec's requirements in one tab and its deltas in others, and switch with ⇧⌘] and ⇧⌘[.

    ## Finding clauses

    - Search the project for a clause's id, such as `viewer-window#5.8`, to find every Markdown file that cites it: specs, deltas and findings. The tags in the code and tests aren't searched, as only Markdown files are.
    - Turn on **Regular Expression** to search for patterns, such as `SUPERSEDED by` or `\[\d+\.\d+\] WHEN`.
    - Click a result to open the file at that match, then use ⌘G to step through the file's other matches.

    ## Checking the evidence

    Before a Gate 2 approval, choose **Evidence** in the sidebar, the checkmark in a diamond, to see what checks each spec. It lists each spec, then its clauses, then each clause's audit tests: the tests in its units' `tests/audit` folders that are tagged with it. Open a row with its disclosure triangle.

    - Beside each spec is its Gate 2 state: **Gate 2 current** with a green checkmark, **Gate 2 lapsed** with an orange exclamation mark when its evidence has changed since it was approved, or **No Gate 2 approval**. Hold the pointer over it to see whose approval it is, for which ticket and on what day. A Tier 3 spec shows none.
    - Each clause shows its ID, the start of its text, and its result in the spec's report on the `clear-records` branch: **PASS** in green, **FAIL** in red, **NOT RUN** in orange, **BACKLOG** or any other result in grey, or **No report** in grey when the report doesn't list it. Hold the pointer over the result to see its notes. A clause that no test is tagged with shows an orange triangle and **No tests**.
    - A clause checked on the built app also says, after its result, who checked it: **By hand** with a pointing hand when a person checked it, or **Observed** with an eye when the auditor observed it; or whom it waits for, such as **Waits for a person**, with an hourglass. Hold the pointer over it to see more. Click **Observed** to see the auditor's observation: its file, at the clause's heading, with the find bar holding it. ⌘-click shows it in a new tab.
    - Each test shows its name, its first comment line and, when it's disabled, what it needs to run, such as **Needs app**.
    - When the reports and approvals can't be read, a line above the specs says why: **No git repository** or **No clear-records branch** in grey, as a project may have no records yet, or **Can't read clear-records** in orange. Hold the pointer over it to see the reason.

    Click a test to show its file at the test: the find bar finds its `func` line. Click a clause to show its spec's `requirements.md` at that clause, or a spec to show its `requirements.md`. ⌘-click or double-click a row to show it in a new tab. After a click in the list, the arrow keys move through it as through the files.

    A test file's page shows its path, links to the oracle and fixture files it uses, and its whole text in Swift's colours. Click a link to show that file. The page updates as its file is saved, as a Markdown file's does. **Open in Xcode**, at the right of the toolbar in Edit in Markdown Studio's place, opens the shown file in Xcode. It's dimmed while Xcode isn't installed.

    Evidence is the auditor's, so CLEARView only shows it: nothing here changes a test, and the list's rows have no shortcut menu. The list is read again each time you choose Evidence and each time its window comes to the front, so a test added in another app shows when you come back.

    ## What remains to be done

    Choose **Tasks** in the sidebar, the checklist, to see what remains to be done in the project, and to check tasks off. The list is the one the project's `clear/bin/clear todo` last wrote to `clear/todo.json`.

    - The tasks are grouped by kind. What waits on you comes first: **Gate 1** and **Gate 2**, the approvals that are missing or have lapsed; **Hand checks** to record; and **To sign**, the process deltas to sign. Then what waits on an agent: **Reports** to write; **Observations**, the clauses the auditor has still to observe on the built app, each with an eye; **Findings** to answer; and **Backlog**, the clauses with no evidence. Each title shows how many tasks it holds, and a kind with none isn't shown.
    - Each task names what it's about, such as `CV-12 (evidence), as spec` under Gate 1 or `markdown-view#4.3` under Hand checks, then why it's outstanding, and the command that clears it. To run the command in Terminal instead, click the copy button beside it, which turns into a green checkmark for a moment once the command is copied, or Control-click the task and choose **Copy Command**. Hold the pointer over a command cut short to see all of it.
    - A line at the top says whether the list is **Up to date**, or **Out of date** in orange when files or branches have changed since it was written, or that there's **No list yet**. Click the Refresh button at its end to bring the list up to date: it shows **Updating…** while `clear/bin/clear todo` runs. In a folder with no `.git`, such as a project downloaded from GitHub as a ZIP, the line says **No git repository** instead, with no Refresh button, as `clear/bin/clear` needs a git clone of the project.
    - Before each run, CLEARView asks the project's `clear/bin/clear` what it can do, with `clear capabilities`, and runs only what it lists. When it has no `todo`, the line says **No todo**, and the list stays as it was. A command from before CLEAR 0.5, which doesn't say what it can do, runs as before, with a note under the line.

    Click a task to show what it's about: a clause at its place in its spec, a delta or another file, or a spec in the Evidence list. The task you clicked is marked with a light tint. ⌘-click or double-click a task to show it in a new tab. After a click in the list, **Up** and **Down** select the task above or below, and **Return** shows it.

    ## Checking tasks off

    Under each task are buttons for what CLEARView can do about it: **Approve…** for a Gate 1 or Gate 2 approval, **Passed…** for a hand check and **Renew…** for hand checks that a backward check clears, in green, **Failed…** for a hand check, in red, **Sign…** for a process delta, and **Run…** for a report. The … says that each asks before it does anything. The task's shortcut menu has them too. Findings, observations and backlog tasks have none, as an observation is the auditor's to make, and neither has any task in a project whose `clear/bin/clear todo` doesn't list what can be done about it. A hand check drawn from the auditor's observations has an eye after its buttons, which shows the observation, as **Show Observation** in its shortcut menu does.

    Each button first shows the exact command it will run, and where, so you still look before you approve. For a hand check, type what you did and saw in the note field: it goes after the command, and **Record Pass** and **Record Failure** wait for it. A project on CLEAR 0.8 also records when the sheet appeared and when you clicked, in UTC, which the sheet says. A hand check's sheet also shows the steps to take, under **Steps**: the auditor's observation, for a check drawn from it, or the steps of the tests that wait for the check. **Renew…** renews, with one record, the hand checks that the auditor's finding named in the command clears, instead of making each again. **Sign…** says that signing records your approval of the delta, and of the files it names, as they are now, and, for a delta changed since it was signed, who signed it and when. Click the button at the bottom right to run the command, or **Cancel** to leave the task as it was.

    While the command runs, the task shows **Running…** with a **Stop** button, and a task waiting its turn shows **Waiting…**, as CLEARView runs one command at a time. When it ends, the list is brought up to date, and a task that's done goes. If the command fails, an alert shows the end of its output; if the project's command lacks what the task runs, such as `approve`, the alert says so, and nothing runs. Closing the window, or opening another folder in it, stops the command and drops those waiting.

    ## Letting CLEARView run the project's clear

    `clear/bin/clear` is a script in the project, so CLEARView runs it only in a project you allow. The first time you click Refresh or check a task off in a project, it asks: click **Allow** to let it run there from then on, or **Cancel** to run nothing. Allow only a project you trust. To take it back, Control-click the line at the top of the list and choose **Don't Run This Project's clear**, which also stops a command that runs there and drops those waiting.

    In an allowed project, choosing Tasks or coming back to the window brings a list that's out of date up to date by itself. If that fails, an alert says why, once: the list then waits for a click on Refresh before it tries again. In any project, the list is read again each time you choose Tasks, each time its window comes to the front, and each time `clear/todo.json` is written. CLEARView runs nothing else, and nothing is recorded without your click: the approvals, hand checks and signatures are yours.

    ## The CLEAR command

    While the window in front has a CLEAR project open, choose **Help ▸ CLEAR Command Help** to read about the project's `clear/bin/clear`: what it is and how to run it, then a table of its commands, grouped by what they're for, each with a one-line summary and what it changes. Click a command to go to its section, with how to run it, what it does, who runs it, how long it may take, its options and an example; **Back to top** returns to the table.

    The window shows the project in the window in front, and follows it as you switch windows. Until you allow the project, the page lists every command of CLEAR 0.8; once you allow it, CLEARView asks its command what it offers, with `clear capabilities`, and lists only those, with any of its own after them and those it lacks at the end. The page follows the app's zoom and Dark Mode. The item isn't in the Help menu while the window in front has no CLEAR project open.

    ## Keeping up with changes

    The file in the current tab updates as it's saved, so you can read a spec while it's being written.
    """#)

    static let shortcuts = GuideSection(id: shortcutsID, title: "Keyboard Shortcuts", symbol: "keyboard", markdown: #"""
    # Keyboard Shortcuts

    ## Windows and tabs

    | Action | Shortcut |
    | --- | --- |
    | New window | ⌘N |
    | New tab | ⌘T |
    | Open a folder or a Markdown file | ⌘O |
    | Close the tab | ⌘W |
    | Close the window | ⇧⌘W (⌘W with one tab) |
    | Show the next tab | ⇧⌘] |
    | Show the previous tab | ⇧⌘[ |
    | Open a file in a new tab | ⌘-click or double-click it |

    ## The sidebar

    | Action | Shortcut |
    | --- | --- |
    | Show the file or folder above or below | ↑ or ↓, after a click in the sidebar |
    | Open or close a folder | → or ← |
    | Show the search result above or below | ↑ or ↓, after a click in the results |
    | Show the evidence row above or below | ↑ or ↓, after a click in the Evidence list |
    | Open or close a spec or clause | → or ← |
    | Select the task above or below | ↑ or ↓, after a click in the Tasks list |
    | Show the selected task | Return, in the Tasks list |

    ## Finding

    | Action | Shortcut |
    | --- | --- |
    | Show or hide the find bar | ⌘F |
    | Find the next match | ⌘G, or Return in the find bar |
    | Find the previous match | ⇧⌘G, or ⇧Return in the find bar |
    | Hide the find bar | Escape |
    | Search the project | ⇧⌘F |

    ## View

    | Action | Shortcut |
    | --- | --- |
    | Zoom in | ⌘+ (or ⌘=) |
    | Zoom out | ⌘− |
    | Actual size | ⌘0 |
    | Zoom smoothly | Pinch on the trackpad |
    """#)

    static let tips = GuideSection(id: "tips", title: "Tips & Limitations", symbol: "lightbulb", markdown: #"""
    # Tips & Limitations

    ## Tips

    - Keep a file you're reading in one tab, and follow links or search results in another: ⌘T, then click.
    - Open two projects side by side in two windows (⌘N), each with its own tabs.
    - The project search and the find bar keep their searches, so you can step through matches file by file.

    ## Limitations

    - **New files** added to the folder appear in the sidebar, and in the project search, only when you open the folder again.
    - **The two searches count differently.** The project search reads the Markdown as written, and the find bar the text as shown, so their counts can differ: a match in a link's address, for example, is in the first but not the second. So is `kind: add` in a delta's front matter, whose name and value the page shows apart.
    - **Regular expressions** use ICU's syntax in the project search and JavaScript's in the find bar. Most patterns work in both.
    - **Links to a part of a page**, such as `#setup`, do nothing.
    - **Images over plain `http`** don't load. Use `https`.
    - **Hidden text**, such as the inside of a closed `<details>` block, is found by the find bar but stays hidden until you open it.
    """#)

    // MARK: - Markdown Syntax

    static let syntax = GuideSection(id: syntaxID, title: "Syntax Overview", symbol: "list.bullet.rectangle", markdown: #"""
    # Markdown Syntax Overview

    Markdown is a simple way to format plain text with punctuation characters. It was designed to be readable as-is, so a Markdown file looks good even before it's rendered. CLEARView shows **CommonMark** plus the popular **GitHub-Flavored Markdown** extensions: tables, strikethrough, checklists and automatic links, as Markdown Studio does.

    ## Cheat sheet

    | You write | You get |
    | --- | --- |
    | `# Title` | Title 1 heading |
    | `## Section` | Title 2 heading |
    | `**bold**` | **bold** |
    | `*italic*` | *italic* |
    | `~~strike~~` | ~~strike~~ |
    | `` `code` `` | `code` |
    | `[link](https://apple.com)` | [link](https://apple.com) |
    | `![alt text](image.png)` | an image |
    | `- item` | bulleted list item |
    | `1. item` | numbered list item |
    | `- [ ] task` | checklist item |
    | `> quote` | block quote |
    | `---` | horizontal rule |

    ## Blocks

    A Markdown document is made of **blocks**: paragraphs, headings, lists, quotes, code blocks, tables and rules. Separate blocks with a **blank line**:

    ~~~markdown
    # A heading

    A paragraph of text.

    - A list
    - with two items
    ~~~

    ## Front matter

    A document may start with **front matter**: lines of `name: value` between two `---` lines, which many tools use to keep details about a file. Every CLEAR spec and delta starts with it.

    ~~~markdown
    ---
    title: Release notes
    tags: [draft, notes]
    ---

    # Release notes
    ~~~

    CLEARView shows its fields in a panel at the top of the page, names beside values, as Markdown Studio does. Front matter isn't Markdown: nothing in it is formatted.

    Choose a topic in the sidebar for the full details on each element.
    """#)

    static let headings = GuideSection(id: "headings", title: "Headings", symbol: "textformat.size", markdown: #"""
    # Headings

    Start a line with one to six `#` characters, then a space. The number of `#` characters sets the level.

    ~~~markdown
    # Title 1
    ## Title 2
    ### Title 3
    #### Title 4
    ##### Title 5
    ###### Title 6
    ~~~

    ## Result

    ### Title 3

    #### Title 4

    ##### Title 5

    ###### Title 6

    ## Alternative style

    You can also underline a line with `=` characters for Title 1, or `-` characters for Title 2:

    ~~~markdown
    Title 1
    =======

    Title 2
    -------
    ~~~

    ## Notes

    - The space after `#` is required: `#hashtag` is ordinary text.
    - Optional closing `#` characters are ignored: `## Title ##`.
    - Headings can contain inline formatting: `## The *new* version`.
    """#)

    static let paragraphs = GuideSection(id: "paragraphs", title: "Paragraphs & Line Breaks", symbol: "paragraphsign", markdown: #"""
    # Paragraphs & Line Breaks

    ## Paragraphs

    A paragraph is one or more lines of text. Separate paragraphs with a **blank line**.

    ~~~markdown
    This is the first paragraph.

    This is the second paragraph.
    ~~~

    ## Line wrapping

    A single line break inside a paragraph is treated as a space, so you can wrap long lines in the source without affecting the result:

    ~~~markdown
    These two lines
    become one line when rendered.
    ~~~

    These two lines
    become one line when rendered.

    ## Hard line breaks

    To force a line break inside a paragraph, end the line with a **backslash** `\` or with **two or more spaces**:

    ~~~markdown
    Roses are red,\
    Violets are blue.
    ~~~

    Roses are red,\
    Violets are blue.

    """#)

    static let emphasis = GuideSection(id: "emphasis", title: "Bold, Italic & Strikethrough", symbol: "bold.italic.underline", markdown: #"""
    # Bold, Italic & Strikethrough

    | Style | Markdown | Alternative | Result |
    | --- | --- | --- | --- |
    | Bold | `**text**` | `__text__` | **text** |
    | Italic | `*text*` | `_text_` | *text* |
    | Bold italic | `***text***` | `___text___` | ***text*** |
    | Strikethrough | `~~text~~` | | ~~text~~ |

    ## Combining styles

    Styles can be nested:

    ~~~markdown
    **Bold with *italic* inside** and ~~struck **bold**~~.
    ~~~

    **Bold with *italic* inside** and ~~struck **bold**~~.

    ## Notes

    - There must be no space just inside the markers: `** text **` is not bold.
    - Underscores inside words are left alone, so `snake_case_name` stays as it is. Use `*` to emphasize part of a word: `un*frigging*believable`.
    - A lone `*` surrounded by spaces, as in `2 * 3`, is just an asterisk.
    """#)

    static let lists = GuideSection(id: "lists", title: "Lists & Checklists", symbol: "list.bullet", markdown: #"""
    # Lists & Checklists

    ## Bulleted lists

    Start each item with `-`, `*` or `+` followed by a space:

    ~~~markdown
    - Apples
    - Oranges
    - Pears
    ~~~

    - Apples
    - Oranges
    - Pears

    ## Bullet styles

    CLEARView shows each bullet character with its own style, as Markdown Studio does:

    ~~~markdown
    - Disc

    * Circle

    + Square
    ~~~

    - Disc

    * Circle

    + Square

    Changing the bullet character starts a new list. Other Markdown apps usually show all three as ordinary bullets.

    ## Numbered lists

    Start each item with a number followed by `.` or `)`. The list starts from the first number you use, and later numbers don't matter:

    ~~~markdown
    1. Preheat the oven
    2. Mix the ingredients
    3. Bake for 20 minutes
    ~~~

    1. Preheat the oven
    2. Mix the ingredients
    3. Bake for 20 minutes

    ## Nested lists

    Indent an item so it lines up with the text of the item above it (two spaces after `-`, three after `1.`):

    ~~~markdown
    1. Fruit
       - Apples
       - Pears
    2. Vegetables
       - Carrots
    ~~~

    1. Fruit
       - Apples
       - Pears
    2. Vegetables
       - Carrots


    ## Checklists

    Add `[ ]` (unchecked) or `[x]` (checked) after the bullet:

    ~~~markdown
    - [x] Write the draft
    - [ ] Check the spelling
    - [ ] Publish
    ~~~

    - [x] Write the draft
    - [ ] Check the spelling
    - [ ] Publish

    CLEARView shows the boxes as they're written. To tick one off, edit the file in Markdown Studio (see **Editing in Markdown Studio**).

    ## Tight and loose lists

    If list items are separated by blank lines, the list is **loose** and each item is spaced like a paragraph. Without blank lines, the list is **tight**.

    ## Multiple paragraphs in an item

    Indent extra paragraphs, code blocks or quotes to line up with the item's text:

    ~~~markdown
    - First item.

      A second paragraph in the first item.

    - Second item.
    ~~~
    """#)

    static let links = GuideSection(id: "links", title: "Links", symbol: "link", markdown: #"""
    # Links

    ## Inline links

    Put the link text in square brackets, followed by the address in parentheses:

    ~~~markdown
    Visit [Apple](https://www.apple.com) for more.
    ~~~

    Visit [Apple](https://www.apple.com) for more.

    ## Link titles

    Add a title in quotes after the address. It appears as a tooltip:

    ~~~markdown
    [Apple](https://www.apple.com "Apple's website")
    ~~~

    ## Automatic links

    Web addresses starting with `http://`, `https://` or `www.` become links automatically. You can also wrap any address in angle brackets:

    ~~~markdown
    https://www.apple.com
    <mailto:someone@example.com>
    ~~~

    ## Reference links

    Keep long addresses out of your text by giving them a label, defined anywhere in the document:

    ~~~markdown
    Read the [CommonMark spec][spec] or the [GitHub guide][].

    [spec]: https://spec.commonmark.org "CommonMark"
    [GitHub guide]: https://github.github.com/gfm/
    ~~~

    Labels aren't case-sensitive. Definitions don't appear in the rendered document.

    ## Links to sections and files

    Addresses can be relative, such as `[Setup](docs/setup.md)`: in CLEARView, a link to another Markdown file in the opened folder shows that file (see **Links & Images**). Links to a part of a page, such as `[Top](#title)`, work on GitHub but do nothing in CLEARView.

    ## Clicking links

    Clicking a web link opens it in your browser, and a mail link opens your mail app. Other kinds of links do nothing.
    """#)

    static let images = GuideSection(id: "images", title: "Images", symbol: "photo", markdown: #"""
    # Images

    Images are written like links, with an exclamation mark `!` in front. The text in brackets is the **alt text**, which describes the image for screen readers and is shown if the image can't be loaded.

    ~~~markdown
    ![A sunset over the sea](https://example.com/sunset.jpg)
    ~~~

    ## Title

    ~~~markdown
    ![Logo](logo.png "Company logo")
    ~~~

    ## Linked images

    Put an image inside a link to make it clickable:

    ~~~markdown
    [![Build status](https://example.com/badge.svg)](https://example.com/builds)
    ~~~

    ## Reference images

    ~~~markdown
    ![Diagram][diagram]

    [diagram]: https://example.com/diagram.png
    ~~~

    ## Images next to your document

    Images with relative paths, like `images/photo.png`, are found relative to the document's folder.

    CLEARView finds them within the folder you opened. A path starting with `/` starts at the opened folder, and a path can't reach above it.

    ## Notes

    - Images from `https` web addresses are shown when you're online. Images from plain `http` addresses aren't.
    - Images written inline as `data:` addresses are shown too.
    - To control an image's size, use HTML instead: `<img src="photo.png" width="300">`.
    """#)

    static let code = GuideSection(id: "code", title: "Code", symbol: "chevron.left.forwardslash.chevron.right", markdown: #"""
    # Code

    ## Inline code

    Wrap text in backticks to show it in a monospaced font. Markdown inside code is not formatted:

    ~~~markdown
    Use the `print()` function. `**not bold**`
    ~~~

    Use the `print()` function. `**not bold**`

    To include a backtick in inline code, wrap it in double backticks: ``` `` a `tick` here `` ```.

    ## Code blocks

    Put three backticks (or three tildes `~~~`) on the lines before and after the code:

    ~~~markdown
    ```
    let greeting = "Hello"
    print(greeting)
    ```
    ~~~

    ```
    let greeting = "Hello"
    print(greeting)
    ```

    ## Language names and syntax colouring

    Write the language's name after the opening backticks. CLEARView then colours the code (keywords, strings, comments, numbers, types and function names), in Xcode's colours with a matching Dark Mode palette. GitHub and many other Markdown apps use the name the same way:

    ~~~markdown
    ```swift
    struct Point { var x, y: Double }
    ```
    ~~~

    Supported languages: Swift, Python, JavaScript and TypeScript, JSON, shell (`bash`, `sh`, `zsh`), HTML and XML, CSS, C, C++, Objective-C, Java, Kotlin, C#, Go, Rust, Ruby, SQL, YAML and diffs. Common short names such as `py`, `js`, `ts`, `sh` and `yml` work too. Code blocks without a language name, or with one that isn't supported, are shown without colour.

    The colouring is only for display: copying the code gives the text exactly as written.

    ## Indented code

    Lines indented by four spaces also form a code block:

    ~~~markdown
        This is a code block.
    ~~~


    ## Showing backticks in a code block

    Use more backticks for the outer fence than appear inside it, or use tildes, as this guide does.
    """#)

    static let quotes = GuideSection(id: "quotes", title: "Block Quotes", symbol: "text.quote", markdown: #"""
    # Block Quotes

    Start a line with `>` to quote it:

    ~~~markdown
    > The best way to predict the future is to invent it.
    ~~~

    > The best way to predict the future is to invent it.

    ## Multiple paragraphs

    Put `>` on the blank line between paragraphs too:

    ~~~markdown
    > First paragraph.
    >
    > Second paragraph.
    ~~~

    > First paragraph.
    >
    > Second paragraph.

    ## Nested quotes and other elements

    Quotes can contain any Markdown, including other quotes:

    ~~~markdown
    > ## A heading
    > - A list item
    >
    > > A nested quote
    ~~~

    > ## A heading
    > - A list item
    >
    > > A nested quote
    """#)

    static let tables = GuideSection(id: "tables", title: "Tables", symbol: "tablecells", markdown: #"""
    # Tables

    Separate columns with `|` and put a line of dashes under the header row:

    ~~~markdown
    | Fruit  | Color  | Price |
    | ------ | ------ | ----- |
    | Apple  | Red    | $1    |
    | Banana | Yellow | $0.50 |
    ~~~

    | Fruit | Color | Price |
    | --- | --- | --- |
    | Apple | Red | $1 |
    | Banana | Yellow | $0.50 |

    The columns don't have to line up in the source, and the outer pipes are optional.

    ## Alignment

    Add colons to the dashes line to align a column:

    ~~~markdown
    | Left | Center | Right |
    | :--- | :----: | ----: |
    | a    | b      | c     |
    ~~~

    | Left | Center | Right |
    | :--- | :---: | ---: |
    | a | b | c |

    ## Notes

    - Cells can contain inline formatting: bold, italic, code and links.
    - To use a `|` character inside a cell, write `\|`.
    - To break a line inside a cell, use `<br>`.
    """#)

    static let rules = GuideSection(id: "rules", title: "Horizontal Rules", symbol: "minus", markdown: #"""
    # Horizontal Rules

    A line containing three or more `-`, `*` or `_` characters becomes a dividing line:

    ~~~markdown
    ---
    ***
    ___
    ~~~

    ---

    Spaces between the characters are allowed: `- - -`.

    > Leave a blank line above `---`. Directly under a line of text, `---` turns that text into a Title 2 heading instead.
    """#)

    static let html = GuideSection(id: "html", title: "HTML", symbol: "curlybraces", markdown: #"""
    # HTML

    Markdown documents can contain blocks of HTML for things Markdown can't express, such as centered text or sized images:

    ~~~markdown
    <p align="center">
      <img src="https://example.com/logo.png" width="120">
    </p>

    <details>
    <summary>Click to expand</summary>

    Hidden content.

    </details>
    ~~~

    ## How CLEARView handles HTML

    - An HTML block starts with a line beginning with an HTML tag and ends at the next blank line.
    - HTML blocks are shown rendered.
    - For safety, scripts and other active content in HTML blocks are never run.
    - In running text, `<br>` inserts a line break. Other inline HTML tags are shown as text.

    ## Comments

    HTML comments are hidden in the rendered document. Use them for notes to yourself:

    ~~~markdown
    <!-- TODO: add screenshots -->
    ~~~
    """#)

    static let escaping = GuideSection(id: "escaping", title: "Escaping Characters", symbol: "textformat.abc", markdown: ##"""
    # Escaping Characters

    To show a character that Markdown would otherwise treat as formatting, put a backslash `\` in front of it:

    ~~~markdown
    \*not italic\*  \# not a heading  1\. not a list
    ~~~

    \*not italic\*  \# not a heading  1\. not a list

    ## Characters you can escape

    | Character | Name |
    | --- | --- |
    | `\` | backslash |
    | `` ` `` | backtick |
    | `*` | asterisk |
    | `_` | underscore |
    | `{ }` `[ ]` `( )` | braces, brackets, parentheses |
    | `#` | hash |
    | `+` `-` `.` `!` | plus, minus, period, exclamation mark |
    | `\|` | pipe |
    | `< >` | angle brackets |
    | `~` | tilde |
    """##)
}
