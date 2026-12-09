/// Pure physics specification for a damped spring animation.
public struct ElasticSpringSpec: Sendable, Hashable {
    public let response: Double
    public let dampingFraction: Double

    public init(response: Double, dampingFraction: Double) {
        self.response = response
        self.dampingFraction = dampingFraction
    }

    // MARK: - Sheet and Liquid Motion Presets

    public static let elasticArchOpen = ElasticSpringSpec(response: 0.45, dampingFraction: 0.52)
    public static let liquidOpen = ElasticSpringSpec(response: 0.45, dampingFraction: 0.50)
    public static let liquidClose = ElasticSpringSpec(response: 0.30, dampingFraction: 0.92)
    public static let iconSpin = ElasticSpringSpec(response: 0.28, dampingFraction: 0.72)
    public static let pillExpand = ElasticSpringSpec(response: 0.42, dampingFraction: 0.68)

    // MARK: - Interactive Component Presets

    public static let squishPress = ElasticSpringSpec(response: 0.22, dampingFraction: 0.78)
    public static let squishRelease = ElasticSpringSpec(response: 0.36, dampingFraction: 0.45)
    public static let elasticTab = ElasticSpringSpec(response: 0.40, dampingFraction: 0.62)
    public static let elasticTabFast = ElasticSpringSpec(response: 0.28, dampingFraction: 0.56)
    public static let elasticTabSlow = ElasticSpringSpec(response: 0.44, dampingFraction: 0.64)
    public static let jellyPop = ElasticSpringSpec(response: 0.46, dampingFraction: 0.52)
    public static let rubberSnap = ElasticSpringSpec(response: 0.44, dampingFraction: 0.48)
    public static let sparkleBurst = ElasticSpringSpec(response: 0.48, dampingFraction: 0.55)
    public static let toastOpen = ElasticSpringSpec(response: 0.42, dampingFraction: 0.52)
    public static let toastClose = ElasticSpringSpec(response: 0.28, dampingFraction: 0.92)
}

/// Asymmetric spring pair encoding low-damping open/rebound and high-damping close/compress behavior.
public struct ElasticSpringPair: Sendable, Hashable {
    public let open: ElasticSpringSpec
    public let close: ElasticSpringSpec

    public init(open: ElasticSpringSpec, close: ElasticSpringSpec) {
        self.open = open
        self.close = close
    }

    public static let liquid = ElasticSpringPair(open: .liquidOpen, close: .liquidClose)
    public static let toast = ElasticSpringPair(open: .toastOpen, close: .toastClose)
    public static let squish = ElasticSpringPair(open: .squishRelease, close: .squishPress)
}
