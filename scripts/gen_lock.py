#!/usr/bin/env python3
"""Fondos de arranque/bloqueo de Mono Nix (misma ola que gen_wave.py).

  wave-lock-3840x2160.png  pantalla de bloqueo y SDDM: la cresta brilla en azul Nix
  grub-theme/background.png  1920x1080 para GRUB (cresta azul más tenue)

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
os.makedirs(f"{DOT}/grub-theme", exist_ok=True)
wave(1920, 1080, 0.6).save(f"{DOT}/grub-theme/background.png", optimize=True)


# ── piezas de la selección del menú de GRUB (estilo 9-slice) ──────────
# Barra blanca (#ebebeb) con un borde izquierdo azul Nix de 4 px.
def solid(w, h, rgba, name):
    Image.new("RGBA", (w, h), rgba).save(f"{DOT}/grub-theme/{name}", optimize=True)


WHITE, BLUE = (235, 235, 235, 255), (126, 186, 228, 255)
H = 40
solid(4, H, BLUE, "select_w.png")
solid(1, H, WHITE, "select_c.png")
solid(1, H, WHITE, "select_e.png")
for side in ("n", "s", "ne", "nw", "se", "sw"):
    solid(1, 1, (0, 0, 0, 0), f"select_{side}.png")
# barra de progreso de la cuenta atrás
solid(1, 1, (42, 42, 42, 255), "progress_bg_c.png")
solid(1, 1, BLUE, "progress_hl_c.png")
print("ok")
