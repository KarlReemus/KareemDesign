"""
Builds everything derived from the two bong PNGs, plus the on-screen control art.

  python3 tools/make_bong_assets.py
Requires: pillow, numpy, scipy

Inputs : tools/reference/BongUnlit.png  (idle frame)
         tools/reference/BongLit.png    (active frame)
Outputs (assets/sprites/...):
  weapon/bong_unlit.png, bong_lit.png          your two frames, unchanged
  weapon/bong_light_1..3.png                   in-between frames (lighting animation)
  weapon/bong_lit_glow_a.png, _b.png           flame-flicker frames (loop while charging)
  weapon/bong_chamber_mask.png                 where smoke is allowed to show (the glass)
  vfx/smoke_cloud.png                          tileable smoke texture used by the smoke shader
  ui/joystick_base.png, joystick_knob.png      on-screen joystick
  ui/light_button.png, light_button_pressed.png
  ui/jump_button.png, jump_button_pressed.png
You can overwrite any of these with your own art (keep the same canvas size
for the weapon frames).
"""
import os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REF = os.path.join(ROOT, "tools", "reference")
A = os.path.join(ROOT, "assets", "sprites")
for d in ("weapon", "vfx", "ui"):
    os.makedirs(os.path.join(A, d), exist_ok=True)

def out(img, *p): img.save(os.path.join(A, *p))

# ---------------------------------------------------------------- weapon frames
unlit = Image.open(os.path.join(REF, "BongUnlit.png")).convert("RGBA")
lit = Image.open(os.path.join(REF, "BongLit.png")).convert("RGBA")
W, H = unlit.size
out(unlit, "weapon", "bong_unlit.png")
out(lit, "weapon", "bong_lit.png")

# in-between frames: only the hand/lighter differ, so a cross-fade reads as fast motion
def blend(t):
    a = np.array(unlit).astype(np.float32); b = np.array(lit).astype(np.float32)
    # premultiply so semi-transparent edges blend cleanly
    pa = a.copy(); pb = b.copy()
    pa[..., :3] *= pa[..., 3:] / 255.0; pb[..., :3] *= pb[..., 3:] / 255.0
    o = pa * (1 - t) + pb * t
    al = o[..., 3:]
    rgb = np.where(al > 0, o[..., :3] / np.maximum(al / 255.0, 1e-3), 0)
    return Image.fromarray(np.clip(np.concatenate([rgb, al], axis=-1), 0, 255).astype(np.uint8))
for i, t in enumerate((0.25, 0.5, 0.75), 1):
    out(blend(t), "weapon", f"bong_light_{i}.png")

# flame flicker: a warm glow at the flame tip and over the bowl
FLAME = (358, 575)
BOWL = (338, 578)
def glow(flame_r, bowl_a, bright):
    base = lit.copy()
    g = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(g)
    d.ellipse([FLAME[0] - flame_r, FLAME[1] - flame_r, FLAME[0] + flame_r, FLAME[1] + flame_r], fill=(255, 190, 60, int(120 * bright)))
    d.ellipse([BOWL[0] - 34, BOWL[1] - 30, BOWL[0] + 34, BOWL[1] + 30], fill=(255, 110, 30, bowl_a))
    g = g.filter(ImageFilter.GaussianBlur(14))
    # don't glow outside the artwork much: keep glow only near the art
    base.alpha_composite(g)
    return base
out(glow(40, 70, 1.0), "weapon", "bong_lit_glow_a.png")
out(glow(52, 110, 1.35), "weapon", "bong_lit_glow_b.png")

# ---------------------------------------------------------------- chamber mask
al = np.array(unlit)[..., 3] > 20
lab, k = ndimage.label(al)
sizes = ndimage.sum(al, lab, range(1, k + 1))
body = lab == (1 + int(np.argmax(sizes)))              # the bong (not the hand)
yy, xx = np.mgrid[0:H, 0:W]
body &= ~(yy > 742)                                     # drop the floor shadow under the base
body &= ~(xx > 288)                                     # drop the bowl that sticks out
body &= ~((xx > 258) & (yy > 592) & (yy < 668))         # drop the green ring
body = ndimage.binary_fill_holes(body)
body = ndimage.binary_erosion(body, iterations=6)       # stay inside the glass outline
m = Image.fromarray((body * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.6))
mask = Image.new("RGBA", (W, H), (255, 255, 255, 0)); mask.putalpha(m)
out(mask, "weapon", "bong_chamber_mask.png")
ys = np.where(body.any(axis=1))[0]
print(f"chamber_y (UV top, bottom) = ({ys.min() / H:.3f}, {ys.max() / H:.3f})")

# ---------------------------------------------------------------- tileable smoke texture
rng = np.random.RandomState(11)
S = 256
tex = np.zeros((S, S), np.float32)
amp = 1.0
for n in (4, 8, 16, 32):
    g = rng.rand(n, n).astype(np.float32)
    z = ndimage.zoom(g, S / n, order=3, mode="grid-wrap", grid_mode=True)
    tex += z[:S, :S] * amp
    amp *= 0.55
