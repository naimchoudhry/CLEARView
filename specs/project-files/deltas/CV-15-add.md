---
kind: add
clauses: { add: ["8.10", "8.11"] }
ticket: CV-15
tier: 2
emergency: false
visible: false
---
Why: part of CLEARView 1.4.2 (10), as the owner chose (2026-12-09; viewer-window CV-15-add). Markdown Studio's MS-3 (9
December 2026, not yet committed there) found that ICU, under `NSRegularExpression`, can go on matching for ever: it
never returned from `^+?é` (a lazy repeat of the line anchor, then an element that fails) against any non-empty text
tried, and `(a+)+b` doubles its time with each further "a" (its `clear/environment.md`, Regular expressions). The owner
asked the same day whether it applies here, and then for a draft porting Markdown Studio's 5-second limit to the
project search. It applies in part: the Project_Searcher matches each line with `NSRegularExpression` and the query as
typed (8.4). The search runs off the main actor, so the window doesn't freeze as Markdown Studio's did, but a probe of
9 December 2026, searching as the Project_Searcher does, found:
- A search stuck in such a match never finishes, and cancelling its task doesn't stop it: the searcher looks for
  cancellation between files and lines, never inside a line's match, so 8.8 doesn't hold there. It keeps a thread
  of the shared pool, and a processor, until the app quits.
- The viewer searches as the query is typed (viewer-window#12.4), so each keystroke that leaves the query runaway
  strands another. With 13 stuck, other work off the main actor still ran; with 14, the number of processors of the
  Mac it ran on, it stopped. In CLEARView that is reading and scanning files, the Evidence and Tasks sections,
  `clear/bin/clear` runs, and every later search.

This delta adds:
- 8.10: WHILE Regular Expression is on, a search that has been matching one line for 5 seconds stops, and throws a
  new `.tooSlow`, as find-replace#9.15 does in Markdown Studio. The results found before it stopped aren't
  returned.
- 8.11: a search whose task is cancelled stops within a second, also in the middle of a line's match, and throws
  `.cancelled`. 8.8 already asks it to stop; 8.11 says when, and is the clause its regression test cites with 8.8.

The spec's front matter moves to `clear: 0.4` (PROC-11), from `clear: 1.3`, a number from before CLEAR was
renumbered on 6 December 2026: a spec's `clear:` line moves with its next delta.

Contract: `ProjectSearchError` gains `tooSlow` (8.10), and the doc comment of `cancelled` cites 8.11 as well as 8.8.
No entry point changes, so the auditor sandbox's stubs need none.

Not small: the contract gains a case, so Gate 1 and Gate 2 are taken in order, not in one sitting.

Expected radius: project-files (the contract's `ProjectSearchError`; the searcher, `ProjectSearcher.swift`; the
auditor's tests for 8.10 and 8.11, and a regression test citing 8.8 and 8.11). Its one consumer, viewer-window,
shows the new error (viewer-window CV-15-add, 12.13). No consumer switches over `ProjectSearchError`'s cases; the
fake searcher in viewer-window's evidence may need a way to throw `.tooSlow`, which is the auditor's. project-files
has no hand checks.

Open questions for Gate 1:
- What the 5 seconds count: one line's match, as drafted, or the whole search. Markdown Studio's limit counts one
  call over the whole document; here each line is matched on its own (8.4), and an ordinary line takes far less
  than a second, so 5 seconds on one line can only be a runaway match, where a limit on the whole search could stop
  a slow but finite search of a large project. A query that is slow on every line, but never for 5 seconds on one,
  still runs to the end; with 8.11, it stops as soon as a newer search starts.
- 5 seconds, as in Markdown Studio, though one line's match could be stopped sooner, a second say, for an answer
  sooner.
- The 5 seconds are measured at ICU's progress callbacks, about every 60 µs during a runaway match (Markdown Studio's
  `clear/environment.md`), as in MS-3: a query that spent long inside one step of ICU's, with no callback, would run
  on. MS-3's backward check left the same open.
- MS-3 isn't committed in Markdown Studio yet. If its clauses change before it is, this port may follow them.

The auditor's first round asked (2026-12-09):
- 8.10's fourth Example: a line of exactly a million characters, "abcdefghij " over and over, holds 90,909 matches
  of "a\\w+", not 90,910, as the last "a" has nothing after it. The Example now gives the line as "abcdefghij "
  90,910 times, 1,000,010 characters, with the 90,910 matches the probe counted.
- 8.10's Decided line cited `clear/environment.md` for ICU's runaway matches, but only Markdown Studio's holds them.
  It now cites the probes, and this delta names whose file it means. The Examples give what the tests rely on.
- The auditor reads "about 5 seconds" as 4.5 to 8 seconds and "within a second" as at most 1 second: taken.
- Left to review, as the contract can't show them: whether a file is read once the search is cancelled (8.11's
  Must not), which the tests read from `.cancelled` coming within a second; and a search slow on every line but
  never for 5 seconds on one, which can't be built to take the same time on every Mac, so no test shows that such
  a search runs on (the Open question above on a limit per line).
- The search fuzz (`searchFuzz`, 8.1 to 8.7) draws `^`, `+`, `?` and `é`, so a run can make a query that runs away,
  such as `^+?é` with Regular Expression on. Since 8.10 that query throws `.tooSlow` after 5 seconds, a right
  answer, but the fuzz's oracle allows only `.invalidPattern`, and its seed changes with each run. That is a fault
  of the oracle, fixed in the evidence (`clear/rules.md`, property tests): the auditor's.

Backward check (`findings/CV-15.md`), answered (2026-12-09):
- FLAG, evidence weaker than clause (each of 8.10's tests has one runaway line, so a limit per search or per file
  would pass them too): taken. What the first round left to review can be built after all, by measuring first, as
  `clear/rules.md` asks of a test that measures: the auditor adds a test whose lines each take part of the 5 seconds,
  a second or so as measured in the same run, and more than 5 seconds in all, and which ends with its results and no
  `.tooSlow`.
- FLAG, evidence weaker than clause (the fuzz takes `.tooSlow` for any query with Regular Expression on, stops
  searching such queries after 6 of them, and cites 8.10): taken in part. The fuzz can't tell which queries run away,
  but the auditor makes it take `.tooSlow` only once the search has run about 5 seconds, so it checks 8.10's time as
  well as its WHILE, and it goes on citing 8.10. The cap stays: 6 runaway queries in one run are rare, and the spec's
  time limit needs it.
- Open, ICU's progress callbacks: left open, as the Open questions above say.
- Open, the cancellation check with Regular Expression off: as 8.11 reads, it holds for every search.
- Open, the 5 seconds as one constant: the tests read it as 8.10 does, about 5 seconds.
