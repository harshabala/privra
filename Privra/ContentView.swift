//
//  ContentView.swift
//  Privra
//
//  Root view — 3-column NavigationSplitView: sidebar / content / detail.
//  The detail column is reserved for Phase 2 (App detail views).
//

import SwiftUI

@MainActor
struct ContentView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var selectedRoute: NavigationRoute? = .dashboard
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            SidebarView(selectedRoute: $selectedRoute)
                .navigationSplitViewColumnWidth(min: 200, ideal: 230, max: 280)
        } content: {
            contentView
                .navigationSplitViewColumnWidth(min: 500, ideal: 700)
        } detail: {
            PlaceholderDetailView()
        }
        .navigationSplitViewStyle(.balanced)
        .frame(minWidth: 900, minHeight: 600)
        .preferredColorScheme(.dark)
        .background(Color.privraBackground)
        .onReceive(NotificationCenter.default.publisher(for: .privraNavigateToDashboard)) { _ in
            selectedRoute = .dashboard
        }
        .sheet(isPresented: .constant(!hasCompletedOnboarding)) {
            OnboardingView()
        }
    }

    // MARK: - Content column routing

    @ViewBuilder
    private var contentView: some View {
        switch selectedRoute {
        case .dashboard, .none:
            DashboardView()
        case .apps:
            AppsView()
        case .permissions:
            PermissionsView()
        case .timeline:
            TimelineView()
        case .network:
            SectionPlaceholderView(route: .network)
        case .files:
            SectionPlaceholderView(route: .files)
        case .settings:
            SettingsView()
        }
    }
}

// MARK: - Placeholder detail (Phase 2)

private struct PlaceholderDetailView: View {
    var body: some View {
        ZStack {
            Color.privraBackground.ignoresSafeArea()

            VStack(spacing: PrivraSpacing.md) {
                Image(systemName: "sidebar.right")
                    .font(.system(size: 40))
                    .foregroundStyle(Color.privraSecondaryText)

                Text("Select an item")
                    .font(.privraTitle)
                    .foregroundStyle(Color.privraSecondaryText)

                Text("Detail view coming in Phase 2")
                    .font(.privraBody)
                    .foregroundStyle(Color.privraSecondaryText.opacity(0.6))
            }
        }
    }
}

