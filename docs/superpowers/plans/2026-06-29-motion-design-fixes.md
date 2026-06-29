# Motion Design Fixes — Privra macOS App

**Date**: 2026-06-29
**Branch**: main
**Base commit**: f088512

## Context

Privra is a macOS 14+ SwiftUI privacy-monitoring dashboard (Swift 6 strict concurrency, @MainActor UI). A motion audit identified 5 fix areas using Emil (primary) + Jakub (secondary) frameworks. No Framer Motion — SwiftUI uses `.transition()` + `withAnimation()` as the AnimatePresence equivalent.

## Global Constraints

- Swift 6 strict concurrency: all UI on @MainActor. No new actors or Task.detached for UI work.
- No new dependencies. Pure SwiftUI only.
- Follow existing `PrivraAnimation` token system: `.interactive`, `.stateChange`, `.entrance`, `.exit`.
- All `withAnimation` calls must use a named PrivraAnimation token — no bare `withAnimation {}`.
- `.transition()` on conditional views must be asymmetric where enters ≠ exits.
- Accessibility: every animation must respect `@Environment(\.accessibilityReduceMotion)`. When true, pass `nil` instead of an Animation to `withAnimation`, and set animation to `.none` on transitions.
- Do not add comments unless the WHY is non-obvious.
- Do not create test files — the app has no UI test targets.
- Commit per task with a conventional commit message.

## Tasks

### Task 1: Accessibility — reduce-motion support

**Goal**: Every animation in the app must respect `@Environment(\.accessibilityReduceMotion)`.

**Changes to `Privra/Design/DesignSystem.swift`**:
Add a `PrivraMotion` struct with static helpers that take a `Bool reduceMotion` parameter:

```swift
struct PrivraMotion {
    // Returns nil (no animation) when reduceMotion is on
    static func animation(_ base: Animation, reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : base
    }

    // Returns .identity (instant, no transition) when reduceMotion is on
    static func transition(_ base: AnyTransition, reduceMotion: Bool) -> AnyTransition {
        reduceMotion ? .identity : base
    }
}
```

**Changes to every view that calls `withAnimation(PrivraAnimation.X)`**:
- Add `@Environment(\.accessibilityReduceMotion) private var reduceMotion` to the view struct.
- Replace every `withAnimation(PrivraAnimation.X) { ... }` with `withAnimation(PrivraMotion.animation(PrivraAnimation.X, reduceMotion: reduceMotion)) { ... }`.

Files affected: DashboardView.swift, FilesView.swift, PermissionsView.swift, AppsView.swift, OnboardingView.swift.

**Changes to `PrivraButtonStyle`** in DesignSystem.swift:
The `PrivraButtonStyle` uses `.animation(PrivraAnimation.interactive, value: configuration.isPressed)`. This cannot read `@Environment` from a `ButtonStyle`. Leave it as-is — press feedback is functional (tells the user the button registered), not decorative, so it is exempt per accessibility guidelines.

Commit message: `fix: add accessibilityReduceMotion support to all animation call sites`

---

### Task 2: Empty-state ↔ content transitions (6 views)

**Goal**: Each view's empty-state / content branch must animate in and out instead of snapping.

**Pattern** (apply identically in each file):
```swift
// Entrance: fade + subtle upward drift
// Exit: fade only (exits are subtler than entrances — Jakub)
let insertion = AnyTransition.opacity.combined(with: .offset(y: 8))
let removal   = AnyTransition.opacity

// On the empty-state branch:
EmptyStateView(...).transition(.asymmetric(insertion: insertion, removal: removal))

// On the content branch (List / ScrollView):
ScrollView { ... }.transition(.asymmetric(insertion: insertion, removal: removal))
```

Add `.animation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion), value: /* the isEmpty bool */)` on the parent VStack that wraps both branches, so SwiftUI fires the transition when the condition changes. Each view also needs `@Environment(\.accessibilityReduceMotion) private var reduceMotion` if not already added by Task 1.

**Files and exact condition variable**:
- `DashboardView.swift` — `recentEvents.isEmpty` (the `recentAlertsSection` inner VStack)
- `NetworkView.swift` — `filteredEvents.isEmpty`
- `FilesView.swift` — `filteredEvents.isEmpty`
- `PermissionsView.swift` — `filteredPermissions.isEmpty`
- `TimelineView.swift` — `events.isEmpty`
- `AppsView.swift` — `filteredApps.isEmpty`

