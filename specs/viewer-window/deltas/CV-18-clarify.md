---
kind: clarify
clauses: { clarify: ["16.17"] }
ticket: CV-18
tier: 2
emergency: false
visible: false       # nothing a user sees changes
---
Why: the evidence auditor found (2026-12-13) that 16.17's Must not allows `capabilities` only just before a
refresh's or an action's run, which 17.1 (CV-18-add) contradicts: the CLEAR Command window's check runs it on its
own. 16.17's Must not now names 17.1's check as allowed too, and its Decided line says that one `clearCapabilities`
holds what the command listed last, from either, so the note under the Tasks list's line follows a 17.1 check as it
follows a refresh. Behaviour 16.17 already fixes is unchanged.

Contract: no change.

Expected radius: none beyond viewer-window CV-18-add; the auditor's evidence for 16.17 may gain no test.

Product checks: none. 16.17's running-app Example is unchanged, and its hand check carries.

Trial: none; nothing a user sees changes.

Version: part of CLEARView 1.5.1 (12), as the owner chose (2026-12-13).
