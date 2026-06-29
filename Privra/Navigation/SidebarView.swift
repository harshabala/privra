//
//  SidebarView.swift
//  Privra
//
//  The left-column sidebar with section navigation.
//

import SwiftUI

struct SidebarView: View {
    @Binding var selectedRoute: NavigationRoute?

    var body: some View {
        List(selection: $selectedRoute) {
            // MARK: Primary sections
            Section {
                ForEach(NavigationRoute.primaryRoutes) { route in
                    SidebarRow(route: route, isSelected: selectedRoute == route)
                        .tag(route)
                }
            } header: {
                Text("PRIVRA")
                    .font(.privraCaption)
                    .foregroundStyle(Color.privraSecondaryText)
                    .tracking(1.0)
                    .padding(.top, PrivraSpacing.sm)
            }

            // MARK: Secondary / utility sections
            Section {
                ForEach(NavigationRoute.secondaryRoutes) { route in
                    SidebarRow(route: route, isSelected: selectedRoute == route)
                        .tag(route)
                }
            } header: {
                Text("SYSTEM")
                    .font(.privraCaption)
                    .foregroundStyle(Color.privraSecondaryText)
                    .tracking(1.0)
            }
        }
        .listStyle(.sidebar)
        .scrollContentBackground(.hidden)
        .background(Color.privraSurface)
        .safeAreaInset(edge: .top) {
            SidebarHeaderView()
        }
    }
}

// MARK: - Sidebar Header

private struct SidebarHeaderView: View {
    var body: some View {
        HStack(spacing: PrivraSpacing.sm) {
            Image(systemName: "shield.fill")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Color.privraAccent)

            VStack(alignment: .leading, spacing: 1) {
                Text("Privra")
                    .font(.privraTitle)
                    .foregroundStyle(Color.privraText)
                Text("Privacy OS")
                    .font(.privraCaption)
                    .foregroundStyle(Color.privraSecondaryText)
            }

            Spacer()
        }
        .padding(.horizontal, PrivraSpacing.md)
        .padding(.vertical, PrivraSpacing.sm + 2)
        .background(Color.privraSurface)
    }
}

// MARK: - Sidebar Row

private struct SidebarRow: View {
    let route: NavigationRoute
    let isSelected: Bool

    var body: some View {
        Label {
            Text(route.rawValue)
                .font(.privraBody)
                .foregroundStyle(isSelected ? Color.privraText : Color.privraSecondaryText)
        } icon: {
            Image(systemName: route.icon)
                .foregroundStyle(isSelected ? route.color : Color.privraSecondaryText)
                .frame(width: 20)
        }
        .padding(.vertical, PrivraSpacing.xs)
        .contentShape(Rectangle())
    }
}

