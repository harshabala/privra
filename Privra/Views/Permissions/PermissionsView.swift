//
//  PermissionsView.swift
//  Privra
//
//  Permissions Audit view displaying all system permissions held by apps,
//  grouped by risk level or TCC service, with AI explanations.
//

import SwiftUI

@MainActor
struct PermissionsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject private var graph = PrivacyKnowledgeGraph.shared
    @ObservedObject private var scanCoordinator = ScanCoordinator.shared
    @ObservedObject private var permissionsAgent = PermissionsAgent.shared
    @State private var permissions: [PermissionRecord] = []
    @State private var selectedCategory: String = "All"
    @State private var expandedPermissionId: UUID?
    @State private var isScanning = false
    
    let categories = ["All", "High Risk", "Camera", "Microphone", "Full Disk Access", "Accessibility"]
    
    var visiblePermissions: [PermissionRecord] {
        scanCoordinator.grantsReadThisScan(from: permissions)
    }

    var filteredPermissions: [PermissionRecord] {
        if selectedCategory == "All" { return visiblePermissions }
        if selectedCategory == "High Risk" { return visiblePermissions.filter { $0.riskLevel == PrivacyRisk.high.rawValue } }
        return visiblePermissions.filter { $0.friendlyName.localizedCaseInsensitiveContains(selectedCategory) }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header & Scan Button
            HStack {
                Text("Permissions Audit")
                    .font(.privraLargeTitle)
                    .foregroundStyle(Color.privraText)
                Spacer()
                Button(action: {
                    scanPermissions()
                }) {
                    HStack(spacing: PrivraSpacing.sm) {
                        if isScanning {
                            ProgressView()
                                .controlSize(.small)
                        }
                        Text(isScanning ? "Scanning..." : "Scan Permissions")
                    }
                }
                .buttonStyle(PrivraButtonStyle())
                .disabled(isScanning)
            }
            .padding()
            
            // Category Filter Chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(categories, id: \.self) { cat in
                        Button(action: {
                            withAnimation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion)) { selectedCategory = cat }
                        }) {
                            Text(cat)
                                .font(.privraCaption)
                                .padding(.horizontal, 12)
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

            if scanCoordinator.hasAttemptedScan && !permissionsAgent.lastScanReadTCC {
                Text("This scan was not read. Full Disk Access is required. No grants from this Mac are shown.")
                    .font(.privraBody)
                    .foregroundStyle(Color.privraText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(PrivraSpacing.md)
                    .background(Color.privraSurface)
                    .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.sm, style: .continuous))
                    .padding(.horizontal)
                    .padding(.bottom, PrivraSpacing.sm)
            }
            
            // Permissions List
            if filteredPermissions.isEmpty {
                EmptyStateView(
                    title: "No Permissions Found",
                    subtitle: scanCoordinator.hasAttemptedScan && !permissionsAgent.lastScanReadTCC
                        ? "This scan was not read. Grant Full Disk Access, then scan again."
                        : "Click Scan Permissions to read the TCC database. Without Full Disk Access, no grants are shown.",
                    systemImage: "lock.shield",
                    actionTitle: "Scan Permissions",
                    action: { scanPermissions() }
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
                        ForEach(filteredPermissions) { perm in
                            permissionCard(perm)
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
        .animation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion), value: filteredPermissions.isEmpty)
        .background(Color.privraBackground)
        .onAppear { refreshData() }
    }
    
    private func permissionCard(_ perm: PermissionRecord) -> some View {
        VStack(alignment: .leading, spacing: PrivraSpacing.sm) {
            HStack {
                Image(systemName: perm.risk.systemSymbol)
                    .foregroundStyle(riskColor(perm.risk))
                    .accessibilityHidden(true)
                VStack(alignment: .leading) {
                    Text(perm.friendlyName)
                        .font(.privraTitle)
                        .foregroundStyle(Color.privraText)
                    Text(perm.app?.name ?? perm.tccService)
                        .font(.privraCaption)
                        .foregroundStyle(Color.privraSecondaryText)
                }
                Spacer()
                Text(perm.risk.label + " risk")
                    .font(.privraCaption)
                    .foregroundStyle(riskColor(perm.risk))
                Text(perm.isAllowed ? "Allowed" : "Not allowed")
                    .font(.privraCaption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.privraBackground)
                    .foregroundStyle(Color.privraText)
                    .clipShape(Capsule())
            }
            
            // Expandable AI Explanation
            Button(action: {
                withAnimation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion)) {
                    expandedPermissionId = (expandedPermissionId == perm.id ? nil : perm.id)
                }
            }) {
                HStack {
                    Image(systemName: "sparkles")
                        .foregroundStyle(Color.privraAccent)
                    Text(expandedPermissionId == perm.id ? "Hide AI Explanation" : "Why is this needed?")
                        .font(.privraCaption)
                        .foregroundStyle(Color.privraAccent)
                }
            }
            .buttonStyle(PrivraButtonStyle())
            
            if expandedPermissionId == perm.id {
                Text(TemplateExplainer.shared.explainPermission(service: perm.tccService, appName: perm.app?.name ?? "This app"))
                    .font(.privraBody)
                    .foregroundStyle(Color.privraSecondaryText)
                    .padding(PrivraSpacing.sm)
                    .background(Color.black.opacity(0.3))
                    .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.sm))
                    .transition(PrivraMotion.transition(.asymmetric(insertion: .opacity.combined(with: .offset(y: 4)), removal: .opacity), reduceMotion: reduceMotion))
            }
        }
        .padding()
        .background(Color.privraSurface)
        .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.md))
    }
    
    private func riskColor(_ risk: PrivacyRisk) -> Color {
        switch risk {
        case .high: return .privraHighRisk
        case .medium: return .privraMediumRisk
        case .low: return .privraLowRisk
        }
    }

    private func refreshData() {
        permissions = graph.allPermissions()
    }
    
    private func scanPermissions() {
        Task {
            isScanning = true
            await ScanCoordinator.shared.runScan()
            refreshData()
            isScanning = false
        }
    }
}
