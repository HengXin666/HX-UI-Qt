#!/usr/bin/env python3
"""Generate src/generated/brands_data.h: bundled brand marks and the name keyword table.

Usage: tools/gen_brands.py [--check]
       tools/gen_brands.py --import <simple-icons package dir>
       tools/gen_brands.py --import-lobe <@lobehub/icons-static-svg package dir>
--import copies icons/<slug>.svg for every slug in BRANDS (skipping slugs the package lacks) and the slug, title
and hex of each into third_party/simple-icons/, then regenerates. Get the package with `npm pack simple-icons`.
--import-lobe does the same for LOBE_BRANDS (AI and other brands Simple Icons dropped) into
third_party/lobe-icons/, taking each mark's colour from the first solid colour of its <slug>-color.svg.
Get the package with `npm pack @lobehub/icons-static-svg`; its LICENSE comes from the lobe-icons repository.
--check exits 1 when the committed header differs from what the committed SVGs produce (ctest runs this).
Simple Icons is CC0 (third_party/simple-icons/LICENSE.md), lobe-icons is MIT (third_party/lobe-icons/LICENSE);
see NOTICE. The marks stay their owners' trademarks.

A Simple Icons mark is one filled path in a 24x24 box (nonzero fill). A lobe-icons mark is even-odd filled and may
have several paths, kept apart (joined by "|") since joined under even-odd their overlaps would cancel: the
opaque ones go in `path`, the half-transparent ones in `soft`. KEYWORDS maps the words people put in proxy group,
rule and site names (English, pinyin-free Chinese, short forms) to a slug; HxBrands matches the longest one.
"""
import json
import re
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "third_party" / "simple-icons"
LOBE = ROOT / "third_party" / "lobe-icons"
OUT = ROOT / "src" / "generated" / "brands_data.h"

BRANDS = """
google youtube youtubemusic github githubcopilot gitlab anthropic claude googlegemini deepseek perplexity
netflix hbo max spotify applemusic apple appstore appletv icloud telegram x facebook instagram whatsapp messenger
meta threads discord tiktok bilibili steam epicgames playstation twitch reddit wikipedia cloudflare paypal docker
npm pypi huggingface notion zoom line kakaotalk naver baidu qq wechat alipay alibabacloud taobao zhihu
neteasecloudmusic speedtest adguard fastly akamai googleplay gmail googledrive googletranslate pixiv crunchyroll
pinterest signal duckduckgo dropbox niconico sinaweibo xiaohongshu tailscale wireguard torproject ubisoft
riotgames ea battledotnet soundcloud tidal deezer bytedance xiaomi huawei firefox googlechrome nodedotjs
""".split()

# from lobe-icons, only brands Simple Icons does not carry (Simple Icons wins a slug both have)
LOBE_BRANDS = """
openai microsoft copilot qwen moonshot doubao zhipu grok mistral ollama minimax hunyuan wenxin cursor
""".split()
# lobe-icons <title>s that name something else (its microsoft.svg is titled "Azure")
LOBE_TITLES = {"microsoft": "Microsoft", "moonshot": "Moonshot AI"}
# colours where the first colour of <slug>-color.svg is one part of a multi-colour mark (Microsoft's red square);
# 5E5E5E is the grey Simple Icons used for Microsoft before dropping it
LOBE_HEX = {"microsoft": "5E5E5E"}

