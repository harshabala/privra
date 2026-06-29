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
                Circle()
                    .fill(Color.privraLowRisk)
                    .frame(width: 8, height: 8)
            }
            .padding(.horizontal, PrivraSpacing.md)
            .padding(.top, PrivraSpacing.md)

            Divider()

            // Status rows
            let score = graph.privacyScore
            let scoreColor: Color = score > 80 ? .privraLowRisk : (score >= 50 ? .privraMediumRisk : .privraHighRisk)
            let scoreIcon: String = score > 80 ? "checkmark.shield.fill" : (score >= 50 ? "exclamationmark.shield.fill" : "xmark.shield.fill")

            MenuBarStatusRow(icon: scoreIcon,
                             label: "Privacy Score",
                             value: "\(score) / 100",
                             color: scoreColor)

            MenuBarStatusRow(icon: "app.badge",
                             label: "Apps Monitored",
                             value: "\(graph.appCount)",
                             color: .privraAccent)

            let alerts = graph.recentHighSeverityCount
            MenuBarStatusRow(icon: "bell.badge",
                             label: "Alerts",
                             value: "\(alerts) active",
                             color: alerts > 0 ? .privraHighRisk : .privraSecondaryText)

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
