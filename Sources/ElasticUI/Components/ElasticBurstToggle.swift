// @elastic-layer: Layer 2 (Input Component)
// @platforms: iOS 17.0 - 27.x, macOS 14.0 - 27.x
// @keywords: toggle, switch, sparkle, burst, favorite

import ElasticMotionCore
import ElasticMotionFoundation
import SwiftUI

public struct ElasticBurstToggle: View {
    @Binding public var isOn: Bool
    @Binding public var count: Int
    public let symbolName: String
    public let activeColor: Color?
    public let accessibilityLabelText: String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.elasticMotionTheme) private var theme

    @State private var burstTrigger: Int = 0
    @State private var burstProgress: CGFloat = 0
    @State private var burstOpacity: Double = 0
    @State private var symbolScale: CGFloat = 1.0

    private let particleCount: Int = 6

    public init(
        isOn: Binding<Bool>,
        count: Binding<Int>,
        symbolName: String = "heart.fill",
        activeColor: Color? = nil,
        accessibilityLabelText: String = "Favorite"
    ) {
        self._isOn = isOn
        self._count = count
        self.symbolName = symbolName
        self.activeColor = activeColor
        self.accessibilityLabelText = accessibilityLabelText
    }

    private var resolvedActiveColor: Color {
        activeColor ?? theme.pillAccent
    }

    public var body: some View {
        Button {
            toggleAction()
        } label: {
            HStack(spacing: 8) {
                ZStack {
                    if !reduceMotion {
                        sparkleRing
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }

                    Image(systemName: symbolName)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(isOn ? resolvedActiveColor : theme.ink.opacity(0.65))
                        .scaleEffect(reduceMotion ? 1.0 : symbolScale)
                }

                Text("\(count)")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(isOn ? resolvedActiveColor : theme.ink)
                    .contentTransition(reduceMotion ? .identity : .numericText(countsDown: !isOn))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(minWidth: 44, minHeight: 44)
            .background(capsuleBackground)
            .overlay(capsuleBorder)
            .clipShape(Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabelText)
        .accessibilityValue("\(count)")
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : [.isButton])
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.7), trigger: isOn)
        .task(id: burstTrigger) {
            await runBurstSequence()
        }
    }

    private var sparkleRing: some View {
        ZStack {
            ForEach(0..<particleCount, id: \.self) { idx in
                let angle = (Double(idx) / Double(particleCount)) * (2.0 * .pi) - (.pi / 6.0)
                let radius = 22.0 * burstProgress
                let particleColor = idx.isMultiple(of: 2) ? resolvedActiveColor : theme.sparkleSecondary

                Circle()
                    .fill(particleColor)
                    .frame(width: 5, height: 5)
                    .scaleEffect(max(0.2, 1.0 - (burstProgress * 0.65)))
                    .offset(
                        x: cos(angle) * radius,
                        y: sin(angle) * radius
                    )
                    .opacity(burstOpacity)
            }
        }
    }

    private var capsuleBackground: some View {
        Capsule()
            .fill(
                reduceTransparency
                    ? theme.opaqueSurface
                    : (isOn ? resolvedActiveColor.opacity(0.14) : theme.softSurface)
            )
    }

    private var capsuleBorder: some View {
        Capsule()
            .strokeBorder(
                reduceTransparency
                    ? (isOn ? resolvedActiveColor : theme.ink.opacity(0.35))
                    : (isOn ? resolvedActiveColor.opacity(0.35) : theme.ink.opacity(0.10)),
                lineWidth: 1
            )
    }

    private func toggleAction() {
        let nextState = !isOn
        let stateAnimation = ElasticMotion.microFade

        withAnimation(stateAnimation) {
            isOn = nextState
            if nextState {
                count += 1
            } else {
                count = max(0, count - 1)
            }
        }

        if nextState && !reduceMotion {
            burstTrigger += 1
        } else {
            symbolScale = 1.0
            burstProgress = 0
            burstOpacity = 0
        }
    }

    @MainActor
    private func runBurstSequence() async {
        guard burstTrigger > 0, !reduceMotion else { return }

        burstProgress = 0
        burstOpacity = 1.0
        symbolScale = 0.82

        withAnimation(ElasticMotion.sparkleBurst) {
            burstProgress = 1.0
        }
        withAnimation(ElasticMotion.jellyPop) {
            symbolScale = 1.24
        }

        try? await Task.sleep(for: .milliseconds(140))
        guard !Task.isCancelled else { return }

        withAnimation(ElasticMotion.jellyPop) {
            symbolScale = 1.0
        }
        withAnimation(ElasticMotion.microFade) {
            burstOpacity = 0.0
        }
    }
}
