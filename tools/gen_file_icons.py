#!/usr/bin/env python3
"""Bundle the default FileIcon theme: Material Icon Theme (MIT, https://github.com/material-extensions/vscode-material-icon-theme).

Usage: tools/gen_file_icons.py [<unpacked material-icon-theme package dir>]
Without a directory it runs `npm pack material-icon-theme@VERSION` into a temporary directory and unpacks it.

Writes third_party/material-icon-theme/ (committed, third-party data, compiled into the HxUi resources at
qrc:/hxui/file-icons/material/):
  material-icons.json  the package's VS Code file icon theme JSON (dist/material-icons.json): the tables FileIcons
                       reads (file, folder, folderExpanded, fileExtensions, fileNames, folderNames,
                       folderNamesExpanded, languageIds, light) and iconDefinitions of the icons they reference.
                       highContrast is left out (FileIcon has dark and light only), as in HX-UI.
  icons/<id>.svg       the referenced SVGs, unmodified apart from the XML declaration, comments and whitespace
                       between tags (HX-UI scripts/gen-file-icon-theme.ts does the same); a file with script is refused
  LICENSE              the package's licence
Same source and selection as HX-UI 2.28 (commit 2e2006b, scripts/gen-file-icon-theme.ts).
"""
import json
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
from pathlib import Path

VERSION = "5.41.0"
ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "third_party" / "material-icon-theme"
TABLES = ["file", "folder", "folderExpanded", "fileExtensions", "fileNames", "folderNames", "folderNamesExpanded",
          "languageIds"]


def main() -> int:
    tmp = None
    if len(sys.argv) > 1:
        pkg = Path(sys.argv[1]).resolve()
    else:
        tmp = Path(tempfile.mkdtemp(prefix="mit-"))
        subprocess.run(["npm", "pack", f"material-icon-theme@{VERSION}", "--pack-destination", str(tmp), "--silent"],
                       check=True, stdout=subprocess.DEVNULL)
        tgz = next(tmp.glob("*.tgz"))
        with tarfile.open(tgz) as t:
            t.extractall(tmp, filter="data")
        pkg = tmp / "package"
    meta = json.loads((pkg / "package.json").read_text(encoding="utf-8"))
    if meta.get("name") != "material-icon-theme":
        print(f"{pkg} is not material-icon-theme", file=sys.stderr)
        return 2
    if meta.get("version") != VERSION:
        print(f"note: package {meta.get('version')}, the script pins {VERSION}", file=sys.stderr)
    src = json.loads((pkg / "dist" / "material-icons.json").read_text(encoding="utf-8"))
    theme = {k: src[k] for k in TABLES if k in src}
    theme["light"] = {k: v for k, v in src.get("light", {}).items() if k in TABLES}

    used = set()
    for layer in (theme, theme["light"]):
        for k in TABLES:
            v = layer.get(k)
            if isinstance(v, str):
                used.add(v)
            elif isinstance(v, dict):
                used.update(v.values())

    if OUT.exists():
        shutil.rmtree(OUT)
    (OUT / "icons").mkdir(parents=True)
    defs = {}
    for ident in sorted(used):
        d = src["iconDefinitions"].get(ident)
        if not d or "iconPath" not in d:
            raise SystemExit(f"icon {ident} has no iconDefinitions.iconPath")
        svg = (pkg / "dist" / d["iconPath"]).read_text(encoding="utf-8")
        svg = re.sub(r"<\?xml[^>]*\?>", "", svg)
        svg = re.sub(r"<!--.*?-->", "", svg, flags=re.S)
        svg = re.sub(r">\s+<", "><", svg).strip()
        if re.search(r"<script|\bon[a-z]+=", svg, re.I):
            raise SystemExit(f"icon {ident} carries script")
        (OUT / "icons" / f"{ident}.svg").write_text(svg + "\n", encoding="utf-8")
        defs[ident] = {"iconPath": f"./icons/{ident}.svg"}
    theme["iconDefinitions"] = defs
    theme["_source"] = f"material-icon-theme {VERSION} (MIT), dist/material-icons.json; tools/gen_file_icons.py"
    (OUT / "material-icons.json").write_text(json.dumps(theme, ensure_ascii=False, separators=(",", ":")) + "\n",
                                             encoding="utf-8")
    shutil.copy(pkg / "LICENSE", OUT / "LICENSE")
    print(f"wrote {OUT}: {len(defs)} icons")
    if tmp:
        shutil.rmtree(tmp)
    return 0


if __name__ == "__main__":
    sys.exit(main())
