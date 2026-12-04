#!/usr/bin/env python3
"""Paints the app's map of the Second Age (original artwork, not a copy of any published map).
Coordinates are the app's 1000 x 700 space; the picture is drawn at 3x.
Run: python3 tools/make_map.py  -> Data/Pictures/map.jpg"""
import math, random, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops

S = 3
W, H = 1000 * S, 700 * S
rng = random.Random(7)
np.random.seed(7)
OUT = os.path.join(os.path.dirname(__file__), "..", "Data", "Pictures", "map.jpg")
FONT = "/System/Library/Fonts/Supplemental/Baskerville.ttc"


def P(x, y):
    return (x * S, y * S)


def noise(scale, octaves=4):
    """Smooth value noise in 0..1 at the picture size."""
    acc = np.zeros((H, W), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        g = max(2, int(W / scale * (2 ** o)))
        gh = max(2, int(g * H / W))
        small = Image.fromarray((np.random.rand(gh, g) * 255).astype(np.uint8))
        big = np.asarray(small.resize((W, H), Image.BICUBIC), np.float32) / 255
        acc += big * amp
        tot += amp
        amp *= 0.5
    return acc / tot


def poly_mask(polys, blur=0):
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    for pts in polys:
        d.polygon([P(*p) for p in pts], fill=255)
    if blur:
        m = m.filter(ImageFilter.GaussianBlur(blur))
    return np.asarray(m, np.float32) / 255


def ellipse_mask(cx, cy, rx, ry, blur=0):
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).ellipse([P(cx - rx, cy - ry), P(cx + rx, cy + ry)], fill=255)
    if blur:
        m = m.filter(ImageFilter.GaussianBlur(blur))
    return np.asarray(m, np.float32) / 255


def organic(mask_soft, rough, amount=0.32):
    return (mask_soft + (rough - 0.5) * amount) > 0.5


# ---------------- land shapes ----------------
continent = [(272, 0), (1000, 0), (1000, 700), (598, 700), (606, 664), (622, 648), (604, 622), (596, 600), (575, 596),
             (548, 602), (520, 596), (494, 578), (462, 552), (430, 520), (402, 490), (378, 455), (356, 414), (340, 368),
             (332, 318), (326, 278), (318, 252), (300, 236), (290, 214), (300, 190), (290, 160), (296, 120), (282, 80)]
gulf_lhun = [(280, 214), (316, 220), (344, 226), (366, 236), (352, 250), (318, 246), (284, 244)]
valinor = [(0, 170), (48, 176), (70, 220), (62, 262), (82, 300), (70, 350), (84, 400), (66, 450), (52, 500), (0, 510)]
numenor = []
for i in range(10):
    a = i * math.pi / 5 - math.pi / 2
    r = 62 if i % 2 == 0 else 30
    numenor.append((170 + math.cos(a) * r * 1.05, 432 + math.sin(a) * r))
eressea = [(108, 268), (124, 258), (132, 272), (118, 286)]
sea_of_rhun = (935, 205, 42, 30)
bay_belfalas_cut = [(515, 600), (590, 602), (600, 640), (560, 660), (520, 640)]

rough = noise(60, 5) * 0.6 + noise(18, 3) * 0.4
cont_soft = poly_mask([continent], blur=14)
land = organic(cont_soft, rough, 0.75)
cut = organic(poly_mask([gulf_lhun], blur=10), rough, 0.25)
land &= ~cut
land |= organic(poly_mask([valinor], blur=12), rough)
land |= organic(poly_mask([numenor], blur=8), rough, 0.25)
land |= organic(poly_mask([eressea], blur=5), rough, 0.2)
rhun = organic(ellipse_mask(*sea_of_rhun, blur=12), rough, 0.3)
land &= ~rhun
water = ~land

# ---------------- colours ----------------
paper = np.array([228, 206, 160], np.float32)
grain = noise(30, 3)
fine = np.random.rand(H, W).astype(np.float32)
img = np.zeros((H, W, 3), np.float32)
img[:] = paper
img *= (0.9 + 0.12 * grain)[..., None]
img *= (0.97 + 0.03 * fine)[..., None]

def tint(mask, col, strength):
    m = mask.astype(np.float32) * strength
    img[:] = img * (1 - m[..., None]) + np.array(col, np.float32) * m[..., None]

