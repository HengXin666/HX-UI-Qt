#!/usr/bin/env python3
"""Generate the HxUi Theme singleton from the HX-UI token export (dist/tokens.json, schema hx-ui-tokens/1).

Usage: tools/gen_theme.py [--check] [tokens.json] [out-dir]
Defaults: tokens/hx-ui-tokens.json -> src/generated/{Theme.qml,theme_fonts.h}.
--check   exit 1 when the committed output differs from what the tokens produce (ctest runs this).

Refresh the token copy from HX-UI with:  hxoa cat infra/HX-UI/dist/tokens.json > tokens/hx-ui-tokens.json

Rules
- Every colour token becomes `readonly property color <camelCase>` switching on `dark`.
  CSS #RRGGBBAA is rewritten to Qt's #AARRGGBB.
- `brand` follows the HX-UI skin (`Theme.skin`, default = the token default) unless the host sets
  `Theme.brandOverride`.
- A few desktop-only values HX-UI does not have (hover fills, faint text, spacing, type scale) are derived
  here in DERIVED / SPACING / TYPE and marked as such in the output. Components never hold raw colours.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# Desktop-only colours (dark, light, why). Not HX-UI tokens; kept here so they are reviewed in one place.
DERIVED = {
    "hover": ("#0dffffff", "#0a000000", "hover fill on rows, buttons and tiles"),
    "pressed": ("#1affffff", "#14000000", "pressed / selected neutral fill"),
    "borderStrong": ("#2effffff", "#ffd0d2d6", "focused or emphasised border"),
    "textFaint": ("#ff6f727a", "#ff9a9da4", "captions, placeholders (between muted-foreground and border)"),
    "shadow": ("#8c000000", "#290e0f12", "drop shadow under the window and popups"),
    "scrim": ("#99000000", "#4d0e0f12", "modal dialog backdrop"),
    "popoverHover": ("#ff1f2125", "#fff3f4f5", "hovered item inside menus and popovers"),
    "onSolid": ("#fffafafa", "#fffafafa", "ink on solid destructive / success / info fills"),
    "latencyFair": ("#ffa3d63c", "#ff5f9a0c", "latency 200-299 ms: lime between success and warning"),
    "latencySlow": ("#fffb8a3c", "#ffe5600f", "latency 500 ms and up: orange between warning and destructive"),
    # over video the controls stay dark in both themes (video pixels are never themed)
    "mediaInk": ("#fffafafa", "#fffafafa", "icons and text over video"),
    "mediaInkMuted": ("#b8ffffff", "#b8ffffff", "secondary text over video (time total, hints)"),
    "mediaScrim": ("#a6000000", "#a6000000", "strongest stop of the gradient behind controls over video"),
    "mediaSurface": ("#eb18191c", "#eb18191c", "popups, menus and the OSD over video"),
    "mediaHover": ("#1fffffff", "#1fffffff", "hover fill inside media popups and on media buttons"),
    "mediaTrack": ("#40ffffff", "#40ffffff", "seek / volume track at rest over video"),
    "mediaBuffered": ("#73ffffff", "#73ffffff", "buffered range on a seek bar over video"),
}
# 4 px grid; HX-UI uses Tailwind spacing, these are the steps the desktop components use.
SPACING = {"space1": 4, "space2": 8, "space3": 12, "space4": 16, "space5": 20, "space6": 24, "space8": 32}
# Type scale in px (Studio's density: 13 px body, 22 px stat numbers).
TYPE = {"fontCaption": 11, "fontSmall": 12, "fontBody": 13, "fontLarge": 15, "fontTitle": 18, "fontStat": 22,
        "fontDisplay": 28}
# Families tried after the token stack when none of it is installed (Linux desktops).
FONT_FALLBACK_SANS = ["Inter", "Noto Sans CJK SC", "Noto Sans SC", "Noto Sans", "Cantarell", "DejaVu Sans"]
FONT_FALLBACK_MONO = ["Noto Sans Mono CJK SC", "Noto Sans Mono", "DejaVu Sans Mono"]
# Appended (every installed one, in order) after the chosen sans / mono family, so text the Latin family lacks
# (CJK, Hangul, Thai, emoji, flags, box and arrow symbols) finds a real font before Qt's generic fallback.
# CJK first in the user's own order (msyh on the HX desktops), then scripts, colour emoji, symbols.
FONT_FALLBACK_CJK = ["Microsoft YaHei", "PingFang SC", "Noto Sans CJK SC", "Source Han Sans SC", "Noto Sans SC",
                     "Sarasa Gothic SC", "WenQuanYi Micro Hei", "Noto Sans CJK JP", "Noto Sans CJK KR"]
FONT_FALLBACK_MONO_CJK = ["Noto Sans Mono CJK SC", "Sarasa Mono SC", "Microsoft YaHei", "Noto Sans CJK SC",
                          "Source Han Sans SC", "WenQuanYi Micro Hei Mono"]
FONT_FALLBACK_SCRIPTS = ["Noto Sans Thai", "Noto Sans Thai Looped", "Noto Sans Arabic", "Noto Sans Hebrew",
                         "Noto Sans Devanagari", "Noto Sans"]
FONT_FALLBACK_EMOJI = ["Noto Color Emoji", "Twemoji", "Apple Color Emoji", "Segoe UI Emoji", "JoyPixels",
                       "EmojiOne Color"]
FONT_FALLBACK_SYMBOLS = ["Noto Sans Symbols", "Noto Sans Symbols 2", "Noto Sans Math", "DejaVu Sans", "Symbola"]
GENERIC = {"ui-sans-serif", "system-ui", "-apple-system", "sans-serif", "ui-monospace", "monospace", "SFMono-Regular",
           "Menlo"}


def camel(name: str) -> str:
    parts = re.split(r"[-_]", name)
    return parts[0] + "".join(p[:1].upper() + p[1:] for p in parts[1:])


def qt_color(css: str) -> str:
    """CSS #rgb/#rrggbb/#rrggbbaa -> Qt #rrggbb/#aarrggbb."""
    h = css.strip().lstrip("#")
    if len(h) == 3:
        h = "".join(c * 2 for c in h)
    if len(h) == 8:
        h = h[6:8] + h[0:6]
    if len(h) not in (6, 8) or not re.fullmatch(r"[0-9a-fA-F]+", h):
        raise ValueError(f"unsupported colour {css!r}")
    return "#" + h.lower()


