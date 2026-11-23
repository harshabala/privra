//
//  NetworkView.swift
//  Privra
//
//  Rich SwiftUI view displaying monitored network activity, summary statistics,
//  filtering, and detail inspector for tracker risk assessment.
//

import SwiftUI
import AppKit

@MainActor
struct NetworkView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject private var monitor = NetworkMonitorAgent.shared
    @ObservedObject private var graph = PrivacyKnowledgeGraph.shared
    
    @State private var events: [NetworkEvent] = []
    @State private var searchText = ""
    @State private var selectedFilter: FilterOption = .all
    @State private var selectedEvent: NetworkEvent?
    @State private var isScanning = false
    
    enum FilterOption: String, CaseIterable {
        case all = "All"
        case trackers = "Flagged Trackers"
        case established = "Established"
        case listening = "Listening"
    }
    
    var flaggedTrackersCount: Int {
        events.filter { $0.isTracker }.count
    }
    
    var filteredEvents: [NetworkEvent] {
        events.filter { event in
            let matchesFilter: Bool
            switch selectedFilter {
            case .all:
                matchesFilter = true
            case .trackers:
                matchesFilter = event.isTracker
            case .established:
                matchesFilter = event.connectionState.uppercased() == "ESTABLISHED"
            case .listening:
                matchesFilter = event.connectionState.uppercased() == "LISTEN"
            }
            
            if !matchesFilter { return false }
            
            let trimmedSearch = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmedSearch.isEmpty { return true }
            
            let appMatch = event.appName.localizedCaseInsensitiveContains(trimmedSearch)
            let domainMatch = event.domain.localizedCaseInsensitiveContains(trimmedSearch)
            let ipMatch = (event.ipAddress ?? "").localizedCaseInsensitiveContains(trimmedSearch)
            
            return appMatch || domainMatch || ipMatch
        }
    }
    
    var body: some View {
        HSplitView {
            // LEFT PANE — Summary cards, filter, search, and events list
            VStack(spacing: 0) {
                // Summary Stats Header
                VStack(spacing: PrivraSpacing.md) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Network")
                                .font(.privraLargeTitle)
                                .foregroundStyle(Color.privraText)
                            Text("Connections from an lsof scan. Not a packet capture, and not leak detection.")
                                .font(.privraCaption)
                                .foregroundStyle(Color.privraSecondaryText)
                        }
                        Spacer()
                        
                        Button(action: {
                            if monitor.isMonitoring {
                                monitor.stopMonitoring()
                            } else {
                                monitor.startMonitoring()
                            }
                        }) {
                            HStack(spacing: PrivraSpacing.sm) {
                                Image(systemName: monitor.isMonitoring ? "stop.circle.fill" : "play.circle.fill")
                                Text(monitor.isMonitoring ? "Stop connection scan" : "Start connection scan")
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(monitor.isMonitoring ? Color.privraHighRisk : Color.privraAccent)

                        Button(action: { scanNetwork() }) {
                            HStack(spacing: PrivraSpacing.sm) {
                                Group {
                                    if isScanning {
                                        ProgressView()
                                            .controlSize(.small)
                                            .transition(.opacity)
                                    } else {
                                        Image(systemName: "arrow.clockwise")
                                            .transition(.opacity)
                                    }
                                }
                                .animation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion), value: isScanning)
                                Text("Scan Now")
                            }
                        }
                        .buttonStyle(PrivraButtonStyle())
                        .disabled(isScanning)
                    }
                    
                    HStack(spacing: PrivraSpacing.md) {
                        summaryCard(title: "Total Events", value: "\(events.count)", icon: "network", color: .privraAccent)
                        summaryCard(title: "Stored rows", value: "\(monitor.activeConnectionsCount)", icon: "bolt.horizontal.circle.fill", color: .privraAccent)
                        summaryCard(title: "Flagged Trackers", value: "\(flaggedTrackersCount)", icon: "exclamationmark.triangle.fill", color: .privraHighRisk)
                    }
                }
                .padding()
                .background(Color.privraSurface.opacity(0.5))
                
                // Filter Picker
                Picker("Filter", selection: $selectedFilter) {
                    ForEach(FilterOption.allCases, id: \.self) { opt in
                        Text(opt.rawValue).tag(opt)
                    }
                }
                .pickerStyle(.segmented)
                .padding()
                
                // List
                if filteredEvents.isEmpty {
                    Spacer()
                    EmptyStateView(
                        title: "No Network Events Found",
                        subtitle: "Scan Now reads current connections with lsof. Nothing is shown until that scan returns rows.",
                        systemImage: "wifi.slash",
                        actionTitle: "Scan Now",
                        action: { scanNetwork() }
                    )
                    .transition(PrivraMotion.transition(
                        .asymmetric(
                            insertion: .opacity.combined(with: .offset(y: 8)),
                            removal: .opacity
                        ),
                        reduceMotion: reduceMotion
                    ))
                    Spacer()
                } else {
                    List(filteredEvents, selection: $selectedEvent) { event in
                        eventRow(event)
                            .contentShape(Rectangle())
                            .tag(event)
                    }
                    .animation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion), value: selectedFilter)
                    .animation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion), value: searchText)
                    .transition(PrivraMotion.transition(
                        .asymmetric(
                            insertion: .opacity.combined(with: .offset(y: 8)),
                            removal: .opacity
                        ),
                        reduceMotion: reduceMotion
                    ))
                }
            }
            .animation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion), value: filteredEvents.isEmpty)
            .frame(minWidth: 420)
            .navigationTitle("Network Activity")
            .searchable(text: $searchText, prompt: "Search app, domain, or IP...")
            
            // RIGHT PANE — Inspector Detail
            if let selectedEvent = selectedEvent {
                NetworkEventInspectorView(event: selectedEvent)
                    .frame(minWidth: 300)
                    .transition(PrivraMotion.transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity), reduceMotion: reduceMotion))
            } else {
                EmptyStateView(
                    title: "Select an Event",
                    subtitle: "Choose a network event from the list to view full IP, port, and tracker risk details.",
                    systemImage: "sidebar.right"
                )
                .frame(minWidth: 300)
                .transition(PrivraMotion.transition(.opacity, reduceMotion: reduceMotion))
            }
        }
        .animation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion), value: selectedEvent != nil)
        .background(Color.privraBackground)
        .onAppear { refreshEvents() }
        .onReceive(monitor.$activeConnectionsCount) { _ in
            refreshEvents()
        }
    }
    
    private func summaryCard(title: String, value: String, icon: String, color: Color) -> some View {
        HStack(spacing: PrivraSpacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundStyle(color)
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.privraHeadline)
                    .monospacedDigit()
                    .foregroundStyle(Color.privraText)
                Text(title)
                    .font(.privraCaption)
                    .foregroundStyle(Color.privraSecondaryText)
            }
            Spacer()
        }
        .padding(PrivraSpacing.sm)
        .background(Color.privraSurface)
        .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.sm))
    }
    
    private func eventRow(_ event: NetworkEvent) -> some View {
        HStack(spacing: PrivraSpacing.md) {
            // App Icon or Symbol
            if let app = event.app, let data = app.iconData, let nsImage = NSImage(data: data) {
                Image(nsImage: nsImage)
                    .resizable()
                    .frame(width: 28, height: 28)
            } else {
                Image(systemName: event.isTracker ? "exclamationmark.shield.fill" : "network")
                    .font(.system(size: 24))
                    .foregroundStyle(event.isTracker ? Color.privraHighRisk : Color.privraAccent)
            }
            
            // App & Domain info
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(event.appName.isEmpty ? "Unknown Process" : event.appName)
                        .font(.privraBody)
                        .foregroundStyle(Color.privraText)
                    if let pid = event.processId {
                        Text("PID: \(pid)")
                            .font(.privraCaption)
                            .monospacedDigit()
                            .foregroundStyle(Color.privraSecondaryText)
                    }
                }
                Text(event.domain.isEmpty ? event.extractedIP : event.domain)
                    .font(.privraCaption)
                    .foregroundStyle(Color.privraSecondaryText)
            }
            
            Spacer()
            
            // Timestamp
            Text(event.timestamp.formatted(date: .omitted, time: .shortened))
                .font(.privraCaption)
                .monospacedDigit()
                .foregroundStyle(Color.privraSecondaryText)
            
            // Tracker badge
            if event.isTracker {
                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.triangle.fill")
                    Text(event.trackerCategory ?? "Tracker")
                }
                .font(.privraCaption)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.privraHighRisk)
                .foregroundStyle(Color.white)
                .clipShape(Capsule())
            } else {
                Text(event.connectionState)
                    .font(.privraCaption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.privraSurface)
                    .foregroundStyle(Color.privraText)
                    .clipShape(Capsule())
            }
        }
        .padding(.vertical, 4)
    }
    
    private func refreshEvents() {
        events = graph.recentNetworkEvents(limit: 500)
    }
    
    private func scanNetwork() {
        Task {
            isScanning = true
            _ = await monitor.runMonitor()
            refreshEvents()
            isScanning = false
        }
    }
}

