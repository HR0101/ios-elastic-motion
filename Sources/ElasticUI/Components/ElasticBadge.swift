// @elastic-layer: Layer 2 (UI Components)
// @platforms: iOS 17.0 - 27.x, iPadOS 17.0 - 27.x, macOS 14.0 - 27.x
// @keywords: badge, status, count, pill, dot, indicator, elastic, spring, accessibility

import ElasticMotionCore
import ElasticMotionFoundation
import SwiftUI

/// Visual style variants for `ElasticBadge`.
public enum ElasticBadgeVariant: String, Sendable, Equatable, CaseIterable {
    case filled
    case tinted
    case outlined
    case dot
}

/// A compact status, label, or numeric count badge with spring-driven update feedback.
public struct ElasticBadge: View {
    @Environment(\.elasticTheme) private var elasticTheme
    @Environment(\.elasticMotionIntensity) private var motionIntensity
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @ScaledMetric(relativeTo: .caption) private var dotDiameter: CGFloat = 10
    @ScaledMetric(relativeTo: .caption) private var minHeight: CGFloat = 22
    @ScaledMetric(relativeTo: .caption) private var iconDimension: CGFloat = 11

    @State private var popScale: CGFloat = 1.0
    @State private var contentOpacity: Double = 1.0
    @State private var popTask: Task<Void, Never>?

    private let displayText: String?
    private let systemImage: String?
    private let variant: ElasticBadgeVariant
    private let tint: Color?
    private let isNumeric: Bool
    private let customAccessibilityLabel: String?

    /// Creates a text badge with an optional leading SF Symbol.
    public init(
        _ text: String,
        systemImage: String? = nil,
        variant: ElasticBadgeVariant = .tinted,
        tint: Color? = nil
    ) {
        self.displayText = text
        self.systemImage = systemImage
        self.variant = variant
        self.tint = tint
        self.isNumeric = false
        self.customAccessibilityLabel = nil
    }

    /// Creates a numeric count badge capped at `maxCount`.
    public init(
        count: Int,
        maxCount: Int = 99,
        variant: ElasticBadgeVariant = .filled,
        tint: Color? = nil
    ) {
        let clampedMax = max(0, maxCount)
        let clampedCount = max(0, count)
        if clampedCount > clampedMax {
            self.displayText = "\(clampedMax)+"
            self.customAccessibilityLabel = "More than \(clampedMax)"
        } else {
            self.displayText = "\(clampedCount)"
            self.customAccessibilityLabel = "\(clampedCount)"
        }
        self.systemImage = nil
        self.variant = variant
        self.tint = tint
        self.isNumeric = true
    }

    /// Creates a compact status dot badge.
    public init(
        variant: ElasticBadgeVariant = .dot,
        tint: Color? = nil,
        accessibilityLabel: String = "Status indicator"
    ) {
        self.displayText = nil
        self.systemImage = nil
        self.variant = variant
        self.tint = tint
        self.isNumeric = false
        self.customAccessibilityLabel = accessibilityLabel
    }

    public var body: some View {
        Group {
            if isDotPresentation {
                dotView
            } else {
                pillView
            }
        }
        .scaleEffect(reduceMotion ? 1.0 : popScale)
        .opacity(contentOpacity)
        .onChange(of: changeToken) { _, _ in
            triggerUpdateFeedback()
        }
        .onDisappear {
            popTask?.cancel()
            popTask = nil
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(resolvedAccessibilityLabel))
    }

    private var isDotPresentation: Bool {
        variant == .dot || (displayText == nil && systemImage == nil)
    }

    private var changeToken: String {
        "\(displayText ?? "")|\(systemImage ?? "")|\(variant.rawValue)"
    }

    private var resolvedTint: Color {
        tint ?? elasticTheme.colors.accent
    }

    private var resolvedAccessibilityLabel: String {
        if let customAccessibilityLabel {
            return customAccessibilityLabel
        }
        return displayText ?? "Status indicator"
    }

    private var foregroundColor: Color {
        switch variant {
        case .filled:
            return elasticTheme.colors.onAccent
        case .tinted, .outlined:
            return reduceTransparency ? elasticTheme.colors.ink : resolvedTint
        case .dot:
            return resolvedTint
        }
    }

    private var backgroundColor: Color {
        switch variant {
        case .filled:
            return resolvedTint
        case .tinted:
            return reduceTransparency
                ? elasticTheme.colors.opaqueSurface
                : resolvedTint.opacity(0.16)
        case .outlined:
            return reduceTransparency
                ? elasticTheme.colors.opaqueSurface
                : Color.clear
        case .dot:
            return resolvedTint
        }
    }

    private var borderColor: Color {
        switch variant {
        case .filled:
            return reduceTransparency
                ? elasticTheme.colors.ink.opacity(0.35)
                : Color.clear
        case .tinted:
            return reduceTransparency
                ? resolvedTint
                : resolvedTint.opacity(0.28)
        case .outlined:
            return resolvedTint
        case .dot:
            return reduceTransparency
                ? elasticTheme.colors.ink.opacity(0.4)
                : Color.clear
        }
    }

    private var borderLineWidth: CGFloat {
        switch variant {
        case .filled:
            return reduceTransparency ? 1.25 : 0
        case .tinted:
            return reduceTransparency ? 1.5 : 0.75
        case .outlined:
            return reduceTransparency ? 1.75 : 1.25
        case .dot:
            return reduceTransparency ? 1.5 : 0
        }
    }

    private var dotView: some View {
        Circle()
            .fill(resolvedTint)
            .frame(width: dotDiameter, height: dotDiameter)
            .overlay {
                if borderLineWidth > 0 {
                    Circle()
                        .strokeBorder(borderColor, lineWidth: borderLineWidth)
                }
            }
    }

    private var pillView: some View {
        HStack(spacing: elasticTheme.spacing.xxs) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: iconDimension, weight: .semibold))
                    .accessibilityHidden(true)
            }

            if let displayText {
                Text(displayText)
                    .font(badgeFont)
                    .lineLimit(1)
            }
        }
        .foregroundStyle(foregroundColor)
        .padding(.horizontal, isNumeric ? elasticTheme.spacing.xs : elasticTheme.spacing.sm)
        .padding(.vertical, elasticTheme.spacing.xxs)
        .frame(minWidth: isNumeric ? minHeight : nil, minHeight: minHeight)
        .background(Capsule().fill(backgroundColor))
        .overlay {
            if borderLineWidth > 0 {
                Capsule()
                    .strokeBorder(borderColor, lineWidth: borderLineWidth)
            }
        }
    }

    private var badgeFont: Font {
        let base = elasticTheme.typography.caption.font()
        return isNumeric ? base.monospacedDigit() : base
    }

    private func triggerUpdateFeedback() {
        popTask?.cancel()
        popTask = nil

        if reduceMotion {
            contentOpacity = 0.45
            withAnimation(.easeInOut(duration: 0.18)) {
                contentOpacity = 1.0
            }
            return
        }

        let popAnimation = ElasticMotion.animation(
            elasticTheme.motion.pop,
            intensity: motionIntensity,
            reduceMotion: reduceMotion
        )

        withAnimation(popAnimation) {
            popScale = 1.12
        }

        popTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(90))
            guard !Task.isCancelled else { return }
            withAnimation(popAnimation) {
                popScale = 1.0
            }
        }
    }
}
