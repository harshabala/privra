//
//  SectionPlaceholderView.swift
//  Privra
//
//  Polished placeholder used by all Phase-1 stub sections.
//  Shows the section icon, title, description, and upcoming features.
//

import SwiftUI

struct SectionPlaceholderView: View {
    let route: NavigationRoute

    private let upcomingFeatures: [String] = [
        "Real-time monitoring engine",
        "AI-powered insights",
        "Detailed activity logs",
        "Export & reporting",
    ]

    var body: some View {
        ZStack {
            Color.privraBackground.ignoresSafeArea()

            ScrollView {
                VStack(spacing: PrivraSpacing.xl) {
                    Spacer(minLength: PrivraSpacing.xxl)

                    // Hero icon
                    ZStack {
                        Circle()
                            .fill(route.color.opacity(0.12))
                            .frame(width: 120, height: 120)
                        Circle()
                            .fill(route.color.opacity(0.06))
                            .frame(width: 160, height: 160)
                        Image(systemName: route.icon)
                            .font(.system(size: 52, weight: .semibold))
                            .foregroundStyle(route.color)
                    }

                    // Title + description
                    VStack(spacing: PrivraSpacing.sm) {
                        Text(route.rawValue)
                            .font(.privraLargeTitle)
                            .foregroundStyle(Color.privraText)

                        Text(route.subtitle)
                            .font(.privraBody)
                            .foregroundStyle(Color.privraSecondaryText)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 420)
                    }

                    // Coming soon badge
                    HStack(spacing: PrivraSpacing.xs) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 13))
                        Text("Coming in Phase 2")
                            .font(.privraCaption)
                    }
                    .foregroundStyle(route.color)
                    .padding(.horizontal, PrivraSpacing.md)
                    .padding(.vertical, PrivraSpacing.sm)
                    .background(route.color.opacity(0.12))
                    .clipShape(Capsule())
                    .overlay(
                        Capsule()
                            .stroke(route.color.opacity(0.3), lineWidth: 1)
                    )

                    // Feature preview cards
                    VStack(alignment: .leading, spacing: PrivraSpacing.sm) {
                        Text("What's coming")
                            .font(.privraCaption)
                            .foregroundStyle(Color.privraSecondaryText)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, PrivraSpacing.md)

                        ForEach(upcomingFeatures, id: \.self) { feature in
                            HStack(spacing: PrivraSpacing.sm) {
                                Image(systemName: "clock.badge.fill")
                                    .font(.system(size: 13))
                                    .foregroundStyle(route.color.opacity(0.7))
                                Text(feature)
                                    .font(.privraBody)
                                    .foregroundStyle(Color.privraSecondaryText)
                                Spacer()
                            }
                            .padding(.horizontal, PrivraSpacing.md)
                            .padding(.vertical, PrivraSpacing.sm)
                            .background(Color.privraSurface)
                            .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.sm, style: .continuous))
                        }
                    }
                    .frame(maxWidth: 480)

                    Spacer(minLength: PrivraSpacing.xxl)
                }
                .padding(PrivraSpacing.xl)
                .frame(maxWidth: .infinity)
            }
        }
        .navigationTitle(route.rawValue)
    }
}

