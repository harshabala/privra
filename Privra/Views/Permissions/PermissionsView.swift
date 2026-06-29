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
    @State private var permissions: [PermissionRecord] = []
    @State private var selectedCategory: String = "All"
    @State private var expandedPermissionId: UUID?
    @State private var isScanning = false
    
    let categories = ["All", "High Risk", "Camera", "Microphone", "Full Disk Access", "Accessibility"]
    
    var filteredPermissions: [PermissionRecord] {
        if selectedCategory == "All" { return permissions }
        if selectedCategory == "High Risk" { return permissions.filter { $0.riskLevel == PrivacyRisk.high.rawValue } }
        return permissions.filter { $0.friendlyName.localizedCaseInsensitiveContains(selectedCategory) }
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
            
            // Permissions List
            if filteredPermissions.isEmpty {
                EmptyStateView(
                    title: "No Permissions Found",
                    subtitle: "Click Scan Permissions to audit your macOS TCC database.",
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
                    .foregroundStyle(perm.risk == .high ? Color.privraHighRisk : (perm.risk == .medium ? Color.privraMediumRisk : Color.privraLowRisk))
                VStack(alignment: .leading) {
                    Text(perm.friendlyName)
                        .font(.privraTitle)
                        .foregroundStyle(Color.privraText)
                    Text(perm.app?.name ?? perm.tccService)
                        .font(.privraCaption)
                        .foregroundStyle(Color.privraSecondaryText)
                }
                Spacer()
                Text(perm.isAllowed ? "Allowed" : "Revoked")
                    .font(.privraCaption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(perm.isAllowed ? Color.privraHighRisk.opacity(0.2) : Color.privraLowRisk.opacity(0.2))
                    .foregroundStyle(perm.isAllowed ? Color.privraHighRisk : Color.privraLowRisk)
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
    
    private func refreshData() {
        permissions = graph.allPermissions()
    }
    
    private func scanPermissions() {
        Task {
            isScanning = true
            _ = await PermissionsAgent.shared.scanPermissions()
            refreshData()
            isScanning = false
        }
    }
}
