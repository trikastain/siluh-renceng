#!/usr/bin/env python3
"""Batch generate enemy sprites for Siluh Renceng - procedural variants."""

import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "art")
os.makedirs(OUT, exist_ok=True)

W, H = 640, 960
RNG = random.Random(12345)

# Base color palettes per element
PALETTES = {
    "fisik": {
        "base": [(140, 120, 100), (120, 100, 80), (160, 140, 120)],
        "accent": [(200, 180, 150), (180, 160, 130)],
        "rim": (190, 170, 140),
    },
    "api": {
        "base": [(180, 60, 40), (200, 90, 50), (160, 40, 30)],
        "accent": [(255, 180, 60), (255, 120, 40)],
        "rim": (255, 200, 80),
    },
    "air": {
        "base": [(80, 160, 200), (60, 140, 180), (100, 180, 220)],
        "accent": [(140, 220, 255), (100, 200, 240)],
        "rim": (160, 240, 255),
    },
    "tanah": {
        "base": [(100, 70, 45), (80, 55, 35), (120, 85, 55)],
        "accent": [(160, 130, 90), (140, 110, 70)],
        "rim": (180, 150, 110),
    },
    "bambu": {
        "base": [(50, 120, 50), (40, 100, 40), (60, 140, 60)],
        "accent": [(90, 180, 90), (70, 160, 70)],
        "rim": (100, 200, 100),
    },
    "baja": {
        "base": [(140, 140, 150), (120, 120, 130), (160, 160, 170)],
        "accent": [(200, 200, 210), (180, 180, 190)],
        "rim": (220, 220, 230),
    },
}


def save(img, name):
    img.convert("RGBA").save(os.path.join(OUT, name), optimize=True)
    print("saved", name)


def rim(img, color, px=7):
    if px % 2 == 0:
        px += 1
    alpha = img.getchannel("A")
    expanded = alpha.filter(ImageFilter.MaxFilter(px))
    outline = ImageChops.subtract(expanded, alpha)
    rim_layer = Image.new("RGBA", img.size, color + (255,))
    rim_layer.putalpha(outline.point(lambda v: int(v * 0.95)))
    rim_layer = rim_layer.filter(ImageFilter.GaussianBlur(1.1))
    return Image.alpha_composite(rim_layer, img)


