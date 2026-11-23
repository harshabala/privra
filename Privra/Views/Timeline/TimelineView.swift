import SwiftUI

@MainActor
struct TimelineView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject private var graph = PrivacyKnowledgeGraph.shared
    @ObservedObject private var timelineAgent = TimelineAgent.shared
    @State private var searchText = ""
    @State private var selectedSeverity: String = "All"
    
    let severities = ["All", "High Risk", "Medium Risk", "Low Risk"]
    
    var events: [PrivacyEvent] {
        let base = timelineAgent.recentEvents.isEmpty ? graph.recentEvents(limit: 200) : timelineAgent.recentEvents
        return base.filter { event in
            let matchesSearch = searchText.isEmpty || event.title.localizedCaseInsensitiveContains(searchText) || event.appName.localizedCaseInsensitiveContains(searchText) || event.detail.localizedCaseInsensitiveContains(searchText)
            let matchesSeverity: Bool
            switch selectedSeverity {
            case "High Risk": matchesSeverity = event.risk == .high
            case "Medium Risk": matchesSeverity = event.risk == .medium
            case "Low Risk": matchesSeverity = event.risk == .low
            default: matchesSeverity = true
            }
            return matchesSearch && matchesSeverity
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Privacy Timeline")
                    .font(.privraLargeTitle)
                    .foregroundStyle(Color.privraText)
                Spacer()
                Button(action: { timelineAgent.startMonitoring() }) {
                    Label("Start Live Feed", systemImage: "dot.radiowaves.left.and.right")
                }
                .buttonStyle(PrivraButtonStyle())
            }
            .padding()
            
            // Search & Filter
            HStack {
                TextField("Search events...", text: $searchText)
                    .textFieldStyle(.roundedBorder)
                
                Picker("Severity", selection: $selectedSeverity) {
                    ForEach(severities, id: \.self) { s in Text(s).tag(s) }
                }
                .pickerStyle(.menu)
                .frame(width: 150)
            }
            .padding(.horizontal)
            .padding(.bottom)
            
            // Events List
            if events.isEmpty {
                EmptyStateView(title: "No Events Found", subtitle: "Start monitoring or adjust filters to view activity.", systemImage: "clock.arrow.circlepath")
                    .transition(PrivraMotion.transition(
                        .asymmetric(
                            insertion: .opacity.combined(with: .offset(y: 8)),
                            removal: .opacity
                        ),
                        reduceMotion: reduceMotion
                    ))
            } else {
                ScrollView {
                    LazyVStack(spacing: PrivraSpacing.sm) {
                        ForEach(events) { event in
                            eventRow(event)
                        }
                    }
                    .animation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion), value: selectedSeverity)
                    .animation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion), value: searchText)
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
        .animation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion), value: events.isEmpty)
        .background(Color.privraBackground)
        .onAppear {
            timelineAgent.startMonitoring()
        }
    }
    
    private func eventRow(_ event: PrivacyEvent) -> some View {
        HStack(alignment: .top, spacing: PrivraSpacing.md) {
            Image(systemName: event.type.systemSymbol)
                .font(.system(size: 20))
                .foregroundStyle(event.risk == .high ? Color.privraHighRisk : (event.risk == .medium ? Color.privraMediumRisk : Color.privraAccent))
                .frame(width: 32, height: 32)
                .background(Color.privraBackground)
                .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(event.title).font(.privraTitle).foregroundStyle(Color.privraText)
                    if RecordedSample.isSampleTitle(event.title) {
                        SampleBadge()
                    }
                    Spacer()
                    Text(event.risk.label + " risk")
                        .font(.privraCaption)
                        .foregroundStyle(event.risk == .high ? Color.privraHighRisk : (event.risk == .medium ? Color.privraMediumRisk : Color.privraAccent))
                    Text(event.timestamp, style: .time).font(.privraCaption).monospacedDigit().foregroundStyle(Color.privraSecondaryText)
                }
                Text(event.detail).font(.privraBody).foregroundStyle(Color.privraSecondaryText)
                if !event.appName.isEmpty {
                    Text(event.appName).font(.privraCaption).foregroundStyle(Color.privraAccent)
                }
            }
        }
        .padding()
        .background(Color.privraSurface)
        .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.sm))
    }
}
