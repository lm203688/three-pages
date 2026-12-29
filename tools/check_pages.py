#!/usr/bin/env python3
"""Validate the static GitHub Pages bundle, store assets, docs and shipping guards for Three Pages."""
import os
import sys
from html.parser import HTMLParser
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PAGES = ["index.html", "privacy.html", "support.html"]


class Collector(HTMLParser):
    def __init__(self):
        super().__init__()
        self.refs = []
        self.ids = set()
        self.imgs = []

    def handle_starttag(self, tag, attrs):
        d = dict(attrs)
        if "id" in d:
            self.ids.add(d["id"])
        for key in ("href", "src"):
            if key in d:
                self.refs.append((tag, key, d[key]))
        if tag == "img" and "src" in d:
            self.imgs.append(d["src"])


def main():
    errors = []
    all_ids = {}
    parsed = {}
    for page in PAGES:
        path = os.path.join(ROOT, page)
        if not os.path.isfile(path):
            errors.append(f"missing page: {page}")
            continue
        html = open(path, encoding="utf-8").read()
        c = Collector()
        c.feed(html)
        parsed[page] = c
        all_ids[page] = c.ids
        if "<script" in html:
            errors.append(f"{page}: unexpected script tag")
        if "http://" in html or "https://" in html:
            errors.append(f"{page}: unexpected external URL")
        for tag, key, val in c.refs:
            if val.startswith("mailto:") or val.startswith("#"):
                continue
            target = val.split("#", 1)[0]
            if not os.path.isfile(os.path.join(ROOT, target)):
                errors.append(f"{page}: broken {key}={val}")
        for img in c.imgs:
            p = os.path.join(ROOT, img)
            if os.path.isfile(p) and os.path.getsize(p) < 2000:
                errors.append(f"{page}: suspiciously small image {img}")
    for page, c in parsed.items():
        for tag, key, val in c.refs:
            if key != "href":
                continue
            if val.startswith("#") and len(val) > 1:
                if val[1:] not in all_ids[page]:
                    errors.append(f"{page}: missing anchor {val}")
            elif "#" in val and not val.startswith(("mailto:", "http")):
                target, frag = val.split("#", 1)
                if target in all_ids and frag not in all_ids[target]:
                    errors.append(f"{page}: missing anchor {val}")
        if page == "index.html":
            low = open(os.path.join(ROOT, page), encoding="utf-8").read().lower()
            for needed in ["three pages", "60 intercepts", "six chapters", "12 brass rotors",
                           "daily telegram", "clean read", "offline", "no in-app purchases"]:
                if needed not in low:
                    errors.append(f"index.html: missing copy '{needed}'")
            if len(c.imgs) < 12:
                errors.append("index.html: expected 2 hero + 10 gallery screenshots")
    for name in PAGES:
        p = os.path.join(ROOT, name)
        if os.path.isfile(p):
            txt = open(p, encoding="utf-8").read().lower()
            if "lm203688@gmail.com" not in txt:
                errors.append(f"{name}: missing support contact")
    privacy = open(os.path.join(ROOT, "privacy.html"), encoding="utf-8").read().lower() if os.path.isfile(os.path.join(ROOT, "privacy.html")) else ""
    for needed in ["data not collected", "in-app purchases", "no account", "fictional"]:
        if needed not in privacy:
            errors.append(f"privacy.html: missing '{needed}'")

    # English-only / ASCII source guard for player-facing text, scripts, data and tools.
    guards = ["index.html", "privacy.html", "support.html", "project.godot",
              "scripts/main.gd", "scripts/engine.gd", "scripts/capture_shots.gd",
              "tests/test_rules.gd", "tests/smoke_ui.gd", "data/levels.json", "README.md", "RELEASE_STATUS.md"]
    guards += ["tools/" + f for f in os.listdir(os.path.join(ROOT, "tools")) if f.endswith(".py")]
    guards += ["docs/" + f for f in os.listdir(os.path.join(ROOT, "docs")) if f.endswith(".md")]
    for rel in guards:
        p = os.path.join(ROOT, rel)
        if not os.path.isfile(p):
            errors.append(f"missing guard file {rel}")
            continue
        raw = open(p, "rb").read()
        bad = [b for b in raw if b > 127]
        if bad:
            errors.append(f"{rel}: contains {len(bad)} non-ASCII bytes")

    icon = os.path.join(ROOT, "assets", "icon.png")
    if not os.path.isfile(icon):
        errors.append("missing assets/icon.png")
    else:
        im = Image.open(icon)
        if im.size != (1024, 1024) or im.mode != "RGB":
            errors.append(f"icon must be 1024x1024 RGB, got {im.size} {im.mode}")
    if not os.path.isfile(os.path.join(ROOT, "web", "icon.png")):
        errors.append("missing web/icon.png")

    for i in range(1, 9):
        p = os.path.join(ROOT, "store", f"iphone-{i:02d}.png")
        if not os.path.isfile(p):
            errors.append(f"missing store frame {p}")
        else:
            im = Image.open(p)
            if im.size != (1320, 2868):
                errors.append(f"{p}: wrong size {im.size}, expected (1320, 2868)")
    for i in range(1, 7):
        p = os.path.join(ROOT, "store", f"ipad-{i:02d}.png")
        if not os.path.isfile(p):
            errors.append(f"missing store frame {p}")
        else:
            im = Image.open(p)
            if im.size != (2064, 2752):
                errors.append(f"{p}: wrong size {im.size}, expected (2064, 2752)")
    for i in range(1, 13):
        p = os.path.join(ROOT, "web", "shots", f"shot-{i:02d}.jpg")
        if not os.path.isfile(p):
            errors.append(f"missing web shot {p}")
    for sub, expected in (("shots", (360, 640)), ("shots_tall", (360, 780)), ("shots_wide", (480, 640))):
        d = os.path.join(ROOT, sub)
        files = sorted(f for f in os.listdir(d) if f.endswith(".png")) if os.path.isdir(d) else []
        if len(files) != 14:
            errors.append(f"{sub}/: expected 14 PNG captures, found {len(files)}")
        for f in files[:1]:
            sz = Image.open(os.path.join(d, f)).size
            if sz != expected:
                errors.append(f"{sub}/{f}: wrong size {sz}, expected {expected}")

    preset = os.path.join(ROOT, "export_presets.cfg")
    if not os.path.isfile(preset):
        errors.append("missing export_presets.cfg")
    else:
        pr = open(preset, encoding="utf-8").read()
        for needed in ['platform="iOS"', "com.lixing.compileerrorsthreepages", "application/export_project_only=true", 'application/min_ios_version="16.0"']:
            if needed not in pr:
                errors.append(f"export_presets.cfg missing {needed}")

    for rel in ["docs/GDD.md", "docs/APP_STORE_METADATA_DRAFT.md", "README.md", "RELEASE_STATUS.md", ".gitignore",
                ".github/workflows/ci.yml", "tools/make_store_shots.py", "tools/make_web_shots.py", "tools/check_pages.py"]:
        if not os.path.isfile(os.path.join(ROOT, rel)):
            errors.append(f"missing required file {rel}")

    if errors:
        print("PAGES FAIL")
        for e in errors:
            print(" -", e)
        sys.exit(1)
    print("PAGES PASS: 3 pages, 12 gallery shots, ASCII guard, icon, 14 store frames, 42 captures (std/tall/wide), export preset, docs")


if __name__ == "__main__":
    main()