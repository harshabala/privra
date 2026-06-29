import SwiftUI
import AppKit

@MainActor
struct AppsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject private var graph = PrivacyKnowledgeGraph.shared
    @State private var apps: [AppRecord] = []
    @State private var searchText = ""
    @State private var filter: FilterOption = .all
    @State private var selectedApp: AppRecord?
    @State private var isScanning = false
    
    enum FilterOption: String, CaseIterable {
        case all = "All Apps"
        case highRisk = "High Risk"
        case system = "System Apps"
    }
    
    var filteredApps: [AppRecord] {
        apps.filter { app in
            let matchesFilter: Bool
            switch filter {
            case .all:
                matchesFilter = true
            case .highRisk:
                matchesFilter = app.riskScore > 70
            case .system:
                matchesFilter = app.isSystemApp
            }
            
            if !matchesFilter { return false }
            
            let trimmedSearch = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmedSearch.isEmpty { return true }
            
            return app.name.localizedCaseInsensitiveContains(trimmedSearch) ||
                   app.bundleId.localizedCaseInsensitiveContains(trimmedSearch)
        }
    }
    
    var body: some View {
        HSplitView {
            VStack(spacing: 0) {
                // Filter Picker
                Picker("Filter", selection: $filter) {
                    ForEach(FilterOption.allCases, id: \.self) { opt in
                        Text(opt.rawValue).tag(opt)
                    }
                }
                .pickerStyle(.segmented)
                .padding()

                // List
                if filteredApps.isEmpty {
                    Spacer()
                    EmptyStateView(title: "No Apps Found", subtitle: "Click Scan Apps to discover applications.", systemImage: "app.dashed")
                        .transition(PrivraMotion.transition(
                            .asymmetric(
                                insertion: .opacity.combined(with: .offset(y: 8)),
                                removal: .opacity
                            ),
                            reduceMotion: reduceMotion
                        ))
                    Spacer()
                } else {
                    List(filteredApps, selection: $selectedApp) { app in
                        appRow(app)
                            .contentShape(Rectangle())
                            .tag(app)
                    }
                    .animation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion), value: filter)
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
            .animation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion), value: filteredApps.isEmpty)
            .navigationTitle("Applications")
            .searchable(text: $searchText, prompt: "Search apps...")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(action: { scanApps() }) {
                        Group {
                            if isScanning {
                                ProgressView()
                                    .controlSize(.small)
                                    .transition(.opacity)
                            } else {
                                Text("Scan Apps")
                                    .transition(.opacity)
                            }
                        }
                        .animation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion), value: isScanning)
                    }
                    .disabled(isScanning)
                }
            }
            .frame(minWidth: 220)

            // RIGHT PANE — detail, inline as second child of HSplitView
            if let selectedApp = selectedApp {
                AppDetailView(app: selectedApp)
                    .transition(PrivraMotion.transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity), reduceMotion: reduceMotion))
            } else {
                EmptyStateView(title: "Select an App", subtitle: "Choose an application from the list to view privacy details.", systemImage: "sidebar.left")
                    .transition(PrivraMotion.transition(.opacity, reduceMotion: reduceMotion))
            }
        }
        .animation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion), value: selectedApp != nil)
        .onAppear { refreshApps() }
    }
    
    private func appRow(_ app: AppRecord) -> some View {
        HStack(spacing: PrivraSpacing.md) {
            if let data = app.iconData, let nsImage = NSImage(data: data) {
                Image(nsImage: nsImage)
                    .resizable()
                    .frame(width: 32, height: 32)
            } else {
                Image(systemName: "app.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(Color.privraAccent)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(app.name).font(.privraBody).foregroundStyle(Color.privraText)
                Text(app.version).font(.privraCaption).foregroundStyle(Color.privraSecondaryText)
            }
            Spacer()
            riskBadge(app.riskScore)
        }
        .padding(.vertical, 2)
    }
    
    private func riskBadge(_ score: Int) -> some View {
        Text("Risk: \(score)")
            .font(.privraCaption)
            .monospacedDigit()
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(score > 70 ? Color.privraHighRisk : (score > 30 ? Color.privraMediumRisk : Color.privraLowRisk))
            .foregroundStyle(score > 70 ? Color.white : Color.black)
            .clipShape(Capsule())
    }

    private func refreshApps() { apps = graph.queryApps() }
    private func scanApps() {
        Task {
            isScanning = true
            _ = await AppInventoryAgent.shared.scanInstalledApps()
            withAnimation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion)) { refreshApps() }
            isScanning = false
        }
    }
}
