#!/usr/bin/env python3
"""Generate the HxUi Theme singleton from the HX-UI token export (dist/tokens.json, schema hx-ui-tokens/1).

Usage: tools/gen_theme.py [--check | --lock] [tokens.json] [out-dir]
Defaults: tokens/hx-ui-tokens.json -> src/generated/{Theme.qml,theme_fonts.h,theme_presets.h}.
--check   exit 1 when the committed output differs from what the tokens produce, or the token copy drifted from
          tokens/hx-ui.lock.json (version + sha256), or a tokens/platform-delta.json key no longer matches HX-UI
          (ctest and CI run this).
--lock    rewrite tokens/hx-ui.lock.json from the token copy (after copying a new HX-UI export), then generate.

Refresh the token copy from HX-UI (dist/tokens.json of a release tag, or `bun run export-tokens` in HX-UI):
  cp <HX-UI>/dist/tokens.json tokens/hx-ui-tokens.json && python3 tools/gen_theme.py --lock
Radius / duration / type / spring steps come from the tokens; Qt's deliberate differences (Codex-measured sizes)
live in tokens/platform-delta.json with a reason each (tools/hxui_tokens.py).

Rules
- Every colour token becomes `readonly property color <camelCase>` switching on `dark`.
  CSS #RRGGBBAA is rewritten to Qt's #AARRGGBB.
- `brand` follows the HX-UI skin (`Theme.skin`, default = the token default) unless the host sets
  `Theme.brandOverride`.
- Colours are no longer constants: each token maps (TOKEN_MAP) to a key of the palette HxThemeEngine derives
  from the active theme's primitives; the built-in presets (PRESETS) and the radius / density / motion tables go
  to theme_presets.h for the engine. Components never hold raw colours.
"""
import json
import re
import sys
from pathlib import Path

import hxui_tokens

ROOT = Path(__file__).resolve().parent.parent

# ---- theme primitives (hxui-theme-v1) ----
# Every built-in preset is a set of primitives per variant; src/cpp/theme/themeengine.cpp derives every semantic
# colour from them at runtime (OKLab). HX is the default: neutral greys, one restrained blue accent; its semantic
# colours come from the HX-UI tokens. Fields a preset leaves out fall back to HX's.
BASE_PRIMITIVES = {"contrast": 50, "radius": 50, "density": "standard", "motion": "standard",
                   "translucentSidebar": True, "sidebarTint": None, "glassOpacity": None, "material": "frosted",
                   "fonts": {"ui": None, "mono": None}, "chrome": "codex"}
PRESETS = {
    # HX follows the Codex desktop default theme (DESIGN.md, 2027-01-01 revision). Codex's light sidebar is a
    # neutral plane (measured: #f3f3f3 on Windows, white in the macOS press shot, chroma 0), so light keeps only a
    # trace of the backdrop (96 %); dark keeps the default see-through tint (Codex's dark mica shows the wallpaper).
    "HX": {"dark": {"surface": "#181818", "ink": "#ffffff", "accent": "#339cff", "contrast": 60},
           "light": {"surface": "#ffffff", "ink": "#0d0d0d", "accent": "#0285ff", "contrast": 45, "glassOpacity": 96}},
    "Paper": {"dark": {"surface": "#1c1a17", "ink": "#ede7dc", "accent": "#e08a5c", "contrast": 45},
              "light": {"surface": "#fbf9f5", "ink": "#2a2622", "accent": "#b5562b", "contrast": 45}},
    "Graphite": {"dark": {"surface": "#1b1d20", "ink": "#e4e7eb", "accent": "#6aaee6", "radius": 35},
                 "light": {"surface": "#f5f6f8", "ink": "#1a1d21", "accent": "#2f6fb0", "radius": 35}},
    # Vetta follows the Open Vetta desktop (measured: content #16171f, sidebar #191a2c, selected ink ~8%)
    "Vetta": {"dark": {"surface": "#16171f", "ink": "#f4f5fa", "accent": "#7c7cff", "contrast": 50,
                       "sidebarTint": "#191a2c", "glassOpacity": 96, "chrome": "vetta"},
              "light": {"surface": "#fbfbfd", "ink": "#16171f", "accent": "#5b5bf0", "contrast": 50,
                        "sidebarTint": "#f1f2f8", "glassOpacity": 97, "chrome": "vetta"}},
    # Vetta's colours with a see-through sidebar: ~70 % tint over the compositor's (KWin) or the wallpaper blur
    "Frosted": {"dark": {"surface": "#16171f", "ink": "#f4f5fa", "accent": "#7c7cff", "contrast": 50,
                         "sidebarTint": "#191a2c", "glassOpacity": 68},
                "light": {"surface": "#fbfbfd", "ink": "#16171f", "accent": "#5b5bf0", "contrast": 50,
                          "sidebarTint": "#f1f2f8", "glassOpacity": 72}},
    # Apple's Liquid Glass (macOS 26): a thin tint, a bright specular rim, lensing at the edges (LiquidGlass)
    "Liquid Glass": {"dark": {"surface": "#16171f", "ink": "#f4f5fa", "accent": "#7c7cff", "contrast": 50,
                              "sidebarTint": "#191a2c", "glassOpacity": 42, "material": "liquid"},
                     "light": {"surface": "#fbfbfd", "ink": "#16171f", "accent": "#5b5bf0", "contrast": 50,
                               "sidebarTint": "#f1f2f8", "glassOpacity": 42, "material": "liquid"}},
    "Midnight": {"dark": {"surface": "#0e1117", "ink": "#e6edf3", "accent": "#4493f8", "contrast": 55},
                 "light": {"surface": "#f6f8fa", "ink": "#0e1117", "accent": "#0969da", "contrast": 55}},
    "High Contrast": {"dark": {"surface": "#000000", "ink": "#ffffff", "accent": "#4cc2ff", "contrast": 100},
                      "light": {"surface": "#ffffff", "ink": "#000000", "accent": "#0050c8", "contrast": 100}},
}
# HX-UI colour token -> derived palette key (the engine's output). Every token colour keeps its Theme property.
TOKEN_MAP = {
    "background": "background", "foreground": "textPrimary", "card": "card", "card-foreground": "textPrimary",
    "popover": "elevated", "popover-foreground": "textPrimary", "primary": "primary",
    "primary-foreground": "primaryInk", "secondary": "muted", "secondary-foreground": "textPrimary",
    "muted": "muted", "muted-foreground": "textSecondary", "accent": "neutralAccent",
    "accent-foreground": "textPrimary", "destructive": "danger", "success": "success", "warning": "warning",
    "info": "info", "border": "border", "input": "input", "ring": "focusRing", "chart-2": "chart2",
    "chart-3": "chart3", "chart-4": "chart4", "chart-5": "chart5", "sidebar": "sidebar",
    "sidebar-foreground": "textPrimary", "sidebar-primary": "primary", "sidebar-primary-foreground": "primaryInk",
    "sidebar-accent": "selected", "sidebar-accent-foreground": "textPrimary", "sidebar-border": "divider",
    "sidebar-ring": "focusRing",
    # HX-UI 2.32 shell tokens: the window floor and code blocks (the engine's canvas / codeBg keys)
    "canvas": "canvas", "code-bg": "codeBg",
}
# HX-UI 2.32 shell tokens the desktop Theme already has under its own name (no second property):
# hx-hover -> hover, hx-selected -> selected, hx-border-subtle -> divider, hx-border-strong -> borderStrong,
# hx-text-faint -> textFaint, hx-overlay-bg -> scrim. The seed skin fills those keys from the same tokens.
TOKEN_ALIASES = {"hx-hover": "hover", "hx-selected": "selected", "hx-border-subtle": "divider",
                 "hx-border-strong": "borderStrong", "hx-text-faint": "textFaint", "hx-overlay-bg": "scrim"}
