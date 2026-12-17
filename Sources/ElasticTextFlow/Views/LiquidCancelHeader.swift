// @elastic-layer: Layer 2 (Liquid Header Component)
// @platforms: iOS 17.0 - 27.x, macOS 14.0 - 27.x (OS 26+/27+ Liquid Glass with Canvas metaball fallback)
// @keywords: liquidCancel, metaball, header, glass, tear, discard, draft, appearsActive

import ElasticMotionFoundation
import ElasticUI
import ElasticMotionCore
import SwiftUI

/// Localized and customizable labels for ``LiquidCancelHeaderView`` and its variants.
public struct LiquidCancelLabels: Sendable, Equatable {
    public var title: String
    public var discardTitle: String
    public var saveDraftTitle: String
    public var closeAccessibilityLabel: String
    public var draftTrayAccessibilityLabel: String

    public init(
        title: String = "New Note",
        discardTitle: String = "Discard",
        saveDraftTitle: String = "Save Draft",
        closeAccessibilityLabel: String = "Close",
        draftTrayAccessibilityLabel: String = "Save to drafts"
    ) {
        self.title = title
        self.discardTitle = discardTitle
        self.saveDraftTitle = saveDraftTitle
        self.closeAccessibilityLabel = closeAccessibilityLabel
        self.draftTrayAccessibilityLabel = draftTrayAccessibilityLabel
    }

    /// Default English labels.
    public static let `default` = LiquidCancelLabels()

    /// Japanese preset labels.
    public static let japanese = LiquidCancelLabels(
        title: "新規メモ",
        discardTitle: "破棄",
        saveDraftTitle: "下書き保存",
        closeAccessibilityLabel: "閉じる",
        draftTrayAccessibilityLabel: "下書きに保存"
    )
}

/// Adaptive header providing an expandable liquid-style cancel action group.
/// Uses native iOS 26 Liquid Glass when available and enabled, falling back to
/// the iOS 17+ Canvas metaball backdrop otherwise.
public struct LiquidCancelHeaderView: View {
    @Binding public var isExpanded: Bool
    public var useNativeLiquidGlass: Bool
    public var labels: LiquidCancelLabels
    public var onDiscard: () -> Void
    public var onSaveDraft: () -> Void

    public init(
        isExpanded: Binding<Bool>,
        useNativeLiquidGlass: Bool = true,
        labels: LiquidCancelLabels = .default,
        onDiscard: @escaping () -> Void,
        onSaveDraft: @escaping () -> Void
    ) {
        self._isExpanded = isExpanded
        self.useNativeLiquidGlass = useNativeLiquidGlass
        self.labels = labels
        self.onDiscard = onDiscard
        self.onSaveDraft = onSaveDraft
    }

    public var body: some View {
        #if compiler(>=6.2)
        if useNativeLiquidGlass {
            if #available(iOS 26.0, macOS 26.0, *) {
                LiquidGlassCancelHeader(
                    isExpanded: $isExpanded,
                    labels: labels,
                    onDiscard: onDiscard,
                    onSaveDraft: onSaveDraft
                )
            } else {
                LiquidMetaballCancelHeader(
                    isExpanded: $isExpanded,
                    labels: labels,
                    onDiscard: onDiscard,
                    onSaveDraft: onSaveDraft
                )
            }
        } else {
            LiquidMetaballCancelHeader(
                isExpanded: $isExpanded,
                labels: labels,
                onDiscard: onDiscard,
                onSaveDraft: onSaveDraft
            )
        }
        #else
        LiquidMetaballCancelHeader(
            isExpanded: $isExpanded,
            labels: labels,
            onDiscard: onDiscard,
            onSaveDraft: onSaveDraft
        )
        #endif
    }
}

#if compiler(>=6.2)
/// Native iOS 26+ Liquid Glass implementation of the expandable cancel header.
@available(iOS 26.0, macOS 26.0, *)
public struct LiquidGlassCancelHeader: View {
    @Binding public var isExpanded: Bool
    public var labels: LiquidCancelLabels
    public var onDiscard: () -> Void
    public var onSaveDraft: () -> Void

