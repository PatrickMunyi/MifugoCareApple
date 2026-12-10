// MifugoCare — Theme.swift
// Centralised design tokens: colours, typography, spacing, radii
// Klaxon Digital · April 2026

import SwiftUI

// ─────────────────────────────────────────────────────────────
// MARK: - Brand Palette
// ─────────────────────────────────────────────────────────────

extension Color {
    // Core green ramp
    static let themeGreen      = Color("MifugoGreen")
    static let themeLightGreen = Color("MifugoLightGreen")
    static let themeDarkGreen  = Color("MifugoDarkGreen")

    // Accent / status
    static let themeRed        = Color("MifugoRed")
    static let themeAmber      = Color("MifugoAmber")

    // Extended semantic palette
    static let themeBlue       = Color("MifugoBlue")
    static let themeCream      = Color("MifugoCream")
    static let themeSlate      = Color("MifugoSlate")
}

// ─────────────────────────────────────────────────────────────
// MARK: - Theme Namespace
// ─────────────────────────────────────────────────────────────

enum Theme {

    // ── Brand colours (shorthand) ────────────────────────────
    static let green       = Color.themeGreen
    static let lightGreen  = Color.themeLightGreen
    static let darkGreen   = Color.themeDarkGreen
    static let red         = Color.themeRed
    static let amber       = Color.themeAmber
    static let blue        = Color.themeBlue
    static let cream       = Color.themeCream
    static let slate       = Color.themeSlate

    // ── Adaptive text ────────────────────────────────────────
    static let primaryText    = Color(.label)
    static let secondaryText  = Color(.secondaryLabel)
    static let tertiaryText   = Color(.tertiaryLabel)
    static let invertedText   = Color(.systemBackground)

    // ── Adaptive surfaces ────────────────────────────────────
    static let background            = Color(.systemBackground)
    static let groupedBackground     = Color(.systemGroupedBackground)
    static let cardBackground        = Color(.secondarySystemGroupedBackground)
    static let elevatedBackground    = Color(.tertiarySystemGroupedBackground)
    static let separator             = Color(.separator)

    // ── Branded surfaces ─────────────────────────────────────
    static let avatarFill            = Color.themeGreen.opacity(0.20)
    static let avatarStroke          = Color.themeGreen.opacity(0.45)
    static let badgeBackground       = Color.themeLightGreen
    static let badgeText             = Color.themeDarkGreen
    static let navBarBackground      = Color.themeDarkGreen
    static let primaryButtonFill     = Color.themeGreen
    static let primaryButtonText     = Color.white
    static let destructiveColor      = Color.themeRed
    static let warningColor          = Color.themeAmber
    static let infoColor             = Color.themeBlue

    // ── Status / category colours ────────────────────────────
    static let statusCompleted  = Color.themeGreen
    static let statusMissed     = Color.themeRed
    static let statusPending    = Color.themeAmber
    static let statusInfo       = Color.themeBlue

    // ── Icon tints by domain ─────────────────────────────────
    static let iconAnimal       = Color.themeGreen
    static let iconMilk         = Color.cyan
    static let iconSupply       = Color.themeAmber
    static let iconTask         = Color.themeGreen
    static let iconAlert        = Color.themeRed
    static let iconProfile      = Color.themeBlue

    // ─────────────────────────────────────────────────────────
    // MARK: Typography
    // ─────────────────────────────────────────────────────────

    enum Font {
        static let largeTitle  = SwiftUI.Font.system(size: 34, weight: .bold)
        static let title1      = SwiftUI.Font.system(size: 28, weight: .bold)
        static let title2      = SwiftUI.Font.system(size: 22, weight: .semibold)
        static let title3      = SwiftUI.Font.system(size: 20, weight: .semibold)
        static let headline    = SwiftUI.Font.system(size: 17, weight: .semibold)
        static let body        = SwiftUI.Font.system(size: 17, weight: .regular)
        static let callout     = SwiftUI.Font.system(size: 16, weight: .regular)
        static let subheadline = SwiftUI.Font.system(size: 15, weight: .regular)
        static let footnote    = SwiftUI.Font.system(size: 13, weight: .regular)
        static let caption     = SwiftUI.Font.system(size: 12, weight: .regular)
        static let caption2    = SwiftUI.Font.system(size: 11, weight: .regular)
        static let captionBold = SwiftUI.Font.system(size: 12, weight: .semibold)

        // Monospaced — for stats / values
        static let statValue   = SwiftUI.Font.system(size: 15, weight: .medium, design: .monospaced)
        static let statLarge   = SwiftUI.Font.system(size: 28, weight: .bold, design: .monospaced)
    }

    // ─────────────────────────────────────────────────────────
    // MARK: Spacing
    // ─────────────────────────────────────────────────────────

    enum Spacing {
        static let xxs: CGFloat =  2
        static let xs:  CGFloat =  4
        static let sm:  CGFloat =  8
        static let md:  CGFloat = 12
        static let lg:  CGFloat = 16
        static let xl:  CGFloat = 24
        static let xxl: CGFloat = 32
    }

    // ─────────────────────────────────────────────────────────
    // MARK: Corner Radii
    // ─────────────────────────────────────────────────────────

    enum Radius {
        /// Golden ratio, used to derive the radius scale.
        static let phi: CGFloat = 1.618_033_988_7

        // Fibonacci radius scale: each step is the sum of the previous two,
        // which approximates φ and gives Apple-like continuous corners.
        static let xs:  CGFloat =  5
        static let sm:  CGFloat =  8
        static let md:  CGFloat = 13
        static let lg:  CGFloat = 21
        static let xl:  CGFloat = 34
        static let xxl: CGFloat = 55
        static let pill: CGFloat = 999

