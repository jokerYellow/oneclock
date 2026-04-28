#include <metal_stdlib>
using namespace metal;

struct VertexOut {
    float4 position [[position]];
    float2 texCoord;
};

struct FlowUniforms {
    float4 twirl0;
    float4 twirl1;
    float4 twirl2;
    float time;
    float strength;
    float speed;
    float scale;
    float opacity;
    float frequency;
    float amplitude;
    float twirlStrength;
    float vortexTightness;
    float vortexPull;
    float aspectRatio;
    float padding;
};

vertex VertexOut fullscreenVertex(uint vertexID [[vertex_id]]) {
    float2 positions[3] = {
        float2(-1.0, -1.0),
        float2( 3.0, -1.0),
        float2(-1.0,  3.0)
    };

    float2 texCoords[3] = {
        float2(0.0, 1.0),
        float2(2.0, 1.0),
        float2(0.0, -1.0)
    };

    VertexOut out;
    out.position = float4(positions[vertexID], 0.0, 1.0);
    out.texCoord = texCoords[vertexID];
    return out;
}

float2 rotateSkyUV(
    float2 uv,
    float4 twirl,
    float time,
    float strength,
    float aspectRatio,
    float vortexTightness,
    float vortexPull
) {
    if (twirl.z <= 0.0 || twirl.w == 0.0 || strength <= 0.0) {
        return uv;
    }

    float2 center = twirl.xy;
    float2 delta = uv - center;
    float2 correctedDelta = float2(delta.x * aspectRatio, delta.y);
    float distanceFromCenter = length(correctedDelta);
    float normalizedDistance = clamp(distanceFromCenter / twirl.z, 0.0, 1.0);
    float falloff = pow(1.0 - normalizedDistance, 2.0);
    float angularVelocity = time * twirl.w * falloff * strength;

    // "真实"漩涡会让角速度与半径产生耦合，半径越小越有被卷入螺旋的感觉。
    float spiralTerm = log2(1.0 + normalizedDistance * vortexTightness);
    float angle = angularVelocity + spiralTerm * (twirl.w > 0.0 ? 1.0 : -1.0) * strength;

    float sine = sin(angle);
    float cosine = cos(angle);
    float2 rotated = float2(
        correctedDelta.x * cosine - correctedDelta.y * sine,
        correctedDelta.x * sine + correctedDelta.y * cosine
    );

    float2 rotatedUV = center + float2(rotated.x / aspectRatio, rotated.y);
    float2 toCenter = center - rotatedUV;
    float inwardStrength = vortexPull * falloff * strength;
    return rotatedUV + toCenter * inwardStrength;
}

float2 applySkyTwirl(float2 uv, float mask, constant FlowUniforms &uniforms) {
    float maskedStrength = uniforms.twirlStrength * smoothstep(0.25, 0.85, mask);
    uv = rotateSkyUV(uv, uniforms.twirl0, uniforms.time, maskedStrength, uniforms.aspectRatio, uniforms.vortexTightness, uniforms.vortexPull);
    uv = rotateSkyUV(uv, uniforms.twirl1, uniforms.time, maskedStrength, uniforms.aspectRatio, uniforms.vortexTightness, uniforms.vortexPull);
    uv = rotateSkyUV(uv, uniforms.twirl2, uniforms.time, maskedStrength, uniforms.aspectRatio, uniforms.vortexTightness, uniforms.vortexPull);
    return uv;
}

fragment float4 skyFlowFragment(
    VertexOut in [[stage_in]],
    texture2d<float> sourceTexture [[texture(0)]],
    texture2d<float> maskTexture [[texture(1)]],
    texture2d<float> noiseTexture [[texture(2)]],
    constant FlowUniforms &uniforms [[buffer(0)]]
) {
    constexpr sampler linearSampler(address::clamp_to_edge, filter::linear);

    float2 uv = in.texCoord;
    float mask = maskTexture.sample(linearSampler, uv).r;
    float2 twirledUV = applySkyTwirl(uv, mask, uniforms);

    float n1 = noiseTexture.sample(linearSampler, twirledUV * uniforms.scale + float2(uniforms.time * uniforms.speed, uniforms.time * 0.010)).r;
    float n2 = noiseTexture.sample(linearSampler, twirledUV * (uniforms.scale * 1.85) - float2(uniforms.time * 0.009, uniforms.time * uniforms.speed)).r;
    float2 offset = float2(n1 - 0.5, n2 - 0.5) * uniforms.strength * mask;

    float4 color = sourceTexture.sample(linearSampler, twirledUV + offset);
    color.a = smoothstep(0.05, 0.55, mask) * uniforms.opacity;
    return color;
}

fragment float4 waterRippleFragment(
    VertexOut in [[stage_in]],
    texture2d<float> sourceTexture [[texture(0)]],
    texture2d<float> maskTexture [[texture(1)]],
    texture2d<float> noiseTexture [[texture(2)]],
    constant FlowUniforms &uniforms [[buffer(0)]]
) {
    constexpr sampler linearSampler(address::clamp_to_edge, filter::linear);

    float2 uv = in.texCoord;
    float mask = maskTexture.sample(linearSampler, uv).r;
    float wave = sin((uv.y * uniforms.frequency) + (uniforms.time * uniforms.speed)) * uniforms.amplitude;
    float noise = noiseTexture.sample(linearSampler, uv * 8.0 + float2(uniforms.time * 0.05, 0.0)).r - 0.5;

    uv.x += (wave + noise * 0.003) * mask;

    float4 color = sourceTexture.sample(linearSampler, uv);
    color.a = smoothstep(0.05, 0.6, mask) * uniforms.opacity;
    return color;
}
