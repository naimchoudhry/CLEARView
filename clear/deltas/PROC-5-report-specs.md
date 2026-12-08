---
kind: process
ticket: PROC-5
approved_by: Naim Choudhry 2026-12-08
---
Why: PROC-4 recorded that `clear report` took one spec, or none for every spec, where the CLEAR reference takes any
number (`clear report [spec…]`). With six specs, the reports of a few stale ones were written one at a time, and an
audit target that two of them share ran again for each. This closes that gap, as Markdown Studio's PROC-7 did
there.

What this changes, in `clear/bin/clear` only:
- `clear report` takes any number of specs, as in `clear report help markdown-view`. With none it still means
  every spec.
- It builds once and runs each audit target of the named specs once, with one seed, then writes one report for
  each spec. It already did this for every spec; now it does it for the specs named.
- A spec named twice gets one report.
- A name that isn't a spec stops the command before anything is built or written.

Left as they are:
- `clear/VERSION`, so no report goes stale, and the command's version, 0.2.0.
- The records, their keys and their contents. Each report is still its own commit on `clear-records`.
- `clear evidence` and `clear check-pr`.
- The other gap PROC-4 noted: a report is filed under its five fingerprints alone, so a second run on the same
  fingerprints writes over the first one's file.
- How a spec is judged. Test results are looked up by test name across every target that ran, as `check-pr` and
  the every-spec report have always done here. Markdown Studio's PROC-7 judges each spec on its own units' targets
  only. Two units here would need a test of the same name for that to matter.

Tested on 7 December 2026 in two clones with `swift` and `xcodebuild` faked, the old command in one and the new in
the other, so nothing was written to this repository's records:
- `clear report help`: the same 23 lines from both, with 1 build, 1 target run and 1 report each.
- `clear report`: the same 231 lines from both, with 1 build, 5 target runs and 6 reports each.
- `clear report view-options project-files view-options`, new command: 1 build, 2 target runs and 2 reports. The
  old command refused a second name.
- `clear report help nosuch`, new command: "no spec named nosuch", with nothing built.

Not run: the real evidence through the new command. The six specs are current, and a real run would write over
their reports. The path from the list of specs to the build and the tests is the one the every-spec report used.
