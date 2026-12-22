#version 440
// The realm: one painting, relit by the hour, brought to life by a hand-made
// scene map (depth / waterfalls / lamps) and air map (mist / stars / sun).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float life;      // 0 dormant .. 1 awake
    float night;
    float dawn;
    float day;
    float dim;       // 0 none .. 1 black
    float aspect;    // item width / height
    vec2 origin;     // top-left of the visible crop, in painting uv
    vec2 span;       // size of the visible crop, in painting uv
    vec2 pointer;    // -1..1
};
layout(binding = 1) uniform sampler2D art;
layout(binding = 2) uniform sampler2D sceneMap;
layout(binding = 3) uniform sampler2D airMap;
layout(binding = 4) uniform sampler2D grades;

const vec2 ART = vec2(1817.0, 866.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p)
{
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
vec3 grade(float l, float row) { return texture(grades, vec2(clamp(l, 0.004, 0.996), (row + 0.5) / 4.0)).rgb; }

void main()
{
    vec2 uv = origin + qt_TexCoord0 * span;

    // Parallax: near things travel further than the sky.
    vec2 shift = pointer * vec2(0.0062, 0.0070);
    float depth = texture(sceneMap, uv).r;
    depth = texture(sceneMap, uv - shift * depth).r;
    uv -= shift * depth;

    vec3 map = texture(sceneMap, uv).rgb;
    vec3 air = texture(airMap, uv).rgb;

    // Mist rolls, very slowly.
    vec2 drift = vec2(noise(uv * 7.0 + vec2(time * 0.035, 0.0)), noise(uv * 7.0 + vec2(4.0, time * 0.028))) - 0.5;
    vec3 c = texture(art, uv + drift * air.r * 0.011).rgb;

    // Waterfalls: streaks quantised to the painting's own pixel grid.
    vec2 cell = floor(uv * ART / vec2(3.0, 5.0));
    float streak = noise(vec2(cell.x * 1.7, cell.y * 0.35 - time * 5.5));
    c += map.g * (streak - 0.42) * 0.34;

    float l = dot(c, vec3(0.299, 0.587, 0.114));
    vec3 chroma = c - l;

    // Hours.
    vec3 lit = c;
    vec3 vDawn = mix(grade(l, 1.0), c, 0.45);
    vec3 vDay = grade(pow(l, 0.78), 2.0) + chroma * vec3(0.42, 0.55, 0.20);
    vDay = mix(vDay, c, map.b * 0.6) - air.g * 0.10;
    vec3 vNight = mix(grade(l, 0.0), c * vec3(0.45, 0.55, 0.95), 0.20);
    lit = mix(lit, vDawn, dawn);
    lit = mix(lit, vDay, day);
    lit = mix(lit, vNight, night);

    // Lamps: every window keeps its own rhythm.
    vec2 pane = floor(uv * ART / 9.0);
    float who = hash(pane);
    float flicker = 0.90 + 0.13 * noise(vec2(who * 90.0, time * (0.5 + who * 1.6)));
    vec3 lampColor = c * vec3(1.10, 1.02, 0.92) * flicker;
    lit = mix(lit, lampColor, map.b * mix(0.35, 1.0, max(night, 0.4)));

    // Stars.
    float tw = 0.5 + 0.5 * sin(time * (0.7 + hash(floor(uv * ART / 4.0)) * 2.1) + hash(floor(uv * ART / 4.0) + 3.0) * 6.28);
    lit += air.g * (tw - 0.45) * (0.16 + 0.40 * night) * (1.0 - day);

    // Dormant realm: light returns outwards from the sun, lamps come on one by one.
    if (life < 0.9995) {
        vec3 asleep = grade(l, 3.0);
        vec2 sun = vec2(0.5485, 0.449);
        float reach = length((uv - sun) * vec2(ART.x / ART.y, 1.0)) / 1.25;
        float edge = reach + (noise(floor(uv * ART / 10.0) * 0.35) - 0.5) * 0.16;
        float awake = smoothstep(edge, edge + 0.14, life * 1.30 - 0.02);
        asleep = mix(asleep, lampColor * 0.95, map.b * step(who * 0.96 + 0.02, life + 0.05));
        lit = mix(asleep, lit, awake);
    }

    // A few drifting embers, square like everything else here.
    vec2 q = vec2(qt_TexCoord0.x * aspect, qt_TexCoord0.y);
    for (int i = 0; i < 9; ++i) {
        float s = float(i) + 1.0;
        vec2 p = vec2(fract(hash(vec2(s, 1.0)) + time * 0.0045 * (0.4 + hash(vec2(s, 2.0)))) * aspect,
                      0.58 + 0.40 * hash(vec2(s, 3.0)) + 0.025 * sin(time * 0.32 + s * 2.1));
        p.x += 0.02 * sin(time * 0.21 + s);
        p += pointer * 0.006;
        vec2 e = abs(q - p);
        float r = 0.0018 + 0.0012 * hash(vec2(s, 4.0));
        float pulse = smoothstep(0.15, 0.9, 0.5 + 0.5 * sin(time * (0.35 + 0.4 * hash(vec2(s, 5.0))) + s * 1.7));
        float box = 1.0 - smoothstep(r, r + 0.0008, max(e.x, e.y));
        float halo = exp(-dot(e, e) * 9000.0) * 0.32;
        lit += vec3(1.0, 0.80, 0.42) * (box + halo) * pulse * life;
    }

    // A lid of shade so the bar stays readable over any sky.
    lit *= mix(0.62, 1.0, smoothstep(0.0, 0.13, qt_TexCoord0.y));
    lit *= 1.0 - dim;
    fragColor = vec4(clamp(lit, 0.0, 1.0), 1.0) * qt_Opacity;
}
