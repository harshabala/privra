import SwiftData
import Foundation

enum PrivacyRisk: Int, Codable, CaseIterable {
    case low = 1
    case medium = 2  
    case high = 3
    
    var label: String {
        switch self {
        case .low: return "Low"
        case .medium: return "Medium"
        case .high: return "High"
        }
    }
    
    var systemSymbol: String {
        switch self {
        case .low: return "checkmark.shield.fill"
        case .medium: return "exclamationmark.shield.fill"
        case .high: return "xmark.shield.fill"
        }
    }
}

@Model
final class PermissionRecord {
    var id: UUID
    var tccService: String       // raw TCC key e.g. "kTCCServiceCamera"
    var friendlyName: String     // e.g. "Camera"
    var isAllowed: Bool
    var lastChecked: Date
    var riskLevel: Int           // PrivacyRisk.rawValue
    
    @Relationship var app: AppRecord?
    
    var risk: PrivacyRisk { PrivacyRisk(rawValue: riskLevel) ?? .low }
    
    init(tccService: String, friendlyName: String, isAllowed: Bool, riskLevel: PrivacyRisk = .low) {
        self.id = UUID()
        self.tccService = tccService
        self.friendlyName = friendlyName
        self.isAllowed = isAllowed
        self.lastChecked = Date()
        self.riskLevel = riskLevel.rawValue
    }
}

extension PermissionRecord: Identifiable, Hashable {
    static func == (lhs: PermissionRecord, rhs: PermissionRecord) -> Bool {
        lhs.id == rhs.id
    }
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
