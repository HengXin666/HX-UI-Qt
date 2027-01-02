// ChartEffects light (X @uixmat "shader reveal"): the chart's marks (`source`, premultiplied) drawn with
//  - reveal: marks left of the sweep head are inked in (a soft edge), a band of light rides the head (the head runs
//    from -band to 1 + band across the plot, so the light enters and leaves the plot whole), marks-only (alpha-masked)
//  - glow: light wakes in the marks around `pointer` (uv), radius `glowRadius` (in plot heights), by `glow` 0..1
// The light is added to the marks' own colour toward `light` (a Theme colour); nothing outside the marks lights up.
#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float head;      // sweep head, 0..1 across the plot (uv.x)
    float band;      // half width of the light band, uv units
    float revealing; // 1 while the sweep runs (marks right of the head hidden), 0 after
    float glow;      // hover light 0..1
    float glowRadius;
    float aspect;    // plot width / height
    vec2 pointer;    // uv
    vec4 light;      // light colour (premultiplied by its alpha in QML: a Theme colour)
};
layout(binding = 1) uniform sampler2D source;

void main() {
    vec2 uv = qt_TexCoord0;
    vec4 c = texture(source, uv);
    float ink = mix(1.0, smoothstep(head + band * 0.35, head - band * 0.35, uv.x), revealing);
    float dx = (uv.x - head) / max(band, 1e-4);
    float sweep = revealing * exp(-dx * dx * 2.2);
    vec2 d = (uv - pointer) * vec2(aspect, 1.0);
    float r = max(glowRadius, 1e-4);
    float hover = glow * exp(-dot(d, d) / (r * r));
    float l = clamp(sweep * 0.9 + hover * 0.55, 0.0, 1.0);
    vec4 lit = c * ink;
    // toward the light colour, in proportion to the mark's coverage (alpha), so the plot's empty area stays empty
    lit.rgb = mix(lit.rgb, light.rgb * lit.a, l * 0.75) + light.rgb * c.a * sweep * 0.25;
    fragColor = lit * qt_Opacity;
}
