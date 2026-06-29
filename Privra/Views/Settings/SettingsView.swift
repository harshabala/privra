//
//  SettingsView.swift
//  Privra
//
//  AppStorage-based settings preferences covering general options, privacy permissions, and data storage.
//

import SwiftUI
import AppKit

@MainActor
struct SettingsView: View {
    @ObservedObject private var notificationService = NotificationService.shared
    @ObservedObject private var diagnosticsService = DiagnosticsService.shared
    @AppStorage("notificationsEnabled") private var notificationsEnabled: Bool = true
    @AppStorage("scanIntervalMinutes") private var scanIntervalMinutes: Int = 30
    @AppStorage("themePreference") private var themePreference: String = "dark"
    @AppStorage("retentionDays") private var retentionDays: Int = 30
    
    // Legacy support to maintain sync with PrivraApp theme
    @AppStorage("isDarkMode") private var isDarkMode: Bool = true

    @State private var showClearConfirmation: Bool = false
    @State private var hasFullDiskAccess: Bool = FileManager.default.isReadableFile(atPath: "/Library/Application Support/com.apple.TCC/TCC.db")

    var body: some View {
        ZStack {
            Color.privraBackground.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: PrivraSpacing.xl) {
                    // Header
                    VStack(alignment: .leading, spacing: PrivraSpacing.xs) {
                        HStack(spacing: PrivraSpacing.md) {
                            Image(systemName: NavigationRoute.settings.icon)
                                .font(.system(size: 36, weight: .semibold))
                                .foregroundStyle(NavigationRoute.settings.color)
                            Text("Settings")
                                .font(.privraLargeTitle)
                                .foregroundStyle(Color.privraText)
                        }
                        Text(NavigationRoute.settings.subtitle)
                            .font(.privraBody)
                            .foregroundStyle(Color.privraSecondaryText)
                    }

                    // General Preferences
                    SettingsSectionCard(title: "General Preferences") {
                        // Notifications Toggle
                        HStack {
                            Label {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Notifications")
                                        .font(.privraBody)
                                        .foregroundStyle(Color.privraText)
                                    Text("Alert on new high-risk permissions")
                                        .font(.privraCaption)
                                        .foregroundStyle(Color.privraSecondaryText)
                                }
                            } icon: {
                                Image(systemName: "bell.badge.fill")
                                    .foregroundStyle(Color.privraAccent)
                                    .frame(width: 22)
                            }
                            Spacer()
                            Toggle("", isOn: $notificationsEnabled)
                                .toggleStyle(.switch)
                                .tint(Color.privraAccent)
                                .labelsHidden()
                                .onChange(of: notificationsEnabled) { _, newValue in
                                    if newValue && !notificationService.isAuthorized {
                                        Task {
                                            await notificationService.requestAuthorization()
                                        }
                                    }
                                }
                        }
                        .padding(.vertical, PrivraSpacing.xs)

                        Divider().background(Color.privraSecondaryText.opacity(0.2))

                        // Scan Interval Picker
                        HStack {
                            Label {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Background Scan Frequency")
                                        .font(.privraBody)
                                        .foregroundStyle(Color.privraText)
                                    Text("How often Privra checks for permission changes")
                                        .font(.privraCaption)
                                        .foregroundStyle(Color.privraSecondaryText)
                                }
                            } icon: {
                                Image(systemName: "clock.arrow.2.circlepath")
                                    .foregroundStyle(Color.privraMediumRisk)
                                    .frame(width: 22)
                            }
                            Spacer()
                            Picker("", selection: $scanIntervalMinutes) {
                                Text("Manual").tag(0)
                                Text("15 Minutes").tag(15)
                                Text("30 Minutes").tag(30)
                                Text("1 Hour").tag(60)
                            }
                            .frame(width: 140)
                            .labelsHidden()
                        }
                        .padding(.vertical, PrivraSpacing.xs)

                        Divider().background(Color.privraSecondaryText.opacity(0.2))

                        // Theme Picker
                        HStack {
                            Label {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Theme Preference")
                                        .font(.privraBody)
                                        .foregroundStyle(Color.privraText)
                                    Text("App appearance color scheme")
                                        .font(.privraCaption)
                                        .foregroundStyle(Color.privraSecondaryText)
                                }
                            } icon: {
                                Image(systemName: "paintpalette.fill")
                                    .foregroundStyle(Color(red: 0.68, green: 0.32, blue: 1.00))
                                    .frame(width: 22)
                            }
                            Spacer()
                            Picker("", selection: $themePreference) {
                                Text("Dark").tag("dark")
                                Text("Light").tag("light")
                                Text("System").tag("system")
                            }
                            .frame(width: 140)
                            .labelsHidden()
                            .onChange(of: themePreference) { _, newValue in
                                syncTheme(newValue)
                            }
                        }
                        .padding(.vertical, PrivraSpacing.xs)
                    }

                    // Privacy & Permissions
                    SettingsSectionCard(title: "Privacy & Permissions") {
                        VStack(alignment: .leading, spacing: PrivraSpacing.md) {
                            HStack {
                                Label {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Full Disk Access")
                                            .font(.privraBody)
                                            .foregroundStyle(Color.privraText)
                                        Text("Required to inspect system TCC privacy permission databases")
                                            .font(.privraCaption)
                                            .foregroundStyle(Color.privraSecondaryText)
                                    }
                                } icon: {
                                    Image(systemName: "lock.shield.fill")
                                        .foregroundStyle(hasFullDiskAccess ? Color.privraLowRisk : Color.privraHighRisk)
                                        .frame(width: 22)
                                }
                                Spacer()
                                HStack(spacing: PrivraSpacing.xs) {
                                    Image(systemName: hasFullDiskAccess ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                    Text(hasFullDiskAccess ? "Granted" : "Not Granted")
                                }
                                .font(.privraCaption)
                                .foregroundStyle(hasFullDiskAccess ? Color.privraLowRisk : Color.privraHighRisk)
                                .padding(.horizontal, PrivraSpacing.sm)
                                .padding(.vertical, 4)
                                .background((hasFullDiskAccess ? Color.privraLowRisk : Color.privraHighRisk).opacity(0.15))
                                .clipShape(Capsule())
                            }

                            Button {
                                openSystemSettingsForFullDiskAccess()
                            } label: {
                                HStack {
                                    Image(systemName: "arrow.up.right.square")
                                    Text("Open System Settings for Full Disk Access")
                                }
                                .font(.privraCaption)
                                .padding(.horizontal, PrivraSpacing.md)
                                .padding(.vertical, PrivraSpacing.sm)
                                .background(Color.privraBackground)
                                .foregroundStyle(Color.privraAccent)
                                .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.sm, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: PrivraRadius.sm, style: .continuous)
                                        .stroke(Color.privraAccent.opacity(0.4), lineWidth: 1)
                                )
                            }
                            .buttonStyle(PrivraButtonStyle())
                        }
                        .padding(.vertical, PrivraSpacing.xs)
                    }

                    // Data & Storage
                    SettingsSectionCard(title: "Data & Storage") {
                        // Retention Picker
                        HStack {
                            Label {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Event Log Retention")
                                        .font(.privraBody)
                                        .foregroundStyle(Color.privraText)
                                    Text("Automatically purge timeline history older than selected period")
                                        .font(.privraCaption)
                                        .foregroundStyle(Color.privraSecondaryText)
                                }
                            } icon: {
                                Image(systemName: "externaldrive.fill")
                                    .foregroundStyle(Color.privraFilesTint)
                                    .frame(width: 22)
                            }
                            Spacer()
                            Picker("", selection: $retentionDays) {
                                Text("7 Days").tag(7)
                                Text("30 Days").tag(30)
                                Text("90 Days").tag(90)
                            }
                            .frame(width: 140)
                            .labelsHidden()
                        }
                        .padding(.vertical, PrivraSpacing.xs)

                        Divider().background(Color.privraSecondaryText.opacity(0.2))

                        // Export Privacy Report
                        HStack {
                            Label {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Export Privacy Report")
                                        .font(.privraBody)
                                        .foregroundStyle(Color.privraText)
                                    Text("Generate and save a markdown summary of monitored apps and alerts")
                                        .font(.privraCaption)
                                        .foregroundStyle(Color.privraSecondaryText)
                                }
                            } icon: {
                                Image(systemName: "square.and.arrow.up.fill")
                                    .foregroundStyle(Color.privraAccent)
                                    .frame(width: 22)
                            }
                            Spacer()
                            Button {
                                Task { @MainActor in
                                    await ReportExporter.shared.exportReport(graph: PrivacyKnowledgeGraph.shared)
                                }
                            } label: {
                                Text("Export...")
                                    .font(.privraCaption)
                                    .padding(.horizontal, PrivraSpacing.md)
                                    .padding(.vertical, PrivraSpacing.sm)
                                    .background(Color.privraAccent.opacity(0.15))
                                    .foregroundStyle(Color.privraAccent)
                                    .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.sm, style: .continuous))
                            }
                            .buttonStyle(PrivraButtonStyle())
                        }
                        .padding(.vertical, PrivraSpacing.xs)

                        Divider().background(Color.privraSecondaryText.opacity(0.2))

                        // Clear Timeline History
                        HStack {
                            Label {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Clear Timeline History")
                                        .font(.privraBody)
                                        .foregroundStyle(Color.privraText)
                                    Text("Delete all stored privacy monitoring records locally")
                                        .font(.privraCaption)
                                        .foregroundStyle(Color.privraSecondaryText)
                                }
                            } icon: {
                                Image(systemName: "trash.fill")
                                    .foregroundStyle(Color.privraHighRisk)
                                    .frame(width: 22)
                            }
                            Spacer()
                            Button {
                                showClearConfirmation = true
                            } label: {
                                Text("Clear History...")
                                    .font(.privraCaption)
                                    .padding(.horizontal, PrivraSpacing.md)
                                    .padding(.vertical, PrivraSpacing.sm)
                                    .background(Color.privraHighRisk.opacity(0.15))
                                    .foregroundStyle(Color.privraHighRisk)
                                    .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.sm, style: .continuous))
                            }
                            .buttonStyle(PrivraButtonStyle())
                        }
                        .padding(.vertical, PrivraSpacing.xs)
                    }

                    // Diagnostics & Troubleshooting
                    SettingsSectionCard(title: "Diagnostics & Troubleshooting") {
                        HStack {
                            Label {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("System Diagnostics")
                                        .font(.privraBody)
                                        .foregroundStyle(Color.privraText)
                                    Text("Recorded events: \(diagnosticsService.recentLogs.count)")
                                        .font(.privraCaption)
                                        .foregroundStyle(Color.privraSecondaryText)
                                }
                            } icon: {
                                Image(systemName: "ladybug.fill")
                                    .foregroundStyle(Color.privraAccent)
                                    .frame(width: 22)
                            }
                            Spacer()
                            Button {
                                if let url = diagnosticsService.exportLogs() {
                                    NSWorkspace.shared.activateFileViewerSelecting([url])
                                }
                            } label: {
                                Text("Export Diagnostic Logs...")
                                    .font(.privraCaption)
                                    .padding(.horizontal, PrivraSpacing.md)
                                    .padding(.vertical, PrivraSpacing.sm)
                                    .background(Color.privraAccent.opacity(0.15))
                                    .foregroundStyle(Color.privraAccent)
                                    .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.sm, style: .continuous))
                            }
                            .buttonStyle(PrivraButtonStyle())
                        }
                        .padding(.vertical, PrivraSpacing.xs)
                    }

                    Spacer(minLength: PrivraSpacing.xxl)
                }
                .padding(PrivraSpacing.xl)
            }
        }
        .navigationTitle("Settings")
        .onAppear {
            checkFullDiskAccess()
            Task { await notificationService.checkAuthorizationStatus() }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            checkFullDiskAccess()
            Task { await notificationService.checkAuthorizationStatus() }
        }
        .alert("Clear Timeline History?", isPresented: $showClearConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Clear", role: .destructive) {
                PrivacyKnowledgeGraph.shared.clearHistory()
            }
        } message: {
            Text("This action cannot be undone. All locally recorded timeline events and alerts will be permanently removed.")
        }
    }

    private func checkFullDiskAccess() {
        hasFullDiskAccess = FileManager.default.isReadableFile(atPath: "/Library/Application Support/com.apple.TCC/TCC.db")
    }

    private func openSystemSettingsForFullDiskAccess() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
            NSWorkspace.shared.open(url)
        }
    }

    private func syncTheme(_ preference: String) {
        if preference == "light" {
            isDarkMode = false
        } else {
            isDarkMode = true
        }
    }
}

private struct SettingsSectionCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: PrivraSpacing.sm) {
            Text(title.uppercased())
                .font(.privraCaption)
                .foregroundStyle(Color.privraSecondaryText)
                .padding(.horizontal, PrivraSpacing.xs)

            VStack(spacing: PrivraSpacing.sm) {
                content
            }
            .padding(PrivraSpacing.md)
            .privraCard()
        }
    }
}
