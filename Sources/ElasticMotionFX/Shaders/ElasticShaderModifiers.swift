// @elastic-layer: Layer 1 (GPU Shader Modifiers & MeshGradient)
// @platforms: iOS 17.0 - 27.x, macOS 14.0 - 27.x (MeshGradient on iOS 18+/27+ & macOS 15+/27+ with gradient fallback)
// @keywords: shader, ripple, liquidMetaballRefraction, flightGlow, viscousVelocityWarp, MeshGradient, windowActive

import ElasticMotionCore
import ElasticMotionFoundation
import ElasticUI
import Foundation
import SwiftUI

public enum ElasticShaders {
    public static let library = ShaderLibrary.bundle(.module)

    /// Runtime check ensuring `default.metallib` exists in the module bundle before invoking Metal shaders.
    public static var isAvailable: Bool {
        Bundle.module.url(forResource: "default", withExtension: "metallib") != nil
    }
}

public struct ElasticJellyRippleModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.elasticWindowActive) private var isWindowActive
    @Environment(\.elasticPerformanceTier) private var performanceTier

    private let origin: CGPoint
    private let triggerDate: Date?
    private let amplitude: CGFloat
    private let frequency: CGFloat
    private let decay: CGFloat
    private let speed: CGFloat
    private let maxRadius: CGFloat
    private let duration: TimeInterval

    public init(
        origin: CGPoint,
        triggerDate: Date?,
        amplitude: CGFloat = 14,
        frequency: CGFloat = 0.14,
        decay: CGFloat = 3.2,
        speed: CGFloat = 520,
        maxRadius: CGFloat = 420,
        duration: TimeInterval = 1.1
    ) {
        self.origin = origin
        self.triggerDate = triggerDate
        self.amplitude = amplitude
        self.frequency = frequency
        self.decay = decay
        self.speed = speed
        self.maxRadius = maxRadius
        self.duration = duration
    }

    public func body(content: Content) -> some View {
        let policy = MotionFeedbackPolicy.resolved(
            reduceMotion: reduceMotion,
            reduceTransparency: reduceTransparency,
            isWindowActive: isWindowActive,
            preferredTier: performanceTier
        )

        if !policy.allowsHeavyShaders || !ElasticShaders.isAvailable || triggerDate == nil || duration <= 0 {
            content
        } else {
            TimelineView(.animation(minimumInterval: nil, paused: isFinished(at: Date()))) { timeline in
                let elapsed = triggerDate.map { timeline.date.timeIntervalSince($0) } ?? duration
                if elapsed < 0 || elapsed >= duration {
                    content
                } else {
                    let safeOffset = max(0, amplitude)
                    content.distortionEffect(
                        ElasticShaders.library.elasticJellyRipple(
                            .float2(origin),
                            .float(elapsed),
                            .float(amplitude),
                            .float(frequency),
                            .float(decay),
                            .float(speed),
                            .float(maxRadius)
                        ),
                        maxSampleOffset: CGSize(width: safeOffset, height: safeOffset)
                    )
                }
            }
        }
    }

    private func isFinished(at now: Date) -> Bool {
        guard let triggerDate else { return true }
        return now.timeIntervalSince(triggerDate) >= duration
    }
}

public struct LiquidMetaballRefractionModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.elasticWindowActive) private var isWindowActive
    @Environment(\.elasticPerformanceTier) private var performanceTier

    private let blobA: CGPoint
    private let radiusA: CGFloat
    private let blobB: CGPoint
    private let radiusB: CGFloat
    private let smoothK: CGFloat
    private let refractionStrength: CGFloat
    private let chromaticOffset: CGFloat
    private let tint: Color

    public init(
        blobA: CGPoint,
        radiusA: CGFloat,
        blobB: CGPoint,
        radiusB: CGFloat,
        smoothK: CGFloat = 18,
        refractionStrength: CGFloat = 12,
        chromaticOffset: CGFloat = 0.18,
        tint: Color = .accentColor
    ) {
        self.blobA = blobA
        self.radiusA = radiusA
        self.blobB = blobB
        self.radiusB = radiusB
        self.smoothK = smoothK
        self.refractionStrength = refractionStrength
        self.chromaticOffset = chromaticOffset
        self.tint = tint
    }

    public func body(content: Content) -> some View {
        let policy = MotionFeedbackPolicy.resolved(
            reduceMotion: reduceMotion,
            reduceTransparency: reduceTransparency,
            isWindowActive: isWindowActive,
            preferredTier: performanceTier
        )

        if !policy.allowsHeavyShaders || !ElasticShaders.isAvailable || (radiusA <= 0 && radiusB <= 0) {
            content
        } else {
            let maxOffset = max(0, refractionStrength * (1 + abs(chromaticOffset)))
            content.layerEffect(
                ElasticShaders.library.liquidMetaballRefraction(
                    .float2(blobA),
                    .float(radiusA),
                    .float2(blobB),
                    .float(radiusB),
                    .float(smoothK),
                    .float(refractionStrength),
                    .float(chromaticOffset),
                    .color(tint)
                ),
                maxSampleOffset: CGSize(width: maxOffset, height: maxOffset)
            )
        }
    }
}

