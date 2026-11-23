import SwiftData
import Foundation

enum RecordedSample {
    static let titlePrefix = "Sample: "
    static let detailPrefix = "Sample data, not from this Mac. "

    static func isSampleTitle(_ title: String) -> Bool {
        title.hasPrefix(titlePrefix)
    }

    static func markedTitle(_ title: String) -> String {
        isSampleTitle(title) ? title : titlePrefix + title
    }

    static func markedDetail(_ detail: String) -> String {
        detail.hasPrefix(detailPrefix) ? detail : detailPrefix + detail
    }
}

enum EventType: String, Codable, CaseIterable {
    case appLaunched = "App Launched"
    case appInstalled = "App Installed"
    case permissionGranted = "Permission Granted"
    case permissionRevoked = "Permission Revoked"
    case networkConnection = "Network Connection"
    case fileAccess = "File Access"
    case policyChange = "Policy Change"
    case securityAlert = "Security Alert"
    
    var systemSymbol: String {
        switch self {
        case .appLaunched: return "app.badge.fill"
        case .appInstalled: return "square.and.arrow.down.fill"
        case .permissionGranted: return "checkmark.shield.fill"
        case .permissionRevoked: return "xmark.shield.fill"
        case .networkConnection: return "network"
        case .fileAccess: return "doc.fill"
        case .policyChange: return "doc.text.fill"
        case .securityAlert: return "exclamationmark.triangle.fill"
        }
    }
}

@Model
final class PrivacyEvent {
    var id: UUID
    var timestamp: Date
    var eventType: String        // EventType.rawValue
    var title: String
    var detail: String
    var severity: Int           // PrivacyRisk.rawValue
    var appName: String         // denormalized for fast display
    var appBundleId: String
    
    @Relationship var app: AppRecord?
    
    var type: EventType { EventType(rawValue: eventType) ?? .appLaunched }
    var risk: PrivacyRisk { PrivacyRisk(rawValue: severity) ?? .low }
    
    init(type: EventType, title: String, detail: String, severity: PrivacyRisk = .low, appName: String = "", appBundleId: String = "") {
        self.id = UUID()
        self.timestamp = Date()
        self.eventType = type.rawValue
        self.title = title
        self.detail = detail
        self.severity = severity.rawValue
        self.appName = appName
        self.appBundleId = appBundleId
    }
}

extension PrivacyEvent: Identifiable, Hashable {
    static func == (lhs: PrivacyEvent, rhs: PrivacyEvent) -> Bool {
        lhs.id == rhs.id
    }
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
