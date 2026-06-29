# Privra — Phase 2 Implementation Plan

**Last updated:** 2026-06-29  
**Branch:** main  
**Phase 1 status:** Complete (16 fixes merged, brand applied — Meridian palette)

This file is the canonical source of truth for any coding agent continuing work on Privra.
Read it completely before touching any file. Each task is self-contained and ordered by priority.

---

## Architecture Constraints (read every task)

- **Swift 6 strict concurrency** — `SWIFT_STRICT_CONCURRENCY = complete` in `project.yml`. Every agent/service must be `@MainActor` OR use `Task.detached` + `Sendable` structs for off-actor work. No `@unchecked Sendable`.
- **SwiftData** — All model writes go through `PrivacyKnowledgeGraph.shared.context` on `@MainActor`. Never create a second `ModelContext`. Models: `AppRecord`, `PermissionRecord`, `PrivacyEvent`, `NetworkEvent`, `PolicyRecord`.
- **No new dependencies** — Apple frameworks only. No SwiftPM packages.
- **No App Sandbox** — entitlements file is intentionally empty. FDA is granted at runtime via TCC. Reads of `/Library/Application Support/com.apple.TCC/TCC.db` require Full Disk Access.
- **Design system** — all colors via `Color.privra*` tokens, spacing via `PrivraSpacing.*`, radius via `PrivraRadius.*`, gradients via `PrivraGradient.*`. Never hardcode hex or pixel values. All defined in `Privra/Design/DesignSystem.swift`.
- **Existing patterns** — study `AppInventoryAgent.swift` (off-actor scan + on-actor write) and `PermissionsAgent.swift` (TCC DB read with fallback) before writing any new agent. New agents must match the same structure.
- **Testing** — use Swift Testing framework (`import Testing`, `@Test`, `#expect`). Tests live in `PrivraTests/`. One test file per agent or service.
- **xcodebuild is unavailable** — environment has CLT only. Verify correctness via code review, not compilation. Run tests only when the test environment is confirmed available.

---

## Current file map

```
Privra/
├── Agents/
│   ├── AppInventoryAgent.swift       ✅ complete
│   ├── PermissionsAgent.swift        ✅ complete
│   ├── TimelineAgent.swift           ✅ complete
│   ├── NetworkMonitorAgent.swift     ❌ does not exist — Task 3
│   └── FileMonitorAgent.swift        ❌ does not exist — Task 4
├── Design/
│   └── DesignSystem.swift            ✅ Meridian applied, PrivraGradient added
├── Graph/
│   └── PrivacyKnowledgeGraph.swift   ✅ complete — CRUD + clearHistory + privacyScore
├── Models/
│   ├── AppRecord.swift               ✅
│   ├── PermissionRecord.swift        ✅
│   ├── PrivacyEvent.swift            ✅
│   ├── NetworkEvent.swift            ✅ model exists, no agent writing to it yet
│   └── PolicyRecord.swift            ✅ model exists, no agent writing to it yet
├── Navigation/
│   ├── NavigationRoute.swift         ✅
│   └── SidebarView.swift             ✅
├── PrivraApp.swift                   ✅ commands stubbed — Task 1
├── Services/
│   ├── ExplainerProtocol.swift       ✅
│   ├── TemplateExplainer.swift       ✅ full 15-service map
│   └── FoundationModelsExplainerStub.swift  ✅ stub — Task 10
├── Views/
│   ├── Apps/
│   │   ├── AppsView.swift            ✅
│   │   └── AppDetailView.swift       ⚠️ basic — Task 2
│   ├── Dashboard/DashboardView.swift ✅ score + stats + AI briefing
│   ├── Files/FilesView.swift         ⚠️ placeholder — Task 4
│   ├── Network/NetworkView.swift     ⚠️ placeholder — Task 3
│   ├── Onboarding/OnboardingView.swift ✅
│   ├── Permissions/PermissionsView.swift ✅
│   ├── Settings/SettingsView.swift   ✅
│   ├── Shared/
│   │   ├── EmptyStateView.swift      ✅
│   │   └── SectionPlaceholderView.swift ✅
│   └── Timeline/TimelineView.swift   ✅
└── Assets.xcassets/Colors/          ✅ Meridian palette applied
```

