// @elastic-layer: Layer 0 (Core)
// @platforms: iOS 17+, macOS 14+
// @keywords: spring, integrator, continuous, interruptible, simulation

import Foundation

/// 1D continuous spring-damper integrator preserving velocity across target retargeting.
public struct ContinuousSpringState: Sendable, Equatable {
    public var value: Double
    public var velocity: Double
    public var target: Double

    public init(value: Double = 0, velocity: Double = 0, target: Double = 0) {
        self.value = value.isFinite ? value : 0
        self.velocity = velocity.isFinite ? velocity : 0
        self.target = target.isFinite ? target : 0
    }

    @discardableResult
    public mutating func step(
        dt: Double,
        stiffness: Double = 280,
        damping: Double = 20
    ) -> Bool {
        guard target.isFinite else {
            velocity = 0
            return false
        }

        guard value.isFinite,
              velocity.isFinite,
              dt.isFinite,
              stiffness.isFinite,
              damping.isFinite else {
            value = target
            velocity = 0
            return false
        }

        let safeStiffness = max(stiffness, 1.0)
        let safeDamping = max(damping, 0.0)
        var remaining = min(max(dt, 0.0), 1.0 / 30.0)
        let maxSubStep = 1.0 / 120.0

        while remaining > 0 {
            let h = min(remaining, maxSubStep)
            let displacement = target - value
            let acceleration = safeStiffness * displacement - safeDamping * velocity
            velocity += acceleration * h
            value += velocity * h
            remaining -= h
        }

        guard value.isFinite, velocity.isFinite else {
            value = target
            velocity = 0
            return false
        }

        let isSettled = abs(target - value) < 0.0005 && abs(velocity) < 0.005
        if isSettled {
            value = target
            velocity = 0
            return false
        }

        return true
    }
}
