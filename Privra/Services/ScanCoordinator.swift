//
//  ScanCoordinator.swift
//  Privra
//
//  Orchestrates system-wide privacy scans across AppInventoryAgent, PermissionsAgent, and TimelineAgent.
//

import Foundation
import SwiftUI
import Combine

extension Notification.Name {
    static let privraDidTriggerScan = Notification.Name("privraDidTriggerScan")
    static let privraNavigateToDashboard = Notification.Name("privraNavigateToDashboard")
}

@MainActor
final class ScanCoordinator: ObservableObject {
    static let shared = ScanCoordinator()
    
    @Published var isScanning: Bool = false
    @Published var lastScanDate: Date? = nil
    
    private init() {}
    
    func runScan() async {
        guard !isScanning else { return }
        isScanning = true
        defer { isScanning = false }
        
        // 1. Scan installed applications
        let apps = await AppInventoryAgent.shared.scanInstalledApps()
        
        // 2. Scan TCC permissions
        let permissions = await PermissionsAgent.shared.scanPermissions()
        
        // 3. Refresh timeline events
        TimelineAgent.shared.refreshEvents()
        
        // 4. Record scan completion
        lastScanDate = Date()
        
        // Log privacy event for scan completion
        let scanEvent = PrivacyEvent(
            type: .securityAlert,
            title: "Privacy Scan Completed",
            detail: "Scanned \(apps.count) apps and \(permissions.count) permission records.",
            severity: .low,
            appName: "Privra",
            appBundleId: "com.privra.Privra"
        )
        PrivacyKnowledgeGraph.shared.addEvent(scanEvent)
        TimelineAgent.shared.refreshEvents()
    }
}
