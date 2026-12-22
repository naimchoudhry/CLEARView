---
clear: 0.5
spec: evidence
tier: 2
owners:
  spec: "@naimchoudhry"
  product: "@naimchoudhry"
units: [evidence]
evidence: tests/audit/evidence/
run: "cd units && swift test --filter 'EvidenceAudit'"
setup: none
time_limit: 60
---

# Evidence

The evidence index is what CLEARView reads about a CLEAR project's audit evidence, for the person who checks it at
Gate 2, who asks of each clause: does a test really test it? It holds each spec's clauses, the audit tests tagged
with them, the newest report on the `clear-records` branch, and whether the newest Gate 2 approval still matches
the evidence. The viewer shows it (viewer-window, Requirement 15). The reader also reads the list of what remains to
be done that `clear/bin/clear todo` writes (Requirement 6), which the viewer's Tasks section shows (viewer-window,
Requirement 16). And the Clear_Runner runs the project's own `clear/bin/clear` for the viewer, once the person allows
it for the project, to bring that list up to date and to carry out a task the person checks off (Requirement 7). It
is the only part that runs a program. The reader also lists the checkouts of the opened folder's git repository, its
main one and its linked worktrees (Requirement 9), which the viewer offers to open (viewer-window, Requirement 18).

"A CLEAR project" is a folder holding the file `clear/rules.md`. "A spec" is a folder anywhere under its `specs`
folder that holds a `requirements.md`, named by the folder's name, as `clear/bin/clear` names it. Paths are relative
to the opened folder, with `/` between names. "An evidence file" is a file under a `units/<unit>/tests/audit/`
folder. Where a clause says "as `clear/bin/clear`", it means CLEAR 0.5's command, as this project holds it.

### Requirement 1: Specs, clauses and tests

- [1.1] WHEN asked for the evidence index of a CLEAR project, THE Evidence_Reader SHALL list every spec in name
  order, each with its `requirements.md`'s path, its tier and units from its front matter (`tier`, or 3 when it has
  none; `units`, a list or one name), and its live clauses in the order its `requirements.md` gives them. A clause
  is a line indented by fewer than four spaces that reads `- [<id>] <text>`, the ID being two or more numbers joined
  by dots, with an optional lowercase letter after them. Its statement is the text after the ID, with the indented
  lines that wrap it, up to its first sub-item, joined by single spaces. A clause whose text starts SUPERSEDED,
  RETIRED or MOVED is a tombstone, and is left out.
  - Must not: list a folder without a `requirements.md`, a line indented by four spaces or more, or a tombstone.
  - Example: `specs/b/requirements.md` with the front matter `tier: 2` and `units: [u]`, holding the lines
    `- [1.1] WHEN a file opens, THE B SHALL show`, `  it.`, `  - Example: x → y`, `- [1.2] SUPERSEDED by 1.3 on
    2026-12-01 (delta CV-1)` and `- [1.3] THE B SHALL hide it.`; and `specs/policies/a/requirements.md` with no
    `tier`, `units: v` and the line `- [1.1] THE A SHALL be.` → the specs `a` (Tier 3, units [v], the clause 1.1
    "THE A SHALL be.") and then `b` (Tier 2, units [u], the clauses 1.1 "WHEN a file opens, THE B SHALL show it."
    and 1.3 "THE B SHALL hide it.").
  - Example: a folder without `clear/rules.md` → the error "not a CLEAR project".
  - Example: `specs/notes/` holding only `notes.md` → no spec `notes`.

- [1.2] THE Evidence_Reader SHALL give each live clause the audit tests tagged with it, found as `clear/bin/clear`
  finds them: in each `.swift` file anywhere under `units/<unit>/tests/audit/`, for each of the spec's units, a
  line holding `clear-clause:` and references `<spec>#<id>`, one of them the clause's, followed within the next 8
  lines by `@Test("<name>"`. A test that cites several clauses SHALL be given to each. A clause's tests SHALL be in
  the order of their files' paths, then of their lines.
  - Must not: give a clause a test from `tests/unit/`, from a unit its spec doesn't name, one citing the same ID of
    another spec, or a `clear-clause:` line with no `@Test` in the 8 lines after it.
  - Example: spec `a` with units [u] and the clauses 1.1, 1.2 and 2.1; `units/u/tests/audit/a/ATests.swift`
    holding, at line 3, `// clear-clause: a#1.1, a#2.1` then `@Test("a#1.1: one")`, and at line 9
    `// clear-clause: a#1.1` then `@Test("a#1.1: two")`; `units/u/tests/audit/oracles/O.swift` holding
    `// clear-clause: a#1.2` with no `@Test` in the 8 lines after it; `units/u/tests/unit/UTests.swift` and
    `units/v/tests/audit/a/VTests.swift`, each holding a test that cites `a#1.2`; and
    `units/u/tests/audit/b/BTests.swift` holding a test that cites `b#1.1` → 1.1 has the tests "a#1.1: one" and
    "a#1.1: two", in that order; 1.2 has none; 2.1 has "a#1.1: one".
  - Example: a test in `units/u/tests/audit/c/CTests.swift`, the folder of another spec, that cites `a#2.1` → 2.1
    has it too, as `clear/bin/clear` counts it.

