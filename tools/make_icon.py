# Draws the app icon: flat calm gold-bronze, a white hand-drawn ring with a small star above it. Opaque RGB, 1024 px.
import math, random
from PIL import Image, ImageDraw
random.seed(11)
S = 4096; img = Image.new("RGB", (S, S), (170, 124, 48)); d = ImageDraw.Draw(img)
def stroke(pts, w):
    for a, b in zip(pts, pts[1:]): d.line([a, b], fill="white", width=w)
    for p in pts: d.ellipse([p[0]-w/2, p[1]-w/2, p[0]+w/2, p[1]+w/2], fill="white")
def wob(pts, amp): return [(x + random.uniform(-amp, amp), y + random.uniform(-amp, amp)) for x, y in pts]
n = 140
ring = [(2048 + 900 * math.cos(2*math.pi*i/n), 2350 + 900 * math.sin(2*math.pi*i/n)) for i in range(n + 1)]
stroke(wob(ring, 7), 190)
inner = [(2048 + 640 * math.cos(2*math.pi*i/n), 2350 + 640 * math.sin(2*math.pi*i/n)) for i in range(n + 1)]
stroke(wob(inner, 6), 70)
# star above
cx, cy = 2048, 800
star = []
for i in range(11):
    a = -math.pi/2 + i * math.pi/5; r = 330 if i % 2 == 0 else 130
    star.append((cx + r*math.cos(a), cy + r*math.sin(a)))
stroke(wob(star, 6), 110)
img.resize((1024, 1024), Image.LANCZOS).save("App/Resources/Assets.xcassets/AppIcon.appiconset/icon-1024.png")
