// @elastic-layer: Layer 1 (Haptics)
// @platforms: iOS 17+ (CoreHaptics), macOS 14+ (NSHapticFeedbackManager), Simulator safe no-op
// @keywords: haptics, CoreHaptics, TapticEngine, tension, bounce, metaball, sensory

import Foundation
import SwiftUI

#if canImport(CoreHaptics)
import CoreHaptics
#endif

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Unified haptic engine synchronizing CoreHaptics (iOS) and NSHapticFeedbackManager (macOS)
/// with spring tension, release decay, bounce landings, and metaball transitions.
@MainActor
public final class ElasticHapticEngine {
    public enum Policy: Sendable, Equatable {
        case full
        case reduced
        case disabled
    }

    public static let shared = ElasticHapticEngine()

    public var isUserEnabled: Bool = true {
        didSet {
            if !isUserEnabled {
                stopRubberTension()
            }
        }
    }

    public var intensityScale: Float = 1.0

    #if os(iOS) && canImport(CoreHaptics)
    private var engine: CHHapticEngine?
    private var continuousPlayer: CHHapticAdvancedPatternPlayer?
    private var isEngineRunning: Bool = false
    #endif

    private var lastContinuousUpdateTime: TimeInterval = 0
    private var lastSentTension: Float = -1
    private var lastTransientTime: TimeInterval = 0

    private let minimumUpdateInterval: TimeInterval = 1.0 / 60.0
    private let tensionDeadband: Float = 0.02
    private let minimumTransientInterval: TimeInterval = 0.045

    private init() {}

