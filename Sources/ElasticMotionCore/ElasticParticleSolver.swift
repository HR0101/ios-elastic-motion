// @elastic-layer: Layer 0 (Core)
// @platforms: iOS 17+, macOS 14+
// @keywords: particle, solver, euler, fixedTimestep, physics, flight

import CoreGraphics
import Foundation

/// Instantaneous position and velocity state of a 2D elastic particle.
public struct ElasticParticleState: Sendable, Equatable {
    public var position: CGPoint
    public var velocity: CGVector

    public init(position: CGPoint, velocity: CGVector = .zero) {
        self.position = position
        self.velocity = velocity
    }
}

/// Deterministic fixed-substep semi-implicit Euler 2D spring-damper solver.
/// Ensures frame-rate independent motion across 60Hz, 120Hz ProMotion, and Low Power Mode.
public struct ElasticParticleSolver: Sendable {
    public let stiffness: CGFloat
    public let damping: CGFloat
    public let fixedTimeStep: TimeInterval
    private var accumulator: TimeInterval = 0

    public init(
        stiffness: CGFloat = 240,
        damping: CGFloat = 22,
        fixedTimeStep: TimeInterval = 1.0 / 120.0
    ) {
        self.stiffness = stiffness.isFinite ? max(stiffness, 1.0) : 240
        self.damping = damping.isFinite ? max(damping, 0.0) : 22
        if fixedTimeStep.isFinite, fixedTimeStep > 0 {
            self.fixedTimeStep = min(max(fixedTimeStep, 1.0 / 240.0), 1.0 / 30.0)
        } else {
            self.fixedTimeStep = 1.0 / 120.0
        }
    }

    /// Advances the particle state toward `target` by `deltaTime` seconds.
    /// Returns `true` while still moving, or `false` once settled at `target`.
    @discardableResult
    public mutating func step(
        state: inout ElasticParticleState,
        target: CGPoint,
        deltaTime: TimeInterval
    ) -> Bool {
        guard target.x.isFinite, target.y.isFinite else {
            accumulator = 0
            state.velocity = .zero
            return false
        }

        guard state.position.x.isFinite,
              state.position.y.isFinite,
              state.velocity.dx.isFinite,
              state.velocity.dy.isFinite,
              deltaTime.isFinite else {
            state.position = target
            state.velocity = .zero
            accumulator = 0
            return false
        }

        let clampedDelta = min(max(deltaTime, 0.0), 1.0 / 30.0)
        accumulator += clampedDelta

        let dt = CGFloat(fixedTimeStep)
        while accumulator >= fixedTimeStep {
            let dx = target.x - state.position.x
            let dy = target.y - state.position.y

            let ax = stiffness * dx - damping * state.velocity.dx
            let ay = stiffness * dy - damping * state.velocity.dy

            state.velocity.dx += ax * dt
            state.velocity.dy += ay * dt

            state.position.x += state.velocity.dx * dt
            state.position.y += state.velocity.dy * dt

            accumulator -= fixedTimeStep
        }

        guard state.position.x.isFinite,
              state.position.y.isFinite,
              state.velocity.dx.isFinite,
              state.velocity.dy.isFinite else {
            state.position = target
            state.velocity = .zero
            accumulator = 0
            return false
        }

        let distance = hypot(target.x - state.position.x, target.y - state.position.y)
        let speed = hypot(state.velocity.dx, state.velocity.dy)
        let isSettled = distance < 0.25 && speed < 2.0

        if isSettled {
            state.position = target
            state.velocity = .zero
            accumulator = 0
            return false
        }

        return true
    }
}
