// @elastic-layer: Layer 0 (Core)
// @platforms: iOS 17+, macOS 14+
// @keywords: intensity, subtle, standard, expressive, enterprise, preset

import CoreGraphics
import Foundation

/// Global or scoped intensity profile controlling spring responsiveness,
/// damping boost, displacement amplitude, and press scale across ElasticMotion.
public enum MotionIntensity: String, CaseIterable, Sendable, Hashable {
    case subtle
    case standard
    case expressive

    public var responseScale: Double {
        switch self {
        case .subtle:
            return 0.72
        case .standard:
            return 1.0
        case .expressive:
            return 1.25
        }
    }

    public var dampingBoost: Double {
        switch self {
        case .subtle:
            return 0.22
        case .standard:
            return 0.0
        case .expressive:
            return -0.10
        }
    }

    public var amplitudeScale: CGFloat {
        switch self {
        case .subtle:
            return 0.45
        case .standard:
            return 1.0
        case .expressive:
            return 1.35
        }
    }

    public var pressScale: CGFloat {
        switch self {
        case .subtle:
            return 0.98
        case .standard:
            return 0.95
        case .expressive:
            return 0.90
        }
    }

    public var displayName: String {
        switch self {
        case .subtle:
            return "Subtle"
        case .standard:
            return "Standard"
        case .expressive:
            return "Expressive"
        }
    }
}