# Tokens that are the same in every theme and mode (HX-UI --spectrum-1..7, the rainbow of Spectrum / voice effects):
# constants, not derived.
TOKEN_CONSTANTS = tuple(f"spectrum-{i}" for i in range(1, 8))
# Desktop-only colours derived by the engine (Theme name, palette key, why)
ENGINE_DERIVED = [
    ("surface", "background", "the variant's surface primitive (main area)"),
    ("ink", "textPrimary", "the variant's ink primitive (primary text)"),
    ("elevated", "elevated", "menus, popovers, dialogs"),
    ("hover", "hover", "hover fill on rows, buttons and tiles"),
    ("pressed", "pressed", "pressed neutral fill"),
    ("selected", "selected", "selected row / nav item: a soft fill, no bar"),
    ("borderStrong", "borderStrong", "focused or emphasised border"),
    ("divider", "divider", "1 px separators, lower contrast than border"),
    ("textPrimary", "textPrimary", "primary text"),
    ("textSecondary", "textSecondary", "secondary text (muted-foreground)"),
    ("textFaint", "textFaint", "captions, placeholders"),
    ("accentSoft", "accentSoft", "soft tint of the accent"),
    ("accentFill", "accentFill", "solid accent fill: badges, counts (a step deeper than accent on dark)"),
    ("accentLine", "accentLine", "accent outline of a chosen card or row (a step lighter on dark)"),
    ("accentInk", "accentInk", "ink on a solid accent fill"),
    ("link", "link", "link text: the accent at readable contrast"),
    ("focusRing", "focusRing", "keyboard focus ring"),
    ("shadow", "shadow", "drop shadow under the window and popups"),
    ("scrim", "scrim", "modal dialog backdrop"),
    ("popoverHover", "popoverHover", "hovered item inside menus and popovers"),
    ("onSolid", "onSolid", "ink on solid destructive / success / info fills"),
    ("latencyFair", "latencyFair", "latency 200-299 ms: between success and warning"),
    ("latencySlow", "latencySlow", "latency 500 ms and up: between warning and danger"),
    ("danger", "danger", "alias of destructive"),
    ("successSoft", "successSoft", "soft fill of success"),
    ("warningSoft", "warningSoft", "soft fill of warning"),
    ("infoSoft", "infoSoft", "soft fill of info"),
    ("destructiveSoft", "dangerSoft", "soft fill of destructive"),
    ("sidebarSolid", "sidebarSolid", "the sidebar's fill with no translucency (opaque glass tier)"),
    ("glassTint", "glassTint", "tint laid over the blurred backdrop of a Glass material"),
    ("glassRim", "glassRim", "specular rim of a Glass pane, brightest along the top"),
    ("glassRimSoft", "glassRimSoft", "the rim's base strength around the whole pane"),
    ("glassHighlight", "glassHighlight", "inner top highlight of a Glass pane (fades downwards)"),
    ("glassEdge", "glassEdge", "faint dark hairline just outside a Glass pane"),
    ("glassSpecular", "glassSpecular", "specular highlight of the liquid material: the lit side of the rim"),
    ("glassGlow", "glassGlow", "liquid material: the soft luminous band along the top / leading edge of the glass"),
    ("glassInnerShadow", "glassInnerShadow", "liquid material: the soft inner shadow at the glass rim (its thickness)"),
    ("glassPanel", "glassPanel", "liquid material: the fill over a floating glass panel (palette, toast), for legibility"),
    ("glassLensTint", "glassLensTint", "LiquidGlass tint over a dark backdrop (adaptive: lightens dark content)"),
    ("glassLensTintLight", "glassLensTintLight", "LiquidGlass tint over a light backdrop (adaptive: darkens it)"),
    ("glassShadow", "glassShadow", "soft shadow a floating Glass pane casts on the content plane"),
    ("glassLabel", "glassLabel", "primary label on glass: vibrant ink"),
    ("glassLabelSecondary", "glassLabelSecondary", "secondary label / icon on glass"),
    ("glassLabelFaint", "glassLabelFaint", "captions and counts on glass"),
    ("glassHover", "glassHover", "hover veil on glass rows"),
    ("glassSelected", "glassSelected", "selected row on glass: a translucent ink veil"),
    ("sidebarDivider", "sidebarDivider", "the 1 px line between the sidebar and the content plane"),
]
# Over video the controls stay dark in both themes (video pixels are never themed): constants, not derived.
MEDIA = {
    "mediaInk": ("#fffafafa", "icons and text over video"),
    "mediaInkMuted": ("#b8ffffff", "secondary text over video (time total, hints)"),
    "mediaScrim": ("#a6000000", "strongest stop of the gradient behind controls over video"),
    "mediaSurface": ("#eb18191c", "popups, menus and the OSD over video"),
    "mediaHover": ("#1fffffff", "hover fill inside media popups and on media buttons"),
    "mediaTrack": ("#40ffffff", "seek / volume track at rest over video"),
    "mediaBuffered": ("#73ffffff", "buffered range on a seek bar over video"),
}
# Numbers the engine derives from radius / density / motion (Theme name, palette key)
ENGINE_NUMBERS = ["radiusSm", "radiusMd", "radiusLg", "radiusXl", "radius2xl", "space1", "space2", "space3",
                  "space4", "space5", "space6", "space8", "controlHeightSm", "controlHeight", "controlHeightLg",
                  "rowHeight", "sidebarWidth", "contrast", "radius3xl"]
