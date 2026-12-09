import CoreGraphics

/// Pure geometric and physics math helpers for elastic motion calculations.
public enum ElasticMath: Sendable {
    /// Applies asymptotic rubber-band resistance bounded strictly within `(-limit, limit)`.
    /// Returns `0` when `limit <= 0`, `!limit.isFinite`, or `!value.isFinite`.
    public static func rubberBand(_ value: CGFloat, limit: CGFloat) -> CGFloat {
        guard limit.isFinite, limit > 0, value.isFinite else {
            return 0
        }
        if value == 0 {
            return 0
        }
        let absValue = abs(value)
        let resisted = (absValue * limit) / (absValue + limit)
        return value < 0 ? -resisted : resisted
    }

    /// Evaluates a quadratic Bezier curve at parameter `t` (clamped to `0...1`).
    /// Falls back to a safe finite point if any input coordinate or `t` is non-finite.
    public static func quadBezierPoint(
        t: CGFloat,
        p0: CGPoint,
        control: CGPoint,
        p1: CGPoint
    ) -> CGPoint {
        let p0Finite = p0.x.isFinite && p0.y.isFinite
        let controlFinite = control.x.isFinite && control.y.isFinite
        let p1Finite = p1.x.isFinite && p1.y.isFinite

        guard p0Finite, controlFinite, p1Finite else {
            if p0Finite { return p0 }
            if p1Finite { return p1 }
            return .zero
        }

        guard !t.isNaN else {
            return p0
        }

        let clampedT = min(max(t, 0), 1)
        let u = 1 - clampedT
        let x = (u * u * p0.x) + (2 * u * clampedT * control.x) + (clampedT * clampedT * p1.x)
        let y = (u * u * p0.y) + (2 * u * clampedT * control.y) + (clampedT * clampedT * p1.y)

        guard x.isFinite, y.isFinite else {
            return p0
        }
        return CGPoint(x: x, y: y)
    }

    /// Validates that a rectangle is finite, non-null, non-infinite, non-empty, and has positive dimensions.
    public static func isValidRect(_ rect: CGRect) -> Bool {
        !rect.isNull
            && !rect.isInfinite
            && !rect.isEmpty
            && rect.origin.x.isFinite
            && rect.origin.y.isFinite
            && rect.size.width.isFinite
            && rect.size.height.isFinite
            && rect.size.width > 0
            && rect.size.height > 0
    }

    /// Validates that a point is finite and not `.zero`.
    public static func isValidPoint(_ point: CGPoint) -> Bool {
        point.x.isFinite && point.y.isFinite && point != .zero
    }

    /// Returns the rectangle if valid; otherwise `nil`.
    public static func sanitizedRect(_ rect: CGRect) -> CGRect? {
        isValidRect(rect) ? rect : nil
    }

    /// Returns the point if valid; otherwise `nil`.
    public static func sanitizedPoint(_ point: CGPoint) -> CGPoint? {
        isValidPoint(point) ? point : nil
    }
}
