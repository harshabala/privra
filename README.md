# Privra

Privra is a macOS app (SwiftUI, SwiftData) that gives visibility into what apps on your Mac are doing with privacy-sensitive resources: camera, microphone, location, files and network. It is under active development; several monitoring agents exist in code but the project is not a finished product. See `PLAN.md` for the current implementation plan and honest status.

## Features (as present in the code)

- **Sidebar sections:** Dashboard, Apps, Permissions, Timeline, Network, Files, Settings, plus an onboarding flow.
- **Agents** (`Privra/Agents`): app inventory, permissions (reads the local TCC database; needs Full Disk Access), timeline, network monitor, file monitor, and privacy-policy lookup.
- **Privacy knowledge graph** (`Privra/Graph`): SwiftData-backed store for app, permission, event, network and policy records.
- **Explainers** (`Privra/Services`): template-based explanations of permissions, an on-device FoundationModels explainer with fallback to the templates, and an optional local LLM endpoint (Ollama or OpenAI-compatible).
- **Reports and notifications:** Markdown privacy report export and a notification service.

## Requirements

- macOS 14.0 or later (`project.yml` and `Package.swift`)
- Swift 6 / Xcode 16 (`project.yml`: `xcodeVersion 16.0`, `SWIFT_VERSION 6.0`; `Package.swift` swift-tools-version 6.0)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) to regenerate the Xcode project from `project.yml`
- Full Disk Access granted to the app at runtime for permission scanning (the app is not sandboxed)

## Build and run

```bash
xcodegen generate          # regenerates Privra.xcodeproj from project.yml
open Privra.xcodeproj      # then run the Privra scheme in Xcode
```

Set `DEVELOPMENT_TEAM` in `project.yml` (currently a placeholder) for code signing.

Command-line checks:

```bash
swift build                # Package.swift, for build validation
swift test                 # PrivraTests (needs XCTest/Xcode toolchain)
xcodebuild test -project Privra.xcodeproj -scheme Privra -destination 'platform=macOS'   # as used in CI
./scripts/build_dmg.sh     # archive and package a DMG (requires Xcode)
```

## Structure

```
Privra/            App source: Agents, Design, Graph, Models, Navigation, Services, Views
PrivraTests/       Unit tests
project.yml        XcodeGen configuration
Package.swift      SwiftPM manifest used for build validation
scripts/           build_dmg.sh
.github/workflows/ CI (build, test, DMG artifact)
PLAN.md            Implementation plan and status
brand.md           Brand palette
```

## Design system

Colors, spacing, radii and gradients are defined in `Privra/Design/DesignSystem.swift` (see `brand.md`); views use the `Color.privra*` tokens rather than hardcoded values.

## License

No license file is included in this repository; all rights reserved by the owner unless one is added.