# Radius steps at radius = 50 (scaled linearly by radius / 50, so 0 is square and 100 doubles them): HX-UI
# radius.* with the desktop's Codex-measured 6/8/10/12/16/20 from tokens/platform-delta.json (see load_tables)
RADIUS = {}
# Density: spacing steps (4 px grid), control heights, nav row height and sidebar width
DENSITY = {
    "compact": {"space1": 4, "space2": 6, "space3": 10, "space4": 12, "space5": 16, "space6": 20, "space8": 28,
                "controlHeightSm": 24, "controlHeight": 28, "controlHeightLg": 32, "rowHeight": 28,
                "sidebarWidth": 224},
    "standard": {"space1": 4, "space2": 8, "space3": 12, "space4": 16, "space5": 20, "space6": 24, "space8": 32,
                 "controlHeightSm": 28, "controlHeight": 32, "controlHeightLg": 36, "rowHeight": 32,
                 "sidebarWidth": 240},
    "comfortable": {"space1": 6, "space2": 10, "space3": 14, "space4": 18, "space5": 24, "space6": 28,
                    "space8": 36, "controlHeightSm": 32, "controlHeight": 36, "controlHeightLg": 40,
                    "rowHeight": 36, "sidebarWidth": 256},
}
# Motion: fast (hover, press) / base (expand, switch) / slow (panel slide). reduced scales by 0.6; off is 0.
# durRipple: press ripple expansion; durReveal: theme switch circular reveal; durSettle: HX-UI motion.duration.settle.
# HX-UI motion.duration.* with the desktop's 120/200/320/260 and Qt-only keys from platform-delta.json.
MOTION = {}
# spring motion tokens: settle (ms to within 1 %) and damping ratio (1 = no overshoot) for SpringValue, from HX-UI
# motion.spring.* when it has them (else platform-delta.json); under reduced motion settle is 0 (lands at once).
SPRINGS = {}
# SpringAnimation spring / damping for SpringBehavior (Qt-only tuning that matches each settle / ratio) and its use
SPRING_ANIM = {
    "springSnappy": (5.0, 0.42, "indicators, thumbs and knobs: quick with a hair of overshoot"),
    "springSmooth": (3.2, 0.5, "panels and sizes: no overshoot"),
    "springBouncy": (4.0, 0.22, "liquid material: a menu springing out, a lens landing, a droplet"),
    "springGentle": (2.2, 0.38, "slow follows: a trailing blob, a water lens"),
}
# Type scale in px: HX-UI type.size.* by role with the Codex 14 px UI base (20/600 section titles, 22/600 page
# titles) and the desktop-only steps from platform-delta.json.
TYPE = {}


def load_tables(src: Path) -> "hxui_tokens.Tokens":
    """Fill RADIUS / MOTION / TYPE / SPRINGS from the tokens and the platform delta."""
    t = hxui_tokens.load(src)
    RADIUS.clear(); RADIUS.update(t.table(hxui_tokens.RADIUS_KEYS))
    MOTION.clear(); MOTION.update(t.table(hxui_tokens.MOTION_KEYS))
    TYPE.clear(); TYPE.update(t.table(hxui_tokens.TYPE_KEYS))
    SPRINGS.clear()
    for name, sp in t.springs().items():
        SPRINGS[name] = (sp["settle"], sp["ratio"]) + SPRING_ANIM[name]
    return t


# Content column cap (px) for pages in the app shell
LAYOUT = {"maxContentWidth": 820,
          # sidebar rows (measured on Open Vetta): 31 px rows + 2 px gap = 33 px pitch, 16 px icon 12 px from the
          # sidebar's edge, rows 5 px in from each side, child rows indented 24 px
          "sidebarRowHeight": 31, "sidebarRowGap": 2, "sidebarIconSize": 16, "sidebarRowInset": 12,
          "sidebarRowMargin": 5, "sidebarIndent": 24, "sidebarFooterHeight": 44}
# Window chrome per `chrome` primitive (codex | vetta). The title bar is titleBarHeight + space2 tall (= the
# sidebar's header). codex: 36 + 8 = 44 px, Codex's toolbar row (Windows shot at 1x: content pane top to the
# toolbar's centre 22 px; macOS press shot 122 px at ~2.6-3x = 40-46 pt), window buttons at full ink, the
# Local / Worktree / Cloud style mode switch without a track (segmentStyle plain). vetta: Open Vetta's 52 px bar
# with the title 7 px down (centred 30 px down), quiet window buttons (55 % at rest), the tracked switch.
CHROME = {"codex": {"titleBarHeight": 36, "titleContentOffset": 0, "windowButtonOpacity": 100, "segmentStyle": "plain"},
          "vetta": {"titleBarHeight": 44, "titleContentOffset": 7, "windowButtonOpacity": 55, "segmentStyle": "track"}}
