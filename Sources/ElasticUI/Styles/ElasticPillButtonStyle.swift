import ElasticMotionCore
import ElasticMotionFoundation
import SwiftUI

public struct ElasticPillButtonStyle: ButtonStyle {
    public let pressScaleX: CGFloat
    public let pressScaleY: CGFloat

    public init(
        pressScaleX: CGFloat = 1.07,
        pressScaleY: CGFloat = 0.90
    ) {
        self.pressScaleX = pressScaleX
        self.pressScaleY = pressScaleY
    }

    public func makeBody(configuration: Configuration) -> some View {
        PillBody(
            configuration: configuration,
            pressScaleX: pressScaleX,
            pressScaleY: pressScaleY
        )
    }

    private struct PillBody: View {
        let configuration: Configuration
        let pressScaleX: CGFloat
        let pressScaleY: CGFloat

        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            let isPressed = configuration.isPressed
            let activeAnimation: Animation = reduceMotion
                ? ElasticMotion.microFade
                : (isPressed ? ElasticMotion.squishPress : ElasticMotion.squishRelease)

            configuration.label
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
                .scaleEffect(
                    x: (!reduceMotion && isPressed) ? pressScaleX : 1.0,
                    y: (!reduceMotion && isPressed) ? pressScaleY : 1.0
                )
                .brightness((reduceMotion && isPressed) ? -0.06 : 0.0)
                .animation(activeAnimation, value: isPressed)
        }
    }
}

public extension ButtonStyle where Self == ElasticPillButtonStyle {
    static var elasticPill: Self { .init() }
}