- [1.3] THE Evidence_Reader SHALL give each test: its name, the `@Test` string with each backslash and the
  character after it read as that character; its file's path, and its tag's line, counted from 1; its function, the
  name after the first `func ` in the 8 lines after its tag, or none; its needs, the names listed on a
  `clear-needs:` line in the 3 lines after its tag; whether it is disabled, `.disabled(` coming after its `@Test`
  and before that `func `; and its comment, the first line, without its slashes and the space after them, of the
  `//` or `///` comment lines that end on the line just above its tag, leaving out `clear-` tags and `MARK:` lines,
  or none.
  - Must not: take a `clear-` tag or a `MARK:` line as the comment, or a comment that a blank line separates from
    the tag.
  - Example: lines 1 to 6 of `units/u/tests/audit/a/ATests.swift`: `/// Shows the folder's page.`,
    `/// Then the next one.`, `// clear-clause: a#1.1`, `// clear-needs: app, display`,
    `@Test("a#1.1: the \"page\" shows", .disabled("NOT RUN: needs app"))` and `func pageShowsByHand() {}` → the
    name `a#1.1: the "page" shows`, the file `units/u/tests/audit/a/ATests.swift`, line 3, the function
    `pageShowsByHand`, the needs {app, display}, disabled, and the comment "Shows the folder's page.".
  - Example: a test whose tag comes after a blank line, or just after `// MARK: 1.1` → no comment; with no
    `.disabled(` → not disabled; with no `clear-needs:` line → no needs.

- [1.4] THE Evidence_Reader SHALL read a name, a test's function (1.3) or a name that an oracle or fixture declares
  or that a file's text holds as a whole word (4.1), as a run of letters, numbers and `_`, a test's function
  starting after `func ` and any spaces or tabs that follow it; and SHALL order paths (1.2, 4.1) by their UTF-8
  bytes, as 3.1 orders its lines. A character is one as Unicode groups them, a letter with the marks that combine
  with it, and is a letter when Unicode calls its first code point alphabetic, or a number when it gives that code
  point a numeric type.
  - Must not: take a name in backticks as a test's function.
  - Example: a test whose `func` line reads `func ünïcödeTest()` → the function `ünïcödeTest`; `func name<T>()` →
    `name`; `func`, a space and a tab, then `tabbed()` → `tabbed`; ``func `x`()`` → no function.
  - Example: `func café²Ⅷ()`, its `é` written as `e` then U+0301 → the function `café²Ⅷ`, as U+0301 combines with
    `e`, `²` has a numeric type and `Ⅷ` (U+2167) is alphabetic; in `a`, a space, U+0301 and `b`, the space and
    U+0301 are one character, neither a letter nor a number, so the names are `a` and `b`.
  - Example: `units/u/tests/audit/fixtures/Fixture.swift` declaring `struct FixtureÄ`, and a test file holding
    `FixtureÄ()` → it uses `Fixture.swift`; one holding only `FixtureÄb` → it doesn't.
  - Example: spec `a` with units [u], and a test citing `a#1.1` in each of `units/u/tests/audit/a/Z.swift`,
    `units/u/tests/audit/a-b/Y.swift` and `units/u/tests/audit/a/A.swift` → 1.1's tests from `a-b/Y.swift`, then
    `a/A.swift`, then `a/Z.swift`, as `-` comes before `/` in UTF-8.
  - Decided: 2026-12-08. The CV-11 auditor asked what 1.2's path order and the names of 1.3 and 4.1 mean: text
    order or folder by folder, ASCII or Unicode. This is what the reader of 1.2.2 does; CV-11's answers said the
    backtick rule, which no clause did. CV-13's backward check asked which of Unicode's letters: Swift's
    `Character` reads them so, and the clause names them.