# Chart effects (ChartEffects, every chart in src/qml): host-switchable defaults. Each chart also has its own switch.
# ---- material skins (HX-UI 2.33 quiet, multica) ----
# Skins that change the neutrals (surfaces, ink, borders, semantic colours) but not the accent: HX-UI
# src/hooks/theme-script.ts:8 "皮肤: 与强调色正交, 换材质". Their colour tokens (tokens.json skins.<name>) go to
# theme_presets.h and HxThemeEngine.skinPalette lays them over the theme's palette. What the tokens cannot carry
# (capsule controls, card / popup radii, inner highlights, wells, knobs) is SKIN_MATERIAL below, taken from HX-UI
# src/styles/quiet.css, multica.css and the skin blocks of theme.css (file:line on each value). Per mode; a value
# "token:<name>" is that skin's colour token, a string of CSS box-shadow is converted with css_shadow.
SKIN_MATERIAL = {
    "quiet": {
        "both": {
            "pill": True,               # quiet.css:14-16 buttons, inputs, selects, toggles, segments, badges: 9999px
            "cardRadius": 24,           # quiet.css:46
            "popupRadius": 16,          # quiet.css:52 popover / menus / select
            "dialogRadius": 24,         # quiet.css:56
            "dialogFill": "token:card", # quiet.css:57
            "cardEdge": "token:border", # quiet.css:47
            "well": "token:quiet-well", # quiet.css:64 inputs, segment tracks, switch track (unchecked fill is ink 12 %)
            "thumb": "token:quiet-thumb",        # quiet.css:135 the segment thumb
            "sheen": "token:quiet-sheen",        # quiet.css:31 top of the primary button's 2-3 % gradient
            "tint": "token:quiet-tint",          # quiet.css:36 top of the secondary / outline gradient
            "placeholder": "token:quiet-faint",  # quiet.css:75
            "ghost": "token:quiet-ghost",
            "knobTop": "#ffffff", "knobBottom": "#ececef",  # theme.css:248 --quiet-knob (dark keeps it)
            "trackOff": "ink:0.12",     # quiet.css:91 unchecked switch: foreground 12 %
            "switchWidth": 44, "switchHeight": 26, "switchKnob": 20,  # quiet.css:87-88, 96
            "popupShadow": "float",     # quiet.css:53 var(--shadow-float) (the skin's own, tokens shadow.skins)
        },
        "light": {
            "highlight": "#b3ffffff",   # theme.css:238 --quiet-edge: inset 0 1px 0 rgb(255 255 255 / 0.7)
            "cardShadow": "0 1px 2px rgb(0 0 0 / 0.04), 0 16px 40px -20px rgb(0 0 0 / 0.14)",  # theme.css:239
            "thumbShadow": "0 1px 2px rgb(0 0 0 / 0.08), 0 0 0 0.5px rgb(0 0 0 / 0.08)",       # theme.css:243
            "knobShadow": "0 1px 3px rgb(0 0 0 / 0.25), 0 0 0 0.5px rgb(0 0 0 / 0.1)",         # theme.css:249
            "wellLine": "#0f000000",    # theme.css:241 --quiet-well-shadow: inset 0 1px 2px rgb(0 0 0 / 0.06)
        },
        "dark": {
            "highlight": "#0fffffff",   # theme.css:272
            "cardShadow": "0 24px 64px -24px rgb(0 0 0 / 0.9)",                                # theme.css:273
            "thumbShadow": "0 2px 6px rgb(0 0 0 / 0.45)",                                      # theme.css:277
            "knobShadow": "0 1px 3px rgb(0 0 0 / 0.35), 0 0 0 0.5px rgb(0 0 0 / 0.1)",         # theme.css:282
            "wellLine": "#80000000",    # theme.css:275 inset 0 1px 2px rgb(0 0 0 / 0.5)
        },
    },
    "multica": {
        "both": {
            "popupRadius": 12,          # multica.css:21 --radius-xl with --radius 0.5rem
            "dialogRadius": 12,         # multica.css:34
            "menuItemRadius": 8,        # multica.css:28 --radius-lg
            "cardEdge": "token:multica-edge",    # multica.css:15
            "popupEdge": "token:multica-edge",   # multica.css:22
            "hover": "token:multica-hover",      # multica.css:53 outline / ghost button hover
            "placeholder": "token:multica-faint",  # multica.css:58
            "tooltip": "token:hx-tooltip-bg", "tooltipInk": "token:hx-tooltip-fg",  # theme.css:336-337
            "cardShadow": "soft",       # multica.css:16 var(--shadow-soft)
            "thumb": "token:background",  # multica.css:60-64 the active segment: canvas fill + soft shadow
            "thumbShadow": "soft",
        },
        "light": {"popupShadow": "0 8px 24px rgb(15 23 42 / 0.08), 0 2px 6px rgb(15 23 42 / 0.05)"},  # theme.css:329
        "dark": {"popupShadow": "0 12px 32px -4px rgb(0 0 0 / 0.54), 0 4px 10px -2px rgb(0 0 0 / 0.32)"},  # theme.css:371
    },
}
CHART_FX = {"chartCrosshair": ("true", "snapping crosshair + value pill on hover (axis charts: glides along the curve)"),
            "chartReveal": ("true", "entry: a light band sweeps across and the marks ink in behind it (once, when shown)"),
            "chartHoverGlow": ("true", "hover: light wakes in the marks near the pointer, fades on leave"),
            "chartParticles": ("true", "data change: the marks scatter into particles and regroup as the new data")}

# UI / code stacks (DESIGN.md revision): PingFang SC where the system has it (never bundled), then the open Source
# Han / Noto CJK families (the AppImage bundles Noto Sans CJK SC). These replace the HX-UI web token stacks.
UI_STACK = ["PingFang SC", "Source Han Sans SC", "Noto Sans CJK SC", "Noto Sans SC"]
MONO_STACK = ["SF Mono", "JetBrains Mono", "Noto Sans Mono"]
# Families tried after the UI stack when none of it is installed (Linux desktops).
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


def css_hex(css: str) -> str:
    """CSS colour -> lowercase #rrggbb (primitives are opaque)."""
    q = qt_color(css)
    return "#" + q[-6:]


def _split_top(text: str) -> list:
    """Split a CSS list on commas outside parentheses."""
    out, depth, cur = [], 0, ""
    for ch in text:
        depth += ch == "("
        depth -= ch == ")"
        if ch == "," and depth == 0:
            out.append(cur.strip())
            cur = ""
        else:
            cur += ch
    if cur.strip():
        out.append(cur.strip())
    return out


