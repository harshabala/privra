//
//  OnboardingView.swift
//  Privra
//
//  Multi-step onboarding flow explaining features and requesting Full Disk Access.
//

import SwiftUI
import AppKit

@MainActor
struct OnboardingView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false
    @Environment(\.dismiss) private var dismiss
    @State private var currentStep: Int = 0
    @State private var hasFullDiskAccess: Bool = FileManager.default.isReadableFile(atPath: "/Library/Application Support/com.apple.TCC/TCC.db")

    var body: some View {
        ZStack {
            Color.privraBackground.ignoresSafeArea()

            // Background ambient glow
            Circle()
                .fill(Color.privraAccent.opacity(0.08))
                .frame(width: 400, height: 400)
                .blur(radius: 80)
                .offset(y: -50)

            VStack(spacing: 0) {
                Group {
                    if currentStep == 0 {
                        stepOneView
                    } else if currentStep == 1 {
                        stepTwoView
                    } else {
                        stepThreeView
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .animation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion), value: currentStep)

                // Footer Navigation
                footerView
            }
        }
        .frame(width: 650, height: 500)
        .preferredColorScheme(.dark)
        .onAppear {
            checkFullDiskAccess()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            checkFullDiskAccess()
        }
    }

    // MARK: - Step 1: Welcome
    private var stepOneView: some View {
        VStack(spacing: PrivraSpacing.lg) {
            Spacer()

            // Shield icon with teal glow
            ZStack {
                Circle()
                    .fill(Color.privraAccent.opacity(0.15))
                    .frame(width: 140, height: 140)
                    .blur(radius: 20)
                Circle()
                    .fill(Color.privraSurface)
                    .frame(width: 110, height: 110)
                    .overlay(
                        Circle()
                            .stroke(Color.privraAccent.opacity(0.5), lineWidth: 1)
                    )
                Image(systemName: "shield.fill")
                    .font(.system(size: 54, weight: .bold))
                    .foregroundStyle(Color.privraAccent)
                    .shadow(color: Color.privraAccent.opacity(0.6), radius: 10, x: 0, y: 0)
            }

            VStack(spacing: PrivraSpacing.sm) {
                Text("Welcome to Privra")
                    .font(.privraLargeTitle)
                    .foregroundStyle(Color.privraText)

                Text("Local privacy notes for this Mac")
                    .font(.privraTitle)
                    .foregroundStyle(Color.privraAccent)

                Text("Privra lists installed apps and, if Full Disk Access is readable, reads the system permission database. It does not control other apps, and it does not watch them continuously.")
                    .font(.privraBody)
                    .foregroundStyle(Color.privraSecondaryText)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 440)
                    .padding(.top, PrivraSpacing.xs)
            }

            Spacer()
        }
        .padding(PrivraSpacing.xl)
    }

    // MARK: - Step 2: Comprehensive Monitoring
    private var stepTwoView: some View {
        VStack(spacing: PrivraSpacing.lg) {
            Spacer()

            VStack(spacing: PrivraSpacing.xs) {
                Text("What this build does")
                    .font(.privraLargeTitle)
                    .foregroundStyle(Color.privraText)

                Text("A scan you start. Not continuous monitoring.")
                    .font(.privraBody)
                    .foregroundStyle(Color.privraSecondaryText)
            }

            VStack(spacing: PrivraSpacing.md) {
                FeatureRow(
                    icon: "app.badge.fill",
                    color: Color.privraAppsTint,
                    title: "Permission scan",
                    description: "Reads the TCC database when Full Disk Access is available. Without it, Privra does not invent grants."
                )

                FeatureRow(
                    icon: "clock.fill",
                    color: Color.privraAccent,
                    title: "Timeline",
                    description: "Shows events this app records. Seeded rows are labeled Sample. The log can be cleared. It is not a complete record."
                )

                FeatureRow(
                    icon: "network",
                    color: Color.privraNetworkTint,
                    title: "Network and files",
                    description: "Network lists connections from an lsof scan. Files lists recent modification times. Neither detects leaks."
                )
            }
            .padding(PrivraSpacing.lg)
            .privraCard()
            .frame(maxWidth: 520)

            Spacer()
        }
        .padding(PrivraSpacing.xl)
    }

    // MARK: - Step 3: Grant Permission
    private var stepThreeView: some View {
        VStack(spacing: PrivraSpacing.lg) {
            Spacer()

            ZStack {
                Circle()
                    .fill((hasFullDiskAccess ? Color.privraLowRisk : Color.privraHighRisk).opacity(0.15))
                    .frame(width: 90, height: 90)
                Image(systemName: hasFullDiskAccess ? "checkmark.shield.fill" : "lock.shield.fill")
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(hasFullDiskAccess ? Color.privraLowRisk : Color.privraHighRisk)
            }

            VStack(spacing: PrivraSpacing.xs) {
                Text("Grant Permission")
                    .font(.privraLargeTitle)
                    .foregroundStyle(Color.privraText)

                Text("Full Disk Access is required to read system TCC databases. Opening Settings does not grant it, and continuing does not either.")
                    .font(.privraBody)
                    .foregroundStyle(Color.privraSecondaryText)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 440)
            }

            VStack(spacing: PrivraSpacing.md) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Status")
                            .font(.privraCaption)
                            .foregroundStyle(Color.privraSecondaryText)
                        Text(hasFullDiskAccess ? "Full Disk Access Granted" : "Full Disk Access Required")
                            .font(.privraHeadline)
                            .foregroundStyle(hasFullDiskAccess ? Color.privraLowRisk : Color.privraText)
                    }
                    Spacer()
                    Circle()
                        .fill(hasFullDiskAccess ? Color.privraLowRisk : Color.privraHighRisk)
                        .frame(width: 12, height: 12)
                }
                .padding(PrivraSpacing.md)
                .background(Color.privraBackground)
                .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.sm, style: .continuous))

                Button {
                    openSystemSettings()
                } label: {
                    HStack {
                        Image(systemName: "arrow.up.right.square.fill")
                        Text("Open System Settings")
                    }
                    .font(.privraHeadline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, PrivraSpacing.sm)
                    .background(Color.privraSurface)
                    .foregroundStyle(Color.privraAccent)
                    .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.sm, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: PrivraRadius.sm, style: .continuous)
                            .stroke(Color.privraAccent.opacity(0.5), lineWidth: 1)
                    )
                }
                .buttonStyle(PrivraButtonStyle())
            }
            .padding(PrivraSpacing.lg)
            .privraCard()
            .frame(maxWidth: 460)

            Spacer()
        }
        .padding(PrivraSpacing.xl)
    }

    // MARK: - Footer Navigation
    private var footerView: some View {
        HStack {
            // Step Indicators
            HStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { index in
                    Capsule()
                        .fill(currentStep == index ? Color.privraAccent : Color.privraSecondaryText.opacity(0.3))
                        .frame(width: currentStep == index ? 24 : 8, height: 8)
                        .animation(PrivraMotion.animation(PrivraAnimation.interactive, reduceMotion: reduceMotion), value: currentStep)
                }
            }

            Spacer()

            // Buttons
            HStack(spacing: PrivraSpacing.md) {
                if currentStep > 0 {
                    Button("Back") {
                        withAnimation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion)) {
                            currentStep -= 1
                        }
                    }
                    .buttonStyle(PrivraButtonStyle())
                    .font(.privraBody)
                    .foregroundStyle(Color.privraSecondaryText)
                }

                if currentStep < 2 {
                    Button {
                        withAnimation(PrivraMotion.animation(PrivraAnimation.stateChange, reduceMotion: reduceMotion)) {
                            currentStep += 1
                        }
                    } label: {
                        Text("Next")
                            .font(.privraHeadline)
                            .padding(.horizontal, PrivraSpacing.lg)
                            .padding(.vertical, PrivraSpacing.sm)
                            .background(Color.privraAccent)
                            .foregroundStyle(Color.black)
                            .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.sm, style: .continuous))
                    }
                    .buttonStyle(PrivraButtonStyle())
                } else {
                    Button {
                        completeOnboarding()
                    } label: {
                        Text(hasFullDiskAccess ? "Get Started" : "Continue without Full Disk Access")
                            .font(.privraHeadline)
                            .padding(.horizontal, PrivraSpacing.lg)
                            .padding(.vertical, PrivraSpacing.sm)
                            .background(Color.privraAccent)
                            .foregroundStyle(Color.black)
                            .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.sm, style: .continuous))
                    }
                    .buttonStyle(PrivraButtonStyle())
                    .help(hasFullDiskAccess ? "Full Disk Access is readable" : "This does not grant Full Disk Access")
                }
            }
        }
        .padding(.horizontal, PrivraSpacing.xl)
        .padding(.vertical, PrivraSpacing.lg)
        .background(Color.privraSurface.opacity(0.8))
        .overlay(
            Divider().background(Color.privraSecondaryText.opacity(0.1)),
            alignment: .top
        )
    }

    private func checkFullDiskAccess() {
        hasFullDiskAccess = FileManager.default.isReadableFile(atPath: "/Library/Application Support/com.apple.TCC/TCC.db")
    }

    private func openSystemSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
            NSWorkspace.shared.open(url)
        }
    }

    private func completeOnboarding() {
        Task {
            await NotificationService.shared.requestAuthorization()
            await ScanCoordinator.shared.runScan()
        }
        hasCompletedOnboarding = true
        dismiss()
    }
}

private struct FeatureRow: View {
    let icon: String
    let color: Color
    let title: String
    let description: String

    var body: some View {
        HStack(alignment: .top, spacing: PrivraSpacing.md) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundStyle(color)
                .frame(width: 36, height: 36)
                .background(color.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.sm, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.privraHeadline)
                    .foregroundStyle(Color.privraText)
                Text(description)
                    .font(.privraCaption)
                    .foregroundStyle(Color.privraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
