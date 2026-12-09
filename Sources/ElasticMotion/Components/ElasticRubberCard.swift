import ElasticMotionCore
import SwiftUI

public struct ElasticRubberCard<Content: View>: View {
    public let appearIndex: Int
    public let useHighPriorityDrag: Bool
    private let content: Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var hasAppeared: Bool = false
    @State private var dragOffset: CGSize = .zero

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
                    withAnimation(ElasticMotion.microFade) {
                        dragOffset = .zero
                    }
                }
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
            .rotationEffect(.degrees(activeRotationDegrees))
            .offset(
                x: reduceMotion ? 0 : dragOffset.width,
                y: reduceMotion ? 0 : (dragOffset.height + (hasAppeared ? 0 : 18))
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
        let dragStretch = min(abs(dragOffset.width) / 420.0, 0.045)
        let dragSquash = min(abs(dragOffset.height) / 520.0, 0.03)
        return appearScale + dragStretch - dragSquash
    }

    private var activeScaleY: CGFloat {
        guard !reduceMotion else { return 1.0 }
        let appearScale: CGFloat = hasAppeared ? 1.0 : 0.92
        let dragStretch = min(abs(dragOffset.height) / 420.0, 0.045)
        let dragSquash = min(abs(dragOffset.width) / 520.0, 0.03)
        return appearScale + dragStretch - dragSquash
    }

    private var activeRotationDegrees: Double {
        guard !reduceMotion else { return 0.0 }
        let raw = Double(dragOffset.width / 14.0)
        return min(max(raw, -3.0), 3.0)
    }

    private var rubberDragGesture: some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { value in
                guard !reduceMotion else { return }
                let dampedX = ElasticMath.rubberBand(value.translation.width, limit: horizontalLimit)
                let dampedY = ElasticMath.rubberBand(value.translation.height, limit: verticalLimit)
                dragOffset = CGSize(width: dampedX, height: dampedY)
            }
            .onEnded { _ in
                withAnimation(ElasticMotion.animation(.rubberSnap, reduceMotion: reduceMotion)) {
                    dragOffset = .zero
                }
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

        withAnimation(ElasticMotion.jellyPop) {
            hasAppeared = true
        }
    }
}
