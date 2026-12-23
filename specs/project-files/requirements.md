---
clear: 0.4
spec: project-files
tier: 2
owners:
  spec: "@naimchoudhry"
  product: "@naimchoudhry"
units: [project-files]
evidence: tests/audit/project-files/
run: "cd units && swift test --filter 'ProjectFilesAudit'"
setup: none
time_limit: 60
---

# Project files

What CLEARView finds in a folder the user opens, the order it lists it in, what it calls the project, how it reads
a file, how it tells when a file changes, and how it searches files' text. A folder is scanned once, when it is
opened; a file is read each time it is shown, and again each time it changes while it is shown (viewer-window#5.8);
the listed files are read again for each search (viewer-window#12.4).

Examples write a folder's contents as paths relative to it: a path ending in `/` is an empty folder, and
`name → target` is a symbolic link. "Lists" gives the tree's items depth first, as relative paths, in order: a
folder, then what it holds. `/tmp/P` stands for a temporary folder.

Subjects: THE Project_Scanner (`ProjectScanning`), THE File_Reader (`ProjectFileReading`), THE File_Watcher
(`ProjectFileWatching`), THE Project_Searcher (`ProjectSearching`), THE Entry_Point (`ProjectFilesEntryPoint`).

### Requirement 1: Markdown files

- [1.1] THE Entry_Point SHALL treat a file name as a Markdown file name when it ends in `.md` or `.markdown`, in
  any letter case, after at least one other character.
  - Must not: accept any other extension, or a name that is only the extension.
  - Example: `isMarkdownFileName("requirements.md")` → true; `"NOTES.MD"` → true; `"guide.Markdown"` → true;
    `"a.b.md"` → true.
  - Example: `"notes.txt"`, `"page.mdx"`, `"x.md.txt"`, `"md"`, `".md"` and `"README"` → false.
  - Decided: 2026-12-02. `.markdown` counts as well as `.md`; they are the same format.

### Requirement 2: Scanning a folder

- [2.1] SUPERSEDED by 2.13 on 2026-12-23 (delta CV-27)

- [2.2] SUPERSEDED by 2.14 on 2026-12-23 (delta CV-27)

- [2.3] SUPERSEDED by 2.12 on 2026-12-03 (delta CV-2)

- [2.4] WHEN a folder is scanned, THE Project_Scanner SHALL not look inside packages: folders macOS shows as a
  single item (`URLResourceValues.isPackage`), such as `.app`, `.bundle` and `.xcodeproj` folders.
  - Example: `Tool.app/Contents/README.md`, `Kit.bundle/notes.md`, `App.xcodeproj/notes.md`, `docs/a.md` → lists
    `docs`, `docs/a.md`.
  - Example: `Media.xcassets/notes.md` → lists `Media.xcassets`, `Media.xcassets/notes.md` (not a package).

- [2.5] WHEN a folder is scanned, THE Project_Scanner SHALL leave out symbolic links, whether they lead to a file or
  to a folder, and SHALL finish even when a link leads back to a folder above it.
  - Must not: list a file reached through a link, or anything outside the scanned folder.
  - Example: `docs/a.md`, `docs/b.md → docs/a.md`, `loop → .`, `out → /tmp` → lists `docs`, `docs/a.md`.
  - Decided: 2026-12-02. Links are left out rather than followed, so a scan never loops and never lists a file
    from outside the folder the user chose.

- [2.6] SUPERSEDED by 2.15 on 2026-12-23 (delta CV-27)

- [2.7] THE Project_Scanner SHALL give each listed file and folder its name as the file system spells it and its
  path relative to the scanned folder, with `/` between names; a file's URL is the scanned folder's URL, as given,
  with that path appended.
  - Example: scanning `/tmp/P` holding `specs/my spec/requirements.md` → a folder named `specs` at `specs`, a folder
    named `my spec` at `specs/my spec`, and a file named `requirements.md` at `specs/my spec/requirements.md`, whose
    URL is `file:///tmp/P/specs/my%20spec/requirements.md`.

- [2.8] SUPERSEDED by 2.16 on 2026-12-23 (delta CV-27)

- [2.9] SUPERSEDED by 2.17 on 2026-12-23 (delta CV-27)

- [2.10] WHEN a folder inside the scanned folder can't be read, THE Project_Scanner SHALL leave it out and list
  everything else.
  - Must not: fail the whole scan.
  - Example: `a/x.md`, `locked/y.md`, with `locked` set to permissions `000` → lists `a`, `a/x.md`.

- [2.11] WHEN the task scanning a folder is cancelled, THE Project_Scanner SHALL stop and throw `.cancelled`.
  - Example: a scan run in a task that is cancelled before the scan starts → throws `.cancelled`.

- [2.12] WHEN a folder is scanned, THE Project_Scanner SHALL treat files and folders whose names start with `.`
  (hidden ones) like any others, except a folder named `.git`, which it SHALL skip with everything inside it.
  - Must not: list anything inside a `.git` folder, at any depth.
  - Example: `.kiro/specs/login/requirements.md`, `.github/PULL_REQUEST_TEMPLATE.md`, `.hidden.md`, `a/.cache/b.md`,
    `.git/notes.md`, `a/.git/c.md`, `a/c.md` → lists `.hidden.md`, `.github`, `.github/PULL_REQUEST_TEMPLATE.md`,
    `.kiro`, `.kiro/specs`, `.kiro/specs/login`, `.kiro/specs/login/requirements.md`, `a`, `a/c.md`, `a/.cache`,
    `a/.cache/b.md`.
  - Example: `.kiro/steering/product.md` and `README.md` → first file `README.md` (files come first, 2.6);
    `.notes.md` and `README.md` → first file `.notes.md` (Finder's order puts `.` before letters).
  - Example: `.build/x/README.md` → lists `.build`, `.build/x`, `.build/x/README.md`.
  - Decided: 2026-12-03. Tools keep Markdown in hidden folders, such as Kiro's `.kiro` and GitHub's `.github`, and
    the owner asked for them (2026-12-03). `.git` holds only Git's own files, and can be large.
  - Decided: 2026-12-03. The project's name (4.1) still never comes from a hidden entry: it comes from the files
    a project shows.

- [2.13] WHEN a folder is scanned, THE Project_Scanner SHALL list every Markdown file inside it, at any depth, and
  every other file inside its CLEAR folder, the folder named `clear`, in that letter case, directly inside the
  scanned folder, at any depth, that isn't hidden: whose name, and the names of the folders between it and the
  CLEAR folder, don't start with `.`; each inside the folders that lead to it.
  - Must not: list a file that isn't a Markdown file (1.1) from anywhere but the CLEAR folder, list such a file that
    is hidden there, or list a file anywhere but inside its own folder.
  - Example: `README.md`, `notes.txt`, `specs/a/requirements.md`, `specs/a/deltas/CV-1-add.md` → lists
    `README.md`, `specs`, `specs/a`, `specs/a/requirements.md`, `specs/a/deltas`, `specs/a/deltas/CV-1-add.md`.
  - Example: `clear/rules.md`, `clear/VERSION`, `clear/models.yaml`, `clear/bin/clear`, `clear/.DS_Store`,
    `specs/clear/x.yaml`, `docs/clear/y.json` → lists `clear`, `clear/models.yaml`, `clear/rules.md`,
    `clear/VERSION`, `clear/bin`, `clear/bin/clear`.
  - Example: `CLEAR/VERSION` and `a.md` → lists `a.md` (the folder's name is in another letter case).
  - Example: `clear/.notes.md`, `clear/.cache/x.yaml`, `clear/.cache/y.md` → lists `clear`, `clear/.notes.md`,
    `clear/.cache`, `clear/.cache/y.md` (Markdown files are listed hidden or not, 2.12).
  - Decided: 2026-12-23. The owner asked (2026-12-22) for CLEARView to open every file in the `clear` folder, the
    command's script among them, and chose (2026-12-23) that folder only: elsewhere, only Markdown files are
    listed. Hidden files, such as Finder's `.DS_Store`, are left out of it.

- [2.14] WHEN a folder is scanned, THE Project_Scanner SHALL leave out every folder that holds no file it lists
  (2.13) at any depth.
  - Must not: list an empty folder, or one that holds only files it doesn't list and such folders.
  - Example: `src/main.swift`, `empty/`, `docs/images/a.png`, `docs/guide.md` → lists `docs`, `docs/guide.md`.
  - Example: `clear/.DS_Store` and `clear/sandbox/` → lists nothing.

- [2.15] THE Project_Scanner SHALL list, within each folder, its files first and then its folders, each group in
  Finder's name order (`localizedStandardCompare`: letter case ignored, numbers compared by value).
  - Example: `b.md`, `A.md`, `z/x.md`, `a/y.md` → lists `A.md`, `b.md`, `a`, `a/y.md`, `z`, `z/x.md`.
  - Example: `deltas/REV-10.md`, `deltas/REV-2.md` → lists `deltas`, `deltas/REV-2.md`, `deltas/REV-10.md`.
  - Example: `clear/VERSION`, `clear/todo.json`, `clear/rules.md`, `clear/dependencies.yaml` → lists `clear`,
    `clear/dependencies.yaml`, `clear/rules.md`, `clear/todo.json`, `clear/VERSION`.
  - Decided: 2026-12-02. Files before folders, so a folder's own documents (a spec's `requirements.md`) sit right
    under it, above its `deltas` and `findings` folders. 2026-12-23 (delta CV-27): files, not only Markdown files,
    as the CLEAR folder lists others (2.13).

- [2.16] THE Project_Scanner SHALL give the tree a first file: the first Markdown file in list order (2.15), or none
  when it lists no Markdown file.
  - Example: `README.md`, `specs/a/requirements.md` → `README.md`.
  - Example: `specs/b/x.md`, `clear/rules.md` → `clear/rules.md`.
  - Example: `clear/VERSION`, `clear/rules.md` → `clear/rules.md` (`VERSION` comes after it in Finder's order, and
    isn't Markdown); `clear/models.yaml`, `docs/a.md` → `docs/a.md`.
  - Example: `notes.txt` only → none; `clear/VERSION` only → none, though the tree lists it.
  - Decided: 2026-12-23 (delta CV-27). 2.8 with "no Markdown file" for "no files": the CLEAR folder's other files
    are listed (2.13) but never shown first.

- [2.17] WHEN the scan lists no files (2.13), THE Project_Scanner SHALL return a folder tree with no items and no
  first file, not an error.
  - Example: an empty folder → no items, no first file.
  - Example: `notes.txt` and `clear/.DS_Store` → no items, no first file.
  - Example: `clear/VERSION` only → the tree lists `clear` and `clear/VERSION`, with no first file (2.16).

### Requirement 3: What can be opened

- [3.1] WHEN asked to scan a folder, THE Project_Scanner SHALL return a folder tree (kind `.folder`) whose root is
  that folder's URL, as given.
  - Example: `scan(/tmp/P)` with `a.md` → kind `.folder`, root `/tmp/P`, lists `a.md`.

- [3.2] WHEN asked to scan a Markdown file (1.1), THE Project_Scanner SHALL return a single-file tree (kind
  `.singleFile`) whose root is the file's folder, and whose only item and first file is that file, at a relative
  path that is its name.
  - Must not: list any other file in that folder.
  - Example: `scan(/tmp/P/notes.md)` with `/tmp/P/other.md` beside it → kind `.singleFile`, root `/tmp/P`, lists
    `notes.md`, first file `notes.md`.

- [3.3] WHEN asked to scan a file that isn't a Markdown file, THE Project_Scanner SHALL throw `.notMarkdown`.
  - Example: `scan(/tmp/P/notes.txt)` → `.notMarkdown`.

- [3.4] WHEN asked to scan something that doesn't exist, THE Project_Scanner SHALL throw `.notFound`; WHEN the
  folder itself can't be read, it SHALL throw `.unreadable`.
  - Example: `scan(/tmp/P/missing)` → `.notFound`.
  - Example: `scan(/tmp/P)` with `/tmp/P` set to permissions `000` → `.unreadable`.

- [3.5] WHEN asked to scan an item, THE Project_Scanner SHALL scan the item itself as the user chose it: a symbolic
  link is followed to what it leads to, keeping the URL it was given; 2.3 and 2.4 don't apply to the item itself,
  only to what is inside it; and a folder is scanned as a folder whatever its name.
  - Example: `scan(/tmp/P/.notes.md)` → kind `.singleFile`, lists `.notes.md`; `scan(/tmp/P/.config)`, a folder
    holding `a.md` → kind `.folder`, lists `a.md`.
  - Example: `scan(/tmp/P/Tool.app)`, holding `Contents/README.md` → kind `.folder`, lists `Contents`,
    `Contents/README.md`.
  - Example: `scan(/tmp/P/x.md)`, where `x.md` is a folder holding `a.md` → kind `.folder`, lists `a.md`.
  - Example: `/tmp/P/link.md → /tmp/Q/notes.md`: `scan(/tmp/P/link.md)` → kind `.singleFile`, root `/tmp/P`, lists
    `link.md`, named "link.md".
  - Example: `/tmp/P/proj → /tmp/Q`, with `/tmp/Q` holding `a.md`: `scan(/tmp/P/proj)` → kind `.folder`, root
    `/tmp/P/proj`, lists `a.md`, whose URL is `file:///tmp/P/proj/a.md`.
  - Example: `/tmp/P/gone.md → /tmp/Q/missing.md`: `scan(/tmp/P/gone.md)` → throws `.notFound`.
  - Example: `scan(/tmp/P/locked.md)`, a Markdown file with permissions `000` → kind `.singleFile`, lists
    `locked.md` (reading it then throws `.unreadable`, 5.3).

### Requirement 4: The project's name

- [4.1] WHEN a folder is scanned, THE Project_Scanner SHALL name the project from the first of these that gives a
  name, looking only at the scanned folder itself, not inside its subfolders:
  1. its README, a file named `README.md` or `README.markdown` in any letter case (only the first in Finder's name
     order counts if there are several): the text of its first level-one heading (4.2);
  2. an Xcode workspace or project in it: the name of the first `*.xcworkspace`, or else of the first
     `*.xcodeproj`, in Finder's name order, without the extension;
  3. its `Package.swift`: the string given as `name:` straight after `Package(`;
  4. its `package.json`: the top-level `"name"` string;
  5. otherwise, the folder's own name.

  A README, `Package.swift` and `package.json` count only as regular files, and a workspace or project only as a
  folder (in any letter case of its extension); an entry whose name starts with `.` (2.3) or that is a symbolic link
  (2.5) never counts. A README that can't be read gives no name. `Package(` counts only where it isn't the end of a
  longer name (as in `MyPackage(`), and the name is the string's value, with its backslash escapes undone.
  - Must not: look inside subfolders, or give an empty name.
  - Example: `README.md` whose first line is `# Markdown Studio`, and `MarkdownStudio.xcodeproj/` → "Markdown Studio".
  - Example: no README, and `MarkdownStudio.xcodeproj/` → "MarkdownStudio".
  - Example: `Tools.xcworkspace/` and `App.xcodeproj/` → "Tools".
  - Example: only `Package.swift` holding `let package = Package(\n    name: "CLEARViewUnits",` → "CLEARViewUnits".
  - Example: only `package.json` holding `{"version": "1.0.0", "name": "spec-site"}` → "spec-site".
  - Example: `/tmp/MyNotes` holding only `a.md` → "MyNotes".
  - Example: `README.md` with no level-one heading, and `App.xcodeproj/` → "App".
  - Example: `docs/README.md` whose first line is `# Docs`, in `/tmp/MyNotes` → "MyNotes" (subfolders don't count).
  - Example: `README.markdown` holding "# First" and `README.md` holding "# Second" → "First" (`README.markdown`
    comes first in Finder's order); with `README.markdown` holding "Text only" instead, in `/tmp/MyNotes` →
    "MyNotes" (only the first README counts).
  - Example: only `Package.swift` holding `let package = Package(\n    platforms: [.macOS(.v15)],\n    targets:
    [.target(name: "Lib")])`, in `/tmp/MyNotes` → "MyNotes" (no `name:` straight after `Package(`).
  - Example: `README.md` that is a symbolic link to `docs/intro.md` holding "# Linked", and `App.xcodeproj/` →
    "App"; `.README.md` holding "# Hidden" only, in `/tmp/MyNotes` → "MyNotes".
  - Example: `X.XCODEPROJ/` only → "X"; a regular file named `Fake.xcodeproj` only, in `/tmp/MyNotes` → "MyNotes".
  - Example: `README.md` holding "# Locked" with permissions `000`, and `App.xcodeproj/` → "App".
  - Example: only `Package.swift` holding `let package = MyPackage(name: "Wrong")` → the folder's name; holding
    `Package(name: "a\"b")` → `a"b`.
  - Decided: 2026-12-02. The README comes first because its title is the name people read; build files come next
    because they name the product. Asked for by the owner on 2026-12-02.
  - Decided: 2026-12-02. Naming follows the listing's rules: hidden entries and symbolic links are left out, so the
    name never comes from outside the folder.

- [4.2] THE Project_Scanner SHALL take a README's first level-one heading to be the first line, outside fenced code
  blocks, that starts, after up to three spaces, either a `#` heading (one `#`, then a space, a tab or the end of
  the line) or an HTML `<h1>` element (`<h1>` or `<h1 ` in any letter case), which may end on a later line. A
  fenced code block starts at a line of three or more backticks or tildes (after up to three spaces) and ends at a
  line of at least as many of the same character with nothing but spaces or tabs after them, or at the end of the
  file. The heading's text is what remains
  after removing, from a `#` heading, a closing run of `#`s that is all of its text or follows a space or a tab;
  then HTML tags, image syntax `![…](…)`, the link syntax around a link's text (`[text](…)` keeps `text`), and the
  characters `*` and `` ` ``; with each run of white space made one space and the ends trimmed. A heading whose
  text is then empty gives no name, and the next source in 4.1 is used.
  - Example: `<p align="center"><img src="icon.png"></p>` then `<h1 align="center">Markdown Studio</h1>` →
    "Markdown Studio".
  - Example: "```sh\n# install\n```\n# Real Title" → "Real Title".
  - Example: "## Overview\n# CLEARView ##" → "CLEARView".
  - Example: "# **Spec** [Viewer](https://example.com) ![badge](b.svg)" → "Spec Viewer".
  - Example: "#NoSpace\n# Name" → "Name".
  - Example: "<h1>\n  Multi line\n</h1>" → "Multi line".
  - Example: "# ![logo](l.png)" only, and no other source → the folder's name.
  - Example: "# C#" → "C#"; "#\tTabbed" → "Tabbed"; "   <H1>Name</H1>" → "Name".
  - Example: "~~~\n# not this\n~~~\n# Yes" → "Yes"; "````\n```\n# not this\n````\n# Yes" → "Yes".
  - Example: "<div><h1>Nested</h1></div>\n# Later" → "Later" (the `<h1>` doesn't start its line).
  - Example: "```\n# a\n``` text\n# b\n```\n# Real" → "Real" (a run with text after it doesn't close the
    block).

- [4.3] WHEN a single Markdown file is scanned, THE Project_Scanner SHALL name the tree after the file.
  - Example: `scan(/tmp/P/notes.md)` → "notes.md".

### Requirement 5: Reading a file

- [5.1] WHEN asked to read a file, THE File_Reader SHALL return its contents, as they are on disk at that moment,
  decoded as UTF-8, without a leading byte-order mark.
  - Example: bytes `EF BB BF 23 20 41` → "# A".
  - Example: bytes `23 20 C3 A9` → "# é".
  - Example: write "a", read → "a"; write "b", read → "b".

- [5.2] WHEN a file holds bytes that aren't valid UTF-8, THE File_Reader SHALL replace each maximal invalid
  sequence with one U+FFFD, as Swift's `String(decoding:as:)` does, and return the rest of the text unchanged.
  - Must not: fail, or drop the valid text around it.
  - Example: bytes `41 FF 42` → "A\u{FFFD}B".
  - Example: bytes `41 FF FF 42` → "A\u{FFFD}\u{FFFD}B"; bytes `41 E2 9C 42` (a cut-off sequence) → "A\u{FFFD}B".

- [5.3] WHEN the file doesn't exist, THE File_Reader SHALL throw `.notFound`; WHEN it can't be read, `.unreadable`.
  - Example: a deleted file → `.notFound`; a file with permissions `000` → `.unreadable`; a folder → `.unreadable`.

### Requirement 6: Watching a file

"Watching X" means iterating `changes(of: X)` from the watcher made by `ProjectFilesEntryPoint.makeWatcher()`, in a
task of its own; a report is one element of that sequence.

- [6.1] WHILE a file is watched, WHEN it changes on disk, THE File_Watcher SHALL report it within 2 seconds: when its
  contents are written, when another file is moved into its place (as editors that save safely do), and when it
  is deleted, moved away or created. It watches the path, so a file moved into its place is watched from then on.
  - Must not: miss a change made after `changes(of:)` returns, or hold a report back until a later change.
  - Example: watching `/tmp/P/a.md`, which holds "one", then writing "two" to it → a report within 2 seconds.
  - Example: watching `/tmp/P/a.md`, then replacing it with `/tmp/P/new.md` (`FileManager.replaceItemAt`) → a
    report within 2 seconds; then writing "three" to `/tmp/P/a.md` → another report within 2 seconds.
  - Example: watching `/tmp/P/a.md`, then deleting it → a report within 2 seconds; then writing `/tmp/P/a.md` again
    → another report within 2 seconds.
  - Example: watching `/tmp/P/missing.md`, which doesn't exist, then creating it → a report within 2 seconds.
  - Example: calling `changes(of: /tmp/P/a.md)`, writing "two" to `a.md` at once, and only then starting to iterate
    → a report within 2 seconds.
  - Decided: 2026-12-03. The owner asked (2026-12-03) for the shown file to update when it's edited elsewhere, such
    as in Markdown Studio (viewer-window#5.8). Whoever writes the file, and however, the change is seen.

- [6.2] WHILE a file is watched, THE File_Watcher SHALL report nothing while it doesn't change, and nothing for
  changes to other files; changes close together may be reported once.
  - Example: watching `/tmp/P/a.md` for 3 seconds without changing it → no report.
  - Example: watching `/tmp/P/a.md`, then writing `/tmp/P/b.md` and creating `/tmp/P/c.md` → no report within 3
    seconds.
  - Example: watching `/tmp/P/a.md`, then writing it 10 times within 100 milliseconds → at least one report within
    2 seconds, and none in the 3 seconds after those 2 seconds.

- [6.3] WHEN the task watching a file is cancelled, THE File_Watcher SHALL stop watching it and end the sequence.
  - Example: cancelling the task iterating `changes(of: /tmp/P/a.md)` → its `for await` loop ends within 1 second.

### Requirement 7: Reading only

- [7.1] WHEN a folder is scanned, a file is read or a file is watched, THE Project_Scanner, File_Reader and
  File_Watcher SHALL leave every file and folder as it was.
  - Must not: create, change, move or delete a file or folder, or change its permissions.
  - Example: `/tmp/P` holding `README.md`, `docs/guide.md`, `.kiro/steering/product.md`, `notes.txt`,
    `App.xcodeproj/` and `Package.swift`; scanning `/tmp/P`, reading each listed file and watching each for 1
    second → `/tmp/P` holds the same items, each with the same size, contents, modification date and permissions.
  - Decided: 2026-12-05. CLEARView has read-write access to what the user opens (viewer-window#7.6), so that
    Markdown Studio can save a file CLEARView hands it, and the sandbox no longer makes sure CLEARView doesn't
    change a file. Asked for by the owner (2026-12-05).

### Requirement 8: Searching files

"Searching" means calling `search(_:in:)` on the searcher made by `ProjectFilesEntryPoint.makeSearcher()`, with a
query (`ProjectSearchQuery`) and files from a scanned tree. A file's lines are the parts of its text, as the
File_Reader reads it (5.1, 5.2), between line breaks: `\n`, `\r\n` or `\r`. Lines are numbered from 1, and a line's
text doesn't include its line break. A match is a range of a line's text; offsets are UTF-16 offsets into it. A
word character is a letter or a number, of any script, or `_`.

- [8.1] WHEN files are searched, THE Project_Searcher SHALL return, in the order the files were given, each file
  with at least one match, with its lines that hold a match, in order, each with its number, its text and its
  matches' offsets, in order.
  - Must not: return a file or a line without a match, or change the files' order.
  - Example: `a.md` holding "one cat\ntwo\nthree cats" and `b.md` holding "dog", query "cat" → one result, `a.md`,
    with line 1, "one cat", matches [4..<7], and line 3, "three cats", matches [6..<9].
  - Example: `x.md` holding "cat\r\ndog\rcat" → lines 1 and 3, each "cat" with matches [0..<3].
  - Example: files `b.md` then `a.md`, each holding "cat" → `b.md`, then `a.md`.
  - Example: a line "cat cat cat" → matches [0..<3], [4..<7], [8..<11].
  - Example: a line "😀 cat" → matches [3..<6] ("😀" is two UTF-16 code units).
  - Decided: 2026-12-05. The owner asked (2026-12-05) for a search of every file in the project, as Xcode's find
    navigator has, listing the files that match as the query is typed (viewer-window, Requirement 12).

- [8.2] WHILE Regular Expression is off, THE Project_Searcher SHALL match the query's text as written, each
  character standing for itself; WHILE Match Case is off, it SHALL match whatever the letter case, as
  `NSRegularExpression`'s `.caseInsensitive` option does, and WHILE it is on, only in the same case.
  - Example: "Cat cAT cat", query "cat" → 3 matches; with Match Case on → 1, [8..<11].
  - Example: "a.b axb", query "a.b" → 1 match, [0..<3]; "f(x)", query "(x)" → [1..<4].
  - Example: "ÉCOLE école", query "école" → 2 matches; with Match Case on → 1, [6..<11].
  - Decided: 2026-12-05. The owner chose (2026-12-05) Markdown Studio's search options for both searches: Match
    Case, Regular Expression, and Contains, Starts With, Whole Word or Ends With.

- [8.3] THE Project_Searcher SHALL find, in the mode Starts With, only matches with no word character just before
  them; in Ends With, only matches with none just after them; in Whole Word, only matches with neither; and in
  Contains, matches wherever they are. The mode is part of the search, around the whole query, literal or regular
  expression, as a lookbehind and a lookahead are: where the query's text fails the mode, the search goes on, so a
  later or shorter match can still be found.
  - Example: "cat concat cats _cat", query "cat": Contains → 4 matches; Starts With → [0..<3], [11..<14]; Ends With
    → [0..<3], [7..<10], [17..<20]; Whole Word → [0..<3].
  - Example: "été2 été", query "été", Whole Word → [5..<8] (a number is a word character).
  - Example: "x-ray", query "x", Whole Word → [0..<1] (`-` isn't a word character).
  - Example: "ab12 ab", query "ab\\d*" with Regular Expression on, Whole Word → [0..<4], [5..<7].
  - Example: "aaa", query "aa": Starts With → [0..<2]; Ends With → [1..<3]; Whole Word → no match.
  - Example: "abc", query "\\w\\w" with Regular Expression on, Ends With → [1..<3].
  - Decided: 2026-12-05. Markdown Studio's find applies the mode this way, and so does the find bar
    (markdown-view#6.4): "aaa" ends with "aa".

- [8.4] WHILE Regular Expression is on, THE Project_Searcher SHALL read the query as an ICU regular expression, as
  `NSRegularExpression` does, and search each line on its own, so `^` and `$` match only at the line's start and
  end; WHEN the query isn't a valid regular expression on its own, or with the mode around it (8.3), it SHALL throw
  `.invalidPattern`.
  - Example: "cat\ndog cat", query "^cat" → line 1 only; query "cat$" → lines 1 and 2.
  - Example: "a1 b22", query "[a-z]\\d+" → [0..<2], [3..<6].
  - Example: query "(" → throws `.invalidPattern`; with Regular Expression off, "(" → the lines holding "(".
  - Example: query ")(" with Ends With → throws `.invalidPattern` (the mode's brackets don't make it valid).
  - Example: "a b", query "(?x)a #b" (free spacing, with a comment running to the end): Contains → [0..<1];
    Starts With → throws `.invalidPattern`, as the comment takes in the mode's closing bracket.
  - Example: query "CAT" with Match Case off → matches "cat"; with Match Case on → doesn't.

- [8.5] THE Project_Searcher SHALL never return an empty match, and SHALL return matches that don't overlap, found
  from the start of the line.
  - Example: "aaaa", query "aa" → [0..<2], [2..<4].
  - Example: Regular Expression on, query "x*": "axxb" → [1..<3]; "ab" → no match, so the line isn't listed.

- [8.6] WHEN the query's text is empty, THE Project_Searcher SHALL return no results and SHALL not throw, whatever
  its options.
  - Example: query "" → []; query "" with Regular Expression on → [].

- [8.7] WHEN a file can't be read (5.3), THE Project_Searcher SHALL leave it out and search the others.
  - Must not: fail the whole search.
  - Example: `a.md` holding "cat" with permissions `000`, then `b.md` holding "cat" → `b.md` only.
  - Example: a file that no longer exists, then `b.md` holding "cat" → `b.md` only.

- [8.8] WHEN the task searching is cancelled, THE Project_Searcher SHALL stop and throw `.cancelled`.
  - Example: a search run in a task that is cancelled before the search starts → throws `.cancelled`.

- [8.9] WHEN files are searched, THE Project_Searcher SHALL leave every file and folder as it was.
  - Must not: create, change, move or delete a file or folder, or change its permissions.
  - Example: `/tmp/P` holding `README.md`, `docs/guide.md` and `notes.txt`; searching `README.md` and
    `docs/guide.md` for "a" → `/tmp/P` holds the same items, each with the same size, contents, modification date
    and permissions.

- [8.10] WHILE Regular Expression is on, WHEN a search has been matching one line for 5 seconds without finishing,
  THE Project_Searcher SHALL stop the search and throw `.tooSlow`.
  - Must not: go on matching much past the 5 seconds, or return the results it found before it stopped.
  - Example: `a.md` holding "x", query "^+?é" (a lazy repeat of `^`, then "é") → throws `.tooSlow` after about 5
    seconds; ICU on its own never finishes this match.
  - Example: `a.md` holding a line of 40 "a"s, query "(a+)+b" → throws `.tooSlow` after about 5 seconds.
  - Example: `a.md` holding "é", then `b.md` holding "x", query "^+?é" → throws `.tooSlow`, though `a.md`'s match,
    [0..<1], was found at once.
  - Example: a line of "abcdefghij " 90,910 times, 1,000,010 characters, query "a\\w+" → its 90,910 matches, in
    well under a second.
  - Example: query "^+?é" with Regular Expression off → "x" holds no match, found at once, and "a ^+?é b" holds
    [2..<6].
  - Decided: 2026-12-09. ICU (`NSRegularExpression`) can go on matching for ever, as probes for this change and for
    Markdown Studio's MS-3 found, and a search stuck in such a match never finished. The viewer searches as the query
    is typed (viewer-window#12.4), so each runaway query held a processor until the app quit, and enough of them
    stopped the app's other work off the main actor. The owner asked (2026-12-09) for Markdown Studio's 5-second limit
    (its MS-3) to be ported here. Each line is matched on its own (8.4), and an ordinary line takes far less than a
    second, so 5 seconds on one line can only be a runaway match. With Regular Expression off nothing can run away
    (8.2).

- [8.11] WHEN the task searching is cancelled while a line is being matched, THE Project_Searcher SHALL stop
  matching it, search no further, and throw `.cancelled` within a second, as 8.8 asks.
  - Must not: go on matching a line, or read or search another file, once the task is cancelled.
  - Example: `a.md` holding "x", query "^+?é" with Regular Expression on, in a task cancelled 0.5 seconds after the
    search starts → throws `.cancelled` within a second of the cancellation, not `.tooSlow` 5 seconds after the
    start.
  - Decided: 2026-12-09. The searcher looked for cancellation only between files and lines, so a search stuck in
    one line's match went on after the viewer had cancelled it for a newer one (viewer-window#12.4), and held a
    processor until the app quit. 8.8 already asked it to stop; 8.11 says when (CV-15).
