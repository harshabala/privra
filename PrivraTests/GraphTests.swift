import Testing
import SwiftData
@testable import Privra

@MainActor
struct GraphTests {
    @Test func testAddAndQueryApp() async throws {
        let app = AppRecord(name: "TestApp", bundleId: "com.test.app", version: "1.0", appPath: "/Applications/Test.app")
        app.riskScore = 75
        // Basic property test
        #expect(app.name == "TestApp")
        #expect(app.bundleId == "com.test.app")
        #expect(app.riskScore == 75)
    }
    
    @Test func testPermissionRecord() {
        let perm = PermissionRecord(tccService: "kTCCServiceCamera", friendlyName: "Camera", isAllowed: true, riskLevel: .high)
        #expect(perm.tccService == "kTCCServiceCamera")
        #expect(perm.isAllowed == true)
        #expect(perm.risk == .high)
    }
    
    @Test func testPrivacyEventTypes() {
        let event = PrivacyEvent(type: .permissionGranted, title: "Camera Access", detail: "Zoom granted camera", severity: .high, appName: "Zoom", appBundleId: "us.zoom.xos")
        #expect(event.type == .permissionGranted)
        #expect(event.appName == "Zoom")
        #expect(event.risk == .high)
    }
    
    @Test func testAllEventTypes() {
        for eventType in EventType.allCases {
            let event = PrivacyEvent(type: eventType, title: "Test", detail: "Test detail")
            #expect(event.type == eventType)
            #expect(!event.type.systemSymbol.isEmpty)
        }
    }
    
    @Test func testRiskLevels() {
        #expect(PrivacyRisk.low.rawValue == 1)
        #expect(PrivacyRisk.medium.rawValue == 2)
        #expect(PrivacyRisk.high.rawValue == 3)
        #expect(PrivacyRisk.high.label == "High")
    }
    
    // MARK: - Persistence Round-Trip Tests
    
    @Test func testGraphAddAndQueryApp() async throws {
        let schema = Schema([AppRecord.self, PermissionRecord.self, PrivacyEvent.self, NetworkEvent.self, PolicyRecord.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: config)
        let context = ModelContext(container)
        
        let app = AppRecord(name: "Safari", bundleId: "com.apple.Safari", version: "17.0", appPath: "/Applications/Safari.app")
        context.insert(app)
        try context.save()
        
        let descriptor = FetchDescriptor<AppRecord>()
        let results = try context.fetch(descriptor)
        #expect(results.count == 1)
        #expect(results.first?.name == "Safari")
    }
    
    @Test func testGraphPermissionRoundTrip() async throws {
        let schema = Schema([AppRecord.self, PermissionRecord.self, PrivacyEvent.self, NetworkEvent.self, PolicyRecord.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: config)
        let context = ModelContext(container)
        
        let perm = PermissionRecord(tccService: "kTCCServiceCamera", friendlyName: "Camera", isAllowed: true, riskLevel: .high)
        context.insert(perm)
        try context.save()
        
        let descriptor = FetchDescriptor<PermissionRecord>()
        let results = try context.fetch(descriptor)
        #expect(results.count == 1)
        #expect(results.first?.isAllowed == true)
        #expect(results.first?.risk == .high)
    }
}