# keyword -> slug; matched after HxBrands::normalise (lower case, symbols to spaces). ASCII keywords match whole
# words, others (Chinese) match anywhere. The longest matching keyword wins ("apple music" over "apple").
KEYWORDS = {
    "google": ["google", "谷歌", "goog"],
    "youtube": ["youtube", "油管", "yt", "ytb", "youtu be"],
    "youtubemusic": ["youtube music", "youtubemusic", "ytmusic", "yt music"],
    "github": ["github", "githubusercontent"],
    "githubcopilot": ["github copilot", "githubcopilot"],
    "gitlab": ["gitlab"],
    "anthropic": ["anthropic"],
    "claude": ["claude"],
    "googlegemini": ["gemini", "bard", "google gemini", "googlegemini"],
    "deepseek": ["deepseek", "深度求索"],
    "perplexity": ["perplexity"],
    "netflix": ["netflix", "奈飞", "网飞", "nf"],
    "hbo": ["hbo", "hbo go", "hbogo"],
    "max": ["hbo max", "hbomax"],
    "spotify": ["spotify", "声田"],
    "applemusic": ["apple music", "applemusic", "苹果音乐"],
    "apple": ["apple", "苹果", "apple push", "apns", "推送", "apple id", "testflight"],
    "appstore": ["app store", "appstore"],
    "appletv": ["apple tv", "appletv"],
    "icloud": ["icloud"],
    "telegram": ["telegram", "电报", "tg", "纸飞机"],
    "x": ["x", "twitter", "推特"],
    "facebook": ["facebook", "fb", "脸书"],
    "instagram": ["instagram", "ig", "ins"],
    "whatsapp": ["whatsapp"],
    "messenger": ["messenger"],
    "meta": ["meta"],
    "threads": ["threads"],
    "discord": ["discord"],
    "tiktok": ["tiktok", "tik tok", "抖音", "douyin"],
    "bilibili": ["bilibili", "哔哩哔哩", "b站", "bili"],
    "firefox": ["firefox", "火狐"],
    "googlechrome": ["google chrome", "chrome", "chromium"],
    "nodedotjs": ["node js", "nodejs"],
    "steam": ["steam", "游戏", "steamcommunity", "steampowered"],
    "epicgames": ["epic", "epic games", "epicgames"],
    "playstation": ["playstation", "psn", "索尼"],
    "twitch": ["twitch"],
    "reddit": ["reddit"],
    "wikipedia": ["wikipedia", "wiki", "维基", "维基百科"],
    "cloudflare": ["cloudflare", "cf", "warp"],
    "paypal": ["paypal", "贝宝"],
    "docker": ["docker", "docker hub", "dockerhub"],
    "npm": ["npm", "npmjs"],
    "pypi": ["pypi", "pip"],
    "huggingface": ["huggingface", "hugging face", "hf"],
    "notion": ["notion"],
    "zoom": ["zoom"],
    "line": ["line"],
    "kakaotalk": ["kakao", "kakaotalk", "kakao talk"],
    "naver": ["naver"],
    "baidu": ["baidu", "百度"],
    "qq": ["qq", "腾讯", "tencent"],
    "wechat": ["wechat", "weixin", "微信"],
    "alipay": ["alipay", "支付宝"],
    "alibabacloud": ["aliyun", "阿里云", "alibaba cloud", "alibabacloud", "阿里", "alibaba", "阿里巴巴"],
    "taobao": ["taobao", "淘宝", "天猫", "tmall"],
    "zhihu": ["zhihu", "知乎"],
    "neteasecloudmusic": ["netease", "网易云", "网易云音乐", "neteasemusic", "netease music", "ncm", "网易"],
    "speedtest": ["speedtest", "speed test", "ookla", "测速"],
    "adguard": ["adguard", "广告", "广告拦截", "adblock", "去广告"],
    "fastly": ["fastly"],
    "akamai": ["akamai"],
    "googleplay": ["google play", "googleplay", "play store", "playstore"],
    "gmail": ["gmail"],
    "googledrive": ["google drive", "googledrive"],
    "googletranslate": ["google translate", "谷歌翻译"],
    "pixiv": ["pixiv", "p站"],
    "crunchyroll": ["crunchyroll"],
    "pinterest": ["pinterest"],
    "signal": ["signal"],
    "duckduckgo": ["duckduckgo", "ddg"],
    "dropbox": ["dropbox"],
    "niconico": ["niconico", "nico", "ニコニコ", "n站"],
    "sinaweibo": ["weibo", "微博", "新浪"],
    "xiaohongshu": ["xiaohongshu", "小红书", "rednote"],
    "tailscale": ["tailscale"],
    "wireguard": ["wireguard", "wg"],
    "torproject": ["tor"],
    "ubisoft": ["ubisoft", "育碧"],
    "riotgames": ["riot", "riot games", "拳头"],
    "ea": ["ea", "origin", "ea app"],
    "battledotnet": ["battle net", "battlenet", "blizzard", "暴雪", "战网"],
    "soundcloud": ["soundcloud"],
    "tidal": ["tidal"],
    "deezer": ["deezer"],
    "bytedance": ["bytedance", "字节", "字节跳动"],
    "xiaomi": ["xiaomi", "小米"],
    "huawei": ["huawei", "华为"],
    "openai": ["openai", "open ai", "chatgpt", "chat gpt", "gpt", "sora", "dall e", "dalle"],
    "microsoft": ["microsoft", "微软", "msft", "windows", "office", "office365", "outlook", "onedrive", "bing",
                  "必应"],
    "copilot": ["copilot", "microsoft copilot", "ms copilot"],
    "qwen": ["qwen", "通义", "通义千问", "千问", "tongyi"],
    "moonshot": ["moonshot", "kimi", "月之暗面"],
    "doubao": ["doubao", "豆包"],
    "zhipu": ["zhipu", "智谱", "智谱清言", "chatglm", "glm"],
    "grok": ["grok", "xai", "x ai"],
    "mistral": ["mistral", "mistral ai"],
    "ollama": ["ollama"],
    "minimax": ["minimax", "海螺"],
    "hunyuan": ["hunyuan", "混元", "腾讯混元"],
    "wenxin": ["wenxin", "文心", "文心一言", "ernie"],
    "cursor": ["cursor"],
}

