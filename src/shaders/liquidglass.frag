// Liquid Glass (Apple, WWDC25 "Meet Liquid Glass"): a rounded pane that lenses what is behind it. Over `source`
// (the backdrop under the pane, mipmapped): a soft blur, refraction that pulls the content inward near the rim
// (displacement along the normal of the rounded-rect SDF, strongest at the edge), a faint chromatic fringe there,
// a tint that adapts to the backdrop's luminance (tintDark over dark content, tintLight over light), and a thin
// specular rim lit from lightDir (both diagonals, the far one dimmer). hasSource 0: no backdrop (the compositor
// blurs behind the window): only the tint and the rim are drawn, premultiplied, over whatever is below.
// Approach adapted from liquid-glass-linux and liquidglass (MIT); see NOTICE.
#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 boxSize;     // px
    float radius;     // px
    float refraction; // px: displacement at the rim
    float bezel;      // px: width of the lensing band
    float blurLod;    // mip level of the backdrop blur (0 = sharp)
    float dispersion; // 0-1: chromatic fringe in the band
    float rimWidth;   // px
    float specular;   // 0-1
    float hasSource;
    vec2 lightDir;    // unit vector, y down
    vec4 tintDark;    // non-premultiplied rgb + amount
    vec4 tintLight;
    vec4 specColor;
};
layout(binding = 1) uniform sampler2D source;

float sdBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

vec3 sampleBlur(vec2 uv, float lod) {
    vec2 px = 1.0 / boxSize * exp2(lod) * 0.75;
    vec3 c = textureLod(source, uv, lod).rgb * 0.4;
    c += textureLod(source, uv + vec2(px.x, px.y), lod).rgb * 0.15;
    c += textureLod(source, uv + vec2(-px.x, px.y), lod).rgb * 0.15;
    c += textureLod(source, uv + vec2(px.x, -px.y), lod).rgb * 0.15;
    c += textureLod(source, uv + vec2(-px.x, -px.y), lod).rgb * 0.15;
    return c;
}

void main() {
    vec2 half_ = boxSize * 0.5;
    vec2 p = qt_TexCoord0 * boxSize - half_;
    float r = min(radius, min(half_.x, half_.y));
    float d = sdBox(p, half_, r);                 // < 0 inside
    float inside = clamp(0.5 - d, 0.0, 1.0);
    if (inside <= 0.0) { fragColor = vec4(0.0); return; }
    vec2 e = vec2(1.0, 0.0);
    vec2 g = vec2(sdBox(p + e.xy, half_, r) - sdBox(p - e.xy, half_, r),
                  sdBox(p + e.yx, half_, r) - sdBox(p - e.yx, half_, r));
    vec2 n = length(g) > 1e-4 ? normalize(g) : vec2(0.0);   // outward normal
    float depth = clamp(-d / max(bezel, 1.0), 0.0, 1.0);    // 0 at the rim, 1 past the band
    float lens = (1.0 - depth) * (1.0 - depth);

    vec4 tint = tintDark;
    vec3 col = vec3(0.0);
    float a = 0.0;
    if (hasSource > 0.5) {
        vec2 off = -n * refraction * lens / boxSize;        // sample inward: the rim magnifies the inner content
        vec2 uv = qt_TexCoord0 + off;
        float f = dispersion * lens * 0.35; // a faint fringe, not a rainbow
        col = vec3(sampleBlur(uv + off * f, blurLod).r, sampleBlur(uv, blurLod).g, sampleBlur(uv - off * f, blurLod).b);
        float lum = dot(textureLod(source, vec2(0.5), 6.0).rgb, vec3(0.2126, 0.7152, 0.0722));
        tint = mix(tintDark, tintLight, smoothstep(0.35, 0.7, lum));
        col = mix(col, tint.rgb, tint.a);
        a = 1.0;
    } else {
        col = tint.rgb;
        a = tint.a;
    }
    vec4 outc = vec4(col * a, a);
    // inner glow along the band: light gathered by the curved edge
    float glow = lens * 0.10 * specular;
    // specular rim: the lit diagonal bright, the opposite one dimmer
    float rimMask = 1.0 - smoothstep(0.0, max(rimWidth, 0.5), -d);
    float lit = max(dot(n, lightDir), 0.0);
    float back = max(dot(n, -lightDir), 0.0);
    float spec = rimMask * (0.25 + 0.75 * pow(lit, 1.5) + 0.35 * back) * specular + glow * max(lit, 0.3);
    float sa = clamp(spec * specColor.a, 0.0, 1.0);
    outc = vec4(outc.rgb * (1.0 - sa) + specColor.rgb * sa, outc.a + sa * (1.0 - outc.a));
    fragColor = outc * (inside * qt_Opacity);
}
