import Foundation
import SQLite3
import SwiftData

@MainActor
final class PermissionsAgent: ObservableObject {
    static let shared = PermissionsAgent()
    @Published var hasFullDiskAccess = false
    /// True only after this process opened the system TCC database.
    @Published private(set) var lastScanReadTCC = false
    private var isScanning = false

    private init() {}
    
    func checkFullDiskAccess() -> Bool {
        let path = "/Library/Application Support/com.apple.TCC/TCC.db"
        return FileManager.default.isReadableFile(atPath: path)
    }
    
    func scanPermissions() async -> [PermissionRecord] {
        guard !isScanning else { return [] }
        isScanning = true
        defer { isScanning = false }

        if checkFullDiskAccess() {
            hasFullDiskAccess = true
            let outcome = scanRealTCCDatabase()
            lastScanReadTCC = outcome.read
            return outcome.records
        } else {
            hasFullDiskAccess = false
            lastScanReadTCC = false
            return []
        }
    }
    
    private func scanRealTCCDatabase() -> (read: Bool, records: [PermissionRecord]) {
        var results: [PermissionRecord] = []
        let path = "/Library/Application Support/com.apple.TCC/TCC.db"
        var db: OpaquePointer?
        
        guard sqlite3_open_v2(path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
            if let db = db { sqlite3_close(db) }
            return (false, [])
        }
        defer { sqlite3_close(db) }
        
        let query = "SELECT service, client, auth_value FROM access;"
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK else {
            return (false, [])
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
        return (true, results)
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
