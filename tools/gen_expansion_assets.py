#!/usr/bin/env python3
"""Generate expansion assets for Siluh Renceng: seven area bosses and seven icons.

Run from the project root:
    python3 tools/gen_expansion_assets.py
    godot --headless --path . --import
"""

import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

from PIL import Image, ImageDraw

import gen_art
import gen_enemies_batch as enemies


def ic_lava(d, s):
    d.polygon([(s * 0.22, s * 0.82), (s * 0.38, s * 0.48), (s * 0.50, s * 0.62),
               (s * 0.64, s * 0.30), (s * 0.78, s * 0.82)], fill=(190, 62, 34))
    d.polygon([(s * 0.34, s * 0.82), (s * 0.46, s * 0.60), (s * 0.56, s * 0.70),
               (s * 0.70, s * 0.44), (s * 0.76, s * 0.82)], fill=(244, 158, 54))
    d.ellipse([s * 0.42, s * 0.58, s * 0.62, s * 0.74], fill=(255, 236, 170))
    d.line([(s * 0.18, s * 0.86), (s * 0.82, s * 0.86)], fill=(92, 54, 36), width=7)


def ic_dragon(d, s):
    d.ellipse([s * 0.22, s * 0.46, s * 0.62, s * 0.78], fill=(70, 120, 82))
    d.ellipse([s * 0.52, s * 0.30, s * 0.78, s * 0.62], fill=(92, 146, 96))
    d.polygon([(s * 0.74, s * 0.40), (s * 0.94, s * 0.24), (s * 0.88, s * 0.52)], fill=(120, 176, 116))
    d.polygon([(s * 0.78, s * 0.56), (s * 0.98, s * 0.58), (s * 0.82, s * 0.70)], fill=(120, 176, 116))
    d.ellipse([s * 0.60, s * 0.40, s * 0.68, s * 0.48], fill=(240, 224, 180))
    d.ellipse([s * 0.63, s * 0.42, s * 0.65, s * 0.45], fill=(40, 34, 28))
    d.line([(s * 0.24, s * 0.78), (s * 0.18, s * 0.92)], fill=(60, 104, 70), width=6)
    d.line([(s * 0.56, s * 0.78), (s * 0.60, s * 0.94)], fill=(60, 104, 70), width=6)


def ic_ruin(d, s):
    d.rectangle([s * 0.30, s * 0.26, s * 0.44, s * 0.86], fill=(150, 142, 126))
    d.rectangle([s * 0.56, s * 0.40, s * 0.70, s * 0.86], fill=(132, 126, 114))
    d.rectangle([s * 0.22, s * 0.18, s * 0.78, s * 0.30], fill=(172, 164, 146))
    d.line([(s * 0.37, s * 0.30), (s * 0.37, s * 0.84)], fill=(96, 92, 84), width=4)
    d.line([(s * 0.63, s * 0.42), (s * 0.63, s * 0.84)], fill=(88, 84, 78), width=4)
    d.polygon([(s * 0.18, s * 0.86), (s * 0.82, s * 0.86), (s * 0.72, s * 0.94), (s * 0.28, s * 0.94)], fill=(112, 106, 96))


def ic_spirit(d, s):
    d.ellipse([s * 0.34, s * 0.18, s * 0.72, s * 0.72], fill=(190, 220, 255, 230))
    d.polygon([(s * 0.34, s * 0.58), (s * 0.44, s * 0.82), (s * 0.54, s * 0.64),
               (s * 0.64, s * 0.86), (s * 0.72, s * 0.58)], fill=(190, 220, 255, 230))
    d.ellipse([s * 0.44, s * 0.42, s * 0.52, s * 0.50], fill=(40, 48, 66))
    d.ellipse([s * 0.58, s * 0.42, s * 0.66, s * 0.50], fill=(40, 48, 66))
    d.ellipse([s * 0.40, s * 0.12, s * 0.64, s * 0.24], fill=(220, 240, 255, 180))


def ic_crystal(d, s):
    for x, y, w, h, col in [
        (0.34, 0.30, 0.22, 0.52, (150, 220, 235)),
        (0.52, 0.18, 0.26, 0.64, (190, 240, 250)),
        (0.70, 0.38, 0.18, 0.44, (120, 190, 220)),
    ]:
        d.polygon([(s * x, s * (y + h)), (s * (x - w * 0.35), s * y),
                   (s * (x + w * 0.35), s * y)], fill=col)
        d.line([(s * x, s * (y + h)), (s * x, s * y)], fill=(255, 255, 255, 190), width=3)


def ic_tree(d, s):
    d.rectangle([s * 0.47, s * 0.44, s * 0.55, s * 0.86], fill=(96, 68, 46))
    d.line([(s * 0.51, s * 0.50), (s * 0.34, s * 0.28)], fill=(96, 68, 46), width=9)
    d.line([(s * 0.51, s * 0.44), (s * 0.70, s * 0.24)], fill=(96, 68, 46), width=9)
    d.line([(s * 0.51, s * 0.36), (s * 0.50, s * 0.12)], fill=(96, 68, 46), width=8)
    d.ellipse([s * 0.24, s * 0.16, s * 0.44, s * 0.36], fill=(74, 124, 78))
    d.ellipse([s * 0.58, s * 0.12, s * 0.82, s * 0.34], fill=(86, 140, 90))
    d.ellipse([s * 0.40, s * 0.30, s * 0.62, s * 0.52], fill=(92, 150, 96))


def ic_door(d, s):
    d.rectangle([s * 0.26, s * 0.16, s * 0.78, s * 0.88], fill=(112, 78, 48))
    d.rectangle([s * 0.32, s * 0.22, s * 0.72, s * 0.82], fill=(168, 122, 76))
    d.line([(s * 0.52, s * 0.20), (s * 0.52, s * 0.84)], fill=(104, 72, 44), width=5)
    d.ellipse([s * 0.46, s * 0.50, s * 0.58, s * 0.62], outline=(226, 190, 110), width=4)
    d.ellipse([s * 0.56, s * 0.62, s * 0.68, s * 0.74], outline=(226, 190, 110), width=4)
    d.line([(s * 0.20, s * 0.90), (s * 0.84, s * 0.90)], fill=(78, 54, 36), width=6)


def main():
    bosses = [
        ("boss_lava", "api", 0),
        ("boss_naga", "bambu", 1),
        ("boss_dosa", "baja", 2),
        ("boss_cahaya", "air", 3),
        ("boss_kristal", "tanah", 4),
        ("boss_pohon", "bambu", 5),
        ("boss_pintu", "baja", 6),
    ]
    for name, element, variant in bosses:
        enemies.gen_boss_variant(name, element, variant)

    icons = [
        ("lava", ic_lava),
        ("dragon", ic_dragon),
        ("ruin", ic_ruin),
        ("spirit", ic_spirit),
        ("crystal", ic_crystal),
        ("tree", ic_tree),
        ("door", ic_door),
    ]
    for name, draw_fn in icons:
        gen_art.icon(name, draw_fn)


if __name__ == "__main__":
    main()