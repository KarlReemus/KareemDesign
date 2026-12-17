"""
Builds the guard sprites from the reference photo (photo-collage style):
the real face and neck are cut out for the head, and the body is assembled
from textures sampled off the jacket in the photo.

Run from the project root:  python3 tools/make_guard_sprites.py
Requires: pillow, numpy, opencv-python-headless
Output: assets/sprites/enemies/guard/{idle,walk_a,walk_b,attack,subdued}.png
"""
import os, math, random
import numpy as np
import cv2
from PIL import Image, ImageDraw, ImageFilter, ImageChops

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REF = os.path.join(ROOT, "tools", "reference", "guard_reference.png")
OUT = os.path.join(ROOT, "assets", "sprites", "enemies", "guard")
os.makedirs(OUT, exist_ok=True)
random.seed(3)
RS = np.random.RandomState(5)

W, H = 360, 640
HS = 0.52                      # head scale (photo pixels -> sprite pixels)
SS = 4                         # supersampling used while editing the face
src = Image.open(REF).convert("RGB")
sw, sh = src.size

# ------------------------------------------------------------ head + neck cutout
def grabcut_head():
    img = cv2.cvtColor(np.array(src), cv2.COLOR_RGB2BGR)
    mask = np.full(img.shape[:2], cv2.GC_BGD, np.uint8)
    mask[22:445, 88:352] = cv2.GC_PR_BGD
    mask[30:440, 100:340] = cv2.GC_PR_FGD
    mask[120:330, 150:310] = cv2.GC_FGD
    mask[340:420, 200:300] = cv2.GC_FGD
    mask[300:392, 88:165] = cv2.GC_BGD     # dark blob left of the neck
    mask[410:504, 88:178] = cv2.GC_BGD
    mask[440:504, 330:496] = cv2.GC_BGD
    mask[300:420, 352:496] = cv2.GC_BGD
    bgd = np.zeros((1, 65)); fgd = np.zeros((1, 65))
    cv2.grabCut(img, mask, None, bgd, fgd, 8, cv2.GC_INIT_WITH_MASK)
    m = np.where((mask == 1) | (mask == 3), 255, 0).astype(np.uint8)
    n, lab, stats, _ = cv2.connectedComponentsWithStats(m)
    big = 1 + int(np.argmax(stats[1:, cv2.CC_STAT_AREA]))
    return np.where(lab == big, 255, 0).astype(np.uint8)

HEAD_MASK = grabcut_head()
SKIN = tuple(int(v) for v in np.median(np.array(src)[118:140, 205:245].reshape(-1, 3), axis=0))