---

## Task 1 — Wire PrivraCommands keyboard shortcuts + live scan trigger

**Priority:** HIGH — makes existing scan functionality reachable without opening the app UI  
**Files to edit:** `Privra/PrivraApp.swift`, `Privra/ContentView.swift`  
**New files:** none

### What to build

`PrivraApp.swift` has two stubbed `PrivraCommands`:

```swift
Button("Run Privacy Scan") {
    // Phase 2: trigger scan
}
.keyboardShortcut("r", modifiers: [.command, .shift])

Button("Open Dashboard") {
    // Phase 2: focus dashboard
}
.keyboardShortcut("d", modifiers: [.command, .shift])
```

Both handlers are empty. Wire them up:

**a) "Run Privacy Scan" (⌘⇧R)**

This should:
1. Bring the app window to the front (`NSApp.activate(ignoringOtherApps: true)`)
2. Trigger `AppInventoryAgent.shared.scanInstalledApps()` + `PermissionsAgent.shared.scanPermissions()` concurrently

Pattern — use a shared `ScanCoordinator` singleton (new `@MainActor` class) that:
- Has a `@Published var isScanning: Bool`
- Exposes `func runFullScan() async` that runs both agents concurrently via `async let`

```swift
@MainActor
final class ScanCoordinator: ObservableObject {
    static let shared = ScanCoordinator()
    @Published var isScanning = false
    private init() {}

    func runFullScan() async {
        guard !isScanning else { return }
        isScanning = true
        defer { isScanning = false }
        async let apps = AppInventoryAgent.shared.scanInstalledApps()
        async let perms = PermissionsAgent.shared.scanPermissions()
        _ = await (apps, perms)
    }
}
```

Add `ScanCoordinator.swift` to `Privra/Services/`.

Wire to the command:
```swift
Button("Run Privacy Scan") {
    Task { await ScanCoordinator.shared.runFullScan() }
}
```

**b) "Open Dashboard" (⌘⇧D)**

Privra uses a `@State private var selectedRoute: NavigationRoute? = .dashboard` binding in `ContentView`. Commands can't directly mutate SwiftUI state. Use `NotificationCenter`:

1. In `ContentView.body`, add:
   ```swift
   .onReceive(NotificationCenter.default.publisher(for: .privraNavigateToDashboard)) { _ in
       selectedRoute = .dashboard
   }
   ```
2. In `PrivraApp.swift` command handler:
   ```swift
   Button("Open Dashboard") {
       NSApp.activate(ignoringOtherApps: true)
       NotificationCenter.default.post(name: .privraNavigateToDashboard, object: nil)
   }
   ```
3. Add `Notification.Name` extension:
   ```swift
   extension Notification.Name {
       static let privraNavigateToDashboard = Notification.Name("privra.navigateToDashboard")
   }
   ```
   Put this in `NavigationRoute.swift`.

**c) Dashboard scan button wiring**

`DashboardView` has a Refresh button that calls `refreshData()` + `generateAIBriefing()`. Wire it to also trigger `ScanCoordinator.shared.runFullScan()` so pressing Refresh in the dashboard triggers real data collection, not just a UI refresh of stale graph data.

### Acceptance criteria
- ⌘⇧R triggers both agents and brings the app to front
- ⌘⇧D brings app to front and navigates to the Dashboard tab
- `ScanCoordinator.isScanning` is true while scan runs, false when done
- Dashboard Refresh button triggers a real scan
- No duplicate `isScanning` boolean (ScanCoordinator is the single source of truth)

---

## Task 2 — Flesh out AppDetailView with permissions + timeline

**Priority:** HIGH — the Apps section is the most user-visible, detail pane is currently bare  
**Files to edit:** `Privra/Views/Apps/AppDetailView.swift`  
**New files:** none

