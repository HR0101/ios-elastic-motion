import SwiftUI

public struct ElasticSegmentedBar: View {
    public let items: [String]
    @Binding public var selection: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.elasticMotionTheme) private var theme

    @State private var containerWidth: CGFloat = 0
    @State private var hasInitializedGeometry: Bool = false
    @State private var pillLeading: CGFloat = 0
    @State private var pillTrailing: CGFloat = 0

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
        .padding(trackInset)
        .background(trackBackground)
        .overlay(trackBorder)
        .clipShape(Capsule())
        .accessibilityElement(children: .contain)
        .sensoryFeedback(.selection, trigger: selection)
        .onChange(of: selection) { oldValue, newValue in
            animatePill(from: oldValue, to: newValue)
        }
        .onChange(of: items.count) { _, _ in
            if containerWidth > 0 {
                snapPill(to: clampedSelection, width: containerWidth)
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
        }
    }

    private func animatePill(from oldIndex: Int, to newIndex: Int) {
        guard containerWidth > 0, !items.isEmpty else { return }
        let bounds = targetBounds(for: newIndex, width: containerWidth)

        if reduceMotion {
            withAnimation(.easeOut(duration: 0.16)) {
                pillLeading = bounds.leading
                pillTrailing = bounds.trailing
            }
            return
        }

        let movingForward = newIndex >= oldIndex
        if movingForward {
            withAnimation(ElasticMotion.elasticTabFast) {
                pillTrailing = bounds.trailing
            }
            withAnimation(ElasticMotion.elasticTabSlow) {
                pillLeading = bounds.leading
            }
        } else {
            withAnimation(ElasticMotion.elasticTabFast) {
                pillLeading = bounds.leading
            }
            withAnimation(ElasticMotion.elasticTabSlow) {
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
