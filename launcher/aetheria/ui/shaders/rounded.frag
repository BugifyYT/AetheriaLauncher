#version 440
// A texture inside a rounded rectangle, with an anti-aliased edge.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    vec2 size;
    vec2 crop;
};
layout(binding = 1) uniform sampler2D source;

void main()
{
    vec2 p = abs((qt_TexCoord0 - 0.5) * size) - size * 0.5 + radius;
    float d = length(max(p, 0.0)) + min(max(p.x, p.y), 0.0) - radius;
    float a = clamp(0.5 - d / max(fwidth(d), 0.0001), 0.0, 1.0);
    fragColor = texture(source, (qt_TexCoord0 - 0.5) * crop + 0.5) * a * qt_Opacity;
}
