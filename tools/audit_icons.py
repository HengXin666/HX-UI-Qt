#!/usr/bin/env python3
"""Audit the bundled icon set: one viewBox, one optical size, one stroke per role.

Usage: tools/audit_icons.py [--strict]   (needs cairosvg + Pillow: pip install cairosvg pillow)
Every icon in src/generated/Icons.qml is a path in the same 24x24 grid (Icon draws it with a ShapePath scaled by
size / 24), so the viewBox is shared by construction; what can still drift is
  - optical padding: the drawing's ink box inside the grid. Lucide's keylines keep ink within 1..23 (2 px live-area
    padding, a stroke's half width outside it); an icon whose ink box spans less than 12 units or leaves the grid is
    an outlier (it reads smaller / larger than its neighbours at the same `size`).
  - the stroke each call site passes to Icon (strokeWidth, in grid units): one value per role (sidebar, title bar,
    chrome, checks). The script lists every strokeWidth used in src/qml with its file, so a stray value shows.
Prints outliers; --strict exits 1 when there are any (the stroke table is informational).
"""
import io
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GRID = 24
SCALE = 8  # render at 192 px: 1 grid unit = 8 px


def icon_paths():
    text = (ROOT / "src" / "generated" / "Icons.qml").read_text(encoding="utf-8")
    body = text[text.index("readonly property var paths: ({") + len("readonly property var paths: ("):]
    body = body[:body.index("})") + 1]
    return json.loads(body)


def ink_box(d):
    import cairosvg
    from PIL import Image
    px = GRID * SCALE
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{px}" height="{px}" viewBox="-2 -2 28 28">'
           f'<path d="{d}" fill="none" stroke="black" stroke-width="2" stroke-linecap="round" '
           f'stroke-linejoin="round"/></svg>')
    im = Image.open(io.BytesIO(cairosvg.svg2png(bytestring=svg.encode()))).split()[-1]
    x0, y0, x1, y1 = im.getbbox()
    u = px / 28  # px per unit in the padded render
    return tuple(round(v / u - 2, 2) for v in (x0, y0, x1, y1))


def stroke_table():
    rows = {}
    for f in sorted((ROOT / "src" / "qml").glob("*.qml")):
        for m in re.finditer(r"Icon\s*\{[^}]*?strokeWidth:\s*([\d.]+)", f.read_text(encoding="utf-8")):
            rows.setdefault(m.group(1), []).append(f.stem)
    return rows


def main():
    outliers = []
    for name, d in icon_paths().items():
        x0, y0, x1, y1 = ink_box(d)  # ink incl. a 2-unit stroke: Lucide art spans 1..23 at most
        span = max(x1 - x0, y1 - y0)
        if x0 < 0.5 or y0 < 0.5 or x1 > 23.5 or y1 > 23.5:
            outliers.append((name, "leaves the 24 grid", (x0, y0, x1, y1)))
        elif span < 12:
            outliers.append((name, f"small ink box ({span:g} units)", (x0, y0, x1, y1)))
    print(f"{len(icon_paths())} icons, viewBox 0 0 24 24 (shared)")
    for o in outliers:
        print(f"OUTLIER {o[0]:24} {o[1]:26} ink {o[2]}")
    print("strokeWidth passed to Icon (grid units; default 2):")
    for w, files in sorted(stroke_table().items(), key=lambda r: float(r[0])):
        print(f"  {w:>4}  {', '.join(sorted(set(files)))}")
    print("NO OUTLIERS" if not outliers else f"{len(outliers)} OUTLIERS")
    return 1 if outliers and "--strict" in sys.argv else 0


if __name__ == "__main__":
    sys.exit(main())
