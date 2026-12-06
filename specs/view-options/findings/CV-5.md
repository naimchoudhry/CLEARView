# Findings: CV-5 · 2026-12-05
Auditor: Sonnet 5.5 in Claude Code (desktop app), separate sub-agent session, fresh session

Scope: spec `view-options` (new in CV-5), clauses 1.1 to 4.5. Read: `units/view-options/src/*.swift`, the contract, the
sandbox stub, the view-options wiring in `app/CLEARViewApp.swift`, `app/CLEARViewAppDelegate.swift` and
`app/AppServices.swift`, and the evidence in `units/view-options/tests/audit/`. Nothing was built or run.

## Behaviour map
| File | Behaviour | Clause |
|---|---|---|
| `units/view-options/src/ViewZoom.swift` | One zoom read from and written to "ViewZoom" in the given defaults; missing, zero or negative reads as 1.0 | view-options#1.1, #1.2 |
| `ViewZoom.swift` | `levels` stepping; Zoom In / Zoom Out with 0.001 tolerance; ends at 300% / 70% | view-options#1.3, #2.1, #2.2 |
| `ViewZoom.swift` | `percentageText()`: whole percentage, halves away from zero, "%" | view-options#1.4 |
| `ViewZoom.swift` | `setZoom(_:)` clamps to 0.7...3.0, stores as given, ignores NaN | view-options#1.5 |
| `ViewZoom.swift` | `actualSize()` stores exactly 1.0 | view-options#2.3 |
| `ViewZoom.swift` | `canZoomIn` / `canZoomOut` with 0.001 tolerance | view-options#2.4 |
| `ViewZoom.swift` | `revision` counter so observers of the defaults-backed `zoom` update | view-options#2.6 (no stale percentage), #1.1 |
| `units/view-options/src/PinchToZoom.swift:33` | Local monitor for `.magnify` events in any app window; consumes the event (returns nil) | view-options#3.1 |
| `PinchToZoom.swift:56` | Pinch start (`.began`, or any event while not pinching): takes stored zoom, factor 1; each event multiplies by (1 + magnification), clamped so start x factor stays in 0.7...3.0; returns the factor | view-options#3.2 |
| `PinchToZoom.swift:56-72` | Nothing stored until `.ended` / `.cancelled`; then `setZoom` with start x factor, snapped to 1 within 0.04 of 100%, else rounded to a whole percentage | view-options#3.3, #3.4 |
| `PinchToZoom.swift:90-118` | While pinching, scales the window's web views' layers (`sublayerTransform`) about the pinch point (nearest point when the pinch is not over the page) | view-options#3.3 |
| `PinchToZoom.swift:72-81` | After the end, one `Task.yield`, then removes the magnification; `isPinching` false 100 ms later unless a new pinch began | view-options#3.4, #3.5 |
| `PinchToZoom.swift:96` | Sets `layer.masksToBounds = true` on each web view's layer, and never restores it | none (see Flags) |
| `units/view-options/src/AppAppearance.swift` | Reads "AppAppearance" ("dark", "system", "light"; else System Default); writes the raw value | view-options#4.2 |
| `AppAppearance.swift` | `setAppearance` stores, bumps `revision`, calls `apply` once | view-options#4.1, #4.2 |
| `AppAppearance.swift` | `applyStoredAppearance()` calls `apply` with the stored choice | view-options#4.3 |
| `AppAppearance.swift` | `DarkModeMenu`: menu with the current symbol, help tag "Dark Mode: <title>", inline picker of the three choices | view-options#4.4 |
| `AppAppearance.swift` | `DarkModePicker`: picker of On, System Default, Off (allCases order), selection checked, setting applies at once | view-options#4.5 |
| `units/view-options/src/ViewOptionsUnit.swift` | `ZoomButtons`: control group, Zoom Out then Zoom In, symbols, disabled at limits, help tags with percentage | view-options#2.6 |
| `ViewOptionsUnit.swift` | `ZoomMenuItems`: Zoom In, Zoom Out, Actual Size from `ZoomCommand.allCases`, with ⌘ and the command's key | view-options#2.5 |
| `ViewOptionsUnit.swift` | `ZoomAlternateKeys`: local key-down monitor that performs Zoom In on ⌘= (only ⌘ held) and consumes the event, with or without a window | view-options#2.5 |
| `ViewOptionsUnit.swift` | Factory functions of `ViewOptionsEntryPoint` | view-options#1.1, #3.1, #4.1 and the clauses above (plumbing) |
| `units/view-options/contract/ViewOptionsContract.swift` | Keys, levels, limits, snap distance, command keys, appearance titles and symbols, protocols | view-options#1.3, #2.5, #3.4, #4.2, #4.4 |
| `clear/sandbox/stubs/view-options/ViewOptionsUnit.swift` | Stub for the sandbox, `fatalError` bodies | none needed (stub) |
| `app/AppServices.swift` | Makes the one zoom, pinch and appearance on `UserDefaults.standard`; `apply` sets `NSApp.appearance` (darkAqua / nil / aqua) | view-options#1.1, #4.1 |
| `AppServices.swift` | Passes `zoom.zoom` to every document page and to the guide / Version History renderer; puts the Dark Mode menu then the zoom buttons in the toolbar slot | view-options#1.1, #2.6, #4.4 (slot order is viewer-window#11.1) |
| `app/CLEARViewApp.swift` | View menu (`before: .toolbar`): zoom items, divider, Dark Mode picker, divider; no viewer window needed | view-options#2.5, #4.5 |
| `app/CLEARViewAppDelegate.swift` | `applyStoredAppearance()` then `pinch.start()` in `applicationWillFinishLaunching` | view-options#4.3, #3.1 |