def photo_head(subdued=False):
    """RGBA head+neck cutout. Returns (image, neck_bottom_center in image px at SS scale)."""
    base = src.resize((sw * SS, sh * SS), Image.LANCZOS).convert("RGBA")
    if subdued:
        # smaller grin: inpaint the big open mouth, then draw a small smirk
        cvimg = cv2.cvtColor(np.array(src), cv2.COLOR_RGB2BGR)
        mm = np.zeros(cvimg.shape[:2], np.uint8)
        poly = np.array([(207, 308), (227, 285), (265, 272), (300, 280), (310, 290),
                         (300, 308), (275, 321), (245, 327), (220, 325)], np.int32)
        cv2.fillPoly(mm, [poly], 255)
        cv2.inpaint(cvimg, mm, 7, cv2.INPAINT_TELEA, cvimg)
        filled = Image.fromarray(cv2.cvtColor(cvimg, cv2.COLOR_BGR2RGB))
        base = filled.resize((sw * SS, sh * SS), Image.LANCZOS).convert("RGBA")
        d = ImageDraw.Draw(base)
        pts = []
        for i in range(21):
            t = i / 20
            x = 237 + 42 * t
            y = 308 - 13 * t + 3.0 * math.sin(math.pi * t)
            if t > 0.85:
                y -= (t - 0.85) * 22          # little curl at the corner
            pts.append((x * SS, y * SS))
        d.line([(p[0], p[1] + 2.4 * SS) for p in pts[2:-2]], fill=(205, 140, 130, 110), width=int(1.4 * SS))
        d.line(pts, fill=(100, 40, 46, 255), width=int(2.2 * SS), joint="curve")

        # extremely bloodshot eyes
        tilt = math.degrees(math.atan2(-27.5, 92))
        for cx, cy in [(187, 219.5), (279, 192)]:
            def ell(rx, ry, col, blur):
                tmp = Image.new("RGBA", base.size, (0, 0, 0, 0))
                ImageDraw.Draw(tmp).ellipse([(cx - rx) * SS, (cy - ry) * SS, (cx + rx) * SS, (cy + ry) * SS], fill=col)
                tmp = tmp.rotate(-tilt, center=(cx * SS, cy * SS), resample=Image.BICUBIC)
                return tmp.filter(ImageFilter.GaussianBlur(blur * SS))
            layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
            layer = Image.alpha_composite(layer, ell(23, 14, (175, 35, 70, 135), 3.5))      # puffy red lids
            layer = Image.alpha_composite(layer, ell(16.5, 8.6, (232, 8, 12, 240), 0.9))   # the eye itself
            vein = Image.new("RGBA", base.size, (0, 0, 0, 0))
            vd = ImageDraw.Draw(vein)
            for _ in range(26):
                a = random.uniform(0, 2 * math.pi)
                r0, r1 = random.uniform(2.5, 4.5), random.uniform(10, 16)
                vd.line([((cx + r0 * math.cos(a)) * SS, (cy + r0 * math.sin(a) * 0.55) * SS),
                         ((cx + r1 * math.cos(a)) * SS, (cy + r1 * math.sin(a) * 0.5) * SS)],
                        fill=(105, 0, 8, 240), width=int(1.1 * SS))
            vein = vein.rotate(-tilt, center=(cx * SS, cy * SS), resample=Image.BICUBIC)
            layer = Image.alpha_composite(layer, vein)
            red = Image.alpha_composite(base, layer)
            lum = np.array(base.convert("L")).astype(np.float32)
            keep = ((lum < 85) | (lum > 225)).astype(np.uint8) * 255      # iris, pupil, frames, glare
            keep_img = Image.fromarray(keep).filter(ImageFilter.GaussianBlur(0.6 * SS))
            nb = Image.new("L", base.size, 0)
            ImageDraw.Draw(nb).ellipse([(cx - 19) * SS, (cy - 12) * SS, (cx + 19) * SS, (cy + 12) * SS], fill=255)
            base = Image.composite(base, red, ImageChops.multiply(keep_img, nb))

    m = cv2.erode(HEAD_MASK, np.ones((3, 3), np.uint8), iterations=1)
    mi = Image.fromarray(m).resize(base.size, Image.BICUBIC).filter(ImageFilter.GaussianBlur(1.4 * SS))
    base.putalpha(mi)
    ys, xs = np.where(m > 0)
    pad = 6
    box = ((xs.min() - pad) * SS, (ys.min() - pad) * SS, (xs.max() + pad) * SS, (ys.max() + pad) * SS)
    # neck bottom centre (source px), relative to the crop
    low = ys >= ys.max() - 10
    nbx = (xs[low].mean() * SS - box[0]); nby = (ys.max() * SS - box[1])
    return base.crop(box), (nbx, nby)

# ------------------------------------------------------------ textures
def tile_jacket(w, h):
    """Black blazer with leaves: feathered random pastes of clean patches from the photo."""
    boxes = [(312, 436, 372, 504), (372, 436, 432, 504), (432, 436, 492, 504), (330, 440, 400, 504), (400, 440, 470, 504)]
    patches = [src.crop(b) for b in boxes]
    out = Image.new("RGB", (w, h), (12, 14, 12))
    for _ in range(int(w * h / 2600)):
        p = patches[RS.randint(0, len(patches))]
        if RS.rand() < 0.5: p = p.transpose(Image.FLIP_LEFT_RIGHT)
        if RS.rand() < 0.5: p = p.rotate(180)
        m = Image.new("L", p.size, 0)
        ImageDraw.Draw(m).rectangle([6, 6, p.size[0] - 7, p.size[1] - 7], fill=255)
        m = m.filter(ImageFilter.GaussianBlur(5))
        out.paste(p, (RS.randint(-20, w - 20), RS.randint(-20, h - 20)), m)
    return Image.fromarray(np.clip(np.array(out).astype(np.float32) * 0.82, 0, 255).astype(np.uint8))

JACKET_TEX = tile_jacket(W + 80, H + 80).crop((0, 0, W, H))
TIE_TEX = Image.fromarray(np.clip(np.array(JACKET_TEX).astype(np.float32) * np.array([0.75, 1.0, 0.8]), 0, 255).astype(np.uint8))

