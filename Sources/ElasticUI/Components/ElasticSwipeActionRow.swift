// @elastic-layer: Layer 2 (Practical Component)
// @platforms: iOS 17.0 - 27.x, iPadOS 17.0 - 27.x, macOS 14.0 - 27.x
// @keywords: swipeAction, delete, archive, rubberBand, row, list, rtl, haptics

import ElasticMotionCore
import ElasticMotionFoundation
import SwiftUI

/// Viscous swipe-action list row with rubber-band resistance beyond threshold,
/// full RTL layout mirroring, 4-vocabulary haptic tension, and VoiceOver actions.
public struct ElasticSwipeActionRow<Content: View>: View {
    private let actionTitle: String
    private let systemImage: String
    private let tint: Color?
    private let threshold: CGFloat
    private let onAction: () -> Void
    private let content: () -> Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.elasticMotionIntensity) private var intensity
    @Environment(\.elasticHapticsEnabled) private var hapticsEnabled
    @Environment(\.elasticMotionTheme) private var theme
    @Environment(\.elasticTheme) private var elasticTheme

    @State private var dragOffset: CGFloat = 0
    @State private var hasCrossedThreshold: Bool = false
    @State private var isDragging: Bool = false
    @State private var resetTask: Task<Void, Never>?

    public init(
        actionTitle: String = "Delete",
        systemImage: String = "trash",
        tint: Color? = nil,
        threshold: CGFloat = 88,
        onAction: @escaping () -> Void,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.actionTitle = actionTitle
        self.systemImage = systemImage
        self.tint = tint
        self.threshold = max(44, threshold)
        self.onAction = onAction
        self.content = content
    }

    private var directionSign: CGFloat {
        ElasticMath.layoutDirectionSign(isRightToLeft: layoutDirection == .rightToLeft)
    }

    public var body: some View {
        let resolvedTint = tint ?? theme.destructive
        let revealDistance = abs(dragOffset)
        let progress = min(1, revealDistance / threshold)
        let settleAnimation = ElasticMotion.animation(
            .snappyElastic,
            intensity: intensity,
            initialVelocity: 0,
            reduceMotion: reduceMotion
        )

        ZStack(alignment: .trailing) {
            actionBackdrop(
                tint: resolvedTint,
                revealDistance: revealDistance,
                progress: progress
            )
            .accessibilityHidden(true)

            content()
                .offset(x: dragOffset)
                .contentShape(Rectangle())
                .gesture(swipeGesture(settleAnimation: settleAnimation))
        }
        .clipped()
        .accessibilityAction(named: Text(actionTitle)) {
            onAction()
        }
        .accessibilityHint(Text("Swipe to \(actionTitle)"))
        .onDisappear {
            resetTask?.cancel()
            resetTask = nil
            ElasticHapticEngine.shared.tension(0)
        }
    }

    @ViewBuilder
    private func actionBackdrop(
        tint: Color,
        revealDistance: CGFloat,
        progress: CGFloat
    ) -> some View {
        let iconScale: CGFloat = {
            if reduceMotion { return 1.0 }
            if hasCrossedThreshold { return 1.18 }
            return 0.85 + (0.20 * progress)
        }()

        ZStack(alignment: .trailing) {
            tint.opacity(hasCrossedThreshold ? 1.0 : 0.78 + (0.22 * progress))

            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.headline.weight(.semibold))
                    .scaleEffect(iconScale)
                if revealDistance > threshold * 0.55 {
                    Text(actionTitle)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .transition(.opacity)
                }
            }
            .foregroundStyle(theme.onAccent)
            .padding(.horizontal, elasticTheme.spacing.md)
            .opacity(revealDistance > 8 ? 1 : 0)
        }
        .animation(
            ElasticMotion.animation(
                .snappyElastic,
                intensity: intensity,
                initialVelocity: 0,
                reduceMotion: reduceMotion
            ),
            value: hasCrossedThreshold
        )
    }

    private func swipeGesture(settleAnimation: Animation) -> some Gesture {
        DragGesture(minimumDistance: 12, coordinateSpace: .local)
            .onChanged { value in
                let sign = directionSign
                let dx = value.translation.width
                let dy = value.translation.height

                if !isDragging {
                    guard abs(dx) > abs(dy), (-dx * sign) > 0 else { return }
                    isDragging = true
                }

                let rawPull = max(0, -dx * sign)
                let tension = ElasticMath.normalizedTension(rawPull, limit: threshold)

                if hapticsEnabled {
                    ElasticHapticEngine.shared.tension(tension)
                }

                let dampedPull: CGFloat
                if rawPull <= threshold {
                    dampedPull = rawPull
                } else {
                    let excess = rawPull - threshold
                    let elasticExcess = ElasticMath.rubberBand(excess, limit: threshold * 0.75)
                    dampedPull = threshold + elasticExcess
                }

                dragOffset = -dampedPull * sign

                let crossedNow = rawPull >= threshold
                if crossedNow != hasCrossedThreshold {
                    hasCrossedThreshold = crossedNow
                    if crossedNow, hapticsEnabled {
                        ElasticHapticEngine.shared.detent()
                    }
                }
            }
            .onEnded { _ in
                guard isDragging else { return }
                let sign = directionSign
                isDragging = false
                ElasticHapticEngine.shared.tension(0)

                if hasCrossedThreshold {
                    withAnimation(settleAnimation) {
                        dragOffset = -(threshold * 1.15) * sign
                    }
                    if hapticsEnabled {
                        ElasticHapticEngine.shared.playMetaballSplit()
                    }
                    onAction()

                    resetTask?.cancel()
                    resetTask = Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(220))
                        guard !Task.isCancelled else { return }
                        withAnimation(settleAnimation) {
                            dragOffset = 0
                            hasCrossedThreshold = false
                        }
                    }
                } else {
                    withAnimation(settleAnimation) {
                        dragOffset = 0
                        hasCrossedThreshold = false
                    }
                }
            }
    }
}