## Flags
- FLAG (untagged) `units/view-options/src/ViewOptionsUnit.swift:4-5`: the file's tags cite `view-options#3.4` and `view-options#4.3`, which it does not implement (3.4 is in `PinchToZoom.swift`, 4.3 in `AppAppearance.swift`). The `#1.1` tag on line 1 is also thin: the file only has the factory that makes the zoom. Suggest: remove the 3.4 and 4.3 tags; keep 1.1 only if the owner reads the factory as implementing it. The file has no tag for 3.1 or 4.1 although it holds `makePinchToZoom` and `makeAppearance`; add them or leave them to the files that implement them.
- FLAG (no clause) `units/view-options/src/PinchToZoom.swift:96`: `layer.masksToBounds = true` is set on every web view's layer on each magnify event and never put back, so it stays on after the pinch. Clause 3.4 says the magnification is removed; nothing asks for clipping to be left on. Suggest: add a clause (for example, the pages are clipped to their frame while magnified), or restore the previous value when the pinch ends.
- FLAG (evidence weaker than clause) `units/view-options/tests/audit/view-options/PinchTests.swift:253` (`isPinchingLifecycle`) and `:271` (`isPinchingAfterCancel`): view-options#3.5 says `isPinching` stays true from the first event until the pages are laid out after the end. After `.ended` the tests only wait for it to become false (`expectStopsPinching`, deadline 750 ms). They would still pass if `isPinching` were set false at once on `.ended`, so the "until laid out" half of the clause has no evidence. Suggest: also assert `isPinching` is true right after `.ended` is handled, and that it is false by 500 ms (the clause's own limit), or state in the clause that the 0.25 s slack is allowed.
- FLAG (evidence weaker than clause) `units/view-options/tests/audit/view-options/ZoomCommandTests.swift` (`zoomCommandOrder`, `zoomCommandKeysExample`) for view-options#2.5, and `AppearanceTests.swift` (`appearanceOrder`) for #4.5: they check the `ZoomCommand` and `AppAppearance` enums, not the menus. `ZoomMenuItems`, `ZoomAlternateKeys` and `DarkModePicker` could be wrong (a different order, no ⌘= handling, a second Zoom In item) and these tests would still pass. The menu examples are `.disabled("NOT RUN: needs app")`, so they are honest, but the clause's behaviour (the View menu contents, ⌘= answering) has no automated check. Suggest: keep, and have the by-hand check recorded; or add a test of `ZoomAlternateKeys` with synthesised key events.

## Open
- 2.5 / 4.5: "THE App's View menu SHALL begin with Zoom In, Zoom Out, Actual Size". The app puts them in `CommandGroup(before: .toolbar)`. Whether SwiftUI places any other View-menu item (for example a sidebar or tab-bar item) above the `.toolbar` group is not shown by the code; the by-hand check must look at the first three items. The two `Divider()` rows around the Dark Mode submenu have no clause (layout only).
- 3.3 / 3.4: "remove the magnification once the pages are laid out at the new zoom". The code removes it after one `Task.yield()` (`PinchToZoom.swift:74`), which doesn't wait for the web view's layout. Does the clause need a signal that layout finished, or is one yield what the owner means? Only the by-hand check can tell (`pagesNotLeftMagnifiedInRunningApp` is not run).
- 3.3: "about the pinch point". When the pinch is not over a web view (for example over the sidebar), the code scales about the nearest point of the page (`PinchToZoom.swift:104-105`). The clause says nothing about that case.
- 3.5: the code keeps `isPinching` true a further 100 ms after the layout step, inside the half second. The delta already notes the audit's slack; the 100 ms is an implementation choice within the clause.
- 3.1: the pinch monitor consumes a magnify event in any app window with an `NSEvent.window`, including one with no web view (an open panel, a settings-like window). The clause says "any of the app's windows", so this reads as intended; confirm.
- 2.5: the ⌘= monitor sees key events app-wide, including while the open panel, a sheet or a text field has focus. The clause says Zoom In "SHALL also answer ⌘=" and "Must not need a viewer window", so this reads as intended; confirm that a text field's ⌘= is meant to be taken as well.
- 1.1: the clause says every page of every window, the guide and Version History use the one zoom. The only automated evidence is that zooms sharing defaults agree. That the pages are given `zoom.zoom` (`AppServices.swift:62, 81`) and refresh when it changes is checked only by hand (markdown-view#2.4 covers the page's side).
- Delta open question 3.2 / 3.5 (an event other than `.began` after a pinch ended while `isPinching` is still true carries on that pinch): the code does that (`PinchToZoom.swift:56-62`, `!isPinching || phase == .began`), and no test covers it. A new pinch that begins with a `.changed` event within 100 ms of the previous end would continue the old pinch's `pinchViews` (already cleared to `[]`) and so magnify nothing on screen while the factor still counts. Needs an owner decision.
- Clauses 2.6, 3.1, 3.3 (layout part), 4.4 (toolbar menu) and 4.5 (menu) have no automated evidence beyond the enums and the handler maths; they rely on the by-hand "needs app" checks, none of which has been run in this review.
- Tombstones: none found. All view-options tags and test citations are to clauses that are live in this spec; no citation of a superseded clause.
- Radius: the view-options changes are in `units/view-options/`, the sandbox stub, `app/` and `units/Package.swift` (the new targets), all inside the delta's expected radius. Files outside it (help, markdown-view, project-files, viewer-window, README, project file) belong to other tickets' specs and were not reviewed here.
