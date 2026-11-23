//
//  ReportExporter.swift
//  Privra
//
//  Generates and exports Markdown privacy summary reports via NSSavePanel.
//

import Foundation
import AppKit
import UniformTypeIdentifiers

@MainActor
final class ReportExporter {
    static let shared = ReportExporter()
    
    private init() {}
    
    func generateMarkdownReport(graph: PrivacyKnowledgeGraph) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        let dateString = formatter.string(from: Date())
        
        var md = "# Privra Privacy Report\n\n"
        md += "Generated on: **\(dateString)**\n\n"
        
        md += "## Executive Summary\n\n"
        let scoreState = ScanCoordinator.shared.scoreState(permissions: graph.allPermissions())
        switch scoreState {
        case .notScanned:
            md += "- **Privacy Score:** Not scanned\n"
        case .scanNotRead:
            md += "- **Privacy Score:** Not scanned. The permission database was not read.\n"
        case .noGrantsRecorded(let scannedAt):
            md += "- **Privacy Score:** No grants recorded. Scanned \(formatter.string(from: scannedAt)).\n"
        case .scored(let value, let citation, let scannedAt):
            md += "- **Privacy Score:** \(value) / 100. \(citation). Scanned \(formatter.string(from: scannedAt)).\n"
        }
        md += "- **Installed apps:** \(graph.appCount)\n"
        let cutoff = Date().addingTimeInterval(-86400)
        let alerts = graph.recentEvents(limit: 1000).filter {
            $0.timestamp >= cutoff && $0.risk == .high && !RecordedSample.isSampleTitle($0.title)
        }.count
        md += "- **Recent high-severity events, excluding samples (24h):** \(alerts)\n\n"
        
        let apps = graph.queryApps().sorted { $0.riskScore > $1.riskScore }
        md += "## Monitored Applications\n\n"
        if apps.isEmpty {
            md += "*No monitored applications recorded.*\n\n"
        } else {
            md += "| Application | Bundle ID | Risk Score |\n"
            md += "| :--- | :--- | :--- |\n"
            for app in apps {
                md += "| \(app.name) | `\(app.bundleId)` | \(app.riskScore) |\n"
            }
            md += "\n"
        }
        
        let events = graph.recentEvents(limit: 50)
        md += "## Recent Privacy Events\n\n"
        if events.isEmpty {
            md += "*No recent privacy events recorded.*\n\n"
        } else {
            md += "| Timestamp | App | Permission / Action | Risk |\n"
            md += "| :--- | :--- | :--- | :--- |\n"
            for event in events {
                let eventTime = formatter.string(from: event.timestamp)
                let riskStr: String
                switch event.risk {
                case .high: riskStr = "High"
                case .medium: riskStr = "Medium"
                case .low: riskStr = "Low"
                }
                md += "| \(eventTime) | \(event.appName) | \(event.eventType) | \(riskStr) |\n"
            }
            md += "\n"
        }
        
        return md
    }
    
    @discardableResult
    func exportReport(graph: PrivacyKnowledgeGraph) async -> Bool {
        let content = generateMarkdownReport(graph: graph)
        
        let savePanel = NSSavePanel()
        savePanel.title = "Export Privacy Report"
        savePanel.nameFieldStringValue = "Privra_Privacy_Report.md"
        if let mdType = UTType(filenameExtension: "md") {
            savePanel.allowedContentTypes = [mdType, .plainText]
        } else {
            savePanel.allowedContentTypes = [.plainText]
        }
        savePanel.canCreateDirectories = true
        
        let response = savePanel.runModal()
        if response == .OK, let url = savePanel.url {
            do {
                try content.write(to: url, atomically: true, encoding: .utf8)
                return true
            } catch {
                print("[ReportExporter] Failed to write file: \(error)")
                return false
            }
        }
        return false
    }
}