def shade_mask(m, depth=7, strength=0.45):
    a = np.array(m.filter(ImageFilter.GaussianBlur(depth))).astype(np.float32) / 255.0
    return 1.0 - strength * (1.0 - a)

def paste_tex(canvas, mask, tex, shade=True, strength=0.45):
    mask = mask.filter(ImageFilter.GaussianBlur(0.6))
    t = np.array(tex.convert("RGB")).astype(np.float32)
    if shade:
        t = t * (1.0 - strength * (1.0 - shade_mask(mask, strength=1.0)))[..., None] if False else t * shade_mask(mask, strength=strength)[..., None]
    t = Image.fromarray(np.clip(t, 0, 255).astype(np.uint8)).convert("RGBA")
    t.putalpha(mask)
    canvas.alpha_composite(t)

def poly_mask(points, ss=3):
    m = Image.new("L", (W * ss, H * ss), 0)
    ImageDraw.Draw(m).polygon([(x * ss, y * ss) for x, y in points], fill=255)
    return m.resize((W, H), Image.LANCZOS)

def limb_mask(points, width, ss=3):
    m = Image.new("L", (W * ss, H * ss), 0)
    d = ImageDraw.Draw(m)
    pts = [(x * ss, y * ss) for x, y in points]
    d.line(pts, fill=255, width=int(width * ss), joint="curve")
    r = width * ss / 2
    for x, y in (pts[0], pts[-1]):
        d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    return m.resize((W, H), Image.LANCZOS)

def flat(color): return Image.new("RGB", (W, H), color)

def hand(canvas, x, y, r=14):
    m = Image.new("L", (W * 3, H * 3), 0)
    ImageDraw.Draw(m).ellipse([(x - r) * 3, (y - r * 1.25) * 3, (x + r) * 3, (y + r * 1.25) * 3], fill=255)
    paste_tex(canvas, m.resize((W, H), Image.LANCZOS), flat(SKIN))

def trousers(canvas, pts, width):
    paste_tex(canvas, limb_mask(pts, width), flat((26, 24, 32)))

def shoe(canvas, x, y, w=46, h=22):
    m = Image.new("L", (W * 3, H * 3), 0)
    ImageDraw.Draw(m).rounded_rectangle([(x - w / 2) * 3, (y - h / 2) * 3, (x + w / 2) * 3, (y + h / 2) * 3], radius=9 * 3, fill=255)
    paste_tex(canvas, m.resize((W, H), Image.LANCZOS), flat((20, 15, 14)))

def sleeve(canvas, pts, width=38):
    paste_tex(canvas, limb_mask(pts, width), JACKET_TEX)

# ------------------------------------------------------------ torso + collar
def torso(canvas, nx, ny, bottom, sh_w=230, wa_w=176):
    top = ny - 14
    pts = [(nx - 30, top), (nx - sh_w / 2 + 16, top + 12), (nx - sh_w / 2, top + 34), (nx - wa_w / 2 - 4, bottom),
           (nx + wa_w / 2 + 4, bottom), (nx + sh_w / 2, top + 34), (nx + sh_w / 2 - 16, top + 12), (nx + 30, top)]
    paste_tex(canvas, poly_mask(pts), JACKET_TEX)
    # open front of the jacket: shirt V, white on the left, light blue on the right
    vy = ny + 100
    paste_tex(canvas, poly_mask([(nx - 38, top + 2), (nx, top + 2), (nx, vy), (nx - 6, vy)]), flat((236, 230, 218)), strength=0.25)
    paste_tex(canvas, poly_mask([(nx, top + 2), (nx + 38, top + 2), (nx + 8, vy), (nx, vy)]), flat((150, 190, 228)), strength=0.25)
    # leaf tie
    knot = ny + 8
    tie = [(nx - 11, knot), (nx + 11, knot), (nx + 20, knot + 40), (nx + 17, bottom - 36), (nx + 2, bottom - 20), (nx - 14, bottom - 36), (nx - 20, knot + 40)]
    paste_tex(canvas, poly_mask(tie), TIE_TEX)

def collar(canvas, nx, ny):
    """Collar flaps drawn OVER the neck."""
    paste_tex(canvas, poly_mask([(nx - 44, ny - 34), (nx - 6, ny - 18), (nx + 2, ny + 22), (nx - 50, ny + 6)]), flat((240, 235, 224)), strength=0.3)
    paste_tex(canvas, poly_mask([(nx + 44, ny - 34), (nx + 6, ny - 18), (nx - 2, ny + 22), (nx + 50, ny + 6)]), flat((152, 192, 230)), strength=0.3)

