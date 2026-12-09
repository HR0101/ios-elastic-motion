import ElasticMotionCore
import SwiftUI

public struct DetectionFlightLayer: View, Animatable {
    public var phase: DetectionPhase
    public var tokenRect: CGRect
    public var targetPoint: CGPoint
    public var underlineTrimStart: CGFloat
    public var underlineTrimEnd: CGFloat
    public var flightProgress: CGFloat
    public var accentColor: Color?

    @Environment(\.elasticMotionTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        phase: DetectionPhase,
        tokenRect: CGRect,
        targetPoint: CGPoint,
        underlineTrimStart: CGFloat,
        underlineTrimEnd: CGFloat,
        flightProgress: CGFloat,
        accentColor: Color? = nil
    ) {
        self.phase = phase
        self.tokenRect = tokenRect
        self.targetPoint = targetPoint
        self.underlineTrimStart = underlineTrimStart
        self.underlineTrimEnd = underlineTrimEnd
        self.flightProgress = flightProgress
        self.accentColor = accentColor
    }

    nonisolated public var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>> {
        get {
            MainActor.assumeIsolated {
                AnimatablePair(
                    underlineTrimStart,
                    AnimatablePair(underlineTrimEnd, flightProgress)
                )
            }
        }
        set {
            MainActor.assumeIsolated {
                underlineTrimStart = newValue.first
                underlineTrimEnd = newValue.second.first
                flightProgress = newValue.second.second
            }
        }
    }

    public var body: some View {
        Group {
            if shouldRender {
                Canvas(opaque: false, colorMode: .linear, rendersAsynchronously: false) { context, _ in
                    render(in: &context)
                }
            } else {
                Color.clear
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var resolvedAccent: Color {
        accentColor ?? theme.accent
    }

    private var sanitizedGeometry: (rect: CGRect, target: CGPoint)? {
        guard let safeRect = ElasticMath.sanitizedRect(tokenRect),
              let safeTarget = ElasticMath.sanitizedPoint(targetPoint) else {
            return nil
        }
        return (safeRect, safeTarget)
    }

    private var shouldRender: Bool {
        guard !reduceMotion else { return false }
        guard sanitizedGeometry != nil else { return false }

        switch phase {
        case .drawingUnderline, .condensingOrb, .flyingOrb:
            return true
        case .idle, .pillActive:
            return false
        }
    }

    private func render(in context: inout GraphicsContext) {
        guard let geometry = sanitizedGeometry else { return }
        let safeRect = geometry.rect
        let safeTarget = geometry.target
        let accent = resolvedAccent

        let safeStart = clampedUnit(underlineTrimStart)
        let safeEnd = clampedUnit(underlineTrimEnd)
        let safeProgress = clampedUnit(flightProgress)

        let underlineY = safeRect.maxY + 2
        guard underlineY.isFinite else { return }

        switch phase {
        case .drawingUnderline:
            drawUnderline(
                in: &context,
                rect: safeRect,
                y: underlineY,
                trimStart: safeStart,
                trimEnd: safeEnd,
                color: accent
            )

        case .condensingOrb:
            if safeEnd > safeStart {
                drawUnderline(
                    in: &context,
                    rect: safeRect,
                    y: underlineY,
                    trimStart: safeStart,
                    trimEnd: safeEnd,
                    color: accent
                )
            }

            let orbX = safeRect.minX + safeRect.width * safeEnd
            guard let orbPoint = ElasticMath.sanitizedPoint(CGPoint(x: orbX, y: underlineY)) else { return }
            drawOrb(in: &context, at: orbPoint, diameter: 9.5, color: accent, opacity: 1.0)

        case .flyingOrb:
            guard let p0 = ElasticMath.sanitizedPoint(CGPoint(x: safeRect.midX, y: underlineY)) else { return }

            let dx = safeTarget.x - p0.x
            let dy = safeTarget.y - p0.y
            let distance = hypot(dx, dy)
            guard distance.isFinite else { return }

            let arcLift = min(max(distance * 0.28, 28), 140)
            guard let control = ElasticMath.sanitizedPoint(
                CGPoint(
                    x: (p0.x + safeTarget.x) * 0.5,
                    y: min(p0.y, safeTarget.y) - arcLift
                )
            ) else { return }

            let diameter = max(0, 9.5 - 4.8 * safeProgress)
            guard diameter.isFinite, diameter > 0 else { return }

            // Soft motion trail behind the primary orb.
            for step in 1...3 {
                let trailT = max(0, safeProgress - CGFloat(step) * 0.045)
                guard let trailPoint = ElasticMath.sanitizedPoint(
                    ElasticMath.quadBezierPoint(t: trailT, p0: p0, control: control, p1: safeTarget)
                ) else { continue }
                let trailScale = max(0, 1.0 - CGFloat(step) * 0.22)
                let trailDiameter = max(0, diameter * trailScale)
                guard trailDiameter > 0 else { continue }
                let trailOpacity = Double(max(0, 0.34 - Double(step) * 0.09))
                drawOrb(
                    in: &context,
                    at: trailPoint,
                    diameter: trailDiameter,
                    color: accent,
                    opacity: trailOpacity
                )
            }

            guard let headPoint = ElasticMath.sanitizedPoint(
                ElasticMath.quadBezierPoint(t: safeProgress, p0: p0, control: control, p1: safeTarget)
            ) else { return }
            drawOrb(in: &context, at: headPoint, diameter: diameter, color: accent, opacity: 1.0)

        case .idle, .pillActive:
            break
        }
    }

    private func drawUnderline(
        in context: inout GraphicsContext,
        rect: CGRect,
        y: CGFloat,
        trimStart: CGFloat,
        trimEnd: CGFloat,
        color: Color
    ) {
        guard trimEnd > trimStart else { return }

        var fullPath = Path()
        fullPath.move(to: CGPoint(x: rect.minX, y: y))
        fullPath.addLine(to: CGPoint(x: rect.maxX, y: y))

        let trimmed = fullPath.trimmedPath(from: trimStart, to: trimEnd)
        context.stroke(
            trimmed,
            with: .color(color),
            style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
        )
    }

    private func drawOrb(
        in context: inout GraphicsContext,
        at center: CGPoint,
        diameter: CGFloat,
        color: Color,
        opacity: Double
    ) {
        guard ElasticMath.isValidPoint(center),
              diameter.isFinite,
              diameter > 0,
              opacity > 0 else {
            return
        }

        let glowDiameter = diameter * 1.9
        let glowRect = CGRect(
            x: center.x - glowDiameter * 0.5,
            y: center.y - glowDiameter * 0.5,
            width: glowDiameter,
            height: glowDiameter
        )
        if ElasticMath.isValidRect(glowRect) {
            context.fill(
                Path(ellipseIn: glowRect),
                with: .color(color.opacity(opacity * 0.24))
            )
        }

        let coreRect = CGRect(
            x: center.x - diameter * 0.5,
            y: center.y - diameter * 0.5,
            width: diameter,
            height: diameter
        )
        if ElasticMath.isValidRect(coreRect) {
            context.fill(
                Path(ellipseIn: coreRect),
                with: .color(color.opacity(opacity))
            )
        }
    }

    private func clampedUnit(_ value: CGFloat) -> CGFloat {
        guard value.isFinite else { return 0 }
        return min(max(value, 0), 1)
    }
}
