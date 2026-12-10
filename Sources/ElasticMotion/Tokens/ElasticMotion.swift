// @elastic-layer: Layer 0/1 (Tokens)
// @platforms: iOS 17+, macOS 14+
// @keywords: ElasticMotion, animation, tokens, presets, reduceMotion

@_exported import ElasticMotionCore
import SwiftUI

/// SwiftUI animation presets derived from platform-agnostic `ElasticSpringSpec` tokens.
public enum ElasticMotion: Sendable {
    /// Converts a spring specification into a SwiftUI `Animation`, falling back to
    /// a brief ease-out curve when Reduce Motion is enabled.
    public static func animation(_ spec: ElasticSpringSpec, reduceMotion: Bool = false) -> Animation {
        if reduceMotion {
            return .easeOut(duration: 0.18)
        }
        return .spring(response: spec.response, dampingFraction: spec.dampingFraction)
    }

    /// Converts a spring specification scaled by `MotionIntensity` and optional `initialVelocity`
    /// into an interruptible asymmetric elastic animation.
    public static func animation(
        _ spec: ElasticSpringSpec,
        intensity: MotionIntensity,
        initialVelocity: Double = 0,
        reduceMotion: Bool = false
    ) -> Animation {
        if reduceMotion {
            return .easeOut(duration: 0.18)
        }
        let scaled = spec.scaled(for: intensity)
        return Animation.elastic(scaled, initialVelocity: initialVelocity)
    }

    public static let elasticArchOpen: Animation = animation(.elasticArchOpen)
    public static let liquidOpen: Animation = animation(.liquidOpen)
    public static let liquidClose: Animation = animation(.liquidClose)
    public static let iconSpin: Animation = animation(.iconSpin)
    public static let pillExpand: Animation = animation(.pillExpand)

    public static let squishPress: Animation = animation(.squishPress)
    public static let squishRelease: Animation = animation(.squishRelease)
    public static let elasticTab: Animation = animation(.elasticTab)
    public static let elasticTabFast: Animation = animation(.elasticTabFast)
    public static let elasticTabSlow: Animation = animation(.elasticTabSlow)

    public static let jellyPop: Animation = animation(.jellyPop)
    public static let rubberSnap: Animation = animation(.rubberSnap)
    public static let sparkleBurst: Animation = animation(.sparkleBurst)
    public static let toastOpen: Animation = animation(.toastOpen)
    public static let toastClose: Animation = animation(.toastClose)
    public static let snappyElastic: Animation = animation(.snappyElastic)

    public static let microFade: Animation = .easeOut(duration: 0.16)
}
