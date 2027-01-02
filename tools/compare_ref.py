#!/usr/bin/env python3
"""Measure a gallery shot against the Open Vetta reference and print ref vs ours with pass / fail.

Usage: tools/compare_ref.py REF.png OURS.png [--composite OUT.png] [--sidebar-only]
  OURS: a shot in the Vetta preset, e.g. dark-NN-replica-vetta.png (the page shots wear HX, the library default;
  the Vetta extras are replica-vetta, controls-vetta, overview-vetta (--sidebar-only) and charts-vetta).
Renders nothing. Both images are located by their window frame (the first column / row where the window's dark
plane starts), then matching points are sampled relative to that frame: sidebar and content backgrounds, the
sidebar/content divider, the selected row's fill, primary and muted text peaks, the nav row pitch (icon bands) and
the sidebar width (divider x); then the content: conversation / right panel / composer / terminal fills, the composer
border, the panel's edges and corner radius, the list card pitch, the mapped port badge, the selected card's
outline, body and muted text, the title's centre and the tab strip's top. Tolerances: colours |dR|+|dG|+|dB| <= 12 (text stroke colours <= 30, as
font rasterisers differ), widths +-6 px, content sizes / positions +-3 px, pitches +-2 px.
--composite writes ref (left) and ours (right) cropped to their frames at the same scale.
"""
import sys
from PIL import Image


def load(path):
    return Image.open(path).convert("RGB")


def lum(c):
    return sum(c) / 3


