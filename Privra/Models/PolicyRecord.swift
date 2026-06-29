import SwiftData
import Foundation

@Model
final class PolicyRecord {
    var id: UUID
    var appBundleId: String
    var appName: String
    var policyURL: String
    var rawText: String?
    var summaryText: String?
    var fetchedAt: Date?
    var previousSummary: String?
    var hasChanges: Bool
    
    init(appBundleId: String, appName: String, policyURL: String) {
        self.id = UUID()
        self.appBundleId = appBundleId
        self.appName = appName
        self.policyURL = policyURL
        self.hasChanges = false
    }
}
