import SwiftData
import Foundation

@MainActor
final class PrivacyKnowledgeGraph: ObservableObject {
    let container: ModelContainer
    @Published var containerError: Error?
    var context: ModelContext { container.mainContext }

    static let shared = PrivacyKnowledgeGraph()

    private init() {
        let schema = Schema([
            AppRecord.self,
            PermissionRecord.self,
            PrivacyEvent.self,
            NetworkEvent.self,
            PolicyRecord.self
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            container = try ModelContainer(for: schema, configurations: config)
        } catch {
            print("SwiftData error, falling back to in-memory store: \(error)")
            containerError = error
            container = try! ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        }
    }
    
    // MARK: - App Operations
    
    func addApp(_ app: AppRecord) {
        context.insert(app)
        save()
    }
    
    func queryApps() -> [AppRecord] {
        let descriptor = FetchDescriptor<AppRecord>(sortBy: [SortDescriptor(\.riskScore, order: .reverse)])
        return (try? context.fetch(descriptor)) ?? []
    }
    
    func app(for bundleId: String) -> AppRecord? {
        let descriptor = FetchDescriptor<AppRecord>(predicate: #Predicate { $0.bundleId == bundleId })
        return (try? context.fetch(descriptor))?.first
    }
    
    // MARK: - Permission Operations
    
    func addPermission(_ permission: PermissionRecord) {
        context.insert(permission)
        save()
    }
    
    func queryPermissions(for app: AppRecord) -> [PermissionRecord] {
        return app.permissions
    }
    
    func allPermissions() -> [PermissionRecord] {
        let descriptor = FetchDescriptor<PermissionRecord>(sortBy: [SortDescriptor(\.riskLevel, order: .reverse)])
        return (try? context.fetch(descriptor)) ?? []
    }
    
    // MARK: - Event Operations
    
    func addEvent(_ event: PrivacyEvent) {
        context.insert(event)
        save()
    }
    
    func recentEvents(limit: Int = 500) -> [PrivacyEvent] {
        var descriptor = FetchDescriptor<PrivacyEvent>(sortBy: [SortDescriptor(\.timestamp, order: .reverse)])
        descriptor.fetchLimit = limit
        return (try? context.fetch(descriptor)) ?? []
    }
    
    func events(for bundleId: String, limit: Int = 100) -> [PrivacyEvent] {
        var descriptor = FetchDescriptor<PrivacyEvent>(
            predicate: #Predicate { $0.appBundleId == bundleId },
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        descriptor.fetchLimit = limit
        return (try? context.fetch(descriptor)) ?? []
    }
    
    // MARK: - Network Operations
    
    func addNetworkEvent(_ event: NetworkEvent) {
        context.insert(event)
        save()
    }
    
    func recentNetworkEvents(limit: Int = 100) -> [NetworkEvent] {
        var descriptor = FetchDescriptor<NetworkEvent>(sortBy: [SortDescriptor(\.timestamp, order: .reverse)])
        descriptor.fetchLimit = limit
        return (try? context.fetch(descriptor)) ?? []
    }
    
    // MARK: - Score & Stats

    var appCount: Int {
        queryApps().count
    }

    var recentHighSeverityCount: Int {
        let twentyFourHoursAgo = Date().addingTimeInterval(-86400)
        return recentEvents(limit: 1000).filter { $0.timestamp >= twentyFourHoursAgo && $0.risk == .high }.count
    }

    var privacyScore: Int {
        let apps = queryApps()
        let avgRisk = apps.isEmpty ? 0 : (apps.reduce(0) { $0 + $1.riskScore } / apps.count)
        let baseScore = 100 - avgRisk
        let penalty = 5 * recentHighSeverityCount
        return max(0, min(100, baseScore - penalty))
    }

    // MARK: - History

    func clearHistory() {
        do {
            try context.delete(model: PrivacyEvent.self)
            try context.save()
        } catch {
            print("[PrivacyKnowledgeGraph] clearHistory error: \(error)")
        }
    }

    // MARK: - Private

    private func save() {
        do {
            try context.save()
        } catch {
            print("[PrivacyKnowledgeGraph] Save error: \(error)")
        }
    }
}
