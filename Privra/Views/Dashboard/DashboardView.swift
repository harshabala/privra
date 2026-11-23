//
//  DashboardView.swift
//  Privra
//
//  Main dashboard — live privacy score gauge, summary stats cards,
//  AI briefing insights, and recent privacy events feed.
//

import SwiftUI

@MainActor
struct DashboardView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject private var graph = PrivacyKnowledgeGraph.shared
    @ObservedObject private var scanCoordinator = ScanCoordinator.shared
    @State private var apps: [AppRecord] = []
    @State private var permissions: [PermissionRecord] = []
    @State private var recentEvents: [PrivacyEvent] = []
    @State private var aiBriefing: String = "Analyzing system privacy posture..."

    var body: some View {
        ScrollView {
            VStack(spacing: PrivraSpacing.lg) {
                // Header
                HStack {
                    Text("Privacy Dashboard")
                        .font(.privraLargeTitle)
                        .foregroundStyle(Color.privraText)
                    Spacer()
                    Button(action: {
                        Task {
                            await scanCoordinator.runScan()
                            withAnimation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion)) {
                                refreshData()
                                generateAIBriefing()
                            }
                        }
                    }) {
                        HStack(spacing: 4) {
                            Group {
                                if scanCoordinator.isScanning {
                                    ProgressView()
                                        .scaleEffect(0.7)
                                        .frame(width: 14, height: 14)
                                        .transition(.opacity)
                                } else {
                                    Image(systemName: "arrow.clockwise")
                                        .transition(.opacity)
                                }
                            }
                            .animation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion), value: scanCoordinator.isScanning)
                            Text(scanCoordinator.isScanning ? "Scanning..." : "Scan Now")
                        }
                        .font(.privraCaption)
                        .padding(.horizontal, PrivraSpacing.md)
                        .padding(.vertical, PrivraSpacing.sm + 2)
                        .background(Color.privraSurface)
                        .foregroundStyle(Color.privraAccent)
                        .clipShape(Capsule())
                        .overlay(
                            Capsule().stroke(Color.privraAccent.opacity(0.3), lineWidth: 1)
                        )
                    }
                    .buttonStyle(PrivraButtonStyle())
                    .disabled(scanCoordinator.isScanning)
                }

                // Score & Stats Row
                HStack(spacing: PrivraSpacing.md) {
                    privacyScoreCard
                    quickStatsCards
                }

                // AI Briefing Card
                aiBriefingCard

                // Recent Alerts Section
                recentAlertsSection
            }
            .padding(PrivraSpacing.lg)
        }
        .background(Color.privraBackground)
        .onAppear {
            withAnimation(PrivraMotion.animation(PrivraAnimation.entrance, reduceMotion: reduceMotion)) {
                refreshData()
                generateAIBriefing()
            }
            Task {
                if scanCoordinator.lastScanDate == nil {
                    await scanCoordinator.runScan()
                    withAnimation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion)) {
                        refreshData()
                        generateAIBriefing()
                    }
                }
            }
        }
    }

    // MARK: - Computed Properties

    private var scoreState: PrivacyScoreState {
        scanCoordinator.scoreState(permissions: permissions)
    }

    private var scoreColor: Color {
        switch scoreState {
        case .notScanned, .noGrantsRecorded:
            return .privraSecondaryText
        case .scanNotRead:
            return .privraMediumRisk
        case .scored(let score, _, _):
            if score > 80 { return .privraAccent }
            if score >= 50 { return .privraMediumRisk }
            return .privraHighRisk
        }
    }

    // MARK: - Subviews

    private var privacyScoreCard: some View {
        VStack(spacing: PrivraSpacing.md) {
            ZStack {
                Circle()
                    .stroke(Color.privraBackground.opacity(0.6), lineWidth: 12)
                    .frame(width: 140, height: 140)

                if let score = scoreState.numericScore {
                    Circle()
                        .trim(from: 0, to: CGFloat(score) / 100.0)
                        .stroke(
                            scoreColor,
                            style: StrokeStyle(lineWidth: 12, lineCap: .round)
                        )
                        .frame(width: 140, height: 140)
                        .rotationEffect(.degrees(-90))
                        .animation(PrivraMotion.animation(.spring(response: 0.55, dampingFraction: 0.85), reduceMotion: reduceMotion), value: score)
                }

                VStack(spacing: 2) {
                    if let score = scoreState.numericScore {
                        Text("\(score)")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(scoreColor)
                        Text("/ 100")
                            .font(.privraFootnote)
                            .foregroundStyle(Color.privraSecondaryText)
                    } else {
                        Text("—")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.privraSecondaryText)
                            .accessibilityLabel(scoreState.statusLabel)
                    }
                }
            }

            VStack(spacing: PrivraSpacing.xs) {
                Text("Privacy Score")
                    .font(.privraHeadline)
                    .foregroundStyle(Color.privraText)

                Text(scoreState.statusLabel)
                    .font(.privraCaption)
                    .foregroundStyle(scoreColor)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, PrivraSpacing.sm)
                    .padding(.vertical, 2)
                    .background(scoreColor.opacity(0.15))
                    .clipShape(Capsule())

                scoreCitation
            }
        }
        .padding(PrivraSpacing.lg)
        .frame(width: 240)
        .privraCard()
    }

    @ViewBuilder
    private var scoreCitation: some View {
        switch scoreState {
        case .notScanned:
            Text("No permission scan has been read.")
                .font(.privraFootnote)
                .foregroundStyle(Color.privraSecondaryText)
                .multilineTextAlignment(.center)
        case .scanNotRead:
            Text("Scan was not read. Full Disk Access is required.")
                .font(.privraFootnote)
                .foregroundStyle(Color.privraSecondaryText)
                .multilineTextAlignment(.center)
        case .noGrantsRecorded(let scannedAt):
            Text("No grants recorded. Scanned \(scannedAt.formatted(date: .omitted, time: .shortened)).")
                .font(.privraFootnote)
                .foregroundStyle(Color.privraSecondaryText)
                .multilineTextAlignment(.center)
        case .scored(_, let citation, let scannedAt):
            Text(citation)
                .font(.privraFootnote)
                .foregroundStyle(Color.privraSecondaryText)
                .multilineTextAlignment(.center)
            Text("Scanned \(scannedAt.formatted(date: .omitted, time: .shortened))")
                .font(.privraFootnote)
                .monospacedDigit()
                .foregroundStyle(Color.privraSecondaryText)
        }
    }

    private var quickStatsCards: some View {
        HStack(spacing: PrivraSpacing.md) {
            DashboardStatCard(
                title: "Installed Apps",
                value: "\(apps.count)",
                icon: "app.badge.fill",
                tint: .privraAppsTint
            )

            DashboardStatCard(
                title: "High Risk Perms",
                value: scanCoordinator.lastScanReadTCC
                    ? "\(scanCoordinator.grantsReadThisScan(from: permissions).filter { $0.risk == .high && $0.isAllowed }.count)"
                    : "—",
                icon: "exclamationmark.shield.fill",
                tint: .privraHighRisk
            )

            DashboardStatCard(
                title: "Recent Events",
                value: "\(recentEvents.count)",
                icon: "clock.fill",
                tint: .privraNetworkTint
            )
        }
    }

    private var aiBriefingCard: some View {
        VStack(alignment: .leading, spacing: PrivraSpacing.md) {
            HStack(spacing: PrivraSpacing.sm) {
                Image(systemName: "sparkles")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.privraAccent)

                Text("Privra AI Insights")
                    .font(.privraHeadline)
                    .foregroundStyle(Color.privraText)

                Spacer()

                Text("Template")
                    .font(.privraFootnote)
                    .foregroundStyle(Color.privraSecondaryText)
                    .padding(.horizontal, PrivraSpacing.sm)
                    .padding(.vertical, 2)
                    .background(Color.privraBackground)
                    .clipShape(Capsule())
            }

            Text(aiBriefing)
                .font(.privraBody)
                .foregroundStyle(Color.privraSecondaryText)
                .lineSpacing(4)
        }
        .padding(PrivraSpacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.privraSurface)
        .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: PrivraRadius.md, style: .continuous)
                .stroke(PrivraGradient.accentBorder(opacity: 0.45), lineWidth: 1)
        )
        .shadow(color: PrivraShadow.card.color, radius: PrivraShadow.card.radius,
                x: PrivraShadow.card.x, y: PrivraShadow.card.y)
        .shadow(color: PrivraShadow.cardAmbient.color, radius: PrivraShadow.cardAmbient.radius,
                x: PrivraShadow.cardAmbient.x, y: PrivraShadow.cardAmbient.y)
    }

    private var recentAlertsSection: some View {
        VStack(alignment: .leading, spacing: PrivraSpacing.md) {
            Text("Recent Events")
                .font(.privraTitle)
                .foregroundStyle(Color.privraText)

            if recentEvents.isEmpty {
                EmptyStateView(
                    title: "No Recent Events",
                    subtitle: "Events this app records will appear here. Sample rows are labeled.",
                    systemImage: "clock.fill"
                )
                .frame(maxWidth: .infinity)
                .privraCard()
                .transition(PrivraMotion.transition(
                    .asymmetric(
                        insertion: .opacity.combined(with: .offset(y: 8)),
                        removal: .opacity
                    ),
                    reduceMotion: reduceMotion
                ))
            } else {
                VStack(spacing: PrivraSpacing.sm) {
                    ForEach(recentEvents, id: \.id) { event in
                        RecentEventRow(event: event)
                    }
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
        .animation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion), value: recentEvents.isEmpty)
    }

    // MARK: - Data Methods

    private func refreshData() {
        apps = graph.queryApps()
        permissions = graph.allPermissions()
        recentEvents = graph.recentEvents(limit: 5)
    }

    private func generateAIBriefing() {
        switch scoreState {
        case .notScanned:
            aiBriefing = "Not scanned. No privacy score is available until a permission scan reads this Mac."
        case .scanNotRead:
            aiBriefing = "This scan was not read. Full Disk Access is required to read the TCC database. No grants from this Mac are shown."
        case .noGrantsRecorded(let scannedAt):
            aiBriefing = "The TCC database was read at \(scannedAt.formatted(date: .omitted, time: .shortened)). No permission grants were recorded."
        case .scored(_, let citation, _):
            let readGrants = scanCoordinator.grantsReadThisScan(from: permissions)
            if let highRiskPerm = readGrants.first(where: { $0.risk == .high && $0.isAllowed }) {
                aiBriefing = TemplateExplainer.shared.explainPermission(
                    service: highRiskPerm.tccService,
                    appName: highRiskPerm.app?.name ?? "An app"
                ) + " " + citation + "."
            } else {
                aiBriefing = citation + ". This is a template note about grants read in the latest scan, not continuous monitoring."
            }
        }
    }
}