tex = (tex - tex.min()) / (tex.max() - tex.min())
tex = np.clip((tex - 0.25) * 1.5, 0, 1) ** 1.1
v = (tex * 255).astype(np.uint8)
out(Image.fromarray(np.stack([v, v, v, np.full_like(v, 255)], -1)), "vfx", "smoke_cloud.png")

# ---------------------------------------------------------------- on-screen control art
SS = 4
def canvas(size): return Image.new("RGBA", (size * SS, size * SS), (0, 0, 0, 0))
def fin(img, size): return img.resize((size, size), Image.LANCZOS)

def radial(size, c0, c1, power=1.0):
    r = np.sqrt(((np.mgrid[0:size, 0:size] - size / 2 + 0.5) ** 2).sum(0)) / (size / 2)
    t = np.clip(r, 0, 1) ** power
    c0 = np.array(c0, np.float32); c1 = np.array(c1, np.float32)
    px = c0[None, None, :] * (1 - t[..., None]) + c1[None, None, :] * t[..., None]
    return Image.fromarray(px.astype(np.uint8), "RGBA")

def rasta_ring(size, width, alpha=255):
    """a ring with a green -> yellow -> red gradient, top to bottom (like the bong)"""
    g = Image.new("RGBA", (size, size))
    px = np.zeros((size, size, 4), np.uint8)
    top, mid, bot = np.array([60, 190, 80]), np.array([250, 220, 70]), np.array([235, 70, 60])
    for y in range(size):
        t = y / (size - 1)
        c = top * (1 - t * 2) + mid * (t * 2) if t < 0.5 else mid * (1 - (t - 0.5) * 2) + bot * ((t - 0.5) * 2)
        px[y, :, :3] = c; px[y, :, 3] = alpha
    g = Image.fromarray(px, "RGBA")
    ring = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(ring)
    d.ellipse([0, 0, size - 1, size - 1], fill=255)
    d.ellipse([width, width, size - 1 - width, size - 1 - width], fill=0)
    g.putalpha(ImageChops.multiply(ring, g.getchannel("A")))
    return g

def disc(size, fill, inset=0):
    m = Image.new("L", (size, size), 0)
    ImageDraw.Draw(m).ellipse([inset, inset, size - 1 - inset, size - 1 - inset], fill=255)
    layer = Image.new("RGBA", (size, size), fill)
    layer.putalpha(ImageChops.multiply(m, layer.getchannel("A")))
    return layer

# joystick base: dark glass disc, gradient rim, four direction ticks
def joystick_base(size=256):
    s = size * SS
    img = canvas(size)
    img.alpha_composite(disc(s, (10, 8, 16, 120)))
    img.alpha_composite(rasta_ring(s, int(8 * SS), 200))
    d = ImageDraw.Draw(img)
    c = s / 2
    for ang in (0, 90, 180, 270):
        a = math.radians(ang)
        tip = (c + math.cos(a) * s * 0.40, c + math.sin(a) * s * 0.40)
        l = (c + math.cos(a + 0.22) * s * 0.31, c + math.sin(a + 0.22) * s * 0.31)
        r = (c + math.cos(a - 0.22) * s * 0.31, c + math.sin(a - 0.22) * s * 0.31)
        d.polygon([tip, l, r], fill=(255, 255, 255, 120))
    return fin(img, size)

def joystick_knob(size=128):
    s = size * SS
    img = canvas(size)
    img.alpha_composite(disc(s, (0, 0, 0, 90), inset=int(6 * SS)))
    body = radial(s, (255, 255, 255, 235), (150, 170, 190, 235), 1.2)
    m = Image.new("L", (s, s), 0); ImageDraw.Draw(m).ellipse([int(8 * SS), int(8 * SS), s - int(8 * SS), s - int(8 * SS)], fill=255)
    body.putalpha(ImageChops.multiply(m, body.getchannel("A")))
    img.alpha_composite(body)
    d = ImageDraw.Draw(img)
    d.ellipse([s * 0.28, s * 0.2, s * 0.55, s * 0.4], fill=(255, 255, 255, 170))   # glassy highlight
    img.alpha_composite(rasta_ring(s, int(5 * SS), 230))
    return fin(img, size)

def flame_poly(cx, cy, h, w):
    pts = []
    for i in range(41):
        t = i / 40
        # teardrop: wide near the bottom, pointed top, slightly curled
        y = cy + h * (0.5 - t)
        half = w * math.sin(math.pi * t ** 0.8) * (1 - t) ** 0.35
        pts.append((cx + half + (t ** 3) * w * 0.25, y))
    for i in range(40, -1, -1):
        t = i / 40
        y = cy + h * (0.5 - t)
        half = w * math.sin(math.pi * t ** 0.8) * (1 - t) ** 0.35
        pts.append((cx - half + (t ** 3) * w * 0.25, y))
    return pts

