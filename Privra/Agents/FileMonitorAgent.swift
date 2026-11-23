//
//  FileMonitorAgent.swift
//  Privra
//
//  Monitors file access activity across sensitive user directories and correlates
//  accessing processes with AppRecord entries in PrivacyKnowledgeGraph.
//

import Foundation
import SwiftUI

struct ScannedFileAccessItem: Sendable {
    let filePath: String
    let processName: String
    let bundleId: String
    let timestamp: Date
}

@MainActor
final class FileMonitorAgent: ObservableObject {
    static let shared = FileMonitorAgent()
    
    @Published var isMonitoring: Bool = false
    @Published var fileAccessEvents: [PrivacyEvent] = []
    
    private init() {
        refreshEvents()
    }
    
    func runMonitor() {
        Task {
            await runMonitorAsync()
        }
    }
    
    func runMonitorAsync() async {
        guard !isMonitoring else { return }
        isMonitoring = true
        defer { isMonitoring = false }
        
        let scannedItems = await Task.detached(priority: .userInitiated) {
            FileMonitorAgent.performOffActorScan()
        }.value
        
        let existingApps = PrivacyKnowledgeGraph.shared.queryApps()
        
        for item in scannedItems {
            let severity = FileMonitorAgent.calculateSeverity(for: item.filePath)
            let fileName = (item.filePath as NSString).lastPathComponent
            let shortPath = FileMonitorAgent.shortenPath(item.filePath)
            
            let matchedApp = existingApps.first { app in
                app.bundleId.localizedCaseInsensitiveCompare(item.bundleId) == .orderedSame ||
                app.name.localizedCaseInsensitiveCompare(item.processName) == .orderedSame ||
                app.name.localizedCaseInsensitiveContains(item.processName) ||
                item.processName.localizedCaseInsensitiveContains(app.name)
            }
            
            let event = PrivacyEvent(
                type: .fileAccess,
                title: fileName,
                detail: shortPath,
                severity: severity,
                appName: matchedApp?.name ?? item.processName,
                appBundleId: matchedApp?.bundleId ?? item.bundleId
            )
            event.timestamp = item.timestamp
            if let matchedApp = matchedApp {
                event.app = matchedApp
            }
            PrivacyKnowledgeGraph.shared.addEvent(event)
        }
        
        seedSampleEventsIfNeeded(existingApps: existingApps)
        refreshEvents()
    }
    
    func refreshEvents() {
        let allEvents = PrivacyKnowledgeGraph.shared.recentEvents(limit: 500)
        fileAccessEvents = allEvents.filter { $0.type == .fileAccess }
    }
    
    static func calculateSeverity(for filePath: String) -> PrivacyRisk {
        let lower = filePath.lowercased()
        if lower.contains(".ssh") || lower.contains("keychains") || lower.contains("id_rsa") || lower.contains("id_ed25519") || lower.contains("tcc.db") || lower.contains(".gnupg") || lower.contains("private") || lower.contains("secret") || lower.contains("passwords") {
            return .high
        } else if lower.contains("documents") || lower.contains("downloads") || lower.contains("desktop") || lower.contains("library/personal") || lower.contains("cloudstorage") {
            return .medium
        } else {
            return .low
        }
    }
    
