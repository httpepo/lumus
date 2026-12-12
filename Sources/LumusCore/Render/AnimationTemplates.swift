import Foundation

public enum AnimationTemplates {
    public static let examples = [ripples, plasma, stripes, blobs, dither]

    public static let starter = CustomAnimation(name: String(localized: "Nova animação"), source: """
    constant float WAVE_FREQUENCY = 4.0;
    constant float WAVE_STRENGTH = 0.35;

    float3 animation(LumusInput in) {
        float wave = 0.5 + 0.5 * sin(in.p.x * WAVE_FREQUENCY + in.phase);
        float shade = mix(in.uv.y, wave, WAVE_STRENGTH * in.intensity);
        return lumusPalette(in, shade);
    }
    """)

    public static let ripples = CustomAnimation(name: String(localized: "Ondas"), source: """
    constant float RING_DENSITY = 22.0;
    constant float RINGS_PER_TURN = 2.0;
    constant float RING_CONTRAST = 0.18;
    constant float EDGE_DARKENING = 1.0;
    constant float WOBBLE_SCALE = 2.2;
    constant float WOBBLE_DRIFT = 0.8;
    constant float WOBBLE_DEPTH = 0.05;
    constant float CREST_SHARPNESS = 5.0;
    constant float CREST_LIGHT = 0.6;
    constant float CREST_FADE = 1.4;

    float3 animation(LumusInput in) {
        float2 drift = lumusOrbit(in, WOBBLE_DRIFT);
        float noise = lumusNoise(in.p * WOBBLE_SCALE + drift) - 0.5;
        float wobble = noise * WOBBLE_DEPTH * in.intensity;
        float distanceFromCenter = length(in.p) + wobble;

        float ringTravel = in.phase * RINGS_PER_TURN;
        float wave = sin(distanceFromCenter * RING_DENSITY - ringTravel);
        float ring = wave * RING_CONTRAST * in.intensity;
        float shade = saturate(distanceFromCenter * EDGE_DARKENING + ring);
        float3 color = lumusPalette(in, shade);

        float crest = pow(0.5 + 0.5 * wave, CREST_SHARPNESS);
        float fade = exp(-distanceFromCenter * CREST_FADE);
        return mix(color, float3(1.0), crest * fade * CREST_LIGHT * in.glow);
    }
    """)

    public static let plasma = CustomAnimation(name: String(localized: "Plasma"), source: """
    constant float PLASMA_SCALE = 3.2;
    constant float CENTER_SWING = 0.3;
    constant float BAND_COUNT = 1.4;
    constant float CALM_BANDS = 0.4;
    constant float HIGHLIGHT_SHARPNESS = 10.0;
    constant float HIGHLIGHT_LIGHT = 0.35;

    float3 animation(LumusInput in) {
        float2 p = in.p * PLASMA_SCALE;
        float turn = in.phase;
        float2 swing = float2(sin(turn), cos(2.0 * turn));
        float2 swingingCenter = swing * CENTER_SWING * PLASMA_SCALE;

        float field = sin(p.x + turn)
            + sin(0.8 * p.y - turn)
            + sin(0.6 * (p.x + p.y) + 2.0 * turn)
            + sin(1.4 * length(p - swingingCenter) - turn);

        float bandStrength = mix(CALM_BANDS, 1.0, in.intensity);
        float bands = 0.5 + 0.5 * sin(field * BAND_COUNT * bandStrength);
        float3 color = lumusPalette(in, bands);

        float highlight = pow(bands, HIGHLIGHT_SHARPNESS) * HIGHLIGHT_LIGHT;
        return mix(color, float3(1.0), highlight * in.glow);
    }
    """)

    public static let stripes = CustomAnimation(name: String(localized: "Listras"), source: """
    constant float STRIPE_ANGLE = 0.55;
    constant float STRIPES_ACROSS = 6.0;
    constant float STRIPES_PER_TURN = 1.0;
    constant float EDGE_SOFTNESS = 0.06;
    constant float SWAY_SCALE = 1.3;
    constant float SWAY_DRIFT = 0.7;
    constant float SWAY_DEPTH = 0.12;
    constant float SHADE_ALONG = 0.8;
    constant float SHEEN_SHARPNESS = 10.0;
    constant float SHEEN_LIGHT = 0.35;

    float3 animation(LumusInput in) {
        float2 p = lumusRotation(STRIPE_ANGLE) * in.p;
        float noise = lumusNoise(p * SWAY_SCALE + lumusOrbit(in, SWAY_DRIFT));
        float sway = (noise - 0.5) * SWAY_DEPTH * in.intensity;

        float turnsSoFar = in.phase / (2.0 * M_PI_F);
        float travel = turnsSoFar * STRIPES_PER_TURN;
        float stripe = fract((p.x + sway) * STRIPES_ACROSS - travel);

        float fromMiddle = abs(stripe * 2.0 - 1.0);
        float edgeOffset = fromMiddle - 0.5;
        float isPale = smoothstep(-EDGE_SOFTNESS, EDGE_SOFTNESS, edgeOffset);
        float along = saturate(0.5 + p.y * SHADE_ALONG);
        float3 paleStripe = lumusPalette(in, 0.2 * along);
        float3 deepStripe = lumusPalette(in, 0.55 + 0.45 * along);
        float3 color = mix(deepStripe, paleStripe, isPale);

        float nearEdge = 1.0 - abs(edgeOffset) * 2.0;
        float sheen = pow(nearEdge, SHEEN_SHARPNESS);
        return mix(color, float3(1.0), sheen * SHEEN_LIGHT * in.glow);
    }
    """)

