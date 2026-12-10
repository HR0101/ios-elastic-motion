// @elastic-layer: Layer 1 (Composable Modifiers)
// @platforms: iOS 17+, macOS 14+
// @keywords: elasticPress, ElasticButtonStyle, jellyAppear, rubberDrag, squashStretch, hoverPull, elasticMotion

import ElasticMotionCore
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Press-responsive button style compatible with `ScrollView` without gesture conflict.
public struct ElasticButtonStyle: ButtonStyle {
    public var scale: CGFloat?
    public var intensity: MotionIntensity?
    public var haptics: Bool?

    @Environment(\.elasticMotionIntensity) private var envIntensity
    @Environment(\.elasticHapticsEnabled) private var envHaptics
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        scale: CGFloat? = nil,
        intensity: MotionIntensity? = nil,
        haptics: Bool? = nil
    ) {
        self.scale = scale
        self.intensity = intensity
        self.haptics = haptics
    }

    public func makeBody(configuration: Configuration) -> some View {
        let activeIntensity = intensity ?? envIntensity
        let shouldHaptic = haptics ?? envHaptics
        let resolvedScale = scale ?? activeIntensity.pressScale
        let targetScale: CGFloat = reduceMotion ? 1.0 : (configuration.isPressed ? resolvedScale : 1.0)
        let targetOpacity: Double = reduceMotion ? (configuration.isPressed ? 0.72 : 1.0) : 1.0
        let spec = configuration.isPressed ? ElasticSpringSpec.squishPress : ElasticSpringSpec.squishRelease

        configuration.label
            .scaleEffect(targetScale)
            .opacity(targetOpacity)
            .animation(
                ElasticMotion.animation(
                    spec,
                    intensity: activeIntensity,
                    reduceMotion: reduceMotion
                ),
                value: configuration.isPressed
            )
            .onChange(of: configuration.isPressed) { _, isPressed in
                guard isPressed, shouldHaptic else { return }
                ElasticHapticEngine.shared.playTransient(intensity: 0.42, sharpness: 0.55)
            }
    }
}

public extension ButtonStyle where Self == ElasticButtonStyle {
    static var elastic: ElasticButtonStyle {
        ElasticButtonStyle()
    }

    static func elastic(
        scale: CGFloat? = nil,
        intensity: MotionIntensity? = nil,
        haptics: Bool? = nil
    ) -> ElasticButtonStyle {
        ElasticButtonStyle(scale: scale, intensity: intensity, haptics: haptics)
    }
}

private struct ElasticPressModifier: ViewModifier {
    let scale: CGFloat?
    let intensity: MotionIntensity?
    let action: (() -> Void)?

    @State private var isPressed = false
    @Environment(\.elasticMotionIntensity) private var envIntensity
    @Environment(\.elasticHapticsEnabled) private var envHaptics
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let activeIntensity = intensity ?? envIntensity
        let resolvedScale = scale ?? activeIntensity.pressScale
        let spec = isPressed ? ElasticSpringSpec.squishPress : ElasticSpringSpec.squishRelease

        content
            .scaleEffect(reduceMotion ? 1.0 : (isPressed ? resolvedScale : 1.0))
            .opacity(reduceMotion && isPressed ? 0.75 : 1.0)
            .animation(
                ElasticMotion.animation(
                    spec,
                    intensity: activeIntensity,
                    reduceMotion: reduceMotion
                ),
                value: isPressed
            )
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !isPressed {
                            isPressed = true
                            if envHaptics {
                                ElasticHapticEngine.shared.playTransient(intensity: 0.38, sharpness: 0.50)
                            }
                        }
                    }
                    .onEnded { _ in
                        isPressed = false
                        action?()
                    }
            )
    }
}

private struct JellyAppearModifier: ViewModifier {
    let index: Int
    let stagger: TimeInterval
    let offsetY: CGFloat
    let scale: CGFloat
    let intensity: MotionIntensity?

    @State private var isVisible = false
    @Environment(\.elasticMotionIntensity) private var envIntensity
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let activeIntensity = intensity ?? envIntensity
        let delay = reduceMotion ? 0.0 : Double(max(0, index)) * max(0.0, stagger)

