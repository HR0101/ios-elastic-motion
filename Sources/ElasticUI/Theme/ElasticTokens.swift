// @elastic-layer: Layer 2 (Design Tokens & Theme)
// @platforms: iOS 17.0 - 27.x, iPadOS 17.0 - 27.x, macOS 14.0 - 27.x
// @keywords: theme, tokens, typography, spacing, radius, elevation, motion, haptics, designSystem

import ElasticMotionCore
import ElasticMotionFoundation
import SwiftUI

/// Typography token descriptor supporting Dynamic Type scaling via `Font.TextStyle`.
public struct ElasticTypographyToken: Sendable, Equatable, Hashable {
    public var size: CGFloat
    public var weight: Font.Weight
    public var design: Font.Design
    public var tracking: CGFloat

    public init(
        size: CGFloat,
        weight: Font.Weight = .regular,
        design: Font.Design = .default,
        tracking: CGFloat = 0
    ) {
        self.size = size
        self.weight = weight
        self.design = design
        self.tracking = tracking
    }

    public func font() -> Font {
        .system(size: size, weight: weight, design: design)
    }
}

/// Semantic typography scale for ElasticUI components.
public struct ElasticTypographyTokens: Sendable, Equatable, Hashable {
    public var title: ElasticTypographyToken
    public var headline: ElasticTypographyToken
    public var body: ElasticTypographyToken
    public var callout: ElasticTypographyToken
    public var caption: ElasticTypographyToken
    public var metric: ElasticTypographyToken

    public init(
        title: ElasticTypographyToken = ElasticTypographyToken(size: 22, weight: .bold),
        headline: ElasticTypographyToken = ElasticTypographyToken(size: 16, weight: .semibold),
        body: ElasticTypographyToken = ElasticTypographyToken(size: 15, weight: .regular),
        callout: ElasticTypographyToken = ElasticTypographyToken(size: 14, weight: .medium),
        caption: ElasticTypographyToken = ElasticTypographyToken(size: 12, weight: .medium),
        metric: ElasticTypographyToken = ElasticTypographyToken(size: 28, weight: .bold, design: .rounded)
    ) {
        self.title = title
        self.headline = headline
        self.body = body
        self.callout = callout
        self.caption = caption
        self.metric = metric
    }

    public static let `default` = ElasticTypographyTokens()
}

/// Semantic spacing scale for ElasticUI layouts.
public struct ElasticSpacingTokens: Sendable, Equatable, Hashable {
    public var xxs: CGFloat
    public var xs: CGFloat
    public var sm: CGFloat
    public var md: CGFloat
    public var lg: CGFloat
    public var xl: CGFloat

    public init(
        xxs: CGFloat = 4,
        xs: CGFloat = 8,
        sm: CGFloat = 12,
        md: CGFloat = 16,
        lg: CGFloat = 24,
        xl: CGFloat = 32
    ) {
        self.xxs = xxs
        self.xs = xs
        self.sm = sm
        self.md = md
        self.lg = lg
        self.xl = xl
    }

    public static let `default` = ElasticSpacingTokens()
}

/// Corner radius tokens aligned with continuous squircle geometry.
public struct ElasticRadiusTokens: Sendable, Equatable, Hashable {
    public var sm: CGFloat
    public var md: CGFloat
    public var lg: CGFloat
    public var xl: CGFloat
    public var sheet: CGFloat
    public var pill: CGFloat

    public init(
        sm: CGFloat = 8,
        md: CGFloat = 14,
        lg: CGFloat = 20,
        xl: CGFloat = 28,
        sheet: CGFloat = 32,
        pill: CGFloat = 999
    ) {
        self.sm = sm
        self.md = md
        self.lg = lg
        self.xl = xl
        self.sheet = sheet
        self.pill = pill
    }

    public static let `default` = ElasticRadiusTokens()
}

/// Shadow token describing elevation depth.
public struct ElasticShadowToken: Sendable, Equatable {
    public var color: Color
    public var radius: CGFloat
    public var x: CGFloat
    public var y: CGFloat

    public init(
        color: Color = .black.opacity(0.10),
        radius: CGFloat = 12,
        x: CGFloat = 0,
        y: CGFloat = 6
    ) {
        self.color = color
        self.radius = radius
        self.x = x
        self.y = y
    }
}

