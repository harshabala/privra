import SwiftData
import Foundation
import AppKit

@Model
final class AppRecord {
    var id: UUID
    var name: String
    var bundleId: String
    var version: String
    var iconData: Data?
    var appPath: String
    var riskScore: Int  // 0-100
    var lastScanned: Date
    var isSystemApp: Bool
    
    @Relationship(deleteRule: .cascade, inverse: \PermissionRecord.app)
    var permissions: [PermissionRecord]
    
    @Relationship(deleteRule: .cascade, inverse: \PrivacyEvent.app)
    var events: [PrivacyEvent]
    
    init(name: String, bundleId: String, version: String, appPath: String, isSystemApp: Bool = false) {
        self.id = UUID()
        self.name = name
        self.bundleId = bundleId
        self.version = version
        self.appPath = appPath
        self.riskScore = 0
        self.lastScanned = Date()
        self.isSystemApp = isSystemApp
        self.permissions = []
        self.events = []
    }
}

extension AppRecord: Identifiable, Hashable {
    static func == (lhs: AppRecord, rhs: AppRecord) -> Bool {
        lhs.id == rhs.id
    }
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
