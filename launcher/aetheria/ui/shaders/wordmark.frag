#version 440
// The wordmark is a 127 x 31 block bitmap. Blocks are placed as work completes.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float reveal;    // blocks that exist at all, 0..1
    float built;     // blocks that are lit, 0..1
    float glow;      // 0..1, how strongly fresh blocks glow
    vec2 cells;
    vec4 tone;
    vec4 lamp;
};
layout(binding = 1) uniform sampler2D mask;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }

void main()
{
    vec2 cell = floor(qt_TexCoord0 * cells);
    float on = step(0.5, texture(mask, (cell + 0.5) / cells).r);
    float order = (cell.x / cells.x) * 0.86 + hash(cell) * 0.14;
    float here = smoothstep(order, order + 0.05, reveal * 1.06);
    float since = built * 1.04 - order;
    float lit = smoothstep(0.0, 0.012, since);
    float fresh = glow * lit * (1.0 - smoothstep(0.0, 0.16, since));
    // On arrival each block flashes lamp-yellow before settling.
    float arriving = here * (1.0 - smoothstep(order + 0.05, order + 0.30, reveal * 1.36));
    vec3 color = mix(tone.rgb, lamp.rgb, clamp(max(fresh, arriving * lit), 0.0, 1.0));
    float a = on * here * mix(0.17, 1.0, lit);
    fragColor = vec4(color * a, a) * qt_Opacity;
}
