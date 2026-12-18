#!/usr/bin/env python3
"""Fondos de arranque/bloqueo de Mono Nix (misma ola que gen_wave.py).

  wave-lock-3840x2160.png  pantalla de bloqueo: la cresta brilla en azul Nix
(GRUB y SDDM tienen su propio arte: scripts/gen_boot.py)

Uso: python3 scripts/gen_lock.py   (escribe directamente en dotfiles/)
"""
import numpy as np
from PIL import Image
import os

DOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "dotfiles")
NIX_BLUE = np.array([126, 186, 228], np.float32) / 255.0   # #7ebae4


def wave(W, H, glow, seed=7):
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    u = xx / W
    s = H / 2160.0                                       # escala de grosores

    bg = 0.085 + 0.035 * (1 - yy / H) * (0.4 + 0.6 * u)
    curve = H * (0.62
                 - 0.16 * np.sin(np.pi * (u * 1.15 - 0.10))
                 + 0.045 * np.sin(2 * np.pi * (u * 1.0 + 0.15)))
    d = yy - curve

    wave = np.clip(d / (3.0 * s) + 0.5, 0, 1)
    body = 0.018 + 0.012 * np.clip(1 - d / (H * 0.35), 0, 1)
    shadow = np.exp(-np.clip(-d, 0, None) / (H * 0.06)) * (d < 0)
    L = (bg * (1 - 0.45 * shadow)) * (1 - wave) + body * wave
    L += rng.normal(0, 0.006, L.shape).astype(np.float32)

    # cresta: línea fina azul + halo suave por encima
    rim = np.exp(-((d - 2 * s) ** 2) / (2 * (2.4 * s) ** 2)) * (0.35 + 0.65 * u)
    halo = np.exp(-np.clip(-d, 0, None) / (H * 0.035)) * (d < 0) * (0.3 + 0.7 * u)
    tint = rim * 0.85 * glow + halo * 0.10 * glow

    rgb = L[..., None] * (1 - tint[..., None]) + NIX_BLUE * tint[..., None]
    return Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8), "RGB")


wave(3840, 2160, 1.0).save(f"{DOT}/wallpapers/wave-lock-3840x2160.png", optimize=True)
print("ok")