def put_head(canvas, head_info, nx, ny, angle=0.0):
    """Place the head so its neck-bottom centre sits at (nx, ny)."""
    head, (hx, hy) = head_info
    s = HS / SS
    h2 = head.resize((max(1, int(head.size[0] * s)), max(1, int(head.size[1] * s))), Image.LANCZOS)
    px, py = hx * s, hy * s
    if angle:
        # rotate about the neck pivot
        pad = 80
        big = Image.new("RGBA", (h2.size[0] + 2 * pad, h2.size[1] + 2 * pad), (0, 0, 0, 0))
        big.alpha_composite(h2, (pad, pad))
        big = big.rotate(angle, center=(px + pad, py + pad), resample=Image.BICUBIC)
        canvas.alpha_composite(big, (int(nx - px - pad), int(ny - py - pad)))
    else:
        canvas.alpha_composite(h2, (int(nx - px), int(ny - py)))

def new(): return Image.new("RGBA", (W, H), (0, 0, 0, 0))

HEAD = photo_head(False)
HEAD_SUB = photo_head(True)

# ------------------------------------------------------------ poses
def standing(walk=0, attack=False):
    c = new()
    nx, ny = 180, 238 + (3 if walk else 0)
    off = {0: (0, 0), 1: (16, -16), -1: (-16, 16)}[walk]
    for side, o in ((-1, off[0]), (1, off[1])):
        x = 180 + side * 30
        trousers(c, [(x, 395), (x + side * 2, 500), (x + o * 0.4, 588)], 46)
        shoe(c, x + o * 0.5 + side * 4, 617)
    ny_sh = ny + 22
    if attack:
        sleeve(c, [(88, ny_sh), (66, ny_sh - 36), (90, ny_sh - 84)]); hand(c, 92, ny_sh - 100)
        sleeve(c, [(272, ny_sh), (294, ny_sh - 36), (270, ny_sh - 84)]); hand(c, 268, ny_sh - 100)
    else:
        a = {0: (0, 0), 1: (-14, 14), -1: (14, -14)}[walk]
        sleeve(c, [(84, ny_sh), (78 + a[0], ny_sh + 84), (80 + a[0] * 1.4, ny_sh + 150)]); hand(c, 80 + a[0] * 1.4, ny_sh + 167)
        sleeve(c, [(276, ny_sh), (282 + a[1], ny_sh + 84), (280 + a[1] * 1.4, ny_sh + 150)]); hand(c, 280 + a[1] * 1.4, ny_sh + 167)
    torso(c, nx, ny, 405)
    tilt = 4 if walk == 1 else -4 if walk == -1 else 0
    put_head(c, HEAD, nx, ny, angle=(-6 if attack else tilt))
    collar(c, nx, ny)
    return c

def sitting():
    c = new()
    nx, ny = 180, 440
    # soft ground shadow
    sh_ = Image.new("L", (W * 2, H * 2), 0)
    ImageDraw.Draw(sh_).ellipse([14 * 2, 590 * 2, 346 * 2, 646 * 2], fill=130)
    sh_ = sh_.resize((W, H), Image.LANCZOS).filter(ImageFilter.GaussianBlur(5))
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 255)); shadow.putalpha(sh_)
    c.alpha_composite(shadow)
    # arms slumped down to the ground
    sleeve(c, [(nx - 100, ny + 22), (nx - 118, ny + 70), (nx - 114, ny + 118)]); hand(c, nx - 113, ny + 134)
    sleeve(c, [(nx + 100, ny + 22), (nx + 118, ny + 70), (nx + 114, ny + 118)]); hand(c, nx + 113, ny + 134)
    torso(c, nx, ny, ny + 120, sh_w=224, wa_w=196)
    put_head(c, HEAD_SUB, nx, ny, angle=14)
    collar(c, nx, ny)
    # legs splayed toward the viewer, drawn in front of the torso
    for side in (-1, 1):
        trousers(c, [(180 + side * 32, 548), (180 + side * 80, 592), (180 + side * 112, 614)], 54)
        shoe(c, 180 + side * 134, 626, w=58, h=28)
    return c

def save(img, name):
    img.save(os.path.join(OUT, name))

save(standing(0), "idle.png")
save(standing(1), "walk_a.png")
save(standing(-1), "walk_b.png")
save(standing(0, attack=True), "attack.png")
save(sitting(), "subdued.png")
print("Guard sprites written to", OUT)