def _oklch_hex(L: float, C: float, H: float, a: float) -> str:
    """OKLCH -> Qt #aarrggbb (HX-UI shadows are oklch(L C H / a); same matrices as seed-theme.ts)."""
    import math
    A, B = C * math.cos(math.radians(H)), C * math.sin(math.radians(H))
    l, m, s_ = (L + 0.3963377774 * A + 0.2158037573 * B) ** 3, (L - 0.1055613458 * A - 0.0638541728 * B) ** 3, \
        (L - 0.0894841775 * A - 1.291485548 * B) ** 3
    lin = [4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s_,
           -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s_,
           -0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s_]
    g = [12.92 * x if x <= 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055 for x in lin]
    h2 = lambda x: f"{round(min(1.0, max(0.0, x)) * 255):02x}"
    return "#" + h2(a) + "".join(h2(x) for x in g)


def css_shadow(text: str):
    """CSS box-shadow -> [{x, y, blur, spread, color}] (outer layers; `none` / a fully clear layer drop out),
    or the name of the HX-UI shadow it refers to (var(--shadow-float) -> "float")."""
    ref = re.fullmatch(r"var\(--shadow-(\w+)\)", text.strip())
    if ref:
        return ref.group(1)
    layers = []
    for part in _split_top(text):
        if part.startswith("inset"):
            continue
        m = re.search(r"(oklch|rgb)\(([^)]*)\)|#([0-9a-fA-F]{3,8})\b", part)
        color = "#00000000"
        if m and m.group(1):
            nums, _, alpha = m.group(2).partition("/")
            v = [float(x) for x in nums.split()]
            a = float(alpha) if alpha.strip() else 1.0
            color = _oklch_hex(v[0], v[1], v[2], a) if m.group(1) == "oklch" else \
                "#" + f"{round(a * 255):02x}" + "".join(f"{int(x):02x}" for x in v)
        elif m:
            h = m.group(3)
            color = qt_color("#" + ("".join(c * 2 for c in h) if len(h) == 4 else h))
        lens = [float(x.replace("px", "")) for x in re.findall(r"-?[\d.]+(?:px)?(?=\s|$)", part[: m.start()] if m else part)]
        lens += [0.0] * (4 - len(lens))
        if color[1:3] == "00":
            continue
        layers.append({"x": lens[0], "y": lens[1], "blur": lens[2], "spread": lens[3], "color": color})
    return layers


def css_px(v: str) -> float:
    v = v.strip()
    if v.endswith("rem"):
        return float(v[:-3]) * 16
    if v.endswith("px"):
        return float(v[:-2])
    if v.endswith("%"):
        return float(v[:-1]) / 100
    return float(v)


def shell_materials(tokens: dict) -> dict:
    """tokens.json material.levels -> numbers per level (px, 0..1 alphas), shadows as css_shadow layers."""
    out = {}
    for name, lv in tokens.get("material", {}).get("levels", {}).items():
        out[name] = {"radius": css_px(lv["radius"]), "sheetGap": css_px(lv["hx-sheet-gap"]),
                     "sheetRadius": css_px(lv["hx-sheet-radius"]), "sheetAlpha": css_px(lv["hx-sheet-alpha"]),
                     "sidebarAlpha": css_px(lv["hx-sidebar-alpha"]), "shellAlpha": css_px(lv["hx-shell-alpha"]),
                     "hairline": css_px(lv["hx-hairline"]), "blurSidebar": css_px(lv["hx-blur-sidebar"]),
                     "blurSurface": css_px(lv["hx-blur-surface"]), "blurOverlay": css_px(lv["hx-blur-overlay"]),
                     "noise": css_px(lv["hx-noise"]), "sheetShadow": css_shadow(lv["hx-sheet-shadow"]),
                     "elevationCard": css_shadow(lv["hx-elevation-card"]),
                     "elevationFloat": css_shadow(lv["hx-elevation-float"])}
    return out


def material_skins(tokens: dict) -> list:
    """The HX-UI skins that change neutrals (SKIN_MATERIAL and present in tokens.json skins)."""
    return [k for k in SKIN_MATERIAL if k in tokens.get("skins", {})]


def skin_material(tokens: dict) -> dict:
    """SKIN_MATERIAL resolved per skin: [dark, light] objects (colours #aarrggbb, shadows as layers or a name)."""
    out = {}
    for name in material_skins(tokens):
        spec, pair = SKIN_MATERIAL[name], []
        for m in ("dark", "light"):
            colors = tokens["skins"][name][m]
            o = {}
            for k, v in {**spec.get("both", {}), **spec.get(m, {})}.items():
                if isinstance(v, str) and v.startswith("token:"):
                    v = qt_color(colors[v[6:]])
                elif isinstance(v, str) and v.startswith("ink:"):
                    ink = css_hex(colors["foreground"])
                    v = "#" + f"{round(float(v[4:]) * 255):02x}" + ink[1:7]
                elif isinstance(v, str) and k.endswith("Shadow") and v not in ("soft", "float"):
                    v = css_shadow(v)
                elif isinstance(v, str) and v.startswith("#"):
                    v = v.lower()
                o[k] = v
            pair.append(o)
        out[name] = pair
    return out


def js(v) -> str:
    return json.dumps(v, ensure_ascii=False, separators=(", ", ": "))


def presets(tokens: dict) -> dict:
    """Full primitives per preset and variant: BASE, then HX semantics from the tokens, then the preset's own."""
    sem = {m: {"success": css_hex(tokens["colors"][m]["success"]), "warning": css_hex(tokens["colors"][m]["warning"]),
               "danger": css_hex(tokens["colors"][m]["destructive"]), "info": css_hex(tokens["colors"][m]["info"])}
           for m in ("dark", "light")}
    out = {}
    for name, variants in PRESETS.items():
        out[name] = {}
        for m in ("dark", "light"):
            prim = json.loads(json.dumps(BASE_PRIMITIVES))
            prim.update({k: v for k, v in PRESETS["HX"][m].items() if k in ("surface", "ink", "accent")})
            prim["semantic"] = dict(sem[m])
            for k, v in variants[m].items():
                if k == "semantic":
                    prim["semantic"].update(v)
                elif k == "fonts":
                    prim["fonts"].update(v)
                else:
                    prim[k] = v
            out[name][m] = prim
    return out


