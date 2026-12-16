"""
Regenerates the placeholder art and sound effects.
Run from the project root:  python3 tools/make_placeholders.py
Requires: Pillow  (pip install pillow)

You do NOT need this once you have your own assets. Just overwrite the
files in assets/ with the same names.
"""
import math, random, struct, wave, os
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
A = os.path.join(ROOT, "assets")
random.seed(7)

def save(img, *path):
    p = os.path.join(A, *path)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    img.save(p)

# ---------------------------------------------------------------- WEAPON
def hookah(coal=(120, 40, 20), flame=False, bubbles=False, exhale=False):
    S = 128
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # hose (curves from base to the right and up to the mouthpiece)
    hose = [(76, 100), (96, 104), (110, 90), (108, 68), (100, 52)]
    d.line(hose, fill=(150, 40, 70), width=6)
    d.line(hose, fill=(190, 70, 100), width=2)
    # mouthpiece
    mp = (100, 52) if not exhale else (100, 46)
    d.rectangle([mp[0] - 4, mp[1] - 12, mp[0] + 4, mp[1]], fill=(200, 170, 90), outline=(90, 70, 30))
    # jar (glass base)
    d.ellipse([34, 78, 82, 126], fill=(90, 150, 190, 255), outline=(30, 60, 90, 255), width=2)
    d.ellipse([40, 84, 76, 120], fill=(130, 190, 225, 255))
    water = (60, 110, 170, 255)
    d.pieslice([38, 82, 78, 122], 20, 160, fill=water)
    # stem
    d.rectangle([54, 36, 62, 82], fill=(190, 150, 60), outline=(80, 60, 20))
    d.rectangle([50, 60, 66, 66], fill=(220, 180, 80), outline=(80, 60, 20))
    # tray + bowl
    d.rectangle([44, 30, 72, 36], fill=(200, 160, 70), outline=(80, 60, 20))
    d.polygon([(48, 30), (68, 30), (64, 16), (52, 16)], fill=(170, 90, 50), outline=(70, 35, 20))
    # coal
    d.ellipse([51, 10, 65, 20], fill=coal, outline=(40, 20, 10))
    if flame:
        d.polygon([(58, 2), (64, 14), (52, 14)], fill=(255, 190, 40))
        d.polygon([(58, 7), (61, 14), (55, 14)], fill=(255, 240, 150))
    if bubbles:
        for bx, by, br in [(52, 104, 3), (62, 98, 2), (58, 110, 3), (68, 106, 2)]:
            d.ellipse([bx - br, by - br, bx + br, by + br], outline=(220, 240, 255), width=1)
    if exhale:
        for cx, cy, r in [(100, 34, 7), (104, 24, 6), (97, 18, 5)]:
            d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(235, 235, 240, 220))
    return im

save(hookah(), "sprites", "weapon", "hookah_idle.png")
save(hookah(coal=(255, 150, 30), flame=True), "sprites", "weapon", "hookah_lighting.png")
save(hookah(coal=(255, 90, 20), bubbles=True), "sprites", "weapon", "hookah_charging.png")
save(hookah(coal=(150, 50, 20), exhale=True), "sprites", "weapon", "hookah_releasing.png")

# smoke fill overlay (sits over the jar; alpha is driven by charge level)
im = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
for _ in range(14):
    x, y = random.randint(40, 72), random.randint(88, 116)
    r = random.randint(6, 11)
    g = random.randint(200, 245)
    d.ellipse([x - r, y - r, x + r, y + r], fill=(g, g, g, 190))
mask = Image.new("L", (128, 128), 0)
ImageDraw.Draw(mask).ellipse([37, 81, 79, 123], fill=255)
im.putalpha(Image.composite(im.getchannel("A"), Image.new("L", (128, 128), 0), mask))
save(im, "sprites", "weapon", "smoke_fill.png")

# ---------------------------------------------------------------- SMOKE PUFF
S = 64
im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
for cx, cy, r in [(32, 32, 20), (22, 36, 13), (42, 34, 14), (30, 22, 12), (34, 44, 12)]:
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(225, 225, 232, 200))
im = im.filter(ImageFilter.GaussianBlur(1.2))
save(im, "sprites", "vfx", "smoke_puff.png")