def shadow(img, y=905, width=330, height=54, color=(0, 0, 0, 190)):
    sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(sh)
    d.ellipse(
        [img.width // 2 - width // 2, y - height // 2, img.width // 2 + width // 2, y + height // 2],
        fill=color,
    )
    sh = sh.filter(ImageFilter.GaussianBlur(18))
    return Image.alpha_composite(img, sh)


def humanoid_body(d, cx, top_y, bottom_y, width, color):
    """Draw a humanoid torso."""
    d.polygon(
        [
            (cx - width // 2, top_y),
            (cx + width // 2, top_y),
            (cx + width // 2 + 40, bottom_y),
            (cx - width // 2 - 40, bottom_y),
        ],
        fill=color,
    )


def humanoid_legs(d, cx, hip_y, foot_y, color, stance=0):
    """Draw legs."""
    leg_w = 40
    left_x = cx - 50 + stance
    right_x = cx + 50 + stance
    d.rectangle([left_x - leg_w // 2, hip_y, left_x + leg_w // 2, foot_y], fill=color)
    d.rectangle([right_x - leg_w // 2, hip_y, right_x + leg_w // 2, foot_y], fill=color)


def humanoid_arms(d, cx, shoulder_y, hand_y, color, spread=0):
    """Draw arms."""
    arm_w = 25
    left_x = cx - 100 - spread
    right_x = cx + 100 + spread
    d.polygon(
        [
            (left_x - arm_w // 2, shoulder_y),
            (left_x + arm_w // 2, shoulder_y + 20),
            (left_x + arm_w // 2, hand_y),
            (left_x - arm_w // 2, hand_y),
        ],
        fill=color,
    )
    d.polygon(
        [
            (right_x - arm_w // 2, shoulder_y),
            (right_x + arm_w // 2, shoulder_y + 20),
            (right_x + arm_w // 2, hand_y),
            (right_x - arm_w // 2, hand_y),
        ],
        fill=color,
    )


def head_with_eyes(d, cx, cy, size, face_color, eye_color=(30, 20, 20), glow=None):
    """Draw head with eyes."""
    d.ellipse([cx - size, cy - size, cx + size, cy + size], fill=face_color)
    if glow:
        d.ellipse([cx - size // 2, cy - size // 2, cx + size // 2, cy + size // 2], fill=glow)
    d.ellipse([cx - 30, cy - 10, cx - 10, cy + 10], fill=eye_color)
    d.ellipse([cx + 10, cy - 10, cx + 30, cy + 10], fill=eye_color)


def weapon_sword(d, x1, y1, x2, y2, blade_color=(210, 220, 228), guard_color=(150, 116, 72), width=7):
    d.line([(x1, y1), (x2, y2)], fill=blade_color, width=width)
    d.rectangle([min(x1, x2) - 15, max(y1, y2) - 10, max(x1, x2) + 15, max(y1, y2) + 10], fill=guard_color)


def weapon_bow(d, cx, cy, size, color=(180, 140, 80)):
    d.arc([cx - size, cy - size, cx + size, cy + size], 90, 270, fill=color, width=6)
    d.line([(cx - size // 2, cy), (cx + size // 2, cy)], fill=(200, 190, 160), width=2)


def weapon_staff(d, cx, top_y, bottom_y, color=(100, 80, 50), orb_color=(180, 220, 255)):
    d.rectangle([cx - 6, top_y, cx + 6, bottom_y], fill=color)
    d.ellipse([cx - 20, top_y - 20, cx + 20, top_y + 20], fill=orb_color)


# ============================================================
# ENEMY GENERATORS BY ARCHETYPE + ELEMENT
# ============================================================

def gen_bandit_variant(name, element, variant_id):
    """Bandit archetype: humanoid with light armor, weapon varies."""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pal = PALETTES[element]
    base_color = pal["base"][variant_id % len(pal["base"])]
    accent = pal["accent"][variant_id % len(pal["accent"])]

    cx = 320
    # Body
    humanoid_body(d, cx, 360, 880, 100, base_color)
    # Armor vest
    d.polygon([(250, 380), (390, 380), (420, 650), (220, 650)], fill=accent)
    # Legs
    humanoid_legs(d, cx, 720, 900, tuple(max(0, c - 30) for c in base_color))
    # Arms
    humanoid_arms(d, cx, 400, 600, tuple(max(0, c - 20) for c in base_color))
    # Head
    head_with_eyes(d, cx, 250, 80, tuple(min(255, c + 40) for c in base_color))
    # Hood/hat
    d.polygon([(240, 200), (400, 200), (440, 120), (200, 120)], fill=tuple(max(0, c - 50) for c in base_color))
    # Weapon based on element
    if element == "api":
        weapon_sword(d, 520, 700, 680, 400, pal["accent"][0])
    elif element == "air":
        weapon_bow(d, 500, 450, 80, pal["accent"][0])
    elif element == "tanah":
        weapon_sword(d, 500, 750, 600, 550, (160, 130, 80), width=10)
    elif element == "bambu":
        weapon_staff(d, 520, 200, 800, (80, 60, 30), pal["accent"][0])
    elif element == "baja":
        weapon_sword(d, 540, 680, 720, 380, (200, 200, 210), (160, 160, 170), width=8)
    else:
        weapon_sword(d, 500, 700, 650, 450, (210, 220, 228))

    img = rim(img, pal["rim"], 8)
    img = shadow(img, 920, 360, 44)
    save(img, f"sprite_{name}.png")


def gen_cultist_variant(name, element, variant_id):
    """Cultist: robed figure with elemental effects."""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pal = PALETTES[element]
    base_color = pal["base"][variant_id % len(pal["base"])]

    cx = 320
    # Robes
    d.polygon([(220, 340), (420, 340), (500, 900), (140, 900)], fill=base_color)
    # Inner glow
    for y in (400, 520, 640, 760):
        d.arc([200, y - 30, 440, y + 80], 180, 360, fill=pal["accent"][0] + (180,), width=8)
    # Arms
    humanoid_arms(d, cx, 380, 580, tuple(max(0, c - 30) for c in base_color), spread=30)
    # Head with mask
    head_with_eyes(d, cx, 230, 70, tuple(max(0, c - 40) for c in base_color), glow=pal["accent"][0] + (120,))
    # Elemental aura
    if element == "api":
        for i in range(6):
            d.polygon([(390 + i * 3, 500), (400 + i * 3, 350 - i * 15), (410 + i * 3, 500)], fill=pal["accent"][0] + (200 - i * 30,))
    elif element == "air":
        for x, y, r, a in [(280, 680, 120, 90), (360, 720, 100, 70)]:
            layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            ld = ImageDraw.Draw(layer)
            ld.ellipse([x - r, y - r, x + r, y + r], fill=pal["accent"][0] + (a,))
            layer = layer.filter(ImageFilter.GaussianBlur(30))
            img = Image.alpha_composite(img, layer)
    elif element == "tanah":
        for i in range(5):
            d.ellipse([200 + i * 60, 850, 250 + i * 60, 900], fill=pal["accent"][0])
    elif element == "bambu":
        for x in [150, 490]:
            d.rectangle([x - 5, 300, x + 5, 800], fill=pal["accent"][0])
            for y in range(320, 780, 60):
                d.ellipse([x - 20, y - 10, x + 20, y + 10], fill=pal["accent"][0])
    elif element == "baja":
        for i in range(4):
            d.rectangle([200 + i * 70, 380, 220 + i * 70, 880], fill=pal["accent"][0])

    img = rim(img, pal["rim"], 8)
    img = shadow(img, 930, 340, 40)
    save(img, f"sprite_{name}.png")


def gen_beast_variant(name, element, variant_id):
    """Beast: quadrupedal or low-slung creature."""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pal = PALETTES[element]
    base_color = pal["base"][variant_id % len(pal["base"])]
    accent = pal["accent"][variant_id % len(pal["accent"])]

    cx = 320
    # Body mass
    d.ellipse([140, 450, 500, 850], fill=base_color)
    d.ellipse([180, 480, 460, 830], fill=accent)
    # Legs
    for x in [180, 260, 380, 460]:
        d.rectangle([x - 25, 780, x + 25, 930], fill=tuple(max(0, c - 30) for c in base_color))
    # Head
    head_with_eyes(d, cx, 520, 70, base_color)
    # Elemental features
    if element == "api":
        d.polygon([(400, 500), (550, 400), (450, 450)], fill=pal["accent"][0])
        for i in range(5):
            d.line([(420 + i * 5, 480), (460 + i * 5, 380 - i * 10)], fill=pal["accent"][0], width=4)
    elif element == "air":
        for x, y, r, a in [(260, 720, 100, 80), (380, 740, 100, 80)]:
            layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            ld = ImageDraw.Draw(layer)
            ld.ellipse([x - r, y - r, x + r, y + r], fill=pal["accent"][0] + (a,))
            layer = layer.filter(ImageFilter.GaussianBlur(25))
            img = Image.alpha_composite(img, layer)
    elif element == "tanah":
        for i in range(6):
            d.ellipse([180 + i * 40, 500, 240 + i * 40, 560], fill=pal["accent"][0])
    elif element == "bambu":
        for x in [120, 200, 440, 520]:
            d.rectangle([x - 4, 400, x + 4, 700], fill=pal["accent"][0])
            d.ellipse([x - 15, 380, x + 15, 420], fill=pal["accent"][0])
    elif element == "baja":
        d.ellipse([260, 480, 380, 580], fill=pal["accent"][0])
        d.ellipse([280, 500, 360, 560], fill=pal["base"][0])

    img = rim(img, pal["rim"], 8)
    img = shadow(img, 940, 380, 48)
    save(img, f"sprite_{name}.png")


def gen_spirit_variant(name, element, variant_id):
    """Spirit: ethereal, vaporous form."""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    pal = PALETTES[element]
    base_color = pal["base"][variant_id % len(pal["base"])]
    accent = pal["accent"][variant_id % len(pal["accent"])]

    cx = 320
    # Vapor trails
    for x, y, r, a in [(cx, 700, 180, 100), (cx - 80, 800, 200, 70), (cx + 80, 780, 180, 70)]:
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        ld.ellipse([x - r, y - r, x + r, y + r], fill=base_color + (a,))
        layer = layer.filter(ImageFilter.GaussianBlur(50))
        img = Image.alpha_composite(img, layer)
    d = ImageDraw.Draw(img)
    # Humanoid vapor
    d.polygon([(240, 360), (400, 360), (460, 880), (180, 880)], fill=base_color + (200,))
    # Face
    d.ellipse([270, 220, 370, 360], fill=accent + (220,))
    d.ellipse([290, 260, 320, 290], fill=(30, 20, 20, 255))
    d.ellipse([320, 260, 350, 290], fill=(30, 20, 20, 255))
    # Arms
    humanoid_arms(d, cx, 380, 580, accent + (180,), spread=50)

    img = rim(img, tuple(min(255, c + 60) for c in accent), 8)
    img = shadow(img, 940, 320, 36)
    save(img, f"sprite_{name}.png")


def gen_construct_variant(name, element, variant_id):
    """Construct: mechanical/stone guardian."""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pal = PALETTES[element]
    base_color = pal["base"][variant_id % len(pal["base"])]
    accent = pal["accent"][variant_id % len(pal["accent"])]

    cx = 320
    # Cape
    d.polygon([(240, 360), (100, 880), (220, 920), (420, 920), (540, 840)], fill=tuple(max(0, c - 30) for c in base_color))
    # Legs
    d.rectangle([220, 760, 300, 920], fill=tuple(max(0, c - 20) for c in base_color))
    d.rectangle([340, 760, 420, 920], fill=tuple(max(0, c - 20) for c in base_color))
    # Torso
    d.polygon([(200, 380), (440, 380), (520, 900), (120, 900)], fill=base_color)
    d.polygon([(240, 410), (400, 410), (450, 700), (230, 700)], fill=accent)
    # Core/heart
    d.ellipse([300, 480, 340, 520], fill=pal["accent"][0] + (200,))
    # Shoulders
    d.ellipse([140, 360, 300, 540], fill=tuple(min(255, c + 20) for c in base_color))
    d.ellipse([340, 360, 500, 540], fill=tuple(min(255, c + 20) for c in base_color))
    # Helmet
    d.ellipse([270, 180, 370, 360], fill=tuple(min(255, c + 30) for c in base_color))
    d.rectangle([285, 230, 355, 340], fill=(30, 30, 36, 255))
    d.ellipse([300, 260, 340, 320], fill=pal["accent"][0] + (230,))
    # Weapon
    if element in ["baja", "fisik"]:
        weapon_sword(d, 520, 300, 700, 800, (210, 220, 228), (170, 130, 80), width=10)
    elif element == "tanah":
        weapon_sword(d, 500, 600, 650, 850, (160, 130, 80), width=12)
    elif element == "bambu":
        weapon_staff(d, 520, 200, 850, (80, 60, 30), pal["accent"][0])

    img = rim(img, tuple(min(255, c + 40) for c in accent), 10)
    img = shadow(img, 930, 420, 52)
    save(img, f"sprite_{name}.png")


# ============================================================
# BOSS VARIANTS
# ============================================================

def gen_boss_variant(name, element, variant_id):
    """Major boss with unique silhouette."""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pal = PALETTES[element]
    base_color = pal["base"][variant_id % len(pal["base"])]
    accent = pal["accent"][variant_id % len(pal["accent"])]

    cx = 320
    # Grand cape
    d.polygon([(220, 320), (60, 860), (180, 940), (460, 940), (580, 800)], fill=tuple(max(0, c - 40) for c in base_color))
    # Legs
    d.rectangle([200, 740, 280, 920], fill=tuple(max(0, c - 30) for c in base_color))
    d.rectangle([360, 740, 440, 920], fill=tuple(max(0, c - 30) for c in base_color))
    # Torso
    d.polygon([(180, 360), (460, 360), (580, 900), (60, 900)], fill=base_color)
    d.polygon([(230, 390), (410, 390), (500, 720), (200, 720)], fill=accent)
    # Elemental core
    d.ellipse([290, 460, 350, 520], fill=pal["accent"][0] + (255,))
    d.ellipse([280, 450, 360, 530], outline=pal["accent"][0], width=8)
    # Shoulders
    d.ellipse([120, 340, 320, 560], fill=tuple(min(255, c + 20) for c in base_color))
    d.ellipse([320, 340, 520, 560], fill=tuple(min(255, c + 20) for c in base_color))
    # Helmet with horns/crown
    d.ellipse([260, 160, 380, 360], fill=tuple(min(255, c + 30) for c in base_color))
    d.rectangle([275, 220, 365, 340], fill=(25, 25, 32, 255))
    d.ellipse([290, 250, 350, 330], fill=pal["accent"][0] + (255,))
    # Horns
    d.polygon([(280, 200), (220, 60), (280, 170)], fill=accent)
    d.polygon([(360, 200), (420, 60), (360, 170)], fill=accent)
    # Elemental wings/ornaments
    if element == "api":
        for i in range(8):
            d.polygon([(480 + i * 15, 400), (600 + i * 10, 300 - i * 20), (500 + i * 15, 400)], fill=pal["accent"][0] + (200 - i * 20,))
    elif element == "air":
        for x, y, r in [(520, 400, 120), (120, 400, 120)]:
            layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            ld = ImageDraw.Draw(layer)
            ld.ellipse([x - r, y - r, x + r, y + r], fill=pal["accent"][0] + (80,))
            layer = layer.filter(ImageFilter.GaussianBlur(30))
            img = Image.alpha_composite(img, layer)
    elif element == "tanah":
        for i in range(6):
            d.ellipse([150 + i * 60, 400, 230 + i * 60, 520], fill=pal["accent"][0] + (180,))
    elif element == "bambu":
        for x in [80, 560]:
            d.rectangle([x - 8, 200, x + 8, 700], fill=pal["accent"][0])
            for y in [280, 420, 560]:
                d.ellipse([x - 30, y - 15, x + 30, y + 15], fill=pal["accent"][0])
    elif element == "baja":
        for i in range(4):
            d.rectangle([180 + i * 90, 380, 200 + i * 90, 880], fill=pal["accent"][0])

    # Massive weapon
    weapon_sword(d, 580, 250, 820, 900, (220, 230, 240), (180, 140, 90), width=12)
    d.rectangle([560, 230, 600, 280], fill=accent)

    img = rim(img, tuple(min(255, c + 50) for c in accent), 12)
    img = shadow(img, 940, 460, 56)
    save(img, f"sprite_{name}.png")


# ============================================================
# MAIN GENERATION
# ============================================================

if __name__ == "__main__":
    print("Generating enemy variants...")

    # Bandits (fisik, api, air, tanah, bambu, baja) x 3 variants each
    for elem in ["fisik", "api", "air", "tanah", "bambu", "baja"]:
        for v in range(3):
            gen_bandit_variant(f"bandit_{elem}_{v}", elem, v)

    # Cultists x 2 variants each
    for elem in ["api", "air", "tanah", "bambu", "baja"]:
        for v in range(2):
            gen_cultist_variant(f"cultist_{elem}_{v}", elem, v)

    # Beasts x 2 variants each
    for elem in ["api", "air", "tanah", "bambu"]:
        for v in range(2):
            gen_beast_variant(f"beast_{elem}_{v}", elem, v)

    # Spirits x 2 variants each
    for elem in ["api", "air", "tanah", "bambu", "baja"]:
        for v in range(2):
            gen_spirit_variant(f"spirit_{elem}_{v}", elem, v)

    # Constructs x 2 variants each
    for elem in ["tanah", "baja", "bambu"]:
        for v in range(2):
            gen_construct_variant(f"construct_{elem}_{v}", elem, v)

    # Bosses x 1 each
    for elem in ["api", "air", "tanah", "bambu", "baja", "fisik"]:
        gen_boss_variant(f"boss_{elem}", elem, 0)

    print("All enemy variants generated!")
