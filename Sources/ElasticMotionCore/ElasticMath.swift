// @elastic-layer: Layer 0 (Core)
// @platforms: iOS 17+, macOS 14+
// @keywords: math, rubberBand, bezier, squashStretch, tension, validation

import CoreGraphics
import Foundation

/// Area-preserving squash-and-stretch deformation parameters derived from a velocity vector.
public struct SquashStretchResult: Sendable, Equatable {
    public let parallelScale: CGFloat
    public let perpendicularScale: CGFloat
    public let angleRadians: Double

    public init(parallelScale: CGFloat, perpendicularScale: CGFloat, angleRadians: Double) {
        self.parallelScale = parallelScale
        self.perpendicularScale = perpendicularScale
        self.angleRadians = angleRadians
    }
}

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

    /// Computes area-preserving (`parallelScale * perpendicularScale == 1`) squash-and-stretch
    /// factors saturated via `tanh` for a given 2D velocity vector.
    public static func squashStretch(
        velocity: CGSize,
        maxStretch: CGFloat = 0.22,
        referenceSpeed: CGFloat = 1400
    ) -> SquashStretchResult {
        guard velocity.width.isFinite,
              velocity.height.isFinite,
              maxStretch.isFinite,
              referenceSpeed.isFinite,
              maxStretch > 0,
              referenceSpeed > 0 else {
            return SquashStretchResult(parallelScale: 1.0, perpendicularScale: 1.0, angleRadians: 0.0)
        }

        let speed = hypot(Double(velocity.width), Double(velocity.height))
        guard speed.isFinite, speed > 1.0 else {
            return SquashStretchResult(parallelScale: 1.0, perpendicularScale: 1.0, angleRadians: 0.0)
        }

        let clampedMaxStretch = min(Double(maxStretch), 0.8)
        let ratio = tanh(speed / Double(referenceSpeed))
        let parallel = 1.0 + clampedMaxStretch * ratio
        let perpendicular = 1.0 / parallel
        let angle = atan2(Double(velocity.height), Double(velocity.width))

        return SquashStretchResult(
            parallelScale: CGFloat(parallel),
            perpendicularScale: CGFloat(perpendicular),
            angleRadians: angle.isFinite ? angle : 0.0
        )
    }

    /// Normalizes displacement magnitude against a reference limit into `0...1`.
    public static func normalizedTension(_ value: CGFloat, limit: CGFloat) -> CGFloat {
        guard value.isFinite, limit.isFinite, limit > 0 else {
            return 0
        }
        let ratio = abs(value) / limit
        guard ratio.isFinite else {
            return 1
        }
        return min(max(ratio, 0), 1)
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

    /// Returns `+1.0` for left-to-right layouts and `-1.0` for right-to-left layouts
    /// so horizontal drag gestures invert naturally under RTL locales.
    public static func layoutDirectionSign(isRightToLeft: Bool) -> CGFloat {
        isRightToLeft ? -1.0 : 1.0
    }

    /// Returns the nearest detent within `radius` of `value`, or `nil` if none qualifies.
    /// Handles non-finite inputs safely by returning `nil`.
    public static func snappedDetent(
        for value: Double,
        detents: [Double],
        radius: Double
    ) -> Double? {
        guard value.isFinite, radius.isFinite, radius > 0 else {
            return nil
        }

        var closestDetent: Double?
        var smallestDistance = Double.infinity

        for detent in detents {
            guard detent.isFinite else { continue }
            let distance = abs(detent - value)
            if distance <= radius && distance < smallestDistance {
                smallestDistance = distance
                closestDetent = detent
            }
        }

        return closestDetent
    }
}