# sea: deep blue-grey wash, darker away from the coast
far = np.asarray(Image.fromarray((land * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(70)), np.float32) / 255
depth = np.clip(1 - far * 3, 0, 1)
seacol = np.array([190, 154, 104], np.float32)[None, None] * (1 - depth[..., None]) + np.array([146, 108, 68], np.float32)[None, None] * depth[..., None]
wm = water.astype(np.float32)[..., None] * 0.92
img[:] = img * (1 - wm) + seacol * wm
waves = noise(12, 2)
img[:] *= (1 - water.astype(np.float32) * (waves - 0.5) * 0.12)[..., None]
# regional land colours, soft-edged
def soft_tint(maskpolys, col, strength, blur=40, ell=None):
    if ell:
        m = ellipse_mask(*ell, blur=blur)
    else:
        m = poly_mask(maskpolys, blur=blur)
    m = m * land
    img[:] = img * (1 - (m * strength)[..., None]) + np.array(col, np.float32) * (m * strength)[..., None]

soft_tint([[(272, 0), (1000, 0), (1000, 85), (272, 95)]], (236, 240, 242), 0.65, 50)          # Forodwaith ice
soft_tint([[(560, 640), (1000, 600), (1000, 700), (560, 700)]], (222, 190, 132), 0.55, 50)    # Harad sand
soft_tint(None, (120, 96, 82), 0.55, 30, ell=(765, 530, 70, 68))                                # Mordor ash
soft_tint(None, (176, 150, 110), 0.35, 40, ell=(630, 515, 60, 45))                              # Southlands
soft_tint(None, (150, 170, 120), 0.45, 30, ell=(170, 432, 70, 66))                              # Númenor green
soft_tint([valinor], (240, 232, 205), 0.6, 20)                                                  # Valinor light
soft_tint(None, (150, 168, 112), 0.25, 60, ell=(420, 300, 120, 140))                            # Eriador
soft_tint(None, (190, 168, 128), 0.35, 50, ell=(860, 360, 120, 140))                            # Rhûn steppe

# Mount Doom glow
glow = ellipse_mask(770, 540, 26, 26, blur=60)
img[:] = img * (1 - (glow * 0.55)[..., None]) + np.array([200, 70, 30], np.float32) * (glow * 0.55)[..., None]

# leather grain: pebbled cells + creases + stains
peb = noise(5, 2) * 0.5 + noise(9, 2) * 0.5
img *= (0.88 + 0.26 * peb)[..., None]
crease = np.abs(noise(70, 3) - 0.5)
img *= (1 - 0.10 * np.clip(1 - crease * 16, 0, 1))[..., None]
stain = noise(260, 3)
img *= (0.93 + 0.14 * stain)[..., None]
img[..., 2] *= 0.96

base = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
d = ImageDraw.Draw(base, "RGBA")
INK = (44, 30, 20, 255)

# ---------------- coast ink + ripples ----------------
land_img = Image.fromarray((land * 255).astype(np.uint8))
edge = ImageChops.difference(land_img.filter(ImageFilter.MaxFilter(5)), land_img.filter(ImageFilter.MinFilter(3)))
ink = Image.new("RGBA", (W, H), INK)
base.paste(ink, (0, 0), edge.point(lambda v: 230 if v > 0 else 0))
for r, a, wd in ((13, 215, 3), (24, 120, 3), (38, 60, 3)):
    grown = land_img.filter(ImageFilter.MaxFilter(2 * r + 1))
    ring = ImageChops.difference(grown.filter(ImageFilter.MaxFilter(wd)), grown)
    base.paste(Image.new("RGBA", (W, H), (52, 34, 20, 255)), (0, 0), ring.point(lambda v, a=a: a if v > 0 else 0))
# small hatching strokes between the two coast lines
g1 = land_img.filter(ImageFilter.MaxFilter(27))
ring1 = np.asarray(ImageChops.difference(g1.filter(ImageFilter.MaxFilter(3)), g1)) > 0
ys, xs = np.nonzero(ring1[::9, ::9])
hd = ImageDraw.Draw(base, "RGBA")
for yy_, xx_ in zip(ys, xs):
    x_, y_ = xx_ * 9, yy_ * 9
    if rng.random() < 0.5:
        hd.line([(x_ - 4, y_ - 4), (x_ + 4, y_ + 6)], fill=(52, 34, 20, 150), width=2)
d = ImageDraw.Draw(base, "RGBA")

# ---------------- rivers ----------------
def river(pts, w0, w1):
    pts = [P(*p) for p in pts]
    fine_pts = []
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        for t in range(12):
            u = t / 12
            jx = rng.uniform(-4, 4)
            fine_pts.append((x0 + (x1 - x0) * u + jx, y0 + (y1 - y0) * u))
    fine_pts.append(pts[-1])
    n = len(fine_pts)
    for i in range(n - 1):
        w = w0 + (w1 - w0) * i / n
        d.line([fine_pts[i], fine_pts[i + 1]], fill=(58, 62, 74, 230), width=int(w))

river([(600, 95), (592, 160), (598, 230), (588, 300), (594, 360), (588, 420), (600, 480), (606, 540), (604, 575), (590, 600)], 4, 11)  # Anduin
river([(470, 250), (440, 300), (420, 360), (395, 420), (378, 452)], 3, 6)                                                       # Gwathló
river([(820, 300), (870, 260), (905, 225)], 3, 6)                                                                              # Running river east
river([(330, 150), (322, 200), (318, 236)], 3, 5)                                                                              # Lhûn

# ---------------- forests ----------------
def forest(cx, cy, rx, ry, n, col=(66, 94, 52)):
    trees = []
    for _ in range(n):
        a = rng.uniform(0, 2 * math.pi)
        r = math.sqrt(rng.random())
        trees.append((cx + math.cos(a) * rx * r, cy + math.sin(a) * ry * r))
    for (x, y) in sorted(trees, key=lambda t: t[1]):
        X, Y = P(x, y)
        s = rng.uniform(7, 11)
        d.line([(X, Y), (X, Y + s * 1.2)], fill=INK, width=3)
        d.ellipse([X - s, Y - s * 1.3, X + s, Y + s * 0.5], fill=col + (255,), outline=INK, width=3)
        d.ellipse([X - s * 0.5, Y - s * 1.1, X, Y - s * 0.4], fill=(110, 140, 80, 200))

forest(620, 240, 50, 80, 260)            # Greenwood
forest(580, 300, 22, 18, 50, (176, 150, 60))  # Lothlórien, golden
forest(800, 262, 30, 22, 60, (80, 110, 70))   # Old forest of the East
forest(330, 205, 18, 26, 40, (92, 120, 70))   # Forlindon woods
forest(170, 425, 16, 12, 22, (92, 130, 70))   # Númenor woods

# ---------------- hills and grass ----------------
def free(x, y):
    X, Y = int(x * S), int(y * S)
    return 0 <= X < W and 0 <= Y < H and land[Y, X]
busy = [(620, 240, 70, 95), (580, 300, 30, 25), (800, 262, 40, 30), (765, 530, 80, 85), (518, 290, 22, 210), (312, 220, 20, 120), (520, 35, 220, 25)]
def clear(x, y):
    return all(((x - a) / b) ** 2 + ((y - c) / e) ** 2 > 1 for a, c, b, e in busy)
for _ in range(900):
    x, y = rng.uniform(300, 990), rng.uniform(90, 690)
    if not (free(x, y) and clear(x, y)):
        continue
    X, Y = P(x, y)
    if rng.random() < 0.35:
        r = rng.uniform(9, 16)
        d.arc([X - r, Y - r * 0.7, X + r, Y + r * 0.7], 200, 340, fill=(110, 88, 60, 200), width=3)
    else:
        for k in (-5, 0, 5):
            d.line([(X + k, Y), (X + k * 1.4, Y - 8 - abs(k))], fill=(120, 110, 70, 150), width=2)

# ---------------- mountains ----------------
peaks = []
def ridge(pts, step, size, snow=False, dark=False):
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        L = math.hypot(x1 - x0, y1 - y0)
        k = max(1, int(L / step))
        for i in range(k):
            u = i / k
            peaks.append((x0 + (x1 - x0) * u + rng.uniform(-4, 4), y0 + (y1 - y0) * u + rng.uniform(-3, 3), size * rng.uniform(0.75, 1.25), snow, dark))

ridge([(522, 95), (516, 160), (522, 230), (514, 300), (520, 360), (512, 430), (500, 480)], 9, 15, snow=True)   # Misty Mountains
ridge([(306, 110), (316, 150), (310, 200), (314, 280), (320, 330)], 10, 12, snow=True)                        # Blue Mountains
ridge([(700, 458), (740, 452), (780, 455), (830, 462)], 9, 13, dark=True)                                     # Ash Mountains (north wall)
ridge([(698, 462), (702, 500), (700, 545), (706, 595)], 9, 13, dark=True)                                     # Mountains of Shadow (west wall)
ridge([(706, 600), (760, 606), (820, 598)], 10, 12, dark=True)                                                # south wall
ridge([(430, 30), (520, 40), (620, 30), (720, 40)], 14, 11, snow=True)                                        # far northern heights
ridge([(880, 470), (910, 440)], 10, 10)                                                                       # Rhûn hills

for (x, y, s, snow, dark) in sorted(peaks, key=lambda p: p[1]):
    X, Y = P(x, y)
    s *= 2.2
    left, top, right = (X - s, Y + s * 0.4), (X + rng.uniform(-2, 2), Y - s), (X + s, Y + s * 0.4)
    body = (120, 98, 86) if dark else (196, 178, 148)
    shade = (74, 58, 52) if dark else (150, 130, 104)
    d.polygon([left, top, right], fill=body + (255,))
    d.polygon([top, right, (X + s * 0.15, Y + s * 0.4)], fill=shade + (255,))
    if snow:
        d.polygon([(top[0] - s * 0.3, top[1] + s * 0.42), top, (top[0] + s * 0.3, top[1] + s * 0.42)], fill=(250, 250, 246, 255))
    d.line([left, top, right], fill=INK, width=3, joint="curve")

# Mount Doom volcano
X, Y = P(770, 540)
d.polygon([(X - 34, Y + 22), (X - 8, Y - 24), (X + 8, Y - 24), (X + 34, Y + 22)], fill=(70, 50, 44, 255), outline=INK)
d.line([(X - 6, Y - 22), (X - 2, Y + 8)], fill=(235, 110, 40, 255), width=4)
d.line([(X + 6, Y - 22), (X + 12, Y + 4)], fill=(235, 110, 40, 255), width=3)
# Barad-dûr tower
X, Y = P(745, 500)
d.polygon([(X - 10, Y + 22), (X - 5, Y - 30), (X + 5, Y - 30), (X + 10, Y + 22)], fill=(40, 30, 28, 255))
d.polygon([(X - 8, Y - 30), (X, Y - 44), (X + 8, Y - 30)], fill=(40, 30, 28, 255))
# Two lamps / Armenelos star on Númenor (meneltarma peak)
X, Y = P(178, 428)
d.polygon([(X - 14, Y + 8), (X, Y - 18), (X + 14, Y + 8)], fill=(196, 178, 148, 255), outline=INK)

# ---------------- labels ----------------
def label(text, x, y, size, col=(40, 26, 16), italic=False, spacing=0.0, angle=0):
    f = ImageFont.truetype(FONT, size * S // 3, index=2 if italic else 4)
    if spacing:
        text = (" " * int(spacing)).join(text)
    tw = d.textlength(text, font=f)
    layer = Image.new("RGBA", (int(tw) + 40, int(size * S // 3 * 1.6) + 20), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ld.text((20, 10), text, font=f, fill=col + (245,), stroke_width=1, stroke_fill=col + (245,))
    if angle:
        layer = layer.rotate(angle, expand=True, resample=Image.BICUBIC)
    X, Y = P(x, y)
    base.alpha_composite(layer, (int(X - layer.width / 2), int(Y - layer.height / 2))) if base.mode == "RGBA" else base.paste(layer, (int(X - layer.width / 2), int(Y - layer.height / 2)), layer)

for t, x, y, s in [("ERIADOR", 405, 330, 60), ("RHOVANION", 790, 150, 56), ("RHÛN", 880, 330, 60), ("HARAD", 780, 670, 60),
                   ("FORODWAITH", 520, 62, 54), ("MORDOR", 790, 575, 50), ("LINDON", 342, 290, 40), ("NÚMENOR", 172, 512, 46),
                   ("VALINOR", 34, 545, 40)]:
    if t == "VALINOR":
        label(t, 30, 340, s, spacing=1, angle=90); continue
    label(t, x, y, s, spacing=1)
for t, x, y, s, a in [("Belegaer · the Great Sea", 170, 150, 60, 0), ("Sundering Seas", 110, 360, 44, 80), ("Bay of Belfalas", 520, 640, 42, 0),
                      ("Sea of Rhûn", 935, 205, 34, 0), ("Anduin", 615, 440, 30, -80), ("Misty Mountains", 545, 200, 28, -84),
                      ("Ered Luin", 288, 300, 26, 88), ("the Southlands", 640, 540, 30, 0), ("Greenwood the Great", 720, 330, 30, 0),
                      ("Ered Lithui", 765, 445, 24, 0), ("Ephel Dúath", 688, 530, 24, 88)]:
    label(t, x, y, s, col=(236, 218, 176) if "Sea" in t or "Bay" in t or "Belegaer" in t else (40, 26, 16), italic=True, angle=a)

# ---------------- compass rose ----------------
cx, cy = P(70, 640)
R = 74
d.ellipse([cx - R * 0.95, cy - R * 0.95, cx + R * 0.95, cy + R * 0.95], outline=INK, width=3)
d.ellipse([cx - R * 0.88, cy - R * 0.88, cx + R * 0.88, cy + R * 0.88], outline=(44, 30, 20, 160), width=2)
for i in range(16):
    a = i * math.pi / 8 - math.pi / 2
    r = R if i % 4 == 0 else (R * 0.62 if i % 2 == 0 else R * 0.4)
    w = 0.22 if i % 4 == 0 else 0.3
    tip = (cx + math.cos(a) * r, cy + math.sin(a) * r)
    l = (cx + math.cos(a - w) * 16, cy + math.sin(a - w) * 16)
    rr = (cx + math.cos(a + w) * 16, cy + math.sin(a + w) * 16)
    d.polygon([l, tip, (cx, cy)], fill=(236, 214, 164, 255), outline=INK)
    d.polygon([rr, tip, (cx, cy)], fill=(70, 46, 28, 255), outline=INK)
d.ellipse([cx - 6, cy - 6, cx + 6, cy + 6], fill=INK)
f = ImageFont.truetype(FONT, 40, index=4)
for ch, a in (("N", -90), ("E", 0), ("S", 90), ("W", 180)):
    ax = cx + math.cos(math.radians(a)) * (R + 28)
    ay = cy + math.sin(math.radians(a)) * (R + 28)
    d.text((ax, ay), ch, font=f, fill=INK, anchor="mm")

# ---------------- burnt edges, vignette, stitched border ----------------
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
v = ((xx / W - 0.5) ** 2 + (yy / H - 0.5) ** 2) ** 0.5
vig = np.clip((v - 0.30) * 1.5, 0, 1)
edged = np.minimum(np.minimum(xx, W - xx), np.minimum(yy, H - yy))
wob = noise(40, 3) * 60
burn = np.clip(1 - (edged - 6) / (95 + wob), 0, 1) ** 1.6
arr = np.asarray(base.convert("RGB"), np.float32)
arr *= (1 - 0.40 * vig)[..., None]
arr *= (1 - 0.80 * burn)[..., None]
arr[..., 0] += burn * 18   # warm scorched rim
base = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
d = ImageDraw.Draw(base, "RGBA")
THREAD = (226, 196, 128, 255)
SHADOW = (30, 18, 10, 200)
m = 52
def stitch_line(p0, p1, dash=26, gap=16):
    (x0, y0), (x1, y1) = p0, p1
    L = math.hypot(x1 - x0, y1 - y0)
    ux, uy = (x1 - x0) / L, (y1 - y0) / L
    t = 0
    while t < L:
        e = min(t + dash, L)
        a, b = (x0 + ux * t, y0 + uy * t), (x0 + ux * e, y0 + uy * e)
        d.line([(a[0] + 2, a[1] + 3), (b[0] + 2, b[1] + 3)], fill=SHADOW, width=7)
        d.line([a, b], fill=THREAD, width=6)
        # small cross marks where the thread dives into the leather
        for q in (a, b):
            d.line([(q[0] - uy * 7, q[1] + ux * 7), (q[0] + uy * 7, q[1] - ux * 7)], fill=(44, 30, 20, 190), width=3)
        t += dash + gap
d.rectangle([m - 14, m - 14, W - m + 14, H - m + 14], outline=(40, 26, 16, 230), width=4)
stitch_line((m, m), (W - m, m)); stitch_line((W - m, m), (W - m, H - m))
stitch_line((W - m, H - m), (m, H - m)); stitch_line((m, H - m), (m, m))

os.makedirs(os.path.dirname(OUT), exist_ok=True)
base.save(OUT, quality=82)
print("wrote", OUT, base.size)