def render_presets(tokens: dict) -> str:
    tables = {"presets": presets(tokens), "order": list(PRESETS), "radius": RADIUS, "density": DENSITY,
              "motion": MOTION, "chrome": CHROME, "seed": tokens.get("seed", {}),
              "skins": {k: {m: {t: c.lower() for t, c in tokens["skins"][k][m].items()} for m in ("dark", "light")}
                        for k in material_skins(tokens)}}
    body = json.dumps(tables, ensure_ascii=False, indent=1)
    return "\n".join([
        f"// GENERATED by tools/gen_theme.py from HX-UI tokens v{tokens.get('version', '?')}. Do not edit.",
        "// Built-in theme presets (hxui-theme-v1 primitives per variant) and the radius / density / motion tables the",
        "// engine derives numbers from (src/cpp/theme/themeengine.cpp).",
        "#pragma once",
        "",
        "namespace hxui::tokens {",
        f'inline constexpr const char *kThemeTables = R"json({body})json";',
        "} // namespace hxui::tokens",
        "",
    ])


def render_theme(tokens: dict, src_name: str) -> str:
    dark = tokens["colors"]["dark"]
    skins = {k: v for k, v in tokens.get("skins", {}).items()
             if all(v[m].get(x) == tokens["colors"][m].get(x) or x in ("brand", "chart-1", "brand-soft")
                    for m in ("dark", "light") for x in v[m])}
    L = [
        f"// GENERATED by tools/gen_theme.py from HX-UI tokens v{tokens.get('version', '?')} ({src_name}).",
        "// Do not edit: change the tokens in HX-UI (or the tables in the script) and regenerate.",
        "//",
        "// Theme: the one place components read colours, radii, spacing, type and motion from. Every value is derived",
        "// at runtime by HxThemeEngine from the active theme's primitives (surface, ink, accent, contrast, radius,",
        "// density, motion, fonts, semantic colours), so editing a primitive or importing a theme restyles every",
        "// component at once. Host apps set: mode (system | dark | light), skin (an HX-UI skin; default = the",
        "// theme's accent), brandOverride (own brand colour; transparent = follow skin / accent) and reducedMotion",
        "// (defaults to the desktop setting or the theme's motion: off). Theme.engine edits and shares themes.",
        "pragma Singleton",
        "import QtQuick",
        "",
        "QtObject {",
        '    property string mode: "system"',
        '    readonly property bool dark: mode === "dark" || (mode === "system" && Qt.styleHints.colorScheme !== Qt.ColorScheme.Light)',
        f'    property string skin: "default" // default (the theme accent), seed, {", ".join(material_skins(tokens))} (material skins), or one of: {", ".join(skins)}',
        '    property color brandOverride: "transparent"',
        "    // skin \"seed\" (HX-UI 2.32 seed skin): every colour from 14 seeds per mode; seeds is {dark: {..}, light: {..}}",
        "    // (or one set for both), each the three inputs {bg, fg, accent} or any of the 14 seeds (HX-UI names:",
        "    // canvas sidebar sheet card border text textMuted accent accentText link success warning danger codeBg);",
        "    // empty = HX-UI's default seeds. seedContrast 0..1 as HX-UI --hx-contrast. Other skins ignore both.",
        "    property var seeds: ({})",
        "    property real seedContrast: 0.5",
        "    readonly property var engine: HxThemeEngine",
        "    // the active variant's derived values (HxThemeEngine.darkPalette / lightPalette; seed skin: seedPalette)",
        "    readonly property var basePalette: dark ? HxThemeEngine.darkPalette : HxThemeEngine.lightPalette",
        "    // material skins (HX-UI 2.33 quiet / multica) replace the neutrals and keep the theme's accent: skinPalette",
        f"    readonly property var materialSkins: {js(material_skins(tokens))}",
        '    readonly property var derived: skin === "seed" ? HxThemeEngine.seedPalette(basePalette, dark, seeds, seedContrast)',
        '        : materialSkins.indexOf(skin) >= 0 ? HxThemeEngine.skinPalette(basePalette, dark, skin) : basePalette',
        '    property bool reducedMotion: HxUtil.systemReducedMotion || derived.motion === "off"',
        "    // clickable controls show the pointing hand when on (like macOS / Codex \"Use pointer cursors\"); off: the arrow",
        "    property bool pointerCursors: false",
        "    readonly property int clickCursor: pointerCursors ? Qt.PointingHandCursor : Qt.ArrowCursor",
        "    // true while ThemeTransition applies a theme change under its frozen frame: every Behavior lands at once,",
        "    // so hundreds of per-item colour animations never run (one snapshot cross-fade / wave carries the change)",
        "    property bool restyling: false",
        "    readonly property string presetName: HxThemeEngine.presetName",
        "    readonly property string motion: derived.motion // off | reduced | standard",
        "    readonly property string density: derived.density // compact | standard | comfortable",
        "    readonly property bool translucentSidebar: derived.translucentSidebar",
        '    readonly property string material: derived.material // solid | frosted | liquid (glass material)',
        "",
        "    // ---- HX-UI colour tokens (derived) ----",
    ]
    for key in dark:
        if key in ("brand", "brand-soft", "brand-foreground", "chart-1") or key in TOKEN_ALIASES or key in TOKEN_CONSTANTS:
            continue
        if key not in TOKEN_MAP:
            raise SystemExit(f"token {key!r} has no entry in TOKEN_MAP")
        L.append(f"    readonly property color {camel(key)}: derived.{TOKEN_MAP[key]}")
    L += ["", "    // ---- brand: the theme accent, an HX-UI skin or the host's colour ----",
          "    readonly property var skins: ({"]
    for i, (name, sk) in enumerate(skins.items()):
        comma = "," if i < len(skins) - 1 else ""
        L.append(f'        "{name}": ["{qt_color(sk["dark"]["brand"])}", "{qt_color(sk["light"]["brand"])}"]{comma}')
    L += [
        "    })",
        "    readonly property color skinBrand: skins[skin] !== undefined ? skins[skin][dark ? 0 : 1] : derived.accent",
        "    readonly property color brand: brandOverride.a > 0 ? brandOverride : skinBrand",
        "    readonly property color brandSoft: Qt.rgba(brand.r, brand.g, brand.b, dark ? 0.16 : 0.12)",
        "    readonly property color brandHover: dark ? Qt.lighter(brand, 1.08) : Qt.darker(brand, 1.08)",
        "    // ink on a solid brand fill: dark ink on light accents (pink, amber), white otherwise",
        "    readonly property color brandForeground: (0.2126 * brand.r + 0.7152 * brand.g + 0.0722 * brand.b) > 0.62"
        ' ? "#ff111114" : "#fffafafa"',
        "    // the seed skin's chart-1 is its own (a near-grey accent gives way to the palette's indigo, HX-UI 2.33)",
        '    readonly property color chart1: skin === "seed" && brandOverride.a === 0 ? derived.chart1 : brand',
        "    readonly property var chartPalette: [chart1, chart2, chart3, chart4, chart5]",
        "",
        "    // ---- derived for the desktop (not HX-UI tokens) ----",
    ]
    for key, src, why in ENGINE_DERIVED:
        L.append(f"    readonly property color {key}: derived.{src} // {why}")
    for key, (v, why) in MEDIA.items():
        L.append(f'    readonly property color {key}: "{v}" // {why}')
    L.append("    // HX-UI --spectrum-1..7: the rainbow of the Spectrum / voice effects, the same in every theme")
    for key in TOKEN_CONSTANTS:
        L.append(f'    readonly property color {camel(key)}: "{qt_color(dark[key])}"')
    L.append(f"    readonly property var spectrumPalette: [{', '.join(camel(k) for k in TOKEN_CONSTANTS)}]")
    L += ["", "    // ---- radius / spacing / control sizes (derived from the radius and density primitives) ----"]
    for key in ENGINE_NUMBERS:
        L.append(f"    readonly property int {key}: derived.{key}")
    L.append("    readonly property int radiusFull: 9999")
    L += ["", "    // ---- layout ----"]
    L += [f"    readonly property int {k}: {v}" for k, v in LAYOUT.items()]
    L += ["", "    // ---- window chrome (the chrome primitive: codex | vetta; CHROME in tools/gen_theme.py) ----",
          '    readonly property string chrome: derived.chrome',
          "    readonly property int titleBarHeight: derived.titleBarHeight // + space2 = the title bar / sidebar header",
          "    readonly property int titleContentOffset: derived.titleContentOffset // title + actions pushed down the bar",
          "    readonly property real windowButtonOpacity: derived.windowButtonOpacity / 100 // window buttons at rest",
          '    readonly property string segmentStyle: derived.segmentStyle // mode switches: plain (no track) | track',
          "    // the composer: white on white in Codex light, one step off the page otherwise",
          '    readonly property color composerFill: derived.chrome === "codex" && !dark ? surface : card',
          ]
    if "blur" in tokens:
        L += ["", "    // ---- HX-UI 2.30 glass blur (px) ----"]
        L += [f"    readonly property int {camel('blur-' + k)}: {v}" for k, v in tokens["blur"].items()]
    if "shadow" in tokens:
        sh = tokens["shadow"]
        L += ["", "    // ---- HX-UI shadows, one {x, y, blur, spread, color} per layer (colours #aarrggbb) ----"]
        sk = {n: {m: {k: css_shadow(v) for k, v in sh["skins"][n][m].items()} for m in ("dark", "light")}
              for n in material_skins(tokens) if n in sh.get("skins", {})}
        if sk:
            L.append("    // the material skins' own (tokens shadow.skins)")
            L.append(f"    readonly property var skinShadows: ({js(sk)})")
        for k in sh["light"]:
            own = (f"skinShadows[skin] !== undefined && skinShadows[skin][dark ? \"dark\" : \"light\"].{k} !== undefined"
                   f" ? skinShadows[skin][dark ? \"dark\" : \"light\"].{k} : ") if sk else ""
            L.append(f"    readonly property var {camel('shadow-' + k)}: {own}dark ? {js(css_shadow(sh['dark'][k]))}"
                     f" : {js(css_shadow(sh['light'][k]))}")
    if "material" in tokens:
        mats = shell_materials(tokens)
        L += ["", "    // ---- HX-UI 2.32 window material (data-material): numbers per level, px and 0..1 alphas ----",
              "    // \"\" = not set: components keep their own values. flat | paper | glass | relief | solid: a host that sets",
              "    // it gets HX-UI's sheet gap / radii / blur / shadows for that level in `shell`; Card takes its radius",
              "    // (HX-UI rounded-xl = the material's radius + 4 px).",
              '    property string shellMaterial: ""',
              f"    readonly property var shellMaterials: ({js(mats)})",
              f'    readonly property var shell: shellMaterials[shellMaterial !== "" ? shellMaterial : "{tokens["material"].get("default", "flat")}"]',
              "    // a shadow token of `shell` (a layer list, or the name of shadowSoft / shadowFloat) as layers",
              '    function shadowLayers(v) { return typeof v === "string" ? (v === "float" ? shadowFloat : shadowSoft) : v }']
    if material_skins(tokens):
        L += ["", "    // ---- material skins (HX-UI 2.33 quiet / multica): what the colour tokens cannot carry ----",
              "    // (SKIN_MATERIAL in tools/gen_theme.py, from HX-UI quiet.css / multica.css). skinMaterial is null outside",
              "    // them, and every helper below then answers the component's own value, so nothing changes by default.",
              f"    readonly property var skinMaterials: ({js(skin_material(tokens))})",
              "    readonly property var skinMaterial: skinMaterials[skin] !== undefined ? skinMaterials[skin][dark ? 0 : 1] : null",
              "    // capsule controls (quiet): buttons, fields, badges, segments, switches",
              "    readonly property bool controlPill: skinMaterial !== null && skinMaterial.pill === true",
              "    // a number / colour / flag of the skin's material, or `fallback` (the component's own) when it has none",
              "    function skinValue(key, fallback) { return skinMaterial !== null && skinMaterial[key] !== undefined ? skinMaterial[key] : fallback }",
              "    // a shadow of the skin's material as layers ([] when it has none)",
              '    function skinShadow(key) { const v = skinValue(key, []); return typeof v === "string" ? shadowLayers(v) : v }']
    L += ["", "    // ---- chart effects (ChartEffects): the host may turn each off for every chart ----"]
    L += [f"    property bool {k}: {v} // {why}" for k, (v, why) in CHART_FX.items()]
    L += ["", "    // ---- type scale in px ----",
          "    // base UI size (HX-UI 2.32 --hx-font-size, its text-sm): 0 = the default fontBody; set, every step of the",
          "    // desktop scale moves by the same difference (as HX-UI's text-xs .. text-xl follow text-sm)",
          "    property int fontSize: 0",
          f"    readonly property int fontShift: fontSize > 0 ? fontSize - {TYPE['fontBody']} : 0"]
    L += [f"    readonly property int {k}: {v} + fontShift" for k, v in TYPE.items()]
    ty = tokens.get("type", {})
    if ty:
        L.append("    // HX-UI 2.30 type scale for landing / marketing surfaces (px, from rem x 16; not moved by fontSize)")
        for k, v in ty["size"].items():
            L.append(f"    readonly property int {camel('text-' + k)}: {round(css_px(v))}")
        L.append("    // letter spacing in em (font.letterSpacing wants px: Theme.tracking(Theme.trackingDisplay, size))")
        for k, v in ty["tracking"].items():
            L.append(f"    readonly property real {camel('tracking-' + k)}: {float(v.replace('em', ''))}")
        L.append("    function tracking(em, pixelSize) { return em * pixelSize }")
    L += [
        "    // the theme's fonts.ui / fonts.mono, else what hxui::init() resolved from the token stack",
        '    property string fontSans: derived.fontUi !== "" ? derived.fontUi : Qt.application.font.family',
        '    property string fontMono: derived.fontMono !== "" ? derived.fontMono : HxUtil.monoFamily',
        "    // Text.RenderType the library uses (HxUtil.textRenderType; hxui::init() makes it the window default too)",
        "    readonly property int textRenderType: HxUtil.textRenderType",
        "",
        "    // ---- crispness: one device pixel in logical units, for dividers and outer borders ----",
        "    // pixelRatio follows the primary screen; a window on another screen may set it from Screen.devicePixelRatio.",
        "    property real pixelRatio: Qt.application.screens.length > 0 ? Qt.application.screens[0].devicePixelRatio : 1",
        "    readonly property real hairline: 1 / Math.max(1, pixelRatio)",
        "    // snap a logical coordinate to the device pixel grid (x: Theme.snap(...)), so a hairline lands on one row",
        "    function snap(v) { return Math.round(v * pixelRatio) / pixelRatio }",
        "",
        "    // ---- motion (motion primitive); 0 under reduced motion (and while restyling) so every Behavior lands on its end state ----",
    ]
    for key in ("durFast", "durBase", "durSlow", "durRipple", "durReveal", "durSettle"):
        L.append(f"    readonly property int {key}: reducedMotion || restyling ? 0 : derived.{key}")
    for key, (settle, ratio, spr, damp, why) in SPRINGS.items():
        L.append(f"    // {why}")
        L.append(f"    readonly property var {key}: ({{ settle: reducedMotion ? 0 : {settle}, ratio: {ratio}, "
                 f"spring: {spr}, damping: {damp} }})")
    L.append("    // the one fade kept under reduced motion: a large change (theme switch) cross-fades instead of cutting")
    L.append("    readonly property int durCrossFade: 150")
    for key, v in tokens["motion"]["easing"].items():
        # QML BezierSpline wants the curve's control points followed by its end point (1, 1)
        L.append(f"    readonly property var ease{camel('-' + key)}: [{', '.join(str(x) for x in v)}, 1, 1]")
    L.append("    readonly property var easeOutCubic: [0.33, 1, 0.68, 1, 1, 1]")
    L += [
        "",
        "    // ---- effects: opt-in shader / glass / motion primitives (GlassLens, PrismEdge, MergeGroup, Distortion) ----",
        "    // Off under solid / frosted (Codex-flat); the liquid material turns them on. Hosts may set each one.",
        '    property bool liquidFx: material === "liquid" && translucentSidebar',
        "    // press feedback of Ripple: ink (a soft disc) | distort (a refracting wave whose strength follows the press)",
        '    property string rippleStyle: liquidFx ? "distort" : "ink"',
        "    property bool lensFx: liquidFx  // selection thumbs / knobs become magnifying glass lenses",
        "    property bool prismFx: liquidFx // chromatic (RGB-split) rims on selected thumbs",
        "    property bool mergeFx: liquidFx // sibling capsules blend (SDF smooth union) while they move",
        ]
    L.append("    // popup enter / exit for Dialog and CommandPalette without their own `motion`: scale | expand | genie")
    L.append('    property string popupMotion: "scale"')
    L += ["}", ""]
    return "\n".join(L)