def frame_origin(im):
    """Top-left of the window frame: scan the middle row / column for the first dark-plane pixel run."""
    w, h = im.size
    p = im.load()
    y = h // 2
    plane = lambda c: 15 < lum(c) < 60 and c[2] - c[0] < 24  # the window's dark neutral plane, not the wallpaper
    x0 = next(x for x in range(w) if all(plane(p[x + k, y]) for k in range(0, 6)))
    # the window's top: first row (at a column inside the sidebar) that reads as the dark sidebar
    xs = x0 + 60
    y0 = next(yy for yy in range(h // 2) if all(plane(p[xs, yy + k]) for k in range(0, 6)))
    return x0, y0


def divider_x(im, ox, oy):
    """The sidebar/content divider: the column 150..300 px into the frame that is a thin ridge (brighter than the
    columns 3 px either side) on the most rows; text is sporadic, the divider runs the whole height."""
    p = im.load()
    best = None
    for dx in range(150, 300):
        x = ox + dx
        v = sum(1 for yy in range(60, 740, 2)
                if lum(p[x, oy + yy]) > max(lum(p[x - 3, oy + yy]), lum(p[x + 3, oy + yy])) + 4)
        if best is None or v > best[0]:
            best = (v, dx)
    return best[1]


def median_colour(im, box):
    x0, y0, x1, y1 = box
    p = im.load()
    px = sorted((p[x, y] for x in range(x0, x1) for y in range(y0, y1)), key=lum)
    return px[len(px) // 2]


def icon_bands(im, ox, oy, div):
    """Row centres of the sidebar's leading icons: bright runs in the icon column (12..30 px into the frame)."""
    p = im.load()
    bg = lum(median_colour(im, (ox + 20, oy + 300, ox + div - 20, oy + 320)))
    rows = []
    for y in range(oy + 50, oy + 400):
        m = max(lum(p[x, y]) for x in range(ox + 10, ox + 32))
        rows.append((y, m > bg + 70))
    bands, start = [], None
    for y, on in rows:
        if on and start is None:
            start = y
        if not on and start is not None:
            if y - start >= 6:
                bands.append((start + y - 1) / 2 - oy)
            start = None
    return bands


def selected_row(im, ox, oy, div):
    """The selected row: the longest vertical run in the sidebar of a fill clearly lighter than the sidebar bg."""
    p = im.load()
    bg = median_colour(im, (ox + 20, oy + 300, ox + div - 20, oy + 310))
    x = ox + 8
    best, start = None, None
    for y in range(oy + 40, oy + 760):
        on = lum(p[x, y]) > lum(bg) + 8 and lum(p[x, y]) < lum(bg) + 45
        if on and start is None:
            start = y
        if (not on or y == oy + 759) and start is not None:
            if y - start > 20 and (best is None or y - start > best[1] - best[0]):
                best = (start, y)
            start = None
    if best is None:
        return None, None, None
    cy = (best[0] + best[1]) // 2
    fill = p[x, cy]
    # text inside the selected row (children are indented: the label starts ~56 px into the frame)
    core = text_core(im, (ox + 58, best[0] + 5, ox + 58 + 40, best[1] - 5))
    return fill, best[1] - best[0], core


def text_core(im, box):
    """The text's stroke colour: the mean of the brightest 1/12 of the pixels in the box (robust to hinting)."""
    x0, y0, x1, y1 = box
    p = im.load()
    px = sorted((p[x, y] for x in range(x0, x1) for y in range(y0, y1)), key=lum)
    top = px[-max(1, len(px) // 12):]
    return tuple(round(sum(c[i] for c in top) / len(top)) for i in range(3))


def row_text(im, ox, oy, y_off, width=40):
    """Text core of the row centred y_off px into the frame (the label starts 36 px into the frame)."""
    y = oy + int(y_off)
    return text_core(im, (ox + 36, y - 8, ox + 36 + width, y + 8))


def cdist(a, b):
    return sum(abs(x - y) for x, y in zip(a, b))


# ---- content metrics (conversation, composer, terminal, right panel); offsets are from the frame origin ----

def first_run(seq, pred, minlen=3):
    """First index in seq (a list of (k, colour)) where pred holds for minlen consecutive entries."""
    for i in range(len(seq) - minlen):
        if all(pred(seq[i + j][1]) for j in range(minlen)):
            return seq[i][0]
    return None


def right_panel(im, ox, oy):
    """The right panel's left edge and top: scanning right along a row in the panel's middle for the panel's
    border ridge, then up a column inside it for where the panel's fill stops."""
    p = im.load()
    cbg = median_colour(im, (ox + 500, oy + 440, ox + 510, oy + 450))
    y = oy + 600
    x0 = next(x for x in range(ox + 800, ox + 1000) if cdist(p[x, y], cbg) > 14)
    fill = median_colour(im, (x0 + 100, oy + 440, x0 + 180, oy + 450))
    xs = x0 + 12
    top = next(yy for yy in range(oy + 160, oy + 60, -1) if cdist(p[xs, yy], fill) > 8)
    # the radius: how far from the corner the top edge starts reading as the border along the top row
    r = next((d for d in range(0, 30) if cdist(p[x0 + d, top], fill) > 8 and lum(p[x0 + d, top]) > lum(fill)), 0)
    return x0 - ox, top - oy, fill, r


def box_edges(im, x, y0, y1, bg):
    """Vertical run, at column x, of a box that differs from bg: (top, bottom) of the first such run."""
    p = im.load()
    top = next(y for y in range(y0, y1) if cdist(p[x, y], bg) > 10)
    bot = next(y for y in range(top + 20, y1) if cdist(p[x, y], bg) > 10 and cdist(p[x, y + 2], bg) <= 6)
    return top, bot


def max_lum_in(im, box):
    x0, y0, x1, y1 = box
    p = im.load()
    return max((p[x, y] for x in range(x0, x1) for y in range(y0, y1)), key=lum)


def card_pitch(im, px, pr_top, fill):
    """Pitch of the one-line list cards at the foot of the panel: bright bands (badge digits) in the badge column."""
    p = im.load()
    rows = []
    for y in range(pr_top + 510, pr_top + 690):
        m = max(lum(p[x, y]) for x in range(px + 24, px + 60))
        rows.append((y, m > lum(fill) + 90))
    bands, start = [], None
    for y, on in rows:
        if on and start is None:
            start = y
        if not on and start is not None:
            if y - start >= 4:
                bands.append((start + y - 1) / 2)
            start = None
    d = [b - a for a, b in zip(bands, bands[1:])]
    return round(sum(d) / len(d), 1) if d else 0


def content_metrics(im, ox, oy, div):
    px, ptop, pfill, prad = right_panel(im, ox, oy)
    P = lambda x, y: (ox + x, oy + y)
    cbg = median_colour(im, (ox + div + 10, oy + 450, ox + div + 20, oy + 470))
    # composer: column 300 px into the content, rows 470..620 of the frame
    cx = ox + div + 300
    ctop, cbot = box_edges(im, cx, oy + 470, oy + 600, cbg)
    comp_fill = median_colour(im, (cx, ctop + 30, cx + 60, ctop + 40))
    # terminal: below the composer
    p0 = im.load()
    ttop = next(y for y in range(cbot + 3, oy + 650) if cdist(p0[cx, y], cbg) > 10)
    term_fill = median_colour(im, (ox + div + 360, ttop + 120, ox + div + 380, ttop + 160))
    # selected card outline: brightest pixel on the card's left edge (panel x + 9..12, 60..80 px below the top)
    line = max_lum_in(im, (ox + px + 9, oy + ptop + 100, ox + px + 12, oy + ptop + 130))
    # the mapped port badge: median of its fill left of the digits (badge 12 px into the card)
    badge = median_colour(im, (ox + px + 23, oy + ptop + 102, ox + px + 25, oy + ptop + 108))
    # title text centre: the bright band at the title's start column
    p = im.load()
    tys = [y for y in range(oy + 10, oy + 50) if max(lum(p[x, y]) for x in range(ox + div + 12, ox + div + 90)) > 200]
    title_cy = (tys[0] + tys[-1]) / 2 - oy if tys else 0
    # tab strip: the active tab's top edge (the panel fill rising above the panel top)
    tab_top = next((yy for yy in range(oy + ptop - 1, oy + ptop - 60, -1)
                    if cdist(p[ox + px + 99, yy], pfill) > 8), 0) - oy
    return {
        "content bg (conversation)": cbg,
        "right panel x": px,
        "right panel top": ptop,
        "right panel bg": pfill,
        "right panel radius (approx)": prad,
        "composer top": ctop - oy,
        "composer height": cbot - ctop,
        "composer bg": comp_fill,
        "composer border": max_lum_in(im, (cx, ctop - 1, cx + 1, ctop + 2)),
        "terminal top": ttop - oy,
        "terminal bg": term_fill,
        "list card pitch": card_pitch(im, ox + px, oy + ptop, pfill),
        "port badge fill": badge,
        "selected card outline": line,
        "body text": text_core(im, (ox + div + 30, oy + 168, ox + div + 330, oy + 184)),
        "muted text (step row)": text_core(im, (ox + div + 48, oy + 141, ox + div + 220, oy + 157)),
        "title text centre y": title_cy,
        "tab strip top": tab_top,
    }


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    comp = sys.argv[sys.argv.index("--composite") + 1] if "--composite" in sys.argv else None
    if comp in args:
        args.remove(comp)
    ref, ours = load(args[0]), load(args[1])
    rows, ok_all = [], True
    m = {}
    for name, im in (("ref", ref), ("ours", ours)):
        ox, oy = frame_origin(im)
        div = divider_x(im, ox, oy)
        bands = icon_bands(im, ox, oy, div)
        pitch = sorted(b - a for a, b in zip(bands, bands[1:]))[len(bands) // 2 - 1] if len(bands) > 2 else 0
        fill, sel_h, sel_peak = selected_row(im, ox, oy, div)
        first = bands[0] if bands else 0
        m[name] = {
            "frame": (ox, oy),
            "sidebar width (divider x)": div,
            "sidebar bg": median_colour(im, (ox + 20, oy + 300, ox + div - 30, oy + 320)),
            "content bg": median_colour(im, (ox + div + 10, oy + 450, ox + div + 20, oy + 470)),
            "divider": median_colour(im, (ox + div, oy + 300, ox + div + 1, oy + 500)),
            "selected fill": fill,
            "selected height": sel_h,
            "selected text": sel_peak,
            "nav text": row_text(im, ox, oy, first),
            "muted text (更多 row)": row_text(im, ox, oy, first + 5 * pitch, 28),
            "nav row pitch": pitch,
            "first nav row y": first,
        }
        if "--sidebar-only" not in sys.argv:  # a page without the replica's content (e.g. the overview)
            m[name].update(content_metrics(im, ox, oy, div))
    tol = {"sidebar width (divider x)": 6, "selected height": 3, "nav row pitch": 2, "first nav row y": 6,
           "list card pitch": 2, "right panel radius (approx)": 3, "right panel x": 3, "right panel top": 3,
           "composer top": 3, "composer height": 3, "terminal top": 3, "title text centre y": 3, "tab strip top": 3}
    print(f"{'metric':28} {'ref':>18} {'ours':>18} {'delta':>7}  result")
    for k in m["ref"]:
        if k == "frame":
            print(f"{'frame origin (info)':28} {str(m['ref'][k]):>18} {str(m['ours'][k]):>18}")
            continue
        a, b = m["ref"][k], m["ours"][k]
        if a is None or b is None:
            ok = False
            d = "n/a"
        elif isinstance(a, tuple):
            d = cdist(a, b)
            ok = d <= (30 if "text" in k else 12)
        else:
            d = round(b - a, 1)
            ok = abs(d) <= tol.get(k, 6)
        ok_all &= ok
        print(f"{k:28} {str(a):>18} {str(b):>18} {str(d):>7}  {'PASS' if ok else 'FAIL'}")
    print("ALL PASS" if ok_all else "SOME FAIL")
    if comp:
        (rx, ry), (ux, uy) = m["ref"]["frame"], m["ours"]["frame"]
        W, H = 1262, 788
        a = ref.crop((rx - 1, ry - 1, rx - 1 + W, ry - 1 + H))
        b = ours.crop((ux - 1, uy - 1, ux - 1 + W, uy - 1 + H))
        out = Image.new("RGB", (2 * W + 12, H), (0, 0, 0))
        out.paste(a, (0, 0))
        out.paste(b, (W + 12, 0))
        out.save(comp)
        print("composite:", comp)
    return 0 if ok_all else 1


if __name__ == "__main__":
    sys.exit(main())
