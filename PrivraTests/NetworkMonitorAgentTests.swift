//
//  NetworkMonitorAgentTests.swift
//  PrivraTests
//
//  Unit tests for NetworkMonitorAgent parsing, tracker identification, and monitoring behavior.
//

import Testing
import Foundation
@testable import Privra

@MainActor
struct NetworkMonitorAgentTests {
    
    @Test("Test lsof output parsing")
    func testLsofParsing() {
        let sampleLsof = """
        COMMAND     PID USER   FD   TYPE DEVICE SIZE/OFF NODE NAME
        Safari     1234 user   12u  IPv4 0x1234      0t0  TCP 192.168.1.5:54321->142.250.190.46:443 (ESTABLISHED)
        Slack      5678 user   14u  IPv4 0x5678      0t0  TCP 192.168.1.5:54322->52.85.12.44:443 (ESTABLISHED)
        Mail       9012 user    8u  IPv6 0x9012      0t0  TCP [fe80::1]:50000->[2607:f8b0:4005::10]:993 (ESTABLISHED)
        System        1 root    4u  IPv4 0x0001      0t0  UDP *:53
        """
        
        let parsed = NetworkMonitorAgent.parseLsofOutput(sampleLsof)
        #expect(parsed.count == 4)
        
        let safari = parsed[0]
        #expect(safari.command == "Safari")
        #expect(safari.pid == 1234)
        #expect(safari.connectionType == "TCP")
        #expect(safari.localAddress == "192.168.1.5:54321")
        #expect(safari.remoteAddress == "142.250.190.46")
        #expect(safari.remotePort == "443")
        #expect(safari.state == "ESTABLISHED")
        
        let slack = parsed[1]
        #expect(slack.command == "Slack")
        #expect(slack.remoteAddress == "52.85.12.44")
        #expect(slack.remotePort == "443")
        
        let mail = parsed[2]
        #expect(mail.command == "Mail")
        #expect(mail.remoteAddress == "2607:f8b0:4005::10")
        #expect(mail.remotePort == "993")
        
        let sys = parsed[3]
        #expect(sys.command == "System")
        #expect(sys.connectionType == "UDP")
        #expect(sys.remoteAddress == "*")
    }
    
    @Test("Test tracker domain identification")
    func testTrackerIdentification() {
        let monitor = NetworkMonitorAgent.shared
        let needles: [(domain: String, category: String)] = [
            ("analytics.google-analytics.com", "Analytics"),
            ("www.googletagmanager.com", "Analytics"),
            ("api.mixpanel.com", "Analytics"),
            ("cdn.segment.io", "Analytics"),
            ("api.segment.com", "Analytics"),
            ("api.amplitude.com", "Analytics"),
            ("data.flurry.com", "Analytics"),
            ("reports.crashlytics.com", "Crash Reporting"),
            ("o0.ingest.sentry.io", "Crash Reporting"),
            ("notify.bugsnag.com", "Crash Reporting"),
            ("telemetry.apptigent.com", "Telemetry"),
            ("api.appdynamics.com", "Telemetry"),
            ("browser-intake-datadoghq.com", "Telemetry"),
            ("http-intake.logs.datadog.com", "Telemetry"),
            ("ingest.newrelic.com", "Telemetry"),
            ("secure.doubleclick.net", "Advertising"),
            ("www.googleadservices.com", "Advertising"),
            ("clicks.appsflyer.com", "Advertising"),
            ("app.adjust.com", "Advertising"),
            ("api2.branch.io", "Advertising"),
            ("graph.facebook.com", "Social Tracker"),
            ("www.facebook.com", "Social Tracker"),
        ]
        for row in needles {
            #expect(monitor.identifyTracker(domain: row.domain) == row.category, "\(row.domain)")
        }
        #expect(monitor.identifyTracker(domain: "apple.com") == nil)
        #expect(monitor.identifyTracker(domain: "github.com") == nil)
    }
    
    @Test("Test address and port parsing helper")
    func testAddressAndPortParsing() {
        let p1 = NetworkMonitorAgent.parseAddressAndPort("192.168.1.1:8080")
        #expect(p1.address == "192.168.1.1")
        #expect(p1.port == "8080")
        
        let p2 = NetworkMonitorAgent.parseAddressAndPort("[2001:db8::1]:443")
        #expect(p2.address == "2001:db8::1")
        #expect(p2.port == "443")
        
        let p3 = NetworkMonitorAgent.parseAddressAndPort("localhost")
        #expect(p3.address == "localhost")
        #expect(p3.port == "*")
    }
    
    @Test("Test runMonitor creates events and sets metadata")
    func testRunMonitorAndMetadata() async {
        let monitor = NetworkMonitorAgent.shared
        let events = await monitor.runMonitor()
        
        #expect(!events.isEmpty)
        #expect(monitor.activeConnectionsCount > 0)
        
        if let first = events.first {
            let meta = monitor.metadata(for: first.id)
            #expect(meta != nil)
            #expect(first.processId != nil)
            #expect(!first.protocolType.isEmpty)
        }
    }
}
