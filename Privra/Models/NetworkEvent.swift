import SwiftData
import Foundation

@Model
final class NetworkEvent {
    var id: UUID
    var timestamp: Date
    var appName: String
    var appBundleId: String
    var domain: String
    var ipAddress: String?
    var bytesOut: Int64
    var bytesIn: Int64
    var isBlocked: Bool
    var trackerCategory: String?  // e.g. "Analytics", "Advertising"
    
    init(appName: String, appBundleId: String, domain: String, isBlocked: Bool = false) {
        self.id = UUID()
        self.timestamp = Date()
        self.appName = appName
        self.appBundleId = appBundleId
        self.domain = domain
        self.bytesOut = 0
        self.bytesIn = 0
        self.isBlocked = isBlocked
    }
}
