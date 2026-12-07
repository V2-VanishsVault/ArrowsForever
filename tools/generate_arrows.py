#!/usr/bin/env python3
"""Generate the Blizzard and EllesmereUI arrow textures for Arrows Forever.

The Classic set (arrows/classic, .blp) is the original hand-made art and is
not touched. This script draws the two other looks as SVG, renders each one
with ImageMagick and writes 40 sizes per style and color:

    arrows/<theme>/<style>/<color>/arrow<N>.png      N = 1..40

Every texture is a 256x256 canvas, like the Classic set, with the arrow
scaled about the canvas center so the same size number looks the same size
in every theme.

Needs ImageMagick 7 (`magick`) built with SVG support (librsvg).

    python3 tools/generate_arrows.py                    # everything
    python3 tools/generate_arrows.py --theme ellesmere  # one theme
    python3 tools/generate_arrows.py --preview          # contact sheets only
"""
import argparse
import os
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARROWS = os.path.join(ROOT, "arrows")

STYLES = ["arrow", "hollow", "orb", "tear", "3d"]
COLORS = ["amethyst", "aquamarine", "citrine", "gold", "jade", "obsidian", "ruby", "silver"]
SIZES = range(1, 41)

CANVAS = 256          # output texture size
MASTER = 1024         # master render size (4x)

# The Classic arrow's body is 42px wide at size 1 and 200px at size 40, on a
# 256 canvas. Keep the same curve so sizes match across themes.
def scale_for(size):
    return (42 + (size - 1) * 158 / 39) / 200


# ----------------------------------------------------------------------
# Geometry (256 units, drawn at size 40)
# ----------------------------------------------------------------------
TIP, RIGHT, NOTCH, LEFT = (128, 22), (214, 206), (128, 174), (42, 206)
ARROW = f"M{TIP[0]},{TIP[1]} L{RIGHT[0]},{RIGHT[1]} L{NOTCH[0]},{NOTCH[1]} L{LEFT[0]},{LEFT[1]} Z"
LEFT_FACET = f"M{TIP[0]},{TIP[1]} L{NOTCH[0]},{NOTCH[1]} L{LEFT[0]},{LEFT[1]} Z"
RIGHT_FACET = f"M{TIP[0]},{TIP[1]} L{RIGHT[0]},{RIGHT[1]} L{NOTCH[0]},{NOTCH[1]} Z"

ORB_X, ORB_Y = 128, 184     # center of the orb / teardrop bulb


def tear_path(r):
    """Teardrop pointing up, bulb of radius r centered on the orb point."""
    top = ORB_Y - r * 2.15
    cx = ORB_X
    return (f"M{cx},{top:.1f} "
            f"C{cx + r * 0.35:.1f},{top + r * 0.75:.1f} {cx + r:.1f},{ORB_Y - r * 0.75:.1f} {cx + r:.1f},{ORB_Y:.1f} "
            f"A{r},{r} 0 0 1 {cx - r:.1f},{ORB_Y:.1f} "
            f"C{cx - r:.1f},{ORB_Y - r * 0.75:.1f} {cx - r * 0.35:.1f},{top + r * 0.75:.1f} {cx},{top:.1f} Z")


def gem_shape(style, r):
    if style == "orb":
        return f'<circle cx="{ORB_X}" cy="{ORB_Y}" r="{r}"'
    return f'<path d="{tear_path(r)}"'


# ----------------------------------------------------------------------
# Blizzard (retail) look: jewel-toned faceted arrows set in gold.
# ----------------------------------------------------------------------
BLIZZARD = {
    #            light      mid        dark
    "amethyst":   ("#D9B8FF", "#9B4DFF", "#4A1A8C"),
    "aquamarine": ("#CBFFF6", "#3ED9C8", "#11665F"),
    "citrine":    ("#FFE1AA", "#FF9A1F", "#8A4600"),
    "gold":       ("#FFF4B8", "#F5C842", "#7A5800"),
    "jade":       ("#CCFFCC", "#35C94A", "#0C5A1B"),
    "obsidian":   ("#9A9AA2", "#34343A", "#09090B"),
    "ruby":       ("#FFC4C4", "#E0283A", "#6A0610"),
    "silver":     ("#FFFFFF", "#C9CED6", "#5C6169"),
}
GOLD_DEFS = """
  <linearGradient id="gold" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#FFF0B0"/>
    <stop offset="0.45" stop-color="#E9B840"/>
    <stop offset="1" stop-color="#8C5C10"/>
  </linearGradient>
  <radialGradient id="sapphire" cx="0.38" cy="0.32" r="0.75">
    <stop offset="0" stop-color="#E4F1FF"/>
    <stop offset="0.25" stop-color="#5FA8FF"/>
    <stop offset="0.7" stop-color="#1546C9"/>
    <stop offset="1" stop-color="#071E63"/>
  </radialGradient>
  <filter id="glow" x="-30%" y="-30%" width="160%" height="160%">
    <feGaussianBlur stdDeviation="6"/>
  </filter>
"""


