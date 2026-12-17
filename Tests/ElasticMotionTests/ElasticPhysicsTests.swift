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

    @Test("layoutDirectionSign inverts horizontal gestures cleanly for RTL")
    func layoutDirectionSignInvertsHorizontalGestures() {
        let ltrSign = ElasticMath.layoutDirectionSign(isRightToLeft: false)
        let rtlSign = ElasticMath.layoutDirectionSign(isRightToLeft: true)

        #expect(ltrSign == 1.0)
        #expect(rtlSign == -1.0)

        let positiveDrag: CGFloat = 48.0
        let negativeDrag: CGFloat = -32.0

        #expect(positiveDrag * ltrSign == 48.0)
        #expect(positiveDrag * rtlSign == -48.0)
        #expect(negativeDrag * ltrSign == -32.0)
        #expect(negativeDrag * rtlSign == 32.0)
    }

    @Test("snappedDetent selects closest detent and rejects invalid inputs")
    func snappedDetentSelectsClosestAndHandlesInvalidInputs() {
        let detents: [Double] = [0.0, 0.25, 0.5, 1.0]

        #expect(ElasticMath.snappedDetent(for: 0.25, detents: detents, radius: 0.1) == 0.25)
        #expect(ElasticMath.snappedDetent(for: 0.4, detents: detents, radius: 0.2) == 0.5)
        #expect(ElasticMath.snappedDetent(for: 0.3, detents: detents, radius: 0.25) == 0.25)
        #expect(ElasticMath.snappedDetent(for: 0.75, detents: detents, radius: 0.1) == nil)

        #expect(ElasticMath.snappedDetent(for: .nan, detents: detents, radius: 0.2) == nil)
        #expect(ElasticMath.snappedDetent(for: .infinity, detents: detents, radius: 0.2) == nil)
        #expect(ElasticMath.snappedDetent(for: -.infinity, detents: detents, radius: 0.2) == nil)
        #expect(ElasticMath.snappedDetent(for: 0.25, detents: detents, radius: 0.0) == nil)
        #expect(ElasticMath.snappedDetent(for: 0.25, detents: detents, radius: -0.1) == nil)
        #expect(ElasticMath.snappedDetent(for: 0.25, detents: detents, radius: .nan) == nil)
        #expect(ElasticMath.snappedDetent(for: 0.25, detents: detents, radius: .infinity) == nil)
        #expect(ElasticMath.snappedDetent(for: 0.25, detents: [], radius: 0.2) == nil)
        #expect(ElasticMath.snappedDetent(for: 0.25, detents: [.nan, .infinity, -.infinity], radius: 0.5) == nil)
    }

    @Test("rubberBand satisfies odd symmetry, strict monotonicity, and asymptotic bound")
    func rubberBandSymmetryAndStrictMonotonicity() {
        let limit: CGFloat = 120.0
        let positiveSamples: [CGFloat] = [0.0, 1.0, 12.5, 50.0, 150.0, 600.0, 5_000.0, 1_000_000.0]

        for x in positiveSamples {
            let pos = ElasticMath.rubberBand(x, limit: limit)
            let neg = ElasticMath.rubberBand(-x, limit: limit)

            #expect(pos.isFinite)
            #expect(neg.isFinite)
            #expect(abs(pos + neg) < 1e-9)
            #expect(abs(pos) < limit)
            #expect(abs(neg) < limit)
        }

        for index in 0..<(positiveSamples.count - 1) {
            let lower = ElasticMath.rubberBand(positiveSamples[index], limit: limit)
            let upper = ElasticMath.rubberBand(positiveSamples[index + 1], limit: limit)
            #expect(lower < upper)
        }
    }

    @Test("quadBezierPoint hits exact endpoints, midpoint, and safely falls back on non-finite inputs")
    func quadBezierEndpointsAndInvalidFallback() {
        let p0 = CGPoint(x: 10.0, y: 20.0)
        let control = CGPoint(x: 50.0, y: 120.0)
        let p1 = CGPoint(x: 110.0, y: 40.0)

        let start = ElasticMath.quadBezierPoint(t: 0.0, p0: p0, control: control, p1: p1)
        let end = ElasticMath.quadBezierPoint(t: 1.0, p0: p0, control: control, p1: p1)
        let mid = ElasticMath.quadBezierPoint(t: 0.5, p0: p0, control: control, p1: p1)

        let expectedMid = CGPoint(
            x: 0.25 * p0.x + 0.5 * control.x + 0.25 * p1.x,
            y: 0.25 * p0.y + 0.5 * control.y + 0.25 * p1.y
        )

        #expect(abs(start.x - p0.x) < 1e-9)
        #expect(abs(start.y - p0.y) < 1e-9)
        #expect(abs(end.x - p1.x) < 1e-9)
        #expect(abs(end.y - p1.y) < 1e-9)
        #expect(abs(mid.x - expectedMid.x) < 1e-9)
        #expect(abs(mid.y - expectedMid.y) < 1e-9)

        let invalidResults: [CGPoint] = [
            ElasticMath.quadBezierPoint(t: .nan, p0: p0, control: control, p1: p1),
            ElasticMath.quadBezierPoint(t: .infinity, p0: p0, control: control, p1: p1),
            ElasticMath.quadBezierPoint(t: -.infinity, p0: p0, control: control, p1: p1),
            ElasticMath.quadBezierPoint(t: 0.5, p0: CGPoint(x: CGFloat.nan, y: 0), control: control, p1: p1),
            ElasticMath.quadBezierPoint(t: 0.5, p0: p0, control: CGPoint(x: CGFloat.infinity, y: -CGFloat.infinity), p1: p1),
            ElasticMath.quadBezierPoint(t: 0.5, p0: p0, control: control, p1: CGPoint(x: 0, y: CGFloat.nan))
        ]

        for point in invalidResults {
            #expect(point.x.isFinite)
            #expect(point.y.isFinite)
        }
    }

    @Test("particleSolver converges deterministically from negative offsets and high velocity")
    func particleSolverConvergesFromNegativeAndHighSpeedOffsets() {
        let dt: TimeInterval = 1.0 / 120.0
        let target = CGPoint.zero
        let initialPosition = CGPoint(x: -320.0, y: -240.0)
        let initialVelocity = CGVector(dx: -4_800.0, dy: 5_200.0)

        func runSimulation() -> ElasticParticleState {
            var solver = ElasticParticleSolver(stiffness: 260, damping: 24)
            var state = ElasticParticleState(position: initialPosition, velocity: initialVelocity)
            for _ in 0..<600 {
                _ = solver.step(state: &state, target: target, deltaTime: dt)
                #expect(state.position.x.isFinite)
                #expect(state.position.y.isFinite)
                #expect(state.velocity.dx.isFinite)
                #expect(state.velocity.dy.isFinite)
            }
            return state
        }

        let firstRun = runSimulation()
        let secondRun = runSimulation()

        #expect(abs(firstRun.position.x - target.x) < 1.0)
        #expect(abs(firstRun.position.y - target.y) < 1.0)
        #expect(abs(firstRun.velocity.dx) < 1.0)
        #expect(abs(firstRun.velocity.dy) < 1.0)
        #expect(firstRun.position == secondRun.position)
        #expect(firstRun.velocity == secondRun.velocity)
    }

    @Test("continuousSpringState handles mid-flight retargeting smoothly")
    func continuousSpringStateHandlesMidFlightRetargeting() {
        let dt: Double = 1.0 / 120.0
        var spring = ContinuousSpringState(value: 0.0, velocity: 0.0, target: 1.0)

        for _ in 0..<15 {
            _ = spring.step(dt: dt, stiffness: 280, damping: 22)
            #expect(spring.value.isFinite)
            #expect(spring.velocity.isFinite)
        }

        let valueAtRetarget = spring.value
        #expect(valueAtRetarget > 0.0)
        #expect(valueAtRetarget < 1.0)

        spring.target = -0.5

        var previousValue = valueAtRetarget
        for stepIndex in 0..<600 {
            _ = spring.step(dt: dt, stiffness: 280, damping: 22)
            #expect(spring.value.isFinite)
            #expect(spring.velocity.isFinite)

            if stepIndex == 0 {
                #expect(abs(spring.value - previousValue) < 0.25)
            }
            previousValue = spring.value
        }

        #expect(abs(spring.value - (-0.5)) < 1e-3)
        #expect(abs(spring.velocity) < 1e-2)
    }
}
