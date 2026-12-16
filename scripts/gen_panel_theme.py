#!/usr/bin/env python3
"""Plasma theme 'mononix': Breeze, but with rounder floating panels (dock)."""
import gzip, json, os, sys

R = int(sys.argv[1]) if len(sys.argv) > 1 else 14   # corner radius (logical px)
SH = 10          # shadow size
C = 32           # center tile
M = 6            # content margin
k = 0.5523 * R   # bezier circle constant

THEME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "dotfiles", "plasma-theme")


def frame(ox, oy, op, prefix=""):
    """Rounded frame: 3x3 tiles, each corner R x R."""
    E = R + C
    st = f'style="opacity:{op};fill:currentColor" class="ColorScheme-Background"'
    g = []
    g.append(f'<rect id="{prefix}center" x="{ox+R}" y="{oy+R}" width="{C}" height="{C}" {st}/>')
    g.append(f'<rect id="{prefix}top" x="{ox+R}" y="{oy}" width="{C}" height="{R}" {st}/>')
    g.append(f'<rect id="{prefix}bottom" x="{ox+R}" y="{oy+E}" width="{C}" height="{R}" {st}/>')
    g.append(f'<rect id="{prefix}left" x="{ox}" y="{oy+R}" width="{R}" height="{C}" {st}/>')
    g.append(f'<rect id="{prefix}right" x="{ox+E}" y="{oy+R}" width="{R}" height="{C}" {st}/>')
    x, y = ox, oy
    g.append(f'<path id="{prefix}topleft" {st} d="M{x},{y+R} C{x},{y+R-k} {x+R-k},{y} {x+R},{y} V{y+R} Z"/>')
    x, y = ox + E, oy
    g.append(f'<path id="{prefix}topright" {st} d="M{x},{y} C{x+k},{y} {x+R},{y+R-k} {x+R},{y+R} H{x} Z"/>')
    x, y = ox, oy + E
    g.append(f'<path id="{prefix}bottomleft" {st} d="M{x},{y} C{x},{y+k} {x+R-k},{y+R} {x+R},{y+R} V{y} Z"/>')
    x, y = ox + E, oy + E
    g.append(f'<path id="{prefix}bottomright" {st} d="M{x+R},{y} C{x+R},{y+k} {x+k},{y+R} {x},{y+R} V{y} Z"/>')
    return "\n".join(hairline(g, ox, oy))


# Hairline: a 1 px edge in the text colour, brighter on top (light from above),
# like the rim of a pane of glass. Each tile becomes a <g> with fill + stroke.
EDGE = {"top": 0.16, "topleft": 0.13, "topright": 0.13, "left": 0.08, "right": 0.08,
        "bottomleft": 0.05, "bottomright": 0.05, "bottom": 0.04}


def hairline(tiles, ox, oy):
    E, r = R + C, R - 0.5
    kk = 0.5523 * r
    st = lambda a: f'class="ColorScheme-Text" style="fill:none;stroke:currentColor;stroke-width:1;stroke-opacity:{a}"'
    fl = lambda a: f'class="ColorScheme-Text" style="fill:currentColor;fill-opacity:{a}"'
    edge = {
        "top": f'<rect x="{ox+R}" y="{oy}" width="{C}" height="1" {fl(EDGE["top"])}/>',
        "bottom": f'<rect x="{ox+R}" y="{oy+E+R-1}" width="{C}" height="1" {fl(EDGE["bottom"])}/>',
        "left": f'<rect x="{ox}" y="{oy+R}" width="1" height="{C}" {fl(EDGE["left"])}/>',
        "right": f'<rect x="{ox+E+R-1}" y="{oy+R}" width="1" height="{C}" {fl(EDGE["right"])}/>',
        "topleft": f'<path {st(EDGE["topleft"])} d="M{ox+0.5},{oy+R} C{ox+0.5},{oy+R-kk} {ox+R-kk},{oy+0.5} {ox+R},{oy+0.5}"/>',
        "topright": f'<path {st(EDGE["topright"])} d="M{ox+E},{oy+0.5} C{ox+E+kk},{oy+0.5} {ox+E+r},{oy+R-kk} {ox+E+r},{oy+R}"/>',
        "bottomleft": f'<path {st(EDGE["bottomleft"])} d="M{ox+0.5},{oy+E} C{ox+0.5},{oy+E+kk} {ox+R-kk},{oy+E+r} {ox+R},{oy+E+r}"/>',
        "bottomright": f'<path {st(EDGE["bottomright"])} d="M{ox+E+r},{oy+E} C{ox+E+r},{oy+E+kk} {ox+E+kk},{oy+E+r} {ox+E},{oy+E+r}"/>',
    }
    out = []
    for t in tiles:
        name = t.split('id="', 1)[1].split('"', 1)[0]
        if name in edge:
            body = t.replace(' id="%s"' % name, "")
            out.append(f'<g id="{name}">{body}{edge[name]}</g>')
        else:
            out.append(t)
    return out