        content
            .opacity(isVisible ? 1.0 : 0.0)
            .scaleEffect(isVisible || reduceMotion ? 1.0 : scale)
            .offset(y: isVisible || reduceMotion ? 0.0 : offsetY * activeIntensity.amplitudeScale)
            .onAppear {
                guard !isVisible else { return }
                let baseAnimation = ElasticMotion.animation(
                    .jellyPop,
                    intensity: activeIntensity,
                    reduceMotion: reduceMotion
                )
                withAnimation(baseAnimation.delay(delay)) {
                    isVisible = true
                }
            }
    }
}

private struct RubberDragModifier: ViewModifier {
    let axes: Axis.Set
    let limit: CGFloat
    let intensity: MotionIntensity?
    let haptics: Bool?
    let onTensionChange: ((CGFloat) -> Void)?

    @State private var offset: CGSize = .zero
    @State private var velocityFilter = ElasticVelocityFilter()
    @Environment(\.elasticMotionIntensity) private var envIntensity
    @Environment(\.elasticHapticsEnabled) private var envHaptics
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let activeIntensity = intensity ?? envIntensity
        let shouldHaptic = haptics ?? envHaptics
        let safeLimit = max(1, limit * activeIntensity.amplitudeScale)

        content
            .offset(offset)
            .gesture(
                DragGesture(minimumDistance: 6)
                    .onChanged { value in
                        let rawX = axes.contains(.horizontal) ? value.translation.width : 0
                        let rawY = axes.contains(.vertical) ? value.translation.height : 0

                        let bandedX = ElasticMath.rubberBand(rawX, limit: safeLimit)
                        let bandedY = ElasticMath.rubberBand(rawY, limit: safeLimit)
                        offset = CGSize(width: bandedX, height: bandedY)

                        let sampleVelocity = CGSize(
                            width: axes.contains(.horizontal) ? value.velocity.width : 0,
                            height: axes.contains(.vertical) ? value.velocity.height : 0
                        )
                        velocityFilter.update(velocity: sampleVelocity)

                        let displacement = hypot(rawX, rawY)
                        let tension = ElasticMath.normalizedTension(displacement, limit: safeLimit)
                        if shouldHaptic {
                            ElasticHapticEngine.shared.updateRubberTension(tension)
                        }
                        onTensionChange?(tension)
                    }
                    .onEnded { _ in
                        let filteredVelocity = velocityFilter.current
                        let currentDisplacement = hypot(offset.width, offset.height)
                        let releaseSpeed = hypot(filteredVelocity.width, filteredVelocity.height)
                        let normalizedInitialVelocity: Double
                        if currentDisplacement > 1e-3 {
                            normalizedInitialVelocity = min(max(Double(releaseSpeed / currentDisplacement), -25.0), 25.0)
                        } else {
                            normalizedInitialVelocity = 0
                        }

                        let scaledSpec = ElasticSpringSpec.rubberSnap.scaled(for: activeIntensity)
                        if shouldHaptic {
                            let tension = ElasticMath.normalizedTension(currentDisplacement, limit: safeLimit)
                            ElasticHapticEngine.shared.playRubberReleaseDecay(
                                releaseTension: tension,
                                settleDuration: scaledSpec.estimatedSettlingDuration(initialVelocity: normalizedInitialVelocity)
                            )
                        }

                        velocityFilter.reset()
                        onTensionChange?(0)

                        withAnimation(
                            ElasticMotion.animation(
                                .rubberSnap,
                                intensity: activeIntensity,
                                initialVelocity: normalizedInitialVelocity,
                                reduceMotion: reduceMotion
                            )
                        ) {
                            offset = .zero
                        }
                    }
            )
            .onDisappear {
                ElasticHapticEngine.shared.stopRubberTension()
            }
    }
}

private struct ElasticSquashStretchModifier: ViewModifier {
    let velocity: CGSize
    let maxStretch: CGFloat
    let referenceSpeed: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let result = reduceMotion
            ? SquashStretchResult(parallelScale: 1, perpendicularScale: 1, angleRadians: 0)
            : ElasticMath.squashStretch(
                velocity: velocity,
                maxStretch: maxStretch,
                referenceSpeed: referenceSpeed
            )
        let angle = Angle(radians: result.angleRadians)

        content
            .rotationEffect(-angle)
            .scaleEffect(x: result.parallelScale, y: result.perpendicularScale, anchor: .center)
            .rotationEffect(angle)
    }
}

