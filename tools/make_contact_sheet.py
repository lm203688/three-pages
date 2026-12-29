#!/usr/bin/env python3
"""Build docs/contact_sheet.png from the 14 captures at 360x640."""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT_DIR = os.path.join(ROOT, "assets", "fonts")
F_BOLD = os.path.join(FONT_DIR, "Lato-Bold.ttf")
F_REG = os.path.join(FONT_DIR, "Lato-Regular.ttf")

BG = (26, 18, 13)
TEXT = (245, 232, 207)
BRASS = (243, 205, 122)
MUTED = (192, 169, 139)

SHOTS = [
    ("01_title.png", "01 / TITLE"),
    ("02_intercept_01_fresh.png", "02 / INTERCEPT 01 FRESH"),
    ("03_intercept_01_page1.png", "03 / ROTOR I OPENS PAGE I"),
    ("04_intercept_01_solved.png", "04 / CLEAN READ"),
    ("05_intercept_02_bombe.png", "05 / BOMBE REVEALS ONE ROTOR"),
    ("06_intercept_12_ch2.png", "06 / CHAPTER II: PAGE II READABLE"),
    ("07_intercept_35_ch4.png", "07 / CHAPTER IV: PAGE I"),
    ("08_intercept_60_final.png", "08 / FINAL INTERCEPT 60"),
    ("09_ledger_ch2.png", "09 / THE LEDGER"),
    ("10_manual.png", "10 / HOW TO READ"),
    ("11_rotor_museum.png", "11 / ROTOR MUSEUM"),
    ("12_rotor_detail.png", "12 / ROTOR DETAIL"),
    ("13_daily_telegram.png", "13 / DAILY TELEGRAM"),
    ("14_settings.png", "14 / SETTINGS"),
]

COLS = 4
CELL_W, CELL_H = 360, 640
PAD = 26
CAP_H = 54


def main():
    rows = (len(SHOTS) + COLS - 1) // COLS
    head_h = 118
    W = PAD + COLS * (CELL_W + PAD)
    H = head_h + rows * (CELL_H + CAP_H + PAD) + PAD
    sheet = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(sheet)
    fb = ImageFont.truetype(F_BOLD, 34)
    fr = ImageFont.truetype(F_REG, 20)
    title = "THREE PAGES  /  M2 CAPTURE SHEET"
    tw = d.textlength(title, font=fb)
    d.text(((W - tw) / 2, 32), title, font=fb, fill=TEXT)
    sub = "14 captures at 360x640  /  Godot 4.8  /  60 intercepts + 366 daily telegrams  /  English only"
    sw = d.textlength(sub, font=fr)
    d.text(((W - sw) / 2, 78), sub, font=fr, fill=BRASS)
    for i, (name, cap) in enumerate(SHOTS):
        r, c = divmod(i, COLS)
        x = PAD + c * (CELL_W + PAD)
        y = head_h + r * (CELL_H + CAP_H + PAD)
        im = Image.open(os.path.join(ROOT, "shots", name)).convert("RGB")
        sheet.paste(im, (x, y))
        d.rectangle([x - 1, y - 1, x + CELL_W, y + CELL_H], outline=(138, 100, 38))
        cw = d.textlength(cap, font=fr)
        d.text((x + (CELL_W - cw) / 2, y + CELL_H + 14), cap, font=fr, fill=MUTED)
    out = os.path.join(ROOT, "docs", "contact_sheet.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    sheet.save(out)
    print("wrote", out, sheet.size)


if __name__ == "__main__":
    main()