- [1.5] THE Evidence_Reader SHALL give each disabled test (1.3) its steps, what a person checks on the built product:
  when its `.disabled(` holds, as its first argument, a string literal that starts "NOT RUN: needs ", then its needs,
  which end at the first ": " that no parenthesis left open holds, the rest of that string after that ": ", with each
  backslash and the character after it read as that character, as 1.3 reads the name; and none when it holds no such
  string, or no such ": ", or when the rest is empty.
  - Must not: give steps to a test that isn't disabled, or take them from its `@Test` string or its comment.
  - Example: `@Test("a#1.1: the page shows",` and, on the next line, `.disabled("NOT RUN: needs app: open a \"demo\"
    folder: its page shows"))` → the steps `open a "demo" folder: its page shows`.
  - Example: `.disabled("NOT RUN: needs app, display: drag the window to the second display")` → the steps "drag the
    window to the second display"; `.disabled("NOT RUN: needs app (contract gap: the menu can't be read): open the
    menu: its items show")` → the steps "open the menu: its items show"; `.disabled("NOT RUN: needs app")`,
    `.disabled("NOT RUN: needs app: ")`, `.disabled("NOT RUN: needs app (open: it shows")` or `.disabled("flaky")` →
    none; a test with no `.disabled(` → none.
  - Decided: 2026-12-10 (delta CV-16). The owner chose (2026-12-10) that the sheet of a hand check shows the steps to
    take (viewer-window#16.19). The auditor writes them for a person in a NOT RUN test, in the form that
    `clear/roles/auditor-evidence.md` gives one: `.disabled("NOT RUN: needs app: <what a person checks>")`, or with
    what the needs are about in parentheses, such as "needs app (contract gap: …)", which may hold a ": " of their
    own.


### Requirement 2: Records

"The branch" is the `clear-records` branch of the opened folder's git repository, where `clear/bin/clear report` and
`clear/bin/clear approve` write the project's records.

- [2.1] THE Evidence_Reader SHALL read the records from the branch of the repository whose `.git` is in the opened
  folder: a folder, or a file reading `gitdir: <path>` that names the repository's folder (with its `commondir`,
  for a linked worktree). The branch's commit SHALL be the one `refs/heads/clear-records` or `packed-refs` names.
  With no `.git` in the opened folder, or no such branch, the index SHALL say which, and give no reports and no
  approvals.
  - Must not: read a branch of another name, or a repository whose `.git` isn't in the opened folder.
  - Example: a repository whose `.git` folder holds `refs/heads/clear-records` → its records are read.
  - Example: the same after `git pack-refs --all`, the branch then only in `packed-refs` → the same records.
  - Example: a linked worktree made with `git worktree add`, opened → the records of its repository.
  - Example: a folder with no `.git` → "no repository"; a repository with no `clear-records` branch → "no records
    branch".

- [2.2] THE Evidence_Reader SHALL read the branch's files however git stores them: as loose objects, in packs, and
  as deltas within a pack, against a base named by its offset or by its object name. When it can't read them, the
  index SHALL say that the records are unreadable, and why.
  - Example: a repository whose branch holds `a/reports/r1.json`, read before `git gc`, after it, and after
    `git -c repack.useDeltaBaseOffset=false repack -adf` (deltas against bases named by object name) → the same
    report each time.
  - Example: two reports that differ only in one clause's result, packed by `git gc --aggressive` so that
    `git verify-pack -v` shows one stored as a delta of the other → both read, each as written.
  - Example: a repository made with `git init --object-format=sha256` → "unreadable", with a reason naming SHA-256.

- [2.3] THE Evidence_Reader SHALL give each spec its report: of the JSON files in the branch's `<spec>/reports/`,
  the one with the latest `written_at`, with its `verdict` and `written_at`, and, for each of its `clauses` whose
  `id` is a live clause's, that clause's `result` and `notes`: PASS, FAIL, NOT RUN and BACKLOG as such, and any
  other result as written. A spec with no reports, and a clause its report doesn't list, SHALL have none.
  - Example: `a/reports/r1.json`, written at 2026-12-08T10:00:00Z, with 1.1 FAIL, and `a/reports/r2.json`, written
    at 2026-12-08T11:00:00Z, with 1.1 PASS, notes "checked by hand by Sam on 2026-12-08 (needs app)", and 9.9
    PASS → spec `a`'s report is r2's: 1.1 is PASS with those notes, 2.1 has no result, and 9.9, no live clause, is
    left out.
  - Example: a branch with no `b/reports/` → spec `b` has no report.

- [2.4] THE Evidence_Reader SHALL give each spec of Tier 0, 1 or 2 its newest Gate 2 approval: of the JSON files
  `<spec>/approvals/<ticket>/gate2-evidence-<time>.json` on the branch, the one with the latest `at`, with its
  `ticket`, `by`, `at` and `evidence`. A spec with no such file has none. A Tier 3 spec SHALL have none, Gate 2
  being for Tiers 0 to 2, and the index SHALL say that it doesn't apply.
  - Example: `a/approvals/CV-1/gate2-evidence-2026-12-01T100000Z.json` (at 2026-12-01T10:00:00Z),
    `a/approvals/CV-2/gate2-evidence-2026-12-02T100000Z.json` (at 2026-12-02T10:00:00Z) and
    `a/approvals/CV-2/gate1-spec-2026-12-03T100000Z.json` → spec `a`'s Gate 2 approval is CV-2's of
    2026-12-02T10:00:00Z.
  - Example: spec `c`, of Tier 3, with a Gate 2 approval on the branch → "doesn't apply".

- [2.5] THE Evidence_Reader SHALL give each clause of a spec's report (2.3) whose row holds `product_check` as an
  object how its check on the built product stands, as `clear/bin/clear report` writes it (PROC-18): who checked it,
  from `by`, and whom it waits for, from `waits`, each "person", "auditor" or another word, kept as written, or no
  one when it is null, missing or not a string; and the file that holds the auditor's observation of it, from
  `observation`, where that is a string. A clause whose row holds no `product_check` object, as in every report
  written before PROC-18, SHALL have none. Fields it doesn't know SHALL be left out, whatever they hold.
  - Example: the row `{"id": "1.1", "result": "PASS", "notes": "observed by the auditor in 1.5 (11)",
    "product_check": {"by": "auditor", "waits": null, "observation": "specs/a/observed/1.5-11.md", "x": [1]}}` → 1.1
    is PASS with those notes, checked by the auditor, waiting for no one, with the observation
    `specs/a/observed/1.5-11.md`.
  - Example: `"product_check": {"by": null, "waits": "person", "observation": null}` → checked by no one, waiting for
    a person, with no observation; `{"by": "person"}` → checked by a person, waiting for no one; `{"by": "team"}` →
    checked by "team"; `"product_check": 3`, `null` or no `product_check` → none.
  - Decided: 2026-12-10 (delta CV-16). CLEAR 0.5 has a person check on the built product the clauses that a release's
    deltas add or change, and the auditor observe the rest (PROC-16). A report says PASS either way, with the
    command's words in `notes`; PROC-18 gave a tool `product_check`, so that the Evidence list can say which
    (viewer-window#15.19) without reading those words.

### Requirement 3: The evidence fingerprint

- [3.1] THE Evidence_Reader SHALL give each spec its evidence fingerprint, as `clear/bin/clear fingerprint <spec>`
  prints it under `evidence`: of the files under `units/<unit>/tests/audit/`, for each of the spec's units, leaving
  out every folder directly in it but `<spec>`, `oracles` and `fixtures`, and leaving out `.DS_Store` files and
  anything in a `.build` or `xcuserdata` folder, a line `<hash> <path>` for each file, where the hash is the SHA-1,
  in lowercase hexadecimal, of `blob <size in bytes>`, a zero byte, then the file's bytes (as `git hash-object`
  gives it); the lines in the order of their paths' UTF-8 bytes, joined by newlines; then the first 12 lowercase
  hexadecimal digits of the SHA-1 of those lines' UTF-8 bytes. A spec with no such files SHALL have the
  fingerprint `empty`.
  - Example: spec `a` with units [u], and `units/u/tests/audit/a/ATests.swift` holding "import Testing\n",
    `units/u/tests/audit/oracles/AOracle.swift` holding "struct AOracle {}\n" and
    `units/u/tests/audit/fixtures/notes.md` holding "# Notes\n", besides `units/u/tests/audit/b/BTests.swift`,
    `units/u/tests/audit/a/.DS_Store` and `units/u/tests/unit/UTests.swift` → `f255d488f6eb`.
  - Example: then changing one byte of `AOracle.swift` → another fingerprint; changing `BTests.swift`,
    `UTests.swift` or `.DS_Store` instead → `f255d488f6eb` still.
  - Example: a spec whose units have no `tests/audit/` folder → `empty`.

- [3.2] THE Evidence_Reader SHALL say whether a spec's Gate 2 approval (2.4) is current, its `evidence` being the
  spec's evidence fingerprint (3.1), or has lapsed, as any later edit to the evidence lapses it.
  - Example: an approval recording `f255d488f6eb`, with the files of 3.1's first Example → current; after one byte
    of `ATests.swift` changes → lapsed.
  - Example: the same approval after `specs/a/findings/CV-1.md` changes → current, as findings are outside the
    evidence fingerprint.

### Requirement 4: Evidence files

- [4.1] WHEN asked for an evidence file, THE Evidence_Reader SHALL give its text, and the files it uses: those in
  the `oracles` and `fixtures` folders of the same `units/<unit>/tests/audit/` folder, itself left out, that declare
  a name its text holds as a whole word, in path order. A Swift file declares a name on each line that isn't
  indented and reads, after any attributes (words starting `@`) and modifiers, `struct`, `class`, `enum`, `actor`,
  `protocol`, `typealias`, `func`, `let` or `var`, then the name.
  - Must not: count a name that is part of a longer one, or a declaration on an indented line; give a file outside
    `units/<unit>/tests/audit/`.
  - Example: `units/u/tests/audit/oracles/AOracle.swift` declaring `struct AOracle` and, indented, `func helper()`;
    `units/u/tests/audit/fixtures/AFixture.swift` declaring `@MainActor final class AFixture`; and
    `units/u/tests/audit/a/ATests.swift` holding `AOracle.expected(helper())` and `AFixtureLater` → `ATests.swift`
    uses `units/u/tests/audit/oracles/AOracle.swift` only.
  - Example: `AOracle` declared in `units/v/tests/audit/oracles/VOracle.swift`, another unit's → not used by
    `ATests.swift`.
  - Example: asking for `units/u/tests/audit/a/Gone.swift`, which doesn't exist → the error "can't read"; asking
    for `README.md` → the error "not an evidence file".

### Requirement 5: Reading only

- [5.1] THE Evidence_Reader SHALL only read files: it SHALL run no program, git included, and SHALL write nothing
  in the opened folder or its repository.
  - Example: building the index of a repository with a `clear-records` branch, and reading each evidence file →
    every file in the folder and its `.git`, and their modification dates, are as they were.
  - Decided: 2026-12-08. CLEARView runs in the App Sandbox, where it can't rely on running git, so it reads git's
    own files; and it is a viewer, so it never writes.

### Requirement 6: The remaining tasks list

`clear/bin/clear todo` writes to `clear/todo.json` what remains to be done in the project: for the person, the
approvals, hand checks and process deltas to sign; for an agent, the reports, observations, findings and clauses
without evidence. It works them out from the files and the records as `clear/bin/clear status` and `check-pr` do
(PROC-9), and records what it read. The reader only reads the file: it works out no task.

- [6.1] SUPERSEDED by 6.5 on 2026-12-10 (delta CV-16)

- [6.2] THE Evidence_Reader SHALL say whether the list (6.1) is out of date. It is when the file has no `inputs`
  object, or one without a `paths` array of strings, a `fingerprint` string and a `refs` object whose values are
  strings or null, as `clear/bin/clear todo` writes them; when the fingerprint of the files its `inputs.paths` name
  differs from its `inputs.fingerprint`; or when a branch named in its `inputs.refs` names another commit than the one
  recorded there, compared as written, no commit where one is recorded, or a commit where null is. The fingerprint
  SHALL be worked out as 3.1 works one out, over each file that is a path of `inputs.paths` or is under one that is a
  folder, each file once, leaving out `.DS_Store` files and anything in a `.build` or `xcuserdata` folder, and `empty`
  with no such file. A branch SHALL be read as 2.1 reads `clear-records`, from `refs/heads/<name>` or `packed-refs`;
  one that can't be read names no commit.
  - Example: a list whose `inputs` are `{"paths": ["specs", "units/u", "clear/VERSION"], "fingerprint": <the
    fingerprint of those files as they are>, "refs": {"main": <the commit that main names>, "clear-records":
    null}}`, in a repository with no `clear-records` branch → not out of date.
  - Example: then, each on its own: one byte of `specs/a/requirements.md` changing, a file added under `units/u`,
    `clear/VERSION` removed, `main` moved to another commit, or a `clear-records` branch made → out of date.
  - Example: then `units/u/.build/x` or `specs/a/.DS_Store` changing, or a file added under `units/v` → not out of
    date.
  - Example: then, each on its own: `paths` holding the number 1 as well, no `refs`, `"refs": []`, `"main": 1` in
    `refs`, or `main`'s commit recorded in capitals → out of date.
  - Decided: 2026-12-08. The list is as fresh as the last `clear/bin/clear todo`. The command records what it read,
    so that the reader can say when the list may no longer hold without working out a task. A Swift or Xcode
    update, which `clear/bin/clear status` sees, isn't seen here until the command runs again.

- [6.3] SUPERSEDED by 6.6 on 2026-12-22 (delta CV-26)
- [6.4] WHEN asked whether a folder holds a git repository, THE Evidence_Reader SHALL say that it does when the
  folder holds `.git`, as a folder or as a file (a linked worktree's, 2.1), and that it doesn't when it holds no
  `.git`.
  - Must not: look for `.git` anywhere but in the folder itself, such as in a folder around it.
  - Example: a folder holding a `.git` folder → it holds one; a linked worktree made with `git worktree add`, whose
    `.git` is a file → it holds one; a folder holding no `.git` → it doesn't, even inside a folder that holds one.
  - Decided: 2026-12-09 (delta CV-14). A project downloaded from GitHub as a ZIP holds no `.git`, and there
    `clear/bin/clear` stops at once, as it first asks git for the repository's top folder. The viewer asks before it
    reads the list or runs anything (viewer-window#16.16), as 2.1 looks for `.git` before reading records.

- [6.5] WHEN asked for the remaining tasks list of a CLEAR project, THE Evidence_Reader SHALL read the folder's
  `clear/todo.json` as UTF-8 JSON and give its `written_at` and its `tasks`, in the file's order, each with its `id`,
  `for`, `kind`, `what` and `why`, and its `subject`, `spec`, `ticket`, `clause`, `path` and `command` where it holds
  them as strings. `for` is "person" or "agent"; `kind` is "gate1", "gate2", "handcheck", "process", "report",
  "observe", "findings", "backlog", or another kind, kept as written. With no `clear/todo.json`, it SHALL give no
  list; in a folder that isn't a CLEAR project, it SHALL say so, as for the index (1.1); and it SHALL say that the
  list can't be read, and why, when the file can't be read or isn't JSON, nests arrays and objects more than 100
  deep, its `format` isn't the number 1, however JSON writes it, it has no `written_at` string or no `tasks` array, a
  task has no `id`, `for`, `kind`, `what` or `why` string, a task's `for` is another word, or two tasks have the same
  `id`. Where an object gives a name twice, the later value SHALL count. Fields it doesn't know, in the file, in a
  task or in an action (6.3), SHALL be left out, whatever they hold.
  - Must not: add, leave out, reorder or change a task, or work one out from the project's files.
  - Example: `{"format": 1, "written_at": "2026-12-08T21:04:05Z", "tasks": [{"id": "gate1 CV-1 a spec", "for":
    "person", "kind": "gate1", "spec": "a", "ticket": "CV-1", "path": "specs/a/deltas/CV-1-add.md", "what": "Gate 1
    for CV-1 (a), as spec", "subject": "CV-1 (a), as spec", "why": "No Gate 1 approval as spec", "command":
    "clear/bin/clear approve CV-1 --spec a --as spec --gate 1"}, {"id": "report a", "for": "agent", "kind": "report",
    "spec": "a", "clause": null, "subject": 7, "what": "A report for a", "why": "Changed since its report:
    evidence"}]}` → written at "2026-12-08T21:04:05Z", with two tasks: "gate1 CV-1 a spec", for the person, of kind
    gate1, with the subject "CV-1 (a), as spec", spec `a`, ticket CV-1, that path and that command, and no clause;
    then "report a", for an agent, of kind report, with spec `a`, and no subject, ticket, clause, path or command.
  - Example: a task whose `kind` is "lint" → its kind is "lint", as written.
  - Example: no `clear/todo.json` → no list. The text `{` → can't be read, with a reason; `{"format": 2,
    "written_at": "x", "tasks": []}` → can't be read, with a reason naming format 2; a task whose `for` is "team", or
    two tasks whose `id` is "a" → can't be read.
  - Example: `{"format": 1.0, …}` or `{"format": 1e0, …}` → read as format 1; a list with the member `"x"` holding 99
    arrays one inside another → read; with 100 → can't be read, with a reason; a task giving `"what"` twice, as "a"
    then "b" → its what is "b".
  - Example: `{"format": 1, "written_at": "x", "tasks": [{"id": "observe a#1.1", "for": "agent", "kind": "observe",
    "spec": "a", "clause": "1.1", "path": "specs/a/observed/1.4.2-10.md", "what": "Observation of a#1.1", "why": "Not
    observed yet", "seen": {"x": [1, null]}}], "next": ["y"]}` → one task, "observe a#1.1", for an agent, of kind
    observe, with spec `a`, clause 1.1 and that path, and nothing of `seen` or `next`.
  - Decided: 2026-12-08. The owner proposed (2026-12-08) a list of what is waiting on the person, taken from `clear`,
    so that the app can never disagree with `check-pr`; and chose (2026-12-08) that `clear` writes the list to a file
    that the app shows, as the app then ran no program (5.1). Having turned the sandbox off, the app also runs
    `clear/bin/clear todo` to bring the file up to date (Requirement 7, viewer-window#16.9); the reader still only
    reads the file. The owner asked (2026-12-09) for the Tasks list to show each task under a section for its kind,
    naming only what it is about (viewer-window#16.1, #16.2): its `subject`, which `clear todo` writes (PROC-9).
    2026-12-10 (delta CV-16): CLEAR 0.5 adds the kind `observe`, a check that the auditor makes on the built product
    (PROC-16), which the Tasks list shows in a section of its own (viewer-window#16.20), and has a reader leave out
    the fields it doesn't know, as new ones may come under the same format number.

- [6.6] THE Evidence_Reader SHALL give each task of the list (6.1) its `actions`, in the file's order: each with its
  `action`, which is "approve", "pass", "fail", "renew", "sign", "run", or another action, kept as written; its
  `args`, the arguments that `clear/bin/clear` takes to carry it out; its `note`, where it holds one as a string: the
  text that the person's note starts as, which goes after the arguments; and its `times`: true where it holds
  `"times": true`, and false otherwise. A task with no `actions` has none. It SHALL say that the list can't be read
  when a task's `actions` isn't an array, or one of them has no `action` string or no `args` array of strings.
  - Must not: add, leave out, reorder or change an action or one of its arguments.
  - Example: a task holding `"actions": [{"action": "pass", "args": ["handcheck", "a#1.1", "--result", "pass",
    "--note"], "note": "Checked by hand in the running app"}, {"action": "fail", "args": ["handcheck", "a#1.1",
    "--result", "fail", "--note"], "note": ""}]` → two actions: pass, with those five arguments and the note
    "Checked by hand in the running app"; then fail, with its five arguments and the note "".
  - Example: the same two actions each holding `"times": true` → each with `times` true; without it, false.
  - Example: `{"action": "renew", "args": ["renew", "a", "--finding", "specs/a/findings/CV-1.md"]}` → renew, with
    those four arguments, no note, and `times` false.
  - Example: `{"action": "approve", "args": ["approve", "CV-1", "--spec", "a", "--as", "spec", "--gate", "1"]}` →
    approve, with those eight arguments and no note; with `"times": "yes"`, `"times": 1` or `"times": false` →
    `times` false; `{"action": "lint", "args": []}` → the action "lint", as
    written, with no arguments.
  - Example: `"actions": {}`, `"actions": null`, an action with no `args`, or one whose `args` holds the number 1 →
    can't be read.
  - Decided: 2026-12-08 (delta CV-12). Each project holds its own copy of `clear`, so the list says how to carry
    out each task, and the app runs what it says (Requirement 7), not a command line of its own.
  - Decided: 2026-12-22 (delta CV-26). CLEAR 0.8 names `renew` among the actions a tool may offer, and a hand check's
    pass and fail have `times`: the command then takes `--shown` and `--answered` (PROC-24, PROC-26). A `times` that
    isn't true is false, not a list that can't be read, as a reader ignores what it doesn't know.
### Requirement 7: Running clear

The viewer can bring the list up to date, and carry out a task the person checks off, by running the project's own
`clear/bin/clear` (PROC-9). That is a script in the project, so it runs only in a folder the person allows: the
Clear_Runner keeps those folders, and runs nothing but that script, with the arguments it is given.

- [7.1] THE Clear_Runner SHALL say whether a folder is allowed, and SHALL allow it or stop allowing it when asked,
  keeping the allowed folders in the user defaults it was made with, under the key `ClearAllowedFolders`, as their
  paths with links resolved and no `/` at the end, so that a runner made later with the same defaults allows the
  same folders. A folder SHALL be allowed only once it has been allowed and not since stopped.
  - Must not: allow a folder inside or around an allowed one, or one whose path only starts the same.
  - Example: a runner made with empty defaults: `/tmp/P` → not allowed; allowing it → allowed; a new runner made
    with the same defaults → `/tmp/P` allowed, and `/tmp/P/sub`, `/tmp` and `/tmp/P2` not; stopping it → not
    allowed, for both runners.
  - Example: `/tmp/L`, a link to `/tmp/P`: allowing `/tmp/L` → `/tmp/P` is allowed, and `ClearAllowedFolders`
    holds "/private/tmp/P".
  - Decided: 2026-12-08 (delta CV-12). The owner chose (2026-12-08) to turn off the App Sandbox (viewer-window#7.7)
    so that the app can run `clear` itself. A project's `clear/bin/clear` is the project's code, so the person
    allows it once for each project they trust, as editors ask before running a folder's own scripts.

- [7.2] WHEN asked to run `clear` with some arguments in a folder, THE Clear_Runner SHALL, only when the folder is
  allowed (7.1) and holds `clear/bin/clear` as a file, with neither it nor the folders `clear` and `clear/bin` a
  link, run that file as a program, with exactly those arguments, the folder as its working folder, the app's
  environment, no input, none of the app's other open files, and every signal at its default action and unblocked;
  wait for it to end; and give its exit status, or 128 plus the number of the signal that ended it, or 255 when how
  it ended can't be learned, and its output: what it wrote to its standard output and standard error together, in
  the order written, as UTF-8 text, with each maximal invalid sequence read as one U+FFFD, as Swift's
  `String(decoding:as:)` reads it (project-files#5.2). Otherwise it SHALL run nothing, and say why: the folder isn't
  allowed, it holds no such file, or the file couldn't be started.
  - Must not: run any other program; run the file through a shell; join, split or change an argument.
  - Example: `/tmp/P`, allowed, holding `clear/bin/clear`, a script that writes each argument on a line of its own,
    then "err" to standard error, and exits with 3: running ["a b", "--x", "$HOME", ""] → the status 3, and the
    output "a b\n--x\n$HOME\n\nerr\n".
  - Example: the same folder not allowed → nothing runs, and it says the folder isn't allowed; an allowed folder
    with no `clear/bin/clear`, where it is a link to another script, or where `clear` or `clear/bin` is a link to a
    folder holding one → nothing runs, and it says there is no such file.
  - Example: a script that writes the bytes 0x61 0xFF 0x62 → the output "a\u{FFFD}b"; 0x61 0xE2 0x9C 0x62, a
    sequence cut off → "a\u{FFFD}b".
  - Example: a script that ends itself with `kill -TERM $$` → the status 143.
  - Example: with a file that the app holds open, a script that writes to its descriptor → the write fails, and the
    file is as it was; with SIGINT ignored in the app, a script that sends itself SIGINT → the status 130.

- [7.3] WHEN the task that asked for a run is cancelled while `clear` runs, THE Clear_Runner SHALL stop it, with the
  programs it started: send its process group SIGTERM, and SIGKILL if it hasn't ended 5 seconds later; and then,
  once they have all ended, or 5 seconds after SIGKILL, say that the run was stopped.
  - Must not: leave a program it started running once it says the run was stopped, but one that the system still
    holds 5 seconds after SIGKILL.
  - Example: a script that starts `sleep 60` and waits for it; cancelling the task 1 second in → the run ends within
    2 seconds, saying that it was stopped, and neither the script nor `sleep` still runs.
  - Decided: 2026-12-08 (CV-12's backward check). SIGKILL can't be caught or ignored, so a program still there 5
    seconds after it is held in the system, as in a wait on a disk that doesn't answer, and runs none of its own
    code; the runner then says the run was stopped rather than wait without end.

### Requirement 8: What the command can do

A tool asks a project's command what it can do before it relies on it (CLEAR 0.5): `clear/bin/clear capabilities`
prints, as JSON with a format number, the CLEAR version, the command's version, and the subcommands and checks it
has. The viewer runs it with the Clear_Runner (Requirement 7, viewer-window#16.17); the reader only reads what it
printed. A command from before CLEAR 0.5 has no `capabilities`.

- [8.1] WHEN given the exit status and the output of a run of `clear/bin/clear capabilities` (7.2), THE
  Evidence_Reader SHALL say what the command lists: when the status is 0 and the output, read as JSON, is an object
  whose `format` is the number 1, however JSON writes it, and whose `subcommands` is an array of strings, those
  strings, each as written, in their order. It SHALL say that the command lists nothing when the status isn't 0, as
  for a command that has no `capabilities`; and that what it lists can't be read, and why, when the status is 0 and
  the output isn't such an object, its `format` is another number, or it nests arrays and objects more than 100 deep.
  Fields it doesn't know SHALL be left out, whatever they hold.
  - Must not: read the command's help text or version numbers, or take as a subcommand anything but a string of
    `subcommands`.
  - Example: the status 0 and `{"format": 1, "clear": "0.5", "command": "0.5.0", "subcommands": ["status", "todo",
    "worktree auditor"], "checks": ["clear/ids"], "report_only": []}` → the subcommands "status", "todo" and
    "worktree auditor", in that order.
  - Example: the status 2 and the output "clear: error: argument command: invalid choice: 'capabilities'" → it lists
    nothing; the status 0 and `{"format": 2, "subcommands": ["todo"]}` → can't be read, with a reason naming format
    2; `{"format": 1, "subcommands": ["todo", 1]}`, `{"format": 1}`, `[]` or the text "todo" → can't be read, with a
    reason.
  - Example: `{"format": 1.0, "subcommands": []}` or `{"format": 1e0, "subcommands": []}` → no subcommands, as format
    1; an object whose member `"x"` holds 99 arrays one inside another → read; with 100 → can't be read.
  - Decided: 2026-12-10 (delta CV-16). In CLEAR 0.5 a tool runs `clear capabilities` and uses only what it lists; for
    anything missing it says which subcommand the project's command lacks, and carries on with the rest; and it never
    reads the help text or compares version numbers. A command whose `capabilities` doesn't succeed is taken as one
    from before 0.5: the owner chose (2026-12-10) that the viewer then runs it as before, with a note
    (viewer-window#16.17).

### Requirement 9: The repository's worktrees

A git repository has one main checkout and any number of linked worktrees, made with `git worktree add`: each a
folder of its own, with a branch of its own checked out. Agents work in linked worktrees, often in hidden folders with
made-up names, such as `.claude/worktrees/<name>`. The reader lists a repository's checkouts from the files git keeps
(5.1), for the viewer to show and open (viewer-window, Requirement 18).

"The repository's folder" is the one 2.1 reads: the `.git` in the folder asked about, when that is a folder; or, when
it is a file reading `gitdir: <path>`, the folder that path names, or the folder that this one's `commondir` file
names, where it holds one, as a linked worktree's does. A path in one of git's files that doesn't start with `/` is
read from the folder that holds the file. A folder's path is given as these files give it, with `.` and `..` worked
out and no `/` at its end; two paths that differ only in links name one folder (`clear/environment.md`).

- [9.1] WHEN asked for the worktrees of a folder, THE Evidence_Reader SHALL list the checkouts of the repository
  whose `.git` is in that folder: its main checkout first, then its linked worktrees in the order of their folders'
  paths' UTF-8 bytes (1.4), each with its folder, whether it is the main checkout, whether it is the folder asked
  about, and whether it is missing. The main checkout is the folder that holds the repository's folder, when that is
  named `.git`; or the folder asked about, when its `.git` is a file that names the repository's folder itself; and
  there is none otherwise, as in a bare repository. A linked worktree is each folder `worktrees/<name>` of the
  repository's folder that holds a `gitdir` file: its folder is the one that holds the path on that file's first
  line, and it is missing when nothing is at that path. The folder asked about is the main checkout when its `.git`
  is the repository's folder or names it, and otherwise the linked worktree whose `worktrees/<name>` its `.git`
  names. With no `.git` in the folder asked about, or one that is neither such a folder nor such a file, it SHALL
  list none.
  - A `gitdir` file whose first line is empty names no folder, and its `worktrees/<name>` isn't listed. Of the
    folders of `worktrees` that name one folder, the first by its name's UTF-8 bytes is the one listed, and one
    that names the main checkout's folder isn't listed. A `.git` file whose path names no folder is no such file.
  - Must not: look for `.git` in a folder around the one asked about (6.4); list a folder of `worktrees` that holds
    no `gitdir` file, or one folder twice; run git, or write anything (5.1).
  - Example: `/tmp/P`, a repository on the branch `main` with one commit, after `git worktree add ../P-fix -b fix`
    and `git worktree add --detach .claude/worktrees/tidy-1a2b` there: asked about `/tmp/P` → three, none missing:
    `/tmp/P`, the main checkout and the folder asked about; then `/tmp/P-fix`; then
    `/tmp/P/.claude/worktrees/tidy-1a2b`, as `-` comes before `/` in UTF-8. Asked about `/tmp/P-fix` → the same
    three, with `/tmp/P-fix` the folder asked about, and `/tmp/P` still the main checkout.
  - Example: then `/tmp/P-fix` moved to the Trash → the same three, with `/tmp/P-fix` missing; then
    `git worktree prune` in `/tmp/P` → `/tmp/P` and `/tmp/P/.claude/worktrees/tidy-1a2b` only.
  - Example: `/tmp/Q`, a repository with no linked worktree → one: `/tmp/Q`, the main checkout and the folder asked
    about. A folder with no `.git`, or `/tmp/P/docs`, a folder inside a checkout → none.
  - Example: `/tmp/B.git`, made with `git clone --bare /tmp/P /tmp/B.git`, after
    `git -C /tmp/B.git worktree add ../B-main main`: asked about `/tmp/B-main` → one: `/tmp/B-main`, the folder asked
    about, and no main checkout.
  - Example: `/tmp/P/.git/worktrees/W`, whose `gitdir` file reads `../../../../W/.git`, as
    `git worktree add --relative-paths` writes it → the folder `/tmp/W`; `/tmp/P/.git/worktrees/x`, holding only a
    `HEAD` file → not listed.
  - Example: 9.1's `/tmp/P`, with `/tmp/P/.git/worktrees/e`, whose `gitdir` file is empty or only a line break →
    not listed; with `worktrees/a` and `worktrees/b`, whose `gitdir` files both read `/tmp/W/.git`, and whose
    `HEAD` files name the branches `a` and `b` → `/tmp/W` once, on the branch `a`; with `worktrees/m`, whose
    `gitdir` file reads `/tmp/P/.git` → `/tmp/P` once, the main checkout, with the main checkout's `HEAD`.
  - Example: `/tmp/P-fix` with its `.git` file deleted and the folder left → listed, and missing. A folder whose
    `.git` is a file reading `gitdir: /tmp/nowhere`, where nothing is → none.

- [9.2] THE Evidence_Reader SHALL give each worktree (9.1) what it has checked out, from the first line of its `HEAD`
  file, without the white space at its ends: the `HEAD` of the repository's folder for the main checkout, and of
  `worktrees/<name>` for a linked worktree. It is a branch, when the line reads `ref: <ref>`: named by the ref
  without `refs/heads/` at its start, or by the whole ref when it starts otherwise. It is a commit, when the line
  is 40 or 64 hexadecimal digits, as git leaves `HEAD` when no branch is checked out: named by its first 7 digits.
  And it is unknown when there is no such file, or its first line is neither.
  - The ref is what follows `ref:` without the spaces and tabs at its ends, with or without a space after the
    colon, as git reads the line; with nothing left, the line is neither. A hexadecimal digit is `0` to `9`, `a`
    to `f` or `A` to `F`, and a commit's 7 digits are given as the file writes them.
  - Must not: read the commit a branch names, or say whether the branch exists.
  - Example: a `HEAD` reading `ref: refs/heads/clear-batch-3` and a line break → the branch `clear-batch-3`;
    `ref: refs/heads/claude/tidy-1a2b` → the branch `claude/tidy-1a2b`; `ref: refs/remotes/origin/main` → the
    branch `refs/remotes/origin/main`.
  - Example: `1a2b3c4d5e6f708192a3b4c5d6e7f8091a2b3c4d` → the commit `1a2b3c4`; an empty `HEAD`, one reading
    `hello`, one of 39 hexadecimal digits, or none → unknown.
  - Example: `ref:refs/heads/main` → the branch `main`; `ref:` or `ref: ` and nothing more → unknown;
    `1A2B3C4D5E6F708192A3B4C5D6E7F8091A2B3C4D` → the commit `1A2B3C4`.
  - Example: 9.1's `/tmp/P` → `/tmp/P` has the branch `main`, `/tmp/P-fix` the branch `fix`, and
    `/tmp/P/.claude/worktrees/tidy-1a2b` the commit that `git rev-parse --short=7 HEAD` prints there. A repository
    just made with `git init -b main`, with no commit yet → the branch `main`.

- [9.3] THE Evidence_Reader SHALL say of each checkout it lists (9.1) whether its folder is a CLEAR project: whether
  it holds the file `clear/rules.md`. A missing checkout is not one.
  - Must not: read the file; say so of a folder in which `clear/rules.md` is a folder.
  - Example: 9.1's `/tmp/P`, with `clear/rules.md` committed on `main` after `/tmp/P-fix` was made, and so not in
    `/tmp/P-fix` → `/tmp/P` is a CLEAR project, and `/tmp/P-fix` is not; once a file `/tmp/P-fix/clear/rules.md`
    is written, committed or not → both are.
  - Example: a checkout in which `clear/rules.md` is a folder → not one; a worktree whose branch holds
    `clear/rules.md` and whose folder was then removed, so that it is missing → not one.
