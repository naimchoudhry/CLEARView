---
kind: add
clauses: { add: ["6.4"] }
ticket: CV-14
tier: 2
emergency: false
visible: false
---
Why: part of CLEARView 1.4.1 (9), as the owner chose (2026-12-09). On another Mac, the owner opened a copy of this
project downloaded from GitHub as a ZIP, which holds no `.git`. There `clear/bin/clear` stops at once, as it first
asks git for the repository's top folder, so the Tasks list can't be brought up to date, and the viewer kept trying
(viewer-window CV-14-supersede). 6.4 lets the viewer ask whether the opened folder holds a git repository before it
reads the list or runs anything, looking for `.git` where 2.1 looks for it before reading records.

Contract: `EvidenceReading` gains `holdsRepository(_:)`, async, giving a `Bool` (6.4).

Expected radius: evidence (spec; the reader, `EvidenceReader.swift`, and the auditor's tests for 6.4);
viewer-window, which asks it (viewer-window#16.16), and its fake evidence reader, which the auditor gives the new
member. No other behaviour changes.

Backward check (`findings/CV-14.md`), answered (2026-12-09): no FLAG. Open, a `.git` that is a link, or that holds
no usable repository: 6.4 looks for `.git` as 2.1 does, and no further. A link counts as what it points to, and one
that points nowhere as no `.git`; a `.git` that names no repository counts as one, and there `clear/bin/clear`
says what is wrong, in viewer-window#16.9's alert, once (viewer-window#16.16).