def families(stack: str) -> list:
    out = []
    for fam in stack.split(","):
        fam = fam.strip().strip('"')
        if fam and fam not in GENERIC:
            out.append(fam)
    return out


def render_theme(tokens: dict, src_name: str) -> str:
    dark, light = tokens["colors"]["dark"], tokens["colors"]["light"]
    skins = {"default": tokens["colors"]}
    skins.update({k: v for k, v in tokens.get("skins", {}).items()
             if all(v[m].get(x) == tokens["colors"][m].get(x) or x in ("brand", "chart-1", "brand-soft")
                    for m in ("dark", "light") for x in v[m])})
    L = [
        f"// GENERATED by tools/gen_theme.py from HX-UI tokens v{tokens.get('version', '?')} ({src_name}).",
        "// Do not edit: change the tokens in HX-UI (or DERIVED/SPACING/TYPE in the script) and regenerate.",
        "//",
        "// Theme: the one place components read colours, radii, spacing, type and motion from.",
        "// Host apps set: mode (system | dark | light), skin (an HX-UI skin), brandOverride (own brand colour,",
        "// e.g. pink for Studio; transparent = follow the skin) and reducedMotion (defaults to the desktop setting).",
        "pragma Singleton",
        "import QtQuick",
        "",
        "QtObject {",
        '    property string mode: "system"',
        '    readonly property bool dark: mode === "dark" || (mode === "system" && Qt.styleHints.colorScheme !== Qt.ColorScheme.Light)',
        f'    property string skin: "default" // one of: {", ".join(skins)}',
        '    property color brandOverride: "transparent"',
        "    property bool reducedMotion: HxUtil.systemReducedMotion",
        "",
        "    // ---- HX-UI colour tokens ----",
    ]
    for key in dark:
        if key not in light or key in ("brand", "brand-soft", "brand-foreground", "chart-1"):
            continue
        L.append(f'    readonly property color {camel(key)}: dark ? "{qt_color(dark[key])}" : "{qt_color(light[key])}"')
    L += ["", "    // ---- brand: skin or host accent ----", "    readonly property var skins: ({"]
    for i, (name, s) in enumerate(skins.items()):
        comma = "," if i < len(skins) - 1 else ""
        L.append(f'        "{name}": ["{qt_color(s["dark"]["brand"])}", "{qt_color(s["light"]["brand"])}"]{comma}')
    L += [
        "    })",
        f'    readonly property color skinBrand: (skins[skin] || skins["default"])[dark ? 0 : 1]',
        "    readonly property color brand: brandOverride.a > 0 ? brandOverride : skinBrand",
        "    readonly property color brandSoft: Qt.rgba(brand.r, brand.g, brand.b, dark ? 0.16 : 0.12)",
        "    readonly property color brandHover: dark ? Qt.lighter(brand, 1.08) : Qt.darker(brand, 1.08)",
        "    // ink on a solid brand fill: dark ink on light accents (pink, amber), white otherwise",
        "    readonly property color brandForeground: (0.2126 * brand.r + 0.7152 * brand.g + 0.0722 * brand.b) > 0.62"
        ' ? "#ff111114" : "#fffafafa"',
        "    readonly property color chart1: brand",
        "    readonly property var chartPalette: [chart1, chart2, chart3, chart4, chart5]",
        "",
        "    // ---- derived for the desktop (not HX-UI tokens) ----",
    ]
    for key, (d, l, why) in DERIVED.items():
        L.append(f'    readonly property color {key}: dark ? "{d}" : "{l}" // {why}')
    L += [
        "    readonly property color successSoft: Qt.rgba(success.r, success.g, success.b, 0.14)",
        "    readonly property color warningSoft: Qt.rgba(warning.r, warning.g, warning.b, 0.14)",
        "    readonly property color infoSoft: Qt.rgba(info.r, info.g, info.b, 0.14)",
        "    readonly property color destructiveSoft: Qt.rgba(destructive.r, destructive.g, destructive.b, 0.14)",
        "",
        "    // ---- radius (HX-UI) ----",
    ]
    for key, v in tokens["radius"].items():
        L.append(f"    readonly property int radius{key[:1].upper() + key[1:]}: {v}")
    L.append("    readonly property int radiusFull: 9999")
    L += ["", "    // ---- spacing (derived, 4 px grid) ----"]
    L += [f"    readonly property int {k}: {v}" for k, v in SPACING.items()]
    L += ["", "    // ---- type scale in px (derived) ----"]
    L += [f"    readonly property int {k}: {v}" for k, v in TYPE.items()]
    L += [
        "    // resolved by hxui::init() from the token stack; empty = application default font",
        "    property string fontSans: Qt.application.font.family",
        "    property string fontMono: HxUtil.monoFamily",
        "",
        "    // ---- motion (HX-UI); 0 under reduced motion so every Behavior lands on its end state at once ----",
    ]
    for key, v in tokens["motion"]["duration"].items():
        L.append(f"    readonly property int dur{key[:1].upper() + key[1:]}: reducedMotion ? 0 : {v}")
    for key, v in tokens["motion"]["easing"].items():
        # QML BezierSpline wants the curve's control points followed by its end point (1, 1)
        L.append(f"    readonly property var ease{camel('-' + key)}: [{', '.join(str(x) for x in v)}, 1, 1]")
    L += ["}", ""]
    return "\n".join(L)


