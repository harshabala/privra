# Agent log

## 2026-11-18

Branch `agent/north-star`, created from `main` at `39c6fbd`.

Workstream 0 is not done. Command Line Tools cannot compile the app:
SwiftUI macros are missing on the default SDK, and SwiftData macros are
missing on MacOSX26.sdk. The app was not launched.

Workstream 2, matcher only. `Matching/` compares a local catalog with
installed versions and reports a finding only for a strict numeric match.
The fixture id is `fixture-old-build`. It is not a CVE. No public source
was chosen. The app does not call the matcher yet. Not a scoring point.
Score stays 3.

Checks: `swift test` in `Matching/` — 2 passed, 0 failed. The app target
was not built.

Commit: `a8af1f0029c592c002edaed1079c39185012acfd`.

Needs the owner: an Xcode build, the ten most-used apps checked by hand,
and a published bulk list before any real finding is shown.

## 2026-11-23

Branch `agent/north-star`. Honesty fixes for unlabeled samples, the empty
score, Network/Files, onboarding claims, grant colors, and the menu-bar dot.

Verified in code before editing:

- `PermissionsAgent.generateMockPermissions()` wrote Zoom, Chrome, Slack, and
  Safari grants when TCC.db was not readable, then the dashboard treated an
  empty store as 100 / Secure.
- Menu bar used `privacyScore`, which is 100 when no apps are stored, and the
  status dot was always `privraLowRisk`.
- Network and Files views exist. `ContentView` opened `SectionPlaceholderView`,
  which said "Coming in Phase 2".
- Onboarding promised absolute control, continuous monitoring, an immutable
  log, and leak detection. Get Started completed even when Full Disk Access
  was not readable.
- Allowed grants used `privraHighRisk`; denials used `privraLowRisk`.
- `TimelineAgent` seeded rows with no sample mark.

Not verified, because Command Line Tools cannot compile the app target
(SwiftData / SwiftUI macros). The app was not built and was not launched.
Light mode was not implemented: `ContentView`, onboarding, and the menu bar
still force `.dark`. No rendered check of contrast, truncation, or the
menu-bar label "Scan was not read" at 260pt.

Left as-is, and not loosened:

- `PrivraTests/AgentsTests.swift` still expects a non-empty permission list
  when Full Disk Access is missing. That assertion describes the old sample
  grants. The test was not edited and was not run.
- `PrivacyKnowledgeGraph.privacyScore` still returns 100 when no apps are
  stored. Dashboard, menu bar, and the report no longer display that value
  as Secure.
- Grants written by older builds can remain in the store. A score uses only
  rows whose `lastChecked` is at or after the latest TCC read. Those old rows
  are not deleted.
- File scans still insert labeled sample rows when fewer than 8 file events
  exist, so `FileMonitorAgentTests` was not loosened. The Files subtitle says
  process names are guessed from file type.
- Network no longer inserts sample connections. An existing store can still
  hold unlabeled network rows from older builds. They are not migrated.
- The detail column still says "Detail view coming in Phase 2". `AppDetailView`
  exists and is not opened from that column.
- `refreshMetadata` no longer invents a local address. In-memory network
  metadata is still not persisted across launches. Not verified at runtime.

Check: `swift test` in `Matching/` did not run. Command Line Tools Swift
6.4.2 failed to compile the tests: `TestingMacros` plugin not found. Matching
sources were not changed. The app target was not built. Not pushed.

## 2026-11-29

Branch `agent/north-star`. `9a0def2` was already on `origin/agent/north-star`.
It was not reset.

Check: `swift test` in `Matching/` — 2 passed, 0 failed. That does not build
the app.

`swift build` at the repo root failed. Command Line Tools Swift 6.4.2, SDK
MacOSX27.2, has no `SwiftUIMacros` plugin (`State()` in `TimelineView.swift`).
No Xcode.app is installed. The app was not launched. `@Model` was not removed.

No other workstream can be finished without Xcode or the owner:

- 0 needs a launch, onboarding, and a real inventory. Not done.
- 1 needs the owner's ten most-used apps, checked by hand.
- 2's local fixture already passes. No published source was chosen. No CVE id
  was added. The app does not call the matcher.
- 3–7 need a running app and the owner.

Stopped. Score stays 3. Not pushed.
