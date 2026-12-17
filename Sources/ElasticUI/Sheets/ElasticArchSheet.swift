// @elastic-layer: Layer 2 (Sheet Component)
// @platforms: iOS 17.0 - 27.x, iPadOS 17.0 - 27.x, macOS 14.0 - 27.x
// @keywords: archSheet, bottomSheet, overdrag, shadowSeparation, velocityDismiss, haptics, maxSheetWidth, resizableWindow

import ElasticMotionFoundation
import ElasticMotionCore
import SwiftUI

/// Sheet shape whose top edge bows into a convex arch or concave sag
/// using a single quadratic Bezier curve whose midpoint vertical displacement
/// is strictly `bowOffset * 0.5`.
public struct ElasticArchSheetShape: Shape, Sendable {
    public var cornerRadius: CGFloat
    public var bowOffset: CGFloat

    public init(cornerRadius: CGFloat = 28, bowOffset: CGFloat = 0) {
        self.cornerRadius = cornerRadius
        self.bowOffset = bowOffset
    }

    public var animatableData: CGFloat {
        get { bowOffset }
        set { bowOffset = newValue }
    }

    public func path(in rect: CGRect) -> Path {
        guard rect.width > 0, rect.height > 0 else { return Path() }

        let r = min(cornerRadius, rect.width * 0.5, rect.height * 0.5)
        let clampedBow = min(max(bowOffset, -48), 48)
        var path = Path()

        path.move(to: CGPoint(x: rect.minX, y: rect.minY + r))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + r, y: rect.minY),
            control: CGPoint(x: rect.minX, y: rect.minY)
        )
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - r, y: rect.minY),
            control: CGPoint(x: rect.midX, y: rect.minY + clampedBow)
        )
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + r),
            control: CGPoint(x: rect.maxX, y: rect.minY)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()

        return path
    }
}

/// Overlay container that presents content in a bottom sheet with an elastic
/// convex-to-concave top arch, separated static shadow layer for 120Hz performance,
/// upward overdrag arch stretching, and velocity-predicted dismissal.
public struct ElasticSheetOverlay<Content: View>: View {
    @Binding public var isPresented: Bool
    private let maxSheetWidth: CGFloat?
    private let content: () -> Content

    @Environment(\.elasticMotionTheme) private var theme
    @Environment(\.elasticMotionIntensity) private var intensity
    @Environment(\.elasticHapticsEnabled) private var hapticsEnabled
    @Environment(\.elasticWindowActive) private var isWindowActive
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @State private var isMounted: Bool = false
    @State private var presentationProgress: CGFloat = 0
    @State private var bowOffset: CGFloat = 0
    @State private var dragTranslation: CGFloat = 0
    @State private var velocityFilter = ElasticVelocityFilter()
    @State private var animationTask: Task<Void, Never>?

    private let cornerRadius: CGFloat = 28
    private let maxArchHeadroom: CGFloat = 32

    public init(
        isPresented: Binding<Bool>,
        maxSheetWidth: CGFloat? = 620,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self._isPresented = isPresented
        self.maxSheetWidth = maxSheetWidth
        self.content = content
    }

