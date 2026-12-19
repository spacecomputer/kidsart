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

// MARK: - GPU Metal Compute Electric Mixer Kernels (v2.0.0)

struct MixerComputeParams {
    uint width;
    uint height;
    uint alternate;
    uint seed;
};

kernel void mixerInvertKernel(
    texture2d<float, access::read> srcTex [[texture(0)]],
    texture2d<float, access::write> dstTex [[texture(1)]],
    constant MixerComputeParams &params [[buffer(0)]],
    uint2 gid [[thread_position_in_grid]]
) {
    if (gid.x >= params.width || gid.y >= params.height) { return; }
    float4 p = srcTex.read(gid);
    float3 outRGB;
    if (params.alternate != 0) {
        if (p.r > 0.96 && p.g > 0.96 && p.b > 0.96) {
            outRGB = float3(20.0 / 255.0, 16.0 / 255.0, 54.0 / 255.0);
        } else if (p.r < 0.08 && p.g < 0.08 && p.b < 0.08) {
            outRGB = float3(0.0, 245.0 / 255.0, 1.0);
        } else {
            constexpr float halfByte = 128.0 / 255.0;
            constexpr float boostByte = 64.0 / 255.0;
            outRGB = float3(
                p.r >= halfByte ? (1.0 - p.r) * 2.0 : min(1.0, p.r + boostByte),
                p.g >= halfByte ? (1.0 - p.g) * 2.0 : min(1.0, p.g + boostByte),
                p.b >= halfByte ? (1.0 - p.b) * 2.0 : min(1.0, p.b + boostByte)
            );
        }
    } else {
        outRGB = 1.0 - p.rgb;
    }
    dstTex.write(float4(outRGB, p.a), gid);
}

kernel void mixerPixelateKernel(
    texture2d<float, access::read> srcTex [[texture(0)]],
    texture2d<float, access::write> dstTex [[texture(1)]],
    constant MixerComputeParams &params [[buffer(0)]],
    uint2 gid [[thread_position_in_grid]]
) {
    if (gid.x >= params.width || gid.y >= params.height) { return; }
    uint block = params.alternate != 0 ? 36 : 18;
    uint sx = min(params.width - 1, (gid.x / block) * block + block / 2);
    uint sy = min(params.height - 1, (gid.y / block) * block + block / 2);
    dstTex.write(srcTex.read(uint2(sx, sy)), gid);
}

kernel void mixerKaleidoscopeKernel(
    texture2d<float, access::read> srcTex [[texture(0)]],
    texture2d<float, access::write> dstTex [[texture(1)]],
    constant MixerComputeParams &params [[buffer(0)]],
    uint2 gid [[thread_position_in_grid]]
) {
    if (gid.x >= params.width || gid.y >= params.height) { return; }
    uint midX = params.width / 2;
    uint midY = params.height / 2;
    uint sx = gid.x < midX ? gid.x : min(params.width - 1, (2 * midX > gid.x + 1) ? (2 * midX - 1 - gid.x) : 0);
    uint sy = gid.y < midY ? gid.y : min(params.height - 1, (2 * midY > gid.y + 1) ? (2 * midY - 1 - gid.y) : 0);
    if (params.alternate != 0) {
        float halfW = max(1.0, float(midX));
        float halfH = max(1.0, float(midY));
        float nx = float(sx) / halfW;
        float ny = float(sy) / halfH;
        if (ny > nx) {
            sx = min(params.width - 1, uint(round(ny * halfW)));
            sy = min(params.height - 1, uint(round(nx * halfH)));
        }
    }
    dstTex.write(srcTex.read(uint2(sx, sy)), gid);
}

kernel void mixerSwirlKernel(
    texture2d<float, access::read> srcTex [[texture(0)]],
    texture2d<float, access::write> dstTex [[texture(1)]],
    constant MixerComputeParams &params [[buffer(0)]],
    uint2 gid [[thread_position_in_grid]]
) {
    if (gid.x >= params.width || gid.y >= params.height) { return; }
    float cx = float(params.width) * 0.5;
    float cy = float(params.height) * 0.5;
    float maxR = float(min(params.width, params.height)) * 0.5;
    float dx = float(gid.x) - cx;
    float dy = float(gid.y) - cy;
    float dist = length(float2(dx, dy));
    if (dist < maxR && maxR > 1.0) {
        float factor = 1.0 - (dist / maxR);
        float strength = params.alternate != 0 ? -3.8 : 2.6;
        float theta = factor * factor * strength;
        float c = cos(theta);
        float s = sin(theta);
        int sx = clamp(int(round(cx + dx * c - dy * s)), 0, int(params.width) - 1);
        int sy = clamp(int(round(cy + dx * s + dy * c)), 0, int(params.height) - 1);
        dstTex.write(srcTex.read(uint2(uint(sx), uint(sy))), gid);
    } else {
        dstTex.write(srcTex.read(gid), gid);
    }
}

kernel void mixerHallOfMirrorsKernel(
    texture2d<float, access::read> srcTex [[texture(0)]],
    texture2d<float, access::write> dstTex [[texture(1)]],
    constant MixerComputeParams &params [[buffer(0)]],
    uint2 gid [[thread_position_in_grid]]
) {
    if (gid.x >= params.width || gid.y >= params.height) { return; }
    uint tiles = params.alternate != 0 ? 3 : 2;
    uint sx = (gid.x * tiles) % max(1u, params.width);
    uint sy = (gid.y * tiles) % max(1u, params.height);
    dstTex.write(srcTex.read(uint2(sx, sy)), gid);
}

kernel void mixerOceanWaveKernel(
    texture2d<float, access::read> srcTex [[texture(0)]],
    texture2d<float, access::write> dstTex [[texture(1)]],
    constant MixerComputeParams &params [[buffer(0)]],
    uint2 gid [[thread_position_in_grid]]
) {
    if (gid.x >= params.width || gid.y >= params.height) { return; }
    float amp = params.alternate != 0 ? 30.0 : 18.0;
    float freqX = params.alternate != 0 ? 0.11 : 0.065;
    float freqY = params.alternate != 0 ? 0.095 : 0.05;
    float waveX = sin(float(gid.y) * freqX) * amp;
    float waveY = cos(float(gid.x) * freqY) * amp * (params.alternate != 0 ? 0.85 : 0.45);
    int sx = clamp(int(round(float(gid.x) + waveX)), 0, int(params.width) - 1);
    int sy = clamp(int(round(float(gid.y) + waveY)), 0, int(params.height) - 1);
    dstTex.write(srcTex.read(uint2(uint(sx), uint(sy))), gid);
}

kernel void mixerColorSwitcherooKernel(
    texture2d<float, access::read> srcTex [[texture(0)]],
    texture2d<float, access::write> dstTex [[texture(1)]],
    constant MixerComputeParams &params [[buffer(0)]],
    uint2 gid [[thread_position_in_grid]]
) {
    if (gid.x >= params.width || gid.y >= params.height) { return; }
    float4 p = srcTex.read(gid);
    if (p.r > 0.96 && p.g > 0.96 && p.b > 0.96) {
        dstTex.write(p, gid);
        return;
    }
    float3 outRGB;
    if (params.alternate != 0) {
        outRGB = float3(1.0 - p.b, 1.0 - p.r, 1.0 - p.g);
    } else if ((params.seed & 1u) == 0u) {
        outRGB = float3(p.g, p.b, p.r);
    } else {
        outRGB = float3(p.b, p.r, p.g);
    }
    dstTex.write(float4(outRGB, p.a), gid);
}
