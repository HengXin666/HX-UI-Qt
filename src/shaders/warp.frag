// Distortion: displaces `source` (the layer of the item it is attached to). Up to three expanding rings (a press
// wave: centre, radius, amplitude) push the content outward at the front of the ring and pull it back behind it
// (a Gaussian derivative across `ringWidth`), with a faint sheen on the crest; and a bulge that magnifies the
// content round `bulgeCenter` (a button swelling with the audio level). All zero: the content unchanged.
#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 boxSize;
    vec4 w0; vec4 w1; vec4 w2; // centre x, y (px), radius (px), amplitude (px)
    float ringWidth;           // px
    float sheen;               // 0-1 crest highlight
    vec2 bulgeCenter;          // px
    float bulgeRadius;         // px
    float bulge;               // 0-1 magnification at the centre
};
layout(binding = 1) uniform sampler2D source;

vec2 ring(vec2 p, vec4 w, inout float crest) {
    if (w.w == 0.0) return vec2(0.0);
    vec2 v = p - w.xy;
    float d = length(v);
    float x = (d - w.z) / max(ringWidth, 1.0);
    float g = exp(-x * x);
    crest += g * abs(w.w) / 12.0;
    return (d > 1e-3 ? v / d : vec2(0.0)) * w.w * (-x) * g * 1.6487; // peak of x e^-x^2 normalised to 1
}

void main() {
    vec2 p = qt_TexCoord0 * boxSize;
    float crest = 0.0;
    vec2 off = ring(p, w0, crest) + ring(p, w1, crest) + ring(p, w2, crest);
    if (bulge > 0.0) {
        vec2 v = p - bulgeCenter;
        float t = clamp(length(v) / max(bulgeRadius, 1.0), 0.0, 1.0);
        float f = (1.0 - t * t);
        off += v * bulge * f * f; // sample nearer the centre: the middle swells
    }
    vec4 c = texture(source, (p - off) / boxSize);
    float s = clamp(crest, 0.0, 1.0) * sheen * c.a;
    fragColor = (c + vec4(s, s, s, 0.0) * 0.5) * qt_Opacity;
}