# ---------------------------------------------------------------- GUARD
def guard(pose="idle", frame=0):
    W, H = 48, 72
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    uniform = (50, 70, 140) if pose != "subdued" else (70, 110, 100)
    skin = (230, 190, 150) if pose != "subdued" else (170, 210, 160)
    dark = (20, 20, 40)
    y0 = 0 if pose != "subdued" else 6   # slump down a little
    # legs
    if pose == "walk":
        a, b = (4, -4) if frame == 0 else (-4, 4)
        d.rectangle([14 + a, 48 + y0, 21 + a, 70], fill=(30, 30, 60))
        d.rectangle([27 + b, 48 + y0, 34 + b, 70], fill=(30, 30, 60))
    else:
        d.rectangle([14, 48 + y0, 21, 70], fill=(30, 30, 60))
        d.rectangle([27, 48 + y0, 34, 70], fill=(30, 30, 60))
    # torso
    d.rectangle([10, 24 + y0, 38, 50 + y0], fill=uniform, outline=dark)
    d.rectangle([22, 24 + y0, 26, 50 + y0], fill=(220, 200, 80))  # zipper/badge strip
    # arms
    if pose == "attack":
        d.rectangle([2, 12 + y0, 10, 32 + y0], fill=uniform, outline=dark)
        d.rectangle([38, 12 + y0, 46, 32 + y0], fill=uniform, outline=dark)
        d.rectangle([2, 8 + y0, 10, 14 + y0], fill=skin)
        d.rectangle([38, 8 + y0, 46, 14 + y0], fill=skin)
    elif pose == "subdued":
        d.rectangle([4, 28 + y0, 11, 52 + y0], fill=uniform, outline=dark)
        d.rectangle([37, 28 + y0, 44, 52 + y0], fill=uniform, outline=dark)
    else:
        d.rectangle([4, 26 + y0, 11, 46 + y0], fill=uniform, outline=dark)
        d.rectangle([37, 26 + y0, 44, 46 + y0], fill=uniform, outline=dark)
    # head
    d.ellipse([13, 4 + y0, 35, 26 + y0], fill=skin, outline=dark)
    # cap
    d.rectangle([12, 4 + y0, 36, 11 + y0], fill=(30, 40, 90), outline=dark)
    d.rectangle([12, 10 + y0, 40, 13 + y0], fill=(20, 30, 70))
    # face
    if pose == "subdued":
        for ex in (19, 28):
            d.line([ex - 2, 16 + y0, ex + 2, 20 + y0], fill=dark, width=1)
            d.line([ex - 2, 20 + y0, ex + 2, 16 + y0], fill=dark, width=1)
        d.arc([20, 21 + y0, 28, 25 + y0], 180, 360, fill=dark)
    else:
        d.rectangle([19, 16 + y0, 21, 18 + y0], fill=dark)
        d.rectangle([27, 16 + y0, 29, 18 + y0], fill=dark)
        if pose == "attack":
            d.rectangle([20, 21 + y0, 28, 24 + y0], fill=(120, 30, 30))
        else:
            d.line([20, 22 + y0, 28, 22 + y0], fill=dark)
    return im

if os.environ.get("PLACEHOLDER_GUARD"):   # off by default: the guard is built by make_guard_sprites.py
  save(guard("idle"), "sprites", "enemies", "guard", "idle.png")
  save(guard("walk", 0), "sprites", "enemies", "guard", "walk_a.png")
  save(guard("walk", 1), "sprites", "enemies", "guard", "walk_b.png")
  save(guard("attack"), "sprites", "enemies", "guard", "attack.png")
  save(guard("subdued"), "sprites", "enemies", "guard", "subdued.png")

# ---------------------------------------------------------------- TEXTURES (64x64, tileable)
def brick():
    im = Image.new("RGB", (64, 64), (60, 36, 56))
    d = ImageDraw.Draw(im)
    for row in range(8):
        y = row * 8
        off = 0 if row % 2 == 0 else 8
        for col in range(-1, 5):
            x = col * 16 + off
            base = random.randint(0, 18)
            d.rectangle([x + 1, y + 1, x + 14, y + 6], fill=(120 + base, 64 + base // 2, 80 + base // 2))
    return im

def floor_tex():
    im = Image.new("RGB", (64, 64), (70, 56, 48))
    d = ImageDraw.Draw(im)
    for gx in range(2):
        for gy in range(2):
            c = (96, 78, 64) if (gx + gy) % 2 == 0 else (64, 50, 44)
            d.rectangle([gx * 32, gy * 32, gx * 32 + 31, gy * 32 + 31], fill=c, outline=(40, 30, 28))
    return im

def ceiling_tex():
    im = Image.new("RGB", (64, 64), (40, 34, 52))
    d = ImageDraw.Draw(im)
    for i in range(0, 64, 16):
        d.line([i, 0, i, 63], fill=(28, 24, 38))
        d.line([0, i, 63, i], fill=(28, 24, 38))
    return im

save(brick(), "textures", "wall.png")
save(floor_tex(), "textures", "floor.png")
save(ceiling_tex(), "textures", "ceiling.png")

# ---------------------------------------------------------------- SOUNDS
RATE = 22050

def write_wav(name, samples):
    path = os.path.join(A, "audio", "sfx", name + ".wav")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 30000)) for s in samples))

