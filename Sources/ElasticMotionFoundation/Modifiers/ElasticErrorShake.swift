// @elastic-layer: Layer 1/2 (Feedback Modifier)
// @platforms: iOS 17+, macOS 14+
// @keywords: error, shake, validation, highlight, feedback, form

import ElasticMotionCore
import SwiftUI

/// Damped horizontal shake with transient border/background highlight for validation errors.
/// Under Reduce Motion, suppresses horizontal displacement and displays a high-contrast border pulse.
public struct ElasticErrorShakeModifier<T: Equatable>: ViewModifier {
    private let trigger: T
    private let highlightColor: Color?
    private let amplitude: CGFloat
    private let cornerRadius: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.elasticMotionIntensity) private var intensity
    @Environment(\.elasticHapticsEnabled) private var hapticsEnabled

    @State private var shakeTriggerCount: Int = 0
    @State private var isHighlighting: Bool = false
    @State private var highlightResetTask: Task<Void, Never>?

    private struct ShakeValues: Sendable {
        var xOffset: CGFloat = 0
    }

    public init(
        trigger: T,
        highlightColor: Color? = nil,
        amplitude: CGFloat = 10,
        cornerRadius: CGFloat = 12
    ) {
        self.trigger = trigger
        self.highlightColor = highlightColor
        self.amplitude = amplitude
        self.cornerRadius = cornerRadius
    }

    public func body(content: Content) -> some View {
        let resolvedColor = highlightColor ?? .red
        let shouldReduceMotion = reduceMotion
        let effectiveAmplitude = shouldReduceMotion ? 0 : amplitude * intensity.amplitudeScale

        content
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(resolvedColor.opacity(isHighlighting ? 0.14 : 0))
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(
                                resolvedColor.opacity(isHighlighting ? 0.92 : 0),
                                lineWidth: isHighlighting ? 2 : 0
                            )
                    }
                    .allowsHitTesting(false)
                    .animation(
                        shouldReduceMotion
                            ? .easeOut(duration: 0.20)
                            : .easeOut(duration: isHighlighting ? 0.08 : 0.32),
                        value: isHighlighting
                    )
            }
            .modifier(
                ElasticShakeOffsetModifier(
                    triggerCount: shakeTriggerCount,
                    effectiveAmplitude: effectiveAmplitude,
                    reduceMotion: shouldReduceMotion
                )
            )
            .onChange(of: trigger) { _, _ in
                triggerFeedback()
            }
            .onDisappear {
                highlightResetTask?.cancel()
                highlightResetTask = nil
            }
    }

    private func triggerFeedback() {
        shakeTriggerCount &+= 1
        isHighlighting = true

        if hapticsEnabled {
            ElasticHapticEngine.shared.playErrorShake()
        }

        highlightResetTask?.cancel()
        highlightResetTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(480))
            guard !Task.isCancelled else { return }
            isHighlighting = false
        }
    }
}

private struct ElasticShakeOffsetModifier: ViewModifier {
    let triggerCount: Int
    let effectiveAmplitude: CGFloat
    let reduceMotion: Bool

    private struct ShakeValues: Sendable {
        var xOffset: CGFloat = 0
    }

    func body(content: Content) -> some View {
        let shouldReduceMotion = reduceMotion
        let amplitude = effectiveAmplitude

        content.keyframeAnimator(
            initialValue: ShakeValues(),
            trigger: triggerCount
        ) { view, value in
            view.offset(x: shouldReduceMotion ? 0 : value.xOffset)
        } keyframes: { _ in
            KeyframeTrack(\.xOffset) {
                LinearKeyframe(amplitude, duration: 0.05)
                LinearKeyframe(-amplitude * 0.85, duration: 0.065)
                LinearKeyframe(amplitude * 0.62, duration: 0.065)
                LinearKeyframe(-amplitude * 0.40, duration: 0.065)
                LinearKeyframe(amplitude * 0.20, duration: 0.06)
                LinearKeyframe(-amplitude * 0.08, duration: 0.055)
                LinearKeyframe(0, duration: 0.055)
            }
        }
    }
}

public extension View {
    func elasticErrorShake<T: Equatable>(
        trigger: T,
        highlightColor: Color? = nil,
        amplitude: CGFloat = 10,
        cornerRadius: CGFloat = 12
    ) -> some View {
        modifier(
            ElasticErrorShakeModifier(
                trigger: trigger,
                highlightColor: highlightColor,
                amplitude: amplitude,
                cornerRadius: cornerRadius
            )
        )
    }

    /// Short alias for `elasticErrorShake(trigger:highlightColor:amplitude:cornerRadius:)`, part of the 5-pillar Foundation API.
    func elasticShake<T: Equatable>(
        trigger: T,
        highlightColor: Color? = nil,
        amplitude: CGFloat = 10,
        cornerRadius: CGFloat = 12
    ) -> some View {
        elasticErrorShake(
            trigger: trigger,
            highlightColor: highlightColor,
            amplitude: amplitude,
            cornerRadius: cornerRadius
        )
    }
}
