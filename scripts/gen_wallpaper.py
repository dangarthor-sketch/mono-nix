#!/usr/bin/env python3
"""Procedural brutalist wallpaper: béton brut facade, hard light, one orange accent."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import os, sys

SS = 2                      # supersampling
W, H = 1920, 1080
w, h = W * SS, H * SS
rng = np.random.default_rng(1952)  # Unité d'Habitation
OUT = os.path.expanduser("~/.local/share/rice-brutal")

ACCENT = (255, 77, 0)
FONT = "/run/current-system/sw/share/fonts/truetype/NerdFonts/JetBrainsMono/JetBrainsMonoNerdFontMono-ExtraBold.ttf"
FONT_R = FONT.replace("ExtraBold", "Regular")


def find_font(path, fallback_glob="JetBrainsMono"):
    if os.path.exists(path):
        return path
    import subprocess
    out = subprocess.run(["fc-list", ":family=JetBrainsMono Nerd Font Mono", "file"],
                         capture_output=True, text=True).stdout.split("\n")
    want = "ExtraBold" if "ExtraBold" in path else "Regular"
    for line in out:
        if want in line and "Italic" not in line:
            return line.split(":")[0]
    return out[0].split(":")[0]


FONT, FONT_R = find_font(FONT), find_font(FONT_R)


def blur_noise(scale, sigma):
    small = rng.standard_normal((h // scale + 2, w // scale + 2)).astype(np.float32)
    img = Image.fromarray(((small - small.min()) / np.ptp(small) * 255).astype(np.uint8))
    img = img.filter(ImageFilter.GaussianBlur(sigma)).resize((w, h), Image.BICUBIC)
    a = np.asarray(img, np.float32) / 255.0
    return (a - a.mean()) / (a.std() + 1e-6)


# ---------------- concrete texture (luminance field) ----------------
fine = rng.standard_normal((h, w)).astype(np.float32)
mid = blur_noise(8, 2)
stain = blur_noise(64, 3)
# board-form shuttering: horizontal planks, each slightly different tone
plank_h = 46 * SS
rows = np.arange(h) // plank_h
plank_tone = rng.normal(0, 1, rows.max() + 2)[rows][:, None]
plank_seam = ((np.arange(h) % plank_h) < 2 * SS).astype(np.float32)[:, None]
grain = blur_noise(4, 1) * 0.5
# vertical rain streaks
streak_cols = rng.standard_normal(w).astype(np.float32)
streak = np.asarray(Image.fromarray(np.tile(((streak_cols - streak_cols.min()) / np.ptp(streak_cols) * 255)
                                            .astype(np.uint8), (8, 1))).resize((w, h)).filter(
    ImageFilter.GaussianBlur(3 * SS)), np.float32) / 255.0 - 0.5
streak *= np.clip(blur_noise(32, 2) * 0.6 + 0.4, 0, 1)

concrete = (0.0
            + fine * 0.035 + mid * 0.03 + stain * 0.04 + grain * 0.02
            + plank_tone * 0.018 - plank_seam * 0.06 + streak * 0.10)


def tone(base):
    """base luminance (0..1) + concrete variation -> array"""
    return np.clip(base + concrete, 0, 1)


# ---------------- layout: facade of cantilevered modules ----------------
# light from upper-left → shadows down-right
L = np.zeros((h, w), np.float32)          # luminance canvas
warm = np.zeros((h, w), np.float32)       # accent mask (lit windows)

sky = np.linspace(0.035, 0.075, h, dtype=np.float32)[:, None] * np.ones((1, w), np.float32)
L[:] = sky + fine * 0.006

mask_img = Image.new("L", (w, h), 0)


def rect_mask(x0, y0, x1, y1):
    m = Image.new("L", (w, h), 0)
    ImageDraw.Draw(m).rectangle([x0, y0, x1, y1], fill=255)
    return np.asarray(m, np.float32) / 255.0


def paint(m, val):
    global L
    L = L * (1 - m) + val * m


def shadow(m, dx, dy, strength, soft=2):
    sm = Image.fromarray((m * 255).astype(np.uint8))
    sm = sm.transform(sm.size, Image.AFFINE, (1, 0, -dx, 0, 1, -dy))
    sm = sm.filter(ImageFilter.GaussianBlur(soft * SS))
    s = np.asarray(sm, np.float32) / 255.0
    global L
    L = L * (1 - s * strength)


S = SS
# main tower block (right two-thirds)
bx0, bx1 = int(w * 0.36), int(w * 0.97)
by0, by1 = int(h * 0.10), h + 10

# massive slab silhouette shadow on sky
body = rect_mask(bx0, by0, bx1, by1)
shadow(body, 40 * S, 30 * S, 0.65, soft=10)
paint(body, tone(0.30))

# vertical fins (structural piers) — protruding
n_cols = 7
col_w = (bx1 - bx0) / n_cols
fin_w = int(14 * S)
n_rows = 9
row_h = (by1 - by0) / n_rows

# horizontal cantilevered floor slabs
for r in range(n_rows + 1):
    y = int(by0 + r * row_h)
    slab = rect_mask(bx0 - 18 * S, y - 9 * S, bx1 + 18 * S, y + 9 * S)
    shadow(slab, 10 * S, 16 * S, 0.55, soft=3)
    paint(slab, tone(0.42))
    # underside darker strip
    paint(rect_mask(bx0 - 18 * S, y + 5 * S, bx1 + 18 * S, y + 9 * S), tone(0.22))

lit = set()
for _ in range(5):
    lit.add((int(rng.integers(0, n_rows)), int(rng.integers(0, n_cols))))
lit.add((3, 4))  # guaranteed hero window

for r in range(n_rows):
    for c in range(n_cols):
        x0 = int(bx0 + c * col_w + fin_w + 10 * S)
        x1 = int(bx0 + (c + 1) * col_w - fin_w - 10 * S)
        y0 = int(by0 + r * row_h + 9 * S + 10 * S)
        y1 = int(by0 + (r + 1) * row_h - 9 * S - 6 * S)
        # deep recess
        rec = rect_mask(x0, y0, x1, y1)
        if (r, c) in lit:
            glow = np.linspace(1.0, 0.75, y1 - y0)[:, None]
            paint(rec, 0.0)
            warm[y0:y1, x0:x1] = glow
        else:
            paint(rec, tone(0.035))
            # faint window mullion
            mx = (x0 + x1) // 2
            paint(rect_mask(mx - 1 * S, y0, mx + 1 * S, y1), 0.07)
        # recess inner walls: top lit (light from top-left hits nothing), left wall lit, top wall dark shadow
        depth = int(16 * S)
        paint(rect_mask(x0, y0, x0 + depth // 2, y1), tone(0.20))  # left reveal (lit)
        paint(rect_mask(x0, y0, x1, y0 + depth), tone(0.06))       # top shadow band
        # shadow wedge inside recess (cast by top-left edge)
        wedge = Image.new("L", (w, h), 0)
        ImageDraw.Draw(wedge).polygon([(x0, y0), (x1, y0), (x1, y0 + depth * 2), (x0 + depth * 2, y1),
                                        (x0, y1)], fill=150)
        wm = np.asarray(wedge, np.float32) / 255.0 * rec * (0 if (r, c) in lit else 1)
        L = L * (1 - wm * 0.6)
        if (r, c) in lit:
            warm[y0:y0 + depth, x0:x1] *= 0.55

# piers on top of everything
for c in range(n_cols + 1):
    x = int(bx0 + c * col_w)
    pier = rect_mask(x - fin_w, by0 - 30 * S, x + fin_w, by1)
    shadow(pier, 22 * S, 0, 0.5, soft=4)
    paint(pier, tone(0.38))
    paint(rect_mask(x - fin_w, by0 - 30 * S, x - fin_w + 5 * S, by1), tone(0.50))  # lit edge

# rooftop mechanical box
roof = rect_mask(int(bx0 + col_w * 1.2), int(by0 - 120 * S), int(bx0 + col_w * 3.3), by0 - 30 * S)
shadow(roof, 30 * S, 20 * S, 0.5, soft=6)
paint(roof, tone(0.27))
paint(rect_mask(int(bx0 + col_w * 1.2), int(by0 - 120 * S), int(bx0 + col_w * 1.2) + 6 * S, by0 - 30 * S), tone(0.40))

# ---- foreground monolith on the left (pure mass, very dark) ----
mono = rect_mask(int(w * 0.07), int(h * 0.66), int(w * 0.21), h + 10)
shadow(mono, 60 * S, 20 * S, 0.7, soft=14)
paint(mono, tone(0.14))
paint(rect_mask(int(w * 0.07), int(h * 0.66), int(w * 0.07) + 8 * S, h + 10), tone(0.24))
# orange accent stripe cut into the monolith
warm[int(h * 0.66) + 40 * S:int(h * 0.66) + 52 * S, int(w * 0.07) + 8 * S:int(w * 0.21)] = 1.0

# ---- vignette + atmospheric darkening toward bottom ----
yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
vig = 1 - 0.55 * (((xx / w - 0.55) ** 2) * 1.2 + ((yy / h - 0.45) ** 2) * 1.6)
L *= np.clip(vig, 0.35, 1)
fog = np.clip((yy / h - 0.70) / 0.30, 0, 1) ** 2
L = L * (1 - fog * 0.55)

# ---- compose RGB: cool-neutral concrete + orange ----
L = np.clip(L, 0, 1)
rgb = np.stack([L * 1.00, L * 0.99, L * 0.965], -1)

acc = np.array(ACCENT, np.float32) / 255.0
rgb = rgb * (1 - warm[..., None]) + acc * warm[..., None]

# bloom from lit windows
bloom = Image.fromarray((warm * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(30 * S))
b = np.asarray(bloom, np.float32)[..., None] / 255.0
rgb = rgb + acc * b * 0.35

# film grain
rgb += rng.normal(0, 0.012, rgb.shape).astype(np.float32)
img = Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8), "RGB")

# ---- typography (brutalist poster layer) ----
d = ImageDraw.Draw(img)
fb = ImageFont.truetype(FONT, 150 * S)
fs = ImageFont.truetype(FONT_R, 15 * S)
fm = ImageFont.truetype(FONT, 22 * S)
tx, ty = int(w * 0.045), int(h * 0.12)
d.text((tx, ty), "BÉTON", font=fb, fill=(236, 232, 224))
d.text((tx, ty + 150 * S), "BRUT.", font=fb, fill=(236, 232, 224))
d.rectangle([tx, ty + 320 * S, tx + 70 * S, ty + 332 * S], fill=ACCENT)
d.text((tx + 90 * S, ty + 316 * S), "STRUCTURE / MASS / LIGHT", font=fm, fill=(170, 166, 158))
meta = ["N 48°47'  E 02°18'", "ELEV. 056.00 M", "REV. 26.11 — NIXOS"]
for i, t in enumerate(meta):
    d.text((tx, ty + 360 * S + i * 24 * S), t, font=fs, fill=(110, 107, 102))

# grid ticks along the top-right like a technical drawing
for i in range(0, 25):
    x = int(w * 0.36) + i * int((w * 0.61) / 24)
    d.line([(x, int(h * 0.08)), (x, int(h * 0.08) + (14 if i % 4 == 0 else 6) * S)],
           fill=(90, 88, 84), width=2 * S)
d.line([(int(w * 0.36), int(h * 0.08)), (int(w * 0.97), int(h * 0.08))], fill=(90, 88, 84), width=2 * S)
d.text((int(w * 0.97) - 120 * S, int(h * 0.08) + 18 * S), "1:500", font=fs, fill=(110, 107, 102))

os.makedirs(OUT, exist_ok=True)
img.resize((W, H), Image.LANCZOS).save(f"{OUT}/brutal-1920x1080.png", optimize=True)
img.save(f"{OUT}/brutal-3840x2160.png", optimize=True)
print("ok", OUT)
