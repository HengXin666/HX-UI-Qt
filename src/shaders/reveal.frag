// Theme reveal: the old frame (`source`) stays drawn outside a circle of `revealRadius` around `center`; inside it
// is transparent, so the new theme underneath shows through. A 1.5 px soft edge keeps the wave front smooth.
#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 boxSize;
    vec2 center;
    float revealRadius;
};
layout(binding = 1) uniform sampler2D source;

void main() {
    float d = length(qt_TexCoord0 * boxSize - center) - revealRadius;
    float keep = smoothstep(-0.75, 0.75, d);
    fragColor = texture(source, qt_TexCoord0) * (keep * qt_Opacity);
}
