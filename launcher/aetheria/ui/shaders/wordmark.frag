#version 440
// The wordmark is a 127 x 31 block bitmap. Blocks are placed as work completes.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float built;     // how many blocks are set, 0..1
    vec2 cells;
    vec4 tone;
};
layout(binding = 1) uniform sampler2D mask;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }

void main()
{
    vec2 cell = floor(qt_TexCoord0 * cells);
    float on = step(0.5, texture(mask, (cell + 0.5) / cells).r);
    float order = (cell.x / cells.x) * 0.86 + hash(cell) * 0.14;
    float a = on * mix(0.16, 1.0, smoothstep(0.0, 0.012, built * 1.04 - order));
    fragColor = vec4(tone.rgb * a, a) * qt_Opacity;
}
