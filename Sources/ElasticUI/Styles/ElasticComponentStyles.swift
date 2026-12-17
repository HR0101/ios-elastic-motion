// @elastic-layer: Layer 2 (Composable Style Protocols)
// @platforms: iOS 17.0 - 27.x, iPadOS 17.0 - 27.x, macOS 14.0 - 27.x
// @keywords: style, surface, card, configuration, headless, protocol, environment

import ElasticMotionFoundation
import SwiftUI

/// Configuration passed to custom `ElasticSurfaceStyle` implementations.
@MainActor
public struct ElasticSurfaceStyleConfiguration {
    public struct Content: View {
        let storage: AnyView
        public var body: some View { storage }
    }

    public let content: Content
    public let isPressed: Bool
    public let isInteractive: Bool

    public init<V: View>(
        content: V,
        isPressed: Bool = false,
        isInteractive: Bool = true
    ) {
        self.content = Content(storage: AnyView(content))
        self.isPressed = isPressed
        self.isInteractive = isInteractive
    }
}

/// SwiftUI-idiomatic style protocol for customizing `ElasticUI` surfaces and cards without forking.
public protocol ElasticSurfaceStyle: Sendable {
    associatedtype Body: View
    @MainActor @ViewBuilder func makeBody(configuration: ElasticSurfaceStyleConfiguration) -> Body
}

/// Default adaptive surface style backed by `ElasticTheme` tokens and `MotionFeedbackPolicy`.
public struct StandardElasticSurfaceStyle: ElasticSurfaceStyle {
    public init() {}

    public func makeBody(configuration: ElasticSurfaceStyleConfiguration) -> some View {
        StandardElasticSurfaceBody(configuration: configuration)
    }
}

private struct StandardElasticSurfaceBody: View {
    let configuration: ElasticSurfaceStyleConfiguration

    @Environment(\.elasticTheme) private var theme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast

    private var usesHighContrastBorder: Bool {
        reduceTransparency || colorSchemeContrast == .increased
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: theme.radius.lg, style: .continuous)

        configuration.content
            .padding(theme.spacing.md)
            .background(
                shape.fill(reduceTransparency ? theme.colors.opaqueSurface : theme.colors.softSurface)
            )
            .overlay {
                if usesHighContrastBorder {
                    shape.strokeBorder(theme.colors.ink.opacity(0.24), lineWidth: 1.25)
                }
            }
            .shadow(
                color: theme.elevation.card.color,
                radius: theme.elevation.card.radius,
                x: theme.elevation.card.x,
                y: theme.elevation.card.y
            )
    }
}

/// Translucent glass surface style that degrades cleanly under Reduce Transparency.
public struct GlassElasticSurfaceStyle: ElasticSurfaceStyle {
    public init() {}

    public func makeBody(configuration: ElasticSurfaceStyleConfiguration) -> some View {
        GlassElasticSurfaceBody(configuration: configuration)
    }
}

private struct GlassElasticSurfaceBody: View {
    let configuration: ElasticSurfaceStyleConfiguration

    @Environment(\.elasticTheme) private var theme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: theme.radius.lg, style: .continuous)

        configuration.content
            .padding(theme.spacing.md)
            .background {
                if reduceTransparency {
                    shape.fill(theme.colors.opaqueSurface)
                } else {
                    shape.fill(.ultraThinMaterial)
                }
            }
            .overlay {
                shape.strokeBorder(
                    theme.colors.ink.opacity(reduceTransparency ? 0.28 : 0.12),
                    lineWidth: 1
                )
            }
            .shadow(
                color: theme.elevation.floating.color,
                radius: theme.elevation.floating.radius,
                x: theme.elevation.floating.x,
                y: theme.elevation.floating.y
            )
    }
}

public extension ElasticSurfaceStyle where Self == StandardElasticSurfaceStyle {
    static var standard: StandardElasticSurfaceStyle { StandardElasticSurfaceStyle() }
}

public extension ElasticSurfaceStyle where Self == GlassElasticSurfaceStyle {
    static var glass: GlassElasticSurfaceStyle { GlassElasticSurfaceStyle() }
}

/// Type-erased wrapper enabling environment-injected `ElasticSurfaceStyle`.
public struct AnyElasticSurfaceStyle: ElasticSurfaceStyle {
    private let builder: @MainActor @Sendable (ElasticSurfaceStyleConfiguration) -> AnyView

    public init<S: ElasticSurfaceStyle>(_ style: S) {
        self.builder = { configuration in
            AnyView(style.makeBody(configuration: configuration))
        }
    }

    @MainActor
    public func makeBody(configuration: ElasticSurfaceStyleConfiguration) -> some View {
        builder(configuration)
    }
}

private struct ElasticSurfaceStyleKey: EnvironmentKey {
    static let defaultValue = AnyElasticSurfaceStyle(StandardElasticSurfaceStyle())
}

public extension EnvironmentValues {
    var elasticSurfaceStyle: AnyElasticSurfaceStyle {
        get { self[ElasticSurfaceStyleKey.self] }
        set { self[ElasticSurfaceStyleKey.self] = newValue }
    }
}

public extension View {
    /// Sets the surface style for `ElasticSurface` containers in this view hierarchy.
    func elasticSurfaceStyle<S: ElasticSurfaceStyle>(_ style: S) -> some View {
        environment(\.elasticSurfaceStyle, AnyElasticSurfaceStyle(style))
    }
}

/// Composable surface container styled via `ElasticSurfaceStyle` and `ElasticTheme`.
public struct ElasticSurface<Content: View>: View {
    private let isInteractive: Bool
    private let content: Content

    @Environment(\.elasticSurfaceStyle) private var style

    public init(isInteractive: Bool = true, @ViewBuilder content: () -> Content) {
        self.isInteractive = isInteractive
        self.content = content()
    }

    public var body: some View {
        style.makeBody(
            configuration: ElasticSurfaceStyleConfiguration(
                content: content,
                isPressed: false,
                isInteractive: isInteractive
            )
        )
    }
}