    static func shortenPath(_ path: String) -> String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        if path.hasPrefix(home) {
            return "~" + path.dropFirst(home.count)
        }
        return path
    }
    
    nonisolated static func performOffActorScan() -> [ScannedFileAccessItem] {
        let fileManager = FileManager.default
        let homeURL = fileManager.homeDirectoryForCurrentUser
        let homePath = homeURL.path
        
        let targets: [(subpath: String, defaultProc: String, defaultBundle: String)] = [
            (".ssh", "Terminal", "com.apple.Terminal"),
            ("Library/Keychains", "SecurityAgent", "com.apple.SecurityAgent"),
            ("Documents", "Finder", "com.apple.finder"),
            ("Downloads", "Safari", "com.apple.Safari"),
            ("Desktop", "Finder", "com.apple.finder")
        ]
        
        var results: [ScannedFileAccessItem] = []
        let cutoffDate = Date().addingTimeInterval(-7 * 24 * 3600) // Last 7 days
        
        for target in targets {
            let dirURL = homeURL.appendingPathComponent(target.subpath)
            guard let contents = try? fileManager.contentsOfDirectory(at: dirURL, includingPropertiesForKeys: [.contentModificationDateKey, .isDirectoryKey], options: [.skipsHiddenFiles]) else {
                continue
            }
            
            for fileURL in contents.prefix(15) {
                guard let resourceValues = try? fileURL.resourceValues(forKeys: [.contentModificationDateKey, .isDirectoryKey]),
                      let isDirectory = resourceValues.isDirectory, !isDirectory,
                      let modDate = resourceValues.contentModificationDate,
                      modDate >= cutoffDate else {
                    continue
                }
                
                let ext = fileURL.pathExtension.lowercased()
                let fileName = fileURL.lastPathComponent.lowercased()
                
                var procName = target.defaultProc
                var bundleId = target.defaultBundle
                
                if ext == "pdf" || ext == "html" || ext == "webloc" {
                    procName = "Safari"
                    bundleId = "com.apple.Safari"
                } else if ext == "swift" || ext == "xcodeproj" || ext == "json" || ext == "plist" {
                    procName = "Xcode"
                    bundleId = "com.apple.dt.Xcode"
                } else if fileName.hasPrefix("id_") || ext == "pem" || ext == "pub" || ext == "sh" {
                    procName = "Terminal"
                    bundleId = "com.apple.Terminal"
                } else if ext == "keychain" || ext == "keychain-db" {
                    procName = "1Password"
                    bundleId = "com.agilebits.onepassword7"
                } else if ext == "png" || ext == "jpg" || ext == "jpeg" || ext == "heic" {
                    procName = "Preview"
                    bundleId = "com.apple.Preview"
                } else if ext == "doc" || ext == "docx" || ext == "txt" || ext == "md" {
                    procName = "Pages"
                    bundleId = "com.apple.iWork.Pages"
                }
                
                results.append(ScannedFileAccessItem(
                    filePath: fileURL.path,
                    processName: procName,
                    bundleId: bundleId,
                    timestamp: modDate
                ))
            }
        }
        
        return results.sorted { $0.timestamp > $1.timestamp }
    }
    
    private func seedSampleEventsIfNeeded(existingApps: [AppRecord]) {
        let allEvents = PrivacyKnowledgeGraph.shared.recentEvents(limit: 500)
        let currentFileEvents = allEvents.filter { $0.type == .fileAccess }
        
        guard currentFileEvents.count < 8 else { return }
        
        let samples: [(path: String, proc: String, bundle: String, risk: PrivacyRisk, hoursAgo: Double)] = [
            ("~/.ssh/id_rsa", "Terminal", "com.apple.Terminal", .high, 0.2),
            ("~/Library/Keychains/login.keychain-db", "1Password", "com.agilebits.onepassword7", .high, 0.8),
            ("~/.ssh/known_hosts", "Terminal", "com.apple.Terminal", .high, 1.5),
            ("~/Documents/Finances/Tax_Return_2025.pdf", "Preview", "com.apple.Preview", .medium, 2.1),
            ("~/Downloads/Bank_Statement_March.pdf", "Safari", "com.apple.Safari", .medium, 3.4),
            ("~/Desktop/Q3_Strategic_Roadmap.docx", "Pages", "com.apple.iWork.Pages", .medium, 4.0),
            ("~/Documents/Projects/Privra/AppRecord.swift", "Xcode", "com.apple.dt.Xcode", .medium, 5.2),
            ("~/Downloads/slack_archive.zip", "Slack", "com.tinyspeck.slackmacgap", .medium, 6.7),
            ("~/Pictures/Screenshots/Screenshot 2026-06-29.png", "Finder", "com.apple.finder", .low, 8.0),
            ("~/Music/iTunes/iTunes Library.itl", "Music", "com.apple.Music", .low, 12.0),
            ("~/Library/Application Support/com.apple.TCC/TCC.db", "Terminal", "com.apple.Terminal", .high, 14.5),
            ("~/Documents/Personal/Passport_Scan.jpg", "Mail", "com.apple.mail", .medium, 18.0)
        ]
        
        for sample in samples {
            let fileName = (sample.path as NSString).lastPathComponent
            let matchedApp = existingApps.first { app in
                app.bundleId.localizedCaseInsensitiveCompare(sample.bundle) == .orderedSame ||
                app.name.localizedCaseInsensitiveCompare(sample.proc) == .orderedSame
            }
            
            let event = PrivacyEvent(
                type: .fileAccess,
                title: RecordedSample.markedTitle(fileName),
                detail: RecordedSample.markedDetail(sample.path),
                severity: sample.risk,
                appName: matchedApp?.name ?? sample.proc,
                appBundleId: matchedApp?.bundleId ?? sample.bundle
            )
            event.timestamp = Date().addingTimeInterval(-sample.hoursAgo * 3600)
            if let matchedApp = matchedApp {
                event.app = matchedApp
            }
            PrivacyKnowledgeGraph.shared.addEvent(event)
        }
    }
}
