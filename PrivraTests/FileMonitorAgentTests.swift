import Testing
import Foundation
import SwiftData
@testable import Privra

@MainActor
struct FileMonitorAgentTests {
    @Test func testCalculateSeverity() throws {
        #expect(FileMonitorAgent.calculateSeverity(for: "/Users/test/.ssh/id_rsa") == .high)
        #expect(FileMonitorAgent.calculateSeverity(for: "/Users/test/Library/Keychains/login.keychain-db") == .high)
        #expect(FileMonitorAgent.calculateSeverity(for: "/Users/test/Documents/Report.pdf") == .medium)
        #expect(FileMonitorAgent.calculateSeverity(for: "/Users/test/Downloads/package.zip") == .medium)
        #expect(FileMonitorAgent.calculateSeverity(for: "/Users/test/Pictures/photo.jpg") == .low)
    }
    
    @Test func testShortenPath() throws {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let fullPath = "\(home)/Documents/test.txt"
        let short = FileMonitorAgent.shortenPath(fullPath)
        #expect(short == "~/Documents/test.txt")
        
        let outsidePath = "/var/log/system.log"
        #expect(FileMonitorAgent.shortenPath(outsidePath) == "/var/log/system.log")
    }
    
    @Test func testRunMonitorAsyncAndSeeding() async throws {
        let agent = FileMonitorAgent.shared
        await agent.runMonitorAsync()
        
        #expect(!agent.fileAccessEvents.isEmpty)
        #expect(agent.fileAccessEvents.allSatisfy { $0.type == .fileAccess })
    }
    
    @Test func testRefreshEvents() async throws {
        let agent = FileMonitorAgent.shared
        
        let customEvent = PrivacyEvent(
            type: .fileAccess,
            title: "SecretTestFile.txt",
            detail: "~/Documents/SecretTestFile.txt",
            severity: .high,
            appName: "TestTerminal",
            appBundleId: "com.test.terminal"
        )
        
        PrivacyKnowledgeGraph.shared.addEvent(customEvent)
        agent.refreshEvents()
        
        let found = agent.fileAccessEvents.contains { $0.title == "SecretTestFile.txt" }
        #expect(found)
    }
}
