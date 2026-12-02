# Findings: CV-1 · 2026-12-02
Auditor: claude-sonnet-5-5 in Claude Code (desktop app), separate sub-agent session, fresh session

Scope: the whole working tree is the change (no commits). Reviewed `units/project-files/src/` (4 files), its contract,
its audit evidence in `units/project-files/tests/audit/`, and the delta's expected radius (project-files, new unit).
No clause in this spec is superseded or retired, so no tombstone can exist. Every audit test carries a
`clear-clause:` tag citing a clause that exists in `requirements.md`.

## Behaviour map
| File | Behaviour | Clause |
|---|---|---|
| `src/ProjectFilesUnit.swift:20-27` | A name is a Markdown name when it ends `.md`/`.markdown` in any letter case, after at least one more character | project-files#1.1 |
| `src/ProjectFilesUnit.swift:7-17` | Entry point hands out the scanner, the reader and `isMarkdownFileName` | (wiring, no behaviour) |
| `src/ProjectScanner.swift:33-35` | Nothing at the URL (including a dangling link) gives `.notFound`; `fileExists` follows a link, so the chosen item is taken as the user chose it | project-files#3.4, #3.5 |
| `src/ProjectScanner.swift:36-38, 48-55` | A folder (whatever its name) is scanned as a `.folder` tree rooted at the URL as given | project-files#3.1, #3.5 |
| `src/ProjectScanner.swift:39-45` | A Markdown file gives a `.singleFile` tree rooted at its folder, with only that file, named after the file; any other file gives `.notMarkdown` | project-files#3.2, #3.3, #4.3 |
| `src/ProjectScanner.swift:49-51` | The scanned folder can't be listed: `.unreadable` | project-files#3.4 |
| `src/ProjectScanner.swift:64` | Skips names starting `.` and symbolic links | project-files#2.3, #2.5 |
| `src/ProjectScanner.swift:67-69` | Does not enter packages; leaves out a subfolder that can't be listed | project-files#2.4, #2.10 |
| `src/ProjectScanner.swift:70-73` | Leaves out folders with no Markdown file at any depth | project-files#2.2 |
| `src/ProjectScanner.swift:74-75` | Lists regular files with Markdown names inside their own folders, at any depth | project-files#2.1 |
| `src/ProjectScanner.swift:64, 78, 126-128` | Files first, then folders, each in `localizedStandardCompare` order | project-files#2.6 |
| `src/ProjectScanner.swift:65, 75, 114-122` | Name as the file system spells it, `/`-joined relative path, URL = root as given + name | project-files#2.7 |
| `src/ProjectScanner.swift:82-92` | First Markdown file in list order, or none; an empty result is a tree, not an error | project-files#2.8, #2.9 |
| `src/ProjectScanner.swift:29, 61, 94-96` | Throws `.cancelled` when the task is cancelled (at start and before each folder) | project-files#2.11 |
| `src/ProjectNameFinder.swift:10-14` | README (`README.md`/`README.markdown`, any case, first in Finder order only) names the project by its first level-one heading; no usable heading falls to the next source | project-files#4.1 |
| `src/ProjectNameFinder.swift:16-20` | First `*.xcworkspace`, else first `*.xcodeproj`, without extension | project-files#4.1 |
| `src/ProjectNameFinder.swift:22-25, 41-45` | `Package.swift`: the string after `Package(` `name:` | project-files#4.1 |
| `src/ProjectNameFinder.swift:27-32` | `package.json`: top-level `"name"` string, not blank | project-files#4.1 |
| `src/ProjectNameFinder.swift:34` | Falls back to the folder's own name | project-files#4.1 |
| `src/ProjectNameFinder.swift:48-74, 76-119` | First level-one heading: `#` heading or `<h1>` outside fences, up to three spaces indent; closing `#`s, tags, images, link syntax, `*` and backticks removed; white space collapsed; empty text gives no name | project-files#4.2 |
| `src/ProjectFileReader.swift:16, 25-31` | Reads the file now, decodes UTF-8 with U+FFFD for invalid sequences, drops a leading BOM | project-files#5.1, #5.2 |
| `src/ProjectFileReader.swift:17-19, 33-38` | Missing file gives `.notFound`, otherwise `.unreadable` | project-files#5.3 |
| `src/ProjectFileReader.swift:14` | Throws `.cancelled` when the reading task is already cancelled | none (flag 1) |
| `src/ProjectNameFinder.swift:8, 10, 22, 27` | Ignores dot-named and symbolic-link entries as name sources; requires README, `Package.swift` and `package.json` to be regular files | none (flag 2) |
| `src/ProjectNameFinder.swift:17` | Workspace/project matched by extension in any letter case, whether the entry is a folder or a file | none (flag 3) |
| `src/ProjectNameFinder.swift:43` | Backslash escapes in the `Package.swift` name string are undone | none (flag 4) |

