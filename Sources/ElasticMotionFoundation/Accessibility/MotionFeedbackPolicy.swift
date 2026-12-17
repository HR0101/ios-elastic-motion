// @elastic-layer: Layer 1 (Accessibility & Policy)
// @platforms: iOS 17.0 - 27.x, iPadOS 17.0 - 27.x, macOS 14.0 - 27.x
// @keywords: accessibility, reduceMotion, reduceTransparency, thermal, lowPower, performanceTier, appearsActive, windowActive, highlight

import ElasticMotionCore
import Foundation
import SwiftUI

/// Adaptive rendering quality tier driven by thermal state, Low Power Mode, or explicit preference.
public enum ElasticPerformanceTier: String, CaseIterable, Sendable, Hashable {
    case full
    case balanced
    case reduced
}

/// Unified accessibility, performance, and OS 27 window-active policy used by modifiers, shaders, and components.
public struct MotionFeedbackPolicy: Sendable, Equatable {
    public let reduceMotion: Bool
    public let reduceTransparency: Bool
    public let highContrast: Bool
    public let differentiateWithoutColor: Bool
    public let isWindowActive: Bool
    public let performanceTier: ElasticPerformanceTier

    public init(
        reduceMotion: Bool = false,
        reduceTransparency: Bool = false,
        highContrast: Bool = false,
        differentiateWithoutColor: Bool = false,
        isWindowActive: Bool = true,
        performanceTier: ElasticPerformanceTier = .full
    ) {
        self.reduceMotion = reduceMotion
        self.reduceTransparency = reduceTransparency
        self.highContrast = highContrast
        self.differentiateWithoutColor = differentiateWithoutColor
        self.isWindowActive = isWindowActive
        self.performanceTier = performanceTier
    }

    public var allowsSpatialDisplacement: Bool {
        !reduceMotion
    }

    public var allowsHeavyShaders: Bool {
        !reduceMotion && isWindowActive && performanceTier == .full
    }

    public var particleMultiplier: Double {
        guard isWindowActive, !reduceMotion else {
            return 0.0
        }
        switch performanceTier {
        case .full:
            return 1.0
        case .balanced:
            return 0.5
        case .reduced:
            return 0.0
        }
    }

    public var inactiveDimOpacity: Double {
        isWindowActive ? 1.0 : 0.62
    }

    public var highlightPulseOpacity: Double {
        if highContrast {
            return 0.36
        }
        return reduceMotion ? 0.24 : 0.14
    }

    public var usesOpaqueSurfaceBorder: Bool {
        reduceTransparency || highContrast
    }

    public static func resolved(
        reduceMotion: Bool,
        reduceTransparency: Bool = false,
        highContrast: Bool = false,
        differentiateWithoutColor: Bool = false,
        isWindowActive: Bool = true,
        preferredTier: ElasticPerformanceTier? = nil,
        isLowPowerMode: Bool = ProcessInfo.processInfo.isLowPowerModeEnabled,
        thermalState: ProcessInfo.ThermalState = ProcessInfo.processInfo.thermalState
    ) -> MotionFeedbackPolicy {
        let resolvedTier: ElasticPerformanceTier
        if let preferredTier {
            resolvedTier = preferredTier
        } else if isLowPowerMode || thermalState == .critical {
            resolvedTier = .reduced
        } else if thermalState == .serious {
            resolvedTier = .balanced
        } else {
            resolvedTier = .full
        }

        return MotionFeedbackPolicy(
            reduceMotion: reduceMotion,
            reduceTransparency: reduceTransparency,
            highContrast: highContrast,
            differentiateWithoutColor: differentiateWithoutColor,
            isWindowActive: isWindowActive,
            performanceTier: resolvedTier
        )
    }
}

private struct ElasticMotionIntensityKey: EnvironmentKey {
    static let defaultValue: MotionIntensity = .standard
}

private struct ElasticPerformanceTierKey: EnvironmentKey {
    static let defaultValue: ElasticPerformanceTier? = nil
}

private struct ElasticWindowActiveKey: EnvironmentKey {
    static let defaultValue: Bool = true
}

extension EnvironmentValues {
    public var elasticMotionIntensity: MotionIntensity {
        get { self[ElasticMotionIntensityKey.self] }
        set { self[ElasticMotionIntensityKey.self] = newValue }
    }

    public var elasticPerformanceTier: ElasticPerformanceTier? {
        get { self[ElasticPerformanceTierKey.self] }
        set { self[ElasticPerformanceTierKey.self] = newValue }
    }

    public var elasticWindowActive: Bool {
        get { self[ElasticWindowActiveKey.self] }
        set { self[ElasticWindowActiveKey.self] = newValue }
    }
}

