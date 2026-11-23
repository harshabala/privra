import SwiftUI
import AppKit
import SwiftData

@MainActor
struct AppDetailView: View {
    let app: AppRecord
    @State private var aiExplanation: String = ""
    @State private var policyRecord: PolicyRecord? = nil
    @ObservedObject private var policyAgent = PolicyAgent.shared
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: PrivraSpacing.lg) {
                headerSection
                aiAnalysisCard
                policyAnalysisCard
                permissionsSection
                recentActivitySection
            }
            .padding(PrivraSpacing.xl)
        }
        .background(Color.privraBackground)
        .onAppear {
            aiExplanation = FoundationModelsExplainer.shared.explainRisk(for: app)
        }
        .task {
            policyRecord = await policyAgent.fetchPolicy(for: app)
        }
    }
    
    // MARK: - Header Section
    
    private var headerSection: some View {
        HStack(alignment: .center, spacing: PrivraSpacing.lg) {
            if let data = app.iconData, let nsImage = NSImage(data: data) {
                Image(nsImage: nsImage)
                    .resizable()
                    .frame(width: 64, height: 64)
            } else {
                Image(systemName: "app.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(Color.privraAccent)
            }
            
            VStack(alignment: .leading, spacing: PrivraSpacing.xs) {
                HStack(spacing: PrivraSpacing.sm) {
                    Text(app.name)
                        .font(.privraLargeTitle)
                        .foregroundStyle(Color.privraText)
                    
                    if app.isSystemApp {
                        Text("System App")
                            .font(.privraFootnote)
                            .padding(.horizontal, PrivraSpacing.sm)
                            .padding(.vertical, 2)
                            .background(Color.privraSurface)
                            .foregroundStyle(Color.privraSecondaryText)
                            .clipShape(Capsule())
                    }
                }
                
                Text("Version \(app.version) • \(app.bundleId)")
                    .font(.privraSubbody)
                    .foregroundStyle(Color.privraSecondaryText)
                
                Text(app.appPath)
                    .font(.privraFootnote)
                    .foregroundStyle(Color.privraSecondaryText.opacity(0.8))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: PrivraSpacing.xs) {
                Text("Risk Score")
                    .font(.privraCaption)
                    .foregroundStyle(Color.privraSecondaryText)
                
                Text("\(app.riskScore)")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(riskColor(app.riskScore))
                    .padding(.horizontal, PrivraSpacing.md)
                    .padding(.vertical, PrivraSpacing.xs)
                    .background(riskColor(app.riskScore).opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.md))
            }
        }
        .padding(PrivraSpacing.lg)
        .privraCard()
    }
    
    // MARK: - AI Analysis Card
    
    private var aiAnalysisCard: some View {
        VStack(alignment: .leading, spacing: PrivraSpacing.md) {
            HStack(spacing: PrivraSpacing.sm) {
                Image(systemName: "sparkles")
                    .font(.system(size: 18))
                    .foregroundStyle(Color.privraAccent)
                Text("AI Risk Analysis")
                    .font(.privraTitle)
                    .foregroundStyle(Color.privraText)
            }
            
            Text(aiExplanation.isEmpty ? "Analyzing application permissions and behavior..." : aiExplanation)
                .font(.privraBody)
                .foregroundStyle(Color.privraSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(4)
        }
        .padding(PrivraSpacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .privraCard()
    }
    
    // MARK: - Policy Analysis Card
    
    private var policyAnalysisCard: some View {
        VStack(alignment: .leading, spacing: PrivraSpacing.md) {
            HStack(spacing: PrivraSpacing.sm) {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.system(size: 18))
                    .foregroundStyle(Color.privraAccent)
                Text("Privacy Policy & Discrepancies")
                    .font(.privraTitle)
                    .foregroundStyle(Color.privraText)
                
                Spacer()
                
                if policyAgent.isFetching {
                    ProgressView()
                        .scaleEffect(0.7)
                } else if let record = policyRecord, let url = URL(string: record.policyURL) {
                    Link(destination: url) {
                        HStack(spacing: 4) {
                            Text("Official Policy")
                            Image(systemName: "arrow.up.right.square")
                        }
                        .font(.privraCaption)
                        .foregroundStyle(Color.privraAccent)
                    }
                }
            }
            
            if let record = policyRecord {
                if let summary = record.summaryText {
                    Text(summary)
                        .font(.privraBody)
                        .foregroundStyle(Color.privraText)
                        .fixedSize(horizontal: false, vertical: true)
                        .lineSpacing(4)
                } else {
                    Text("Policy analyzed. No discrepancies detected.")
                        .font(.privraBody)
                        .foregroundStyle(Color.privraSecondaryText)
                }
                
                if record.hasChanges {
                    HStack(spacing: PrivraSpacing.xs) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(Color.privraMediumRisk)
                        Text("Policy changes detected since last review.")
                            .font(.privraFootnote)
                            .foregroundStyle(Color.privraMediumRisk)
                    }
                    .padding(.top, PrivraSpacing.xs)
                }
            } else {
                Text("Fetching and verifying privacy policy alignment...")
                    .font(.privraBody)
                    .foregroundStyle(Color.privraSecondaryText)
            }
        }
        .padding(PrivraSpacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .privraCard()
    }
    
    // MARK: - Permissions Section
    
    private var permissionsSection: some View {
        VStack(alignment: .leading, spacing: PrivraSpacing.md) {
            Text("Permissions (\(app.permissions.count))")
                .font(.privraTitle)
                .foregroundStyle(Color.privraText)
            
            if app.permissions.isEmpty {
                Text("No privacy permissions recorded for this application.")
                    .font(.privraBody)
                    .foregroundStyle(Color.privraSecondaryText)
                    .padding(PrivraSpacing.lg)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .privraCard()
            } else {
                VStack(spacing: PrivraSpacing.sm) {
                    ForEach(app.permissions) { permission in
                        HStack(spacing: PrivraSpacing.md) {
                            Image(systemName: permission.risk.systemSymbol)
                                .font(.system(size: 20))
                                .foregroundStyle(permissionColor(permission.risk))
                                .frame(width: 28, height: 28)
                                .accessibilityHidden(true)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(permission.friendlyName)
                                    .font(.privraHeadline)
                                    .foregroundStyle(Color.privraText)
                                Text(permission.tccService)
                                    .font(.privraFootnote)
                                    .foregroundStyle(Color.privraSecondaryText)
                                Text(permission.risk.label + " risk")
                                    .font(.privraCaption)
                                    .foregroundStyle(permissionColor(permission.risk))
                            }
                            
                            Spacer()
                            
                            Text(permission.isAllowed ? "Allowed" : "Not allowed")
                                .font(.privraCaption)
                                .padding(.horizontal, PrivraSpacing.sm)
                                .padding(.vertical, 4)
                                .background(Color.privraBackground)
                                .foregroundStyle(Color.privraText)
                                .clipShape(Capsule())
                        }
                        .padding(PrivraSpacing.md)
                        .privraCard()
                    }
                }
            }
        }
    }
    
    // MARK: - Recent Activity Section
    
    private var recentActivitySection: some View {
        VStack(alignment: .leading, spacing: PrivraSpacing.md) {
            Text("Recent Activity (\(app.events.count))")
                .font(.privraTitle)
                .foregroundStyle(Color.privraText)
            
            if app.events.isEmpty {
                Text("No recent privacy events recorded for this application.")
                    .font(.privraBody)
                    .foregroundStyle(Color.privraSecondaryText)
                    .padding(PrivraSpacing.lg)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .privraCard()
            } else {
                VStack(spacing: PrivraSpacing.sm) {
                    let sortedEvents = app.events.sorted(by: { $0.timestamp > $1.timestamp })
                    ForEach(sortedEvents.prefix(10)) { event in
                        HStack(spacing: PrivraSpacing.md) {
                            Image(systemName: event.type.systemSymbol)
                                .font(.system(size: 18))
                                .foregroundStyle(Color.privraAccent)
                                .frame(width: 28, height: 28)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(event.title)
                                    .font(.privraHeadline)
                                    .foregroundStyle(Color.privraText)
                                Text(event.detail)
                                    .font(.privraCaption)
                                    .foregroundStyle(Color.privraSecondaryText)
                            }
                            
                            Spacer()
                            
                            Text(event.timestamp, style: .time)
                                .font(.privraFootnote)
                                .foregroundStyle(Color.privraSecondaryText)
                        }
                        .padding(PrivraSpacing.md)
                        .privraCard()
                    }
                }
            }
        }
    }
    
    // MARK: - Helpers
    
    private func riskColor(_ score: Int) -> Color {
        score > 70 ? Color.privraHighRisk : (score > 30 ? Color.privraMediumRisk : Color.privraLowRisk)
    }
    
    private func permissionColor(_ risk: PrivacyRisk) -> Color {
        switch risk {
        case .high: return Color.privraHighRisk
        case .medium: return Color.privraMediumRisk
        case .low: return Color.privraLowRisk
        }
    }
}
