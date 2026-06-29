//
//  DiagnosticsService.swift
//  Privra
//
//  Production diagnostics and unified logging service with structured OSLog support and in-memory ring buffer.
//

import Foundation
import Combine
import OSLog

@MainActor
final class DiagnosticsService: ObservableObject {
    static let shared = DiagnosticsService()

    static let general = Logger(subsystem: "com.privra.app", category: "General")
    static let scan = Logger(subsystem: "com.privra.app", category: "Scanning")
    static let network = Logger(subsystem: "com.privra.app", category: "Network")

    @Published var recentLogs: [String] = []

    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        return formatter
    }()

    private init() {}

    func log(_ message: String, category: String = "General", type: OSLogType = .default) {
        switch category.lowercased() {
        case "scanning", "scan":
            Self.scan.log(level: type, "\(message)")
        case "network":
            Self.network.log(level: type, "\(message)")
        default:
            Self.general.log(level: type, "\(message)")
        }

        let timestamp = dateFormatter.string(from: Date())
        let typeStr = typeString(for: type)
        let formattedEntry = "[\(timestamp)] [\(category)] [\(typeStr)] \(message)"

        recentLogs.append(formattedEntry)
        if recentLogs.count > 500 {
            recentLogs.removeFirst(recentLogs.count - 500)
        }
    }

    func exportLogs() -> URL? {
        let logContent = recentLogs.joined(separator: "\n")
        let tempDir = FileManager.default.temporaryDirectory
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let filename = "Privra-Diagnostics-\(formatter.string(from: Date())).log"
        let fileURL = tempDir.appendingPathComponent(filename)

        do {
            try logContent.write(to: fileURL, atomically: true, encoding: .utf8)
            return fileURL
        } catch {
            Self.general.log(level: .error, "Failed to export logs: \(error.localizedDescription)")
            return nil
        }
    }

    private func typeString(for type: OSLogType) -> String {
        switch type {
        case .debug: return "DEBUG"
        case .info: return "INFO"
        case .error: return "ERROR"
        case .fault: return "FAULT"
        default: return "DEFAULT"
        }
    }
}