def blizzard_svg(style, color):
    light, mid, dark = BLIZZARD[color]
    defs = GOLD_DEFS + f"""
  <linearGradient id="facetL" x1="0" y1="0" x2="0.4" y2="1">
    <stop offset="0" stop-color="{light}"/>
    <stop offset="1" stop-color="{mid}"/>
  </linearGradient>
  <linearGradient id="facetR" x1="1" y1="0" x2="0.6" y2="1">
    <stop offset="0" stop-color="{mid}"/>
    <stop offset="1" stop-color="{dark}"/>
  </linearGradient>
  <linearGradient id="band" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="{light}"/>
    <stop offset="0.5" stop-color="{mid}"/>
    <stop offset="1" stop-color="{dark}"/>
  </linearGradient>
"""
    body = []
    join = 'stroke-linejoin="round" stroke-linecap="round"'

    if style in ("arrow", "orb", "tear"):
        bulge = style in ("orb", "tear")
        # Dark outer rim, gold band, then the faceted jewel.
        if bulge:
            body.append(f'<circle cx="{ORB_X}" cy="{ORB_Y}" r="44" fill="#1A0F02"/>')
        body.append(f'<path d="{ARROW}" fill="#1A0F02" stroke="#1A0F02" stroke-width="22" {join}/>')
        if bulge:
            body.append(f'<circle cx="{ORB_X}" cy="{ORB_Y}" r="38" fill="url(#gold)"/>')
        body.append(f'<path d="{ARROW}" fill="url(#gold)" stroke="url(#gold)" stroke-width="12" {join}/>')
        body.append(f'<path d="{LEFT_FACET}" fill="url(#facetL)"/>')
        body.append(f'<path d="{RIGHT_FACET}" fill="url(#facetR)"/>')
        # Ridge highlight down the middle.
        body.append(f'<path d="M{TIP[0]},{TIP[1] + 6} L{NOTCH[0]},{NOTCH[1] - 4}" stroke="{light}" stroke-opacity="0.8" stroke-width="3" {join}/>')
        if bulge:
            # Gold bezel and a sapphire set in it.
            body.append(f'{gem_shape(style, 31)} fill="url(#gold)" stroke="#1A0F02" stroke-width="3"/>')
            body.append(f'{gem_shape(style, 24)} fill="url(#sapphire)"/>')
            body.append(f'<ellipse cx="{ORB_X - 8}" cy="{ORB_Y - 10}" rx="7" ry="5" fill="#FFFFFF" fill-opacity="0.85"/>')
    else:
        # Hollow outline: glow, dark rim, gold band, jewel-colored core.
        body.append(f'<path d="{ARROW}" fill="none" stroke="{mid}" stroke-opacity="0.9" stroke-width="26" {join} filter="url(#glow)"/>')
        body.append(f'<path d="{ARROW}" fill="none" stroke="#1A0F02" stroke-width="24" {join}/>')
        body.append(f'<path d="{ARROW}" fill="none" stroke="url(#gold)" stroke-width="19" {join}/>')
        core = "url(#band)" if style == "3d" else mid
        body.append(f'<path d="{ARROW}" fill="none" stroke="{core}" stroke-width="11" {join}/>')
        if style == "3d":
            # Bevel: a light edge up and left, a dark edge down and right.
            body.append(f'<path d="{ARROW}" fill="none" stroke="{light}" stroke-opacity="0.9" stroke-width="3" {join} transform="translate(-2,-2)"/>')
            body.append(f'<path d="{ARROW}" fill="none" stroke="{dark}" stroke-opacity="0.9" stroke-width="3" {join} transform="translate(2,2)"/>')
        else:
            body.append(f'<path d="{ARROW}" fill="none" stroke="{light}" stroke-opacity="0.7" stroke-width="3" {join}/>')

    return wrap(defs, body)


# ----------------------------------------------------------------------
# EllesmereUI look: flat, clean, thin dark borders, no gloss.
# ----------------------------------------------------------------------
ELLESMERE = {
    #             fill       border
    "amethyst":   ("#A06CFF", "#0B0B0D"),
    "aquamarine": ("#0CD29D", "#0B0B0D"),   # EllesmereUI's default accent
    "citrine":    ("#FFA94D", "#0B0B0D"),
    "gold":       ("#F2C94C", "#0B0B0D"),
    "jade":       ("#3DDC84", "#0B0B0D"),
    "obsidian":   ("#2B2B30", "#9A9AA3"),   # light border so it reads on dark maps
    "ruby":       ("#FF4D5E", "#0B0B0D"),
    "silver":     ("#D9DEE4", "#0B0B0D"),
}


