// @elastic-layer: Layer 2 (Gesture Component)
// @platforms: iOS 17+, macOS 14+
// @keywords: segmentedBar, scrub, ballisticSnap, velocityStretch, elasticTab

import ElasticMotionCore
import SwiftUI

/// Elastic segmented control supporting both tap selection and direct pill scrubbing
/// with velocity-driven stretching, endpoint squash, and ballistic multi-tab snap.
public struct ElasticSegmentedBar: View {
    public let items: [String]
    @Binding public var selection: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.elasticMotionTheme) private var theme
    @Environment(\.elasticMotionIntensity) private var intensity
    @Environment(\.elasticHapticsEnabled) private var hapticsEnabled

    @State private var containerWidth: CGFloat = 0
    @State private var hasInitializedGeometry: Bool = false
    @State private var pillLeading: CGFloat = 0
    @State private var pillTrailing: CGFloat = 0

    @State private var isScrubbing: Bool = false
    @State private var scrubStartCenterX: CGFloat = 0
    @State private var scrubStretchX: CGFloat = 1.0
    @State private var scrubSquashY: CGFloat = 1.0
    @State private var lastCrossedSegment: Int = 0
    @State private var velocityFilter = ElasticVelocityFilter()

    private let trackInset: CGFloat = 4

    public init(
        items: [String],
        selection: Binding<Int>
    ) {
        self.items = items
        self._selection = selection
    }

    private var clampedSelection: Int {
        guard !items.isEmpty else { return 0 }
        return min(max(selection, 0), items.count - 1)
    }

    public var body: some View {
        ZStack(alignment: .leading) {
            if !items.isEmpty && containerWidth > 0 {
                pillView
                    .frame(width: max(0, pillTrailing - pillLeading))
                    .frame(maxHeight: .infinity)
                    .scaleEffect(
                        x: reduceMotion ? 1.0 : scrubStretchX,
                        y: reduceMotion ? 1.0 : scrubSquashY,
                        anchor: .center
                    )
                    .offset(x: pillLeading)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }

            HStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.offset) { idx, title in
                    segmentButton(index: idx, title: title)
                }
            }
        }
        .background {
            GeometryReader { proxy in
                let newWidth = proxy.size.width
                Color.clear
                    .onAppear {
                        updateGeometryIfNeeded(newWidth)
                    }
                    .onChange(of: newWidth) { _, updatedWidth in
                        updateGeometryIfNeeded(updatedWidth)
                    }
            }
        }
        .simultaneousGesture(scrubGesture)
        .padding(trackInset)
        .background(trackBackground)
        .overlay(trackBorder)
        .clipShape(Capsule())
        .accessibilityElement(children: .contain)
        .sensoryFeedback(.selection, trigger: selection)
        .onChange(of: selection) { oldValue, newValue in
            guard !isScrubbing else { return }
            animatePill(from: oldValue, to: newValue, initialVelocity: 0)
        }
        .onChange(of: items.count) { _, _ in
            if containerWidth > 0 {
                snapPill(to: clampedSelection, width: containerWidth)
            }
        }
    }

    private var scrubGesture: some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { value in
                guard !items.isEmpty, containerWidth > 0 else { return }
                guard abs(value.translation.width) >= abs(value.translation.height) else { return }

                let segmentWidth = containerWidth / CGFloat(items.count)
                if !isScrubbing {
                    isScrubbing = true
                    scrubStartCenterX = (pillLeading + pillTrailing) * 0.5
                    lastCrossedSegment = clampedSelection
                }

                let rawCenterX = scrubStartCenterX + value.translation.width
                let minCenter = segmentWidth * 0.5
                let maxCenter = containerWidth - segmentWidth * 0.5

                let clampedCenter: CGFloat
                var edgeCompression: CGFloat = 1.0
                if rawCenterX < minCenter {
                    let over = rawCenterX - minCenter
                    clampedCenter = minCenter + ElasticMath.rubberBand(over, limit: segmentWidth * 0.28)
                    edgeCompression = max(0.84, 1.0 - min(abs(over) / 180.0, 0.16))
                } else if rawCenterX > maxCenter {
                    let over = rawCenterX - maxCenter
                    clampedCenter = maxCenter + ElasticMath.rubberBand(over, limit: segmentWidth * 0.28)
                    edgeCompression = max(0.84, 1.0 - min(abs(over) / 180.0, 0.16))
                } else {
                    clampedCenter = rawCenterX
                }

                let filteredVel = velocityFilter.update(velocity: value.velocity)
                let speedStretch = 1.0 + min(abs(filteredVel.width) / 2800.0, 0.24 * intensity.amplitudeScale)
                let combinedScaleX = edgeCompression < 1.0 ? edgeCompression : speedStretch
                scrubStretchX = combinedScaleX
                scrubSquashY = 1.0 / max(combinedScaleX, 0.72)

                pillLeading = clampedCenter - segmentWidth * 0.5
                pillTrailing = clampedCenter + segmentWidth * 0.5

                let hoveredIndex = min(max(Int(clampedCenter / segmentWidth), 0), items.count - 1)
                if hoveredIndex != lastCrossedSegment {
                    lastCrossedSegment = hoveredIndex
                    if hapticsEnabled {
                        ElasticHapticEngine.shared.playTransient(intensity: 0.32, sharpness: 0.65)
                    }
                }
            }
            .onEnded { value in
                guard isScrubbing, !items.isEmpty, containerWidth > 0 else { return }
                let segmentWidth = containerWidth / CGFloat(items.count)
                let filteredVel = velocityFilter.current
                let predictedCenterX = scrubStartCenterX + value.translation.width + filteredVel.width * 0.12
                let targetIndex = min(max(Int(predictedCenterX / segmentWidth), 0), items.count - 1)
                let normalizedVelocity = min(max(Double(abs(filteredVel.width) / max(segmentWidth, 1)), 0), 18)

                isScrubbing = false
                velocityFilter.reset()

                let oldIndex = clampedSelection
                selection = targetIndex
                animatePill(from: oldIndex, to: targetIndex, initialVelocity: normalizedVelocity)

                if hapticsEnabled {
                    ElasticHapticEngine.shared.playBounceLanding(impactVelocity: filteredVel.width, bounceCount: 1)
                }
            }
    }

    @ViewBuilder
    private func segmentButton(index idx: Int, title: String) -> some View {
        let isSelected = clampedSelection == idx

        Button {
            if selection != idx {
                selection = idx
            }
        } label: {
            Text(title)
                .font(.subheadline.weight(isSelected ? .semibold : .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .foregroundStyle(isSelected ? theme.onAccent : theme.ink)
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selection == idx ? [.isSelected] : [])
        .accessibilityIdentifier("seg_tab_\(idx)")
    }

    private var pillView: some View {
        Capsule()
            .fill(theme.accent)
            .overlay {
                if reduceTransparency {
                    Capsule()
                        .strokeBorder(theme.ink.opacity(0.4), lineWidth: 1)
                }
            }
            .shadow(
                color: reduceTransparency ? .clear : theme.accent.opacity(0.22),
                radius: reduceTransparency ? 0 : 6,
                x: 0,
                y: reduceTransparency ? 0 : 2
            )
    }

    private var trackBackground: some View {
        Capsule()
            .fill(reduceTransparency ? theme.opaqueSurface : theme.softSurface)
    }

    private var trackBorder: some View {
        Capsule()
            .strokeBorder(
                reduceTransparency ? theme.ink.opacity(0.35) : theme.ink.opacity(0.08),
                lineWidth: 1
            )
    }

    private func targetBounds(for index: Int, width: CGFloat) -> (leading: CGFloat, trailing: CGFloat) {
        guard !items.isEmpty, width > 0 else { return (0, 0) }
        let safeIndex = min(max(index, 0), items.count - 1)
        let segmentWidth = width / CGFloat(items.count)
        let leading = CGFloat(safeIndex) * segmentWidth
        return (leading, leading + segmentWidth)
    }

    private func snapPill(to index: Int, width: CGFloat) {
        let bounds = targetBounds(for: index, width: width)
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            pillLeading = bounds.leading
            pillTrailing = bounds.trailing
            scrubStretchX = 1.0
            scrubSquashY = 1.0
        }
    }

    private func animatePill(from oldIndex: Int, to newIndex: Int, initialVelocity: Double) {
        guard containerWidth > 0, !items.isEmpty else { return }
        let bounds = targetBounds(for: newIndex, width: containerWidth)

        if reduceMotion {
            withAnimation(.easeOut(duration: 0.16)) {
                pillLeading = bounds.leading
                pillTrailing = bounds.trailing
                scrubStretchX = 1.0
                scrubSquashY = 1.0
            }
            return
        }

        let fastAnim = ElasticMotion.animation(
            .elasticTabFast,
            intensity: intensity,
            initialVelocity: initialVelocity,
            reduceMotion: reduceMotion
        )
        let slowAnim = ElasticMotion.animation(
            .elasticTabSlow,
            intensity: intensity,
            initialVelocity: initialVelocity * 0.6,
            reduceMotion: reduceMotion
        )

        let movingForward = newIndex >= oldIndex
        if movingForward {
            withAnimation(fastAnim) {
                pillTrailing = bounds.trailing
                scrubStretchX = 1.0
                scrubSquashY = 1.0
            }
            withAnimation(slowAnim) {
                pillLeading = bounds.leading
            }
        } else {
            withAnimation(fastAnim) {
                pillLeading = bounds.leading
                scrubStretchX = 1.0
                scrubSquashY = 1.0
            }
            withAnimation(slowAnim) {
                pillTrailing = bounds.trailing
            }
        }
    }

    private func updateGeometryIfNeeded(_ newWidth: CGFloat) {
        guard newWidth > 0 else { return }
        if !hasInitializedGeometry || abs(newWidth - containerWidth) > 1.5 {
            containerWidth = newWidth
            hasInitializedGeometry = true
            snapPill(to: clampedSelection, width: newWidth)
        }
    }
}