private struct ElasticHoverPullModifier: ViewModifier {
    let maxOffset: CGFloat

    @State private var hoverOffset: CGSize = .zero
    @State private var isHovering = false
    @State private var viewSize: CGSize = .zero
    @Environment(\.elasticMotionIntensity) private var envIntensity
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let effectiveMaxOffset = maxOffset * envIntensity.amplitudeScale

        content
            .background(
                GeometryReader { proxy in
                    Color.clear
                        .onAppear {
                            viewSize = proxy.size
                        }
                        .onChange(of: proxy.size) { _, newSize in
                            viewSize = newSize
                        }
                }
            )
            .offset(reduceMotion ? .zero : hoverOffset)
            .brightness(reduceMotion && isHovering ? 0.04 : 0.0)
            .animation(
                ElasticMotion.animation(
                    .snappyElastic,
                    intensity: envIntensity,
                    reduceMotion: reduceMotion
                ),
                value: hoverOffset
            )
            .animation(.easeOut(duration: 0.15), value: isHovering)
            .onContinuousHover(coordinateSpace: .local) { phase in
                switch phase {
                case .active(let location):
                    isHovering = true
                    guard !reduceMotion, viewSize.width > 0, viewSize.height > 0 else {
                        hoverOffset = .zero
                        return
                    }
                    let nx = min(max((location.x / viewSize.width) * 2.0 - 1.0, -1.0), 1.0)
                    let ny = min(max((location.y / viewSize.height) * 2.0 - 1.0, -1.0), 1.0)
                    hoverOffset = CGSize(width: nx * effectiveMaxOffset, height: ny * effectiveMaxOffset)
                case .ended:
                    isHovering = false
                    hoverOffset = .zero
                }
            }
    }
}

public extension View {
    /// Adds press-and-release elastic compression to any non-Button view.
    func elasticPress(
        scale: CGFloat? = nil,
        intensity: MotionIntensity? = nil,
        perform action: (() -> Void)? = nil
    ) -> some View {
        modifier(ElasticPressModifier(scale: scale, intensity: intensity, action: action))
    }

    /// Animates view entry with an index-staggered elastic spring pop.
    func jellyAppear(
        index: Int = 0,
        stagger: TimeInterval = 0.045,
        offsetY: CGFloat = 18,
        scale: CGFloat = 0.92,
        intensity: MotionIntensity? = nil
    ) -> some View {
        modifier(
            JellyAppearModifier(
                index: index,
                stagger: stagger,
                offsetY: offsetY,
                scale: scale,
                intensity: intensity
            )
        )
    }

    /// Enables asymptotic rubber-band dragging with synchronized CoreHaptics tension and velocity handoff.
    func rubberDrag(
        axes: Axis.Set = [.horizontal, .vertical],
        limit: CGFloat = 64,
        intensity: MotionIntensity? = nil,
        haptics: Bool? = nil,
        onTensionChange: ((CGFloat) -> Void)? = nil
    ) -> some View {
        modifier(
            RubberDragModifier(
                axes: axes,
                limit: limit,
                intensity: intensity,
                haptics: haptics,
                onTensionChange: onTensionChange
            )
        )
    }

    /// Applies area-preserving squash-and-stretch deformation driven by a 2D velocity vector.
    func elasticSquashStretch(
        velocity: CGSize,
        maxStretch: CGFloat = 0.22,
        referenceSpeed: CGFloat = 1400
    ) -> some View {
        modifier(
            ElasticSquashStretchModifier(
                velocity: velocity,
                maxStretch: maxStretch,
                referenceSpeed: referenceSpeed
            )
        )
    }

    /// Adds magnetic pointer/trackpad hover pull on iPadOS and macOS, degrading to subtle highlight under Reduce Motion.
    func elasticHoverPull(maxOffset: CGFloat = 6) -> some View {
        modifier(ElasticHoverPullModifier(maxOffset: maxOffset))
    }

    /// Sets both `MotionIntensity` and haptic feedback availability for a view subtree.
    func elasticMotion(
        _ intensity: MotionIntensity,
        haptics: Bool = true
    ) -> some View {
        self
            .environment(\.elasticMotionIntensity, intensity)
            .environment(\.elasticHapticsEnabled, haptics)
    }
}
