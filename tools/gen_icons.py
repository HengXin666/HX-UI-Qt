#!/usr/bin/env python3
"""Generate src/generated/Icons.qml: the bundled Lucide icon subset as one SVG path string per icon.

Usage: tools/gen_icons.py <lucide icon-nodes.json> [out Icons.qml]
Get icon-nodes.json from the lucide-static npm package (`npm pack lucide-static`, package/icon-nodes.json).
Lucide is ISC licensed (third_party/lucide/LICENSE, NOTICE).

Lucide icons are 24x24 stroke drawings (stroke 2, round caps and joins) built from path, circle, rect, line,
ellipse and polyline nodes. Each node becomes path commands so `Icon` draws an icon with one ShapePath.
Add a name to ICONS and rerun to bundle another icon.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

ICONS = """
activity arrow-down arrow-left arrow-right arrow-up arrow-up-down arrow-up-right bell bookmark bug calendar check
chevron-down chevron-left chevron-right chevron-up chevrons-up-down circle-alert circle-check circle-dot
circle-question-mark circle-x clipboard clock cloud code copy cpu download ellipsis ellipsis-vertical eye eye-off
external-link file-text flame folder folder-open folder-plus funnel gauge git-branch globe hard-drive hash heart house
inbox info key layers layout-dashboard library link list list-music loader-circle lock lock-open log-out
maximize-2 memory-stick minus monitor moon network package palette panel-left pause pencil play plug plus power
radar refresh-cw rocket rotate-ccw route save search send server settings shield shield-check signal
skip-back skip-forward sliders-horizontal sparkles square star sun table tag terminal timer trash triangle-alert
unplug upload user users wifi x zap
arrow-down-wide-narrow arrow-down-a-z chevrons-down-up eye-closed list-tree picture-in-picture-2 pin trophy
audio-lines captions expand image image-off shrink volume volume-1 volume-2 volume-x zoom-in zoom-out
layout-grid panel-right file film file-music usb folder-tree
repeat repeat-1 shuffle music
cloud-sun cloud-moon cloud-rain cloud-drizzle cloud-snow cloud-lightning cloud-fog snowflake wind droplets
sunrise sunset thermometer umbrella map-pin
battery battery-low battery-medium battery-full battery-charging plug-zap bluetooth bluetooth-connected bluetooth-off
keyboard languages headphones mouse gamepad-2 sun-dim arrow-big-up arrow-big-up-dash
scissors clipboard-paste undo-2 redo-2 text-cursor-input replace list-ordered case-sensitive app-window square-terminal command
message-square square-pen blocks bot
circle-plus hourglass columns-2 shield-x chart-column
file-archive file-play file-code file-image magnet disc file-down arrow-down-to-line
arrow-down-right
""".split()
# names other libraries (and Studio) use, mapped onto the Lucide name
ALIASES = {"close": "x", "restore": "copy", "maximize": "square", "minimize": "minus", "more": "ellipsis",
           "warning": "triangle-alert", "error": "circle-x", "success": "circle-check", "help": "circle-question-mark",
           "filter": "funnel", "trash-2": "trash", "home": "house", "spinner": "loader-circle", "edit": "pencil", "cut": "scissors", "paste": "clipboard-paste", "undo": "undo-2", "redo": "redo-2"}
# icons drawn from Lucide parts (same 24 grid, stroke and padding): name -> [lucide icon, extra path, ...]
# message-circle-lines: Lucide message-circle's round bubble (tail at lower left) with two text lines, as Lucide's
# message-circle-text draws them but two instead of three (the thread / chat row icon, as Open Vetta's sidebar)
COMPOSED = {"message-circle-lines": ["message-circle", "M8 10h8", "M8 14h5"]}
RENAMED = {"circle-alert": ["circle-exclamation-point", "circle-alert"],
           "triangle-alert": ["triangle-exclamation-point", "triangle-alert"],
           "circle-question-mark": ["circle-question-mark", "circle-help"],
           "music": ["eighth-notes", "music"]}


def num(v) -> str:
    f = float(v)
    return str(int(f)) if f.is_integer() else f"{f:g}"


NUM = re.compile(r"-?(?:\d+\.?\d*|\.\d+)(?:e-?\d+)?")


def absolute_start(d: str) -> str:
    """A path element's leading `m` is relative to (0, 0); once paths are joined it would be relative to the
    previous path's end. Make it `M`, turning its implicit follow-up pairs into an explicit `l`."""
    d = d.strip()
    if not d.startswith("m"):
        return d
    rest = d[1:]
    nums = []
    pos = 0
    while len(nums) < 2:
        m = NUM.search(rest, pos)
        nums.append(m.group(0))
        pos = m.end()
    tail = rest[pos:].lstrip(" ,")
    if tail and (tail[0].isdigit() or tail[0] in "-."):
        tail = "l" + tail
    return f"M{nums[0]} {nums[1]}" + tail