def light_button(pressed, size=256):
    s = size * SS
    img = canvas(size)
    if pressed:
        g = radial(s, (255, 170, 60, 200), (255, 90, 30, 0), 1.0)           # outer glow
        img.alpha_composite(g)
    inner = radial(s, (70, 30, 24, 235), (28, 12, 14, 235), 1.2) if not pressed else radial(s, (255, 170, 60, 245), (200, 60, 30, 245), 1.4)
    m = Image.new("L", (s, s), 0); ImageDraw.Draw(m).ellipse([int(10 * SS), int(10 * SS), s - int(10 * SS), s - int(10 * SS)], fill=255)
    inner.putalpha(ImageChops.multiply(m, inner.getchannel("A")))
    img.alpha_composite(inner)
    ring = rasta_ring(s - int(20 * SS), int(10 * SS), 255)
    img.alpha_composite(ring, (int(10 * SS), int(10 * SS)))
    d = ImageDraw.Draw(img)
    cx, cy = s / 2, s / 2 + s * 0.02
    big = 0.50 if pressed else 0.44
    d.polygon(flame_poly(cx, cy, s * big, s * 0.17), fill=(255, 150, 30, 255))
    d.polygon(flame_poly(cx, cy + s * 0.05, s * big * 0.66, s * 0.10), fill=(255, 225, 90, 255))
    d.polygon(flame_poly(cx, cy + s * 0.09, s * big * 0.34, s * 0.05), fill=(255, 250, 220, 255))
    # lighter body under the flame
    d.rounded_rectangle([cx - s * 0.075, cy + s * 0.22, cx + s * 0.075, cy + s * 0.34], radius=int(s * 0.02), fill=(120, 60, 30, 255))
    return fin(img, size)

def jump_button(pressed, size=192):
    s = size * SS
    img = canvas(size)
    base = (110, 190, 255, 235) if pressed else (14, 30, 52, 150)
    img.alpha_composite(disc(s, base, inset=int(8 * SS)))
    d = ImageDraw.Draw(img)
    ring = (200, 235, 255, 255) if pressed else (140, 200, 250, 210)
    d.ellipse([8 * SS, 8 * SS, s - 8 * SS, s - 8 * SS], outline=ring, width=int(7 * SS))
    c = s / 2
    col = (10, 40, 80, 255) if pressed else (225, 242, 255, 240)
    w = s * 0.26
    for dy in (-0.06, 0.12):
        pts = [(c - w, c + s * (dy + 0.10)), (c, c + s * (dy - 0.10)), (c + w, c + s * (dy + 0.10))]
        d.line(pts, fill=col, width=int(s * 0.075), joint="curve")
    return fin(img, size)

out(joystick_base(), "ui", "joystick_base.png")
out(joystick_knob(), "ui", "joystick_knob.png")
out(light_button(False), "ui", "light_button.png")
out(light_button(True), "ui", "light_button_pressed.png")
out(jump_button(False), "ui", "jump_button.png")
out(jump_button(True), "ui", "jump_button_pressed.png")
print("done")

# ---------------------------------------------------------------- SpriteFrames resource (the weapon animations)
FRAMES = ["bong_unlit", "bong_light_1", "bong_light_2", "bong_light_3", "bong_lit", "bong_lit_glow_a", "bong_lit_glow_b"]
IDS = {n: str(i + 1) for i, n in enumerate(FRAMES)}
ANIMS = [
    # name, frames, fps, loop
    ("idle",    ["bong_unlit"], 1.0, True),
    ("light",   ["bong_unlit", "bong_light_1", "bong_light_2", "bong_light_3", "bong_lit"], 24.0, False),
    ("lit",     ["bong_lit", "bong_lit_glow_a", "bong_lit", "bong_lit_glow_b", "bong_lit_glow_a"], 10.0, True),
    ("release", ["bong_light_3", "bong_light_2", "bong_light_1", "bong_unlit"], 30.0, False),
]
lines = [f'[gd_resource type="SpriteFrames" load_steps={len(FRAMES) + 1} format=3]', ""]
for n in FRAMES:
    lines.append(f'[ext_resource type="Texture2D" path="res://assets/sprites/weapon/{n}.png" id="{IDS[n]}"]')
lines += ["", "[resource]", "animations = [" + ", ".join(
    "{\n\"frames\": [" + ", ".join('{\n"duration": 1.0,\n"texture": ExtResource("%s")\n}' % IDS[f] for f in frames) + "],\n"
    f'"loop": {"true" if loop else "false"},\n"name": &"{name}",\n"speed": {fps}\n' + "}"
    for name, frames, fps, loop in ANIMS) + "]", ""]
os.makedirs(os.path.join(ROOT, "resources"), exist_ok=True)
with open(os.path.join(ROOT, "resources", "bong_frames.tres"), "w") as f:
    f.write("\n".join(lines))
print("wrote resources/bong_frames.tres")
