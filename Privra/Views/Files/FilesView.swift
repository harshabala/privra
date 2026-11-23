//
//  FilesView.swift
//  Privra
//
//  Comprehensive SwiftUI dashboard for file access monitoring across macOS directories.
//

import SwiftUI
import AppKit

@MainActor
struct FilesView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject private var monitor = FileMonitorAgent.shared
    @State private var selectedCategory: String = "All"
    @State private var searchText: String = ""
    
    let categories = ["All", "Documents", "Desktop", "Downloads", "System/Library"]
    
    var topAccessingApp: (name: String, count: Int) {
        let counts = Dictionary(grouping: monitor.fileAccessEvents, by: { $0.appName })
            .mapValues { $0.count }
        if let max = counts.max(by: { $0.value < $1.value }) {
            return (max.key, max.value)
        }
        return ("None", 0)
    }
    
    var filteredEvents: [PrivacyEvent] {
        var events = monitor.fileAccessEvents
        if selectedCategory != "All" {
            if selectedCategory == "Documents" {
                events = events.filter { $0.detail.lowercased().contains("documents") }
            } else if selectedCategory == "Desktop" {
                events = events.filter { $0.detail.lowercased().contains("desktop") }
            } else if selectedCategory == "Downloads" {
                events = events.filter { $0.detail.lowercased().contains("downloads") }
            } else if selectedCategory == "System/Library" {
                events = events.filter {
                    let lower = $0.detail.lowercased()
                    return lower.contains("library") || lower.contains("system") || lower.contains(".ssh") || lower.contains("keychains") || lower.contains("tcc")
                }
            }
        }
        if !searchText.isEmpty {
            events = events.filter {
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                $0.appName.localizedCaseInsensitiveContains(searchText) ||
                $0.detail.localizedCaseInsensitiveContains(searchText)
            }
        }
        return events
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header & Refresh Button
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Files")
                        .font(.privraLargeTitle)
                        .foregroundStyle(Color.privraText)
                    Text("Recent modification times in a few folders. Process names are guessed from the file type. Sample rows are labeled. This is not a live access log.")
                        .font(.privraBody)
                        .foregroundStyle(Color.privraSecondaryText)
                }
                Spacer()
                Button(action: {
                    monitor.runMonitor()
                }) {
                    HStack(spacing: PrivraSpacing.sm) {
                        if monitor.isMonitoring {
                            ProgressView()
                                .controlSize(.small)
                        }
                        Text(monitor.isMonitoring ? "Scanning..." : "Scan Now")
                    }
                }
                .buttonStyle(PrivraButtonStyle())
                .disabled(monitor.isMonitoring)
            }
            .padding()
            
            // Header Cards
            HStack(spacing: PrivraSpacing.md) {
                summaryCard(
                    title: "Total Accesses",
                    value: "\(monitor.fileAccessEvents.count)",
                    icon: "doc.on.doc.fill",
                    color: .privraFilesTint
                )
                summaryCard(
                    title: "Sensitive Access",
                    value: "\(monitor.fileAccessEvents.filter { $0.risk == .high }.count)",
                    icon: "exclamationmark.lock.fill",
                    color: .privraHighRisk
                )
                summaryCard(
                    title: "Top App",
                    value: topAccessingApp.name,
                    subtitle: "\(topAccessingApp.count) accesses",
                    icon: "app.badge.fill",
                    color: .privraAppsTint
                )
            }
            .padding(.horizontal)
            .padding(.bottom)
            
            // Search Bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(Color.privraSecondaryText)
                TextField("Search files, apps, or paths...", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.privraBody)
                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Color.privraSecondaryText)
                    }
                    .buttonStyle(PrivraButtonStyle())
                }
            }
            .padding(PrivraSpacing.sm)
            .background(Color.privraSurface)
            .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.sm))
            .padding(.horizontal)
            .padding(.bottom)
            
            // Category Filter Chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: PrivraSpacing.sm) {
                    ForEach(categories, id: \.self) { cat in
                        Button(action: {
                            withAnimation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion)) { selectedCategory = cat }
                        }) {
                            Text(cat)
                                .font(.privraCaption)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 6)
                                .background(selectedCategory == cat ? Color.privraAccent : Color.privraSurface)
                                .foregroundStyle(selectedCategory == cat ? Color.black : Color.privraText)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(PrivraButtonStyle())
                    }
                }
                .padding(.horizontal)
            }
            .padding(.bottom)
            
            // List View
            if filteredEvents.isEmpty {
                EmptyStateView(
                    title: "No File Activity Found",
                    subtitle: "No file access matches your filter criteria or recent scan.",
                    systemImage: "doc.magnifyingglass",
                    actionTitle: "Scan Now",
                    action: { monitor.runMonitor() }
                )
                .transition(PrivraMotion.transition(
                    .asymmetric(
                        insertion: .opacity.combined(with: .offset(y: 8)),
                        removal: .opacity
                    ),
                    reduceMotion: reduceMotion
                ))
            } else {
                ScrollView {
                    LazyVStack(spacing: PrivraSpacing.md) {
                        ForEach(filteredEvents) { event in
                            fileRow(event)
                        }
                    }
                    .padding()
                }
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
        .background(Color.privraBackground)
        .onAppear {
            monitor.refreshEvents()
            if monitor.fileAccessEvents.isEmpty {
                monitor.runMonitor()
            }
        }
    }
    
    private func summaryCard(title: String, value: String, subtitle: String? = nil, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: PrivraSpacing.xs) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                Text(title)
                    .font(.privraCaption)
                    .foregroundStyle(Color.privraSecondaryText)
                Spacer()
            }
            Text(value)
                .font(.privraTitle)
                .monospacedDigit()
                .foregroundStyle(Color.privraText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            if let subtitle = subtitle {
                Text(subtitle)
                    .font(.privraFootnote)
                    .foregroundStyle(Color.privraSecondaryText)
            }
        }
        .privraCard()
    }
    
    private func fileRow(_ event: PrivacyEvent) -> some View {
        HStack(spacing: PrivraSpacing.md) {
            ZStack {
                Circle()
                    .fill(riskColor(for: event.risk).opacity(0.15))
                    .frame(width: 40, height: 40)
                Image(systemName: event.risk == .high ? "exclamationmark.lock.fill" : (event.risk == .medium ? "folder.fill" : "doc.fill"))
                    .foregroundStyle(riskColor(for: event.risk))
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(event.appName.isEmpty ? "Unknown App" : event.appName)
                        .font(.privraHeadline)
                        .foregroundStyle(Color.privraText)
                    if RecordedSample.isSampleTitle(event.title) {
                        SampleBadge()
                    }
                    
                    Text("•")
                        .foregroundStyle(Color.privraSecondaryText)
                    
                    Text(event.title)
                        .font(.privraBody)
                        .foregroundStyle(Color.privraText)
                }
                
                HStack(spacing: PrivraSpacing.xs) {
                    Text(event.detail)
                        .font(.privraSubbody)
                        .foregroundStyle(Color.privraSecondaryText)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .help(event.detail)
                    
                    Button(action: {
                        revealInFinder(path: event.detail)
                    }) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.privraAccent)
                    }
                    .buttonStyle(PrivraButtonStyle())
                    .help("Reveal in Finder")
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text(riskTitle(for: event.risk))
                    .font(.privraCaption)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(riskColor(for: event.risk).opacity(0.15))
                    .foregroundStyle(riskColor(for: event.risk))
                    .clipShape(Capsule())
                
                Text(formattedDate(event.timestamp))
                    .font(.privraFootnote)
                    .monospacedDigit()
                    .foregroundStyle(Color.privraSecondaryText)
            }
        }
        .privraCard()
    }
    
    private func revealInFinder(path: String) {
        var fullPath = path
        if path.hasPrefix("~") {
            let home = FileManager.default.homeDirectoryForCurrentUser.path
            fullPath = home + path.dropFirst()
        }
        NSWorkspace.shared.selectFile(fullPath, inFileViewerRootedAtPath: "")
    }
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
    
    private func riskColor(for risk: PrivacyRisk) -> Color {
        switch risk {
        case .high: return Color.privraHighRisk
        case .medium: return Color.privraMediumRisk
        case .low: return Color.privraLowRisk
        }
    }
    
    private func riskTitle(for risk: PrivacyRisk) -> String {
        switch risk {
        case .high: return "High Risk"
        case .medium: return "Medium Risk"
        case .low: return "Low Risk"
        }
    }
}