    @Environment(\.elasticMotionTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.elasticMotionIntensity) private var intensity
    @Environment(\.elasticHapticsEnabled) private var hapticsEnabled
    @Environment(\.appearsActive) private var appearsActive

    @Namespace private var glassNamespace
    @State private var showActionLabels: Bool = false
    @State private var transitionTask: Task<Void, Never>?

    public init(
        isExpanded: Binding<Bool>,
        labels: LiquidCancelLabels = .default,
        onDiscard: @escaping () -> Void,
        onSaveDraft: @escaping () -> Void
    ) {
        self._isExpanded = isExpanded
        self.labels = labels
        self.onDiscard = onDiscard
        self.onSaveDraft = onSaveDraft
    }

    public var body: some View {
        let feedbackPolicy = MotionFeedbackPolicy.resolved(
            reduceMotion: reduceMotion,
            reduceTransparency: reduceTransparency,
            isWindowActive: appearsActive
        )

        HStack(spacing: 12) {
            GlassEffectContainer(spacing: 10) {
                HStack(spacing: 8) {
                    closeButton

                    if isExpanded {
                        discardButton
                        saveDraftButton
                    }
                }
                .accessibilityElement(children: .contain)
                .accessibilityAction(.escape) {
                    if isExpanded {
                        toggleExpanded()
                    }
                }
            }

            if !isExpanded {
                Text(labels.title)
                    .font(.headline)
                    .foregroundStyle(theme.ink)
                    .lineLimit(1)
                    .transition(.opacity)
            }

            Spacer(minLength: 0)
        }
        .frame(minHeight: 44)
        .opacity(feedbackPolicy.inactiveDimOpacity)
        .saturation(appearsActive ? 1.0 : 0.72)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: appearsActive)
        .onAppear {
            showActionLabels = isExpanded
        }
        .onChange(of: isExpanded) { _, expanded in
            handleExpansionChange(expanded)
        }
        .onDisappear {
            transitionTask?.cancel()
            transitionTask = nil
        }
    }

    private var closeButton: some View {
        Button {
            toggleExpanded()
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(theme.ink)
                .rotationEffect(.degrees(isExpanded ? 90 : 0))
                .animation(
                    ElasticMotion.animation(.iconSpin, reduceMotion: reduceMotion),
                    value: isExpanded
                )
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .modifier(
            AdaptiveGlassCircleModifier(
                reduceTransparency: reduceTransparency,
                opaqueSurface: theme.opaqueSurface,
                borderColor: theme.ink.opacity(0.18),
                glassID: "liquidCancel.close",
                namespace: glassNamespace
            )
        )
        .accessibilityLabel(labels.closeAccessibilityLabel)
        .accessibilityIdentifier("liquid_close_btn")
    }

    private var discardButton: some View {
        Button {
            transitionTask?.cancel()
            onDiscard()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "trash")
                    .font(.system(size: 14, weight: .semibold))
                if showActionLabels || reduceMotion {
                    Text(labels.discardTitle)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .transition(.opacity)
                }
            }
            .foregroundStyle(theme.destructive)
            .padding(.horizontal, 14)
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .modifier(
            AdaptiveGlassCapsuleModifier(
                reduceTransparency: reduceTransparency,
                opaqueSurface: theme.opaqueSurface,
                borderColor: theme.destructive.opacity(0.35),
                glassID: "liquidCancel.discard",
                namespace: glassNamespace
            )
        )
        .accessibilityLabel(labels.discardTitle)
        .accessibilityIdentifier("liquid_discard_btn")
    }

    private var saveDraftButton: some View {
        Button {
            transitionTask?.cancel()
            onSaveDraft()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "tray.and.arrow.down")
                    .font(.system(size: 14, weight: .semibold))
                if showActionLabels || reduceMotion {
                    Text(labels.saveDraftTitle)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .transition(.opacity)
                }
            }
            .foregroundStyle(theme.ink)
            .padding(.horizontal, 14)
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .modifier(
            AdaptiveGlassCapsuleModifier(
                reduceTransparency: reduceTransparency,
                opaqueSurface: theme.opaqueSurface,
                borderColor: theme.ink.opacity(0.18),
                glassID: "liquidCancel.saveDraft",
                namespace: glassNamespace
            )
        )
        .accessibilityLabel(labels.draftTrayAccessibilityLabel)
        .accessibilityIdentifier("liquid_save_btn")
    }

    private func toggleExpanded() {
        let next = !isExpanded
        let spec: ElasticSpringSpec = next ? .liquidOpen : .liquidClose
        if hapticsEnabled {
            if next {
                ElasticHapticEngine.shared.playMetaballSplit()
            } else {
                ElasticHapticEngine.shared.playMetaballMerge()
            }
        }
        withAnimation(ElasticMotion.animation(spec, intensity: intensity, reduceMotion: reduceMotion)) {
            isExpanded = next
        }
    }

    private func handleExpansionChange(_ expanded: Bool) {
        transitionTask?.cancel()
        transitionTask = nil

        if !expanded {
            withAnimation(ElasticMotion.microFade) {
                showActionLabels = false
            }
            return
        }

        if reduceMotion {
            showActionLabels = true
            return
        }

        transitionTask = Task {
            try? await Task.sleep(for: .milliseconds(80))
            guard !Task.isCancelled else { return }
            withAnimation(ElasticMotion.microFade) {
                showActionLabels = true
            }
        }
    }
}

