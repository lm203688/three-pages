#!/usr/bin/env python3
"""Export 12 gallery captures (360x640 JPEG) into web/shots for GitHub Pages."""
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "web", "shots")

SELECTION = [
    "01_title.png",
    "02_intercept_01_fresh.png",
    "03_intercept_01_page1.png",
    "04_intercept_01_solved.png",
    "05_intercept_02_bombe.png",
    "06_intercept_12_ch2.png",
    "07_intercept_35_ch4.png",
    "09_ledger_ch2.png",
    "10_manual.png",
    "11_rotor_museum.png",
    "12_rotor_detail.png",
    "13_daily_telegram.png",
]


def main():
    os.makedirs(OUT, exist_ok=True)
    for i, name in enumerate(SELECTION, 1):
        src = os.path.join(ROOT, "shots", name)
        dst = os.path.join(OUT, "shot-%02d.jpg" % i)
        im = Image.open(src).convert("RGB")
        if im.size != (360, 640):
            im = im.resize((360, 640), Image.LANCZOS)
        im.save(dst, "JPEG", quality=88, optimize=True, progressive=True)
        print("wrote", dst, im.size, os.path.getsize(dst))


if __name__ == "__main__":
    main()