import Foundation
import AppKit

@MainActor
final class TimelineAgent: ObservableObject {
    static let shared = TimelineAgent()
    
    @Published var recentEvents: [PrivacyEvent] = []
    private var isMonitoring = false
    private var appLaunchObserver: NSObjectProtocol?
    
    private init() {}

    // deinit is not called since TimelineAgent is a @MainActor singleton that lives
    // for the app's lifetime. Cleanup is handled by stopMonitoring() if needed.
    // Removing the deinit body avoids Swift 6 strict concurrency violations.
    
    func startMonitoring() {
        guard !isMonitoring else { return }
        isMonitoring = true
        
        // 1. Load initial events from PrivacyKnowledgeGraph.shared.recentEvents(limit: 100)
        refreshEvents()
        
        // If graph has fewer than 10 events, populate with 15 realistic mock events spanning the last 24 hours (app launches, network connections, permission checks, security scans) so UI looks lively.
        if recentEvents.count < 10 {
            seedInitialSampleEvents()
            refreshEvents()
        }
        
        // 2. Listen for macOS app launch notifications
        appLaunchObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didLaunchApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            // Extract Sendable values here; Notification itself is not Sendable.
            guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  let bundleId = app.bundleIdentifier,
                  let name = app.localizedName else { return }
            Task { @MainActor [weak self] in
                self?.handleAppLaunch(name: name, bundleId: bundleId)
            }
        }
    }
    
    func stopMonitoring() {
        guard isMonitoring else { return }
        isMonitoring = false
        if let appLaunchObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(appLaunchObserver)
            self.appLaunchObserver = nil
        }
    }
    
    func refreshEvents() {
        recentEvents = PrivacyKnowledgeGraph.shared.recentEvents(limit: 200)
    }
    
    private func handleAppLaunch(name: String, bundleId: String) {
              
        let event = PrivacyEvent(
            type: .appLaunched,
            title: "App Launched: \(name)",
            detail: "\(name) (\(bundleId)) started running.",
            severity: .low,
            appName: name,
            appBundleId: bundleId
        )
        PrivacyKnowledgeGraph.shared.addEvent(event)
        refreshEvents()
    }
    
    private func seedInitialSampleEvents() {
        let samples = [
            ("Safari", "com.apple.Safari", EventType.networkConnection, "Connected to google-analytics.com", PrivacyRisk.medium),
            ("Zoom", "com.zoom.us", EventType.permissionGranted, "Accessed Microphone and Camera", PrivacyRisk.high),
            ("Slack", "com.tinyspeck.slackmacgap", EventType.appLaunched, "Slack launched in background", PrivacyRisk.low),
            ("System", "com.apple.systempreferences", EventType.policyChange, "Updated TCC privacy rules", PrivacyRisk.low),
            ("Chrome", "com.google.Chrome", EventType.fileAccess, "Accessed Downloads folder", PrivacyRisk.medium),
            ("Privra Scan", "com.privra.Privra", EventType.securityAlert, "Detected unencrypted network request", PrivacyRisk.high),
            ("Terminal", "com.apple.Terminal", EventType.fileAccess, "Accessed Documents folder", PrivacyRisk.medium),
            ("Discord", "com.hnc.Discord", EventType.permissionGranted, "Accessed Microphone", PrivacyRisk.high),
            ("Mail", "com.apple.mail", EventType.networkConnection, "Connected to imap.mail.me.com", PrivacyRisk.low),
            ("Spotify", "com.spotify.client", EventType.appLaunched, "Spotify launched by user", PrivacyRisk.low),
            ("Dropbox", "com.getdropbox.dropbox", EventType.fileAccess, "Synced files in ~/Dropbox", PrivacyRisk.medium),
            ("1Password", "com.1password.1password", EventType.appLaunched, "1Password unlocked", PrivacyRisk.low),
            ("System", "com.apple.systempreferences", EventType.permissionRevoked, "Revoked Location access for Weather", PrivacyRisk.low),
            ("WhatsApp", "net.whatsapp.WhatsApp", EventType.permissionGranted, "Accessed Contacts", PrivacyRisk.medium),
            ("Privra Guard", "com.privra.Privra", EventType.securityAlert, "Background app attempted silent audio recording", PrivacyRisk.high)
        ]
        
        for (i, sample) in samples.enumerated() {
            let event = PrivacyEvent(
                type: sample.2,
                title: "\(sample.0): \(sample.2.rawValue)",
                detail: sample.3,
                severity: sample.4,
                appName: sample.0,
                appBundleId: sample.1
            )
            // Offset timestamp back across the last 24 hours
            event.timestamp = Date().addingTimeInterval(-Double(i * 5400 + 600))
            PrivacyKnowledgeGraph.shared.addEvent(event)
        }
    }
}
