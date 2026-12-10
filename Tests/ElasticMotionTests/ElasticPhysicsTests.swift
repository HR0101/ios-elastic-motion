import CoreGraphics
import ElasticMotionCore
import Testing

@Suite("ElasticPhysicsTests")
struct ElasticPhysicsTests {
    @Test("MotionIntensity scales response, damping, and amplitude monotonically")
    func motionIntensityScaling() {
        let base = ElasticSpringSpec.snappyElastic
        let subtle = base.scaled(for: .subtle)
        let standard = base.scaled(for: .standard)
        let expressive = base.scaled(for: .expressive)

        #expect(subtle.response < standard.response)
        #expect(standard.response < expressive.response)
        #expect(subtle.dampingFraction > standard.dampingFraction)
        #expect(standard.dampingFraction > expressive.dampingFraction)
        #expect(MotionIntensity.subtle.amplitudeScale < MotionIntensity.standard.amplitudeScale)
        #expect(MotionIntensity.standard.amplitudeScale < MotionIntensity.expressive.amplitudeScale)
    }

    @Test("ElasticSpringSpec duration and bounce initializer clamps unsafe values")
    func durationBounceClamping() {
        let clampedLow = ElasticSpringSpec(duration: -1.0, bounce: -2.0)
        #expect(clampedLow.duration >= 0.05)
        #expect(clampedLow.bounce >= -0.5)

        let clampedHigh = ElasticSpringSpec(duration: .nan, bounce: 5.0)
        #expect(clampedHigh.duration.isFinite)
        #expect(clampedHigh.bounce <= 0.85)

        let settling = ElasticSpringSpec.snappyElastic.estimatedSettlingDuration(initialVelocity: 8.0)
        #expect(settling.isFinite)
        #expect(settling >= 0.05 && settling <= 10.0)
    }

    @Test("SquashStretch preserves area and handles zero or non-finite velocity")
    func squashStretchAreaPreservation() {
        let moving = ElasticMath.squashStretch(velocity: CGSize(width: 1200, height: 400))
        #expect(moving.parallelScale > 1.0)
        #expect(moving.perpendicularScale < 1.0)
        #expect(abs((moving.parallelScale * moving.perpendicularScale) - 1.0) < 1e-5)

        let resting = ElasticMath.squashStretch(velocity: .zero)
        #expect(resting.parallelScale == 1.0)
        #expect(resting.perpendicularScale == 1.0)

        let invalid = ElasticMath.squashStretch(velocity: CGSize(width: CGFloat.nan, height: CGFloat.infinity))
        #expect(invalid.parallelScale == 1.0)
        #expect(invalid.perpendicularScale == 1.0)
    }

    @Test("normalizedTension stays within unit interval for all inputs")
    func normalizedTensionBounds() {
        #expect(ElasticMath.normalizedTension(0, limit: 100) == 0)
        #expect(ElasticMath.normalizedTension(50, limit: 100) == 0.5)
        #expect(ElasticMath.normalizedTension(-200, limit: 100) == 1.0)
        #expect(ElasticMath.normalizedTension(.nan, limit: 100) == 0)
        #expect(ElasticMath.normalizedTension(40, limit: 0) == 0)
    }

    @Test("ElasticVelocityFilter smooths spikes and ignores non-finite input")
    func velocityFilterSmoothing() {
        var filter = ElasticVelocityFilter(smoothingFactor: 0.5)
        let first = filter.update(velocity: CGSize(width: 100, height: -200))
        #expect(first.width == 50)
        #expect(first.height == -100)

        let ignored = filter.update(velocity: CGSize(width: CGFloat.nan, height: 100))
        #expect(ignored == first)

        filter.reset()
        #expect(filter.current == .zero)
    }

    @Test("ElasticParticleSolver converges deterministically and clamps large deltaTime")
    func particleSolverConvergence() {
        var solver = ElasticParticleSolver(stiffness: 260, damping: 24)
        var state = ElasticParticleState(position: .zero, velocity: CGVector(dx: 120, dy: -80))
        let target = CGPoint(x: 100, y: 50)

        var stillMoving = true
        for _ in 0..<240 {
            stillMoving = solver.step(state: &state, target: target, deltaTime: 1.0 / 60.0)
            if !stillMoving { break }
        }

        #expect(!stillMoving)
        #expect(state.position == target)
        #expect(state.velocity == .zero)

        // Large deltaTime must not diverge.
        var spikeState = ElasticParticleState(position: .zero)
        _ = solver.step(state: &spikeState, target: target, deltaTime: 5.0)
        #expect(spikeState.position.x.isFinite && spikeState.position.y.isFinite)
    }

