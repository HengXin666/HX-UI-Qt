#!/usr/bin/env python3
"""Generates gallery/assets/demo-wallpaper.png: an abstract purple / blue / orange gradient (macOS-like) that the
gallery shows as a demo desktop in screenshots, so the sidebar's Glass has a wallpaper to sample.
Needs numpy + Pillow (dev only; the PNG is committed). Usage: tools/gen_demo_wallpaper.py [out.png]"""
import sys
import numpy as np
from PIL import Image

W, H = 1600, 1000
y, x = np.mgrid[0:H, 0:W].astype(np.float32)
u, v = x / W, y / H
img = np.zeros((H, W, 3), np.float32)
img[:] = np.array([0.05, 0.06, 0.22])  # deep indigo base


def blob(cx, cy, rx, ry, col, k=1.0):
    d = ((u - cx) / rx) ** 2 + ((v - cy) / ry) ** 2
    a = np.exp(-d * 1.6)[..., None] * k
    global img
    img = img * (1 - a) + np.array(col) * a


# a sweeping band (the "wave") and soft blobs
band = v - (0.55 + 0.22 * np.sin(u * 3.1 + 0.6)) 
a = np.exp(-(band / 0.16) ** 2)[..., None]
img = img * (1 - a * 0.8) + np.array([0.42, 0.18, 0.78]) * a * 0.8
blob(0.15, 0.2, 0.35, 0.45, [0.55, 0.12, 0.70], 0.85)   # purple
blob(0.85, 0.15, 0.40, 0.35, [0.10, 0.32, 0.95], 0.9)   # blue
blob(0.75, 0.85, 0.35, 0.30, [0.98, 0.50, 0.18], 0.9)   # orange
blob(0.40, 0.95, 0.30, 0.22, [0.95, 0.28, 0.45], 0.7)   # pink
blob(0.05, 0.9, 0.25, 0.3, [0.18, 0.10, 0.45], 0.8)
# no noise: a smooth 8-bit gradient compresses to well under 300 KB
img = np.clip(img * 255 + 0.5, 0, 255).astype(np.uint8)
im = Image.fromarray(img, "RGB")
out = sys.argv[1] if len(sys.argv) > 1 else "gallery/assets/demo-wallpaper.png"
im.save(out, optimize=True)
print("wrote", out)