### What to build

Read `AppDetailView.swift` to understand the current structure before editing.

The detail pane should show three sections, each as a card:

**Section A — Identity card (keep existing or refine)**
- App icon (already shown)
- App name, bundle ID, version, app path
- Risk score badge (colored by risk level)
- Last scanned timestamp

**Section B — Permissions card**
```swift
// Fetch from graph — app.permissions is already a relationship
let permissions: [PermissionRecord] = app.permissions.sorted { $0.riskLevel > $1.riskLevel }
```
Display as a vertical list inside a card. Each row:
- SF symbol for the permission type (use `TemplateExplainer.shared.explain(permission: tccService)` for the symbol + friendly name)
- Allowed/denied toggle (display only — read from `permission.isAllowed`)
- Risk badge

If `permissions.isEmpty`, show a small empty state: "No permissions scanned yet. Run a scan to audit this app."

**Section C — Recent events card**
```swift
let events: [PrivacyEvent] = graph.events(for: app.bundleId, limit: 5)
```
Display as a compact list: icon + title + timestamp. Link to full timeline (post `privraNavigateToDashboard` notification or a future route filter — for now, just show the 5 most recent).

**Section D — AI insight card**
Call `TemplateExplainer.shared.explainPermission(service: highestRiskPerm.tccService, appName: app.name)` to generate a one-paragraph plain-English summary of the app's privacy posture. Display inside an accent-bordered card (reuse the `aiBriefingCard` pattern from `DashboardView`).

### Layout

```swift
ScrollView {
    VStack(spacing: PrivraSpacing.md) {
        identityCard        // collapsible or always visible
        permissionsCard     // expandable list
        recentEventsCard    // 5-item compact list
        aiInsightCard       // bordered accent card
    }
    .padding(PrivraSpacing.lg)
}
.background(Color.privraBackground)
```

### Acceptance criteria
- Selecting an app in AppsView shows identity, permissions, events, and AI insight
- Permissions sorted high → low risk
- Events capped at 5, most recent first
- Empty states shown when no permissions or events exist
- AI insight card uses `PrivraGradient.accentBorder(opacity: 0.45)` (same as DashboardView)

---

## Task 3 — NetworkMonitorAgent + NetworkView

**Priority:** MEDIUM  
**Files to create:** `Privra/Agents/NetworkMonitorAgent.swift`  
**Files to edit:** `Privra/Views/Network/NetworkView.swift`  
**Model:** `NetworkEvent.swift` (already exists, use it)

### Strategy

macOS does not expose per-app network connections without a Network Extension entitlement (requires App Store distribution or explicit provisioning). The practical Phase 2 approach:

Run `lsof -i -n -P` as a `Process` (Foundation) on a background thread to get current open sockets. Parse the output into `NetworkEvent` records. Poll every 30 seconds.

### NetworkMonitorAgent structure

```swift
@MainActor
final class NetworkMonitorAgent: ObservableObject {
    static let shared = NetworkMonitorAgent()
    @Published var isMonitoring = false
    private var monitorTask: Task<Void, Never>?
    private init() {}

    func startMonitoring() { /* start polling loop */ }
    func stopMonitoring() { monitorTask?.cancel(); isMonitoring = false }
}
```

Off-actor work pattern (same as AppInventoryAgent):

```swift
struct ConnectionInfo: Sendable {
    let processName: String
    let pid: Int
    let protocol_: String   // TCP/UDP
    let localAddress: String
    let remoteAddress: String
    let state: String       // ESTABLISHED, LISTEN, etc.
}

nonisolated func gatherConnections() async -> [ConnectionInfo] {
    // Run `lsof -i -n -P` via Process on a detached task
    // Parse output line by line
    // Return Sendable struct array
}
```

**Parsing `lsof -i` output:**
Each relevant line looks like:
```
Zoom     1234 user   42u  IPv4  ...  TCP 192.168.1.5:52341->zoom.us:443 (ESTABLISHED)
```
Fields: COMMAND, PID, USER, FD, TYPE, DEVICE, SIZE, NODE, NAME

