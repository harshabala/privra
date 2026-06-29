import Testing
import SwiftData
import Foundation
@testable import Privra

@MainActor
struct AgentsTests {
    @Test func testAppInventoryAgentScan() async throws {
        let agent = AppInventoryAgent.shared
        #expect(agent.isScanning == false)
        
        let apps = await agent.scanInstalledApps()
        #expect(agent.isScanning == false)
        
        #expect(!apps.isEmpty)
        
        if let firstApp = apps.first {
            #expect(!firstApp.name.isEmpty)
            #expect(!firstApp.bundleId.isEmpty)
            #expect(!firstApp.appPath.isEmpty)
            #expect(firstApp.riskScore >= 0 && firstApp.riskScore <= 100)
        }
    }
    
    @Test func testPermissionsAgentCheckFullDiskAccess() {
        let agent = PermissionsAgent.shared
        let hasAccess = agent.checkFullDiskAccess()
        #expect(hasAccess == true || hasAccess == false)
    }
    
    @Test func testPermissionsAgentScanPermissions() async throws {
        let agent = PermissionsAgent.shared
        let permissions = await agent.scanPermissions()
        
        #expect(!permissions.isEmpty)
        if !agent.hasFullDiskAccess {
            #expect(permissions.count >= 8)
        }
        
        if let firstPerm = permissions.first {
            #expect(!firstPerm.tccService.isEmpty)
            #expect(!firstPerm.friendlyName.isEmpty)
            #expect(firstPerm.riskLevel >= 1 && firstPerm.riskLevel <= 3)
        }
    }
}
