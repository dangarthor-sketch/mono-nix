#!/usr/bin/env python3
"""Arte de arranque de Mono Nix: GRUB y SDDM comparten el mismo fondo.

  grub-theme/background.png      1920x1080, con la tarjeta del menú ya pintada
  grub-theme/select_*.png        selección del menú (9-slice, esquinas redondas)
  grub-theme/progress_*.png      barra de la cuenta atrás (y thumb/scroll: desplazamiento)
  grub-theme/icons/*.png         iconos de las entradas (clases nixos, submenu…)
  sddm-theme/background.jpg      3840x2160, sin tarjeta (la pinta el QML con desenfoque)
  sddm-theme/logo.png            copo de nieve de NixOS en color

Fondo: negro con auroras en azul Nix, rejilla de puntos y el copo de nieve de
NixOS enorme a la derecha, en cristal (relleno tenue + borde iluminado).

Uso: python3 scripts/gen_boot.py      (necesita numpy, Pillow e ImageMagick con rsvg)
"""
import os
import subprocess
import tempfile

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
DOT = os.path.join(ROOT, "dotfiles")
GRUB = os.path.join(DOT, "grub-theme")
SDDM = os.path.join(DOT, "sddm-theme")

BLUE = np.array([126, 186, 228], np.float32) / 255   # #7ebae4
DEEP = np.array([82, 119, 195], np.float32) / 255    # #5277c3


def nix_path(attr):
    return subprocess.check_output(["nix", "eval", "--raw", f"nixpkgs#{attr}.outPath"], text=True)


ICONS = nix_path("nixos-icons") + "/share/icons/hicolor/scalable/apps"
FONTS = nix_path("nerd-fonts.jetbrains-mono") + "/share/fonts/truetype/NerdFonts/JetBrainsMono"


def svg(name, size):
    """Rasteriza un SVG de nixos-icons a un PNG cuadrado RGBA."""
    with tempfile.TemporaryDirectory() as t:
        out = os.path.join(t, "o.png")
        subprocess.check_call(["magick", "-background", "none", "-density", "1200",
                               f"{ICONS}/{name}.svg", "-resize", f"{size}x{size}",
                               "-gravity", "center", "-extent", f"{size}x{size}", f"PNG32:{out}"])
        return Image.open(out).convert("RGBA")


def glow(W, H, cx, cy, r, color, k):
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    d2 = ((xx - cx * W) ** 2 + (yy - cy * H) ** 2) / (r * W) ** 2
    return np.exp(-d2)[..., None] * color * k


def background(W, H, seed=11):
    s = H / 1080
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)

    # base casi negra, un poco más clara arriba
    rgb = np.full((H, W, 3), 0.028, np.float32)
    rgb += (0.018 * (1 - yy / H))[..., None]

    # auroras
    rgb += glow(W, H, 0.80, 0.05, 0.45, DEEP, 0.17)
    rgb += glow(W, H, 0.95, 0.55, 0.30, BLUE, 0.05)
    rgb += glow(W, H, 0.10, 1.05, 0.40, DEEP, 0.12)
    rgb += glow(W, H, 0.70, 0.50, 0.22, BLUE, 0.03)

    # rejilla de puntos, más visible cerca del copo
    step = int(36 * s)
    dots = ((xx % step) < 1.6 * s) & ((yy % step) < 1.6 * s)
    fade = np.exp(-(((xx / W - 0.70) / 0.45) ** 2 + ((yy / H - 0.5) / 0.6) ** 2))
    rgb += (dots * fade * 0.045)[..., None]

    # copo de nieve de NixOS en cristal
    size = int(H * 0.80)
    flake = svg("nix-snowflake-white", size)
    a = np.zeros((H, W), np.float32)
    x0, y0 = int(W * 0.72 - size / 2), int(H * 0.5 - size / 2)
    a[y0:y0 + size, x0:x0 + size] = np.asarray(flake.split()[3], np.float32) / 255
    A = Image.fromarray((a * 255).astype(np.uint8))
    blur = lambda r: np.asarray(A.filter(ImageFilter.GaussianBlur(r * s)), np.float32) / 255
    halo = blur(40)
    edge = np.clip(a - blur(3), 0, 1)          # borde interior iluminado
    shade = np.clip(blur(18) - a, 0, 1)        # sombra exterior
    grad = 0.55 + 0.45 * (1 - (yy - y0) / size)  # luz desde arriba
    rgb *= (1 - 0.35 * shade)[..., None]
    rgb += halo[..., None] * DEEP * 0.07
    rgb += (a * 0.022 * grad)[..., None]
    rgb += edge[..., None] * BLUE * (0.45 * grad)[..., None]

    # viñeta y grano
    vig = ((xx / W - 0.5) ** 2 + (yy / H - 0.5) ** 2)
    rgb *= (1 - 0.55 * vig)[..., None]
    rgb += rng.normal(0, 0.005, (H, W, 1)).astype(np.float32)
    return Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8), "RGB")


