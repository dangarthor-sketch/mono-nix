#!/usr/bin/env python3
"""Wallpaper 'contours': hairline topographic lines on near-black.

Grey contour lines over a smooth terrain; toward the upper right the terrain
rises into a peak whose lines catch a soft Nix-blue light. The left third
stays calm (fewer, fainter lines) so desktop widgets can sit there.

usage: gen_contours.py [out.png]   (default dotfiles/wallpapers/contours-3840x2160.jpg)
"""
import os, sys
import numpy as np
from PIL import Image, ImageFilter

W, H = 3840, 2160
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(
    os.path.dirname(__file__), "..", "dotfiles", "wallpapers", "contours-3840x2160.jpg")
rng = np.random.default_rng(1729)
NIX = np.array([0x7E, 0xBA, 0xE4], np.float32) / 255

yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
u, v = xx / W, yy / H


def noise(gw, gh, seed):
    """Smooth value noise: random grid upsampled bicubically."""
    g = np.random.default_rng(seed).standard_normal((gh, gw)).astype(np.float32)
    return np.asarray(Image.fromarray(g, "F").resize((W, H), Image.BICUBIC))


def peak(cx, cy, sx, sy, a):
    return a * np.exp(-(((u - cx) / sx) ** 2 + ((v - cy) / sy) ** 2))


# terrain: a main peak upper right, a shoulder lower centre, gentle noise
f = (peak(0.80, 0.30, 0.24, 0.34, 1.00)
     + peak(0.93, 0.78, 0.16, 0.22, 0.45)
     + peak(0.52, 0.95, 0.22, 0.18, 0.30)
     + 0.16 * noise(7, 5, 3) + 0.06 * noise(16, 10, 11))

LEVELS = 30
t = f * LEVELS
gy, gx = np.gradient(t)
grad = np.sqrt(gx * gx + gy * gy) + 1e-6
dist = np.abs(t - np.round(t)) / grad             # distance to nearest line, px
line = np.clip(1.15 - dist / 1.25, 0, 1)            # ~2.4 px hairline at 4K (1.2 px on 1080p)

# every fifth line is an "index contour": a touch brighter
idx = (np.round(t).astype(np.int32) % 5 == 0)
weight = np.where(idx, 1.0, 0.55)

# calm zone on the left + fade toward the bottom edge (taskbar)
calm = np.clip((u - 0.10) / 0.45, 0, 1) ** 1.4
calm = 0.18 + 0.82 * calm
calm *= 1 - 0.35 * np.clip((v - 0.85) / 0.15, 0, 1)

# light: a soft bloom around the peak
light = np.exp(-(((u - 0.80) / 0.30) ** 2 + ((v - 0.28) / 0.42) ** 2))
high = np.clip((f - 0.55) / 0.5, 0, 1)              # lines near the summit glow more

# background: near-black charcoal, a whisper of blue near the light
bg = 0.032 + 0.020 * light
img = np.repeat(bg[..., None], 3, axis=2) * np.array([0.96, 0.99, 1.06], np.float32)
img += (0.020 * light)[..., None] * NIX

grey = line * weight * calm * (0.13 + 0.10 * light)
blue = line * weight * high * light * 0.85

# bloom: the blue lines glow softly (blurred at quarter size)
small = Image.fromarray((np.clip(blue, 0, 1) * 255).astype(np.uint8), "L").resize((W // 4, H // 4), Image.BILINEAR)
glow = np.asarray(small.filter(ImageFilter.GaussianBlur(10)).resize((W, H), Image.BICUBIC), np.float32) / 255
img += (1.6 * glow)[..., None] * NIX
img += grey[..., None] * np.array([0.92, 0.94, 1.0], np.float32)
img += blue[..., None] * NIX

# vignette + fine grain (avoids banding in the dark gradients)
r = np.sqrt(((u - 0.55) / 0.85) ** 2 + ((v - 0.45) / 0.80) ** 2)
img *= (1 - 0.35 * np.clip(r - 0.35, 0, 1))[..., None]
img += rng.normal(0, 0.0045, (H, W, 1)).astype(np.float32)

out = (np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)
Image.fromarray(out, "RGB").save(OUT, optimize=True)
print(os.path.abspath(OUT))