PATH_RE = re.compile(r'<path d="([^"]+)"')
PATH_TAG_RE = re.compile(r"<path\b([^>]*)>")
ATTR_RE = re.compile(r'([\w-]+)="([^"]*)"')
COLOR_RE = re.compile(r'(?:fill|stop-color)="(#[0-9A-Fa-f]{6}|#[0-9A-Fa-f]{3})"')
NUM_RE = re.compile(r"[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?")
ARGS = {"m": 2, "l": 2, "h": 1, "v": 1, "c": 6, "s": 4, "q": 4, "t": 2, "a": 7, "z": 0}


def spaced(d: str) -> str:
    """Rewrite a minified path with explicit separators. Simple Icons packs arc flags ("a1 1 0 00.5.5"), which
    Qt's PathSvg parser reads as one number, so every argument is split out and written on its own."""
    out, i, cmd, argi = [], 0, "", 0
    while i < len(d):
        ch = d[i]
        if ch in " ,\t\n":
            i += 1
        elif ch.lower() in ARGS:
            cmd, argi = ch, 0
            out.append(ch)
            i += 1
        else:
            k = argi % 7 if cmd.lower() == "a" else -1
            if k in (3, 4):  # large-arc and sweep flags are one digit each
                out.append(ch)
                i += 1
            else:
                m = NUM_RE.match(d, i)
                if not m:
                    raise SystemExit(f"bad path near {d[i:i + 20]!r}")
                out.append(m.group())
                i = m.end()
            argi += 1
    return " ".join(out)


def cstr(s: str, width: int = 100) -> str:
    """C++ string literal(s) split into chunks (MSVC caps one literal piece)."""
    esc = s.replace("\\", "\\\\").replace('"', '\\"')
    parts = [esc[i:i + width] for i in range(0, len(esc), width)] or [""]
    return "\n        ".join(f'"{p}"' for p in parts)


def do_import(pkg: Path) -> None:
    data = {d["slug"]: d for d in json.loads((pkg / "data" / "simple-icons.json").read_text())}
    version = json.loads((pkg / "package.json").read_text())["version"]
    (SRC / "icons").mkdir(parents=True, exist_ok=True)
    kept = []
    for slug in BRANDS:
        svg = pkg / "icons" / f"{slug}.svg"
        if not svg.exists() or slug not in data:
            print(f"skip {slug}: not in simple-icons {version}", file=sys.stderr)
            continue
        shutil.copy(svg, SRC / "icons" / svg.name)
        kept.append({"slug": slug, "title": data[slug]["title"], "hex": data[slug]["hex"]})
    shutil.copy(pkg / "LICENSE.md", SRC / "LICENSE.md")
    meta = {"package": "simple-icons", "version": version, "license": "CC0-1.0", "brands": kept}
    (SRC / "brands.json").write_text(json.dumps(meta, ensure_ascii=False, indent=1) + "\n")


def do_import_lobe(pkg: Path) -> None:
    version = json.loads((pkg / "package.json").read_text())["version"]
    (LOBE / "icons").mkdir(parents=True, exist_ok=True)
    si = {b["slug"] for b in json.loads((SRC / "brands.json").read_text())["brands"]}
    kept = []
    for slug in LOBE_BRANDS:
        svg = pkg / "icons" / f"{slug}.svg"
        if slug in si or not svg.exists():
            print(f"skip {slug}: in simple-icons or not in lobe-icons {version}", file=sys.stderr)
            continue
        shutil.copy(svg, LOBE / "icons" / svg.name)
        title = LOBE_TITLES.get(slug) or re.search(r"<title>([^<]*)</title>", svg.read_text()).group(1)
        colored = pkg / "icons" / f"{slug}-color.svg"
        m = COLOR_RE.search(colored.read_text()) if colored.exists() else None
        hexv = LOBE_HEX.get(slug) or (m.group(1).lstrip("#") if m else "000000")
        if len(hexv) == 3:
            hexv = "".join(c * 2 for c in hexv)
        kept.append({"slug": slug, "title": title, "hex": hexv.upper()})
    meta = {"package": "@lobehub/icons-static-svg", "version": version, "license": "MIT", "brands": kept}
    (LOBE / "brands.json").write_text(json.dumps(meta, ensure_ascii=False, indent=1) + "\n")


