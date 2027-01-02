#!/usr/bin/env python3
"""Measure gallery shots against numbers read off the Codex desktop app and print ref vs ours with pass / fail.

Usage: tools/compare_codex.py [--chrome | --see-through] SHOT.png [SHOT.png ...]
  SHOT: a gallery shot of the 复刻 (toolbar) page, dark or light, e.g. dark-86-replica-codex.png (the HX preset, Codex's
  default theme) or dark-80-replica-frosted.png: the default presets must pass every check (Codex is flat: no
  chrome around the title bar's buttons, no glow line on the sidebar). --chrome checks only the title bar, for the
  opt-in Liquid Glass preset (dark-81-replica-liquid.png): its material may be liquid, its title bar stays Codex's.
  --see-through skips the light sidebar's chroma, for the Frosted preset, whose point is a see-through sidebar.
Reference numbers: the Codex app screenshots on developers.openai.com (codex-windows-dark.webp, 1x;
codex-windows-light.webp; app/modes-dark.webp) and OpenAI's Codex press shot (macOS, light), measured by pixels:
  window buttons         plain glyphs: max fill delta in a ring around each glyph 8 (dark), no capsule or track
  toolbar icon buttons   plain: fill delta around the glyph 0 at rest (Windows terminal button, macOS terminal button),
                         and present (the replica's three plain actions: share, pin, layout)
  sidebar                flat vibrancy: leading edge vs middle delta 4..9 (dark mica), 0..2 (light); no rim or band
  sidebar tint           light: a neutral plane, chroma (max - min channel) 0 (Windows #f3f3f3, macOS white); dark:
                         mica shows the wallpaper, chroma 25 (only checked in light, the one Codex keeps neutral)
  sidebar selected row   31 px tall (dark / light)
  composer               radius ~16, 1 px border (delta 54 dark / 24 light), fill one small step off the page (12)
Tolerances: ring / band deltas <= 12 (|dR|+|dG|+|dB|), heights +-3 px, radius +-3 px, fill step +-12, chroma <= 8.
Renders nothing: the window frame is found as the straight edges on the wallpaper, points are relative to it.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from compare_ref import load, median_colour, box_edges, cdist, lum  # noqa: E402

REF = {
    "window buttons: ring fill delta": 8,
    "title actions: ring fill delta (at rest)": 0,
    "title actions: glyphs shown": 3,
    "sidebar: leading band delta": 9,
    "sidebar: top band delta": 0,
    "sidebar chroma (light only)": 0,
    "sidebar selected row height": 31,
    "composer radius": 16,
    "composer border present": 1,
    "composer fill step": 12,
}
TOL = {"sidebar chroma (light only)": 8, "sidebar selected row height": 3, "composer radius": 3, "composer fill step": 12}
MAX = {"window buttons: ring fill delta": 12, "title actions: ring fill delta (at rest)": 12,
       "sidebar: leading band delta": 12, "sidebar: top band delta": 12}


def window_frame(im):
    """Top-left of the window on the wallpaper: the first row / column that is a straight edge (differs from two px
    before it) along most of its length. Works whatever the sidebar's material (compare_ref's plane scan needs an
    opaque sidebar)."""
    p = im.load()
    W, H = im.size
    xs = range(W // 2 - 300, W // 2 + 300, 3)
    oy = next(y for y in range(4, H // 3) if sum(cdist(p[x, y], p[x, y - 2]) > 12 for x in xs) > 0.6 * len(xs))
    ys = range(oy + 60, oy + 700, 4)
    ox = next(x for x in range(4, W // 3) if sum(cdist(p[x, y], p[x - 2, y]) > 12 for y in ys) > 0.6 * len(ys))
    return ox, oy


def right_edge(im, ox, oy):
    """The window's width: the last column (from the right) that is a straight edge along most of the window."""
    p = im.load()
    W = im.size[0]
    ys = range(oy + 60, oy + 700, 4)
    return next(x for x in range(W - 4, W * 2 // 3, -1)
                if sum(cdist(p[x, y], p[x + 2, y]) > 12 for y in ys) > 0.6 * len(ys)) - ox


def ring_delta(im, cx, cy, bg, rx=16, ry=13):
    """Largest departure from bg on the ring rx / ry around a glyph (outside the glyph, inside any capsule)."""
    p = im.load()
    pts = [(cx + dx, cy + dy) for dx in range(-rx, rx + 1) for dy in (-ry, ry)]
    pts += [(cx + dx, cy + dy) for dx in (-rx, rx) for dy in range(-ry, ry + 1)]
    return max(cdist(p[x, y], bg) for x, y in pts)


def measure(path, chrome_only=False, see_through=False):
    im = load(path)
    ox, oy = window_frame(im)
    w = right_edge(im, ox, oy)
    p = im.load()
    m = {}
    # title bar row (the gallery's bar centres its actions 30 px down); bar bg between title and actions
    ty = oy + 30
    bar = median_colour(im, (ox + 760, ty - 14, ox + 800, ty - 10))  # between the title and the actions
    m["window buttons: ring fill delta"] = max(ring_delta(im, ox + w - d, ty, bar, 14, 14) for d in (29, 64, 100))
    # the replica's title actions (share, pin, layout; the panel toggle is `active`, a selected fill as Codex's)
    m["title actions: ring fill delta (at rest)"] = max(ring_delta(im, ox + w - d, ty, bar, 13, 13)
                                                         for d in (255, 219, 183))
    # and they are there: ink (a glyph) at each action's centre
    m["title actions: glyphs shown"] = sum(1 for d in (255, 219, 183)
                                            if max(cdist(p[ox + w - d + dx, ty + dy], bar)
                                                   for dx in range(-6, 7) for dy in range(-6, 7)) > 60)
    if chrome_only:
        return m
    # sidebar flatness: 3 px inside the leading edge vs the middle, on empty rows near the foot; and the top rows
    mid = median_colour(im, (ox + 150, oy + 700, ox + 160, oy + 740))
    edge = median_colour(im, (ox + 2, oy + 700, ox + 4, oy + 740))
    m["sidebar: leading band delta"] = cdist(edge, mid)
    top = median_colour(im, (ox + 150, oy + 2, ox + 160, oy + 6))
    below = median_colour(im, (ox + 150, oy + 40, ox + 160, oy + 44))
    m["sidebar: top band delta"] = cdist(top, below)
    if lum(mid) > 128 and not see_through:  # light: Codex keeps the sidebar neutral
        m["sidebar chroma (light only)"] = max(mid) - min(mid)
    # the selected row (the gallery selects 复刻, ~520 px down): the run, 12 px into the sidebar, that departs from
    # the sidebar just above it
    sx = ox + 12
    sb = median_colour(im, (sx, oy + 470, sx + 2, oy + 480))
    run = [y for y in range(oy + 485, oy + 575) if cdist(p[sx, y], sb) > 8]
    m["sidebar selected row height"] = run[-1] - run[0] + 1 if run else None
    # composer: edges at a column 300 px into the content, as compare_ref; radius from the top edge's start
    cbg = median_colour(im, (ox + 260, oy + 450, ox + 270, oy + 470))  # the conversation above the composer
    cx = ox + 540
    try:
        ctop, cbot = box_edges(im, cx, oy + 470, oy + 600, cbg)
    except StopIteration:  # no composer edge found
        m.update({"composer radius": None, "composer border present": 0, "composer fill step": None})
        return m
    fill = median_colour(im, (cx, ctop + 30, cx + 60, ctop + 40))
    cy = (ctop + cbot) // 2
    # left edge: walking left from the column until the page shows again; radius: along the corner's diagonal the
    # arc sits r * (1 - 1 / sqrt 2) = 0.293 r in from the bounding corner
    cl = next(x for x in range(cx, ox, -1) if cdist(p[x, cy], cbg) <= 4) + 1
    d = next(d for d in range(0, 20) if cdist(p[cl + d, ctop + d], cbg) > 8)
    m["composer radius"] = round(d / 0.293)
    m["composer border present"] = 1 if cdist(p[cx, ctop], fill) > 8 else 0
    m["composer fill step"] = cdist(fill, cbg)
    return m


def main():
    chrome = "--chrome" in sys.argv
    shots = [a for a in sys.argv[1:] if not a.startswith("--")]
    if not shots:
        print(__doc__, file=sys.stderr)
        return 2
    ok_all = True
    for path in shots:
        print(Path(path).name)
        print(f"  {'metric':42} {'codex':>6} {'ours':>6}  result")
        for k, b in measure(path, chrome, "--see-through" in sys.argv).items():
            a = REF[k]
            if k in MAX:
                ok = b is not None and b <= MAX[k]
                lim = f"<={MAX[k]}"
            elif k in TOL:
                ok = b is not None and abs(b - a) <= TOL[k]
                lim = f"+-{TOL[k]}"
            else:
                ok = b == a
                lim = "=="
            ok_all &= ok
            print(f"  {k:42} {a:>6} {str(b):>6}  {'PASS' if ok else 'FAIL'} ({lim})")
    print("ALL PASS" if ok_all else "SOME FAIL")
    return 0 if ok_all else 1


if __name__ == "__main__":
    sys.exit(main())