#if os(macOS)
private struct ElasticAppearsActiveBridgeModifier: ViewModifier {
    @Environment(\.appearsActive) private var appearsActive

    func body(content: Content) -> some View {
        content.environment(\.elasticWindowActive, appearsActive)
    }
}
#else
@available(iOS 18.0, tvOS 18.0, watchOS 11.0, visionOS 2.0, *)
private struct ElasticAppearsActiveBridgeModifier: ViewModifier {
    @Environment(\.appearsActive) private var appearsActive

    func body(content: Content) -> some View {
        content.environment(\.elasticWindowActive, appearsActive)
    }
}
#endif

private struct ElasticAccessibleHighlightModifier<Trigger: Equatable>: ViewModifier {
    let trigger: Trigger
    let color: Color?
    let cornerRadius: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @Environment(\.elasticWindowActive) private var isWindowActive
    @Environment(\.elasticPerformanceTier) private var preferredTier

    @State private var pulseIntensity: Double = 0
    @State private var resetTask: Task<Void, Never>?

    private var policy: MotionFeedbackPolicy {
        MotionFeedbackPolicy.resolved(
            reduceMotion: reduceMotion,
            reduceTransparency: reduceTransparency,
            highContrast: colorSchemeContrast == .increased,
            differentiateWithoutColor: differentiateWithoutColor,
            isWindowActive: isWindowActive,
            preferredTier: preferredTier
        )
    }

    private var highlightColor: Color {
        color ?? .accentColor
    }

    private var shouldPulse: Bool {
        policy.reduceMotion || policy.highContrast || policy.differentiateWithoutColor
    }

    private var activeStrokeWidth: CGFloat {
        (policy.highContrast || policy.differentiateWithoutColor) ? 2.5 : 1.5
    }

    private var staticBorderOpacity: Double {
        policy.usesOpaqueSurfaceBorder ? 0.28 : 0.0
    }

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

        content
            .overlay {
                ZStack {
                    shape
                        .fill(highlightColor.opacity(policy.highlightPulseOpacity * pulseIntensity))

                    shape
                        .strokeBorder(
                            highlightColor.opacity(max(staticBorderOpacity, pulseIntensity)),
                            lineWidth: pulseIntensity > 0.01 ? activeStrokeWidth : (policy.usesOpaqueSurfaceBorder ? 1.0 : 0.0)
                        )
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            .onChange(of: trigger) { _, _ in
                triggerPulse()
            }
            .onDisappear {
                resetTask?.cancel()
                resetTask = nil
            }
    }

    private func triggerPulse() {
        guard shouldPulse else { return }

        resetTask?.cancel()
        withAnimation(.easeOut(duration: 0.12)) {
            pulseIntensity = 1.0
        }

        resetTask = Task { @MainActor in
            do {
                try await Task.sleep(for: .milliseconds(160))
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.24)) {
                pulseIntensity = 0.0
            }
        }
    }
}

extension View {
    public func elasticIntensity(_ intensity: MotionIntensity) -> some View {
        environment(\.elasticMotionIntensity, intensity)
    }

    public func elasticPerformanceTier(_ tier: ElasticPerformanceTier?) -> some View {
        environment(\.elasticPerformanceTier, tier)
    }

    /// Bridges SwiftUI `\.appearsActive` (iOS 18.0+ / macOS 14.0+, OS 27 ready) into `\.elasticWindowActive`.
    @ViewBuilder
    public func elasticWindowActiveAware() -> some View {
        #if os(macOS)
        modifier(ElasticAppearsActiveBridgeModifier())
        #else
        if #available(iOS 18.0, tvOS 18.0, watchOS 11.0, visionOS 2.0, *) {
            modifier(ElasticAppearsActiveBridgeModifier())
        } else {
            environment(\.elasticWindowActive, true)
        }
        #endif
    }

    /// Applies unified motion intensity, haptics preference, performance tier,
    /// and OS 27 `appearsActive` window-active bridging in a single modifier.
    public func elasticMotionPolicy(
        intensity: MotionIntensity = .standard,
        haptics: Bool = true,
        tier: ElasticPerformanceTier? = nil
    ) -> some View {
        self
            .elasticIntensity(intensity)
            .elasticHapticsEnabled(haptics)
            .elasticPerformanceTier(tier)
            .elasticWindowActiveAware()
    }

    /// Provides a non-spatial rim highlight pulse when Reduce Motion or High Contrast is active.
    public func elasticAccessibleHighlight<T: Equatable>(
        trigger: T,
        color: Color? = nil,
        cornerRadius: CGFloat = 14
    ) -> some View {
        modifier(
            ElasticAccessibleHighlightModifier(
                trigger: trigger,
                color: color,
                cornerRadius: cornerRadius
            )
        )
    }
}