@available(iOS 26.0, macOS 26.0, *)
private struct AdaptiveGlassCircleModifier: ViewModifier {
    let reduceTransparency: Bool
    let opaqueSurface: Color
    let borderColor: Color
    let glassID: String
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        if reduceTransparency {
            content
                .background(
                    Circle()
                        .fill(opaqueSurface)
                        .overlay(
                            Circle()
                                .strokeBorder(borderColor, lineWidth: 1)
                        )
                )
        } else {
            content
                .glassEffect(.regular.interactive(), in: .circle)
                .glassEffectID(glassID, in: namespace)
        }
    }
}

@available(iOS 26.0, macOS 26.0, *)
private struct AdaptiveGlassCapsuleModifier: ViewModifier {
    let reduceTransparency: Bool
    let opaqueSurface: Color
    let borderColor: Color
    let glassID: String
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        if reduceTransparency {
            content
                .background(
                    Capsule()
                        .fill(opaqueSurface)
                        .overlay(
                            Capsule()
                                .strokeBorder(borderColor, lineWidth: 1)
                        )
                )
        } else {
            content
                .glassEffect(.regular.interactive(), in: .capsule)
                .glassEffectID(glassID, in: namespace)
        }
    }
}
#endif

/// iOS 17+ Canvas metaball implementation of the expandable cancel header.
public struct LiquidMetaballCancelHeader: View {
    @Binding public var isExpanded: Bool
    public var labels: LiquidCancelLabels
    public var onDiscard: () -> Void
    public var onSaveDraft: () -> Void

    @Environment(\.elasticMotionTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.elasticMotionIntensity) private var intensity
    @Environment(\.elasticHapticsEnabled) private var hapticsEnabled

    @State private var metaballProgress: CGFloat = 0
    @State private var tearStretch: CGFloat = 0
    @State private var isTearing: Bool = false
    @State private var showLabel1: Bool = false
    @State private var showLabel2: Bool = false
    @State private var sequenceTask: Task<Void, Never>?

    public init(
        isExpanded: Binding<Bool>,
        labels: LiquidCancelLabels = .default,
        onDiscard: @escaping () -> Void,
        onSaveDraft: @escaping () -> Void
    ) {
        self._isExpanded = isExpanded
        self.labels = labels
        self.onDiscard = onDiscard
        self.onSaveDraft = onSaveDraft
    }

