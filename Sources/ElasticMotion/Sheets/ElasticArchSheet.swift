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
        var path = Path()

        path.move(to: CGPoint(x: rect.minX, y: rect.minY + r))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + r, y: rect.minY),
            control: CGPoint(x: rect.minX, y: rect.minY)
        )
        // Top edge quadratic Bezier arch/sag: at t = 0.5, y(0.5) = rect.minY + bowOffset * 0.5.
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - r, y: rect.minY),
            control: CGPoint(x: rect.midX, y: rect.minY + bowOffset)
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
/// convex-to-concave top arch while keeping the background view at 1.0x scale.
public struct ElasticSheetOverlay<Content: View>: View {
    @Binding public var isPresented: Bool
    private let content: () -> Content

    @Environment(\.elasticMotionTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @State private var isMounted: Bool = false
    @State private var presentationProgress: CGFloat = 0
    @State private var bowOffset: CGFloat = 0
    @State private var dragTranslation: CGFloat = 0
    @State private var animationTask: Task<Void, Never>?

    private let cornerRadius: CGFloat = 28
    private let maxArchHeadroom: CGFloat = 28

    public init(
        isPresented: Binding<Bool>,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self._isPresented = isPresented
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

                    ZStack(alignment: .bottom) {
                        theme.scrim
                            .opacity(Double(presentationProgress))
                            .ignoresSafeArea()
                            .onTapGesture {
                                dismiss()
                            }
                            .accessibilityAddTraits(.isButton)
                            .accessibilityLabel("Dismiss sheet")

                        VStack(spacing: 0) {
                            Spacer(minLength: maxArchHeadroom)

                            ZStack(alignment: .top) {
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
                            .frame(maxWidth: .infinity)
                            .offset(y: verticalOffset)
                            .gesture(sheetDragGesture)
                        }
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

    private var sheetDragGesture: some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                dragTranslation = value.translation.height
            }
            .onEnded { value in
                let shouldDismiss = value.translation.height > 120 || value.predictedEndTranslation.height > 260
                if shouldDismiss {
                    isPresented = false
                } else {
                    withAnimation(ElasticMotion.animation(.elasticArchOpen, reduceMotion: reduceMotion)) {
                        dragTranslation = 0
                    }
                }
            }
    }

    private func dampedDragOffset(_ translation: CGFloat) -> CGFloat {
        if translation >= 0 {
            return translation
        }
        return ElasticMath.rubberBand(translation, limit: 24)
    }

    private func dragBowOffset(_ translation: CGFloat) -> CGFloat {
        if translation >= 0 {
            return min(22, translation * 0.14)
        }
        return ElasticMath.rubberBand(translation * 0.35, limit: 16)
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

        presentationProgress = 0
        bowOffset = -28

        withAnimation(ElasticMotion.animation(.elasticArchOpen, reduceMotion: false)) {
            presentationProgress = 1
            bowOffset = 14
        }

        animationTask = Task {
            try? await Task.sleep(for: .milliseconds(210))
            guard !Task.isCancelled else { return }
            withAnimation(ElasticMotion.animation(.elasticArchOpen, reduceMotion: false)) {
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

        withAnimation(ElasticMotion.animation(.liquidClose, reduceMotion: false)) {
            presentationProgress = 0
            bowOffset = 18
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
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        overlay {
            ElasticSheetOverlay(isPresented: isPresented, content: content)
        }
    }
}