## Flags
- FLAG (no clause) `units/project-files/src/ProjectFileReader.swift:14`: `read` throws `.cancelled` when its task is cancelled. 5.3 names only `.notFound` and `.unreadable`; the contract (`ProjectFilesContract.swift:88`) says `.cancelled` is for "the scanning task". Suggest: add a clause (reading stops and throws `.cancelled`) or remove the check.
- FLAG (no clause) `units/project-files/src/ProjectNameFinder.swift:8,10,22,27`: when naming the project, entries whose name starts with `.` and symbolic links are never considered, and README, `Package.swift` and `package.json` must be regular files. 4.1 says "a file named README.md…", "the first `*.xcworkspace`…", with no such exclusions (hidden-name and link rules exist for listing, 2.3 and 2.5, not for naming). Example: a symlinked `README.md` is ignored and the project takes its name from the next source. Suggest: add a clause or remove the filter.
- FLAG (no clause) `units/project-files/src/ProjectNameFinder.swift:17`: `.xcworkspace`/`.xcodeproj` are matched on `pathExtension.lowercased()` and on any entry kind. A plain file called `x.xcodeproj`, or a folder `X.XCODEPROJ`, names the project. 4.1 says `*.xcworkspace` / `*.xcodeproj` and the examples show folders only. Suggest: add a clause (letter case, folders only or any entry) or tighten the code.
- FLAG (no clause) `units/project-files/src/ProjectNameFinder.swift:43`: backslash escapes in the `Package.swift` name are undone (`name: "a\"b"` gives `a"b`). 4.1 says only "the string given as `name:`". Suggest: add a clause or return the text as written.
- FLAG (evidence weaker than clause 2.11) clause 2.11 "WHEN the task scanning a folder is cancelled, THE Project_Scanner SHALL stop and throw `.cancelled`"; tests `ScanListingTests.swift:554` (`example211`) and `:571` (`cancelledLargerFolder`). Both make the task cancelled before the scan starts (they spin until `Task.isCancelled`, then call `scanResult`), so only the check at `ProjectScanner.swift:29` is exercised. Concrete break: delete the check at `ProjectScanner.swift:61`. A scan cancelled while it is walking a large tree would then run to the end and return a tree instead of throwing `.cancelled` and stopping, and both tests still pass. The viewer-window clause 3.5 relies on the scan being cancelled while it runs. Suggest: a test that holds a scan mid-walk (for example a very deep or wide generated folder, cancelled from another task after it has started) and checks it stops with `.cancelled`.
- FLAG (evidence weaker than clause 4.2) the rule for where a fenced code block ends ("ends at a line of at least as many of the same character"); tests `ProjectNameTests.swift:324` (`example42i`) and `:340` (`headingEdges`), oracle `ProjectNameOracle.swift` (`readmeHeading`), generator `ProjectNameGenerator.swift:14-16`. The code (`ProjectNameFinder.swift:57-58`) closes a fence only when nothing but spaces and tabs follows the run; the oracle closes it at any line that starts with a long enough run. No generated or hand-written case has text after a closing run (for example "```` x" or "``` swift"), so the two readings are never told apart. Concrete break: change line 58 to ignore what follows the run, or delete the `allSatisfy` there: all tests still pass, yet "```\n# a\n``` text\n# Real" would name the project "Real" in one build and fall to the next source in the other. Suggest: settle the reading (see Open) and add that example.

## Open
- 4.2: does a closing fence line allow trailing text? The clause says a fence "ends at a line of at least as many of the same character". Code requires only blanks after the run (CommonMark style); the oracle does not. Which is intended?
- 4.1: should hidden (dot-named) or symbolic-link README, workspace, project and manifest entries count for naming? The code says no (flag 2); the clause is silent.
- 4.1: "the string given as `name:` straight after `Package(`" is matched anywhere in the text (`ProjectNameFinder.swift:42`), so `MyPackage(name: "X"` inside a longer identifier, a comment or a string literal also counts. Is that acceptable?
- 4.1: when the README exists but can't be read (permissions), the code silently uses the next source (`ProjectNameFinder.swift:11`). The clause does not say; confirm.
- 5.3: a path that is a folder (not a file) read through `read` gives `.unreadable` (`ProjectFileReader.swift:37`, the path exists). The clause says "can't be read"; confirm that is the wanted answer.
