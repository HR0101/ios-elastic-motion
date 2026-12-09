import CoreGraphics
import Testing
@testable import ElasticMotionCore

@Suite("ElasticMath Tests")
struct ElasticMathTests {
    // MARK: - rubberBand

    @Test("rubberBand returns zero at origin")
    func rubberBandOrigin() {
        #expect(ElasticMath.rubberBand(0, limit: 100) == 0)
        #expect(ElasticMath.rubberBand(-0.0, limit: 100) == 0)
    }

    @Test("rubberBand is odd-symmetric for positive and negative values")
    func rubberBandSymmetry() {
        let limit: CGFloat = 120
        let samples: [CGFloat] = [1, 10, 50, 120, 500, 5_000]

        for value in samples {
            let positive = ElasticMath.rubberBand(value, limit: limit)
            let negative = ElasticMath.rubberBand(-value, limit: limit)
            #expect(abs(positive + negative) < 1e-6)
        }
    }

    @Test("rubberBand is strictly monotonically increasing and bounded by limit")
    func rubberBandMonotonicAndBounded() {
        let limit: CGFloat = 80
        let inputs: [CGFloat] = [-10_000, -500, -100, -10, 0, 10, 100, 500, 10_000]
        let outputs = inputs.map { ElasticMath.rubberBand($0, limit: limit) }

        for index in 0..<(outputs.count - 1) {
            #expect(outputs[index] < outputs[index + 1])
        }

        for output in outputs {
            #expect(output.isFinite)
            #expect(abs(output) < limit)
        }
    }

    @Test("rubberBand safely handles non-positive limit, NaN, and infinity")
    func rubberBandEdgeCases() {
        #expect(ElasticMath.rubberBand(50, limit: 0) == 0)
        #expect(ElasticMath.rubberBand(50, limit: -100) == 0)
        #expect(ElasticMath.rubberBand(-50, limit: -100) == 0)

        let nanValue = ElasticMath.rubberBand(.nan, limit: 100)
        let nanLimit = ElasticMath.rubberBand(50, limit: .nan)
        let infValue = ElasticMath.rubberBand(.infinity, limit: 100)
        let negInfValue = ElasticMath.rubberBand(-.infinity, limit: 100)
        let infLimit = ElasticMath.rubberBand(50, limit: .infinity)

        #expect(nanValue == 0)
        #expect(nanLimit == 0)
        #expect(infValue.isFinite)
        #expect(abs(infValue) <= 100)
        #expect(negInfValue.isFinite)
        #expect(abs(negInfValue) <= 100)
        #expect(infLimit.isFinite)
    }

    // MARK: - quadBezierPoint

    @Test("quadBezierPoint evaluates exact endpoints and midpoint")
    func quadBezierExactPoints() {
        let p0 = CGPoint(x: 10, y: 20)
        let control = CGPoint(x: 50, y: 140)
        let p1 = CGPoint(x: 130, y: 40)

        let start = ElasticMath.quadBezierPoint(t: 0, p0: p0, control: control, p1: p1)
        let mid = ElasticMath.quadBezierPoint(t: 0.5, p0: p0, control: control, p1: p1)
        let end = ElasticMath.quadBezierPoint(t: 1, p0: p0, control: control, p1: p1)

        #expect(abs(start.x - p0.x) < 1e-6)
        #expect(abs(start.y - p0.y) < 1e-6)

        // B(0.5) = 0.25 * p0 + 0.5 * control + 0.25 * p1
        let expectedMidX = 0.25 * p0.x + 0.5 * control.x + 0.25 * p1.x
        let expectedMidY = 0.25 * p0.y + 0.5 * control.y + 0.25 * p1.y
        #expect(abs(mid.x - expectedMidX) < 1e-6)
        #expect(abs(mid.y - expectedMidY) < 1e-6)

        #expect(abs(end.x - p1.x) < 1e-6)
        #expect(abs(end.y - p1.y) < 1e-6)
    }

