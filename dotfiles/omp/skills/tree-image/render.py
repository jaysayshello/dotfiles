#!/usr/bin/env python3
"""Render an ASCII directory tree as a dark terminal-window PNG.

Usage: render.py TREE.txt OUT.png [--title TITLE] [--column N]

TREE.txt: one tree line per row, as you would type it:
    repo/
    |-- apps/                  # Deployables
    |   `-- codec/             # PHP codec, from reference/ [moved]
Each row is: tree prefix (|, `, -, spaces), the name, then optionally `# comment` and a trailing tag
[new], [moved], [changed] or [removed]. Comments are re-aligned to one column (--column, default: longest
prefix+name + 4). Needs Node with @playwright/test and its Chromium (PLAYWRIGHT_DIR: a directory whose
node_modules has it; default ~/Projects/ubika-billing-ts/e2e).
"""
import argparse
import html
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

TAGS = {"new": ("NEW", "#7fd68a"), "moved": ("moved", "#d9b36a"), "changed": ("changed", "#7fb3e8"), "removed": ("removed", "#e87f7f")}
FONT = os.environ.get("TREE_IMAGE_FONT", str(Path.home() / ".local/ubk/fonts/truetype/dejavu/DejaVuSansMono.ttf"))
PLAYWRIGHT_DIR = os.environ.get("PLAYWRIGHT_DIR", str(Path.home() / "Projects/ubika-billing-ts/e2e"))


def parse(text: str):
    rows = []
    for raw in text.splitlines():
        if not raw.strip():
            continue
        line = raw.rstrip()
        tag = None
        m = re.search(r"\s*\[(new|moved|changed|removed)\]$", line, re.I)
        if m:
            tag, line = m.group(1).lower(), line[: m.start()]
        comment = ""
        m = re.search(r"\s+#\s?(.*)$", line)
        if m:
            comment, line = m.group(1).strip(), line[: m.start()]
        m = re.match(r"^([\s|`\-]*)(.*)$", line)
        prefix, name = m.group(1), m.group(2).strip()
        if prefix and not prefix.endswith(" "):
            prefix += " "
        rows.append((prefix, name, comment, tag))
    return rows


def build_html(rows, title: str, column: int | None) -> str:
    col = column or max(len(p) + len(n) for p, n, _, _ in rows) + 4
    out = []
    for prefix, name, comment, tag in rows:
        pad = " " * max(2, col - len(prefix) - len(name))
        tail = ""
        if comment:
            tail = f'{pad}<span class="c"># {html.escape(comment)}</span>'
        if tag:
            label, color = TAGS[tag]
            tail += (pad[:-1] if not comment else "") + f' <span style="color:{color}">{label}</span>'
        out.append(f'<span class="t">{html.escape(prefix)}</span>{html.escape(name)}{tail}')
    font_src = Path(FONT).as_uri() if Path(FONT).exists() else ""
    face = f"@font-face {{ font-family: TreeMono; src: url('{font_src}'); }}" if font_src else ""
    return f"""<!doctype html><html><head><meta charset="utf-8"><style>
{face}
html,body {{ margin:0; background:#2b2b2b; }}
.win {{ margin:40px; background:#0b0b0b; border:1px solid #3a3a3a; border-radius:22px; padding:22px 28px 30px; display:inline-block; }}
.bar {{ position:relative; height:28px; margin-bottom:22px; }}
.dot {{ width:18px; height:18px; border-radius:50%; background:#4a4a4a; display:inline-block; margin-right:10px; }}
.title {{ position:absolute; left:0; right:0; top:2px; text-align:center; color:#8d8d8d; font:17px TreeMono, 'DejaVu Sans Mono', monospace; }}
pre {{ margin:0; font:19px/1.72 TreeMono, 'DejaVu Sans Mono', monospace; color:#e8e8e8; }}
.t {{ color:#9a9a9a; }} .c {{ color:#e8e8e8; }}
</style></head><body><div class="win"><div class="bar"><span class="dot"></span><span class="dot"></span><span class="dot"></span>
<div class="title">{html.escape(title)}</div></div><pre>{chr(10).join(out)}</pre></div></body></html>"""


SHOT = """
import { chromium } from '@playwright/test';
const [, , input, output] = process.argv;
const browser = await chromium.launch();
const page = await browser.newPage({ deviceScaleFactor: 2, viewport: { width: 1600, height: 900 } });
await page.goto('file://' + input);
await page.evaluate(() => document.fonts.ready);
await page.locator('.win').screenshot({ path: output });
await browser.close();
"""


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("tree")
    ap.add_argument("out")
    ap.add_argument("--title", default="repository")
    ap.add_argument("--column", type=int)
    a = ap.parse_args()
    rows = parse(Path(a.tree).read_text())
    if not rows:
        sys.exit("empty tree")
    out = Path(a.out).resolve()
    with tempfile.TemporaryDirectory() as tmp:
        page = Path(tmp) / "tree.html"
        page.write_text(build_html(rows, a.title, a.column))
        # The script must sit where Node resolves @playwright/test from.
        script = Path(PLAYWRIGHT_DIR) / f".tree-image-{os.getpid()}.mjs"
        script.write_text(SHOT)
        try:
            env = dict(os.environ)
            fc = Path.home() / ".local/ubk/fonts/fonts.conf"
            if fc.exists():
                env.setdefault("FONTCONFIG_FILE", str(fc))
            libs = Path.home() / ".local/ubk/chromelibs"
            if libs.exists():
                env["LD_LIBRARY_PATH"] = f"{libs}:{env.get('LD_LIBRARY_PATH', '')}".rstrip(":")
            subprocess.run(["node", str(script), str(page), str(out)], check=True, env=env, cwd=PLAYWRIGHT_DIR)
        finally:
            script.unlink(missing_ok=True)
    print(out)


if __name__ == "__main__":
    main()
