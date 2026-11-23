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

enum PrivacyScoreState: Equatable {
    case notScanned
    case scanNotRead
    case noGrantsRecorded(scannedAt: Date)
    case scored(value: Int, citation: String, scannedAt: Date)

    var numericScore: Int? {
        if case .scored(let value, _, _) = self { return value }
        return nil
    }

    var statusLabel: String {
        switch self {
        case .notScanned:
            return "Not scanned"
        case .scanNotRead:
            return "Scan was not read"
        case .noGrantsRecorded:
            return "No grants recorded"
        case .scored(let value, _, _):
            if value > 80 { return "Secure" }
            if value >= 50 { return "Review needed" }
            return "Action required"
        }
    }
}

@MainActor
final class ScanCoordinator: ObservableObject {
    static let shared = ScanCoordinator()
    
    @Published var isScanning: Bool = false
    @Published var lastScanDate: Date? = nil
    @Published private(set) var lastScanStarted: Date? = nil
    @Published private(set) var hasAttemptedScan = false
    @Published private(set) var lastScanReadTCC = false
    
    private init() {}
    
    func runScan() async {
        guard !isScanning else { return }
        isScanning = true
        defer { isScanning = false }

        let started = Date()
        lastScanStarted = started
        
        // 1. Scan installed applications
        let apps = await AppInventoryAgent.shared.scanInstalledApps()
        
        // 2. Scan TCC permissions. Without Full Disk Access this records nothing.
        let permissions = await PermissionsAgent.shared.scanPermissions()
        lastScanReadTCC = PermissionsAgent.shared.lastScanReadTCC
        hasAttemptedScan = true
        
        // 3. Refresh timeline events
        TimelineAgent.shared.refreshEvents()
        
        // 4. Record scan completion
        lastScanDate = Date()
        
        let detail: String
        if lastScanReadTCC {
            detail = "Read the TCC database. Recorded \(permissions.count) permission rows and \(apps.count) apps."
        } else {
            detail = "Permission database was not read. Full Disk Access is required. Listed \(apps.count) apps. No grants from this Mac were recorded."
        }
        let scanEvent = PrivacyEvent(
            type: .securityAlert,
            title: lastScanReadTCC ? "Privacy Scan Completed" : "Privacy Scan Not Read",
            detail: detail,
            severity: .low,
            appName: "Privra",
            appBundleId: "com.privra.Privra"
        )
        PrivacyKnowledgeGraph.shared.addEvent(scanEvent)
        TimelineAgent.shared.refreshEvents()
    }

    /// Grants inserted by the latest TCC read. Older sample rows are excluded.
    func grantsReadThisScan(from permissions: [PermissionRecord]) -> [PermissionRecord] {
        guard lastScanReadTCC, let lastScanStarted else { return [] }
        return permissions.filter { $0.lastChecked >= lastScanStarted }
    }

    func scoreState(permissions: [PermissionRecord]) -> PrivacyScoreState {
        guard hasAttemptedScan, let lastScanDate else { return .notScanned }
        guard lastScanReadTCC else { return .scanNotRead }
        let readGrants = grantsReadThisScan(from: permissions)
        guard let citation = Self.citation(for: readGrants) else {
            return .noGrantsRecorded(scannedAt: lastScanDate)
        }
        return .scored(
            value: Self.score(for: readGrants),
            citation: citation,
            scannedAt: lastScanDate
        )
    }

    static func score(for permissions: [PermissionRecord]) -> Int {
        var deduction = 0
        for perm in permissions where perm.isAllowed {
            switch perm.risk {
            case .high: deduction += 15
            case .medium: deduction += 5
            case .low: deduction += 2
            }
        }
        return max(0, min(100, 100 - deduction))
    }

    static func citation(for permissions: [PermissionRecord]) -> String? {
        guard let top = permissions.max(by: { deduction(for: $0) < deduction(for: $1) }) else {
            return nil
        }
        let status = top.isAllowed ? "allowed" : "not allowed"
        if let appName = top.app?.name, !appName.isEmpty {
            return "Based on \(top.friendlyName) for \(appName) (\(status))"
        }
        return "Based on \(top.friendlyName) (\(status))"
    }

    private static func deduction(for permission: PermissionRecord) -> Int {
        guard permission.isAllowed else { return 0 }
        switch permission.risk {
        case .high: return 15
        case .medium: return 5
        case .low: return 2
        }
    }
}
