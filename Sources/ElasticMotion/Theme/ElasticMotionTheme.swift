import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Semantic color theme for ElasticMotion components, decoupled from motion tokens.
public struct ElasticMotionTheme: Sendable, Equatable {
    public var accent: Color
    public var pillAccent: Color
    public var softSurface: Color
    public var sheetTop: Color
    public var sheetBottom: Color
    public var homeBackgroundTop: Color
    public var homeBackgroundBottom: Color
    public var glassFill: Color
    public var opaqueSurface: Color
    public var scrim: Color
    public var destructive: Color
    public var ink: Color
    public var disabledControl: Color
    public var onAccent: Color
    public var sparkleSecondary: Color

    public init(
        accent: Color = .accentColor,
        pillAccent: Color = .accentColor,
        softSurface: Color = PlatformColor.secondarySystemBackground,
        sheetTop: Color = PlatformColor.systemBackground,
        sheetBottom: Color = PlatformColor.secondarySystemBackground,
        homeBackgroundTop: Color = PlatformColor.systemBackground,
        homeBackgroundBottom: Color = PlatformColor.secondarySystemBackground,
        glassFill: Color = PlatformColor.tertiarySystemBackground.opacity(0.72),
        opaqueSurface: Color = PlatformColor.secondarySystemBackground,
        scrim: Color = .black.opacity(0.32),
        destructive: Color = .red,
        ink: Color = .primary,
        disabledControl: Color = PlatformColor.tertiaryLabel,
        onAccent: Color = .white,
        sparkleSecondary: Color = .accentColor.opacity(0.65)
    ) {
        self.accent = accent
        self.pillAccent = pillAccent
        self.softSurface = softSurface
        self.sheetTop = sheetTop
        self.sheetBottom = sheetBottom
        self.homeBackgroundTop = homeBackgroundTop
        self.homeBackgroundBottom = homeBackgroundBottom
        self.glassFill = glassFill
        self.opaqueSurface = opaqueSurface
        self.scrim = scrim
        self.destructive = destructive
        self.ink = ink
        self.disabledControl = disabledControl
        self.onAccent = onAccent
        self.sparkleSecondary = sparkleSecondary
    }

    /// Adaptive system theme aligned with iOS HIG light and dark appearances.
    public static let system = ElasticMotionTheme()

    /// Reference pastel palette preserved from the original visual prototype.
    public static let pastel = ElasticMotionTheme(
        accent: Color(hex: 0x644694),
        pillAccent: Color(hex: 0x674CB0),
        softSurface: Color(hex: 0xE5DCF5),
        sheetTop: Color(hex: 0xFCE9F6),
        sheetBottom: Color(hex: 0xFEF3FB),
        homeBackgroundTop: Color(hex: 0xF6ECF9),
        homeBackgroundBottom: Color(hex: 0xFDF6FC),
        glassFill: Color(hex: 0xF4F4F6).opacity(0.85),
        opaqueSurface: Color(hex: 0xF4F4F6),
        scrim: Color(hex: 0x191729).opacity(0.28),
        destructive: Color(hex: 0xA00C1A),
        ink: Color(hex: 0x191729),
        disabledControl: Color(hex: 0xA4A0AB),
        onAccent: .white,
        sparkleSecondary: Color(hex: 0xE5DCF5)
    )
}

private struct ElasticMotionThemeKey: EnvironmentKey {
    static let defaultValue: ElasticMotionTheme = .system
}

public extension EnvironmentValues {
    var elasticMotionTheme: ElasticMotionTheme {
        get { self[ElasticMotionThemeKey.self] }
        set { self[ElasticMotionThemeKey.self] = newValue }
    }
}

public extension View {
    /// Applies an `ElasticMotionTheme` to this view hierarchy.
    func elasticMotionTheme(_ theme: ElasticMotionTheme) -> some View {
        environment(\.elasticMotionTheme, theme)
    }
}

@usableFromInline
enum PlatformColor {
    @usableFromInline
    static var systemBackground: Color {
        #if canImport(UIKit)
        Color(uiColor: .systemBackground)
        #elseif canImport(AppKit)
        Color(nsColor: .windowBackgroundColor)
        #else
        .white
        #endif
    }

    @usableFromInline
    static var secondarySystemBackground: Color {
        #if canImport(UIKit)
        Color(uiColor: .secondarySystemBackground)
        #elseif canImport(AppKit)
        Color(nsColor: .controlBackgroundColor)
        #else
        Color(white: 0.95)
        #endif
    }

    @usableFromInline
    static var tertiarySystemBackground: Color {
        #if canImport(UIKit)
        Color(uiColor: .tertiarySystemBackground)
        #elseif canImport(AppKit)
        Color(nsColor: .underPageBackgroundColor)
        #else
        Color(white: 0.92)
        #endif
    }

    @usableFromInline
    static var tertiaryLabel: Color {
        #if canImport(UIKit)
        Color(uiColor: .tertiaryLabel)
        #elseif canImport(AppKit)
        Color(nsColor: .tertiaryLabelColor)
        #else
        .secondary.opacity(0.6)
        #endif
    }
}

private extension Color {
    init(hex: UInt32, opacity: Double = 1.0) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }
}
