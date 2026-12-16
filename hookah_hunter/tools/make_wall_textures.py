"""
Generates the placeholder wall designs. Overwrite any of them with your own 64x64 (or bigger,
tileable) PNGs. To add a NEW design see README ("Adding a wall design").
  python3 tools/make_wall_textures.py      (needs Pillow)
"""
import os, math, random
from PIL import Image, ImageDraw
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "textures")
random.seed(5)

def concrete():
    im = Image.new("RGB", (64, 64), (104, 106, 112)); px = im.load()
    for y in range(64):
        for x in range(64):
            n = random.randint(-14, 14); r, g, b = px[x, y]; px[x, y] = (r + n, g + n, b + n)
    d = ImageDraw.Draw(im); d.rectangle([0, 0, 63, 63], outline=(80, 82, 88)); d.line([0, 32, 63, 32], fill=(84, 86, 92))
    return im

def rasta():
    im = Image.new("RGB", (64, 64)); d = ImageDraw.Draw(im)
    for i, c in enumerate([(54, 150, 70), (240, 200, 60), (205, 55, 50)]):
        y0 = i * 21; d.rectangle([0, y0, 63, y0 + 21], fill=c)
    for x in range(0, 64, 16): d.line([x, 0, x, 63], fill=(0, 0, 0), width=1)
    d.rectangle([0, 0, 63, 63], outline=(30, 20, 20))
    return im

def wood():
    im = Image.new("RGB", (64, 64), (120, 78, 44)); d = ImageDraw.Draw(im)
    for x in range(0, 64, 16):
        shade = random.randint(-14, 14)
        d.rectangle([x, 0, x + 15, 63], fill=(120 + shade, 78 + shade // 2, 44))
        d.line([x, 0, x, 63], fill=(60, 36, 20), width=1)
        for _ in range(7):
            gx = x + random.randint(2, 13); d.line([gx, random.randint(0, 20), gx, random.randint(30, 63)], fill=(96, 60, 34))
    return im

def tile():
    im = Image.new("RGB", (64, 64), (200, 210, 214)); d = ImageDraw.Draw(im)
    for i in range(0, 64, 16):
        d.line([i, 0, i, 63], fill=(130, 150, 156), width=2); d.line([0, i, 63, i], fill=(130, 150, 156), width=2)
    for x in range(2, 64, 16):
        for y in range(2, 64, 16): d.rectangle([x, y, x + 4, y + 2], fill=(236, 242, 244))
    return im

def leaf():
    S = 4; im = Image.new("RGB", (64 * S, 64 * S), (14, 20, 14)); d = ImageDraw.Draw(im)
    def one(cx, cy, size, rot):
        for ang, ln in [(0, 1.0), (-40, .8), (40, .8), (-75, .6), (75, .6), (-105, .42), (105, .42)]:
            a = math.radians(ang + rot - 90); L = size * ln; w = size * .11
            ex, ey = cx + math.cos(a) * L, cy + math.sin(a) * L
            nx, ny = -math.sin(a) * w, math.cos(a) * w
            mx, my = cx + math.cos(a) * L * .5, cy + math.sin(a) * L * .5
            d.polygon([(cx, cy), (mx + nx, my + ny), (ex, ey), (mx - nx, my - ny)], fill=(70, 170, 70))
    for (x, y, r) in [(16, 16, 15), (48, 16, 12), (16, 48, 12), (48, 48, 15), (32, 32, -20)]:
        for ox in (-64, 0, 64):
            for oy in (-64, 0, 64): one((x + ox) * S, (y + oy) * S, 13 * S, r)
    return im.resize((64, 64), Image.LANCZOS)

for name, fn in [("wall_concrete", concrete), ("wall_rasta", rasta), ("wall_wood", wood), ("wall_tile", tile), ("wall_leaf", leaf)]:
    fn().save(os.path.join(OUT, name + ".png"))
print("wall textures written to", OUT)