    @Test("ContinuousSpringState converges to retargeted value without divergence")
    func continuousSpringRetargeting() {
        var spring = ContinuousSpringState(value: 0, velocity: 10, target: 1.0)
        for _ in 0..<180 {
            if !spring.step(dt: 1.0 / 60.0, stiffness: 280, damping: 22) {
                break
            }
        }
        #expect(abs(spring.value - 1.0) < 0.001)
    }

    @Test("OS 27: ElasticSpringSpec scaling across all presets and intensities stays bounded and finite")
    func springSpecScalingAcrossIntensitiesRemainsBoundedAndFinite() {
        let baseSpecs: [ElasticSpringSpec] = [
            .snappyElastic,
            .viscousRubber,
            .underdampedPop,
            .elasticArchOpen,
            .liquidOpen,
            .liquidClose
        ]
        let intensities: [MotionIntensity] = [.subtle, .standard, .expressive]

        for base in baseSpecs {
            for intensity in intensities {
                let scaled = base.scaled(for: intensity)
                #expect(scaled.response.isFinite && scaled.response > 0.0 && scaled.response <= 2.0)
                #expect(scaled.dampingFraction.isFinite && scaled.dampingFraction > 0.0 && scaled.dampingFraction <= 1.5)
            }
            #expect(base.scaled(for: .subtle).dampingFraction >= base.scaled(for: .expressive).dampingFraction)
        }
    }

    @Test("OS 27: ElasticMath.rubberBand and squashStretch handle compact and invalid viewport bounds safely")
    func rubberBandAndSquashStretchHandleCompactResizableViewportBoundsSafely() {
        let offsets: [CGFloat] = [0, -120, 120, .nan, .infinity, -.infinity]
        let limits: [CGFloat] = [0, -50, 1, 160, .nan, .infinity]

        for offset in offsets {
            for limit in limits {
                let banded = ElasticMath.rubberBand(offset, limit: limit)
                #expect(banded.isFinite)
                if limit.isFinite && limit > 0 && offset.isFinite {
                    #expect(abs(banded) <= limit)
                }
            }
        }

        let edgeVelocities: [CGSize] = [
            .zero,
            CGSize(width: -1200, height: 1200),
            CGSize(width: CGFloat.nan, height: 0),
            CGSize(width: 0, height: CGFloat.nan),
            CGSize(width: CGFloat.infinity, height: -CGFloat.infinity)
        ]

        for velocity in edgeVelocities {
            let result = ElasticMath.squashStretch(velocity: velocity)
            #expect(result.parallelScale.isFinite && result.parallelScale > 0)
            #expect(result.perpendicularScale.isFinite && result.perpendicularScale > 0)
        }
    }

    @Test("OS 27: ElasticMath.sanitizedRect and sanitizedPoint reject null, infinite, and NaN resize geometry")
    func sanitizedRectAndPointRejectInvalidWindowResizeGeometry() {
        let invalidRects: [CGRect] = [
            .null,
            .infinite,
            CGRect(x: CGFloat.nan, y: 10, width: 320, height: 640),
            CGRect(x: 0, y: CGFloat.infinity, width: 320, height: 640),
            CGRect(x: 0, y: 0, width: CGFloat.nan, height: 480)
        ]

        for rect in invalidRects {
            #expect(ElasticMath.sanitizedRect(rect) == nil)
        }

        let validRect = CGRect(x: 16, y: 44, width: 393, height: 852)
        #expect(ElasticMath.sanitizedRect(validRect) == validRect)

        let invalidPoints: [CGPoint] = [
            CGPoint(x: CGFloat.nan, y: 0),
            CGPoint(x: 0, y: CGFloat.nan),
            CGPoint(x: CGFloat.infinity, y: -CGFloat.infinity)
        ]

        for point in invalidPoints {
            #expect(ElasticMath.sanitizedPoint(point) == nil)
        }

        let validPoint = CGPoint(x: 196.5, y: 426.0)
        #expect(ElasticMath.sanitizedPoint(validPoint) == validPoint)
    }
}
