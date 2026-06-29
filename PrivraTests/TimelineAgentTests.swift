import Testing
import Foundation
import SwiftData
@testable import Privra

@MainActor
struct TimelineAgentTests {
    @Test func testStartMonitoringAndSeeding() async throws {
        let agent = TimelineAgent.shared
        
        // Start monitoring should populate initial sample events if < 10
        agent.startMonitoring()
        
        #expect(!agent.recentEvents.isEmpty)
        #expect(agent.recentEvents.count >= 10)
    }
    
    @Test func testRefreshEvents() async throws {
        let agent = TimelineAgent.shared
        
        let customEvent = PrivacyEvent(
            type: .securityAlert,
            title: "Test Security Alert",
            detail: "Testing TimelineAgent refresh",
            severity: .high,
            appName: "TestApp",
            appBundleId: "com.test.app"
        )
        
        PrivacyKnowledgeGraph.shared.addEvent(customEvent)
        agent.refreshEvents()
        
        let found = agent.recentEvents.contains { $0.title == "Test Security Alert" }
        #expect(found)
    }
    
    @Test func testStopMonitoring() async throws {
        let agent = TimelineAgent.shared
        agent.startMonitoring()
        agent.stopMonitoring()
        
        // Ensure calling startMonitoring again works cleanly
        agent.startMonitoring()
        #expect(!agent.recentEvents.isEmpty)
    }
}