    @Test("quadBezierPoint clamps t below 0 and above 1")
    func quadBezierClampsParameter() {
        let p0 = CGPoint(x: 12, y: 34)
        let control = CGPoint(x: 80, y: 200)
        let p1 = CGPoint(x: 150, y: 60)

        let belowZero = ElasticMath.quadBezierPoint(t: -0.75, p0: p0, control: control, p1: p1)
        let farBelowZero = ElasticMath.quadBezierPoint(t: -100, p0: p0, control: control, p1: p1)
        let aboveOne = ElasticMath.quadBezierPoint(t: 1.5, p0: p0, control: control, p1: p1)
        let farAboveOne = ElasticMath.quadBezierPoint(t: 100, p0: p0, control: control, p1: p1)

        #expect(abs(belowZero.x - p0.x) < 1e-6)
        #expect(abs(belowZero.y - p0.y) < 1e-6)
        #expect(abs(farBelowZero.x - p0.x) < 1e-6)
        #expect(abs(farBelowZero.y - p0.y) < 1e-6)

        #expect(abs(aboveOne.x - p1.x) < 1e-6)
        #expect(abs(aboveOne.y - p1.y) < 1e-6)
        #expect(abs(farAboveOne.x - p1.x) < 1e-6)
        #expect(abs(farAboveOne.y - p1.y) < 1e-6)
    }

    @Test("quadBezierPoint safely handles NaN and infinity inputs")
    func quadBezierNonFiniteInputs() {
        let p0 = CGPoint(x: 10, y: 20)
        let control = CGPoint(x: 40, y: 80)
        let p1 = CGPoint(x: 100, y: 30)

        let results: [CGPoint] = [
            ElasticMath.quadBezierPoint(t: .nan, p0: p0, control: control, p1: p1),
            ElasticMath.quadBezierPoint(t: .infinity, p0: p0, control: control, p1: p1),
            ElasticMath.quadBezierPoint(t: -.infinity, p0: p0, control: control, p1: p1),
            ElasticMath.quadBezierPoint(t: 0.5, p0: CGPoint(x: CGFloat.nan, y: 20), control: control, p1: p1),
            ElasticMath.quadBezierPoint(t: 0.5, p0: p0, control: CGPoint(x: 40, y: CGFloat.infinity), p1: p1),
            ElasticMath.quadBezierPoint(t: 0.5, p0: p0, control: control, p1: CGPoint(x: -CGFloat.infinity, y: CGFloat.nan))
        ]

        for point in results {
            #expect(point.x.isFinite)
            #expect(point.y.isFinite)
        }
    }

    // MARK: - isValidRect / sanitizedRect

    @Test("Rejects null, infinite, zero, empty, and NaN rects")
    func rejectsInvalidRects() {
        let invalidRects: [CGRect] = [
            .null,
            .infinite,
            .zero,
            CGRect(x: CGFloat.nan, y: 10, width: 50, height: 20),
            CGRect(x: 10, y: CGFloat.nan, width: 50, height: 20),
            CGRect(x: 10, y: 10, width: CGFloat.nan, height: 20),
            CGRect(x: 10, y: 10, width: 50, height: CGFloat.nan),
            CGRect(x: CGFloat.infinity, y: 10, width: 50, height: 20),
            CGRect(x: 10, y: 10, width: 0, height: 20),
            CGRect(x: 10, y: 10, width: 50, height: 0),
            CGRect(x: 10, y: 10, width: -20, height: 20)
        ]

        for rect in invalidRects {
            #expect(!ElasticMath.isValidRect(rect))
            #expect(ElasticMath.sanitizedRect(rect) == nil)
        }
    }

    @Test("Accepts finite non-empty rect")
    func acceptsValidRect() {
        let valid = CGRect(x: 16, y: 24, width: 120, height: 36)
        #expect(ElasticMath.isValidRect(valid))
        #expect(ElasticMath.sanitizedRect(valid) == valid)
    }

    // MARK: - isValidPoint / sanitizedPoint

    @Test("Rejects zero, NaN, and infinite points")
    func rejectsInvalidPoints() {
        let invalidPoints: [CGPoint] = [
            .zero,
            CGPoint(x: CGFloat.nan, y: 20),
            CGPoint(x: 20, y: CGFloat.nan),
            CGPoint(x: CGFloat.nan, y: CGFloat.nan),
            CGPoint(x: CGFloat.infinity, y: 20),
            CGPoint(x: 20, y: -CGFloat.infinity)
        ]

        for point in invalidPoints {
            #expect(!ElasticMath.isValidPoint(point))
            #expect(ElasticMath.sanitizedPoint(point) == nil)
        }
    }

    @Test("Accepts finite non-zero point")
    func acceptsValidPoint() {
        let valid = CGPoint(x: 240, y: 64)
        #expect(ElasticMath.isValidPoint(valid))
        #expect(ElasticMath.sanitizedPoint(valid) == valid)
    }
}
