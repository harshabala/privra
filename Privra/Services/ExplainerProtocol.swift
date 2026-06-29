import Foundation

// MARK: - Data Structures

struct PermissionExplanation: Sendable {
    let tccService: String
    let friendlyName: String
    let sfSymbol: String
    let explanation: String        // Plain language: what the app can do
    let riskReason: String         // Why it's risky
    let riskLevel: RiskLevel
    let systemSettingsURL: String  // Deep link to System Settings pane

    enum RiskLevel: Int, Sendable {
        case low = 1, medium = 2, high = 3
        var label: String {
            switch self { case .low: "Low"; case .medium: "Medium"; case .high: "High" }
        }
    }
}

struct AppPrivacySummary: Sendable {
    let appName: String
    let bundleId: String
    let overallRisk: PermissionExplanation.RiskLevel
    let riskScore: Int                    // 0-100
    let topRisks: [String]                // Top 3 risk reasons
    let recommendedActions: [String]      // e.g. "Revoke Accessibility access"
    let oneLiner: String                  // e.g. "Zoom has broad system access — review carefully"
}

// MARK: - Protocol

@MainActor
protocol ExplainerProtocol: Sendable {
    /// Explain a TCC permission in plain language
    func explain(permission tccService: String) async -> PermissionExplanation

    /// Summarize an app's privacy posture (accepts raw data to avoid model coupling)
    func summarizeApp(name: String, bundleId: String, permissionServices: [String], allowedPermissions: [String]) async -> AppPrivacySummary

    /// Compute a 0-100 risk score
    func riskScore(permissionServices: [String], allowedPermissions: [String]) async -> Int

    /// Formats a synchronous explanation string for display in UI
    func explainPermission(service: String, appName: String) -> String
}