        /// Concentric corners: an inner surface nested inside an outer one uses
        /// `outer − inset` so the curves share a centre. Apple’s cleanest
        /// nested-card look comes from this single rule.
        static func concentric(outer: CGFloat, inset: CGFloat, minimum: CGFloat = xs) -> CGFloat {
            max(minimum, outer - inset)
        }

        /// Radius derived from a surface height, capped to the golden scale.
        static func forHeight(_ height: CGFloat) -> CGFloat {
            let raw = height / (phi * phi * phi * phi)
            return min(xl, max(sm, raw))
        }
    }

    // ─────────────────────────────────────────────────────────
    // MARK: Icon Sizes
    // ─────────────────────────────────────────────────────────

    enum IconSize {
        static let sm:  CGFloat = 16
        static let md:  CGFloat = 20
        static let lg:  CGFloat = 24
        static let xl:  CGFloat = 32
    }

    // ─────────────────────────────────────────────────────────
    // MARK: Avatar
    // ─────────────────────────────────────────────────────────

    enum Avatar {
        static let sizeSm:  CGFloat = 36
        static let sizeMd:  CGFloat = 48
        static let sizeLg:  CGFloat = 64
        static let sizeXl:  CGFloat = 80
        static let strokeWidth: CGFloat = 1.5
    }

    // ─────────────────────────────────────────────────────────
    // MARK: Shadows
    // ─────────────────────────────────────────────────────────

    enum Shadow {
        static let colorLight = Color.black.opacity(0.06)
        static let colorDark  = Color.black.opacity(0.20)
        static let radiusSm:  CGFloat =  4
        static let radiusMd:  CGFloat =  8
        static let radiusLg:  CGFloat = 16
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: - Convenience View Modifiers
// ─────────────────────────────────────────────────────────────

extension View {
    /// Applies a standard MifugoCare card style with continuous (squircle) corners.
    func mifugoCard(radius: CGFloat = Theme.Radius.lg) -> some View {
        self
            .padding(Theme.Spacing.lg)
            .background(Theme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .shadow(color: Theme.Shadow.colorLight, radius: Theme.Shadow.radiusSm, y: 2)
    }

    /// A nested surface whose corners stay concentric with its parent card.
    func mifugoInnerSurface(
        color: Color = Theme.elevatedBackground,
        outerRadius: CGFloat = Theme.Radius.lg,
        inset: CGFloat = Theme.Spacing.lg
    ) -> some View {
        let innerRadius = Theme.Radius.concentric(outer: outerRadius, inset: inset)
        return self
            .background(color)
            .clipShape(RoundedRectangle(cornerRadius: innerRadius, style: .continuous))
    }

    /// Applies the primary branded button style.
    func mifugoPrimaryButton() -> some View {
        self
            .font(Theme.Font.headline)
            .foregroundStyle(Theme.primaryButtonText)
            .padding(.vertical, Theme.Spacing.md)
            .padding(.horizontal, Theme.Spacing.xl)
            .background(Theme.primaryButtonFill)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
    }
    
    /// Applies a secondary bordered button style.
    func mifugoSecondaryButton() -> some View {
        self
            .font(Theme.Font.headline)
            .foregroundStyle(Theme.green)
            .padding(.vertical, Theme.Spacing.md)
            .padding(.horizontal, Theme.Spacing.xl)
            .background(Color.clear)
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                    .stroke(Theme.green, lineWidth: 1.5)
            )
    }
    
    /// Applies a destructive button style.
    func mifugoDestructiveButton() -> some View {
        self
            .font(Theme.Font.headline)
            .foregroundStyle(.white)
            .padding(.vertical, Theme.Spacing.md)
            .padding(.horizontal, Theme.Spacing.xl)
            .background(Theme.destructiveColor)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
    }
}
// Add this to your Theme.swift file after the existing Theme enum

// MARK: - Accessibility Extensions for Theme

extension Theme {
    // Adaptive color based on high contrast mode
    static func adaptiveColor(_ normalColor: Color, highContrastColor: Color = .white) -> Color {
        let manager = AccessibilityManager.shared
        if manager.highContrastMode && !manager.highContrastTextOnly {
            return highContrastColor
        }
        return normalColor
    }
    
    // Adaptive background based on high contrast mode
    static func adaptiveBackground(_ normalBackground: Color, highContrastBackground: Color = Color(.systemBackground)) -> Color {
        let manager = AccessibilityManager.shared
        if manager.highContrastMode {
            return highContrastBackground
        }
        return normalBackground
    }
    
    // Dynamic spacing based on accessibility settings
    static func dynamicSpacing(_ baseSpacing: CGFloat) -> CGFloat {
        let multiplier = AccessibilityManager.shared.useLargerTouchTargets ? 1.2 : 1.0
        return baseSpacing * multiplier
    }
}
// ─────────────────────────────────────────────────────────────
// MARK: - Assets.xcassets Checklist
// ─────────────────────────────────────────────────────────────
//
// ✅ Ensure each name below has a Colour Set in Assets.xcassets
//    with both "Any Appearance" and "Dark" variants defined:
//
//   MifugoGreen       Any: #60AD45    Dark: #60AD45
//   MifugoLightGreen  Any: #DAFED2    Dark: #163A0B
//   MifugoDarkGreen   Any: #163A0B    Dark: #DAFED2
//   MifugoRed         Any: #FF2600    Dark: #FF4D33
//   MifugoAmber       Any: #EC9836    Dark: #F0A84A
//   MifugoBlue        Any: #2E86DE    Dark: #4F9EE8
//   MifugoCream       Any: #F5F0E8    Dark: #1C1C1E
//   MifugoSlate       Any: #4A5568    Dark: #A0AEC0