    public var body: some View {
        ZStack(alignment: .bottom) {
            if isMounted {
                GeometryReader { proxy in
                    let containerHeight = max(proxy.size.height, 1)
                    let closedOffset = containerHeight + maxArchHeadroom
                    let verticalOffset = reduceMotion
                        ? max(0, dragTranslation)
                        : closedOffset * (1 - presentationProgress) + dampedDragOffset(dragTranslation)
                    let effectiveBow = reduceMotion ? 0 : (bowOffset + dragBowOffset(dragTranslation))
                    let feedbackPolicy = MotionFeedbackPolicy.resolved(
                        reduceMotion: reduceMotion,
                        reduceTransparency: reduceTransparency,
                        isWindowActive: isWindowActive
                    )

                    ZStack(alignment: .bottom) {
                        theme.scrim
                            .opacity(Double(presentationProgress))
                            .ignoresSafeArea()
                            .onTapGesture {
                                isPresented = false
                            }
                            .accessibilityAddTraits(.isButton)
                            .accessibilityLabel("Dismiss sheet")

                        VStack(spacing: 0) {
                            Spacer(minLength: maxArchHeadroom)

                            ZStack(alignment: .top) {
                                // Separated static rounded shadow avoids per-frame full-screen mask rasterization.
                                if !reduceTransparency {
                                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                        .fill(theme.sheetTop.opacity(0.01))
                                        .shadow(color: theme.scrim.opacity(0.32), radius: 18, y: -4)
                                        .allowsHitTesting(false)
                                        .accessibilityHidden(true)
                                }

                                sheetSurface(bow: effectiveBow)

                                VStack(spacing: 0) {
                                    Capsule()
                                        .fill(theme.ink.opacity(0.24))
                                        .frame(width: 40, height: 5)
                                        .padding(.top, 10)
                                        .padding(.bottom, 6)
                                        .offset(y: effectiveBow * 0.5)
                                        .accessibilityHidden(true)

                                    content()
                                }
                                .padding(.bottom, proxy.safeAreaInsets.bottom)
                            }
                            .frame(maxWidth: maxSheetWidth ?? .infinity)
                            .opacity(feedbackPolicy.inactiveDimOpacity)
                            .offset(y: verticalOffset)
                            .gesture(sheetDragGesture(containerHeight: containerHeight))
                            .accessibilityAddTraits(.isModal)
                            .accessibilityAction(.escape) {
                                isPresented = false
                            }
                            .background {
                                if isPresented {
                                    Button("Dismiss") {
                                        isPresented = false
                                    }
                                    .keyboardShortcut(.cancelAction)
                                    .opacity(0.001)
                                    .frame(width: 0, height: 0)
                                    .accessibilityHidden(true)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .bottom)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                }
                .ignoresSafeArea(edges: .bottom)
            }
        }
        .onAppear {
            if isPresented {
                present()
            }
        }
        .onChange(of: isPresented) { _, presented in
            if presented {
                present()
            } else {
                dismiss()
            }
        }
        .onDisappear {
            animationTask?.cancel()
            animationTask = nil
        }
    }

    @ViewBuilder
    private func sheetSurface(bow: CGFloat) -> some View {
        let shape = ElasticArchSheetShape(cornerRadius: cornerRadius, bowOffset: bow)
        if reduceTransparency {
            shape
                .fill(theme.opaqueSurface)
                .overlay(
                    shape
                        .stroke(theme.ink.opacity(0.22), lineWidth: 1)
                )
        } else {
            shape
                .fill(
                    LinearGradient(
                        colors: [theme.sheetTop, theme.sheetBottom],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    shape
                        .stroke(theme.ink.opacity(0.08), lineWidth: 1)
                )
        }
    }

    private func sheetDragGesture(containerHeight: CGFloat) -> some Gesture {
        let dismissThreshold = min(125, max(56, containerHeight * 0.24))
        return DragGesture(minimumDistance: 8)
            .onChanged { value in
                dragTranslation = value.translation.height
                velocityFilter.update(velocity: value.velocity)
            }
            .onEnded { value in
                let filteredVelocity = velocityFilter.current.height
                let predictedHeight = value.translation.height + filteredVelocity * 0.14
                let shouldDismiss = predictedHeight > dismissThreshold || value.predictedEndTranslation.height > dismissThreshold * 2.0
                velocityFilter.reset()

                if shouldDismiss {
                    isPresented = false
                } else {
                    if hapticsEnabled {
                        ElasticHapticEngine.shared.playBounceLanding(impactVelocity: filteredVelocity, bounceCount: 1)
                    }
                    withAnimation(
                        ElasticMotion.animation(
                            .elasticArchOpen,
                            intensity: intensity,
                            initialVelocity: min(max(Double(abs(filteredVelocity) / 600.0), 0), 12),
                            reduceMotion: reduceMotion
                        )
                    ) {
                        dragTranslation = 0
                    }
                }
            }
    }

    private func dampedDragOffset(_ translation: CGFloat) -> CGFloat {
        if translation >= 0 {
            return translation
        }
        return ElasticMath.rubberBand(translation, limit: 24 * intensity.amplitudeScale)
    }

    private func dragBowOffset(_ translation: CGFloat) -> CGFloat {
        let scale = intensity.amplitudeScale
        if translation >= 0 {
            return min(24 * scale, translation * 0.14 * scale)
        }
        // Upward overdrag stretches the top arch upward like an elastic membrane.
        return ElasticMath.rubberBand(translation * 0.42, limit: 24 * scale)
    }

    private func present() {
        animationTask?.cancel()
        isMounted = true
        dragTranslation = 0

        if reduceMotion {
            bowOffset = 0
            withAnimation(ElasticMotion.microFade) {
                presentationProgress = 1
            }
            return
        }

        let scale = intensity.amplitudeScale
        presentationProgress = 0
        bowOffset = -28 * scale

        withAnimation(
            ElasticMotion.animation(
                .elasticArchOpen,
                intensity: intensity,
                reduceMotion: false
            )
        ) {
            presentationProgress = 1
            bowOffset = 14 * scale
        }

        animationTask = Task {
            try? await Task.sleep(for: .milliseconds(210))
            guard !Task.isCancelled else { return }
            if hapticsEnabled {
                ElasticHapticEngine.shared.playBounceLanding(impactVelocity: 640, bounceCount: 2)
            }
            withAnimation(
                ElasticMotion.animation(
                    .elasticArchOpen,
                    intensity: intensity,
                    reduceMotion: false
                )
            ) {
                bowOffset = 0
            }
        }
    }

    private func dismiss() {
        animationTask?.cancel()

        if reduceMotion {
            withAnimation(ElasticMotion.microFade) {
                presentationProgress = 0
                dragTranslation = 0
                bowOffset = 0
            }
            animationTask = Task {
                try? await Task.sleep(for: .milliseconds(180))
                guard !Task.isCancelled else { return }
                isMounted = false
            }
            return
        }

        withAnimation(
            ElasticMotion.animation(
                .liquidClose,
                intensity: intensity,
                reduceMotion: false
            )
        ) {
            presentationProgress = 0
            bowOffset = 18 * intensity.amplitudeScale
            dragTranslation = 0
        }

        animationTask = Task {
            try? await Task.sleep(for: .milliseconds(280))
            guard !Task.isCancelled else { return }
            bowOffset = 0
            isMounted = false
        }
    }
}

public extension View {
    func elasticArchSheet<Content: View>(
        isPresented: Binding<Bool>,
        maxSheetWidth: CGFloat? = 620,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        overlay {
            ElasticSheetOverlay(isPresented: isPresented, maxSheetWidth: maxSheetWidth, content: content)
        }
    }
}