/// Semantic elevation hierarchy for surfaces and floating overlays.
public struct ElasticElevationTokens: Sendable, Equatable {
    public var flat: ElasticShadowToken
    public var card: ElasticShadowToken
    public var floating: ElasticShadowToken
    public var overlay: ElasticShadowToken

    public init(
        flat: ElasticShadowToken = ElasticShadowToken(color: .clear, radius: 0, x: 0, y: 0),
        card: ElasticShadowToken = ElasticShadowToken(color: .black.opacity(0.08), radius: 10, x: 0, y: 4),
        floating: ElasticShadowToken = ElasticShadowToken(color: .black.opacity(0.14), radius: 18, x: 0, y: 8),
        overlay: ElasticShadowToken = ElasticShadowToken(color: .black.opacity(0.22), radius: 28, x: 0, y: 12)
    ) {
        self.flat = flat
        self.card = card
        self.floating = floating
        self.overlay = overlay
    }

    public static let `default` = ElasticElevationTokens()
}

/// Motion personality tokens referencing pure Layer 0 spring specs.
public struct ElasticMotionTokens: Sendable, Equatable {
    public var defaultIntensity: MotionIntensity
    public var press: ElasticSpringSpec
    public var detent: ElasticSpringSpec
    public var sheet: ElasticSpringSpec
    public var pop: ElasticSpringSpec

    public init(
        defaultIntensity: MotionIntensity = .standard,
        press: ElasticSpringSpec = .snappyElastic,
        detent: ElasticSpringSpec = .snappyElastic,
        sheet: ElasticSpringSpec = .viscousRubber,
        pop: ElasticSpringSpec = .underdampedPop
    ) {
        self.defaultIntensity = defaultIntensity
        self.press = press
        self.detent = detent
        self.sheet = sheet
        self.pop = pop
    }

    public static let `default` = ElasticMotionTokens()
}

/// Haptic behavior tokens governing tactile output across ElasticUI.
public struct ElasticHapticTokens: Sendable, Equatable {
    public var isEnabled: Bool
    public var intensityScale: Float

    public init(isEnabled: Bool = true, intensityScale: Float = 1.0) {
        self.isEnabled = isEnabled
        self.intensityScale = intensityScale
    }

    public static let `default` = ElasticHapticTokens()
}

/// Unified 7-axis design system theme for `ElasticUI` (Color, Typography, Spacing, Radius, Elevation, Motion, Haptics).
/// Defaults to `.system` so apps adopt ElasticUI with zero visual lock-in.
public struct ElasticTheme: Sendable, Equatable {
    public var colors: ElasticMotionTheme
    public var typography: ElasticTypographyTokens
    public var spacing: ElasticSpacingTokens
    public var radius: ElasticRadiusTokens
    public var elevation: ElasticElevationTokens
    public var motion: ElasticMotionTokens
    public var haptics: ElasticHapticTokens

    public init(
        colors: ElasticMotionTheme = .system,
        typography: ElasticTypographyTokens = .default,
        spacing: ElasticSpacingTokens = .default,
        radius: ElasticRadiusTokens = .default,
        elevation: ElasticElevationTokens = .default,
        motion: ElasticMotionTokens = .default,
        haptics: ElasticHapticTokens = .default
    ) {
        self.colors = colors
        self.typography = typography
        self.spacing = spacing
        self.radius = radius
        self.elevation = elevation
        self.motion = motion
        self.haptics = haptics
    }

    /// Zero-config system-first theme aligned with Apple HIG light, dark, and Liquid Glass environments.
    public static let system = ElasticTheme()

    /// Reference pastel palette preset matching `ElasticMotionTheme.pastel`.
    public static let pastel = ElasticTheme(colors: .pastel)
}

private struct ElasticThemeKey: EnvironmentKey {
    static let defaultValue: ElasticTheme = .system
}

public extension EnvironmentValues {
    var elasticTheme: ElasticTheme {
        get { self[ElasticThemeKey.self] }
        set { self[ElasticThemeKey.self] = newValue }
    }
}

public extension View {
    /// Applies a unified 7-axis `ElasticTheme` and propagates its color, motion intensity, and haptics settings.
    func elasticTheme(_ theme: ElasticTheme) -> some View {
        self
            .environment(\.elasticTheme, theme)
            .environment(\.elasticMotionTheme, theme.colors)
            .environment(\.elasticMotionIntensity, theme.motion.defaultIntensity)
            .environment(\.elasticHapticsEnabled, theme.haptics.isEnabled)
    }
}