def ellesmere_svg(style, color):
    fill, border = ELLESMERE[color]
    dot = "#FFFFFF" if color != "silver" else "#0CD29D"
    defs = """
  <filter id="shadow" x="-20%" y="-20%" width="140%" height="150%">
    <feOffset dx="0" dy="9"/>
  </filter>
"""
    body = []
    join = 'stroke-linejoin="round" stroke-linecap="round"'

    if style in ("arrow", "orb", "tear"):
        bulge = style in ("orb", "tear")
        if bulge:
            body.append(f'<circle cx="{ORB_X}" cy="{ORB_Y}" r="38" fill="{border}"/>')
        body.append(f'<path d="{ARROW}" fill="{border}" stroke="{border}" stroke-width="16" {join}/>')
        if bulge:
            body.append(f'<circle cx="{ORB_X}" cy="{ORB_Y}" r="31" fill="{fill}"/>')
        body.append(f'<path d="{ARROW}" fill="{fill}" stroke="{fill}" stroke-width="2" {join}/>')
        # One flat shade on the right half: depth without gloss.
        body.append(f'<path d="{RIGHT_FACET}" fill="#000000" fill-opacity="0.14"/>')
        if bulge:
            body.append(f'<circle cx="{ORB_X}" cy="{ORB_Y}" r="31" fill="#000000" fill-opacity="0.14"/>')
            body.append(f'{gem_shape(style, 19)} fill="{dot}" stroke="{border}" stroke-width="5"/>')
    else:
        if style == "3d":
            # A hard drop shadow lifts the outline off the map.
            body.append(f'<path d="{ARROW}" fill="none" stroke="#000000" stroke-opacity="0.5" stroke-width="24" {join} filter="url(#shadow)"/>')
        body.append(f'<path d="{ARROW}" fill="none" stroke="{border}" stroke-width="24" {join}/>')
        body.append(f'<path d="{ARROW}" fill="none" stroke="{fill}" stroke-width="15" {join}/>')
        if style == "3d":
            # Flat two-tone band: lighter outer half, darker inner half.
            body.append(f'<path d="{ARROW}" fill="none" stroke="#FFFFFF" stroke-opacity="0.22" stroke-width="5" {join} transform="translate(0,-4)"/>')

    return wrap(defs, body)


def wrap(defs, body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{CANVAS}" height="{CANVAS}" '
            f'viewBox="0 0 {CANVAS} {CANVAS}">\n<defs>{defs}</defs>\n'
            + "\n".join(body) + "\n</svg>\n")


THEMES = {
    "blizzard": blizzard_svg,
    "ellesmere": ellesmere_svg,
}


# ----------------------------------------------------------------------
# Rendering
# ----------------------------------------------------------------------
def run(args):
    subprocess.run(args, check=True)


def render_master(svg_text, workdir, name):
    svg = os.path.join(workdir, name + ".svg")
    png = os.path.join(workdir, name + ".png")
    with open(svg, "w") as f:
        f.write(svg_text)
    density = 96 * MASTER // CANVAS
    # RSVG: forces ImageMagick's built-in librsvg instead of an Inkscape delegate.
    run(["magick", "-background", "none", "-density", str(density), "RSVG:" + svg,
         "-resize", f"{MASTER}x{MASTER}!", png])
    return png


def render_sizes(master, outdir):
    os.makedirs(outdir, exist_ok=True)
    args = ["magick", master]
    for n in SIZES:
        pct = 100 * CANVAS / MASTER * scale_for(n)
        out = os.path.join(outdir, f"arrow{n}.png")
        args += ["(", "+clone", "-filter", "Lanczos", "-resize", f"{pct:.4f}%",
                 "-background", "none", "-gravity", "center", "-extent", f"{CANVAS}x{CANVAS}",
                 "-strip", "-define", "png:compression-level=9", "-define", "png:color-type=6",
                 "+write", out, "+delete", ")"]
    args += ["null:"]
    run(args)


def contact_sheet(theme, workdir):
    """One sheet per theme: rows are styles, columns colors, at size 40."""
    tiles = [os.path.join(ARROWS, theme, s, c, "arrow40.png") for s in STYLES for c in COLORS]
    out = os.path.join(workdir, f"preview-{theme}.png")
    run(["magick", "montage", *tiles, "-tile", f"{len(COLORS)}x{len(STYLES)}",
         "-geometry", "128x128+4+4", "-background", "#3A3A3A", out])
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--theme", choices=sorted(THEMES), action="append")
    ap.add_argument("--preview", action="store_true", help="only build contact sheets of existing output")
    ap.add_argument("--sheets", default=None, help="folder for contact sheets (default: a temp folder)")
    opts = ap.parse_args()

    if not shutil.which("magick"):
        sys.exit("ImageMagick 7 ('magick') is required")

    themes = opts.theme or sorted(THEMES)
    sheets = opts.sheets or tempfile.mkdtemp(prefix="arrow-sheets-")
    os.makedirs(sheets, exist_ok=True)

    with tempfile.TemporaryDirectory() as work:
        for theme in themes:
            if not opts.preview:
                for style in STYLES:
                    for color in COLORS:
                        master = render_master(THEMES[theme](style, color), work, f"{theme}-{style}-{color}")
                        render_sizes(master, os.path.join(ARROWS, theme, style, color))
                    print(f"{theme}: {style} done", flush=True)
            print("sheet:", contact_sheet(theme, sheets))


if __name__ == "__main__":
    main()