    public var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 4) {
                Button {
                    toggleExpanded()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(theme.ink)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .animation(
                            ElasticMotion.animation(.iconSpin, reduceMotion: reduceMotion),
                            value: isExpanded
                        )
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(labels.closeAccessibilityLabel)
                .accessibilityIdentifier("liquid_close_btn")

                if isExpanded {
                    Button {
                        sequenceTask?.cancel()
                        onDiscard()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "trash")
                                .font(.system(size: 14, weight: .semibold))
                            if showLabel1 || reduceMotion {
                                Text(labels.discardTitle)
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)
                                    .transition(.opacity)
                            }
                        }
                        .foregroundStyle(theme.destructive)
                        .padding(.horizontal, 10)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(labels.discardTitle)
                    .accessibilityIdentifier("liquid_discard_btn")

                    Button {
                        sequenceTask?.cancel()
                        onSaveDraft()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "tray.and.arrow.down")
                                .font(.system(size: 14, weight: .semibold))
                            if showLabel2 || reduceMotion {
                                Text(labels.saveDraftTitle)
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)
                                    .transition(.opacity)
                            }
                        }
                        .foregroundStyle(theme.ink)
                        .padding(.horizontal, 10)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(labels.draftTrayAccessibilityLabel)
                    .accessibilityIdentifier("liquid_save_btn")
                }
            }
            .padding(.trailing, isExpanded ? 6 : 0)
            .background {
                if reduceTransparency {
                    Capsule()
                        .fill(theme.opaqueSurface)
                        .overlay(
                            Capsule()
                                .strokeBorder(theme.ink.opacity(0.18), lineWidth: 1)
                        )
                } else {
                    LiquidMetaballBackdrop(
                        progress: max(metaballProgress, tearStretch),
                        fillColor: theme.glassFill,
                        bleed: 32
                    )
                }
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 10)
                    .onChanged { value in
                        guard !reduceMotion else { return }
                        let sign = ElasticMath.layoutDirectionSign(isRightToLeft: layoutDirection == .rightToLeft)
                        let logicalHorizontal = value.translation.width * sign
                        guard abs(logicalHorizontal) > abs(value.translation.height) else { return }
                        isTearing = true
                        if !isExpanded, logicalHorizontal > 0 {
                            let tension = ElasticMath.normalizedTension(logicalHorizontal, limit: 72)
                            tearStretch = tension * 0.65
                            if hapticsEnabled {
                                ElasticHapticEngine.shared.tension(tension)
                            }
                        } else if isExpanded, logicalHorizontal < 0 {
                            let tension = ElasticMath.normalizedTension(-logicalHorizontal, limit: 72)
                            tearStretch = max(0, 1 - tension * 0.65)
                            if hapticsEnabled {
                                ElasticHapticEngine.shared.tension(tension)
                            }
                        }
                    }
                    .onEnded { value in
                        guard isTearing else { return }
                        isTearing = false
                        ElasticHapticEngine.shared.tension(0)
                        let sign = ElasticMath.layoutDirectionSign(isRightToLeft: layoutDirection == .rightToLeft)
                        let logicalHorizontal = value.translation.width * sign
                        if !isExpanded, logicalHorizontal > 52 {
                            toggleExpanded()
                        } else if isExpanded, logicalHorizontal < -52 {
                            toggleExpanded()
                        }
                        withAnimation(
                            ElasticMotion.animation(.liquidClose, intensity: intensity, reduceMotion: reduceMotion)
                        ) {
                            tearStretch = 0
                        }
                    }
            )
            .accessibilityElement(children: .contain)
            .accessibilityAction(.escape) {
                if isExpanded {
                    toggleExpanded()
                }
            }

            if !isExpanded {
                Text(labels.title)
                    .font(.headline)
                    .foregroundStyle(theme.ink)
                    .lineLimit(1)
                    .transition(.opacity)
            }

            Spacer(minLength: 0)
        }
        .frame(minHeight: 44)
        .onAppear {
            if isExpanded {
                metaballProgress = 1
                showLabel1 = true
                showLabel2 = true
            }
        }
        .onChange(of: isExpanded) { _, expanded in
            animateExpansion(expanded)
        }
        .onDisappear {
            sequenceTask?.cancel()
            sequenceTask = nil
        }
    }

    private func toggleExpanded() {
        let next = !isExpanded
        let spec: ElasticSpringSpec = next ? .liquidOpen : .liquidClose
        if hapticsEnabled {
            if next {
                ElasticHapticEngine.shared.playMetaballSplit()
            } else {
                ElasticHapticEngine.shared.playMetaballMerge()
            }
        }
        withAnimation(ElasticMotion.animation(spec, intensity: intensity, reduceMotion: reduceMotion)) {
            isExpanded = next
        }
    }

    private func animateExpansion(_ expanded: Bool) {
        sequenceTask?.cancel()
        sequenceTask = nil

        let motionSpec: ElasticSpringSpec = expanded ? .liquidOpen : .liquidClose
        withAnimation(ElasticMotion.animation(motionSpec, intensity: intensity, reduceMotion: reduceMotion)) {
            metaballProgress = expanded ? 1 : 0
        }

        if !expanded {
            withAnimation(ElasticMotion.microFade) {
                showLabel2 = false
                showLabel1 = false
            }
            return
        }

        if reduceMotion {
            showLabel1 = true
            showLabel2 = true
            return
        }

        sequenceTask = Task {
            try? await Task.sleep(for: .milliseconds(70))
            guard !Task.isCancelled else { return }
            withAnimation(ElasticMotion.microFade) {
                showLabel1 = true
            }

            try? await Task.sleep(for: .milliseconds(60))
            guard !Task.isCancelled else { return }
            withAnimation(ElasticMotion.microFade) {
                showLabel2 = true
            }
        }
    }
}