    public static let blobs = CustomAnimation(name: String(localized: "Bolhas"), source: """
    constant int BLOB_COUNT = 7;
    constant float BLOB_SIZE = 0.12;
    constant float SPREAD = 0.85;
    constant float RISE_HEIGHT = 0.3;
    constant float SWAY_WIDTH = 0.12;
    constant float SURFACE = 1.0;
    constant float SOFTNESS = 0.05;
    constant float CLOSEST_DISTANCE = 0.0001;
    constant float WAX_TOP = 0.55;
    constant float WAX_BOTTOM = 0.95;
    constant float RIM_SHARPNESS = 6.0;
    constant float RIM_LIGHT = 0.45;

    float2 blobCenter(LumusInput in, int index) {
        float seed = float(index);
        float lane = (seed + 0.5) / float(BLOB_COUNT) - 0.5;
        float turn = in.phase * float(index % 2 + 1);
        float rise = sin(turn + seed * 2.1) * RISE_HEIGHT;
        float sway = cos(turn + seed * 1.3) * SWAY_WIDTH * in.intensity;
        return float2(lane * in.aspect * SPREAD + sway, rise);
    }

    float3 animation(LumusInput in) {
        float field = 0.0;
        for (int index = 0; index < BLOB_COUNT; index++) {
            float2 offset = in.p - blobCenter(in, index);
            float distanceSquared = max(dot(offset, offset), CLOSEST_DISTANCE);
            field += BLOB_SIZE * BLOB_SIZE / distanceSquared;
        }

        float aboveSurface = field - SURFACE;
        float inside = smoothstep(-SOFTNESS, SOFTNESS, aboveSurface);
        float3 lamp = lumusPalette(in, 0.1 + 0.25 * in.uv.y);
        float3 wax = lumusPalette(in, mix(WAX_TOP, WAX_BOTTOM, in.uv.y));
        float3 color = mix(lamp, wax, inside);

        float rim = exp(-abs(aboveSurface) * RIM_SHARPNESS);
        return mix(color, float3(1.0), rim * RIM_LIGHT * in.glow);
    }
    """)

    public static let dither = CustomAnimation(name: String(localized: "Pontilhado"), source: """
    constant float ROWS = 470.0;
    constant float SMALLEST_CELL_PIXELS = 1.0;
    constant uint BAYER_MASK = 3u;
    constant float BAYER_LEVELS = 16.0;
    constant float DENSEST_DENSITY = 0.7;
    constant float CLOUD_SCALE = 1.3;
    constant float CLOUD_DRIFT = 0.6;
    constant float DETAIL_RATIO = 2.3;
    constant float DETAIL_ANGLE = 0.9;
    constant float DETAIL_WEIGHT = 0.3;
    constant float CLOUD_FLOOR = 0.2;
    constant float CLOUD_CEILING = 0.8;
    constant float GLOW_BOTTOM = -0.5;
    constant float GLOW_TOP = 0.3;
    constant float BOTTOM_LIGHT = 0.18;
    constant float DARKEST_CLOUD = 0.45;
    constant float DIMMEST_DOT_TONE = 0.05;

    float bayerThreshold(float2 cell) {
        uint2 p = uint2(cell) & BAYER_MASK;
        uint crossed = p.x ^ p.y;
        uint rank = ((crossed & 1u) << 3) | ((p.y & 1u) << 2) | (crossed & 2u) | ((p.y & 2u) >> 1);
        return (float(rank) + 0.5) / BAYER_LEVELS;
    }

    float cloudsAt(LumusInput in, float2 p) {
        float2 drift = lumusOrbit(in, CLOUD_DRIFT * in.intensity);
        float broad = lumusNoise(p * CLOUD_SCALE + drift);
        float2 detailP = lumusRotation(DETAIL_ANGLE) * p * CLOUD_SCALE * DETAIL_RATIO;
        float detail = lumusNoise(detailP - drift);
        return smoothstep(CLOUD_FLOOR, CLOUD_CEILING, mix(broad, detail, DETAIL_WEIGHT));
    }

    float lightAt(LumusInput in, float2 p) {
        float fromTop = smoothstep(GLOW_BOTTOM, GLOW_TOP, p.y);
        float cloudLight = mix(DARKEST_CLOUD, 1.0, cloudsAt(in, p));
        return cloudLight * mix(BOTTOM_LIGHT, 1.0, fromTop);
    }

    float3 animation(LumusInput in) {
        float cellPixels = max(round(in.resolution.y / ROWS), SMALLEST_CELL_PIXELS);
        float2 cell = floor(in.pixel / cellPixels);
        float2 cellUV = (cell + 0.5) * cellPixels / in.resolution;
        float2 cellP = float2((cellUV.x - 0.5) * in.aspect, 0.5 - cellUV.y);
        float light = lightAt(in, cellP);

        float density = light * DENSEST_DENSITY;
        if (density <= bayerThreshold(cell)) { return lumusPalette(in, 0.0); }
        return lumusPalette(in, mix(DIMMEST_DOT_TONE, 1.0, light));
    }
    """)
}
