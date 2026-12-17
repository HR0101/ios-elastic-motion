// @elastic-layer: Layer 2 (Practical Component)
// @platforms: iOS 17+, macOS 14+
// @keywords: rollingNumber, counter, numericText, monospacedDigit, kpi, badge

import ElasticMotionFoundation
import ElasticMotionCore
import SwiftUI

/// Elastic numeric counter using `monospacedDigit()` and `.contentTransition(.numericText)`
/// so currencies, KPIs, and badges transition smoothly without horizontal jitter.
public struct ElasticRollingNumber: View {
    private let value: Double
    private let format: FloatingPointFormatStyle<Double>
    private let font: Font
    private let color: Color?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.elasticMotionIntensity) private var intensity
    @Environment(\.elasticMotionTheme) private var theme

    @State private var previousValue: Double
    @State private var countsDown: Bool = false
    @State private var pulseScale: CGFloat = 1.0
    @State private var settleTask: Task<Void, Never>?

    public init(
        value: Double,
        format: FloatingPointFormatStyle<Double> = .number.precision(.fractionLength(0)),
        font: Font = .title2.weight(.semibold),
        color: Color? = nil
    ) {
        self.value = value
        self.format = format
        self.font = font
        self.color = color
        self._previousValue = State(initialValue: value)
    }

    public var body: some View {
        let rollAnimation = ElasticMotion.animation(
            .snappyElastic,
            intensity: intensity,
            initialVelocity: 0,
            reduceMotion: reduceMotion
        )

        Text(value, format: format)
            .font(font)
            .monospacedDigit()
            .foregroundStyle(color ?? theme.ink)
            .contentTransition(.numericText(countsDown: countsDown))
            .scaleEffect(reduceMotion ? 1.0 : pulseScale)
            .animation(rollAnimation, value: value)
            .animation(rollAnimation, value: pulseScale)
            .accessibilityValue(Text(value, format: format))
            .onChange(of: value) { oldValue, newValue in
                guard oldValue != newValue else { return }
                countsDown = newValue < previousValue
                previousValue = newValue
                triggerPulseIfNeeded()
            }
            .onDisappear {
                settleTask?.cancel()
                settleTask = nil
            }
    }

    private var pulseAmplitude: CGFloat {
        switch intensity {
        case .subtle:
            return 1.015
        case .standard:
            return 1.04
        case .expressive:
            return 1.08
        }
    }

    private func triggerPulseIfNeeded() {
        guard !reduceMotion else {
            pulseScale = 1.0
            return
        }

        pulseScale = pulseAmplitude
        settleTask?.cancel()
        settleTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(110))
            guard !Task.isCancelled else { return }
            pulseScale = 1.0
        }
    }
}
