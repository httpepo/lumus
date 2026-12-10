import Foundation

enum ShaderProgram {
    static let kernelName = "lumusKernel"
    static let maximumColors = 6
    static let uniformsByteCount = 144
    static let animationFileName = "animation.metal"
    static let kernelFileName = "lumus-kernel"

    static let animationCallLine: Int = {
        let lines = kernel.split(separator: "\n", omittingEmptySubsequences: false)
        let index = lines.firstIndex { $0.contains(animationCall) } ?? lines.startIndex
        return index + 1
    }()

    private static let animationCall = "animation(in);"

    static func source(animation: String) -> String {
        [
            prelude,
            "#line 1 \"\(animationFileName)\"",
            animation,
            "#line 1 \"\(kernelFileName)\"",
            kernel,
        ].joined(separator: "\n")
    }

    static let prelude = """
    #include <metal_stdlib>
    using namespace metal;

    struct LumusInput {
        float2 uv;
        float2 p;
        float2 pixel;
        float2 resolution;
        float aspect;
        float phase;
        float progress;
        float cycles;
        float intensity;
        float glow;
        int colorCount;
        int style;
        float3 colors[6];
    };

    constant int LUMUS_MAX_COLORS = 6;
    constant float2 LUMUS_HASH_SCALE = float2(123.34, 456.21);
    constant float LUMUS_HASH_SHIFT = 45.32;
    constant int LUMUS_FBM_OCTAVES = 5;
    constant float LUMUS_FBM_LACUNARITY = 2.0;
    constant float LUMUS_FBM_GAIN = 0.5;
    constant float2 LUMUS_FBM_OFFSET = float2(17.0, 31.0);

    float3 lumusPalette(LumusInput in, float t) {
        int count = in.colorCount;
        float x = saturate(t) * float(count - 1);
        float3 c = in.colors[0];
        for (int i = 0; i < LUMUS_MAX_COLORS - 1; i++) {
            if (i >= count - 1) { break; }
            c = mix(c, in.colors[i + 1], smoothstep(0.0, 1.0, saturate(x - float(i))));
        }
        return c;
    }

    float3 lumusColor(LumusInput in, int index) {
        return in.colors[clamp(index, 0, in.colorCount - 1)];
    }

    float lumusHash(float2 p) {
        float2 q = fract(p * LUMUS_HASH_SCALE);
        q += dot(q, q + LUMUS_HASH_SHIFT);
        return fract(q.x * q.y);
    }

    float lumusNoise(float2 p) {
        float2 cell = floor(p);
        float2 f = fract(p);
        float2 s = f * f * (3.0 - 2.0 * f);
        float a = lumusHash(cell);
        float b = lumusHash(cell + float2(1.0, 0.0));
        float c = lumusHash(cell + float2(0.0, 1.0));
        float d = lumusHash(cell + float2(1.0, 1.0));
        return mix(mix(a, b, s.x), mix(c, d, s.x), s.y);
    }

    float lumusFbm(float2 p) {
        float sum = 0.0;
        float total = 0.0;
        float amplitude = LUMUS_FBM_GAIN;
        for (int octave = 0; octave < LUMUS_FBM_OCTAVES; octave++) {
            sum += amplitude * lumusNoise(p);
            total += amplitude;
            p = p * LUMUS_FBM_LACUNARITY + LUMUS_FBM_OFFSET;
            amplitude *= LUMUS_FBM_GAIN;
        }
        return sum / total;
    }

    float2 lumusOrbit(LumusInput in, float radius) {
        return radius * float2(cos(in.phase), sin(in.phase));
    }

    float2x2 lumusRotation(float angle) {
        float c = cos(angle);
        float s = sin(angle);
        return float2x2(float2(c, s), float2(-s, c));
    }
    """

    static let kernel = """
    struct LumusUniforms {
        float4 colors[6];
        float phase;
        float aspect;
        float intensity;
        float glow;
        float grain;
        float colorCount;
        float style;
        float frameIndex;
        float progress;
        float cycles;
    };

    constant float LUMUS_GRAIN_STRENGTH = 0.08;
    constant float LUMUS_DITHER = 1.0 / 255.0;

    float lumusGrain(uint2 p, uint frame) {
        uint h = p.x * 1973u + p.y * 9277u + frame * 26699u;
        h = (h ^ (h >> 13)) * 1274126177u;
        h ^= h >> 16;
        return float(h & 0xFFFFu) / 65535.0;
    }

    LumusInput lumusInput(constant LumusUniforms &u, uint2 gid, float2 resolution) {
        LumusInput in;
        in.uv = (float2(gid) + 0.5) / resolution;
        in.p = float2((in.uv.x - 0.5) * u.aspect, 0.5 - in.uv.y);
        in.pixel = float2(gid);
        in.resolution = resolution;
        in.aspect = u.aspect;
        in.phase = u.phase;
        in.progress = u.progress;
        in.cycles = u.cycles;
        in.intensity = u.intensity;
        in.glow = u.glow;
        in.colorCount = int(u.colorCount);
        in.style = int(u.style);
        for (int i = 0; i < LUMUS_MAX_COLORS; i++) {
            in.colors[i] = u.colors[i].rgb;
        }
        return in;
    }

    kernel void lumusKernel(texture2d<float, access::write> output [[texture(0)]],
                            texture2d<float, access::read> elements [[texture(1)]],
                            constant LumusUniforms &u [[buffer(0)]],
                            uint2 gid [[thread_position_in_grid]]) {
        if (gid.x >= output.get_width() || gid.y >= output.get_height()) { return; }
        LumusInput in = lumusInput(u, gid, float2(output.get_width(), output.get_height()));
        float3 color = animation(in);
        float4 layer = elements.read(gid);
        color = color * (1.0 - layer.a) + layer.rgb;
        color += (lumusGrain(gid, uint(u.frameIndex)) - 0.5) * (LUMUS_DITHER + LUMUS_GRAIN_STRENGTH * u.grain);
        output.write(float4(saturate(color), 1.0), gid);
    }
    """
}
