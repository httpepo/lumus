import Foundation

enum LiquidShader {
    static let functionName = "liquid"
    static let maximumColors = 6
    static let uniformsByteCount = 144

    static let source = """
    #include <metal_stdlib>
    using namespace metal;

    struct Uniforms {
        float4 colors[6];
        float4 headlineColor;
        float phase;
        float aspect;
        float intensity;
        float glow;
        float grain;
        float colorCount;
        float style;
        float frameIndex;
    };

    constant int STYLE_AURORA = 1;
    constant int STYLE_MESH = 2;
    constant float FIELD_SCALE = 3.1;
    constant float GRADIENT_STEP = 0.003;
    constant float SLOPE_SCALE = 2.2;
    constant float STAGE_WEIGHT = 0.22;
    constant float SHADOW_STRENGTH = 0.45;
    constant float LIT_STRENGTH = 0.30;
    constant float BROAD_SHININESS = 8.0;
    constant float BROAD_SPECULAR = 0.35;
    constant float SHARP_SHININESS = 60.0;
    constant float SHARP_SPECULAR = 0.55;
    constant float VEIN_SHARPNESS = 7.0;
    constant float VEIN_STRENGTH = 0.22;
    constant float VEIN_HALO_SHARPNESS = 2.5;
    constant float VEIN_HALO_STRENGTH = 0.10;
    constant float CENTER_GLOW_FALLOFF = 2.2;
    constant float CENTER_GLOW_STRENGTH = 0.30;
    constant float VIGNETTE_STRENGTH = 0.25;
    constant float VIGNETTE_SHADE = 0.92;
    constant float GRAIN_STRENGTH = 0.08;
    constant float DITHER = 1.0 / 255.0;
    constant float3 LIGHT_DIRECTION = float3(-0.45, 0.55, 0.70);

    float3 palette(constant Uniforms &u, float s) {
        int count = int(u.colorCount);
        float x = saturate(s) * float(count - 1);
        float3 c = u.colors[0].rgb;
        for (int i = 0; i < 5; i++) {
            if (i >= count - 1) { break; }
            c = mix(c, u.colors[i + 1].rgb, smoothstep(0.0, 1.0, saturate(x - float(i))));
        }
        return c;
    }

    float2 stylize(float2 p, int style) {
        if (style == STYLE_AURORA) { return float2(p.x * 0.55, p.y * 1.4); }
        if (style == STYLE_MESH) { return p * 0.7; }
        return p;
    }

    float2 flow(float2 p, float th, float amp) {
        p += amp * 0.42 * float2(sin(1.05 * p.y + th + 0.3), cos(0.85 * p.x - th + 1.7));
        p += amp * 0.28 * float2(sin(1.65 * p.y - 2.0 * th + 2.1), cos(1.45 * p.x + th + 0.4));
        p += amp * 0.17 * float2(sin(2.55 * p.y + th + 4.2), cos(2.35 * p.x - 2.0 * th + 3.3));
        p += amp * 0.10 * float2(sin(3.60 * p.y - th + 1.1), cos(3.30 * p.x + th + 5.0));
        return p;
    }

    float heightAt(float2 q, int style) {
        if (style == STYLE_AURORA) { return 0.5 + 0.42 * sin(1.6 * q.y + 0.7 * sin(0.9 * q.x)); }
        if (style == STYLE_MESH) {
            return 0.5 + 0.25 * sin(0.9 * q.x + 0.4) + 0.25 * cos(0.8 * q.y - 0.8);
        }
        return 0.5 + 0.30 * sin(1.35 * q.x + 0.4) * cos(0.90 * q.y - 0.3)
            + 0.20 * sin(1.10 * q.y + 0.60 * q.x - 0.8);
    }

    float hash(uint2 p, uint frame) {
        uint h = p.x * 1973u + p.y * 9277u + frame * 26699u;
        h = (h ^ (h >> 13)) * 1274126177u;
        h ^= h >> 16;
        return float(h & 0xFFFFu) / 65535.0;
    }

    kernel void liquid(texture2d<float, access::write> output [[texture(0)]],
                       texture2d<float, access::read> headline [[texture(1)]],
                       constant Uniforms &u [[buffer(0)]],
                       uint2 gid [[thread_position_in_grid]]) {
        uint width = output.get_width();
        uint height = output.get_height();
        if (gid.x >= width || gid.y >= height) { return; }

        int style = int(u.style);
        float2 uv = (float2(gid) + 0.5) / float2(width, height);
        float2 centered = float2((uv.x - 0.5) * u.aspect, 0.5 - uv.y);
        float2 p = stylize(centered * FIELD_SCALE, style);
        float th = u.phase;
        float amp = u.intensity;

        float2 q = flow(p, th, amp);
        float h = heightAt(q, style);
        float hx = heightAt(flow(p + float2(GRADIENT_STEP, 0.0), th, amp), style);
        float hy = heightAt(flow(p + float2(0.0, GRADIENT_STEP), th, amp), style);
        float2 slope = float2(h - hx, h - hy) / GRADIENT_STEP * SLOPE_SCALE;
        float3 normal = normalize(float3(slope, 1.0));

        float3 color = palette(u, mix(smoothstep(0.1, 0.9, h), uv.x, STAGE_WEIGHT));
        float3 light = normalize(LIGHT_DIRECTION);
        float3 halfway = normalize(light + float3(0.0, 0.0, 1.0));
        float facing = saturate(dot(normal, halfway));
        float relief = dot(normal, light) - light.z;
        color = mix(color, palette(u, 1.0), saturate(-relief) * SHADOW_STRENGTH);
        color = mix(color, float3(1.0), saturate(relief) * LIT_STRENGTH * u.glow);
        color = mix(color, float3(1.0), pow(facing, BROAD_SHININESS) * BROAD_SPECULAR * u.glow);
        color = mix(color, float3(1.0), pow(facing, SHARP_SHININESS) * SHARP_SPECULAR * u.glow);

        float distanceToVein = abs(sin(2.0 * q.x - 1.4 * q.y + 0.7));
        float vein = exp(-distanceToVein * VEIN_SHARPNESS) * VEIN_STRENGTH;
        float veinHalo = exp(-distanceToVein * VEIN_HALO_SHARPNESS) * VEIN_HALO_STRENGTH;
        float veins = style == STYLE_MESH ? 0.0 : vein + veinHalo;
        color = mix(color, float3(1.0), veins * u.glow);
        float centerGlow = exp(-dot(centered, centered) * CENTER_GLOW_FALLOFF) * CENTER_GLOW_STRENGTH;
        color = mix(color, palette(u, 0.0), centerGlow);
        float edge = smoothstep(0.9, 1.45, length((uv - 0.5) * 2.0));
        color = mix(color, palette(u, 1.0) * VIGNETTE_SHADE, edge * VIGNETTE_STRENGTH);

        color = mix(color, u.headlineColor.rgb, headline.read(gid).r);
        color += (hash(gid, uint(u.frameIndex)) - 0.5) * (DITHER + GRAIN_STRENGTH * u.grain);

        output.write(float4(saturate(color), 1.0), gid);
    }
    """
}
