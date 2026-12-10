// @elastic-layer: Layer 0 (Core)
// @platforms: iOS 17+, macOS 14+
// @keywords: velocity, ema, filter, gesture, smoothing

import CoreGraphics
import Foundation

/// Exponential moving average filter that smooths raw drag velocity samples
/// to prevent release-frame spikes or zero-drops from corrupting spring handoff.
public struct ElasticVelocityFilter: Sendable, Equatable {
    public let smoothingFactor: Double
    public private(set) var current: CGSize = .zero

    public init(smoothingFactor: Double = 0.35) {
        if smoothingFactor.isFinite {
            self.smoothingFactor = min(max(smoothingFactor, 0.0), 1.0)
        } else {
            self.smoothingFactor = 0.35
        }
    }

    @discardableResult
    public mutating func update(velocity: CGSize) -> CGSize {
        guard velocity.width.isFinite, velocity.height.isFinite else {
            return current
        }

        let alpha = CGFloat(smoothingFactor)
        let nextWidth = current.width + alpha * (velocity.width - current.width)
        let nextHeight = current.height + alpha * (velocity.height - current.height)

        guard nextWidth.isFinite, nextHeight.isFinite else {
            current = .zero
            return current
        }

        current = CGSize(width: nextWidth, height: nextHeight)
        return current
    }

    public mutating func reset() {
        current = .zero
    }
}
