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
