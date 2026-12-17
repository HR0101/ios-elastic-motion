// @elastic-layer: Layer 2 (Feedback Component)
// @platforms: iOS 17.0 - 27.x, macOS 14.0 - 27.x
// @keywords: toast, banner, pill, notification, status

import ElasticMotionCore
import ElasticMotionFoundation
import SwiftUI

public struct ElasticToastPill: View {
    public let message: String?
    public let icon: String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.elasticMotionTheme) private var theme

    public init(
        message: String?,
        icon: String = "checkmark.circle.fill"
    ) {
        self.message = message
        self.icon = icon
    }

    public var body: some View {
        let toastAnimation: Animation = reduceMotion
            ? ElasticMotion.microFade
            : (message != nil ? ElasticMotion.toastOpen : ElasticMotion.toastClose)

        ZStack {
            if let message, !message.isEmpty {
                pillContent(message: message)
                    .transition(toastTransition)
            }
        }
        .animation(toastAnimation, value: message)
        .allowsHitTesting(false)
    }

    private func pillContent(message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(theme.accent)
                .accessibilityHidden(true)

            Text(message)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(theme.ink)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(minHeight: 44)
        .background(pillBackground)
        .clipShape(Capsule())
        .overlay(pillBorder)
        .shadow(
            color: reduceTransparency ? .clear : theme.ink.opacity(0.14),
            radius: reduceTransparency ? 0 : 14,
            x: 0,
            y: reduceTransparency ? 0 : 6
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(message)
        .accessibilityAddTraits(.isStaticText)
    }

    @ViewBuilder
    private var pillBackground: some View {
        if reduceTransparency {
            Capsule()
                .fill(theme.opaqueSurface)
        } else {
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay {
                    Capsule()
                        .fill(theme.softSurface.opacity(0.45))
                }
        }
    }

    private var pillBorder: some View {
        Capsule()
            .strokeBorder(
                reduceTransparency ? theme.ink.opacity(0.45) : theme.ink.opacity(0.12),
                lineWidth: reduceTransparency ? 1.25 : 1.0
            )
    }

    private var toastTransition: AnyTransition {
        if reduceMotion {
            return .opacity
        }
        return .asymmetric(
            insertion: .move(edge: .top).combined(with: .scale(scale: 0.88)).combined(with: .opacity),
            removal: .move(edge: .top).combined(with: .scale(scale: 0.92)).combined(with: .opacity)
        )
    }
}

public extension View {
    func elasticToast(
        message: String?,
        icon: String = "checkmark.circle.fill"
    ) -> some View {
        overlay(alignment: .top) {
            ElasticToastPill(message: message, icon: icon)
                .padding(.top, 12)
                .padding(.horizontal, 16)
        }
    }
}