def lobe_paths(slug: str) -> tuple:
    """(opaque paths, soft paths, soft opacity) of a lobe-icons mark; each list joined by "|"."""
    solid, soft, alpha = [], [], set()
    for attrs in PATH_TAG_RE.findall((LOBE / "icons" / f"{slug}.svg").read_text()):
        a = dict(ATTR_RE.findall(attrs))
        extra = set(a) - {"d", "fill-opacity", "clip-rule"}
        if extra:
            raise SystemExit(f"{slug}: unsupported path attributes {sorted(extra)}")
        if "fill-opacity" in a:
            soft.append(spaced(a["d"]))
            alpha.add(float(a["fill-opacity"]))
        else:
            solid.append(spaced(a["d"]))
    if not solid or len(alpha) > 1:
        raise SystemExit(f"{slug}: needs one opaque layer and at most one opacity, got {sorted(alpha)}")
    return "|".join(solid), "|".join(soft), (alpha.pop() if alpha else 0.0)


def render() -> str:
    meta = json.loads((SRC / "brands.json").read_text())
    lobe = json.loads((LOBE / "brands.json").read_text()) if (LOBE / "brands.json").exists() else {"brands": []}
    slugs = {b["slug"] for b in meta["brands"]} | {b["slug"] for b in lobe["brands"]}
    L = [
        f"// GENERATED by tools/gen_brands.py from simple-icons {meta['version']} (CC0) and "
        f"lobe-icons {lobe.get('version', '-')} (MIT), see NOTICE. Do not edit.",
        "// Brand marks (24x24 filled SVG paths, several split by |; `soft` is drawn at `softOpacity`), titles, brand",
        "// colours and the name keyword table.",
        "#pragma once",
        "",
        "namespace hxui::brands {",
        "",
        "struct Brand {",
        "    const char *slug;",
        "    const char *title;",
        "    const char *hex;",
        "    const char *path;",
        "    const char *soft;",
        "    float softOpacity;",
        "    bool evenOdd;",
        "};",
        "",
        "struct Keyword {",
        "    const char *keyword;",
        "    const char *slug;",
        "};",
        "",
        "inline constexpr Brand kBrands[] = {",
    ]
    for b in meta["brands"]:
        svg = (SRC / "icons" / f"{b['slug']}.svg").read_text()
        paths = PATH_RE.findall(svg)
        if len(paths) != 1:
            raise SystemExit(f"{b['slug']}: expected one <path>, got {len(paths)}")
        L.append(f'    {{"{b["slug"]}", {cstr(b["title"])}, "#{b["hex"].lower()}",')
        L.append(f'        {cstr(spaced(paths[0]))}, "", 0.0f, false}},')
    for b in lobe["brands"]:
        solid, soft, alpha = lobe_paths(b["slug"])
        L.append(f'    {{"{b["slug"]}", {cstr(b["title"])}, "#{b["hex"].lower()}",')
        L.append(f"        {cstr(solid)},")
        L.append(f"        {cstr(soft)}, {alpha:.2f}f, true}},")
    L += ["};", "", "inline constexpr Keyword kKeywords[] = {"]
    for slug, words in KEYWORDS.items():
        if slug not in slugs:
            continue
        for w in words:
            L.append(f"    {{{cstr(w)}, \"{slug}\"}},")
    L += ["};", "", "} // namespace hxui::brands", ""]
    return "\n".join(L)


def main() -> None:
    args = sys.argv[1:]
    if args[:1] == ["--import"]:
        do_import(Path(args[1]))
        args = []
    elif args[:1] == ["--import-lobe"]:
        do_import_lobe(Path(args[1]))
        args = []
    text = render()
    if args[:1] == ["--check"]:
        if not OUT.exists() or OUT.read_text() != text:
            print(f"{OUT} is out of date: run tools/gen_brands.py", file=sys.stderr)
            sys.exit(1)
        return
    OUT.write_text(text)
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
