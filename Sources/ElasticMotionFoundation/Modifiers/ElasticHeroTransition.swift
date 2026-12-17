// @elastic-layer: Layer 1 (Transition Modifier & Overlay)
// @platforms: iOS 17+, macOS 14+
// @keywords: heroTransition, 2DVelocity, cardExpand, swipeDismiss, interactive

import ElasticMotionCore
import SwiftUI

/// Interactive 2D velocity-inheriting hero transition container.
/// Swiping the expanded destination in any direction scales and dims dynamically,
/// then snaps back or dismisses into the source card with velocity handoff.
public struct ElasticHeroOverlay<Destination: View>: View {
    @Binding private var isPresented: Bool
    private let cornerRadius: CGFloat
    private let dismissThreshold: CGFloat
    private let scrimColor: Color
    private let destination: () -> Destination

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.elasticMotionIntensity) private var intensity
    @Environment(\.elasticHapticsEnabled) private var hapticsEnabled

    @State private var dragOffset: CGSize = .zero
    @State private var velocityFilter = ElasticVelocityFilter()

    public init(
        isPresented: Binding<Bool>,
        cornerRadius: CGFloat = 24,
        dismissThreshold: CGFloat = 120,
        scrimColor: Color = .black.opacity(0.32),
        @ViewBuilder destination: @escaping () -> Destination
    ) {
        self._isPresented = isPresented
        self.cornerRadius = cornerRadius
        self.dismissThreshold = max(60, dismissThreshold)
        self.scrimColor = scrimColor
        self.destination = destination
    }

    public var body: some View {
        if isPresented {
            let dragDistance = hypot(dragOffset.width, dragOffset.height)
            let progress = min(max(dragDistance / max(dismissThreshold * 1.6, 1), 0), 1)
            let scale: CGFloat = reduceMotion ? 1.0 : max(0.84, 1.0 - progress * 0.16)
            let scrimOpacity = max(0.0, 1.0 - Double(progress) * 0.85)

            ZStack {
                scrimColor
                    .opacity(scrimOpacity)
                    .ignoresSafeArea()
                    .onTapGesture {
                        dismiss(initialVelocity: 0)
                    }

                destination()
                    .clipShape(RoundedRectangle(cornerRadius: cornerRadius * max(0.25, progress), style: .continuous))
                    .scaleEffect(scale)
                    .offset(reduceMotion ? .zero : dragOffset)
                    .shadow(color: scrimColor.opacity(0.35), radius: 18, y: 10)
                    .gesture(
                        DragGesture(minimumDistance: 8)
                            .onChanged { value in
                                dragOffset = value.translation
                                velocityFilter.update(velocity: value.velocity)
                            }
                            .onEnded { value in
                                let filtered = velocityFilter.current
                                let predicted = CGSize(
                                    width: value.translation.width + filtered.width * 0.14,
                                    height: value.translation.height + filtered.height * 0.14
                                )
                                let predictedDistance = hypot(predicted.width, predicted.height)
                                let speed = hypot(filtered.width, filtered.height)
                                let normalizedVelocity = min(max(Double(speed / max(dismissThreshold, 1)), 0), 20)
                                velocityFilter.reset()

                                if predictedDistance >= dismissThreshold {
                                    dismiss(initialVelocity: normalizedVelocity)
                                } else {
                                    withAnimation(
                                        ElasticMotion.animation(
                                            .elasticArchOpen,
                                            intensity: intensity,
                                            initialVelocity: normalizedVelocity,
                                            reduceMotion: reduceMotion
                                        )
                                    ) {
                                        dragOffset = .zero
                                    }
                                }
                            }
                    )
            }
            .transition(reduceMotion ? .opacity : .elasticPop)
        }
    }

    private func dismiss(initialVelocity: Double) {
        if hapticsEnabled {
            ElasticHapticEngine.shared.playBounceLanding(impactVelocity: CGFloat(initialVelocity * 80), bounceCount: 1)
        }
        withAnimation(
            ElasticMotion.animation(
                .liquidClose,
                intensity: intensity,
                initialVelocity: initialVelocity,
                reduceMotion: reduceMotion
            )
        ) {
            dragOffset = .zero
            isPresented = false
        }
    }
}
