---
clear: 0.3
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
the evidence. The viewer shows it (viewer-window, Requirement 15).

"A CLEAR project" is a folder holding the file `clear/rules.md`. "A spec" is a folder anywhere under its `specs`
folder that holds a `requirements.md`, named by the folder's name, as `clear/bin/clear` names it. Paths are relative
to the opened folder, with `/` between names. "An evidence file" is a file under a `units/<unit>/tests/audit/`
folder. Where a clause says "as `clear/bin/clear`", it means CLEAR 0.3's command, as this project holds it.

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
