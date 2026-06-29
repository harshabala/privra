//
//  NavigationRoute.swift
//  Privra
//
//  Navigation route enum defining all sidebar sections.
//

import SwiftUI

/// All top-level navigation destinations in Privra.
enum NavigationRoute: String, CaseIterable, Hashable, Identifiable, Sendable {
    case dashboard   = "Dashboard"
    case apps        = "Apps"
    case permissions = "Permissions"
    case timeline    = "Timeline"
    case network     = "Network"
    case files       = "Files"
    case settings    = "Settings"

    var id: String { rawValue }

    // MARK: - SF Symbol

    var icon: String {
        switch self {
        case .dashboard:   return "shield.fill"
        case .apps:        return "app.badge"
        case .permissions: return "lock.shield.fill"
        case .timeline:    return "clock.fill"
        case .network:     return "network"
        case .files:       return "folder.fill"
        case .settings:    return "gearshape.fill"
        }
    }

    // MARK: - Section tint color

    var color: Color {
        switch self {
        case .dashboard:   return .privraAccent
        case .apps:        return Color(red: 0.20, green: 0.60, blue: 1.00)
        case .permissions: return .privraHighRisk
        case .timeline:    return Color(red: 0.68, green: 0.32, blue: 1.00)
        case .network:     return Color(red: 0.20, green: 0.85, blue: 1.00)
        case .files:       return .privraMediumRisk
        case .settings:    return Color(white: 0.55)
        }
    }

    // MARK: - Subtitle description

    var subtitle: String {
        switch self {
        case .dashboard:
            return "Your real-time privacy overview and risk score"
        case .apps:
            return "Monitor what every installed app is accessing"
        case .permissions:
            return "Review and manage system permission grants"
        case .timeline:
            return "Chronological log of all privacy events"
        case .network:
            return "Inspect outbound connections and data transfers"
        case .files:
            return "Track file and folder access across your system"
        case .settings:
            return "Configure Privra preferences and notifications"
        }
    }

    // MARK: - Section grouping

    /// Primary nav sections shown at top of sidebar
    static var primaryRoutes: [NavigationRoute] {
        [.dashboard, .apps, .permissions, .timeline, .network, .files]
    }

    /// Secondary / utility sections shown at bottom
    static var secondaryRoutes: [NavigationRoute] {
        [.settings]
    }
}
