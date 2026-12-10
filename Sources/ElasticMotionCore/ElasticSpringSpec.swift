// @elastic-layer: Layer 0 (Core)
// @platforms: iOS 17+, macOS 14+
// @keywords: spring, duration, bounce, response, damping, settlingDuration

import Foundation

/// Pure physics specification for a damped spring animation.
public struct ElasticSpringSpec: Sendable, Hashable {
    public let response: Double
    public let dampingFraction: Double

    public init(response: Double, dampingFraction: Double) {
        self.response = response.isFinite ? max(response, 0.05) : 0.36
        self.dampingFraction = dampingFraction.isFinite ? max(0.15, min(1.5, dampingFraction)) : 0.72
    }

    /// Initializes a spring specification using iOS 17+ style `duration` and `bounce`.
    public init(duration: Double, bounce: Double) {
        let safeDuration = duration.isFinite ? max(duration, 0.05) : 0.36
        let safeBounce = bounce.isFinite ? min(max(bounce, -0.5), 0.85) : 0.0
        let safeDamping = max(0.15, min(1.5, 1.0 - safeBounce))
        self.init(response: safeDuration, dampingFraction: safeDamping)
    }

    public var duration: Double {
        response
    }

    public var bounce: Double {
        max(-0.5, min(0.85, 1.0 - dampingFraction))
    }

    public var naturalFrequency: Double {
        2.0 * .pi / max(response, 0.05)
    }

    /// Scales response and damping according to the requested `MotionIntensity`.
    public func scaled(for intensity: MotionIntensity) -> ElasticSpringSpec {
        let scaledResponse = max(0.05, response * intensity.responseScale)
        let scaledDamping = max(0.15, min(1.5, dampingFraction + intensity.dampingBoost))
        return ElasticSpringSpec(response: scaledResponse, dampingFraction: scaledDamping)
    }

    /// Estimates the settling duration in seconds for a unit displacement with optional initial velocity.
    public func estimatedSettlingDuration(initialVelocity: Double = 0) -> TimeInterval {
        let omega0 = naturalFrequency
        let zeta = max(0.15, dampingFraction.isFinite ? dampingFraction : 0.8)
        let safeVelocity = initialVelocity.isFinite ? abs(initialVelocity) : 0.0
        let normalizedAmplitude = hypot(1.0, safeVelocity / omega0)
        let epsilon = 0.001
        let logTerm = log(max(normalizedAmplitude / epsilon, 1.0))

        let decayRate: Double
        if zeta <= 1.0 {
            decayRate = zeta * omega0
        } else {
            let root = sqrt(max(zeta * zeta - 1.0, 0.0))
            decayRate = max(omega0 * (zeta - root), 0.01)
        }

        let estimated = logTerm / max(decayRate, 0.01)
        guard estimated.isFinite else { return 0.5 }
        return min(max(estimated, 0.05), 10.0)
    }

    /// Returns a general-purpose spring preset tuned for the given `MotionIntensity`.
    public static func spec(for intensity: MotionIntensity) -> ElasticSpringSpec {
        ElasticSpringSpec.snappyElastic.scaled(for: intensity)
    }

    // MARK: - Modern Duration/Bounce Presets

    public static let snappyElastic = ElasticSpringSpec(duration: 0.36, bounce: 0.32)
    public static let viscousRubber = ElasticSpringSpec(duration: 0.58, bounce: 0.22)
    public static let underdampedPop = ElasticSpringSpec(duration: 0.44, bounce: 0.48)

    // MARK: - Sheet and Liquid Motion Presets

    public static let elasticArchOpen = ElasticSpringSpec(response: 0.45, dampingFraction: 0.52)
    public static let liquidOpen = ElasticSpringSpec(response: 0.45, dampingFraction: 0.50)
    public static let liquidClose = ElasticSpringSpec(response: 0.30, dampingFraction: 0.92)
    public static let iconSpin = ElasticSpringSpec(response: 0.28, dampingFraction: 0.72)
    public static let pillExpand = ElasticSpringSpec(response: 0.42, dampingFraction: 0.68)

    // MARK: - Interactive Component Presets

    public static let squishPress = ElasticSpringSpec(response: 0.22, dampingFraction: 0.78)
    public static let squishRelease = ElasticSpringSpec(response: 0.36, dampingFraction: 0.45)
    public static let elasticTab = ElasticSpringSpec(response: 0.40, dampingFraction: 0.62)
    public static let elasticTabFast = ElasticSpringSpec(response: 0.28, dampingFraction: 0.56)
    public static let elasticTabSlow = ElasticSpringSpec(response: 0.44, dampingFraction: 0.64)
    public static let jellyPop = ElasticSpringSpec(response: 0.46, dampingFraction: 0.52)
    public static let rubberSnap = ElasticSpringSpec(response: 0.44, dampingFraction: 0.48)
    public static let sparkleBurst = ElasticSpringSpec(response: 0.48, dampingFraction: 0.55)
    public static let toastOpen = ElasticSpringSpec(response: 0.42, dampingFraction: 0.52)
    public static let toastClose = ElasticSpringSpec(response: 0.28, dampingFraction: 0.92)
}

/// Asymmetric spring pair encoding low-damping open/rebound and high-damping close/compress behavior.
public struct ElasticSpringPair: Sendable, Hashable {
    public let open: ElasticSpringSpec
    public let close: ElasticSpringSpec

    public init(open: ElasticSpringSpec, close: ElasticSpringSpec) {
        self.open = open
        self.close = close
    }

    public static let liquid = ElasticSpringPair(open: .liquidOpen, close: .liquidClose)
    public static let toast = ElasticSpringPair(open: .toastOpen, close: .toastClose)
    public static let squish = ElasticSpringPair(open: .squishRelease, close: .squishPress)
}
