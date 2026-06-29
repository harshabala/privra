import Testing
import Foundation
@testable import Privra

@MainActor
struct ReportExporterTests {
    @Test func testGenerateMarkdownReport() {
        let exporter = ReportExporter.shared
        let graph = PrivacyKnowledgeGraph.shared
        let report = exporter.generateMarkdownReport(graph: graph)
        #expect(report.contains("# Privra Privacy Report"))
        #expect(report.contains("Executive Summary"))
        #expect(report.contains("Monitored Applications"))
    }
}
