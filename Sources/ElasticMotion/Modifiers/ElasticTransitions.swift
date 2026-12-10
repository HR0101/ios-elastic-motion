// @elastic-layer: Layer 1 (Transitions)
// @platforms: iOS 17+, macOS 14+
// @keywords: transition, elasticPop, elasticSlide, AnyTransition, appear, dismiss

import SwiftUI

private struct ElasticSlideTransitionModifier: ViewModifier {
    let offset: CGSize
    let scale: CGFloat
    let opacity: Double

    func body(content: Content) -> some View {
        content
            .offset(offset)
            .scaleEffect(scale)
            .opacity(opacity)
    }
}

public extension AnyTransition {
    static var elasticPop: AnyTransition {
        .asymmetric(
            insertion: .scale(scale: 0.82).combined(with: .opacity),
            removal: .scale(scale: 0.90).combined(with: .opacity)
        )
    }

    static func elasticSlide(
        edge: Edge = .bottom,
        distance: CGFloat = 24
    ) -> AnyTransition {
        let dx: CGFloat
        let dy: CGFloat

        switch edge {
        case .leading:
            dx = -distance
            dy = 0
        case .trailing:
            dx = distance
            dy = 0
        case .top:
            dx = 0
            dy = -distance
        case .bottom:
            dx = 0
            dy = distance
        }

        return .modifier(
            active: ElasticSlideTransitionModifier(
                offset: CGSize(width: dx, height: dy),
                scale: 0.94,
                opacity: 0
            ),
            identity: ElasticSlideTransitionModifier(
                offset: .zero,
                scale: 1.0,
                opacity: 1
            )
        )
    }
}