/// Animatable Canvas metaball backdrop with bleed padding to prevent edge clipping
/// during low-damping spring overshoots and Gaussian blur filtering.
private struct LiquidMetaballBackdrop: View, Animatable {
    var progress: CGFloat
    var fillColor: Color
    var bleed: CGFloat = 32

    nonisolated var animatableData: CGFloat {
        get { MainActor.assumeIsolated { progress } }
        set { MainActor.assumeIsolated { progress = newValue } }
    }

    var body: some View {
        Canvas(opaque: false, colorMode: .nonLinear, rendersAsynchronously: false) { context, size in
            let layoutWidth = max(0, size.width - bleed * 2)
            let layoutHeight = max(0, size.height - bleed * 2)
            guard layoutWidth > 0, layoutHeight > 0 else { return }

            let diameter = layoutHeight
            let radius = diameter * 0.5
            let maxTravel = max(0, layoutWidth - diameter)
            let clampedProgress = max(0, progress)

            context.drawLayer { filteredContext in
                filteredContext.addFilter(.alphaThreshold(min: 0.5, color: fillColor))
                filteredContext.addFilter(.blur(radius: 7))

                filteredContext.drawLayer { shapeContext in
                    shapeContext.translateBy(x: bleed, y: bleed)

                    // Anchor circle at the close button position.
                    let anchorRect = CGRect(x: 0, y: 0, width: diameter, height: diameter)
                    shapeContext.fill(Path(ellipseIn: anchorRect), with: .color(.white))

                    // Expanding pill that stretches smoothly and allows spring overshoot
                    // within the bleed padding without clipping at the right or vertical edges.
                    let travel = maxTravel * clampedProgress
                    let pillWidth = max(diameter, diameter + travel)
                    let verticalScale = 1 - min(0.08, max(0, (progress - 1) * 0.25))
                    let pillHeight = diameter * verticalScale
                    let pillY = (diameter - pillHeight) * 0.5
                    let pillRect = CGRect(x: 0, y: pillY, width: pillWidth, height: pillHeight)
                    let pillPath = Path(roundedRect: pillRect, cornerRadius: pillHeight * 0.5)
                    shapeContext.fill(pillPath, with: .color(.white))

                    // Trailing droplet near the leading edge to accentuate liquid cohesion.
                    let dropletCenterX = min(
                        layoutWidth + bleed * 0.45,
                        radius + maxTravel * clampedProgress
                    )
                    let dropletRect = CGRect(
                        x: dropletCenterX - radius,
                        y: 0,
                        width: diameter,
                        height: diameter
                    )
                    shapeContext.fill(Path(ellipseIn: dropletRect), with: .color(.white))
                }
            }
        }
        .padding(-bleed)
        .allowsHitTesting(false)
    }
}
