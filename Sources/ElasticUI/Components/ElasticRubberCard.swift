// @elastic-layer: Layer 2 (Interactive Card Component)
// @platforms: iOS 17+, macOS 14+
// @keywords: rubberCard, drag, squashStretch, haptics, velocity, scrollConflict

import ElasticMotionFoundation
import ElasticMotionCore
import SwiftUI

/// Interactive card with staggered elastic entry, asymptotic rubber-band drag,
/// velocity-based squash-and-stretch, synchronized CoreHaptics tension, and velocity handoff.
public struct ElasticRubberCard<Content: View>: View {
    public let appearIndex: Int
    public let useHighPriorityDrag: Bool
    private let content: Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.elasticMotionIntensity) private var intensity
    @Environment(\.elasticHapticsEnabled) private var hapticsEnabled

    @State private var hasAppeared: Bool = false
    @State private var dragOffset: CGSize = .zero
    @State private var activeVelocity: CGSize = .zero
    @State private var velocityFilter = ElasticVelocityFilter()
    @State private var isDragging: Bool = false

    private let horizontalLimit: CGFloat = 36
    private let verticalLimit: CGFloat = 28

    public init(
        appearIndex: Int = 0,
        useHighPriorityDrag: Bool = false,
        @ViewBuilder content: () -> Content
    ) {
        self.appearIndex = appearIndex
        self.useHighPriorityDrag = useHighPriorityDrag
        self.content = content()
    }

    public var body: some View {
        transformedContent
            .task {
                await runAppearAnimation()
            }
            .onChange(of: reduceMotion) { _, isReduced in
                if isReduced && dragOffset != .zero {
                    resetDrag(initialVelocity: 0)
                }
            }
            .onDisappear {
                ElasticHapticEngine.shared.stopRubberTension()
            }
    }

    @ViewBuilder
    private var transformedContent: some View {
        let base = content
            .opacity(hasAppeared ? 1.0 : 0.0)
            .scaleEffect(
                x: activeScaleX,
                y: activeScaleY
            )
            .elasticSquashStretch(
                velocity: isDragging ? activeVelocity : .zero,
                maxStretch: 0.08 * intensity.amplitudeScale
            )
            .rotationEffect(.degrees(activeRotationDegrees))
            .offset(
                x: reduceMotion ? 0 : dragOffset.width,
                y: reduceMotion ? 0 : (dragOffset.height + (hasAppeared ? 0 : 18 * intensity.amplitudeScale))
            )

        if reduceMotion {
            base
        } else if useHighPriorityDrag {
            base.highPriorityGesture(rubberDragGesture)
        } else {
            base.simultaneousGesture(rubberDragGesture)
        }
    }

    private var activeScaleX: CGFloat {
        guard !reduceMotion else { return 1.0 }
        let appearScale: CGFloat = hasAppeared ? 1.0 : 1.05
        let dragStretch = min(abs(dragOffset.width) / 420.0, 0.045 * intensity.amplitudeScale)
        let dragSquash = min(abs(dragOffset.height) / 520.0, 0.03 * intensity.amplitudeScale)
        return appearScale + dragStretch - dragSquash
    }

    private var activeScaleY: CGFloat {
        guard !reduceMotion else { return 1.0 }
        let appearScale: CGFloat = hasAppeared ? 1.0 : 0.92
        let dragStretch = min(abs(dragOffset.height) / 420.0, 0.045 * intensity.amplitudeScale)
        let dragSquash = min(abs(dragOffset.width) / 520.0, 0.03 * intensity.amplitudeScale)
        return appearScale + dragStretch - dragSquash
    }

    private var activeRotationDegrees: Double {
        guard !reduceMotion else { return 0.0 }
        let raw = Double(dragOffset.width / 14.0) * Double(intensity.amplitudeScale)
        return min(max(raw, -3.5), 3.5)
    }

    private var rubberDragGesture: some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                guard !reduceMotion else { return }

                // Direction lock when inside a ScrollView (non-high-priority mode)
                if !isDragging && !useHighPriorityDrag {
                    guard abs(value.translation.width) >= abs(value.translation.height) * 1.15 else {
                        return
                    }
                }
                isDragging = true

                let hLimit = horizontalLimit * intensity.amplitudeScale
                let vLimit = verticalLimit * intensity.amplitudeScale
                let dampedX = ElasticMath.rubberBand(value.translation.width, limit: max(8, hLimit))
                let dampedY = ElasticMath.rubberBand(value.translation.height, limit: max(8, vLimit))
                dragOffset = CGSize(width: dampedX, height: dampedY)
                activeVelocity = velocityFilter.update(velocity: value.velocity)

                if hapticsEnabled {
                    let displacement = hypot(value.translation.width, value.translation.height)
                    let tension = ElasticMath.normalizedTension(displacement, limit: max(12, hLimit * 2.2))
                    ElasticHapticEngine.shared.updateRubberTension(tension)
                }
            }
            .onEnded { _ in
                guard isDragging else { return }
                let filteredVelocity = velocityFilter.current
                let displacement = hypot(dragOffset.width, dragOffset.height)
                let speed = hypot(filteredVelocity.width, filteredVelocity.height)
                let normalizedVelocity = displacement > 1 ? min(Double(speed / displacement), 20.0) : 0

                if hapticsEnabled {
                    let tension = ElasticMath.normalizedTension(displacement, limit: max(12, horizontalLimit))
                    let scaled = ElasticSpringSpec.rubberSnap.scaled(for: intensity)
                    ElasticHapticEngine.shared.playRubberReleaseDecay(
                        releaseTension: tension,
                        settleDuration: scaled.estimatedSettlingDuration(initialVelocity: normalizedVelocity)
                    )
                }

                resetDrag(initialVelocity: normalizedVelocity)
            }
    }

    private func resetDrag(initialVelocity: Double) {
        isDragging = false
        activeVelocity = .zero
        velocityFilter.reset()
        withAnimation(
            ElasticMotion.animation(
                .rubberSnap,
                intensity: intensity,
                initialVelocity: initialVelocity,
                reduceMotion: reduceMotion
            )
        ) {
            dragOffset = .zero
        }
    }

    @MainActor
    private func runAppearAnimation() async {
        guard !hasAppeared else { return }

        if reduceMotion {
            withAnimation(ElasticMotion.microFade) {
                hasAppeared = true
            }
            return
        }

        let delaySeconds = Double(max(appearIndex, 0)) * 0.055
        if delaySeconds > 0 {
            try? await Task.sleep(for: .seconds(delaySeconds))
        }
        guard !Task.isCancelled else { return }

        withAnimation(
            ElasticMotion.animation(
                .jellyPop,
                intensity: intensity,
                reduceMotion: reduceMotion
            )
        ) {
            hasAppeared = true
        }
    }
}
