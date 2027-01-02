// WaterSurface glass: refracts `source` (the backdrop under the pane) by the normals of a height map (HxWaterField
// output "height": g / b = slope), adds a glass tint and a specular glint where the slope faces lightDir, inside a
// rounded rect. hasSource 0: only the tint and the glints (over a compositor-blurred or plain surface).
#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 boxSize;
    float radius;
    float refraction; // px per unit slope
    float hasSource;
    vec2 lightDir;
    vec4 tint;        // premultiplied
    vec4 specColor;   // non-premultiplied
};
layout(binding = 1) uniform sampler2D heightMap;
layout(binding = 2) uniform sampler2D source;

float sdBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
    vec2 h = boxSize * 0.5;
    vec2 p = qt_TexCoord0 * boxSize - h;
    float d = sdBox(p, h, min(radius, min(h.x, h.y)));
    float inside = clamp(0.5 - d, 0.0, 1.0);
    if (inside <= 0.0) { fragColor = vec4(0.0); return; }
    vec2 slope = texture(heightMap, qt_TexCoord0).gb * 2.0 - 1.0;
    vec4 col = tint;
    if (hasSource > 0.5) {
        vec4 c = texture(source, qt_TexCoord0 + slope * refraction / boxSize);
        col = vec4(mix(c.rgb, tint.rgb / max(tint.a, 1e-3), tint.a), 1.0);
    }
    float glint = clamp(-dot(slope, lightDir) * 3.0, 0.0, 1.0);
    float shade = clamp(dot(slope, lightDir) * 2.0, 0.0, 1.0);
    float sa = glint * specColor.a;
    col = vec4(col.rgb * (1.0 - sa) * (1.0 - shade * 0.25) + specColor.rgb * sa, col.a + sa * (1.0 - col.a));
    fragColor = col * inside * qt_Opacity;
}
