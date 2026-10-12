//
//  DesignSystem.swift
//  Privra
//
//  Design tokens: colors, typography, spacing, radius, shadows, animation, and gradients.
//  All colors reference named color assets in Assets.xcassets/Colors/
//

import SwiftUI

// MARK: - Color Tokens

extension Color {
    /// App background — dark slate #0B0E18 (oklch 0.13 0.015 250)
    static let privraBackground = Color("PrivraBackground")
    /// Card / sidebar background — elevated slate #141826 (oklch 0.18 0.02 250)
    static let privraSurface = Color("PrivraSurface")
    /// Primary accent — periwinkle blue #7B9AE8 (oklch 0.76 0.16 245)
    static let privraAccent = Color("PrivraAccent")
    /// High-risk indicator — crimson #FF3B30
    static let privraHighRisk = Color("PrivraHighRisk")
    /// Medium-risk indicator — warm amber #FF9500
    static let privraMediumRisk = Color("PrivraMediumRisk")
    /// Low-risk / safe indicator — muted green #30D158
    static let privraLowRisk = Color("PrivraLowRisk")
    /// Primary text — near-white with cool tint (oklch 0.96 0.01 250)
    static let privraText = Color(red: 0.937, green: 0.945, blue: 0.965)
    /// Secondary / de-emphasized text (oklch 0.66 0.01 250)
    static let privraSecondaryText = Color(red: 0.584, green: 0.608, blue: 0.667)

    // MARK: - Section tints

    static let privraDashboardTint = Color("PrivraAccent")
    static let privraAppsTint      = Color(red: 0.20, green: 0.60, blue: 1.00)
    static let privraNetworkTint   = Color(red: 0.20, green: 0.85, blue: 1.00)
    static let privraFilesTint     = Color("PrivraMediumRisk")
    static let privraSettingsTint  = Color(white: 0.55)
    static let privraTimelineTint  = Color(red: 0.68, green: 0.32, blue: 1.00)

    static func privraScore(_ score: Int) -> Color {
        score > 70 ? .privraHighRisk : (score > 30 ? .privraMediumRisk : .privraLowRisk)
    }
}

extension PrivacyRisk {
    var color: Color {
        switch self {
        case .low: return .privraLowRisk
        case .medium: return .privraMediumRisk
        case .high: return .privraHighRisk
        }
    }
}

// MARK: - Typography Tokens

extension Font {
    /// 34pt Bold Rounded — hero headings
    static let privraLargeTitle = Font.system(size: 34, weight: .bold, design: .rounded)
    /// 22pt Semibold Rounded — section headings
    static let privraTitle = Font.system(size: 22, weight: .semibold, design: .rounded)
    /// 17pt Semibold — card headings
    static let privraHeadline = Font.system(size: 17, weight: .semibold)
    /// 15pt Regular — body text
    static let privraBody = Font.system(size: 15, weight: .regular)
    /// 13pt Regular — secondary body
    static let privraSubbody = Font.system(size: 13, weight: .regular)
    /// 12pt Medium — captions, labels
    static let privraCaption = Font.system(size: 12, weight: .medium)
    /// 11pt Regular — smallest labels
    static let privraFootnote = Font.system(size: 11, weight: .regular)
}

// MARK: - Spacing Tokens

struct PrivraSpacing {
    static let xs:  CGFloat = 4
    static let sm:  CGFloat = 8
    static let md:  CGFloat = 16
    static let lg:  CGFloat = 24
    static let xl:  CGFloat = 32
    static let xxl: CGFloat = 48
    static let xxxl: CGFloat = 64
}

// MARK: - Radius Tokens

struct PrivraRadius {
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 24
}

// MARK: - Shadow Tokens

struct PrivraShadow {
    /// Close, crisp shadow layer — defines edge
    static let subtle      = Shadow(color: .black.opacity(0.18), radius: 4,  x: 0, y: 2)
    static let card        = Shadow(color: .black.opacity(0.28), radius: 4,  x: 0, y: 2)
    /// Diffuse ambient layer — pairs with card for two-layer depth
    static let cardAmbient = Shadow(color: .black.opacity(0.16), radius: 16, x: 0, y: 6)
    static let elevated    = Shadow(color: .black.opacity(0.45), radius: 24, x: 0, y: 8)

