// Genie (macOS minimise) warp for Genie.qml: a GridMesh over the surface; each row slides towards the target and
// the sides bend in along an S-curve, so the surface pours into the target like smoke into a lamp.
// progress 0 = the surface as it is, 1 = all of it at the target. tools/genie_emu.py mirrors this math.
#version 440
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 qt_TexCoord0;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    vec2 size;        // the mesh item's size
    vec2 target;      // the point it goes to, in the item's coordinates
    float targetWidth;
};

void main() {
    vec2 uv = qt_MultiTexCoord0;
    qt_TexCoord0 = uv;
    float down = target.y >= size.y * 0.5 ? 1.0 : -1.0;
    float v = down > 0.0 ? uv.y : 1.0 - uv.y;   // 0 at the edge far from the target
    float far = down > 0.0 ? 0.0 : size.y;
    float dist = max(abs(target.y - far), 1.0);
    float bend = smoothstep(0.0, 0.45, progress);
    float slide = smoothstep(0.25, 1.0, progress);
    float d = min(v * size.y + slide * dist, dist); // how far this row has travelled from the far edge
    float k = d / dist;
    float curve = bend * (0.5 - 0.5 * cos(3.14159265 * k));
    float left = mix(0.0, target.x - targetWidth * 0.5, curve);
    float right = mix(size.x, target.x + targetWidth * 0.5, curve);
    gl_Position = qt_Matrix * vec4(mix(left, right, uv.x), far + down * d, 0.0, 1.0);
}
