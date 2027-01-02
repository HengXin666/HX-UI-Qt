// PrismEdge: a chromatic (liquid-metal) rim on a rounded rect: a thin band inside the edge whose hue walks round
// the shape with the SDF normal's angle (shifted by `phase`, which a moving thumb advances), brightest where the
// rim faces lightDir. With a source it also splits the content under the band into R / G / B along the normal.
#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 boxSize;
    float radius;
    float rimWidth;  // px
    float strength;  // 0-1
    float phase;     // radians
    float split;     // px of RGB split of the source under the band
    float hasSource;
    vec2 lightDir;
};
layout(binding = 1) uniform sampler2D source;

float sdBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
    vec2 h = boxSize * 0.5;
    vec2 p = qt_TexCoord0 * boxSize - h;
    float r = min(radius, min(h.x, h.y));
    float d = sdBox(p, h, r);
    float inside = clamp(0.5 - d, 0.0, 1.0);
    float band = inside * (1.0 - smoothstep(0.0, max(rimWidth, 0.5), -d));
    if (band <= 0.0) { fragColor = vec4(0.0); return; }
    vec2 e = vec2(1.0, 0.0);
    vec2 g = vec2(sdBox(p + e.xy, h, r) - sdBox(p - e.xy, h, r), sdBox(p + e.yx, h, r) - sdBox(p - e.yx, h, r));
    vec2 n = length(g) > 1e-4 ? normalize(g) : vec2(0.0, -1.0);
    float a = atan(n.y, n.x) + phase;
    vec3 hue = 0.62 + 0.38 * cos(a * 2.0 + vec3(0.0, 2.094, 4.189)); // two pastel spectra round the shape (no dark hues)
    float lit = max(dot(n, lightDir), 0.0);
    vec3 rgb = mix(hue, vec3(1.0), 0.35 * lit);
    float alpha = band * strength * (0.55 + 0.45 * lit);
    vec4 outc = vec4(rgb * alpha, alpha);
    if (hasSource > 0.5) {
        vec2 o = n * split / boxSize;
        vec4 c = texture(source, qt_TexCoord0);
        vec4 s = vec4(texture(source, qt_TexCoord0 + o).r, c.g, texture(source, qt_TexCoord0 - o).b, c.a);
        outc = outc + s * band * (1.0 - outc.a);
    }
    fragColor = outc * qt_Opacity;
}