Map to `NetworkEvent`:
- `appBundleId` — look up in graph by process name matching `AppRecord.name`
- `remoteHost` — parse from the NAME field
- `remotePort` — parse port from NAME
- `protocol_` — TCP/UDP
- `isEstablished` — state == ESTABLISHED

Only record ESTABLISHED outbound connections. Skip LISTEN and loopback (127.x, ::1).

Write to graph via `PrivacyKnowledgeGraph.shared.addNetworkEvent(_:)`.

Deduplicate: before inserting, check if a `NetworkEvent` with the same (appBundleId, remoteHost, remotePort) already exists within the last 60 seconds. Skip if so.

### NetworkView layout

```
┌─────────────────────────────────────────────────────────────┐
│  Network Monitor                    [Start / Stop]           │
│  ─────────────────────────────────────────────────────────  │
│  Zoom.app → zoom.us:443 (TCP)       ESTABLISHED  14:23:01   │
│  Chrome  → google.com:443 (TCP)     ESTABLISHED  14:22:58   │
│  ...                                                         │
└─────────────────────────────────────────────────────────────┘
```

Group by app (show app icon if available from graph). Show remote host + port + state + timestamp. Sort by most recent.

Use `@Query` macro if available, or `PrivacyKnowledgeGraph.shared.recentNetworkEvents(limit: 100)` with `.onAppear` + `onReceive(Timer.publish(every: 5, on: .main, in: .common))` to refresh every 5 seconds.

### Acceptance criteria
- `NetworkMonitorAgent` polls `lsof -i` every 30 seconds off main actor
- Connections written to `NetworkEvent` SwiftData store
- `NetworkView` shows a live list refreshed every 5 seconds
- Start/Stop button toggles monitoring
- Loopback and listen-only sockets excluded
- Duplicate suppression within 60 seconds

---

## Task 4 — FileMonitorAgent + FilesView

**Priority:** MEDIUM  
**Files to create:** `Privra/Agents/FileMonitorAgent.swift`  
**Files to edit:** `Privra/Views/Files/FilesView.swift`

### Strategy

Use `NSMetadataQuery` to find recently accessed files in user-sensitive directories (Documents, Downloads, Desktop, Pictures) rather than implementing FSEvents (which requires per-path entitlements and is complex).

```swift
@MainActor
final class FileMonitorAgent: ObservableObject {
    static let shared = FileMonitorAgent()
    @Published var recentFiles: [RecentFileInfo] = []
    private var query: NSMetadataQuery?
    private init() {}

    func startQuery() {
        let q = NSMetadataQuery()
        q.predicate = NSPredicate(
            format: "%K > %@",
            NSMetadataItemFSContentChangeDateKey,
            Date().addingTimeInterval(-24 * 3600) as NSDate
        )
        q.searchScopes = [
            NSMetadataQueryUserHomeScope
        ]
        q.sortDescriptors = [NSSortDescriptor(key: NSMetadataItemFSContentChangeDateKey, ascending: false)]
        NotificationCenter.default.addObserver(self, selector: #selector(queryDidUpdate), name: .NSMetadataQueryDidUpdate, object: q)
        NotificationCenter.default.addObserver(self, selector: #selector(queryDidFinish), name: .NSMetadataQueryDidFinishGathering, object: q)
        q.start()
        self.query = q
    }
}
```

```swift
struct RecentFileInfo: Sendable, Identifiable {
    let id: UUID = UUID()
    let path: String
    let name: String
    let modifiedAt: Date
    let sizeBytes: Int64
}
```

Parse `NSMetadataItem` results in `@objc func queryDidUpdate` / `queryDidFinish`. Each item exposes `NSMetadataItemPathKey`, `NSMetadataItemFSContentChangeDateKey`, `NSMetadataItemFSSizeKey`, `NSMetadataItemDisplayNameKey`.

