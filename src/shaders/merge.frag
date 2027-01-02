// MergeGroup: up to six rounded rects (capsules) drawn as one shape, their signed distance fields blended with a
// polynomial smooth-minimum of `smoothness` px, so capsules that come close grow a liquid bridge and fuse (metaball /
// SDF merge). Filled with `fill`, a soft inner highlight, a rim of `rimColor`, and, with prism > 0, a chromatic rim.
#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 boxSize;
    float count;
    float smoothness; // px
    vec4 r0; vec4 r1; vec4 r2; vec4 r3; vec4 r4; vec4 r5; // centre x, y, half width, half height (px)
    vec4 rad0;        // corner radii of shapes 0-3
    vec4 rad1;        // corner radii of shapes 4-5 (z, w unused)
    vec4 fill;        // premultiplied
    vec4 rimColor;    // premultiplied
    float rimWidth;
    float prism;      // 0-1 chromatic rim
    vec2 lightDir;
};

float sdBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float smin(float a, float b, float k) {
    float hh = clamp(0.5 + 0.5 * (b - a) / max(k, 1e-3), 0.0, 1.0);
    return mix(b, a, hh) - k * hh * (1.0 - hh);
}
float one(vec2 p, vec4 rc, float rr) {
    return sdBox(p - rc.xy, rc.zw, min(rr, min(rc.z, rc.w)));
}
float field(vec2 p) {
    float d = 1e5;
    if (count > 0.5) d = one(p, r0, rad0.x);
    if (count > 1.5) d = smin(d, one(p, r1, rad0.y), smoothness);
    if (count > 2.5) d = smin(d, one(p, r2, rad0.z), smoothness);
    if (count > 3.5) d = smin(d, one(p, r3, rad0.w), smoothness);
    if (count > 4.5) d = smin(d, one(p, r4, rad1.x), smoothness);
    if (count > 5.5) d = smin(d, one(p, r5, rad1.y), smoothness);
    return d;
}

void main() {
    vec2 p = qt_TexCoord0 * boxSize;
    float d = field(p);
    float inside = clamp(0.5 - d, 0.0, 1.0);
    if (inside <= 0.0) { fragColor = vec4(0.0); return; }
    vec2 e = vec2(1.0, 0.0);
    vec2 g = vec2(field(p + e.xy) - field(p - e.xy), field(p + e.yx) - field(p - e.yx));
    vec2 n = length(g) > 1e-4 ? normalize(g) : vec2(0.0, -1.0);
    float rim = 1.0 - smoothstep(0.0, max(rimWidth, 0.5), -d);
    float lit = max(dot(n, lightDir), 0.0);
    vec4 col = fill;
    col += vec4(1.0) * 0.06 * (1.0 - smoothstep(0.0, 8.0, -d)) * lit * fill.a; // the curved edge gathers light
    vec4 rc = rimColor * rim * (0.45 + 0.55 * lit);
    if (prism > 0.0) {
        vec3 hue = 0.62 + 0.38 * cos(atan(n.y, n.x) * 2.0 + vec3(0.0, 2.094, 4.189));
        rc = mix(rc, vec4(hue, 1.0) * rim * (0.6 + 0.4 * lit), prism);
    }
    col = rc + col * (1.0 - rc.a);
    fragColor = col * inside * qt_Opacity;
}
