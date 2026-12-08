---
kind: add
clauses: { add: ["1.4"] }
ticket: CV-13
tier: 2
emergency: false
visible: false
---
Why: part of CLEARView 1.3 (7), as the owner chose (2026-12-08). The CV-11 auditor asked what the path order of 1.2
and 4.1 and the names of 1.3 and 4.1 mean: text order or folder by folder, ASCII or Unicode; and CV-11's backward
check answers said that a test whose `func` name is in backticks has no function, which no clause says. 1.4 states
what the reader of 1.2.2 already does. It is a new clause rather than a supersede of 1.2, 1.3 and 4.1, so their
tests keep their tags and their approvals stand.

Contract: no change.

Expected radius: evidence (spec; evidence, the auditor's tests for 1.4; and `clear-implements` tags for 1.4 in the
files that do it: `SpecText.swift`, `AuditTests.swift`, `EvidenceUses.swift`, `ProjectFolder.swift` and
`EvidenceReader.swift`). No behaviour changes.

Open questions for Gate 1:
- A Swift name may also hold characters that are neither letters nor numbers, such as emoji: a name read by 1.4
  ends before them, so `func test🙂()` reads as the function `test`. No name in this project holds one.
- A tab-indented clause line (CV-11's backward check) is left out: the reader follows 1.1, spaces only, while the
  command's pattern also takes a tab. No spec here indents a clause with a tab.

Gate 1 again: after the approvals of 2026-12-08 18:41, the auditor's tests found that the reader takes a test's
function after `func ` and any spaces or tabs, as 1.2.2's does, where 1.4 named no tabs. 1.4 now says so, with an
Example, and, with the backward check's answer below, names the Unicode properties it reads, so Gate 1 is given
again. One of the auditor's first examples of path order needed `Z.swift` and `z.swift`
in one folder, which this Mac's volume can't hold, as it ignores case in file names: `clear/environment.md` now
says so (PROC-8), and the test uses other names.

The evidence auditor's questions, answered (2026-12-08):
- Combining marks: Swift reads a letter and the combining marks after it as one character, which counts as a
  letter, so a name keeps a decomposed é (e, then U+0301).
- Files in subfolders of `oracles` and `fixtures` (4.1): outside CV-13, which leaves 4.1 as it is. No unit here
  has such a subfolder.

Backward check (`findings/CV-13.md`), answered (2026-12-08):
- No flags. Noted: the three sorts by bytes would each hide another's removal; the order 1.4 asks for holds either
  way.
- Open, what "any character that Unicode counts as one" means: taken. 1.4 now names Unicode's properties as Swift's
  `Character` reads them: a character is a letter with the marks that combine with it; it is a letter when its
  first code point is alphabetic, which takes in Ⅷ, and a number when that code point has a numeric type, which
  takes in ² and ½. An Example shows a combining mark in a name and one after a space; the auditor adds its tests.
- Open, 1.1's order for two spec folders of the same name: outside CV-13. 1.1 doesn't say which of two such
  folders is the spec; the reader takes the later, folder by folder, as `clear/bin/clear`'s `spec_dirs` does, and
  no project here has two. A later ticket can give it a clause.
- Open, a tab-indented clause line and names with emoji: untested, as the delta's questions said. A `func` line
  holding a carriage return or U+2028 is two lines, to the reader and to `clear/bin/clear`, which splits lines with
  Python's `splitlines`; no test file here holds one.
