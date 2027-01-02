#!/usr/bin/env python3
"""Genie emulation: the warp of src/shaders/genie.vert done in numpy, for places that cannot run a ShaderEffect
(offscreen / software, CI). tests/tst_motion (genieSource, with HXUI_FRAMES_DIR) saves genie-bare.png (the window
without the dialog), genie-shown.png (with it) and genie-geometry.json (the surface rect and the target); this
writes genie-NN.png frames of the surface pouring into the target, and genie.gif.

    python3 tools/genie_emu.py DIR [--frames 12] [--pad 24]

The vertex shader moves a GridMesh; here every output row is inverted exactly (a row's x span depends only on its
y), which is what the mesh approximates at a high resolution.
"""
import argparse
import json
import math
import os

import numpy as np
from PIL import Image


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def warp(src, size, target, target_w, progress):
    """src: HxWx4 float array (the surface (plus any padding)); size = (w, h) of it; target in its coordinates.
    Returns the warped RGBA image over a canvas big enough to hold the surface and the target, and its origin."""
    w, h = size
    down = 1.0 if target[1] >= h * 0.5 else -1.0
    far = 0.0 if down > 0 else float(h)
    dist = max(abs(target[1] - far), 1.0)
    bend = float(smoothstep(0.0, 0.45, progress))
    slide = float(smoothstep(0.25, 1.0, progress))
    x0, y0 = min(0, target[0] - target_w), min(0, target[1] - 4)
    x1, y1 = max(w, target[0] + target_w), max(h, target[1] + 4)
    cw, ch = int(math.ceil(x1 - x0)), int(math.ceil(y1 - y0))
    out = np.zeros((ch, cw, 4), np.float32)
    ys = np.arange(ch) + y0 + 0.5
    d = (ys - far) * down                       # distance travelled from the far edge, per output row
    valid = (d >= 0) & (d < dist)
    v = (d - slide * dist) / h                  # the source row that lands there (d = v*h + slide*dist)
    valid &= (v >= 0) & (v <= 1)
    k = d / dist
    curve = bend * (0.5 - 0.5 * np.cos(np.pi * k))
    left = curve * (target[0] - target_w * 0.5)
    right = w + curve * (target[0] + target_w * 0.5 - w)
    xs = np.arange(cw) + x0 + 0.5
    for r in np.nonzero(valid)[0]:
        span = right[r] - left[r]
        if span < 0.5:
            continue
        u = (xs - left[r]) / span
        m = (u >= 0) & (u <= 1)
        sv = v[r] if down > 0 else 1 - v[r]
        sy = min(int(sv * (src.shape[0] - 1)), src.shape[0] - 1)
        sx = np.clip((u[m] * (src.shape[1] - 1)).astype(int), 0, src.shape[1] - 1)
        out[r, m] = src[sy, sx]
    out *= 1.0 - float(smoothstep(0.82, 1.0, progress))
    return out, (x0, y0)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("dir")
    ap.add_argument("--frames", type=int, default=12)
    ap.add_argument("--pad", type=int, default=0)
    ap.add_argument("--radius", type=float, default=14, help="the surface corner radius (Theme.radiusXl)")
    a = ap.parse_args()
    geo = json.load(open(os.path.join(a.dir, "genie-geometry.json")))
    dpr = geo.get("dpr", 1)
    bare = Image.open(os.path.join(a.dir, "genie-bare.png")).convert("RGBA")
    shown = Image.open(os.path.join(a.dir, "genie-shown.png")).convert("RGBA")
    p = a.pad
    box = [int((geo["x"] - p) * dpr), int((geo["y"] - p) * dpr), int((geo["x"] + geo["w"] + p) * dpr), int((geo["y"] + geo["h"] + p) * dpr)]
    # the surface: the dialog rect from the shown window (its modal scrim stays out: the bare window is the backdrop),
    # with rounded corners
    sa = np.asarray(shown.crop(box), np.float32) / 255
    hh, ww = sa.shape[:2]
    r = a.radius * dpr
    yy, xx = np.mgrid[0:hh, 0:ww] + 0.5
    cx = np.clip(xx, r, ww - r)
    cy = np.clip(yy, r, hh - r)
    alpha = np.clip(r - np.hypot(xx - cx, yy - cy) + 0.5, 0, 1).astype(np.float32)
    src = np.dstack([sa[..., :3] * alpha[..., None], alpha])
    size = (src.shape[1], src.shape[0])
    target = ((geo["tx"] - geo["x"] + p) * dpr, (geo["ty"] - geo["y"] + p) * dpr)
    frames = []
    for i in range(a.frames):
        prog = i / (a.frames - 1)
        out, (ox, oy) = warp(src, size, target, geo["tw"] * dpr * 0.6, prog)
        canvas = np.asarray(bare, np.float32) / 255
        X, Y = int(round(box[0] + ox)), int(round(box[1] + oy))
        h, w = out.shape[:2]
        y0, x0 = max(0, Y), max(0, X)
        y1, x1 = min(canvas.shape[0], Y + h), min(canvas.shape[1], X + w)
        o = out[y0 - Y:y1 - Y, x0 - X:x1 - X]
        c = canvas[y0:y1, x0:x1]
        c[..., :3] = o[..., :3] + c[..., :3] * (1 - o[..., 3:4])
        img = Image.fromarray((np.clip(canvas, 0, 1) * 255).astype(np.uint8), "RGBA").convert("RGB")
        img.save(os.path.join(a.dir, "genie-%02d.png" % i))
        frames.append(img)
    frames[0].save(os.path.join(a.dir, "genie.gif"), save_all=True, append_images=frames[1:] + frames[::-1],
                   duration=60, loop=0)
    print("wrote %d genie frames + genie.gif to %s" % (len(frames), a.dir))


if __name__ == "__main__":
    main()
