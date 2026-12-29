"""Draw the 1024x1024 opaque app icon for Compile Errors: Three Pages."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from pathlib import Path
import math

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "icon.png"
FONTS = ROOT / "assets" / "fonts"

W = H = 1024
img = Image.new("RGB", (W, H), "#1a120d")
d = ImageDraw.Draw(img)

# Warm espresso gradient
for y in range(H):
    t = y / (H - 1)
    r = int(26 + (46 - 26) * t)
    g = int(18 + (32 - 18) * t)
    b = int(13 + (22 - 13) * t)
    d.line([(0, y), (W, y)], fill=(r, g, b))

# Soft lamp glow
glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
gd = ImageDraw.Draw(glow)
for rad, alpha in [(480, 10), (380, 14), (290, 20), (210, 26)]:
    gd.ellipse([W // 2 - rad, H // 2 - rad - 40, W // 2 + rad, H // 2 + rad - 40], fill=(243, 205, 122, alpha))
img = Image.alpha_composite(img.convert("RGBA"), glow)
img = img.convert("RGB")
d = ImageDraw.Draw(img)

# Table grain arcs
for i in range(10):
    yy = 90 + i * 96
    d.arc([-220, yy - 90, W + 220, yy + 90], 5, 175, fill=(62, 42, 28, 50), width=2)

# Three fanned pages behind
def page(cx, cy, ang, w, h):
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ld.rectangle([cx - w // 2, cy - h // 2, cx + w // 2, cy + h // 2], fill=(242, 228, 200, 255), outline=(226, 205, 164, 255), width=6)
    for ln in range(6):
        y = cy - h // 2 + 56 + ln * 38
        ld.line([(cx - w // 2 + 36, y), (cx + w // 2 - 36, y)], fill=(106, 79, 56, 120), width=7)
    layer = layer.rotate(ang, resample=Image.BICUBIC, center=(cx, cy))
    return layer

for k, ang in enumerate([-17, 0, 17]):
    cx = W // 2 + (k - 1) * 88
    cy = 366 + abs(k - 1) * 12
    pg = page(cx, cy, ang, 390, 520)
    shadow = pg.filter(ImageFilter.GaussianBlur(10))
    img.paste((0, 0, 0), (0, 0), Image.new("L", (W, H), 0))
    img = Image.alpha_composite(img.convert("RGBA"), shadow)
    img = Image.alpha_composite(img, pg)

img = img.convert("RGB")
d = ImageDraw.Draw(img)

# Brass rotor wheel in front
cx, cy, R = W // 2, 560, 300
# shadow
sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
sd = ImageDraw.Draw(sh)
sd.ellipse([cx - R, cy - R + 28, cx + R, cy + R + 28], fill=(0, 0, 0, 130))
sh = sh.filter(ImageFilter.GaussianBlur(24))
img = Image.alpha_composite(img.convert("RGBA"), sh).convert("RGB")
d = ImageDraw.Draw(img)

def ring(r, fill):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fill)

ring(R + 8, "#8a6426")
ring(R, "#d9a441")
ring(R - 22, "#f3cd7a")
ring(R - 34, "#c4913a")
ring(R - 86, "#2e1e14")
ring(R - 104, "#d9a441")
ring(R - 122, "#241811")

# 26 teeth marks around rim
for t in range(26):
    a = -math.pi / 2 + 2 * math.pi * t / 26
    x1 = cx + math.cos(a) * (R - 28)
    y1 = cy + math.sin(a) * (R - 28)
    x2 = cx + math.cos(a) * (R - 8)
    y2 = cy + math.sin(a) * (R - 8)
    col = "#fff0c4" if t % 2 == 0 else "#7d5a22"
    d.line([(x1, y1), (x2, y2)], fill=col, width=9)

# pointer notch
d.polygon([(cx - 30, cy - R - 6), (cx + 30, cy - R - 6), (cx, cy - R + 52)], fill="#f3cd7a")
d.polygon([(cx - 15, cy - R - 2), (cx + 15, cy - R - 2), (cx, cy - R + 34)], fill="#1a120d")

# big letter A
fontA = ImageFont.truetype(str(FONTS / "Lato-Black.ttf"), 300)
d.text((cx, cy + 6), "A", font=fontA, fill="#f5e8cf", anchor="mm")

# small landing bar at the bottom
d.rounded_rectangle([260, 914, W - 260, 936], radius=11, fill="#8a6426")
d.text((W // 2, 972), "THREE PAGES", font=ImageFont.truetype(str(FONTS / "Lato-Black.ttf"), 54), fill="#f3cd7a", anchor="mm")

img.save(OUT, "PNG")
print("wrote", OUT, img.size, img.mode)