Flag sensitive paths:
- `~/Documents`, `~/Downloads`, `~/Desktop` — medium risk
- `~/Library/Keychains` — high risk
- `~/Library/Application Support/com.apple.TCC` — high risk (if readable)

### FilesView layout

```
┌───────────────────────────────────────────────────────────────┐
│  File Access (last 24h)              [Refresh]                │
│  ─────────────────────────────────────────────────────────── │
│  📄 report.pdf            ~/Documents    14:05   Medium       │
│  📷 IMG_4821.heic         ~/Pictures     13:44   Low          │
│  🔑 login.keychain-db     ~/Keychains    12:00   High ⚠️      │
└───────────────────────────────────────────────────────────────┘
```

Group by sensitivity (High first). Show file name, directory, timestamp, risk badge.

### Acceptance criteria
- `NSMetadataQuery` runs on `@MainActor` (it requires main thread for start/stop/results)
- Results displayed in `FilesView` sorted by risk then recency
- Sensitive paths (Keychains, TCC) shown with high-risk badge
- Refresh button re-runs query
- Empty state shown when query returns no results

---

## Task 5 — Alert notifications for high-risk events

**Priority:** MEDIUM  
**Files to create:** `Privra/Services/NotificationService.swift`  
**Files to edit:** `Privra/Agents/PermissionsAgent.swift`, `Privra/Agents/TimelineAgent.swift`, `Privra/Views/Settings/SettingsView.swift`

### What to build

Use `UNUserNotificationCenter` (UserNotifications framework — add `import UserNotifications`).

**NotificationService:**

```swift
@MainActor
final class NotificationService {
    static let shared = NotificationService()
    private init() {}

    func requestAuthorization() async {
        let center = UNUserNotificationCenter.current()
        try? await center.requestAuthorization(options: [.alert, .sound, .badge])
    }

    func sendAlert(title: String, body: String, identifier: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}
```

**Trigger points:**

1. `PermissionsAgent.scanPermissions()` — after writing new `PermissionRecord`s to the graph, check for any high-risk permissions newly granted (compare with previous scan via `permission.lastChecked` timestamp). If a new high-risk permission was just discovered, call:
   ```swift
   NotificationService.shared.sendAlert(
       title: "New High-Risk Permission",
       body: "\(app.name) has been granted \(permission.friendlyName) access.",
       identifier: "perm-\(permission.id)"
   )
   ```

2. `TimelineAgent` — after recording a `PrivacyEvent` with `.high` severity, send a notification.

**Settings integration:**

`SettingsView` already has `@AppStorage("notificationsEnabled") private var notificationsEnabled`. Check this before sending. Add a request-authorization button in Settings if permission hasn't been granted:
```swift
if notificationsEnabled {
    Button("Enable Notification Access") {
        Task { await NotificationService.shared.requestAuthorization() }
    }
}
```

**Onboarding:**

Add a Step 4 to `OnboardingView` (after the FDA step) requesting notification permission:
- Title: "Stay Informed"
- Body: "Privra can alert you when apps gain new access to sensitive data."
- Button: "Allow Notifications" → calls `NotificationService.shared.requestAuthorization()`
- Skip button: proceeds without notifications

### Acceptance criteria
- `NotificationService` wraps `UNUserNotificationCenter` cleanly
- Notifications are suppressed when `notificationsEnabled == false`
- High-risk permission discovery triggers a notification
- High-severity timeline event triggers a notification
- No duplicate notifications for the same permission/event (use `permission.id` as identifier)
- Onboarding step 4 requests notification permission

---

## Task 6 — Menu bar improvements

**Priority:** MEDIUM  
**Files to edit:** `Privra/PrivraApp.swift`

### What to build

`MenuBarContentView` currently shows:
- Privacy Score: dynamic (already wired to `graph.privacyScore`) ✅
- Apps Monitored: hardcoded `"—"` ❌
- Alerts: hardcoded `"0 active"` ❌