def node_path(tag: str, a: dict) -> str:
    if tag == "path":
        return absolute_start(a["d"])
    if tag in ("circle", "ellipse"):
        cx, cy = float(a["cx"]), float(a["cy"])
        rx = float(a.get("rx", a.get("r")))
        ry = float(a.get("ry", a.get("r")))
        return (f"M{num(cx - rx)} {num(cy)}a{num(rx)} {num(ry)} 0 1 0 {num(2 * rx)} 0"
                f"a{num(rx)} {num(ry)} 0 1 0 {num(-2 * rx)} 0z")
    if tag == "line":
        return f"M{num(a['x1'])} {num(a['y1'])}L{num(a['x2'])} {num(a['y2'])}"
    if tag in ("polyline", "polygon"):
        pts = a["points"].replace(",", " ").split()
        pairs = [f"{pts[i]} {pts[i + 1]}" for i in range(0, len(pts), 2)]
        return "M" + "L".join(pairs) + ("z" if tag == "polygon" else "")
    if tag == "rect":
        x, y, w, h = (float(a.get(k, 0)) for k in ("x", "y", "width", "height"))
        rx = float(a.get("rx", a.get("ry", 0)))
        ry = float(a.get("ry", rx))
        if rx <= 0:
            return f"M{num(x)} {num(y)}h{num(w)}v{num(h)}h{num(-w)}z"
        return (f"M{num(x + rx)} {num(y)}h{num(w - 2 * rx)}a{num(rx)} {num(ry)} 0 0 1 {num(rx)} {num(ry)}"
                f"v{num(h - 2 * ry)}a{num(rx)} {num(ry)} 0 0 1 {num(-rx)} {num(ry)}h{num(-(w - 2 * rx))}"
                f"a{num(rx)} {num(ry)} 0 0 1 {num(-rx)} {num(-ry)}v{num(-(h - 2 * ry))}"
                f"a{num(rx)} {num(ry)} 0 0 1 {num(rx)} {num(-ry)}z")
    raise ValueError(f"unsupported node {tag}")


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__, file=sys.stderr)
        return 2
    nodes = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    out = Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / "src" / "generated" / "Icons.qml"
    paths = {}
    for name in ICONS:
        src = next((n for n in RENAMED.get(name, [name]) if n in nodes), None)
        if src is None:
            print(f"missing icon {name}", file=sys.stderr)
            return 1
        paths[name] = " ".join(node_path(tag, attrs) for tag, attrs in nodes[src])
    for name, (base, *extra) in COMPOSED.items():
        paths[name] = " ".join([node_path(tag, attrs) for tag, attrs in nodes[base]] + extra)
    lines = [
        "// GENERATED by tools/gen_icons.py from Lucide icon-nodes.json (ISC, see NOTICE). Do not edit.",
        "// Icons: name -> 24x24 SVG path of the stroke drawing; `Icon { name: \"settings\" }` draws one.",
        "pragma Singleton",
        "import QtQuick",
        "",
        "QtObject {",
        f"    readonly property var names: {json.dumps(sorted(list(paths) + list(ALIASES)))}",
        "    function path(name) { return paths[aliases[name] || name] || \"\"; }",
        f"    readonly property var aliases: ({json.dumps(ALIASES)})",
        "    readonly property var paths: ({",
    ]
    items = list(paths.items())
    for i, (k, v) in enumerate(items):
        lines.append(f"        {json.dumps(k)}: {json.dumps(v)}{',' if i < len(items) - 1 else ''}")
    lines += ["    })", "}", ""]
    out.write_text("\n".join(lines), encoding="utf-8")
    print(f"wrote {out} ({len(paths)} icons)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