def n(sec): return int(sec * RATE)

def env(samples, attack=0.005, release=0.02):
    a, r = n(attack), n(release)
    out = list(samples)
    for i in range(min(a, len(out))):
        out[i] *= i / a
    for i in range(min(r, len(out))):
        out[-1 - i] *= i / r
    return out

def noise(sec, lp=0.3, amp=1.0):
    y, out = 0.0, []
    for _ in range(n(sec)):
        y += lp * (random.uniform(-1, 1) - y)
        out.append(y * amp)
    return out

def tone(sec, f0, f1=None, amp=0.5, square=False):
    f1 = f0 if f1 is None else f1
    out, ph = [], 0.0
    total = n(sec)
    for i in range(total):
        f = f0 + (f1 - f0) * i / total
        ph += 2 * math.pi * f / RATE
        s = math.sin(ph)
        if square: s = 1.0 if s > 0 else -1.0
        out.append(s * amp * (1 - i / total))
    return out

def mix(*tracks):
    L = max(len(t) for t in tracks)
    return [sum(t[i] for t in tracks if i < len(t)) for i in range(L)]

def cat(*tracks):
    out = []
    for t in tracks: out += t
    return out

def scale(t, g): return [s * g for s in t]

# lighter: click, then flame whoosh
click = scale(noise(0.02, 0.9), 0.9)
whoosh = [s * (i / n(0.35)) ** 0.5 * (1 - i / n(0.35)) for i, s in enumerate(noise(0.35, 0.25, 0.9))]
write_wav("lighter", env(cat(click, [0] * n(0.05), whoosh)))

# coal crackle loop
c = [0.0] * n(0.6)
for _ in range(22):
    p = random.randint(0, n(0.6) - 300)
    for i, s in enumerate(scale(noise(0.012, 0.9), random.uniform(0.3, 0.9))):
        c[p + i] += s
write_wav("coal_loop", env(scale(c, 0.8), 0.01, 0.01))

# bubble loop
b = [0.0] * n(0.7)
for _ in range(7):
    p = random.randint(0, n(0.7) - n(0.12))
    f = random.uniform(180, 420)
    for i, s in enumerate(tone(0.1, f, f * 1.8, 0.4)):
        b[p + i] += s
write_wav("bubble_loop", env(b, 0.01, 0.01))

# exhale / puff
dur = 0.55
puff = [s * math.sin(math.pi * (i / n(dur))) ** 0.7 for i, s in enumerate(noise(dur, 0.18, 1.0))]
write_wav("exhale", env(scale(puff, 0.9)))

# empty click
write_wav("empty", env(scale(noise(0.05, 0.6), 0.6), 0.002, 0.03))

# coughs
def cough(base, bursts=3):
    parts = []
    for i in range(bursts):
        f = base * (1 - 0.1 * i)
        parts.append(env(mix(scale(noise(0.09, 0.5), 0.7), tone(0.09, f, f * 0.7, 0.5, True)), 0.004, 0.04))
        parts.append([0] * n(0.07))
    return cat(*parts)
write_wav("player_cough", cough(170))
write_wav("enemy_cough", cough(230, 2))

# enemy alert, attack, recover
write_wav("enemy_alert", env(cat(tone(0.09, 520, 520, 0.4, True), [0] * n(0.03), tone(0.14, 780, 780, 0.4, True))))
write_wav("enemy_attack", env(mix(tone(0.18, 140, 60, 0.7), scale(noise(0.18, 0.3), 0.5))))
write_wav("enemy_recover", env(tone(0.25, 200, 520, 0.45, True)))

# player hurt
write_wav("player_hurt", env(mix(tone(0.25, 300, 110, 0.5, True), scale(noise(0.25, 0.4), 0.35))))

# kill ding
write_wav("kill", env(cat(tone(0.12, 660, 880, 0.5), tone(0.22, 990, 1320, 0.45))))

# win / lose
write_wav("win", env(cat(*[tone(0.14, f, f, 0.4, True) for f in (392, 494, 587, 784)])))
write_wav("lose", env(cat(*[tone(0.22, f, f * 0.95, 0.4, True) for f in (392, 330, 262, 196)])))

print("Placeholders written to", A)
