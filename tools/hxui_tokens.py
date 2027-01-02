"""HX-UI token lock and platform delta, shared by tools/gen_theme.py.

tokens/hx-ui-tokens.json    copy of HX-UI dist/tokens.json (HengXin666/HX-UI, `bun run export-tokens`)
tokens/hx-ui.lock.json      {version, sha256, source}: which HX-UI export the copy is; --check fails on any drift
tokens/platform-delta.json  the keys HX-UI-Qt deliberately sets differently, each with the token value it was written
                            against and a reason (see its `about`)

Desktop tables (radius / motion / type / springs) are resolved per Theme name from a token path: the delta's `qt`
value when the path is in the delta, else the token. Removing a delta key makes the Theme follow HX-UI.

Upgrade: copy the new dist/tokens.json over tokens/hx-ui-tokens.json, run `tools/gen_theme.py --lock` (rewrites
the lock), fix each delta key --check reports as changed upstream, regenerate, look at the gallery shots.
"""
import hashlib
import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOKENS = ROOT / "tokens" / "hx-ui-tokens.json"
LOCK = ROOT / "tokens" / "hx-ui.lock.json"
DELTA = ROOT / "tokens" / "platform-delta.json"
SOURCE = "HengXin666/HX-UI dist/tokens.json"

# Theme name -> token path, in the order the tables are written (theme_presets.h / Theme.qml keep this order)
RADIUS_KEYS = {"radiusSm": "radius.sm", "radiusMd": "radius.md", "radiusLg": "radius.lg", "radiusXl": "radius.xl",
               "radius2xl": "radius.2xl", "radius3xl": "radius.3xl"}
MOTION_KEYS = {"durFast": "motion.duration.fast", "durBase": "motion.duration.base",
               "durSlow": "motion.duration.slow", "durRipple": "motion.duration.ripple",
               "durReveal": "motion.duration.reveal", "durSettle": "motion.duration.settle",
               "reducedScale": "motion.duration.reducedScale"}
# Qt's steps by role: caption = HX-UI micro, section title = HX-UI heading (both 20 px / 600)
TYPE_KEYS = {"fontCaption": "type.size.micro", "fontSmall": "type.size.small", "fontBody": "type.size.body",
             "fontLarge": "type.size.large", "fontTitle": "type.size.heading", "fontHeading": "type.size.pageHeading",
             "fontStat": "type.size.stat", "fontDisplay": "type.size.desktopDisplay"}
SPRING_KEYS = {"springSnappy": "motion.spring.snappy", "springSmooth": "motion.spring.smooth",
               "springBouncy": "motion.spring.bouncy", "springGentle": "motion.spring.gentle"}
_MISSING = object()


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def lookup(tokens: dict, path: str):
    node = tokens
    for part in path.split("."):
        if not isinstance(node, dict) or part not in node:
            return _MISSING
        node = node[part]
    return node


def px(v) -> float:
    if isinstance(v, (int, float)):
        return float(v)
    v = str(v).strip()
    if v.endswith("rem"):
        return float(v[:-3]) * 16
    return float(v.removesuffix("px").removesuffix("ms"))


def spring(v) -> dict:
    """A motion.spring.* token -> {settle (ms to within 1 %), ratio (damping ratio)}. Accepts {settle, ratio},
    {response (s), dampingRatio} (Apple / HX-UI-KT) or {stiffness, damping, mass} (Motion presets, HX-UI)."""
    if "settle" in v:
        return {"settle": int(round(px(v["settle"]))), "ratio": float(v.get("ratio", v.get("dampingRatio", 1.0)))}
    if "response" in v:
        w0, zeta = 2 * math.pi / float(v["response"]), float(v.get("dampingRatio", v.get("ratio", 1.0)))
    else:
        k, c, m = float(v["stiffness"]), float(v["damping"]), float(v.get("mass", 1.0))
        w0, zeta = math.sqrt(k / m), c / (2 * math.sqrt(k * m))
    decay = zeta * w0 if zeta < 1 else w0 * (zeta - math.sqrt(zeta * zeta - 1))  # slowest pole
    return {"settle": int(round(1000 * math.log(100) / decay / 10) * 10), "ratio": round(zeta, 2)}


class Tokens:
    """The token copy plus the platform delta; `used` records which delta keys a table consumed."""

    def __init__(self, tokens: dict, delta: dict):
        self.tokens, self.delta, self.used = tokens, delta.get("delta", {}), set()

    def value(self, path: str):
        if path in self.delta:
            self.used.add(path)
            return self.delta[path]["qt"]
        v = lookup(self.tokens, path)
        if v is _MISSING:
            ver = self.tokens.get("version")
            raise SystemExit(f"{path}: not in HX-UI tokens v{ver} and not in platform-delta.json")
        return v

    def table(self, keys: dict, conv=px) -> dict:
        out = {}
        for name, path in keys.items():
            v = conv(self.value(path))
            out[name] = int(v) if isinstance(v, float) and v.is_integer() and not path.endswith("Scale") else v
        return out

    def springs(self) -> dict:
        return {name: (self.value(path) if path in self.delta else spring(self.value(path)))
                for name, path in SPRING_KEYS.items()}


def load(src: Path) -> Tokens:
    tokens = json.loads(src.read_text(encoding="utf-8"))
    delta = json.loads(DELTA.read_text(encoding="utf-8")) if DELTA.exists() else {}
    return Tokens(tokens, delta)


def write_lock(src: Path) -> dict:
    tokens = json.loads(src.read_text(encoding="utf-8"))
    lock = {"version": tokens.get("version"), "sha256": sha256(src), "source": SOURCE,
            "file": str(src.resolve().relative_to(ROOT)) if src.resolve().is_relative_to(ROOT) else src.name}
    LOCK.write_text(json.dumps(lock, indent=2) + "\n", encoding="utf-8")
    return lock


def problems(src: Path, t: Tokens) -> list:
    """Drift between the token copy, the lock and the delta (empty = consistent). Call after the tables are built."""
    out = []
    if not LOCK.exists():
        return [f"{LOCK.relative_to(ROOT)} missing: run tools/gen_theme.py --lock"]
    lock = json.loads(LOCK.read_text(encoding="utf-8"))
    if t.tokens.get("version") != lock.get("version"):
        out.append(f"tokens are v{t.tokens.get('version')}, the lock says v{lock.get('version')}")
    if sha256(src) != lock.get("sha256"):
        out.append(f"{src.name} sha256 differs from the lock (edited by hand, or a new export without --lock)")
    for path, d in t.delta.items():
        now = lookup(t.tokens, path)
        now = None if now is _MISSING else now
        if now != d.get("token"):
            out.append(f"platform-delta {path}: written against {d.get('token')!r}, HX-UI v{t.tokens.get('version')} "
                       f"has {now!r} (keep the delta with the new value, or remove it to follow HX-UI)")
        if not d.get("reason"):
            out.append(f"platform-delta {path}: no reason")
        if path not in t.used:
            out.append(f"platform-delta {path}: no Theme value reads it (stale key)")
    return out
