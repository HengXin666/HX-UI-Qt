// GlassLens: a rounded glass lens over `source` (the content under it, captured at the lens's own rect). Inside
// the rounded-rect SDF the content is magnified about the centre, pulled inward near the rim (refraction along the
// SDF normal, strongest at the edge), split into R / G / B along the normal there (dispersion), laid over a glass
// tint, and lit by a thin specular rim from lightDir. hasSource 0: only the tint and the rim (a plain glass bead).
#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 boxSize;        // px
    float radius;        // px
    float magnification; // 1 = none, 1.3 = content 30 % larger at the centre
    float refraction;    // px pulled inward at the rim
    float bezel;         // px width of the refracting band
    float dispersion;    // px of R / B split at the rim
    float specular;      // 0-1
    float hasSource;
    vec2 lightDir;       // unit, y down
    vec4 tint;           // premultiplied glass body
    vec4 specColor;      // non-premultiplied rim light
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
    if (inside <= 0.0) { fragColor = vec4(0.0); return; }
    vec2 e = vec2(1.0, 0.0);
    vec2 g = vec2(sdBox(p + e.xy, h, r) - sdBox(p - e.xy, h, r), sdBox(p + e.yx, h, r) - sdBox(p - e.yx, h, r));
    vec2 n = length(g) > 1e-4 ? normalize(g) : vec2(0.0);
    float depth = clamp(-d / max(bezel, 1.0), 0.0, 1.0);
    float lens = (1.0 - depth) * (1.0 - depth);

    vec4 col = tint;
    if (hasSource > 0.5) {
        vec2 q = p / max(magnification, 0.05) - n * refraction * lens; // magnify, then bend at the rim
        vec2 uv = (q + h) / boxSize;
        vec2 split = n * dispersion * lens / boxSize;
        vec4 cg = texture(source, uv);
        float cr = texture(source, uv + split).r;
        float cb = texture(source, uv - split).b;
        vec4 content = vec4(cr, cg.g, cb, cg.a);
        col = content + tint * (1.0 - content.a);   // premultiplied "over"
    }
    float rim = 1.0 - smoothstep(0.0, 1.5, -d);
    float lit = max(dot(n, lightDir), 0.0);
    float back = max(dot(n, -lightDir), 0.0);
    float spec = (rim * (0.3 + 0.7 * pow(lit, 1.5) + 0.3 * back) + lens * 0.12 * max(lit, 0.25)) * specular;
    float sa = clamp(spec * specColor.a, 0.0, 1.0);
    col = vec4(col.rgb * (1.0 - sa) + specColor.rgb * sa, col.a + sa * (1.0 - col.a));
    fragColor = col * inside * qt_Opacity;
}