def render_fonts(tokens: dict) -> str:
    sans = UI_STACK + FONT_FALLBACK_SANS
    mono = MONO_STACK + FONT_FALLBACK_MONO
    q = lambda xs: ", ".join(f'"{x}"' for x in dict.fromkeys(xs))
    return "\n".join([
        f"// GENERATED by tools/gen_theme.py from HX-UI tokens v{tokens.get('version', '?')}. Do not edit.",
        "// Font stacks: PingFang SC / Source Han / Noto CJK first, then common Linux families. hxui::init() picks the first installed",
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
    args = [a for a in sys.argv[1:] if a not in ("--check", "--lock")]
    check = "--check" in sys.argv
    src = Path(args[0]) if args else ROOT / "tokens" / "hx-ui-tokens.json"
    out = Path(args[1]) if len(args) > 1 else ROOT / "src" / "generated"
    tokens = json.loads(src.read_text(encoding="utf-8"))
    if tokens.get("$schema") != "hx-ui-tokens/1":
        print(f"unexpected schema {tokens.get('$schema')!r}", file=sys.stderr)
        return 2
    if "--lock" in sys.argv and not check:
        print("wrote lock", hxui_tokens.write_lock(src))
    t = load_tables(src)
    files = {"Theme.qml": render_theme(tokens, src.name), "theme_fonts.h": render_fonts(tokens),
             "theme_presets.h": render_presets(tokens)}
    drift = hxui_tokens.problems(src, t)
    for line in drift:
        print("token drift: " + line, file=sys.stderr)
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
    return 1 if drift and check else 0


if __name__ == "__main__":
    sys.exit(main())
