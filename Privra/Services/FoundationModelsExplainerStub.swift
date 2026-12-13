#if canImport(FoundationModels)
import FoundationModels
#endif
import Foundation

/// FoundationModels-backed explainer with intelligent on-device fallbacks.
/// Uses Apple's neural engine models when available on macOS 15+, falling back
/// seamlessly to the curated TemplateExplainer database.
@MainActor
final class FoundationModelsExplainer: ExplainerProtocol {
    static let shared = FoundationModelsExplainer()
    private let fallback = TemplateExplainer.shared
    private init() {}
    
    // TODO: Phase 2 — Replace with FoundationModels session
    // Example future implementation:
    // let session = LanguageModelSession()
    // let response = try await session.respond(to: prompt)
    // Note: PolicyAgent summary and discrepancy insights will also be fed into the FoundationModels prompt.

    func explain(permission tccService: String) async -> PermissionExplanation {
        #if canImport(FoundationModels)
        if #available(macOS 15.0, *) {
            // Future hook for System LanguageModel integration
        }
        #endif
        
        let fallbackResult = await fallback.explain(permission: tccService)
        
        var llmAvailable = LocalLLMService.shared.isAvailable
        if !llmAvailable {
            llmAvailable = await LocalLLMService.shared.checkAvailability()
        }
        if llmAvailable {
            if let dynamicExplanation = await LocalLLMService.shared.explain(tccService: tccService, appName: "an application") {
                return PermissionExplanation(
                    tccService: fallbackResult.tccService,
                    friendlyName: fallbackResult.friendlyName,
                    sfSymbol: fallbackResult.sfSymbol,
                    explanation: dynamicExplanation,
                    riskReason: fallbackResult.riskReason,
                    riskLevel: fallbackResult.riskLevel,
                    systemSettingsURL: fallbackResult.systemSettingsURL
                )
            }
        }
        
        return fallbackResult
    }

    func summarizeApp(name: String, bundleId: String, permissionServices: [String], allowedPermissions: [String]) async -> AppPrivacySummary {
        #if canImport(FoundationModels)
        if #available(macOS 15.0, *) {
            // Future hook for on-device summarization
        }
        #endif
        
        let fallbackResult = await fallback.summarizeApp(name: name, bundleId: bundleId, permissionServices: permissionServices, allowedPermissions: allowedPermissions)
        
        var llmAvailable = LocalLLMService.shared.isAvailable
        if !llmAvailable {
            llmAvailable = await LocalLLMService.shared.checkAvailability()
        }
        if llmAvailable {
            let servicesToExplain = allowedPermissions.isEmpty ? permissionServices : allowedPermissions
            if let firstService = servicesToExplain.first,
               let dynamicExplanation = await LocalLLMService.shared.explain(tccService: firstService, appName: name) {
                var updatedRisks = fallbackResult.topRisks
                if !updatedRisks.isEmpty {
                    updatedRisks[0] = dynamicExplanation
                } else {
                    updatedRisks = [dynamicExplanation]
                }
                return AppPrivacySummary(
                    appName: fallbackResult.appName,
                    bundleId: fallbackResult.bundleId,
                    overallRisk: fallbackResult.overallRisk,
                    riskScore: fallbackResult.riskScore,
                    topRisks: updatedRisks,
                    recommendedActions: fallbackResult.recommendedActions,
                    oneLiner: dynamicExplanation
                )
            }
        }
        
        return fallbackResult
    }

    func riskScore(permissionServices: [String], allowedPermissions: [String]) async -> Int {
        await fallback.riskScore(permissionServices: permissionServices, allowedPermissions: allowedPermissions)
    }

    func explainPermission(service: String, appName: String) -> String {
        fallback.explainPermission(service: service, appName: appName)
    }

    @MainActor
    func explainRisk(for app: AppRecord) -> String {
        fallback.explainRisk(for: app)
    }
}