def rounded(w, h, r, fill, outline=None, scale=4):
    """Rectángulo redondeado con antialiasing (dibuja a 4x y reduce)."""
    im = Image.new("RGBA", (w * scale, h * scale), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((0, 0, w * scale - 1, h * scale - 1), r * scale, fill=fill,
                        outline=outline, width=scale if outline else 0)
    return im.resize((w, h), Image.LANCZOS)


# ── GRUB ─────────────────────────────────────────────────────────────
# La tarjeta va pintada en el fondo (GRUB no sabe desenfocar). Sus medidas
# tienen que coincidir con las de theme.txt (pantalla fija de 1920x1080).
CARD = (150, 190, 760, 700)   # x, y, ancho, alto
R = 28


def grub_background():
    bg = background(1920, 1080)
    x, y, w, h = CARD
    # sombra
    sh = Image.new("L", bg.size, 0)
    ImageDraw.Draw(sh).rounded_rectangle((x, y + 18, x + w, y + h + 18), R, fill=140)
    sh = sh.filter(ImageFilter.GaussianBlur(36))
    bg = Image.composite(Image.new("RGB", bg.size, (0, 0, 0)), bg, sh)
    # cristal: lo de debajo desenfocado y oscurecido
    glass = bg.crop((x, y, x + w, y + h)).filter(ImageFilter.GaussianBlur(30))
    glass = Image.blend(glass, Image.new("RGB", glass.size, (12, 13, 16)), 0.50)
    mask = rounded(w, h, R, 255).split()[3]
    bg.paste(glass, (x, y), mask)
    # borde fino y brillo arriba
    bg = bg.convert("RGBA")
    bg.alpha_composite(rounded(w, h, R, None, (255, 255, 255, 26)), (x, y))
    top = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(top).line((R, 1, w - R, 1), fill=(255, 255, 255, 40), width=1)
    bg.alpha_composite(top, (x, y))
    # cabecera: copo en color + separador
    bg.alpha_composite(svg("nix-snowflake", 64), (x + 48, y + 44))
    sep = Image.new("RGBA", bg.size, (0, 0, 0, 0))
    ImageDraw.Draw(sep).line((x + 48, y + 142, x + w - 48, y + 142), fill=(255, 255, 255, 24))
    bg.alpha_composite(sep)
    bg.convert("RGB").save(f"{GRUB}/background.png", optimize=True)


def grub_pieces():
    # selección: píldora azul translúcida con barra de acento a la izquierda
    # GRUB pinta la píldora alrededor del item sumando el tamaño de las esquinas
    # (12 px): item_height 24 + 2x12 = 48 px de alto.
    W, H, r = 48, 48, 12
    im = rounded(W, H, r, (126, 186, 228, 36), (126, 186, 228, 90))
    bar = rounded(4, 24, 2, (126, 186, 228, 255))
    im.alpha_composite(bar, (6, 12))
    c = 12
    boxes = {"nw": (0, 0, c, c), "n": (c, 0, W - c, c), "ne": (W - c, 0, W, c),
             "w": (0, c, c, H - c), "c": (c, c, W - c, H - c), "e": (W - c, c, W, H - c),
             "sw": (0, H - c, c, H), "s": (c, H - c, W - c, H), "se": (W - c, H - c, W, H)}
    for k, b in boxes.items():
        im.crop(b).save(f"{GRUB}/select_{k}.png", optimize=True)
    # cuenta atrás: GRUB no deja la barra por debajo de ~28 px de alto, así que
    # las piezas miden 28 y solo pintan una línea redondeada de 4 px en el centro
    for name, col in (("bg", (255, 255, 255, 22)), ("hl", (126, 186, 228, 255))):
        p = Image.new("RGBA", (12, 28), (0, 0, 0, 0))
        p.alpha_composite(rounded(12, 4, 2, col), (0, 12))
        p.crop((0, 0, 2, 28)).save(f"{GRUB}/progress_{name}_w.png")
        p.crop((2, 0, 10, 28)).save(f"{GRUB}/progress_{name}_c.png")
        p.crop((10, 0, 12, 28)).save(f"{GRUB}/progress_{name}_e.png")
    # barra de desplazamiento (solo sale si hay más entradas de las que caben)
    t = rounded(4, 12, 2, (255, 255, 255, 60))
    t.crop((0, 0, 4, 2)).save(f"{GRUB}/thumb_n.png")
    t.crop((0, 2, 4, 10)).save(f"{GRUB}/thumb_c.png")
    t.crop((0, 10, 4, 12)).save(f"{GRUB}/thumb_s.png")
    Image.new("RGBA", (4, 1), (255, 255, 255, 10)).save(f"{GRUB}/scroll_c.png")


def glyph(ch, size, color):
    f = ImageFont.truetype(f"{FONTS}/JetBrainsMonoNerdFontMono-Regular.ttf", int(size * 0.9))
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    ImageDraw.Draw(im).text((size / 2, size / 2), ch, font=f, fill=color, anchor="mm")
    return im


def grub_icons():
    os.makedirs(f"{GRUB}/icons", exist_ok=True)
    svg("nix-snowflake", 32).save(f"{GRUB}/icons/nixos.png")
    grey = (170, 170, 170, 255)
    glyph("\U000F02DA", 32, grey).save(f"{GRUB}/icons/submenu.png")    # historial
    glyph("\U000F0493", 32, grey).save(f"{GRUB}/icons/efi.png")        # engranaje
    glyph("\U000F0493", 32, grey).save(f"{GRUB}/icons/uefi.png")
    glyph("\U000F05B3", 32, grey).save(f"{GRUB}/icons/windows.png")
    glyph("\U000F0425", 32, grey).save(f"{GRUB}/icons/shutdown.png")
    glyph("\U000F0709", 32, grey).save(f"{GRUB}/icons/restart.png")


# ── SDDM ─────────────────────────────────────────────────────────────
def sddm_assets():
    os.makedirs(SDDM, exist_ok=True)
    background(3840, 2160).save(f"{SDDM}/background.jpg", quality=92)
    svg("nix-snowflake", 256).save(f"{SDDM}/logo.png")


if __name__ == "__main__":
    import sys
    os.makedirs(GRUB, exist_ok=True)
    grub_background()
    grub_pieces()
    grub_icons()
    if "--grub" not in sys.argv:
        sddm_assets()
    print("ok")
