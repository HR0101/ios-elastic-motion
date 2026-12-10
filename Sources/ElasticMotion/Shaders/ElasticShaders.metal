// @elastic-layer: Layer 1 (GPU Metal Shaders)
// @platforms: iOS 17+, macOS 14+ (Xcode SwiftPM metallib)
// @keywords: metal, shader, sdf, metaball, refraction, ripple, glow, warp

#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

inline float elasticSmoothMin(float a, float b, float k) {
    float safeK = max(k, 0.0001f);
    float h = clamp(0.5f + 0.5f * (b - a) / safeK, 0.0f, 1.0f);
    return mix(b, a, h) - safeK * h * (1.0f - h);
}

inline float elasticMetaballSDF(
    float2 p,
    float2 blobA,
    float radiusA,
    float2 blobB,
    float radiusB,
    float smoothK
) {
    float dA = length(p - blobA) - max(radiusA, 0.0f);
    float dB = length(p - blobB) - max(radiusB, 0.0f);
    return elasticSmoothMin(dA, dB, smoothK);
}

[[ stitchable ]] half4 liquidMetaballRefraction(
    float2 position,
    SwiftUI::Layer layer,
    float2 blobA,
    float radiusA,
    float2 blobB,
    float radiusB,
    float smoothK,
    float refractionStrength,
    float chromaticOffset,
    half4 tintColor
) {
    float d = elasticMetaballSDF(position, blobA, radiusA, blobB, radiusB, smoothK);

    if (d > 2.0f) {
        return layer.sample(position);
    }

    const float eps = 1.5f;
    float dx = elasticMetaballSDF(position + float2(eps, 0.0f), blobA, radiusA, blobB, radiusB, smoothK)
             - elasticMetaballSDF(position - float2(eps, 0.0f), blobA, radiusA, blobB, radiusB, smoothK);
    float dy = elasticMetaballSDF(position + float2(0.0f, eps), blobA, radiusA, blobB, radiusB, smoothK)
             - elasticMetaballSDF(position - float2(0.0f, eps), blobA, radiusA, blobB, radiusB, smoothK);
    float2 grad = float2(dx, dy);
    float gradLen = length(grad);
    float2 normal = gradLen > 1e-5f ? (grad / gradLen) : float2(0.0f, 0.0f);

    float edgeFactor = smoothstep(-24.0f, 0.0f, d);
    float2 baseOffset = -normal * (refractionStrength * edgeFactor);

    half r = layer.sample(position + baseOffset * (1.0f + chromaticOffset)).r;
    half g = layer.sample(position + baseOffset).g;
    half b = layer.sample(position + baseOffset * (1.0f - chromaticOffset)).b;
    half a = layer.sample(position + baseOffset).a;
    half4 refracted = half4(r, g, b, a);

    float rim = smoothstep(-6.0f, -0.5f, d) * (1.0f - smoothstep(-0.5f, 1.0f, d));
    half tintWeight = clamp(tintColor.a * half(0.35), half(0.0), half(1.0));
    half3 glassRGB = mix(refracted.rgb, tintColor.rgb, tintWeight);
    glassRGB += half3(0.95h, 0.98h, 1.0h) * half(rim * 0.45f);

    float insideMask = 1.0f - smoothstep(-1.0f, 1.0f, d);
    half4 original = layer.sample(position);
    half4 glassColor = half4(glassRGB, max(refracted.a, half(insideMask)));
    return mix(original, glassColor, half(insideMask));
}