public struct ElasticFlightGlowModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.elasticWindowActive) private var isWindowActive
    @Environment(\.elasticPerformanceTier) private var performanceTier

    private let headPos: CGPoint
    private let velocity: CGVector
    private let impactProgress: CGFloat
    private let glowColor: Color
    private let isActive: Bool

    public init(
        headPos: CGPoint,
        velocity: CGVector,
        impactProgress: CGFloat = 0,
        glowColor: Color = .accentColor,
        isActive: Bool = true
    ) {
        self.headPos = headPos
        self.velocity = velocity
        self.impactProgress = impactProgress
        self.glowColor = glowColor
        self.isActive = isActive
    }

    public func body(content: Content) -> some View {
        let policy = MotionFeedbackPolicy.resolved(
            reduceMotion: reduceMotion,
            reduceTransparency: reduceTransparency,
            isWindowActive: isWindowActive,
            preferredTier: performanceTier
        )

        if !isActive || !policy.allowsHeavyShaders || !ElasticShaders.isAvailable {
            content
        } else {
            let velocityPoint = CGPoint(x: velocity.dx, y: velocity.dy)
            let shockwaveMargin: CGFloat = impactProgress > 0 && impactProgress < 1 ? 12 : 0
            content.layerEffect(
                ElasticShaders.library.elasticFlightGlow(
                    .float2(headPos),
                    .float2(velocityPoint),
                    .float(impactProgress),
                    .color(glowColor)
                ),
                maxSampleOffset: CGSize(width: shockwaveMargin, height: shockwaveMargin)
            )
        }
    }
}

public struct ViscousVelocityWarpModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.elasticWindowActive) private var isWindowActive
    @Environment(\.elasticPerformanceTier) private var performanceTier

    private let velocityY: CGFloat
    private let maxDisplacement: CGFloat

    public init(
        velocityY: CGFloat,
        maxDisplacement: CGFloat = 18
    ) {
        self.velocityY = velocityY
        self.maxDisplacement = maxDisplacement
    }

    public func body(content: Content) -> some View {
        let policy = MotionFeedbackPolicy.resolved(
            reduceMotion: reduceMotion,
            reduceTransparency: reduceTransparency,
            isWindowActive: isWindowActive,
            preferredTier: performanceTier
        )

        if !policy.allowsHeavyShaders || !ElasticShaders.isAvailable || abs(velocityY) < 0.01 || maxDisplacement <= 0 {
            content
        } else {
            let capturedVelocity = velocityY
            let capturedMaxDisplacement = maxDisplacement
            content.visualEffect { effectContent, proxy in
                effectContent.distortionEffect(
                    ElasticShaders.library.viscousVelocityWarp(
                        .float2(proxy.size),
                        .float(capturedVelocity),
                        .float(capturedMaxDisplacement)
                    ),
                    maxSampleOffset: CGSize(
                        width: capturedMaxDisplacement,
                        height: capturedMaxDisplacement
                    )
                )
            }
        }
    }
}