Commit message: `feat: animate empty-state ↔ content transitions in all list views`

---

### Task 3: Inspector-panel slide transitions (AppsView, NetworkView)

**Goal**: The `if let selectedApp` / `if let selectedEvent` conditional panels must slide in from trailing and fade out.

**Pattern**:
```swift
if let selectedApp = selectedApp {
    AppDetailView(app: selectedApp)
        .transition(.asymmetric(
            insertion: .move(edge: .trailing).combined(with: .opacity),
            removal: .opacity
        ))
        .frame(minWidth: 300)
} else {
    EmptyStateView(...)
        .transition(.opacity)
        .frame(minWidth: 300)
}
```

Wrap the `HSplitView`'s second-child branch change in `withAnimation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion))`. But since `selectedApp`/`selectedEvent` is a `@State` or `List` selection binding, the animation fires automatically when the parent has `.animation(...)` set. Add `.animation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion), value: selectedApp != nil)` on the `HSplitView` itself.

Same approach for `NetworkView.swift` with `selectedEvent`.

Both views need `@Environment(\.accessibilityReduceMotion) private var reduceMotion` (already added by Task 1 or Task 2).

Commit message: `feat: add slide-in transition to inspector panels`

---

### Task 4: OnboardingView token consistency + PermissionsView expand animation

**Goal**: Fix two remaining motion gaps and make OnboardingView consistent with the PrivraAnimation system.

**OnboardingView.swift**:
- Line 40: `.animation(.easeInOut(duration: 0.3), value: currentStep)` → `.animation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion), value: currentStep)`
- Line 231: `.animation(.spring(), value: currentStep)` → `.animation(PrivraMotion.animation(PrivraAnimation.interactive, reduceMotion: reduceMotion), value: currentStep)`
- Lines 241 and 252: `withAnimation { }` (bare) → `withAnimation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion)) { }`
- Add `@Environment(\.accessibilityReduceMotion) private var reduceMotion` at top of struct.

**PermissionsView.swift** — AI explanation expand (line 133-143):
The `if expandedPermissionId == perm.id { Text(explanation) }` block appears/disappears with no entrance. Add:
```swift
if expandedPermissionId == perm.id {
    Text(TemplateExplainer...)
        .transition(.asymmetric(
            insertion: .opacity.combined(with: .offset(y: 4)),
            removal: .opacity
        ))
        ...
}
```

The `withAnimation(PrivraAnimation.stateChange)` on the expand button is already in place from the prior UI pass. The `.transition()` on the conditional content is what was missing.

Commit message: `fix: onboarding animation token consistency and permissions expand entrance`

---

### Task 5: Score circle timing + scan button icon swap

**Goal**: Fix the 1.0s score spring (too slow for a productivity tool) and animate the ProgressView ↔ Image swap on scan buttons.

**DashboardView.swift** — score circle spring (line 141):
Change `.animation(.spring(response: 1.0, dampingFraction: 0.8), value: computedScore)` to `.animation(.spring(response: 0.55, dampingFraction: 0.85), value: computedScore)`. The 0.55s response keeps the scored arc motion satisfying without feeling sluggish.

**Scan button icon swaps** — ProgressView ↔ Image conditional (pattern repeated in DashboardView, FilesView, NetworkView, PermissionsView, AppsView toolbar button):

Wrap each icon conditional in a `Group` with `.animation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion), value: isScanning)` on the Group. Add `.transition(.opacity)` to each branch so SwiftUI cross-fades them:

```swift
Group {
    if isScanning {
        ProgressView().controlSize(.small).transition(.opacity)
    } else {
        Image(systemName: "arrow.clockwise").transition(.opacity)
    }
}
.animation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion), value: isScanning)
```

Note: In some views the button text label ("Scan Now" / "Scanning...") is inside an HStack alongside the icon. Only wrap the icon in the Group — leave the Text as-is.

Note for AppsView: the scan button is in a toolbar and uses `if isScanning { ProgressView } else { Text("Scan Apps") }`. Wrap the whole conditional in the Group with `.transition(.opacity)` on each branch.

Commit message: `fix: score circle spring timing and scan button icon crossfade`