**a) Wire "Apps Monitored":**
```swift
MenuBarStatusRow(icon: "app.badge",
                 label: "Apps Monitored",
                 value: "\(graph.queryApps().count)",
                 color: .privraAccent)
```

But `queryApps()` is expensive to call on every render. Add a `@Published var appCount: Int` to `PrivacyKnowledgeGraph` that is updated after each scan completes. Or simpler: let `MenuBarContentView` call `graph.queryApps().count` lazily inside `.onAppear`.

Better pattern — add to `PrivacyKnowledgeGraph`:
```swift
var appCount: Int {
    let descriptor = FetchDescriptor<AppRecord>()
    return (try? context.fetchCount(descriptor)) ?? 0
}
```

Use `context.fetchCount()` instead of fetching all objects — O(1) SQL count.

**b) Wire "Alerts":**
Count the number of high-severity `PrivacyEvent` records from the last 24 hours:
```swift
var recentHighSeverityCount: Int {
    let yesterday = Date().addingTimeInterval(-24 * 3600)
    let descriptor = FetchDescriptor<PrivacyEvent>(
        predicate: #Predicate { $0.severity == 3 && $0.timestamp > yesterday }
    )
    return (try? context.fetchCount(descriptor)) ?? 0
}
```

Add this to `PrivacyKnowledgeGraph` and use in `MenuBarContentView`:
```swift
let alertCount = graph.recentHighSeverityCount
MenuBarStatusRow(icon: "bell.badge",
                 label: "Alerts",
                 value: alertCount == 0 ? "None active" : "\(alertCount) in 24h",
                 color: alertCount > 0 ? .privraHighRisk : .privraSecondaryText)
```

**c) Add "Run Scan" button to menu bar:**
```swift
Button("Run Privacy Scan") {
    Task { await ScanCoordinator.shared.runFullScan() }
}
.buttonStyle(.plain)
.padding(.horizontal, PrivraSpacing.md)
.padding(.bottom, PrivraSpacing.sm)
```

Add above the existing "Open Privra" button, with a divider between them.

### Acceptance criteria
- Apps Monitored shows real count via `fetchCount()`
- Alerts shows count of high-severity events in last 24h
- Alert row turns red when count > 0
- "Run Scan" button in menu bar triggers `ScanCoordinator.runFullScan()`

---

## Task 7 — Privacy score improvement

**Priority:** LOW  
**Files to edit:** `Privra/Graph/PrivacyKnowledgeGraph.swift`

### What to build

Current `privacyScore` averages `AppRecord.riskScore` across all apps. This is too coarse — it doesn't account for *active* high-risk permissions and is dominated by system apps with low scores.

Replace with a permission-weighted calculation:

```swift
var privacyScore: Int {
    let highRiskPerms = allPermissions().filter {
        $0.riskLevel == PrivacyRisk.high.rawValue && $0.isAllowed
    }
    let mediumRiskPerms = allPermissions().filter {
        $0.riskLevel == PrivacyRisk.medium.rawValue && $0.isAllowed
    }
    
    var deduction = 0
    deduction += min(highRiskPerms.count * 10, 60)   // cap at 60 for high risk
    deduction += min(mediumRiskPerms.count * 3, 25)  // cap at 25 for medium risk
    
    // Recent high-severity events add more deduction
    let recentHighEvents = recentEvents(limit: 50).filter { $0.risk == .high }
    deduction += min(recentHighEvents.count * 2, 15) // cap at 15
    
    return max(0, 100 - deduction)
}
```