def mask(ox, oy):
    """Blur mask: same shape, radius 1px smaller (mask isn't antialiased)."""
    E, r = R + C, R - 1
    kk = 0.5523 * r
    g = [f'<rect id="mask-center" x="{ox+R}" y="{oy+R}" width="{C}" height="{C}"/>',
         f'<rect id="mask-top" x="{ox+R}" y="{oy}" width="{C}" height="{R}"/>',
         f'<rect id="mask-bottom" x="{ox+R}" y="{oy+E}" width="{C}" height="{R}"/>',
         f'<rect id="mask-left" x="{ox}" y="{oy+R}" width="{R}" height="{C}"/>',
         f'<rect id="mask-right" x="{ox+E}" y="{oy+R}" width="{R}" height="{C}"/>']
    # each corner tile R x R, quarter circle of radius r anchored at inner corner
    x, y = ox, oy
    g.append(f'<path id="mask-topleft" d="M{x+R-r},{y+R} C{x+R-r},{y+R-kk} {x+R-kk},{y+R-r} {x+R},{y+R-r} V{y+R} Z"/>')
    x, y = ox + E, oy
    g.append(f'<path id="mask-topright" d="M{x},{y+R-r} C{x+kk},{y+R-r} {x+r},{y+R-kk} {x+r},{y+R} H{x} Z"/>')
    x, y = ox, oy + E
    g.append(f'<path id="mask-bottomleft" d="M{x+R-r},{y} C{x+R-r},{y+kk} {x+R-kk},{y+r} {x+R},{y+r} V{y} Z"/>')
    x, y = ox + E, oy + E
    g.append(f'<path id="mask-bottomright" d="M{x+r},{y} C{x+r},{y+kk} {x+kk},{y+r} {x},{y+r} V{y} Z"/>')
    return "\n".join(g)