def render_fonts(tokens: dict) -> str:
    sans = families(tokens["font"]["sans"]) + FONT_FALLBACK_SANS
    mono = families(tokens["font"]["mono"]) + FONT_FALLBACK_MONO
    q = lambda xs: ", ".join(f'"{x}"' for x in dict.fromkeys(xs))
    return "\n".join([
        f"// GENERATED by tools/gen_theme.py from HX-UI tokens v{tokens.get('version', '?')}. Do not edit.",
        "// Font stacks: the HX-UI token stack first, then common Linux families. hxui::init() picks the first installed",
        "// and appends every installed fallback family (CJK, scripts, emoji, symbols) after it (src/cpp/fonts.cpp).",
        "#pragma once",
        "",
        "namespace hxui::tokens {",
        f"inline constexpr const char *kSansStack[] = {{{q(sans)}}};",
        f"inline constexpr const char *kMonoStack[] = {{{q(mono)}}};",
        f"inline constexpr const char *kCjkFallback[] = {{{q(FONT_FALLBACK_CJK)}}};",
        f"inline constexpr const char *kMonoCjkFallback[] = {{{q(FONT_FALLBACK_MONO_CJK)}}};",
        f"inline constexpr const char *kScriptFallback[] = {{{q(FONT_FALLBACK_SCRIPTS)}}};",
        f"inline constexpr const char *kEmojiFallback[] = {{{q(FONT_FALLBACK_EMOJI)}}};",
        f"inline constexpr const char *kSymbolFallback[] = {{{q(FONT_FALLBACK_SYMBOLS)}}};",
        f'inline constexpr const char *kTokensVersion = "{tokens.get("version", "?")}";',
        "} // namespace hxui::tokens",
        "",
    ])


def main() -> int:
    args = [a for a in sys.argv[1:] if a != "--check"]
    check = "--check" in sys.argv
    src = Path(args[0]) if args else ROOT / "tokens" / "hx-ui-tokens.json"
    out = Path(args[1]) if len(args) > 1 else ROOT / "src" / "generated"
    tokens = json.loads(src.read_text(encoding="utf-8"))
    if tokens.get("$schema") != "hx-ui-tokens/1":
        print(f"unexpected schema {tokens.get('$schema')!r}", file=sys.stderr)
        return 2
    files = {"Theme.qml": render_theme(tokens, src.name), "theme_fonts.h": render_fonts(tokens)}
    stale = []
    for name, text in files.items():
        path = out / name
        if check:
            if not path.exists() or path.read_text(encoding="utf-8") != text:
                stale.append(name)
        else:
            out.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")
            print(f"wrote {path}")
    if stale:
        print("stale generated files (run tools/gen_theme.py): " + ", ".join(stale), file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