    struct Shadow {
        let color: Color
        let radius: CGFloat
        let x: CGFloat
        let y: CGFloat
    }
}

// MARK: - Animation Tokens

struct PrivraAnimation {
    /// Spring for gesture-driven or interruptible motion (button press/release, drag)
    static let interactive = Animation.spring(response: 0.2, dampingFraction: 0.7)
    /// Easing for system state changes (filter flip, selection change) — 220ms ease-in-out
    static let stateChange = Animation.easeInOut(duration: 0.22)
    /// Easing for content appearing — ease-out so it decelerates into place
    static let entrance    = Animation.easeOut(duration: 0.25)
    /// Easing for content disappearing — ease-in so it accelerates out
    static let exit        = Animation.easeIn(duration: 0.20)
}

// MARK: - Motion Helpers

struct PrivraMotion {
    static var emptyStateTransition: AnyTransition {
        AnyTransition.asymmetric(
            insertion: .opacity.combined(with: .offset(y: 8)),
            removal: .opacity
        )
    }

    static var inspectorTransition: AnyTransition {
        AnyTransition.asymmetric(
            insertion: .move(edge: .trailing).combined(with: .opacity),
            removal: .opacity
        )
    }

    static func animation(_ base: Animation, reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : base
    }

    static func transition(_ base: AnyTransition, reduceMotion: Bool) -> AnyTransition {
        reduceMotion ? .identity : base
    }

    static func emptyState(reduceMotion: Bool) -> AnyTransition {
        transition(emptyStateTransition, reduceMotion: reduceMotion)
    }

    static func inspector(reduceMotion: Bool) -> AnyTransition {
        transition(inspectorTransition, reduceMotion: reduceMotion)
    }
}

// MARK: - Button Style

/// Standard Privra press style — 0.97 scale with spring, applied to every interactive Button.
struct PrivraButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(PrivraAnimation.interactive, value: configuration.isPressed)
    }
}

// MARK: - Gradient Tokens

struct PrivraGradient {
    /// Subtle depth gradient — dark slate drifts toward a cooler violet tinge (135°).
    static let background = LinearGradient(
        colors: [
            Color(red: 0.043, green: 0.055, blue: 0.094),
            Color(red: 0.055, green: 0.063, blue: 0.129)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// Accent gradient — periwinkle blue fades toward blue-teal (calm -30° hue shift).
    static let accent = LinearGradient(
        colors: [
            Color(red: 0.482, green: 0.604, blue: 0.910),
            Color(red: 0.353, green: 0.659, blue: 0.882)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// Accent gradient at reduced opacity — for border strokes and subtle highlights.
    static func accentBorder(opacity: Double = 0.45) -> LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 0.482, green: 0.604, blue: 0.910).opacity(opacity),
                Color(red: 0.353, green: 0.659, blue: 0.882).opacity(0)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

// MARK: - ViewModifier helpers

extension View {
    /// Standard Privra card — surface background, continuous corners, semi-transparent border,
    /// and two-layer shadow (close crisp + diffuse ambient) with a single downward light source.
    func privraCard() -> some View {
        self
            .background(Color.privraSurface)
            .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: PrivraRadius.md, style: .continuous)
                    .stroke(Color.white.opacity(0.06), lineWidth: 1)
            )
            .shadow(
                color: PrivraShadow.card.color,
                radius: PrivraShadow.card.radius,
                x: PrivraShadow.card.x,
                y: PrivraShadow.card.y
            )
            .shadow(
                color: PrivraShadow.cardAmbient.color,
                radius: PrivraShadow.cardAmbient.radius,
                x: PrivraShadow.cardAmbient.x,
                y: PrivraShadow.cardAmbient.y
            )
    }

    /// Privra glass surface (for overlapping UI)
    func privraGlass() -> some View {
        self
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.md, style: .continuous))
    }
}
