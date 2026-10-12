import Foundation
import SQLite3
import SwiftData

@MainActor
final class PermissionsAgent: ObservableObject {
    static let shared = PermissionsAgent()
    nonisolated static let tccDatabasePath = "/Library/Application Support/com.apple.TCC/TCC.db"
    nonisolated static let fullDiskAccessSettingsURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles")
    @Published var hasFullDiskAccess = false
    private var isScanning = false

    private init() {}
    
    func checkFullDiskAccess() -> Bool {
        FileManager.default.isReadableFile(atPath: Self.tccDatabasePath)
    }
    
    func scanPermissions() async -> [PermissionRecord] {
        guard !isScanning else { return [] }
        isScanning = true
        defer { isScanning = false }

        if checkFullDiskAccess() {
            hasFullDiskAccess = true
            return scanRealTCCDatabase()
        } else {
            hasFullDiskAccess = false
            return generateMockPermissions()
        }
    }
    
    private func scanRealTCCDatabase() -> [PermissionRecord] {
        var results: [PermissionRecord] = []
        let path = Self.tccDatabasePath
        var db: OpaquePointer?
        
        guard sqlite3_open_v2(path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
            if let db = db { sqlite3_close(db) }
            return []
        }
        defer { sqlite3_close(db) }
        
        let query = "SELECT service, client, auth_value FROM access;"
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK else {
            return []
        }
        defer { sqlite3_finalize(statement) }
        
        while sqlite3_step(statement) == SQLITE_ROW {
            guard let servicePtr = sqlite3_column_text(statement, 0),
                  let clientPtr = sqlite3_column_text(statement, 1) else {
                continue
            }
            let service = String(cString: UnsafeRawPointer(servicePtr).assumingMemoryBound(to: CChar.self))
            let client = String(cString: UnsafeRawPointer(clientPtr).assumingMemoryBound(to: CChar.self))
            let authValue = sqlite3_column_int(statement, 2)
            let isAllowed = (authValue != 0)
            
            let mapping = mapService(service)
            let perm = PermissionRecord(tccService: service, friendlyName: mapping.friendlyName, isAllowed: isAllowed, riskLevel: mapping.risk)
            
            if let app = PrivacyKnowledgeGraph.shared.app(for: client) {
                perm.app = app
                app.permissions.append(perm)
            }
            PrivacyKnowledgeGraph.shared.addPermission(perm)
            results.append(perm)
        }
        
        try? PrivacyKnowledgeGraph.shared.context.save()
        return results
    }
    
    private func generateMockPermissions() -> [PermissionRecord] {
        let mockData: [(bundleId: String, appName: String, service: String, isAllowed: Bool)] = [
            ("com.zoom.us", "Zoom", "kTCCServiceCamera", true),
            ("com.zoom.us", "Zoom", "kTCCServiceMicrophone", true),
            ("com.zoom.us", "Zoom", "kTCCServiceScreenCapture", true),
            ("com.zoom.us", "Zoom", "kTCCServiceCalendar", true),
            ("com.google.Chrome", "Google Chrome", "kTCCServiceCamera", true),
            ("com.google.Chrome", "Google Chrome", "kTCCServiceMicrophone", true),
            ("com.google.Chrome", "Google Chrome", "kTCCServiceLocation", true),
            ("com.tinyspeck.slackmacgap", "Slack", "kTCCServiceCamera", true),
            ("com.tinyspeck.slackmacgap", "Slack", "kTCCServiceMicrophone", true),
            ("com.tinyspeck.slackmacgap", "Slack", "kTCCServicePhotos", false),
            ("com.apple.Safari", "Safari", "kTCCServiceLocation", true),
            ("com.apple.Safari", "Safari", "kTCCServiceBluetoothAlways", false)
        ]
        
        let saveToGraph = PrivacyKnowledgeGraph.shared.allPermissions().isEmpty
        var records: [PermissionRecord] = []
        
        for item in mockData {
            let mapping = mapService(item.service)
            let perm = PermissionRecord(tccService: item.service, friendlyName: mapping.friendlyName, isAllowed: item.isAllowed, riskLevel: mapping.risk)
            records.append(perm)
            
            if saveToGraph {
                var app = PrivacyKnowledgeGraph.shared.app(for: item.bundleId)
                if app == nil {
                    let isSystem = item.bundleId.hasPrefix("com.apple.")
                    let newApp = AppRecord(name: item.appName, bundleId: item.bundleId, version: "1.0", appPath: "/Applications/\(item.appName).app", isSystemApp: isSystem)
                    newApp.riskScore = isSystem ? 0 : 50
                    PrivacyKnowledgeGraph.shared.addApp(newApp)
                    app = newApp
                }
                if let app = app {
                    perm.app = app
                    app.permissions.append(perm)
                    if mapping.risk == .high {
                        app.riskScore = max(app.riskScore, 75)
                    }
                }
                PrivacyKnowledgeGraph.shared.addPermission(perm)
            }
        }
        
        if saveToGraph {
            try? PrivacyKnowledgeGraph.shared.context.save()
        }
        
        return records
    }
    
    private func mapService(_ service: String) -> (friendlyName: String, risk: PrivacyRisk) {
        switch service {
        case "kTCCServiceCamera": return ("Camera", .high)
        case "kTCCServiceMicrophone": return ("Microphone", .high)
        case "kTCCServiceScreenCapture": return ("Screen Recording", .high)
        case "kTCCServiceAccessibility": return ("Accessibility", .high)
        case "kTCCServiceSystemPolicyAllFiles": return ("Full Disk Access", .high)
        case "kTCCServiceListenEvent": return ("Input Monitoring", .high)
        case "kTCCServicePostEvent": return ("Input Control", .high)
        case "kTCCServiceAddressBook": return ("Contacts", .medium)
        case "kTCCServiceCalendar": return ("Calendar", .medium)
        case "kTCCServiceReminders": return ("Reminders", .medium)
        case "kTCCServicePhotos": return ("Photos", .medium)
        case "kTCCServiceLocation": return ("Location", .medium)
        case "kTCCServiceBluetoothAlways": return ("Bluetooth", .medium)
        default:
            let clean = service.replacingOccurrences(of: "kTCCService", with: "")
            return (clean, .low)
        }
    }
}
