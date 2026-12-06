---
clear: 1.3
spec: view-options
tier: 3
owners:
  spec: "@naimchoudhry"
units: [view-options]
evidence: tests/audit/view-options/
run: "cd units && swift test --filter 'ViewOptionsAudit'"
setup: none
time_limit: 60
---

# View options

The app-wide zoom (menu, toolbar and pinch) and Dark Mode, as Markdown Studio has them (its view-options). Entry
point: `ViewOptionsUnit` (`ViewOptionsEntryPoint`). The stored keys and values are in
`units/view-options/contract/ViewOptionsContract.swift`. This spec owns the values; showing a page at the zoom is the
Markdown view's job (markdown-view#2.4), and so is following the appearance (markdown-view#2.5).

Examples make a zoom or an appearance with a `UserDefaults` suite of their own. "Zoom 1.25" is 125%.

Subjects: THE View_Zoom (`ViewZoomControlling`), THE Pinch_Zoom (`PinchToZooming`), THE App_Appearance
(`AppAppearanceControlling`), THE App (CLEARView as a whole).

### Requirement 1: The zoom value

- [1.1] THE View_Zoom SHALL be one zoom for the whole app, used by every page of every window, the guide and the
  Version History window, stored in user defaults under "ViewZoom" as a Double (1.0 is 100%), and remembered
  across launches.
  - Must not: keep a zoom for each window, tab or document.
  - Example: two zooms made with the same defaults; `zoomIn()` on one → the other's `zoom` → 1.1, and "ViewZoom"
    → 1.1.
  - Example: in the running app, zooming in in one window shows every window and the guide at 110%; quitting at
    150% and launching again shows 150%. (Checked by hand in the running app.)
  - Decided: 2026-12-05. As in Markdown Studio (its view-options#1.1). The owner asked (2026-12-05) for zoom
    buttons as in Markdown Studio.

- [1.2] WHEN no zoom is stored, or the stored value is zero or negative, THE View_Zoom SHALL be 100%.
  - Example: "ViewZoom" missing → `zoom` 1.0; "ViewZoom" -2 → 1.0; "ViewZoom" 0 → 1.0; "ViewZoom" 1.37 → 1.37.

- [1.3] THE View_Zoom SHALL step between the levels 70%, 80%, 90%, 100%, 110%, 125%, 150%, 175%, 200%, 250% and
  300% (`ViewZoomSettings.levels`), and stay within 70% to 300% except for a value stored by something else.
  - Must not: zoom below 70% or above 300% from a command or a pinch.
  - Example: `ViewZoomSettings.levels.first` → 0.7, `.last` → 3.0.

- [1.4] THE View_Zoom SHALL describe a zoom as a whole percentage, rounded to the nearest (halves away from zero),
  followed by "%".
  - Example: 1.0 → "100%"; 0.7 → "70%"; 1.125 → "113%"; 1.25 → "125%"; 1.234 → "123%".

- [1.5] WHEN `setZoom(_:)` is called, THE View_Zoom SHALL store the given zoom clamped to 70% to 300%, exactly as
  given within those limits (not rounded, and not moved to a level); a value that isn't a number SHALL leave the
  zoom unchanged.
  - Example: `setZoom(1.23)` → `zoom` 1.23, "ViewZoom" 1.23, `percentageText()` "123%".
  - Example: `setZoom(5)` → 3.0; `setZoom(0.5)`, `setZoom(0)` or `setZoom(-1)` → 0.7; `setZoom(.infinity)` → 3.0.
  - Example: zoom 1.5; `setZoom(.nan)` → still 1.5.

### Requirement 2: Zoom commands

- [2.1] WHEN Zoom In is chosen, THE View_Zoom SHALL move to the smallest level more than 0.001 above the zoom, or to
  300% when there is none.
  - Example: 1.0 → 1.1; 1.13 (after a pinch) → 1.25; 2.5 → 3.0; 3.0 → 3.0.

- [2.2] WHEN Zoom Out is chosen, THE View_Zoom SHALL move to the largest level more than 0.001 below the zoom, or to
  70% when there is none.
  - Example: 1.0 → 0.9; 1.13 → 1.1; 0.8 → 0.7; 0.7 → 0.7.

- [2.3] WHEN Actual Size is chosen, THE View_Zoom SHALL set the zoom to exactly 100%.
  - Example: 2.5 → 1.0; 1.0 → 1.0; 0.999 → 1.0.

- [2.4] THE View_Zoom SHALL report Zoom In as possible while the zoom is below 300% by more than 0.001, and Zoom Out
  while it is above 70% by more than 0.001.
  - Example: 3.0 → `canZoomIn` false, `canZoomOut` true; 0.7 → `canZoomIn` true, `canZoomOut` false; 2.9995 →
    `canZoomIn` false.

- [2.5] THE App's View menu SHALL begin with Zoom In (⌘+), Zoom Out (⌘−) and Actual Size (⌘0), in that order, always
  enabled; at a limit the command leaves the zoom where it is. Zoom In SHALL also answer ⌘= (the same key without
  Shift, `ZoomCommand.alternateKeyEquivalent`), while the menu shows only ⌘+ beside it.
  - Must not: need a viewer window to be open, or show a second Zoom In item for ⌘=.
  - Example: `ZoomCommand.zoomIn.keyEquivalent` → "+" and `.alternateKeyEquivalent` → "="; `.zoomOut` → "-" and
    `.actualSize` → "0", each with no alternate.
  - Example: in the running app, at 100%, ⌘= and ⌘+ each zoom to 110%; at 300%, ⌘+ leaves 300%. (Checked by hand in
    the running app.)

- [2.6] THE viewer window's toolbar SHALL have a Zoom control group of two buttons, Zoom Out (`textformat.size.smaller`)
  then Zoom In (`textformat.size.larger`), each disabled at its limit (2.4), with the help tags "Zoom Out (⌘−) —
  currently <percentage>" and "Zoom In (⌘+) — currently <percentage>".
  - Must not: show a stale percentage after the zoom changes.
  - Example: in the running app, at 125% the Zoom In button's help tag reads "Zoom In (⌘+) — currently 125%"; at
    70% Zoom Out is disabled. (Checked by hand in the running app.)

### Requirement 3: Pinch to zoom

- [3.1] WHEN the user pinches on the trackpad in any of the app's windows, THE Pinch_Zoom SHALL handle the magnify
  events itself, not passing them on to the window's views, and zoom as 3.2 to 3.4 say.
  - Must not: let a web view magnify its page by itself.
  - Example: in the running app, pinching over a page zooms every page; the web views' own `magnification` stays 1.
    (Checked by hand in the running app.)
  - Decided: 2026-12-05. As in Markdown Studio (its view-options, Requirement 3). The owner asked (2026-12-05) for
    pinch to zoom.

- [3.2] WHEN a pinch begins (an event with the phase `.began`, or any event while no pinch is in progress), THE
  Pinch_Zoom SHALL take the stored zoom as the pinch's start and a factor of 1; each event SHALL multiply the factor
  by (1 + magnification), clamped so that start × factor stays within 70% to 300%, and return the factor.
  - Example: start 1.0, events +0.1 (`.began`) and +0.1 (`.changed`) → factor 1.21.
  - Example: start 2.5, event +0.5 (`.began`) → factor 1.2 (300%).
  - Example: start 1.0, event −0.5 (`.began`) → factor 0.7.

- [3.3] WHILE a pinch is in progress, THE Pinch_Zoom SHALL magnify the window's web views as images by the factor,
  about the pinch point (or the point of a page nearest to it, when the pinch isn't over that page), each within its
  own frame, and SHALL not store the zoom or lay the pages out again until the pinch ends.
  - Example: during a pinch, "ViewZoom" stays at the start value.
  - Example: in the running app, the page grows and shrinks smoothly under the fingers, and settles at the new
    zoom when they lift. (Checked by hand in the running app.)

- [3.4] WHEN a pinch ends (the phase `.ended` or `.cancelled`, after applying that event's magnification), THE
  Pinch_Zoom SHALL store, through the zoom's `setZoom(_:)` (1.5), start × factor, set to exactly 100% when it is
  less than 0.04 away from 100% and otherwise rounded to a whole percentage; then remove the magnification once the
  pages are laid out at the new zoom, leaving each web view as it was before the pinch.
  - Must not: leave the pages magnified, or clipped when they weren't before, or store a fraction of a percentage.
  - Example: start 1.0, factor 1.21 → `setZoom(1.21)`, called once, at the end.
  - Example: start 1.0, factor 0.97 → 1.0; factor 1.03 → 1.0; factor 1.05 → 1.05; factor 1.234 → 1.23.
  - Example: a cancelled pinch also stores its zoom.

- [3.5] THE Pinch_Zoom SHALL report `isPinching` true from a pinch's first event until the pages have been laid out
  at the new zoom after it ends (no more than half a second), and false otherwise.
  - Example: before any pinch → false; after a `.began` event → true; half a second after the `.ended` event →
    false.

### Requirement 4: Dark Mode

- [4.1] THE App_Appearance SHALL offer three choices, On (always dark), System Default (follows System Settings ▸
  Appearance) and Off (always light), applied at once to every window of the app, the guide and the open panel
  included, and so to the pages' colours (markdown-view#2.5).
  - Must not: apply a choice to the front window only.
  - Example: an appearance made with an `apply` that records what it's given; `setAppearance(.dark)` → `apply`
    receives `.dark` once, and `appearance` → `.dark`.
  - Example: in the running app, choosing On in one window turns every window dark. (Checked by hand in the running
    app.)
  - Decided: 2026-12-05. As in Markdown Studio (its view-options, Requirement 4). The owner asked (2026-12-05) for
    Dark Mode buttons as in Markdown Studio.

- [4.2] THE App_Appearance SHALL store the choice in user defaults under "AppAppearance" as "dark", "system" or
  "light", and SHALL treat a missing or unknown value as System Default.
  - Example: "AppAppearance" "dark" → `appearance` `.dark`; missing → `.system`; "sepia" → `.system`.
  - Example: `setAppearance(.light)` → "AppAppearance" "light".

- [4.3] WHEN the app launches, THE App_Appearance SHALL apply the stored choice before any window, the open panel
  included, appears.
  - Example: "AppAppearance" "light"; `applyStoredAppearance()` → `apply` receives `.light`.
  - Example: in the running app, with On stored and the system light, the first window opens dark. (Checked by
    hand in the running app.)

- [4.4] THE viewer window's toolbar SHALL have a Dark Mode menu whose symbol shows the current choice (On:
  `moon.fill`; System Default: `circle.lefthalf.filled`; Off: `sun.max`), with the help tag "Dark Mode:
  <choice>", holding the three choices with a check beside the current one.
  - Example: `AppAppearance.system.symbol` → "circle.lefthalf.filled", `.dark.title` → "On", `.light.title` →
    "Off", `.system.title` → "System Default".
  - Example: in the running app, under System Default the menu shows the half-filled circle and the help tag "Dark
    Mode: System Default". (Checked by hand in the running app.)

- [4.5] THE App's View menu SHALL have a Dark Mode submenu holding On, System Default and Off, in that order, the
  current one checked; choosing one SHALL do what the toolbar menu does.
  - Must not: need a viewer window to be open.
  - Example: in the running app, with only the guide open, View ▸ Dark Mode ▸ Off turns the guide light. (Checked
    by hand in the running app.)
