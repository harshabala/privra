import Testing
import Foundation
@testable import Privra

@MainActor
struct PolicyAgentTests {
    
    @Test("Test curated policies dictionary mapping")
    func testCuratedPoliciesMapping() {
        let agent = PolicyAgent.shared
        #expect(!agent.curatedPolicies.isEmpty)
        #expect(agent.curatedPolicies["com.google.Chrome"] != nil)
        #expect(agent.curatedPolicies["com.apple.Safari"] != nil)
        #expect(agent.curatedPolicies["com.tinyspeck.slackmacgap"] != nil)
        #expect(agent.curatedPolicies["us.zoom.xos"] != nil)
    }
    
    @Test("Test fetchPolicy creates or updates PolicyRecord")
    func testFetchPolicyRecordCreation() async {
        let agent = PolicyAgent.shared
        let app = AppRecord(
            name: "Safari",
            bundleId: "com.apple.Safari",
            version: "17.0",
            appPath: "/Applications/Safari.app"
        )
        
        let record = await agent.fetchPolicy(for: app)
        #expect(record.appBundleId == "com.apple.Safari")
        #expect(record.appName == "Safari")
        #expect(record.policyURL == "https://www.apple.com/legal/privacy/en-ww/")
        #expect(record.summaryText != nil)
    }
    
    @Test("Test discrepancy analysis with active high-risk permissions")
    func testDiscrepancyAnalysis() async {
        let agent = PolicyAgent.shared
        let perm = PermissionRecord(
            tccService: "kTCCServiceScreenCapture",
            friendlyName: "Screen Recording",
            isAllowed: true,
            riskLevel: .high
        )
        
        let app = AppRecord(
            name: "UnknownApp",
            bundleId: "com.test.unknownapp",
            version: "1.0",
            appPath: "/Applications/UnknownApp.app"
        )
        app.permissions = [perm]
        
        let record = await agent.fetchPolicy(for: app)
        #expect(record.summaryText?.contains("High-Risk Access: Screen Recording permission granted") == true)
    }
}
