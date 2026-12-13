# Privra

> A local-only macOS app that shows what the apps on your Mac do with your camera, microphone, location, files and network.

![Platform](https://img.shields.io/badge/macOS_14%2B-SwiftUI-black?logo=apple)
![License](https://img.shields.io/badge/license-MIT-gray)

<!-- TODO: hero screenshot of the Dashboard (docs/screenshots/dashboard.png). Not added yet: the app has not been launched from this repo. -->

Privra is a macOS app (SwiftUI, SwiftData) that gives visibility into how apps use privacy-sensitive resources. It is under active development and is **not a finished product**: several monitoring agents exist in code, but the app has not yet been confirmed to build and run end to end. See [Status / roadmap](#status--roadmap).

## What it does

- Lists installed apps and the system privacy permissions (TCC) each one holds.
- Collects app, network and file activity into a local knowledge graph and timeline.
- Explains each permission in plain words, on the Mac, with no data leaving the machine.

## Features

Features as present in the code:

| Area | What exists |
|------|-------------|
| Navigation | Sidebar with Dashboard, Apps, Permissions, Timeline, Network, Files, Settings, plus an onboarding flow |
| Agents (`Privra/Agents`) | App inventory, permissions (reads the local TCC database; needs Full Disk Access), timeline, network monitor (`lsof` / `netstat`), file monitor, privacy-policy lookup |
| Knowledge graph (`Privra/Graph`) | SwiftData-backed store for app, permission, event, network and policy records |
| Explainers (`Privra/Services`) | Template-based permission explanations; an on-device FoundationModels explainer that falls back to the templates; an optional local LLM endpoint (Ollama or OpenAI-compatible) |
| Reports | Markdown privacy report export and a notification service |
| Version matcher (`Matching/`) | Standalone Swift package that compares installed bundle versions with a local catalog. Tested on a fixture only; the app does not call it yet |

Without Full Disk Access the permissions view shows built-in sample records, and the timeline, network and file views seed sample events when the store is nearly empty.

## Quick start

Requirements:

- macOS 14.0 or later
- Xcode 16 (Swift 6, strict concurrency)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) to regenerate the Xcode project from `project.yml`
- Full Disk Access granted to the app at runtime for the permissions scan (the app is not sandboxed)

```bash
git clone https://github.com/harshabala/privra.git
cd privra
xcodegen generate          # regenerates Privra.xcodeproj from project.yml
open Privra.xcodeproj      # then run the Privra scheme in Xcode
```

Set `DEVELOPMENT_TEAM` in `project.yml` (currently a placeholder) for code signing.

Command-line checks:

```bash
(cd Matching && swift test)   # standalone matcher package; runs on Command Line Tools
swift build                   # Package.swift, for build validation (needs Xcode, see Status)
swift test                    # PrivraTests (needs Xcode toolchain)
xcodebuild test -project Privra.xcodeproj -scheme Privra -destination 'platform=macOS' \
  CODE_SIGNING_ALLOWED=NO     # as used in CI
./scripts/build_dmg.sh        # archive and package an unsigned DMG (requires Xcode)
```

## Architecture

```mermaid
flowchart LR
    subgraph Mac["Your Mac (nothing uploaded)"]
        TCC[(TCC database)]
        Apps[/Installed apps/]
        Net[lsof / netstat]
        FS[File activity]
    end

    subgraph Agents["Privra/Agents"]
        Inv[AppInventoryAgent]
        Perm[PermissionsAgent]
        NetA[NetworkMonitorAgent]
        FileA[FileMonitorAgent]
        Time[TimelineAgent]
        Pol[PolicyAgent]
    end

    Apps --> Inv
    TCC --> Perm
    Net --> NetA
    FS --> FileA

    Scan[ScanCoordinator] --> Inv & Perm & Time
    Views -. start on demand .-> NetA & FileA & Pol
    Inv & Perm & NetA & FileA & Time & Pol --> Graph[(PrivacyKnowledgeGraph<br/>SwiftData)]

    Graph --> Views[SwiftUI views<br/>Dashboard, Apps, Permissions,<br/>Timeline, Network, Files]
    Views --> Expl[Explainers<br/>templates / FoundationModels / local LLM]
    Graph --> Report[ReportExporter<br/>Markdown]
    Views --> Notify[NotificationService]

    Pol -. public policy pages over HTTPS .-> Web((Vendor sites))
    Expl -. localhost only .-> LLM((Ollama / LM Studio))

    Match[Matching/ package<br/>version matcher] -. not wired into the app yet .-> Graph
```

All SwiftData writes go through `PrivacyKnowledgeGraph.shared.context`. Architecture constraints and the implementation plan are in [`PLAN.md`](PLAN.md); agent rules are in [`AGENTS.md`](AGENTS.md).

## Tech stack

| Layer | Choice |
|-------|--------|
| Language | Swift 6, strict concurrency `complete` |
| UI | SwiftUI |
| Persistence | SwiftData |
| On-device AI | FoundationModels (when available), optional local Ollama / OpenAI-compatible endpoint |
| Project | XcodeGen (`project.yml`), SwiftPM (`Package.swift`, `Matching/Package.swift`) |
| Dependencies | Apple frameworks only |
| CI | GitHub Actions on `macos-14` (`.github/workflows/build.yml`) |

## Project structure

```
Privra/            App source: Agents, Design, Graph, Models, Navigation, Services, Views
PrivraTests/       Unit tests
Matching/          Standalone version-matcher package and tests
project.yml        XcodeGen configuration
Package.swift      SwiftPM manifest used for build validation
scripts/           build_dmg.sh
design/            Design system export (tokens, motion, OpenPencil file) and tools
docs/              North Star plan, ADRs, task lists
PLAN.md            Implementation plan and status
brand.md           Brand palette
```

Colors, spacing, radii and gradients are defined in `Privra/Design/DesignSystem.swift` (see `brand.md`); views use the `Color.privra*` tokens rather than hardcoded values.

## Status / roadmap

Honest status, from [`docs/plans/2026-11-13-north-star.md`](docs/plans/2026-11-13-north-star.md) (self-scored 3/10 against that plan):

Done:
- SwiftUI shell with all sidebar sections and onboarding.
- App inventory and a permissions scan of the TCC database (with Full Disk Access).
- Local SwiftData knowledge graph; template and on-device explainers; Markdown report export.
- Design system tokens applied in code.
- A local version matcher in `Matching/` (`swift test` passes on a fixture; not a real advisory, not wired into the app).

Not done:
- **Build and run not confirmed.** Command Line Tools cannot compile the app target (SwiftUI / SwiftData macros missing); it needs a build with Xcode.
- **No update or vulnerability awareness yet.** Latest-version lookup and matching against public vulnerability data are planned; no public source has been chosen (see [`docs/adr/0001-local-vulnerability-matcher.md`](docs/adr/0001-local-vulnerability-matcher.md)).
- **No background guardian.** No daily brief or unprompted warnings yet.
- Network and file monitoring are partial and seed sample events.

Planned, in order: make it build and run; version truth for installed apps; local vulnerability matching; a quiet daily "morning brief"; painless browser updates; finishing the activity views; design polish.

## Security

Privra is unsandboxed and reads the TCC database. See [`SECURITY.md`](SECURITY.md) for the threat model, known limitations and how to report issues.

## License

[MIT](LICENSE) © 2026 Harsha Balakrishnan
