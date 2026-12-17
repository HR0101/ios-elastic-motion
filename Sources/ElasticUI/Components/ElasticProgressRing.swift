// @elastic-layer: Layer 2 (UI Components)
// @platforms: iOS 17.0 - 27.x, iPadOS 17.0 - 27.x, macOS 14.0 - 27.x
// @keywords: progress, ring, bar, circular, linear, gauge, spring, haptic, accessibility

import ElasticMotionCore
import ElasticMotionFoundation
import SwiftUI

/// A circular spring-driven progress ring with completion bounce and detent haptics.
public struct ElasticProgressRing: View {
    @Environment(\.elasticTheme) private var elasticTheme
    @Environment(\.elasticMotionIntensity) private var motionIntensity
    @Environment(\.elasticHapticsEnabled) private var hapticsEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @ScaledMetric private var scaledSize: CGFloat
    @ScaledMetric private var scaledLineWidth: CGFloat

    @State private var completionScale: CGFloat = 1.0
    @State private var completionTask: Task<Void, Never>?

    private let progress: Double
    private let tint: Color?
    private let showsPercentage: Bool
    private let label: String

    /// Creates a circular progress ring.
    public init(
        progress: Double,
        lineWidth: CGFloat = 8,
        size: CGFloat = 56,
        tint: Color? = nil,
        showsPercentage: Bool = true,
        label: String = "Progress"
    ) {
        self.progress = progress
        self.tint = tint
        self.showsPercentage = showsPercentage
        self.label = label
        self._scaledSize = ScaledMetric(wrappedValue: max(16, size), relativeTo: .body)
        self._scaledLineWidth = ScaledMetric(wrappedValue: max(2, lineWidth), relativeTo: .body)
    }

    public var body: some View {
        ZStack {
            Circle()
                .stroke(
                    trackColor,
                    style: StrokeStyle(lineWidth: scaledLineWidth, lineCap: .round)
                )

            if reduceTransparency {
                Circle()
                    .stroke(
                        elasticTheme.colors.ink.opacity(0.28),
                        lineWidth: 1
                    )
                    .padding(scaledLineWidth * 0.5)
            }

            Circle()
                .trim(from: 0, to: clampedProgress)
                .stroke(
                    resolvedTint,
                    style: StrokeStyle(lineWidth: scaledLineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(
                    ElasticMotion.animation(
                        elasticTheme.motion.detent,
                        intensity: motionIntensity,
                        reduceMotion: reduceMotion
                    ),
                    value: clampedProgress
                )

            if showsPercentage {
                Text("\(percentageValue)%")
                    .font(elasticTheme.typography.caption.font().monospacedDigit())
                    .foregroundStyle(elasticTheme.colors.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, scaledLineWidth)
            }
        }
        .frame(width: scaledSize, height: scaledSize)
        .scaleEffect(reduceMotion ? 1.0 : completionScale)
        .onChange(of: clampedProgress) { oldValue, newValue in
            if oldValue < 1.0 && newValue >= 1.0 {
                handleCompletion()
            }
        }
        .onDisappear {
            completionTask?.cancel()
            completionTask = nil
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label))
        .accessibilityValue(Text("\(percentageValue)%"))
        .accessibilityAddTraits(.updatesFrequently)
    }

    private var clampedProgress: Double {
        min(max(progress, 0.0), 1.0)
    }

    private var percentageValue: Int {
        Int(clampedProgress * 100)
    }

    private var resolvedTint: Color {
        tint ?? elasticTheme.colors.accent
    }

    private var trackColor: Color {
        reduceTransparency
            ? elasticTheme.colors.opaqueSurface
            : elasticTheme.colors.softSurface
    }

    private func handleCompletion() {
        if hapticsEnabled {
            ElasticHapticEngine.shared.detent()
        }

        guard !reduceMotion else { return }

        completionTask?.cancel()
        let popAnimation = ElasticMotion.animation(
            elasticTheme.motion.pop,
            intensity: motionIntensity,
            reduceMotion: reduceMotion
        )

        withAnimation(popAnimation) {
            completionScale = 1.06
        }

        completionTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(110))
            guard !Task.isCancelled else { return }
            withAnimation(popAnimation) {
                completionScale = 1.0
            }
        }
    }
}

/// A linear spring-driven progress bar with an RTL-safe capsule fill and completion detent haptic.
public struct ElasticProgressBar: View {
    @Environment(\.elasticTheme) private var elasticTheme
    @Environment(\.elasticMotionIntensity) private var motionIntensity
    @Environment(\.elasticHapticsEnabled) private var hapticsEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @ScaledMetric private var scaledHeight: CGFloat

    private let progress: Double
    private let tint: Color?
    private let label: String

    /// Creates a linear progress bar.
    public init(
        progress: Double,
        height: CGFloat = 8,
        tint: Color? = nil,
        label: String = "Progress"
    ) {
        self.progress = progress
        self.tint = tint
        self.label = label
        self._scaledHeight = ScaledMetric(wrappedValue: max(4, height), relativeTo: .body)
    }

    public var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(trackColor)
                    .overlay {
                        if reduceTransparency {
                            Capsule()
                                .strokeBorder(
                                    elasticTheme.colors.ink.opacity(0.3),
                                    lineWidth: 1
                                )
                        }
                    }

                Capsule()
                    .fill(resolvedTint)
                    .frame(width: max(0, proxy.size.width * clampedProgress))
                    .animation(
                        ElasticMotion.animation(
                            elasticTheme.motion.detent,
                            intensity: motionIntensity,
                            reduceMotion: reduceMotion
                        ),
                        value: clampedProgress
                    )
            }
        }
        .frame(height: scaledHeight)
        .onChange(of: clampedProgress) { oldValue, newValue in
            if oldValue < 1.0 && newValue >= 1.0 && hapticsEnabled {
                ElasticHapticEngine.shared.detent()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label))
        .accessibilityValue(Text("\(Int(clampedProgress * 100))%"))
        .accessibilityAddTraits(.updatesFrequently)
    }

    private var clampedProgress: Double {
        min(max(progress, 0.0), 1.0)
    }

    private var resolvedTint: Color {
        tint ?? elasticTheme.colors.accent
    }

    private var trackColor: Color {
        reduceTransparency
            ? elasticTheme.colors.opaqueSurface
            : elasticTheme.colors.softSurface
    }
}
