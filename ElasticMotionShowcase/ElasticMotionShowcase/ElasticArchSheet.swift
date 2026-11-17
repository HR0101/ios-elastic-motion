import SwiftUI

/// Pattern 1: Elastic top-arch modal shape that bows convexly when rising and rebounds concavely on settle.
struct ElasticArchSheetShape: Shape {
    var cornerRadius: CGFloat = 28
    /// Positive bows upward into a dome; negative sags downward; 0 is flat.
    var bowOffset: CGFloat

    var animatableData: CGFloat {
        get { bowOffset }
        set { bowOffset = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let r = min(cornerRadius, rect.width / 2)

        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + r, y: rect.minY),
            control: CGPoint(x: rect.minX, y: rect.minY)
        )
        // Quadratic Bezier midpoint displacement is half of control-point offset.
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - r, y: rect.minY),
            control: CGPoint(x: rect.midX, y: rect.minY - bowOffset * 2)
        )
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + r),
            control: CGPoint(x: rect.maxX, y: rect.minY)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// Overlay container keeping the backing screen at 1.0x scale with a ~20% translucent scrim.
struct ElasticSheetOverlay<Content: View>: View {
    @Binding var isPresented: Bool
    @ViewBuilder var content: () -> Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var bowOffset: CGFloat = 0
    @State private var sheetVisible = false
    @State private var archTask: Task<Void, Never>?

    var body: some View {
        ZStack(alignment: .bottom) {
            if sheetVisible {
                Color.black.opacity(0.20)
                    .ignoresSafeArea()
                    .transition(.opacity)
                    .onTapGesture { isPresented = false }
                    .accessibilityIdentifier("sheet_scrim")

                VStack(spacing: 0) {
                    Capsule()
                        .fill(Color.secondary.opacity(0.32))
                        .frame(width: 36, height: 4)
                        .padding(.top, 9)
                        .offset(y: -bowOffset * 0.65)
                    content()
                }
                .frame(maxWidth: .infinity)
                .background(
                    ElasticArchSheetShape(bowOffset: bowOffset)
                        .fill(
                            LinearGradient(
                                colors: [ElasticMotion.sheetTop, ElasticMotion.sheetBottom],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .shadow(color: .black.opacity(0.10), radius: 18, y: -4)
                        .ignoresSafeArea(edges: .bottom)
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .onChange(of: isPresented) { _, show in
            archTask?.cancel()
            if show {
                withAnimation(reduceMotion ? .easeOut(duration: 0.2) : ElasticMotion.elasticArchOpen) {
                    sheetVisible = true
                    bowOffset = reduceMotion ? 0 : 40
                }
                guard !reduceMotion else { return }
                archTask = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(90))
                    guard !Task.isCancelled else { return }
                    withAnimation(ElasticMotion.elasticArchOpen) {
                        bowOffset = 0
                    }
                }
            } else {
                withAnimation(ElasticMotion.liquidClose) {
                    bowOffset = 0
                    sheetVisible = false
                }
            }
        }
    }
}
