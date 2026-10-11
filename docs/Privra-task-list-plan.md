# Privra — Agent task list & implementation plan

> **Give this entire file to one agent (or one session). Work only on this product until ship criteria are met.**

| Field | Value |
|-------|--------|
| **Product** | Privra |
| **Priority** | P3 — light touch only |
| **GitHub** | https://github.com/harshabala/Privra |
| **Local clone (preferred)** | `~/Documents/Projects/Privra` |
| **If missing, clone to** | `~/Documents/Projects/Privra` via `gh repo clone harshabala/Privra` |
| **Default branch** | `main` |
| **Work branch** | `feat/flow-metrics-2026-07` (create from latest default if needed) |
| **Stack** | Swift 6 / SwiftUI macOS privacy app (core agents incomplete) |
| **Task IDs** | PR-1, PR-2 |
| **Fable plan status** | Fable plan FAILED early — light reconstructed plan below |
| **Work already done** | None for this initiative; Phase 1 scaffold exists |

## Agent instructions (start here)

1. **Read this whole file** before editing.
2. **cd** to the local clone path above. If the path does not exist, clone the GitHub repo there.
3. `git fetch origin && git checkout -B feat/flow-metrics-2026-07 origin/main` (or continue existing feature branch if present).
4. Implement tasks in the **recommended commit sequence** at the bottom of the plan section.
5. After each commit: run the **verify commands** listed below.
6. Create/update **`docs/TASKS.md`** with every task ID and status.
7. Complete the **README dual-section rewrite**.
8. Run design + code + security self-review on the diff; fix critical/high issues.
9. Push branch and open a PR against `main`. Do **not** force-push. Do **not** merge unless the user asked for auto-merge.
10. Do **not** touch other portfolio repos in this session.

## What “done” means for this product

All task IDs listed above are implemented **or** explicitly documented as infeasible with a narrow alternative. Metrics are local-first, activation is a named constant, scoreboard is user-visible with method + privacy copy, README is dual-section, `docs/TASKS.md` is accurate, tests/build green, PR open.


## Global constraints (apply to ALL work)

Source: `~/Desktop/portfolio-implementation-plan-2026-07-10.md` and `~/Desktop/product-flow-metrics-task-list.md`.

1. **Local-first metrics** — counters/estimates on device or extension storage only. Nothing leaves unless user explicitly exports or opts in. **No cloud analytics in v1.**
2. **One activation event** — named constant in code (e.g. `ACTIVATION_EVENT = '...'`).
3. **User-visible scoreboard** on the natural success screen (ParseKit token-savings pattern), with **method + caveat microcopy**. Honest estimates; never fake precision.
4. **Privacy line on every stats surface:** e.g. *"Stored only on this device. Never uploaded."* (wording may adapt slightly per product).
5. **Zero-AI default** where relevant — core loop works without API keys; AI is optional upgrade.
6. **README rewrite required** in every repo (see below).
7. **`docs/TASKS.md`** committed checklist; update checkboxes as you finish task IDs.
8. **Ship path:** branch `feat/flow-metrics-2026-07` → push → open PR → (if user requested auto-merge and reviews pass) squash-merge to default branch and delete feature branch.

### README overhaul (mandatory for every product)

Rewrite `README.md` with **two top sections**:

#### Start here (novice)
Plain everyday words, zero jargon:
- What it is
- What problems it solves
- Step-by-step install and first use
- Edge cases and how to still use it when you hit them

#### For technical users
- Mermaid architecture diagram (GitHub-native render)
- How it works under the hood
- Metrics / activation definition
- Dev install, test commands, storage/privacy notes

### Ship checklist per repo

- [ ] All task IDs for this product implemented or honestly deferred with reason in PR
- [ ] `docs/TASKS.md` updated (checkboxes match reality)
- [ ] README novice + technical sections done
- [ ] Build/tests pass (commands in this file)
- [ ] Design pass (hierarchy, motion, empty states, reduced-motion)
- [ ] Code pass (edge cases, no regressions)
- [ ] Security pass (secrets, XSS, storage, permissions, no accidental egress)
- [ ] Branch pushed; PR opened with body mapping commits → task IDs → metrics
- [ ] Merge only if user wants auto-merge **or** explicitly asks

### Related docs (read if needed)

| File | Why |
|------|-----|
| `~/Desktop/product-flow-metrics-task-list.md` | Original product task specs + metrics definitions |
| `~/Desktop/pm-portfolio-analysis-lenny.md` | Why these metrics matter (senior PM framing) |
| `~/Desktop/portfolio-implementation-plan-2026-07-10.md` | Multi-repo orchestration notes |
| `~/Desktop/fable-portfolio-handoff/STATUS.md` | What Fable completed (mostly plans only) |



## Work already completed

Scaffold + design system; not full monitoring. **Honesty over marketing.**

If clone missing: `gh repo clone harshabala/Privra ~/Documents/Projects/Privra` (private).

## Original product task spec

# P3 — Privra (only if you keep building)

## Product in one line

macOS privacy visibility: which apps touch camera, mic, location, files, network.

## Current gap

Core agents incomplete. Don’t claim OS-level protection metrics until data is real.

---

### Task PR-1 — Ship one honest loop before any “AI OS” language

| Field | Detail |
|-------|--------|
| **Flow change** | Onboarding: grant Full Disk Access → scan apps/permissions → dashboard shows **counts you can verify** (apps with camera permission, etc.). Remove or demote “AI” until explainer is real. |
| **How it helps** | Avoids vaporware; activation = first completed scan. |
| **Metric: Activation** | `activated = first successful inventory + permissions scan` |
| **User-visible metric** | Privacy score only if formula is documented and local (*“based on N high-risk permissions”*). |
| **Privacy** | All on-device; TCC reads local; no cloud. |
| **Acceptance** | README and UI match actual capabilities. |

### Task PR-2 — Risk score explainability

| Field | Detail |
|-------|--------|
| **Flow change** | Tap score → list of factors (mic always on, full disk, etc.). No black box. |
| **How it helps** | Trust category; product sense. |
| **Acceptance** | Every point on the score maps to a visible factor. |

**Defer** network/file monitoring metrics until agents exist.

---

## Implementation plan for agent


## Implementation plan (Fable never produced a plan — light touch only)

### Repo orientation
- Swift/Xcode: `Package.swift`, `Privra.xcodeproj`, `project.yml`, `PLAN.md`.
- Core monitoring incomplete — **do not claim OS-level protection you don’t have.**

### PR-1 — Honest first loop
- Onboarding: grant FDA → scan apps/permissions → dashboard with **verifiable counts**.
- Demote or remove “AI OS” language until explainer is real.
- Activation: `ACTIVATION_EVENT = 'first_successful_inventory_permissions_scan'`.
- Privacy score only if formula documented and local.

### PR-2 — Risk score explainability
- Tap score → list of factors mapped 1:1.
- No black box.

### Explicitly out of scope until agents exist
- Network/file monitoring metrics
- Fake real-time risk if data is stubbed

### Verify
```bash
# Prefer: xcodegen generate && xcodebuild … if available
# Or: swift build (Package.swift)
# Environment may lack full Xcode — code-review correctness if cannot compile
```

### Commit sequence
1. feat: first-run honest scan loop + activation (PR-1)
2. feat: explainable privacy score factors (PR-2)
3. docs: README dual sections matching real capabilities + docs/TASKS.md


## Agent completion checklist

- [ ] PR-1 honest loop
- [ ] PR-2 explainable score
- [ ] README matches reality (no vaporware)
- [ ] docs/TASKS.md
- [ ] PR opened
