#include <metal_stdlib>
using namespace metal;

struct VertexOut {
    float4 position [[position]];
    float2 texCoord;
};

vertex VertexOut kidsartCanvasVertex(uint vertexID [[vertex_id]]) {
    // Fullscreen triangle strip quad
    constexpr float2 positions[4] = {
        float2(-1.0,  1.0),
        float2( 1.0,  1.0),
        float2(-1.0, -1.0),
        float2( 1.0, -1.0)
    };
    constexpr float2 texCoords[4] = {
        float2(0.0, 0.0),
        float2(1.0, 0.0),
        float2(0.0, 1.0),
        float2(1.0, 1.0)
    };

    VertexOut out;
    out.position = float4(positions[vertexID], 0.0, 1.0);
    out.texCoord = texCoords[vertexID];
    return out;
}

fragment float4 kidsartCanvasFragment(
    VertexOut in [[stage_in]],
    texture2d<float> committedTex [[texture(0)]],
    texture2d<float> previewTex [[texture(1)]],
    constant bool &useNearest [[buffer(0)]]
) {
    constexpr sampler linearSampler(coord::normalized, address::clamp_to_edge, filter::linear);
    constexpr sampler nearestSampler(coord::normalized, address::clamp_to_edge, filter::nearest);

    float4 baseColor = useNearest
        ? committedTex.sample(nearestSampler, in.texCoord)
        : committedTex.sample(linearSampler, in.texCoord);

    float4 overlayColor = useNearest
        ? previewTex.sample(nearestSampler, in.texCoord)
        : previewTex.sample(linearSampler, in.texCoord);

    // Alpha-over composite preview layer onto committed canvas
    float outAlpha = overlayColor.a + baseColor.a * (1.0 - overlayColor.a);
    float3 outRGB = overlayColor.rgb * overlayColor.a + baseColor.rgb * baseColor.a * (1.0 - overlayColor.a);
    if (outAlpha > 0.0001) {
        outRGB /= outAlpha;
    }
    return float4(outRGB, outAlpha);
}
