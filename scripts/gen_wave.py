#!/usr/bin/env python3
"""Minimal wallpaper: a single black wave over dark charcoal."""
import numpy as np
from PIL import Image, ImageFilter
import os

W, H = 3840, 2160
OUT = os.path.expanduser("~/.local/share/rice-brutal")
rng = np.random.default_rng(7)

yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
u = xx / W

# background: soft charcoal, slightly lighter toward the upper right
bg = 0.085 + 0.035 * (1 - yy / H) * (0.4 + 0.6 * u)

# wave curve (smooth, asymmetric — one big swell)
curve = H * (0.62
             - 0.16 * np.sin(np.pi * (u * 1.15 - 0.10))
             + 0.045 * np.sin(2 * np.pi * (u * 1.0 + 0.15)))
d = yy - curve                     # >0 below the crest line

wave = np.clip(d / 3.0 + 0.5, 0, 1)                  # antialiased fill
body = 0.018 + 0.012 * np.clip(1 - d / (H * 0.35), 0, 1)   # near-black, faint depth near crest

# soft shadow cast above the wave onto the background
shadow = np.exp(-np.clip(-d, 0, None) / (H * 0.06)) * (d < 0)
bgs = bg * (1 - 0.45 * shadow)

# thin rim of light along the crest
rim = np.exp(-((d - 2) ** 2) / (2 * 2.2 ** 2)) * (0.25 + 0.35 * u)

L = bgs * (1 - wave) + body * wave + rim * 0.22
L += rng.normal(0, 0.006, L.shape).astype(np.float32)   # grain to avoid banding

img = Image.fromarray((np.clip(L, 0, 1) * 255).astype(np.uint8), "L").convert("RGB")
img.save(f"{OUT}/wave-3840x2160.png", optimize=True)
img.resize((1920, 1080), Image.LANCZOS).save(f"{OUT}/wave-1920x1080.png", optimize=True)
print("ok")
