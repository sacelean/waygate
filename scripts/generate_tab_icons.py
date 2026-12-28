#!/usr/bin/env python3
"""Build the two Waygate map-tab textures from the original full-resolution art.

Run from repository root with Pillow installed:
    python3 scripts/generate_tab_icons.py

The inactive texture is line art rather than a solid alpha-mask fill. This
is important at 30x30 UI size: a filled silhouette makes the portal appear
as a featureless yellow blob.
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "Assets" / "Portal mágico dorado con vórtice azul encTechado.png"
OUT = ROOT / "Art"
SIZE = 64


def clamp(value, lo=0.0, hi=1.0):
    return min(hi, max(lo, value))


def main():
    source = Image.open(SOURCE).convert("RGBA")
    bbox = source.getchannel("A").getbbox()
    if not bbox:
        raise ValueError("Source icon is entirely transparent")
    source = source.crop(bbox)
    source.thumbnail((SIZE - 6, SIZE - 6), Image.Resampling.LANCZOS)
    active = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    active.alpha_composite(source, ((SIZE - source.width) // 2, (SIZE - source.height) // 2))

    # Convert the colored portal into a legible gold line icon. Keep the
    # stonework, the central gem and bright arcs of the vortex, but make the
    # dark portal interior transparent. Do not recolor every opaque pixel.
    gold = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    pixels = []
    for r, g, b, a in active.getdata():
        warm_arch = r > g * 1.12 and g > b * 1.25 and r > 85
        glowing_vortex = b > r * 1.12 and g > r * 1.15 and g > 105
        purple_gem = r > 85 and b > 90 and b > g * 1.28
        if warm_arch:
            weight = 1.0
        elif glowing_vortex:
            weight = clamp((g - 85) / 135.0) * 0.73
        elif purple_gem:
            weight = 0.57
        else:
            weight = 0.0
        strength = max(r, g, b) / 255.0
        pixels.append((
            round(188 + 40 * strength),
            round(147 + 39 * strength),
            round(31 + 24 * strength),
            round(a * weight)
        ))
    gold.putdata(pixels)

    OUT.mkdir(exist_ok=True)
    active.save(OUT / "WaygateIcon.tga", format="TGA", rle=False)
    gold.save(OUT / "WaygateIconInactive.tga", format="TGA", rle=False)
    print("Rebuilt transparent Waygate tab icons from original high-resolution emblem")


if __name__ == "__main__":
    main()