    public var currentPolicy: Policy {
        guard isUserEnabled else { return .disabled }

        #if targetEnvironment(simulator)
        return .disabled
        #elseif os(iOS)
        #if canImport(CoreHaptics)
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            return .disabled
        }
        #else
        return .disabled
        #endif
        #if canImport(UIKit)
        if UIAccessibility.isReduceMotionEnabled {
            return .reduced
        }
        #endif
        return .full
        #elseif os(macOS)
        #if canImport(AppKit)
        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            return .disabled
        }
        return .reduced
        #else
        return .disabled
        #endif
        #else
        return .disabled
        #endif
    }

    public func prepareIfNeeded() {
        guard currentPolicy != .disabled else { return }
        #if os(iOS) && canImport(CoreHaptics) && !targetEnvironment(simulator)
        if engine == nil {
            buildEngine()
        }
        startEngineIfNeeded()
        #endif
    }

    // MARK: - Core 4-Vocabulary Physics Haptics API

    /// Triggers a single physical impact pulse scaled by normalized intensity (`0...1`).
    public func impact(intensity: Float = 0.65, sharpness: Float = 0.55) {
        playTransient(intensity: intensity, sharpness: sharpness)
    }

    /// Updates continuous rubber-band stretch tension (`0...1`). Passing `<= 0.01` stops playback.
    public func tension(_ normalizedTension: CGFloat) {
        updateRubberTension(normalizedTension)
    }

    /// Plays a damped release snap and tail decay from a given normalized release tension (`0...1`).
    public func release(tension normalizedTension: CGFloat, settleDuration: TimeInterval = 0.36) {
        playRubberReleaseDecay(releaseTension: normalizedTension, settleDuration: settleDuration)
    }

    /// Triggers a crisp magnetic detent crossing click (slider notch, segmented control boundary).
    public func detent() {
        #if os(macOS) && canImport(AppKit)
        guard currentPolicy != .disabled else { return }
        guard consumeTransientSlot() else { return }
        performMacHaptic(.alignment)
        #else
        playTransient(intensity: 0.48, sharpness: 0.72)
        #endif
    }

    public func updateRubberTension(_ normalizedTension: CGFloat) {
        guard currentPolicy == .full else {
            stopRubberTension()
            return
        }

        let clamped = Float(min(max(normalizedTension, 0), 1))
        if clamped <= 0.01 {
            stopRubberTension()
            return
        }

        let now = ProcessInfo.processInfo.systemUptime
        if lastSentTension >= 0 {
            if now - lastContinuousUpdateTime < minimumUpdateInterval {
                return
            }
            if abs(clamped - lastSentTension) < tensionDeadband {
                return
            }
        }

        #if os(iOS) && canImport(CoreHaptics) && !targetEnvironment(simulator)
        prepareIfNeeded()
        guard let engine, isEngineRunning else { return }

        if continuousPlayer == nil {
            createAndStartContinuousPlayer(on: engine)
        }
        guard let player = continuousPlayer else { return }

        let curvedIntensity = pow(clamped, 1.6) * 0.65 * clampedIntensityScale()
        let targetSharpness = 0.12 + (clamped * 0.68)

        let intensityParam = CHHapticDynamicParameter(
            parameterID: .hapticIntensityControl,
            value: clampUnit(curvedIntensity),
            relativeTime: 0
        )
        let sharpnessParam = CHHapticDynamicParameter(
            parameterID: .hapticSharpnessControl,
            value: clampUnit(targetSharpness),
            relativeTime: 0
        )

        do {
            try player.sendParameters([intensityParam, sharpnessParam], atTime: CHHapticTimeImmediate)
            lastContinuousUpdateTime = now
            lastSentTension = clamped
        } catch {
            continuousPlayer = nil
        }
        #endif
    }

    public func stopRubberTension() {
        lastSentTension = -1
        #if os(iOS) && canImport(CoreHaptics) && !targetEnvironment(simulator)
        guard let player = continuousPlayer else { return }
        do {
            try player.stop(atTime: CHHapticTimeImmediate)
        } catch {
            // Engine already stopped or reset.
        }
        continuousPlayer = nil
        #endif
    }

    public func playRubberReleaseDecay(
        releaseTension: CGFloat,
        settleDuration: TimeInterval = 0.36
    ) {
        stopRubberTension()

        let policy = currentPolicy
        guard policy != .disabled else { return }

        let clamped = Float(min(max(releaseTension, 0), 1))
        guard clamped > 0.05 else { return }

        #if os(macOS) && canImport(AppKit)
        performMacHaptic(.alignment)
        #elseif os(iOS) && canImport(CoreHaptics) && !targetEnvironment(simulator)
        if policy == .reduced {
            playTransient(intensity: 0.35 * clamped, sharpness: 0.35)
            return
        }

        prepareIfNeeded()
        guard let engine, isEngineRunning else { return }

        let scale = clampedIntensityScale()
        let snapIntensity = clampUnit((0.35 + clamped * 0.65) * scale)
        let snapSharpness = clampUnit(0.45 + clamped * 0.35)

        let snapEvent = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: snapIntensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: snapSharpness)
            ],
            relativeTime: 0
        )

        let tailDuration = max(0.12, settleDuration * 0.75)
        let tailEvent = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: clampUnit(0.40 * clamped * scale)),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.25)
            ],
            relativeTime: 0.015,
            duration: tailDuration
        )

        let decayCurve = CHHapticParameterCurve(
            parameterID: .hapticIntensityControl,
            controlPoints: [
                CHHapticParameterCurve.ControlPoint(relativeTime: 0.0, value: 1.0),
                CHHapticParameterCurve.ControlPoint(relativeTime: tailDuration * 0.35, value: 0.32),
                CHHapticParameterCurve.ControlPoint(relativeTime: tailDuration, value: 0.0)
            ],
            relativeTime: 0.015
        )

        do {
            let pattern = try CHHapticPattern(events: [snapEvent, tailEvent], parameterCurves: [decayCurve])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Silent fallback when playback fails.
        }
        #endif
    }

    public func playBounceLanding(impactVelocity: CGFloat, bounceCount: Int = 2) {
        let policy = currentPolicy
        guard policy != .disabled else { return }

        let clampedBounceCount = max(1, min(bounceCount, 4))
        let normalizedVelocity = Float(min(max(abs(impactVelocity) / 1400.0, 0.2), 1.0))

        #if os(macOS) && canImport(AppKit)
        performMacHaptic(.generic)
        #elseif os(iOS) && canImport(CoreHaptics) && !targetEnvironment(simulator)
        if policy == .reduced {
            playTransient(intensity: 0.35 * normalizedVelocity, sharpness: 0.30)
            return
        }

        prepareIfNeeded()
        guard let engine, isEngineRunning else { return }

        let scale = clampedIntensityScale()
        let baseIntensity = clampUnit(normalizedVelocity * 0.85 * scale)
        var events: [CHHapticEvent] = []
        var offset: TimeInterval = 0

        for index in 0..<clampedBounceCount {
            let decayFactor = pow(0.42, Float(index))
            let intensity = clampUnit(baseIntensity * decayFactor)
            let sharpness = clampUnit(0.32 - (Float(index) * 0.06))

            events.append(
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
                    ],
                    relativeTime: offset
                )
            )
            offset += max(0.06, 0.11 * pow(0.72, Double(index)))
        }

        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Silent fallback when playback fails.
        }
        #endif
    }

    public func playMetaballSplit() {
        let policy = currentPolicy
        guard policy != .disabled else { return }

        #if os(macOS) && canImport(AppKit)
        performMacHaptic(.levelChange)
        #else
        if policy == .reduced {
            playTransient(intensity: 0.38, sharpness: 0.55)
        } else {
            playTransient(intensity: 0.72, sharpness: 0.78)
        }
        #endif
    }

    public func playMetaballMerge() {
        let policy = currentPolicy
        guard policy != .disabled else { return }

        #if os(macOS) && canImport(AppKit)
        performMacHaptic(.alignment)
        #elseif os(iOS) && canImport(CoreHaptics) && !targetEnvironment(simulator)
        if policy == .reduced {
            playTransient(intensity: 0.35, sharpness: 0.30)
            return
        }

        prepareIfNeeded()
        guard let engine, isEngineRunning else { return }

        let scale = clampedIntensityScale()
        let pullEvent = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: clampUnit(0.22 * scale)),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.20)
            ],
            relativeTime: 0,
            duration: 0.03
        )
        let mergeEvent = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: clampUnit(0.62 * scale)),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.35)
            ],
            relativeTime: 0.03
        )

        do {
            let pattern = try CHHapticPattern(events: [pullEvent, mergeEvent], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Silent fallback when playback fails.
        }
        #endif
    }

    public func playOrbImpact() {
        let policy = currentPolicy
        guard policy != .disabled else { return }

        #if os(macOS) && canImport(AppKit)
        guard consumeTransientSlot() else { return }
        performMacHaptic(.alignment)
        #else
        if policy == .reduced {
            playTransient(intensity: 0.40, sharpness: 0.55)
        } else {
            playTransient(intensity: 0.80, sharpness: 0.85)
        }
        #endif
    }

    public func playErrorShake() {
        let policy = currentPolicy
        guard policy != .disabled else { return }

        #if os(macOS) && canImport(AppKit)
        performMacHaptic(.generic)
        #elseif os(iOS) && canImport(CoreHaptics) && !targetEnvironment(simulator)
        if policy == .reduced {
            playTransient(intensity: 0.45, sharpness: 0.50)
            return
        }

        prepareIfNeeded()
        guard let engine, isEngineRunning else { return }

        let scale = clampedIntensityScale()
        let pulses: [(time: TimeInterval, intensity: Float, sharpness: Float)] = [
            (0.000, 0.85, 0.75),
            (0.065, 0.60, 0.65),
            (0.130, 0.38, 0.50)
        ]

        let events = pulses.map { pulse in
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: clampUnit(pulse.intensity * scale)),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: clampUnit(pulse.sharpness))
                ],
                relativeTime: pulse.time
            )
        }

        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Silent fallback when playback fails.
        }
        #endif
    }

    public func playTransient(intensity: Float, sharpness: Float) {
        guard currentPolicy != .disabled else { return }
        guard consumeTransientSlot() else { return }

        #if os(macOS) && canImport(AppKit)
        performMacHaptic(.generic)
        #elseif os(iOS) && canImport(CoreHaptics) && !targetEnvironment(simulator)
        prepareIfNeeded()
        guard let engine, isEngineRunning else { return }

        let scaledIntensity = clampUnit(intensity * clampedIntensityScale())
        let clampedSharpness = clampUnit(sharpness)

        let event = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: scaledIntensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: clampedSharpness)
            ],
            relativeTime: 0
        )

        do {
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Silent fallback when playback fails.
        }
        #endif
    }

    private func consumeTransientSlot() -> Bool {
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastTransientTime >= minimumTransientInterval else {
            return false
        }
        lastTransientTime = now
        return true
    }

    private func clampedIntensityScale() -> Float {
        min(max(intensityScale, 0), 1)
    }

    private func clampUnit(_ value: Float) -> Float {
        min(max(value, 0), 1)
    }

    #if os(macOS) && canImport(AppKit)
    private func performMacHaptic(_ pattern: NSHapticFeedbackManager.FeedbackPattern) {
        NSHapticFeedbackManager.defaultPerformer.perform(pattern, performanceTime: .now)
    }
    #endif

    #if os(iOS) && canImport(CoreHaptics) && !targetEnvironment(simulator)
    private func buildEngine() {
        do {
            let newEngine = try CHHapticEngine()
            newEngine.playsHapticsOnly = true
            newEngine.isAutoShutdownEnabled = true

            newEngine.stoppedHandler = { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.handleEngineStopped()
                }
            }

            newEngine.resetHandler = { [weak self] in
                Task { @MainActor [weak self] in
                    self?.handleEngineReset()
                }
            }

            engine = newEngine
        } catch {
            engine = nil
            isEngineRunning = false
        }
    }

    private func handleEngineStopped() {
        isEngineRunning = false
        continuousPlayer = nil
    }

    private func handleEngineReset() {
        isEngineRunning = false
        continuousPlayer = nil
        startEngineIfNeeded()
    }

    private func startEngineIfNeeded() {
        guard let engine, !isEngineRunning else { return }
        do {
            try engine.start()
            isEngineRunning = true
        } catch {
            isEngineRunning = false
        }
    }

    private func createAndStartContinuousPlayer(on engine: CHHapticEngine) {
        let baseEvent = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.0)
            ],
            relativeTime: 0,
            duration: 30.0
        )

        do {
            let pattern = try CHHapticPattern(events: [baseEvent], parameters: [])
            let player = try engine.makeAdvancedPlayer(with: pattern)
            player.loopEnabled = true
            try player.start(atTime: CHHapticTimeImmediate)
            continuousPlayer = player
        } catch {
            continuousPlayer = nil
        }
    }
    #endif
}

private struct ElasticHapticsEnabledKey: EnvironmentKey {
    static let defaultValue: Bool = true
}

extension EnvironmentValues {
    public var elasticHapticsEnabled: Bool {
        get { self[ElasticHapticsEnabledKey.self] }
        set { self[ElasticHapticsEnabledKey.self] = newValue }
    }
}

extension View {
    public func elasticHapticsEnabled(_ enabled: Bool) -> some View {
        environment(\.elasticHapticsEnabled, enabled)
    }
}