// MARK: - Inspector Detail View

@MainActor
struct NetworkEventInspectorView: View {
    let event: NetworkEvent
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: PrivraSpacing.lg) {
                // Header
                HStack(spacing: PrivraSpacing.md) {
                    Image(systemName: event.isTracker ? "exclamationmark.triangle.fill" : "globe")
                        .font(.system(size: 36))
                        .foregroundStyle(event.isTracker ? Color.privraHighRisk : Color.privraAccent)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(event.appName.isEmpty ? "Unknown Process" : event.appName)
                            .font(.privraTitle)
                            .foregroundStyle(Color.privraText)
                        if let pid = event.processId {
                            Text("Process ID: \(pid)")
                                .font(.privraCaption)
                                .monospacedDigit()
                                .foregroundStyle(Color.privraSecondaryText)
                        }
                    }
                }
                
                Divider()
                
                // Tracker Risk Assessment
                if event.isTracker {
                    VStack(alignment: .leading, spacing: PrivraSpacing.sm) {
                        HStack {
                            Image(systemName: "shield.slash.fill")
                                .foregroundStyle(Color.privraHighRisk)
                            Text("Tracker Risk Assessment")
                                .font(.privraHeadline)
                                .foregroundStyle(Color.privraHighRisk)
                        }
                        Text("The domain matched a built-in name list (\(event.trackerCategory ?? "unspecified")). That is not a leak finding and not a malware verdict.")
                            .font(.privraBody)
                            .foregroundStyle(Color.privraText)
                    }
                    .padding()
                    .background(Color.privraHighRisk.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.md))
                    .overlay(
                        RoundedRectangle(cornerRadius: PrivraRadius.md)
                            .stroke(Color.privraHighRisk, lineWidth: 1)
                    )
                } else {
                    VStack(alignment: .leading, spacing: PrivraSpacing.sm) {
                        HStack {
                            Image(systemName: "network")
                                .foregroundStyle(Color.privraSecondaryText)
                                .accessibilityHidden(true)
                            Text("Not on the name list")
                                .font(.privraHeadline)
                                .foregroundStyle(Color.privraText)
                        }
                        Text("This row is an lsof connection. It was not checked against a leak or malware list.")
                            .font(.privraBody)
                            .foregroundStyle(Color.privraSecondaryText)
                    }
                    .padding()
                    .background(Color.privraSurface)
                    .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.md))
                }
                
                // Connection Details Group
                VStack(alignment: .leading, spacing: PrivraSpacing.md) {
                    Text("Connection Details")
                        .font(.privraHeadline)
                        .foregroundStyle(Color.privraText)
                    
                    detailRow(label: "Remote Domain", value: event.domain.isEmpty ? "None resolved" : event.domain)
                    detailRow(label: "IP Address", value: event.extractedIP)
                    detailRow(label: "Port", value: event.extractedPort)
                    detailRow(label: "Protocol", value: event.protocolType)
                    detailRow(label: "State", value: event.connectionState)
                    detailRow(label: "Timestamp", value: event.timestamp.formatted(date: .abbreviated, time: .standard))
                }
                .padding()
                .background(Color.privraSurface)
                .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.md))
                
                Spacer()
            }
            .padding()
        }
        .background(Color.privraBackground)
    }
    
    private func detailRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.privraBody)
                .foregroundStyle(Color.privraSecondaryText)
            Spacer()
            Text(value)
                .font(.privraBody)
                .foregroundStyle(Color.privraText)
                .monospaced()
        }
    }
}
