//
//  PrivraApp.swift
//  Privra
//
//  App entry point. Manages the main window and menu bar item.
//

import SwiftUI
import SwiftData

@main
struct PrivraApp: App {
    @AppStorage("isDarkMode") private var isDarkMode: Bool = true
    @AppStorage("notificationsEnabled") private var notificationsEnabled: Bool = true
    @AppStorage("riskThreshold") private var riskThreshold: Double = 0.5

    var body: some Scene {
        // MARK: - Main Window
        WindowGroup {
            ContentView()
                .preferredColorScheme(isDarkMode ? .dark : .light)
        }
        .modelContainer(PrivacyKnowledgeGraph.shared.container)
        .windowStyle(.hiddenTitleBar)
        .windowToolbarStyle(.unified(showsTitle: false))
        .defaultSize(width: 1200, height: 780)
        .commands {
            PrivraCommands()
        }

        // MARK: - Menu Bar Extra
        MenuBarExtra("Privra", systemImage: "shield.fill") {
            MenuBarContentView()
        }
        .menuBarExtraStyle(.window)

        // MARK: - Settings Window
        Settings {
            SettingsView()
                .frame(minWidth: 500, minHeight: 400)
                .preferredColorScheme(isDarkMode ? .dark : .light)
        }
    }
}

// MARK: - App Commands

private struct PrivraCommands: Commands {
    var body: some Commands {
        CommandGroup(replacing: .newItem) { }

        CommandMenu("Privacy") {
            Button("Run Privacy Scan") {
                Task { @MainActor in
                    await ScanCoordinator.shared.runScan()
                }
            }
            .keyboardShortcut("r", modifiers: [.command, .shift])

            Divider()

            Button("Export Privacy Report...") {
                Task { @MainActor in
                    await ReportExporter.shared.exportReport(graph: PrivacyKnowledgeGraph.shared)
                }
            }
            .keyboardShortcut("e", modifiers: [.command, .shift])

            Divider()

            Button("Open Dashboard") {
                NSApp.activate(ignoringOtherApps: true)
                NotificationCenter.default.post(name: .privraNavigateToDashboard, object: nil)
            }
            .keyboardShortcut("d", modifiers: [.command, .shift])
        }
    }
}

// MARK: - Menu Bar Content

@MainActor
private struct MenuBarContentView: View {
    @StateObject private var graph = PrivacyKnowledgeGraph.shared
    @ObservedObject private var scanCoordinator = ScanCoordinator.shared

    private var scoreState: PrivacyScoreState {
        scanCoordinator.scoreState(permissions: graph.allPermissions())
    }

    private var statusColor: Color {
        switch scoreState {
        case .notScanned, .noGrantsRecorded:
            return .privraSecondaryText
        case .scanNotRead:
            return .privraMediumRisk
        case .scored(let score, _, _):
            if score > 80 { return .privraLowRisk }
            if score >= 50 { return .privraMediumRisk }
            return .privraHighRisk
        }
    }

    private var scoreValue: String {
        if let score = scoreState.numericScore {
            return "\(score) / 100"
        }
        return scoreState.statusLabel
    }

    private var scoreIcon: String {
        switch scoreState {
        case .notScanned, .scanNotRead, .noGrantsRecorded:
            return "questionmark.circle"
        case .scored(let score, _, _):
            if score > 80 { return "checkmark.shield.fill" }
            if score >= 50 { return "exclamationmark.shield.fill" }
            return "xmark.shield.fill"
        }
    }

    private var alertCount: Int {
        let cutoff = Date().addingTimeInterval(-86400)
        return graph.recentEvents(limit: 1000).filter {
            $0.timestamp >= cutoff && $0.risk == .high && !RecordedSample.isSampleTitle($0.title)
        }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: PrivraSpacing.sm) {
            // Header
            HStack {
                Image(systemName: "shield.fill")
                    .foregroundStyle(Color.privraAccent)
                    .font(.system(size: 16, weight: .bold))
                Text("Privra")
                    .font(.privraHeadline)
                    .foregroundStyle(Color.privraText)
                Spacer()
                HStack(spacing: 6) {
                    Circle()
                        .fill(statusColor)
                        .frame(width: 8, height: 8)
                    Text(scoreState.statusLabel)
                        .font(.privraFootnote)
                        .foregroundStyle(Color.privraText)
                        .lineLimit(1)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(scoreState.statusLabel)
            }
            .padding(.horizontal, PrivraSpacing.md)
            .padding(.top, PrivraSpacing.md)

            Divider()

            MenuBarStatusRow(icon: scoreIcon,
                             label: "Privacy Score",
                             value: scoreValue,
                             color: statusColor)

            if case .scored(_, let citation, let scannedAt) = scoreState {
                Text(citation)
                    .font(.privraFootnote)
                    .foregroundStyle(Color.privraSecondaryText)
                    .padding(.horizontal, PrivraSpacing.md)
                Text("Scanned \(scannedAt.formatted(date: .omitted, time: .shortened))")
                    .font(.privraFootnote)
                    .monospacedDigit()
                    .foregroundStyle(Color.privraSecondaryText)
                    .padding(.horizontal, PrivraSpacing.md)
            } else if case .scanNotRead = scoreState {
                Text("Permission database was not read.")
                    .font(.privraFootnote)
                    .foregroundStyle(Color.privraSecondaryText)
                    .padding(.horizontal, PrivraSpacing.md)
            }

            MenuBarStatusRow(icon: "app.badge",
                             label: "Apps Listed",
                             value: "\(graph.appCount)",
                             color: .privraAccent)

            MenuBarStatusRow(icon: "bell.badge",
                             label: "Alerts",
                             value: alertCount > 0 ? "\(alertCount) active" : "None",
                             color: alertCount > 0 ? .privraHighRisk : .privraSecondaryText)

            Divider()

            // Actions
            Button("Open Privra") {
                NSApp.activate(ignoringOtherApps: true)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, PrivraSpacing.md)
            .padding(.bottom, PrivraSpacing.sm)
        }
        .frame(width: 260)
        .background(Color.privraSurface)
        .preferredColorScheme(.dark)
    }
}

private struct MenuBarStatusRow: View {
    let icon: String
    let label: String
    let value: String
    let color: Color

    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 20)
            Text(label)
                .font(.privraBody)
                .foregroundStyle(Color.privraSecondaryText)
            Spacer()
            Text(value)
                .font(.privraBody)
                .foregroundStyle(Color.privraText)
        }
        .padding(.horizontal, PrivraSpacing.md)
        .padding(.vertical, PrivraSpacing.xs)
    }
}
