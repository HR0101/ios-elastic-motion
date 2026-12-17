/// Lifecycle phases for realtime token detection and orb flight animation.
public enum DetectionPhase: String, Sendable, Equatable, CaseIterable {
    case idle
    case drawingUnderline
    case condensingOrb
    case flyingOrb
    case pillActive
}

/// Deterministic state machine governing `DetectionPhase` transitions.
public struct DetectionStateMachine: Sendable, Equatable {
    public private(set) var phase: DetectionPhase

    public init(phase: DetectionPhase = .idle) {
        self.phase = phase
    }

    /// Indicates whether a transitional flight phase is currently running.
    public var isAnimating: Bool {
        switch phase {
        case .drawingUnderline, .condensingOrb, .flyingOrb:
            return true
        case .idle, .pillActive:
            return false
        }
    }

    /// Indicates whether the machine is outside the `.idle` state.
    public var isActive: Bool {
        phase != .idle
    }

    /// Resets the state machine back to `.idle` from any phase.
    public mutating func reset() {
        phase = .idle
    }

    /// Transitions from `.idle` to `.drawingUnderline`.
    @discardableResult
    public mutating func beginUnderline() -> Bool {
        guard phase == .idle else {
            return false
        }
        phase = .drawingUnderline
        return true
    }

    /// Transitions from `.drawingUnderline` to `.condensingOrb`.
    @discardableResult
    public mutating func beginCondensing() -> Bool {
        guard phase == .drawingUnderline else {
            return false
        }
        phase = .condensingOrb
        return true
    }

    /// Transitions from `.condensingOrb` to `.flyingOrb`.
    @discardableResult
    public mutating func beginFlight() -> Bool {
        guard phase == .condensingOrb else {
            return false
        }
        phase = .flyingOrb
        return true
    }

    /// Transitions from `.flyingOrb` to `.pillActive`.
    @discardableResult
    public mutating func activatePill() -> Bool {
        guard phase == .flyingOrb else {
            return false
        }
        phase = .pillActive
        return true
    }

    /// Transitions directly to `.pillActive` (e.g., when Reduce Motion skips intermediate flight phases).
    public mutating func activatePillImmediately() {
        phase = .pillActive
    }
}
