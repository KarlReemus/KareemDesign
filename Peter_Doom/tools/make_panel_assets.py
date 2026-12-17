"""
Art for the touch-control panel.
  python3 tools/make_panel_assets.py        (needs numpy, scipy, Pillow)
Outputs (assets/sprites/ui/):
  control_panel.png        brushed-metal 9-slice texture for the bottom control section
  joystick_look_base.png   base ring for the right (camera) joystick
Overwrite them with your own art; control_panel.png is drawn as a 9-slice
(margins are set in scripts/ui/touch_controls.gd: PANEL_MARGINS).
"""
import os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "sprites", "ui")
os.makedirs(OUT, exist_ok=True)
rng = np.random.RandomState(4)

# ------------------------------------------------------------ control_panel.png (9-slice)
S = 256                    # texture size; margins: left/right 44, top 30, bottom 10
n = rng.rand(S, S).astype(np.float32)
n = ndimage.gaussian_filter(n, sigma=(0.6, 14), mode="wrap")
n = (n - n.min()) / (n.max() - n.min())
fine = ndimage.gaussian_filter(rng.rand(S, S).astype(np.float32), sigma=(0.4, 3), mode="wrap")
fine = (fine - fine.min()) / (fine.max() - fine.min())
base = 112 + (n - 0.5) * 60 + (fine - 0.5) * 26
rgb = np.stack([base * 0.97, base * 1.0, base * 1.06], -1)     # slightly cool steel
img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
d = ImageDraw.Draw(img)

d.rectangle([0, 0, S, 2], fill=(235, 240, 248, 255))
d.rectangle([0, 3, S, 5], fill=(190, 198, 210, 255))
d.rectangle([0, 6, S, 7], fill=(40, 44, 52, 255))
d.rectangle([0, 8, S, 9], fill=(70, 76, 88, 255))
d.rectangle([0, S - 3, S, S], fill=(50, 54, 62, 255))
d.rectangle([0, 0, 1, S], fill=(210, 216, 226, 255))
d.rectangle([S - 2, 0, S, S], fill=(60, 64, 74, 255))

def rivet(cx, cy, r=7):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0)); ld = ImageDraw.Draw(layer)
    ld.ellipse([cx - r - 2, cy - r - 1, cx + r + 2, cy + r + 3], fill=(0, 0, 0, 120))
    layer = layer.filter(ImageFilter.GaussianBlur(1.2))
    img.alpha_composite(layer)
    ys, xs = np.mgrid[0:S, 0:S]
    dist = np.sqrt((xs - (cx - r * 0.3)) ** 2 + (ys - (cy - r * 0.3)) ** 2) / (r * 1.5)
    shade = np.clip(1.0 - dist, 0, 1)
    px = np.zeros((S, S, 4), np.uint8)
    inside = (xs - cx) ** 2 + (ys - cy) ** 2 <= r * r
    col = (70 + shade * 150).astype(np.uint8)
    px[..., 0] = col; px[..., 1] = col; px[..., 2] = np.clip(col + 8, 0, 255)
    px[..., 3] = (inside * 255).astype(np.uint8)
    img.alpha_composite(Image.fromarray(px, "RGBA"))
    ImageDraw.Draw(img).ellipse([cx - r, cy - r, cx + r, cy + r], outline=(40, 44, 52, 255), width=1)

rivet(22, 22); rivet(S - 22, 22); rivet(22, S - 24); rivet(S - 22, S - 24)
img.save(os.path.join(OUT, "control_panel.png"))

# ------------------------------------------------------------ joystick_look_base.png
SS = 4; size = 256; s = size * SS
im = Image.new("RGBA", (s, s), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
d.ellipse([0, 0, s - 1, s - 1], fill=(8, 10, 18, 125))
ring = np.zeros((s, s, 4), np.uint8)
for y in range(s):
    t = y / (s - 1)
    c = np.array([70, 140, 255]) * (1 - t) + np.array([90, 230, 235]) * t
    ring[y, :, :3] = c; ring[y, :, 3] = 215
ring = Image.fromarray(ring, "RGBA")
m = Image.new("L", (s, s), 0); md = ImageDraw.Draw(m)
md.ellipse([0, 0, s - 1, s - 1], fill=255); md.ellipse([8 * SS, 8 * SS, s - 1 - 8 * SS, s - 1 - 8 * SS], fill=0)
ring.putalpha(ImageChops.multiply(m, ring.getchannel("A")))
im.alpha_composite(ring)
d = ImageDraw.Draw(im); c = s / 2
for ang in (0, 90, 180, 270):
    a = math.radians(ang)
    tip = (c + math.cos(a) * s * 0.40, c + math.sin(a) * s * 0.40)
    l = (c + math.cos(a + 0.22) * s * 0.31, c + math.sin(a + 0.22) * s * 0.31)
    r_ = (c + math.cos(a - 0.22) * s * 0.31, c + math.sin(a - 0.22) * s * 0.31)
    d.polygon([tip, l, r_], fill=(190, 225, 255, 130))
rr = s * 0.10
d.ellipse([c - rr, c - rr, c + rr, c + rr], outline=(190, 225, 255, 120), width=int(s * 0.012))
for (x0, y0, x1, y1) in [(-0.17, 0, -0.06, 0), (0.06, 0, 0.17, 0), (0, -0.17, 0, -0.06), (0, 0.06, 0, 0.17)]:
    d.line([c + s * x0, c + s * y0, c + s * x1, c + s * y1], fill=(190, 225, 255, 120), width=int(s * 0.012))
im.resize((size, size), Image.LANCZOS).save(os.path.join(OUT, "joystick_look_base.png"))
print("panel assets written to", OUT)
