// @elastic-layer: Layer 2 (Gesture Component)
// @platforms: iOS 17+, macOS 14+
// @keywords: slider, detent, magnetic, stringBend, precisionScrub, haptic

import ElasticMotionCore
import SwiftUI

/// Elastic slider with magnetic detent wells, vertical string-bending precision scrub mode,
/// endpoint squash bounce, and Reduce Motion linear fallback.
public struct ElasticDetentSlider: View {
    @Binding private var value: Double
    private let range: ClosedRange<Double>
    private let detents: [Double]
    private let onEditingChanged: ((Bool) -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.elasticMotionIntensity) private var intensity
    @Environment(\.elasticHapticsEnabled) private var hapticsEnabled
    @Environment(\.elasticMotionTheme) private var theme

    @State private var isDragging: Bool = false
    @State private var verticalBend: CGFloat = 0
    @State private var endpointSquash: CGFloat = 1.0
    @State private var activeDetent: Double?
    @State private var dragStartValue: Double = 0
    @State private var isPrecisionMode: Bool = false

    public init(
        value: Binding<Double>,
        in range: ClosedRange<Double> = 0...1,
        detents: [Double] = [0.25, 0.5, 0.75],
        onEditingChanged: ((Bool) -> Void)? = nil
    ) {
        self._value = value
        self.range = range
        self.detents = detents
        self.onEditingChanged = onEditingChanged
    }

    public var body: some View {
        let span = max(range.upperBound - range.lowerBound, 1e-6)
        let normalized = min(max((value - range.lowerBound) / span, 0), 1)

        GeometryReader { proxy in
            let width = max(proxy.size.width, 1)
            let knobX = width * CGFloat(normalized)
            let midY = proxy.size.height / 2
            let bendY = reduceMotion ? 0 : verticalBend

            ZStack {
                // Bowed elastic track
                Path { path in
                    path.move(to: CGPoint(x: 0, y: midY))
                    path.addQuadCurve(
                        to: CGPoint(x: width, y: midY),
                        control: CGPoint(x: knobX, y: midY + bendY)
                    )
                }
                .stroke(theme.softSurface, style: StrokeStyle(lineWidth: 6, lineCap: .round))

                // Active filled segment
                Path { path in
                    path.move(to: CGPoint(x: 0, y: midY))
                    path.addQuadCurve(
                        to: CGPoint(x: knobX, y: midY + bendY * 0.5),
                        control: CGPoint(x: knobX * 0.5, y: midY + bendY * 0.35)
                    )
                }
                .stroke(theme.accent, style: StrokeStyle(lineWidth: 6, lineCap: .round))

                // Detent markers
                ForEach(detents, id: \.self) { detent in
                    let detentNorm = min(max((detent - range.lowerBound) / span, 0), 1)
                    Circle()
                        .fill(activeDetent == detent ? theme.accent : theme.ink.opacity(0.28))
                        .frame(width: activeDetent == detent ? 8 : 5, height: activeDetent == detent ? 8 : 5)
                        .position(x: width * CGFloat(detentNorm), y: midY)
                }

                // Knob
                Circle()
                    .fill(theme.accent)
                    .overlay(
                        Circle()
                            .stroke(theme.onAccent.opacity(0.9), lineWidth: 2.5)
                    )
                    .frame(width: 26, height: 26)
                    .scaleEffect(
                        x: reduceMotion ? 1.0 : (isDragging ? 1.12 * endpointSquash : 1.0),
                        y: reduceMotion ? 1.0 : (isDragging ? 1.12 / max(endpointSquash, 0.7) : 1.0)
                    )
                    .position(x: knobX, y: midY + bendY * 0.5)
                    .shadow(color: theme.scrim.opacity(0.35), radius: 5, y: 2)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        if !isDragging {
                            isDragging = true
                            dragStartValue = value
                            onEditingChanged?(true)
                        }

                        let rawY = gesture.translation.height
                        let precision = abs(rawY) > 48
                        if precision != isPrecisionMode {
                            isPrecisionMode = precision
                            if hapticsEnabled {
                                ElasticHapticEngine.shared.playTransient(intensity: 0.32, sharpness: 0.65)
                            }
                        }

                        verticalBend = ElasticMath.rubberBand(rawY, limit: 28 * intensity.amplitudeScale)

                        let sensitivity: Double = precision ? 0.25 : 1.0
                        let deltaRatio = Double(gesture.translation.width / width) * sensitivity
                        let rawValue = dragStartValue + deltaRatio * span
                        let clamped = min(max(rawValue, range.lowerBound), range.upperBound)

                        let magneticRadius = span * 0.032
                        var snapped = clamped
                        var matchedDetent: Double?
                        for detent in detents {
                            if abs(clamped - detent) <= magneticRadius {
                                snapped = detent
                                matchedDetent = detent
                                break
                            }
                        }

                        if matchedDetent != activeDetent {
                            activeDetent = matchedDetent
                            if matchedDetent != nil, hapticsEnabled {
                                ElasticHapticEngine.shared.playTransient(intensity: 0.55, sharpness: 0.70)
                            }
                        }

                        if rawValue < range.lowerBound || rawValue > range.upperBound {
                            endpointSquash = 0.86
                        } else {
                            endpointSquash = 1.0
                        }

                        value = snapped
                    }
                    .onEnded { _ in
                        isDragging = false
                        isPrecisionMode = false
                        onEditingChanged?(false)

                        withAnimation(
                            ElasticMotion.animation(
                                .rubberSnap,
                                intensity: intensity,
                                reduceMotion: reduceMotion
                            )
                        ) {
                            verticalBend = 0
                            endpointSquash = 1.0
                        }
                    }
            )
        }
        .frame(height: 44)
        .accessibilityElement()
        .accessibilityValue(Text("\(Int(normalized * 100))%"))
        .accessibilityAdjustableAction { direction in
            let step = span * 0.05
            switch direction {
            case .increment:
                value = min(range.upperBound, value + step)
            case .decrement:
                value = max(range.lowerBound, value - step)
            @unknown default:
                break
            }
        }
    }
}
