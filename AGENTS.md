# Privra agent notes

- Read `PLAN.md` first; it is the source of truth for architecture constraints and status.
- Swift 6 with strict concurrency (`SWIFT_STRICT_CONCURRENCY: complete`). Agents and services are `@MainActor` or use off-actor work with `Sendable` structs.
- All SwiftData writes go through `PrivacyKnowledgeGraph.shared.context`; do not create a second `ModelContext`.
- Apple frameworks only; no new dependencies.
- Use `Color.privra*`, `PrivraSpacing`, `PrivraRadius` tokens from `Privra/Design/DesignSystem.swift`; no hardcoded colors.
- The app is not sandboxed; permission scanning needs Full Disk Access.
- `project.yml` is the XcodeGen source; regenerate `Privra.xcodeproj` after adding files.
- Do not claim OS-level protection that the code does not provide.
- Do not claim the app launches. Command Line Tools cannot compile the app target. Do not strip `@Model` to force a build.

## Commands

| Task | Command |
|------|---------|
| Test the matcher | `swift test` in `Matching/` |

- `swift test` in `Matching/` does not build or launch the app.
- `swift build` at the repo root is not a passing check on Command Line Tools.