// MARK: - Helper Views

@MainActor
private struct DashboardStatCard: View {
    let title: String
    let value: String
    let icon: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: PrivraSpacing.md) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(tint)
                    .padding(PrivraSpacing.sm)
                    .background(tint.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.sm, style: .continuous))
                Spacer()
            }

            VStack(alignment: .leading, spacing: PrivraSpacing.xs) {
                Text(value)
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Color.privraText)

                Text(title)
                    .font(.privraCaption)
                    .foregroundStyle(Color.privraSecondaryText)
            }
        }
        .padding(PrivraSpacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .privraCard()
    }
}

@MainActor
private struct RecentEventRow: View {
    let event: PrivacyEvent

    var body: some View {
        HStack(spacing: PrivraSpacing.md) {
            Image(systemName: event.type.systemSymbol)
                .font(.system(size: 18))
                .foregroundStyle(riskColor(for: event.risk))
                .frame(width: 36, height: 36)
                .background(riskColor(for: event.risk).opacity(0.15))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: PrivraSpacing.sm) {
                    Text(event.title)
                        .font(.privraBody)
                        .foregroundStyle(Color.privraText)
                    if RecordedSample.isSampleTitle(event.title) {
                        SampleBadge()
                    }
                }

                if !event.detail.isEmpty {
                    Text(event.detail)
                        .font(.privraSubbody)
                        .foregroundStyle(Color.privraSecondaryText)
                        .lineLimit(1)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(event.risk.label)
                    .font(.privraFootnote)
                    .tracking(0.5)
                    .foregroundStyle(riskColor(for: event.risk))
                    .padding(.horizontal, PrivraSpacing.sm)
                    .padding(.vertical, 2)
                    .background(riskColor(for: event.risk).opacity(0.15))
                    .clipShape(Capsule())

                Text(event.timestamp.formatted(date: .omitted, time: .shortened))
                    .font(.privraFootnote)
                    .monospacedDigit()
                    .foregroundStyle(Color.privraSecondaryText)
            }
        }
        .padding(PrivraSpacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .privraCard()
    }

    private func riskColor(for risk: PrivacyRisk) -> Color {
        switch risk {
        case .low: return .privraLowRisk
        case .medium: return .privraMediumRisk
        case .high: return .privraHighRisk
        }
    }
}
