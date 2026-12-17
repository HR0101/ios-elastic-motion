// @elastic-layer: Layer 1 (Animation)
// @platforms: iOS 17+, macOS 14+
// @keywords: CustomAnimation, asymmetric, spring, initialVelocity, interruptible

import ElasticMotionCore
import SwiftUI

private struct CarriedVelocityKey: AnimationStateKey {
    static let defaultValue: Double = 0
}

/// Asymmetric spring `CustomAnimation` with velocity inheritance and interruptible merging.
public struct AsymmetricElasticAnimation: CustomAnimation, Sendable {
    public var tensionSpring: Spring
    public var compressionSpring: Spring
    public var initialVelocity: Double

    public init(
        tensionSpring: Spring,
        compressionSpring: Spring,
        initialVelocity: Double = 0
    ) {
        self.tensionSpring = tensionSpring
        self.compressionSpring = compressionSpring
        self.initialVelocity = Self.clampVelocity(initialVelocity)
    }

    public init(
        spec: ElasticSpringSpec,
        initialVelocity: Double = 0
    ) {
        let baseDuration = max(0.05, spec.duration)
        let baseBounce = min(max(spec.bounce, -0.5), 0.85)
        let compressionDuration = max(0.05, baseDuration * 0.82)
        let compressionBounce = min(max(baseBounce * 0.70, -0.5), 0.85)

        self.tensionSpring = Spring(duration: baseDuration, bounce: baseBounce)
        self.compressionSpring = Spring(duration: compressionDuration, bounce: compressionBounce)
        self.initialVelocity = Self.clampVelocity(initialVelocity)
    }

    public func animate<V: VectorArithmetic>(
        value: V,
        time: TimeInterval,
        context: inout AnimationContext<V>
    ) -> V? {
        let magnitude = sqrt(value.magnitudeSquared)
        guard magnitude > 1e-9, magnitude.isFinite else {
            return nil
        }

        let carried = context.state[CarriedVelocityKey.self]
        let effectiveVelocity = Self.clampVelocity(carried != 0 ? carried : initialVelocity)
        let sample = evaluate(time: max(0, time), initialVelocity: effectiveVelocity)
        if sample.isSettled {
            return nil
        }
        return value.scaled(by: sample.position)
    }

    public func velocity<V: VectorArithmetic>(
        value: V,
        time: TimeInterval,
        context: AnimationContext<V>
    ) -> V? {
        let magnitude = sqrt(value.magnitudeSquared)
        guard magnitude > 1e-9, magnitude.isFinite else {
            return nil
        }

        let carried = context.state[CarriedVelocityKey.self]
        let effectiveVelocity = Self.clampVelocity(carried != 0 ? carried : initialVelocity)
        let sample = evaluate(time: max(0, time), initialVelocity: effectiveVelocity)
        if sample.isSettled {
            return nil
        }
        return value.scaled(by: sample.velocity)
    }

    public func shouldMerge<V: VectorArithmetic>(
        previous: Animation,
        value: V,
        time: TimeInterval,
        context: inout AnimationContext<V>
    ) -> Bool {
        let magnitude = sqrt(value.magnitudeSquared)
        guard magnitude > 1e-9, magnitude.isFinite else {
            return false
        }

        let previousVelocity = evaluate(
            time: max(0, time),
            initialVelocity: Self.clampVelocity(initialVelocity)
        ).velocity

        if previousVelocity.isFinite {
            context.state[CarriedVelocityKey.self] = Self.clampVelocity(previousVelocity)
            return true
        }
        return false
    }

    private struct Sample {
        let position: Double
        let velocity: Double
        let isSettled: Bool
    }

    private func evaluate(time: TimeInterval, initialVelocity: Double) -> Sample {
        let tensionPos = tensionSpring.value(target: 1.0, initialVelocity: initialVelocity, time: time)
        let tensionVel = tensionSpring.velocity(target: 1.0, initialVelocity: initialVelocity, time: time)

        let useCompression = tensionPos > 1.0 || tensionVel < 0
        let pos: Double
        let vel: Double

        if useCompression {
            let compPos = compressionSpring.value(target: 1.0, initialVelocity: initialVelocity, time: time)
            let compVel = compressionSpring.velocity(target: 1.0, initialVelocity: initialVelocity, time: time)
            pos = 0.5 * (tensionPos + compPos)
            vel = 0.5 * (tensionVel + compVel)
        } else {
            pos = tensionPos
            vel = tensionVel
        }

        let maxSettling = max(tensionSpring.settlingDuration, compressionSpring.settlingDuration, 0.1)
        let isSettled = (time >= maxSettling) || (abs(1.0 - pos) < 0.0005 && abs(vel) < 0.001)
        return Sample(position: pos, velocity: vel, isSettled: isSettled)
    }

    private static func clampVelocity(_ velocity: Double) -> Double {
        guard velocity.isFinite else { return 0 }
        return min(max(velocity, -25.0), 25.0)
    }
}

public extension Animation {
    static var elastic: Animation {
        Animation(AsymmetricElasticAnimation(spec: ElasticSpringSpec.spec(for: .standard)))
    }

    static func elastic(
        _ spec: ElasticSpringSpec,
        initialVelocity: Double = 0
    ) -> Animation {
        Animation(AsymmetricElasticAnimation(spec: spec, initialVelocity: initialVelocity))
    }

    static func elastic(
        intensity: MotionIntensity,
        initialVelocity: Double = 0
    ) -> Animation {
        Animation(
            AsymmetricElasticAnimation(
                spec: ElasticSpringSpec.spec(for: intensity),
                initialVelocity: initialVelocity
            )
        )
    }
}