[[ stitchable ]] float2 elasticJellyRipple(
    float2 position,
    float2 touchOrigin,
    float elapsed,
    float amplitude,
    float frequency,
    float decay,
    float speed,
    float maxRadius
) {
    if (elapsed <= 0.0f || amplitude <= 0.0f || maxRadius <= 0.0f) {
        return position;
    }

    float2 delta = position - touchOrigin;
    float dist = length(delta);

    if (dist < 0.0001f || dist > maxRadius) {
        return position;
    }

    float wavePhase = dist - elapsed * speed;
    float envelope = exp(-pow(wavePhase / 60.0f, 2.0f));
    float temporalDecay = exp(-elapsed * max(decay, 0.0f));
    float spatialFalloff = 1.0f - smoothstep(maxRadius * 0.6f, maxRadius, dist);

    float rawDisplacement = sin(wavePhase * frequency) * envelope * temporalDecay * spatialFalloff * amplitude;
    float clampedDisplacement = clamp(rawDisplacement, -amplitude, amplitude);
    float2 direction = delta / dist;

    return position - direction * clampedDisplacement;
}

[[ stitchable ]] half4 elasticFlightGlow(
    float2 position,
    SwiftUI::Layer layer,
    float2 headPos,
    float2 velocity,
    float impactProgress,
    half4 glowColor
) {
    float2 toPixel = position - headPos;
    float distToHead = length(toPixel);
    float speed = length(velocity);

    float2 samplePos = position;
    float shockwaveGlow = 0.0f;
    float clampedImpact = clamp(impactProgress, 0.0f, 1.0f);

    if (clampedImpact > 0.001f && clampedImpact < 0.999f) {
        float ringRadius = clampedImpact * 110.0f;
        float ringWidth = mix(10.0f, 22.0f, clampedImpact);
        float ringDelta = distToHead - ringRadius;
        float ringBand = exp(-pow(ringDelta / max(ringWidth, 1.0f), 2.0f));
        float fade = (1.0f - clampedImpact) * (1.0f - clampedImpact);

        if (distToHead > 0.0001f) {
            float2 radialDir = toPixel / distToHead;
            samplePos -= radialDir * (ringBand * fade * 10.0f);
        }
        shockwaveGlow = ringBand * fade * 0.85f;
    }

    half4 baseSample = layer.sample(samplePos);

    float trailGlow = 0.0f;
    if (speed > 0.5f) {
        float2 dir = velocity / speed;
        float trailLength = clamp(speed * 0.08f, 12.0f, 120.0f);
        float proj = clamp(dot(toPixel, -dir), 0.0f, trailLength);
        float2 closestPoint = -dir * proj;
        float distToTrail = length(toPixel - closestPoint);
        float alongFade = 1.0f - (proj / trailLength);
        float trailWidth = mix(14.0f, 4.0f, proj / trailLength);
        trailGlow = exp(-pow(distToTrail / max(trailWidth, 1.0f), 2.0f)) * alongFade * 0.65f;
    }

    float coreGlow = exp(-pow(distToHead / 18.0f, 2.0f)) * 0.55f;

    half totalGlow = half(clamp(coreGlow + trailGlow + shockwaveGlow, 0.0f, 1.5f));
    half3 additiveRGB = baseSample.rgb + glowColor.rgb * glowColor.a * totalGlow;
    half outAlpha = max(baseSample.a, min(half(1.0), glowColor.a * totalGlow * half(0.8)));

    return half4(additiveRGB, outAlpha);
}

[[ stitchable ]] float2 viscousVelocityWarp(
    float2 position,
    float2 size,
    float velocityY,
    float maxDisplacement
) {
    if (abs(velocityY) < 0.01f || maxDisplacement <= 0.0f || size.x <= 1.0f || size.y <= 1.0f) {
        return position;
    }

    float2 uv = clamp(position / size, float2(0.0f), float2(1.0f));
    float normalizedVel = tanh(velocityY / 1800.0f);

    float horizontalBow = 1.0f - 4.0f * (uv.x - 0.5f) * (uv.x - 0.5f);
    float verticalEdge = (uv.y - 0.5f) * 2.0f;

    float dy = (horizontalBow * 0.65f + verticalEdge * 0.35f) * normalizedVel * maxDisplacement;
    float dx = (uv.x - 0.5f) * abs(normalizedVel) * (maxDisplacement * 0.18f);

    float2 offset = clamp(float2(dx, dy), float2(-maxDisplacement), float2(maxDisplacement));
    return position - offset;
}
