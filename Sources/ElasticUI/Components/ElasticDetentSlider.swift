// @elastic-layer: Layer 2 (Gesture Component)
// @platforms: iOS 17.0 - 27.x, iPadOS 17.0 - 27.x, macOS 14.0 - 27.x
// @keywords: slider, detent, magnetic, stringBend, precisionScrub, haptic, rtl, keyboard

import ElasticMotionCore
import ElasticMotionFoundation
import SwiftUI

/// Elastic slider with magnetic detent wells, vertical string-bending precision scrub mode,
/// endpoint squash bounce, RTL mirroring, keyboard navigation, and Reduce Motion fallback.
public struct ElasticDetentSlider: View {
    @Binding private var value: Double
    private let range: ClosedRange<Double>
    private let detents: [Double]
    private let label: String
    private let onEditingChanged: ((Bool) -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.elasticMotionIntensity) private var intensity
    @Environment(\.elasticHapticsEnabled) private var hapticsEnabled
    @Environment(\.elasticMotionTheme) private var theme
    @Environment(\.elasticTheme) private var elasticTheme

    @State private var isDragging: Bool = false
    @State private var verticalBend: CGFloat = 0
    @State private var endpointSquash: CGFloat = 1.0
    @State private var activeDetent: Double?
    @State private var dragStartValue: Double = 0
    @State private var dragAnchorX: CGFloat = 0
    @State private var isPrecisionMode: Bool = false

    private let trackHeight: CGFloat = 6
    private let knobSize: CGFloat = 26
    private let hitAreaHeight: CGFloat = 44
    private let precisionThreshold: CGFloat = 48

    public init(
        value: Binding<Double>,
        in range: ClosedRange<Double> = 0...1,
        detents: [Double] = [0.25, 0.5, 0.75],
        label: String = "Slider",
        onEditingChanged: ((Bool) -> Void)? = nil
    ) {
        self._value = value
        self.range = range
        self.detents = detents
        self.label = label
        self.onEditingChanged = onEditingChanged
    }

    private var isRTL: Bool {
        layoutDirection == .rightToLeft
    }

    private var directionSign: Double {
        Double(ElasticMath.layoutDirectionSign(isRightToLeft: isRTL))
    }

    private var span: Double {
        max(range.upperBound - range.lowerBound, 1e-6)
    }

    private var normalized: Double {
        min(max((value - range.lowerBound) / span, 0), 1)
    }