/// Interactive elastic mesh background using iOS 18+ / macOS 15+ `MeshGradient`
/// with automatic gradient fallback on older OS versions or Reduce Motion.
public struct ElasticMeshBackgroundView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.elasticWindowActive) private var isWindowActive
    @Environment(\.elasticPerformanceTier) private var performanceTier
    @Environment(\.elasticMotionTheme) private var motionTheme

    private let dragOffset: CGSize
    private let colors: [Color]?

    public init(
        dragOffset: CGSize = .zero,
        colors: [Color]? = nil
    ) {
        self.dragOffset = dragOffset
        self.colors = colors
    }

    public var body: some View {
        let policy = MotionFeedbackPolicy.resolved(
            reduceMotion: reduceMotion,
            reduceTransparency: reduceTransparency,
            isWindowActive: isWindowActive,
            preferredTier: performanceTier
        )
        let palette = resolvedPalette

        if #available(iOS 18.0, macOS 15.0, *), !reduceMotion, policy.allowsHeavyShaders {
            meshBackground(palette: palette)
                .animation(.spring(response: 0.45, dampingFraction: 0.55), value: dragOffset)
        } else {
            fallbackGradient(palette: palette)
        }
    }

    @available(iOS 18.0, macOS 15.0, *)
    private func meshBackground(palette: [Color]) -> some View {
        let dx = Float(max(-0.32, min(0.32, dragOffset.width / 320.0)))
        let dy = Float(max(-0.32, min(0.32, dragOffset.height / 320.0)))

        let points: [SIMD2<Float>] = [
            SIMD2<Float>(0.0, 0.0), SIMD2<Float>(0.5, 0.0), SIMD2<Float>(1.0, 0.0),
            SIMD2<Float>(0.0, 0.5), SIMD2<Float>(0.5 + dx, 0.5 + dy), SIMD2<Float>(1.0, 0.5),
            SIMD2<Float>(0.0, 1.0), SIMD2<Float>(0.5, 1.0), SIMD2<Float>(1.0, 1.0)
        ]

        return MeshGradient(
            width: 3,
            height: 3,
            points: points,
            colors: palette
        )
    }

    private func fallbackGradient(palette: [Color]) -> some View {
        ZStack {
            LinearGradient(
                colors: [palette[0], palette[4], palette[8]],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            RadialGradient(
                colors: [palette[4].opacity(0.55), .clear],
                center: .center,
                startRadius: 12,
                endRadius: 360
            )
        }
    }

    private var resolvedPalette: [Color] {
        let baseColors: [Color]
        if let colors, !colors.isEmpty {
            baseColors = colors
        } else {
            baseColors = [
                motionTheme.homeBackgroundTop,
                motionTheme.softSurface,
                motionTheme.accent.opacity(0.22),
                motionTheme.sheetTop,
                motionTheme.pillAccent.opacity(0.35),
                motionTheme.sparkleSecondary,
                motionTheme.homeBackgroundBottom,
                motionTheme.softSurface.opacity(0.85),
                motionTheme.sheetBottom
            ]
        }

        if baseColors.count >= 9 {
            return Array(baseColors.prefix(9))
        }

        return (0..<9).map { index in
            baseColors[index % baseColors.count]
        }
    }
}

public extension View {
    func elasticJellyRipple(
        origin: CGPoint,
        triggerDate: Date?,
        amplitude: CGFloat = 14,
        frequency: CGFloat = 0.14,
        decay: CGFloat = 3.2,
        speed: CGFloat = 520,
        maxRadius: CGFloat = 420,
        duration: TimeInterval = 1.1
    ) -> some View {
        modifier(
            ElasticJellyRippleModifier(
                origin: origin,
                triggerDate: triggerDate,
                amplitude: amplitude,
                frequency: frequency,
                decay: decay,
                speed: speed,
                maxRadius: maxRadius,
                duration: duration
            )
        )
    }

    func liquidMetaballRefraction(
        blobA: CGPoint,
        radiusA: CGFloat,
        blobB: CGPoint,
        radiusB: CGFloat,
        smoothK: CGFloat = 18,
        refractionStrength: CGFloat = 12,
        chromaticOffset: CGFloat = 0.18,
        tint: Color = .accentColor
    ) -> some View {
        modifier(
            LiquidMetaballRefractionModifier(
                blobA: blobA,
                radiusA: radiusA,
                blobB: blobB,
                radiusB: radiusB,
                smoothK: smoothK,
                refractionStrength: refractionStrength,
                chromaticOffset: chromaticOffset,
                tint: tint
            )
        )
    }

    func elasticFlightGlow(
        headPos: CGPoint,
        velocity: CGVector,
        impactProgress: CGFloat = 0,
        glowColor: Color = .accentColor,
        isActive: Bool = true
    ) -> some View {
        modifier(
            ElasticFlightGlowModifier(
                headPos: headPos,
                velocity: velocity,
                impactProgress: impactProgress,
                glowColor: glowColor,
                isActive: isActive
            )
        )
    }

    func viscousVelocityWarp(
        velocityY: CGFloat,
        maxDisplacement: CGFloat = 18
    ) -> some View {
        modifier(
            ViscousVelocityWarpModifier(
                velocityY: velocityY,
                maxDisplacement: maxDisplacement
            )
        )
    }
}