Also update `AppRecord.riskScore` calculation. Currently set by `AppInventoryAgent` based on bundle ID heuristics. Improve in `AppInventoryAgent.gatherAppMetadata()` to also weight by the number of sensitive permissions (though permissions aren't available off-actor — recalculate on-actor after scan using `graph.queryPermissions(for: app)`).

### Acceptance criteria
- `privacyScore` accounts for active high-risk permissions
- Score decreases when `PermissionsAgent` discovers newly granted high-risk permissions
- Score recovers if permissions are later removed (next scan)
- Score is recalculated after every `runFullScan()` completes

---

## Task 8 — Export privacy report

**Priority:** LOW  
**Files to create:** `Privra/Services/ReportExporter.swift`  
**Files to edit:** `Privra/PrivraApp.swift` (add File menu)

### What to build

Generate a Markdown report (easily readable, no PDF complexity) exported via `NSSavePanel`.

```swift
@MainActor
struct ReportExporter {
    static func export() async {
        let report = generateReport()
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.plainText]
        panel.nameFieldStringValue = "Privra-Privacy-Report-\(dateString()).md"
        guard await panel.beginSheetModal(for: NSApp.keyWindow!) == .OK,
              let url = panel.url else { return }
        try? report.write(to: url, atomically: true, encoding: .utf8)
    }

    private static func generateReport() -> String {
        let graph = PrivacyKnowledgeGraph.shared
        let score = graph.privacyScore
        let apps = graph.queryApps()
        let permissions = graph.allPermissions()
        let events = graph.recentEvents(limit: 100)
        // Build Markdown string
        var md = "# Privra Privacy Report\n\n"
        md += "Generated: \(Date().formatted())\n\n"
        md += "## Privacy Score: \(score) / 100\n\n"
        // ... sections for apps, permissions, events
        return md
    }
}
```

Add to `PrivraApp.swift` commands:
```swift
CommandGroup(after: .newItem) {
    Button("Export Privacy Report...") {
        Task { await ReportExporter.export() }
    }
    .keyboardShortcut("e", modifiers: [.command, .shift])
}
```

### Acceptance criteria
- ⌘⇧E opens a Save panel defaulting to `Privra-Privacy-Report-YYYY-MM-DD.md`
- Report includes: score, apps list with risk scores, permissions by app, recent 100 events
- File is valid Markdown readable by any text editor
- Export works even when no apps have been scanned (shows empty sections)

---

## Task 9 — PolicyAgent (privacy policy fetcher)

**Priority:** LOW — needs network access and AI summarization  
**Files to create:** `Privra/Agents/PolicyAgent.swift`  
**Files to edit:** `Privra/Views/Apps/AppDetailView.swift`

### What to build

A curated dictionary maps known `bundleId` → privacy policy URL for the top 100 macOS apps. `PolicyAgent` fetches, caches, and summarizes each:

```swift
@MainActor
final class PolicyAgent: ObservableObject {
    static let shared = PolicyAgent()
    private let knownPolicies: [String: String] = [
        "us.zoom.xos": "https://zoom.us/privacy",
        "com.google.Chrome": "https://policies.google.com/privacy",
        "com.apple.Safari": "https://www.apple.com/legal/privacy/",
        // ... 97 more
    ]
    private init() {}

    func fetchPolicy(for app: AppRecord) async {
        guard let urlString = knownPolicies[app.bundleId],
              let url = URL(string: urlString) else { return }
        // Check if already fetched recently (within 7 days)
        if let existing = fetchExistingPolicy(bundleId: app.bundleId),
           let fetchedAt = existing.fetchedAt,
           Date().timeIntervalSince(fetchedAt) < 7 * 24 * 3600 { return }
        // Fetch raw text (strip HTML via NSAttributedString or regex)
        // Summarize via TemplateExplainer or FoundationModels
        // Write PolicyRecord to graph
    }
}
```

Summarization falls back to `TemplateExplainer` pattern (template strings, no LLM needed) if Foundation Models aren't available.

Show in `AppDetailView` as a fifth card: "Privacy Policy" with summary text + "View full policy" button (opens in default browser via `NSWorkspace.shared.open(url)`).

---

## Task 10 — FoundationModels real integration

**Priority:** LOW — requires macOS 15.2+ + Apple Silicon with Apple Intelligence enabled  
**Files to edit:** `Privra/Services/FoundationModelsExplainerStub.swift`  
**Prerequisite:** Tasks 1–6 should be complete first

### What to build

Replace the stub with a real implementation using the Apple Foundation Models framework. The stub already defines the right interface — just replace the body:

```swift
import FoundationModels  // available macOS 15.2+

@MainActor
final class FoundationModelsExplainer: ExplainerProtocol {
    static let shared = FoundationModelsExplainer()
    private let fallback = TemplateExplainer.shared
    private var session: LanguageModelSession?
    private init() {
        // Check availability before initializing session
        if LanguageModel.default.isAvailable {
            session = LanguageModelSession()
        }
    }

    func explainPermission(service: String, appName: String) -> String {
        guard let session else { return fallback.explainPermission(service: service, appName: appName) }
        // Use session.respond(to:) with a privacy-focused system prompt
        // Return AI explanation
    }
}
```

Add a capability check in `PrivraApp.swift` to swap the active explainer at runtime:
```swift
// In PrivraApp init or on first launch:
if LanguageModel.default.isAvailable {
    // Use FoundationModelsExplainer
} else {
    // Stay on TemplateExplainer.shared
}
```

The swap should be transparent to all views — they call `ExplainerProtocol` methods, not the concrete type directly.

---

## Task ordering and dependencies

```
Task 1 (ScanCoordinator)     — no dependencies, do first
Task 2 (AppDetailView)       — depends on Task 1 for scan trigger; otherwise independent
Task 6 (Menu bar)            — depends on Task 1 for ScanCoordinator
Task 3 (NetworkView)         — independent of others
Task 4 (FilesView)           — independent of others
Task 5 (Notifications)       — depends on Task 1 (ScanCoordinator triggers notifs)
Task 7 (Score improvement)   — depends on Task 5 (more events feed the score)
Task 8 (Export)              — independent
Task 9 (PolicyAgent)         — depends on Task 2 (AppDetailView renders the policy card)
Task 10 (FoundationModels)   — depends on all others being stable; do last
```

**Recommended order for a single agent session:**
Tasks 1 → 2 → 6 → 5 (most user-visible impact with least complexity)

**Recommended order for a comprehensive session:**
Tasks 1 → 2 → 6 → 3 → 4 → 5 → 7 → 8 → 9 → 10

---

## Testing requirements

Each completed task needs at minimum:

| Task | Test file | Key tests |
|------|-----------|-----------|
| T1 | `ScanCoordinatorTests.swift` | `runFullScan` sets/clears `isScanning`, deduplication guard |
| T2 | extend `AgentsTests.swift` | AppDetailView loads permissions + events for a known app |
| T3 | `NetworkMonitorAgentTests.swift` | lsof parsing, dedup within 60s, loopback exclusion |
| T4 | `FileMonitorAgentTests.swift` | sensitive path classification, query result mapping |
| T5 | `NotificationServiceTests.swift` | notification suppressed when disabled, ID dedup |
| T6 | extend existing `GraphTests.swift` | `appCount`, `recentHighSeverityCount` return correct values |
| T7 | extend existing `GraphTests.swift` | score decreases with high-risk perms, recovers when removed |
| T8 | `ReportExporterTests.swift` | report Markdown contains all sections, handles empty graph |

---

## Code quality non-negotiables

1. **No hardcoded colors.** All color references go through `Color.privra*` tokens.
2. **No `fatalError`.** Already removed from PrivacyKnowledgeGraph — keep it that way everywhere.
3. **No `@unchecked Sendable`.** Use `Sendable` structs for cross-actor data.
4. **No `@Environment(\.modelContext)` in Settings or non-WindowGroup scenes.** Use `PrivacyKnowledgeGraph.shared.context` directly.
5. **No nested NavigationSplitView.** ContentView owns the root split; detail panes use HSplitView or plain ScrollView.
6. **TemplateExplainer.shared** — never instantiate `TemplateExplainer()` at render time.
7. **Gradients** — use `PrivraGradient.background`, `PrivraGradient.accent`, or `PrivraGradient.accentBorder()` for all gradient usage. Never inline `LinearGradient(colors: [...])` in views.