    public var body: some View {
        GeometryReader { proxy in
            let width = max(proxy.size.width, 1)
            let midY = proxy.size.height * 0.5
            let knobX = xPosition(forNormalized: normalized, width: width)
            let activeStartX: CGFloat = isRTL ? width : 0
            let bendY = reduceMotion ? 0 : verticalBend
            let cardShadow = elasticTheme.elevation.card

            ZStack {
                // Bowed elastic track
                Path { path in
                    path.move(to: CGPoint(x: 0, y: midY))
                    path.addQuadCurve(
                        to: CGPoint(x: width, y: midY),
                        control: CGPoint(x: knobX, y: midY + bendY)
                    )
                }
                .stroke(theme.softSurface, style: StrokeStyle(lineWidth: trackHeight, lineCap: .round))

                // Active filled segment (originates from left in LTR, right in RTL)
                Path { path in
                    path.move(to: CGPoint(x: activeStartX, y: midY))
                    path.addQuadCurve(
                        to: CGPoint(x: knobX, y: midY + bendY * 0.5),
                        control: CGPoint(
                            x: (activeStartX + knobX) * 0.5,
                            y: midY + bendY * 0.35
                        )
                    )
                }
                .stroke(theme.accent, style: StrokeStyle(lineWidth: trackHeight, lineCap: .round))

                // Detent markers
                ForEach(validDetents, id: \.self) { detent in
                    let detentNorm = min(max((detent - range.lowerBound) / span, 0), 1)
                    let markerX = xPosition(forNormalized: detentNorm, width: width)
                    Circle()
                        .fill(activeDetent == detent ? theme.accent : theme.ink.opacity(0.28))
                        .frame(width: activeDetent == detent ? 8 : 5, height: activeDetent == detent ? 8 : 5)
                        .position(x: markerX, y: midY)
                }

                // Knob
                Circle()
                    .fill(theme.accent)
                    .overlay(
                        Circle()
                            .stroke(theme.onAccent.opacity(0.9), lineWidth: 2.5)
                    )
                    .frame(width: knobSize, height: knobSize)
                    .scaleEffect(
                        x: reduceMotion ? 1.0 : (isDragging ? 1.12 * endpointSquash : 1.0),
                        y: reduceMotion ? 1.0 : (isDragging ? 1.12 / max(endpointSquash, 0.7) : 1.0)
                    )
                    .position(x: knobX, y: midY + bendY * 0.5)
                    .shadow(
                        color: cardShadow.color,
                        radius: cardShadow.radius,
                        x: cardShadow.x,
                        y: cardShadow.y
                    )
            }
            .contentShape(Rectangle())
            .gesture(dragGesture(width: width))
        }
        .frame(height: hitAreaHeight)
        .focusable()
        .onKeyPress(keys: [.leftArrow, .rightArrow, .home, .end]) { press in
            handleKeyPress(press)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(Text("\(Int(normalized * 100))%"))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                stepValue(by: span * 0.05)
            case .decrement:
                stepValue(by: -(span * 0.05))
            @unknown default:
                break
            }
        }
    }

    // MARK: - Geometry & Math Helpers

    private var validDetents: [Double] {
        detents.filter { range.contains($0) }.sorted()
    }

    private func xPosition(forNormalized norm: Double, width: CGFloat) -> CGFloat {
        isRTL ? width * CGFloat(1.0 - norm) : width * CGFloat(norm)
    }

    private func clamped(_ raw: Double) -> Double {
        min(max(raw, range.lowerBound), range.upperBound)
    }

    // MARK: - Drag Interaction

    private func dragGesture(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { gesture in
                if !isDragging {
                    isDragging = true
                    dragStartValue = value
                    dragAnchorX = 0
                    onEditingChanged?(true)
                }

                let rawY = gesture.translation.height
                let precision = abs(rawY) > precisionThreshold
                if precision != isPrecisionMode {
                    isPrecisionMode = precision
                    dragStartValue = value
                    dragAnchorX = gesture.translation.width
                    if hapticsEnabled {
                        ElasticHapticEngine.shared.impact(intensity: 0.32, sharpness: 0.65)
                    }
                }

                verticalBend = ElasticMath.rubberBand(rawY, limit: 28 * intensity.amplitudeScale)

                let sensitivity: Double = precision ? 0.25 : 1.0
                let effectiveDeltaX = gesture.translation.width - dragAnchorX
                let deltaRatio = (Double(effectiveDeltaX) * directionSign / Double(width)) * sensitivity
                let rawValue = dragStartValue + deltaRatio * span
                let clampedValue = clamped(rawValue)

                let magneticRadius = span * (precision ? 0.014 : 0.032)
                let matchedDetent = ElasticMath.snappedDetent(
                    for: clampedValue,
                    detents: validDetents,
                    radius: magneticRadius
                )
                let snapped = matchedDetent ?? clampedValue

                if matchedDetent != activeDetent {
                    activeDetent = matchedDetent
                    if matchedDetent != nil, hapticsEnabled {
                        ElasticHapticEngine.shared.detent()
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
                dragAnchorX = 0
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
    }

    // MARK: - Keyboard & Accessibility Stepping

    private func handleKeyPress(_ press: KeyPress) -> KeyPress.Result {
        switch press.key {
        case .rightArrow:
            stepValue(by: span * 0.05 * directionSign)
            return .handled
        case .leftArrow:
            stepValue(by: -(span * 0.05 * directionSign))
            return .handled
        case .home:
            jumpToEndpoint(range.lowerBound)
            return .handled
        case .end:
            jumpToEndpoint(range.upperBound)
            return .handled
        default:
            return .ignored
        }
    }

    private func stepValue(by delta: Double) {
        let candidate = clamped(value + delta)
        let matchedDetent = ElasticMath.snappedDetent(
            for: candidate,
            detents: validDetents,
            radius: span * 0.025
        )
        let nextValue = matchedDetent ?? candidate
        let hitEndpoint = nextValue == range.lowerBound || nextValue == range.upperBound
        let didChange = nextValue != value

        if didChange {
            withAnimation(
                ElasticMotion.animation(
                    .snappyElastic,
                    intensity: intensity,
                    reduceMotion: reduceMotion
                )
            ) {
                value = nextValue
            }
        }

        activeDetent = matchedDetent
        if hapticsEnabled && (matchedDetent != nil || (hitEndpoint && didChange)) {
            ElasticHapticEngine.shared.detent()
        }
    }

    private func jumpToEndpoint(_ endpoint: Double) {
        let didChange = value != endpoint
        withAnimation(
            ElasticMotion.animation(
                .snappyElastic,
                intensity: intensity,
                reduceMotion: reduceMotion
            )
        ) {
            value = endpoint
        }
        activeDetent = validDetents.contains(endpoint) ? endpoint : nil
        if hapticsEnabled && didChange {
            ElasticHapticEngine.shared.detent()
        }
    }
}