def shadow(ox, oy):
    T = SH + R  # corner tile size
    inv = 'style="fill:#000;fill-opacity:0.004;opacity:0.001"'
    f = R / T
    defs = f'''
<linearGradient id="sg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#000" stop-opacity="0"/>
<stop offset="0.5" stop-color="#000" stop-opacity="0.06"/><stop offset="1" stop-color="#000" stop-opacity="0.22"/></linearGradient>
<radialGradient id="sc" r="1" cx="1" cy="1"><stop offset="{f:.4f}" stop-color="#000" stop-opacity="0.22"/>
<stop offset="{f + (1-f)*0.5:.4f}" stop-color="#000" stop-opacity="0.06"/><stop offset="1" stop-color="#000" stop-opacity="0"/></radialGradient>'''
    g = [f'<rect id="shadow-center" x="{ox+T}" y="{oy+T}" width="{C}" height="{C}" {inv}/>']
    # sides: SH gradient + R transparent toward the panel
    def side(id_, x, y, w, h, rot):
        cx, cy = x + w / 2, y + h / 2
        if rot in (0, 180):
            gw, gh = w, SH
        else:
            gw, gh = SH, h
        return (f'<g id="{id_}">'
                f'<rect x="{x}" y="{y}" width="{w}" height="{h}" {inv}/>'
                f'<rect x="{cx - C/2}" y="{cy - T/2}" width="{C}" height="{SH}" fill="url(#sg)" '
                f'transform="rotate({rot} {cx} {cy})"/></g>')
    g.append(side("shadow-top", ox + T, oy, C, T, 0))
    g.append(side("shadow-bottom", ox + T, oy + T + C, C, T, 180))
    g.append(side("shadow-left", ox, oy + T, T, C, -90))
    g.append(side("shadow-right", ox + T + C, oy + T, T, C, 90))
    for id_, x, y, rot in [("shadow-topleft", ox, oy, 0), ("shadow-topright", ox + T + C, oy, 90),
                           ("shadow-bottomright", ox + T + C, oy + T + C, 180), ("shadow-bottomleft", ox, oy + T + C, 270)]:
        cx, cy = x + T / 2, y + T / 2
        # tile minus the panel's rounded corner (quarter disc anchored at inner corner)
        d = (f"M{x},{y} H{x+T} V{y+T} H{x} Z "
             f"M{x+T},{y+SH} C{x+T-k},{y+SH} {x+SH},{y+T-k} {x+SH},{y+T} H{x+T} Z")
        g.append(f'<g id="{id_}"><rect x="{x}" y="{y}" width="{T}" height="{T}" {inv}/>'
                 f'<path d="{d}" fill-rule="evenodd" fill="url(#sc)" '
                 f'transform="rotate({rot} {cx} {cy})"/></g>')
    # hints
    g += [f'<rect id="shadow-hint-top-margin" x="{ox}" y="{oy}" width="1" height="{SH}"/>',
          f'<rect id="shadow-hint-bottom-margin" x="{ox}" y="{oy}" width="1" height="{SH}"/>',
          f'<rect id="shadow-hint-left-margin" x="{ox}" y="{oy}" width="{SH}" height="1"/>',
          f'<rect id="shadow-hint-right-margin" x="{ox}" y="{oy}" width="{SH}" height="1"/>']
    return defs, "\n".join(g)


def hints(ox, oy):
    return "\n".join([
        f'<rect id="hint-top-margin" x="{ox}" y="{oy}" width="1" height="{M}" fill="#f0f"/>',
        f'<rect id="hint-bottom-margin" x="{ox}" y="{oy}" width="1" height="{M}" fill="#f0f"/>',
        f'<rect id="hint-left-margin" x="{ox}" y="{oy}" width="{M}" height="1" fill="#f0f"/>',
        f'<rect id="hint-right-margin" x="{ox}" y="{oy}" width="{M}" height="1" fill="#f0f"/>',
        f'<rect id="hint-tile-center" x="{ox}" y="{oy}" width="5" height="5" fill="#f60"/>',
    ])


def build(op):
    sdefs, sh = shadow(600, 0)
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" width="800" height="200" viewBox="0 0 800 200">
<defs>
<style type="text/css" id="current-color-scheme">
.ColorScheme-Text {{ color:#232629; }}
.ColorScheme-Background {{ color:#eff0f1; }}
</style>{sdefs}
</defs>
{frame(0, 0, op)}
{mask(200, 0)}
{hints(400, 0)}
{sh}
</svg>'''


os.makedirs(THEME, exist_ok=True)
for sub, op in [("widgets", 1.0), ("opaque/widgets", 1.0), ("translucent/widgets", 0.72)]:
    d = os.path.join(THEME, sub)
    os.makedirs(d, exist_ok=True)
    with gzip.open(os.path.join(d, "panel-background.svgz"), "wb") as f:
        f.write(build(op).encode())

json.dump({"KPlugin": {"Id": "mononix", "Name": "Mono Nix", "Description": "Breeze con paneles más redondeados y borde fino",
                       "License": "LGPL", "Version": "1.0", "Authors": [{"Name": "local"}]},
           "X-Plasma-API": "5.0", "X-Plasma-FallbackTheme": ["default"]},
          open(os.path.join(THEME, "metadata.json"), "w"), indent=2)
open(os.path.join(THEME, "plasmarc"), "w").write("[AdaptiveTransparency]\nenabled=true\n")
print("theme written, R =", R)
