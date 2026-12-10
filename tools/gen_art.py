#!/usr/bin/env python3
"""Generates the original ink-wash backgrounds and icons for Siluh Renceng.

Run with: python3 tools/gen_art.py
Outputs go to assets/art and assets/icons. All art is generated for this project.
"""

import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H = 1920, 1080
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "assets", "art")
ICONS = os.path.join(ROOT, "assets", "icons")
os.makedirs(ART, exist_ok=True)
os.makedirs(ICONS, exist_ok=True)

RNG = random.Random(7)


def clamp(v, a=0.0, b=1.0):
    return max(a, min(b, v))


def mix(c1, c2, t):
    return tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3))


def hexrgb(s):
    s = s.lstrip("#")
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def vgrad(top, bottom, w=W, h=H):
    top = hexrgb(top) if isinstance(top, str) else top
    bottom = hexrgb(bottom) if isinstance(bottom, str) else bottom
    col = np.zeros((h, w, 3), dtype=np.float32)
    for i in range(3):
        col[:, :, i] = np.linspace(top[i], bottom[i], h, dtype=np.float32)[:, None]
    return Image.fromarray(np.clip(col, 0, 255).astype(np.uint8), "RGB").convert("RGBA")


def noise_layer(w=W, h=H, scale=8, octaves=4, seed=1, alpha=18):
    rng = np.random.default_rng(seed)
    small = rng.random((max(2, h // scale), max(2, w // scale)), dtype=np.float32)
    img = Image.fromarray((small * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    arr = np.asarray(img, dtype=np.float32) / 255.0
    for o in range(1, octaves):
        s = scale * (2 ** o)
        small = rng.random((max(2, h // s), max(2, w // s)), dtype=np.float32)
        img = Image.fromarray((small * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
        arr = arr * 0.65 + (np.asarray(img, dtype=np.float32) / 255.0) * 0.35
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    pixels = np.zeros((h, w, 4), dtype=np.uint8)
    pixels[:, :, :3] = 20
    pixels[:, :, 3] = (arr * alpha).astype(np.uint8)
    return Image.fromarray(pixels, "RGBA")


def radial_glow(w, h, center, radius, color, strength=120):
    y, x = np.ogrid[:h, :w]
    cx, cy = center
    dist = np.sqrt((x - cx) ** 2 + (y - cy) ** 2) / max(1.0, radius)
    alpha = np.clip(1.0 - dist, 0, 1) ** 2 * strength
    layer = np.zeros((h, w, 4), dtype=np.uint8)
    layer[:, :, 0] = color[0]
    layer[:, :, 1] = color[1]
    layer[:, :, 2] = color[2]
    layer[:, :, 3] = alpha.astype(np.uint8)
    return Image.fromarray(layer, "RGBA")


def ridge(base_y, amp, color, seed=0, freqs=((1, 0.035), (3, 0.018), (7, 0.008)), roughness=1.0):
    rng = random.Random(seed)
    pts = [(0, H)]
    x = 0
    while x <= W:
        y = base_y
        for f, a in freqs:
            y -= math.sin(x * f * 0.0035 + rng.uniform(0, 6.28)) * amp * a
        y += rng.uniform(-amp * 0.12, amp * 0.12) * roughness
        pts.append((x, y))
        x += 8
    pts.append((W, H))
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon(pts, fill=color + (255,))
    return img.filter(ImageFilter.GaussianBlur(1.2))


def ridge_line(base_y, amp, color, seed=0, width=3):
    rng = random.Random(seed + 99)
    pts = []
    x = 0
    while x <= W:
        y = base_y
        for f, a in ((1, 0.04), (3, 0.02), (7, 0.01)):
            y -= math.sin(x * f * 0.0035 + rng.uniform(0, 6.28)) * amp * a
        pts.append((x, y))
        x += 8
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.line(pts, fill=color + (220,), width=width, joint="curve")
    return img.filter(ImageFilter.GaussianBlur(1.0))


def mist_band(y, height, color=(210, 200, 220), strength=70, blur=40, seed=0):
    rng = random.Random(seed)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for i in range(18):
        x = rng.uniform(-200, W)
        rw = rng.uniform(350, 1000)
        ry = y + rng.uniform(-height * 0.35, height * 0.35)
        alpha = rng.randint(int(strength * 0.25), strength)
        d.ellipse([x, ry - height * 0.12, x + rw, ry + height * 0.12], fill=color + (alpha,))
    return img.filter(ImageFilter.GaussianBlur(blur))


def stars(seed=3, count=180, y_max=520):
    rng = random.Random(seed)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for _ in range(count):
        x = rng.uniform(0, W)
        y = rng.uniform(0, y_max)
        r = rng.uniform(0.5, 2.2)
        a = rng.randint(40, 190)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(235, 230, 220, a))
    return img.filter(ImageFilter.GaussianBlur(0.35))


def moon(cx, cy, radius, color=(232, 224, 205), glow=240):
    img = radial_glow(W, H, (cx, cy), radius * 4.2, (235, 225, 200), glow)
    d = ImageDraw.Draw(img)
    d.ellipse([cx - radius, cy - radius, cx + radius, cy + radius], fill=color + (245,))
    # subtle crateres / ink wash
    rng = random.Random(11)
    for _ in range(18):
        a = rng.uniform(0, 6.28)
        r = rng.uniform(0, radius * 0.75)
        x, y = cx + math.cos(a) * r, cy + math.sin(a) * r
        rr = rng.uniform(radius * 0.02, radius * 0.10)
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=(205, 196, 178, 40))
    return img


def bamboo(draw, x, base_y, height, color, width=5, lean=0.0, leaves=14, alpha=230):
    rng = random.Random(int(x * 13 + height))
    top_x = x + lean
    top_y = base_y - height
    draw.line([(x, base_y), (top_x, top_y)], fill=color + (alpha,), width=width)
    # segments
    segs = 7
    for i in range(1, segs):
        t = i / segs
        px = x + (top_x - x) * t
        py = base_y - height * t
        draw.line([(px - width * 0.7, py), (px + width * 0.7, py)], fill=color + (alpha,), width=max(2, width - 2))
    for i in range(leaves):
        t = rng.uniform(0.35, 0.98)
        px = x + (top_x - x) * t
        py = base_y - height * t
        side = -1 if i % 2 == 0 else 1
        ln = rng.uniform(40, 130)
        ang = rng.uniform(-1.1, 1.1) * side
        ex = px + math.cos(ang) * ln
        ey = py + math.sin(ang) * ln * 0.55 - 20
        draw.ellipse([px - 2, py - 2, px + 2, py + 2], fill=color + (alpha,))
        draw.line([px, py, ex, ey], fill=color + (alpha,), width=max(2, width // 2))
        # leaf
        draw.ellipse([ex, ey - 6, ex + ln * 0.25, ey + 6], fill=color + (alpha // 2,))


def pine(draw, x, base_y, h, color, trunk=(50, 42, 36)):
    draw.line([(x, base_y), (x + 2, base_y - h * 0.22)], fill=trunk + (255,), width=max(3, h // 40))
    layers = 6
    for i in range(layers):
        t = i / layers
        yy = base_y - h * (0.18 + t * 0.72)
        half = h * (0.30 - t * 0.21)
        draw.line([(x - half, yy), (x + half, yy)], fill=color + (245,), width=max(3, int(h * 0.025)))
        draw.line([(x, yy), (x - half * 0.45, yy - h * 0.075)], fill=color + (245,), width=max(2, int(h * 0.012)))
        draw.line([(x, yy), (x + half * 0.45, yy - h * 0.075)], fill=color + (245,), width=max(2, int(h * 0.012)))


def pagoda(draw, x, base_y, h, color=(8, 9, 13), roof=(4, 5, 8)):
    # body
    draw.rectangle([x - h * 0.055, base_y - h * 0.72, x + h * 0.055, base_y], fill=color + (255,))
    for i in range(3):
        yy = base_y - h * (0.18 + i * 0.18)
        draw.rectangle([x - h * (0.035 + i * 0.008), yy, x + h * (0.035 + i * 0.008), yy + h * 0.14], fill=color + (255,))
    # roofs
    for i in range(3):
        yy = base_y - h * (0.70 - i * 0.18)
        half = h * (0.20 + i * 0.10)
        d = h * 0.10
        draw.polygon([
            (x - half * 1.35, yy), (x - half * 0.9, yy - d),
            (x + half * 0.9, yy - d), (x + half * 1.35, yy),
            (x + half * 0.55, yy + h * 0.035), (x - half * 0.55, yy + h * 0.035),
        ], fill=roof + (255,))
    # finial
    draw.line([(x, base_y - h * 1.02), (x, base_y - h * 0.92)], fill=roof + (255,), width=3)


def temple_ground(draw, y, color, seed=0):
    rng = random.Random(seed)
    pts = [(0, H)]
    x = 0
    while x <= W:
        pts.append((x, y + rng.uniform(-18, 18)))
        x += rng.randint(80, 220)
    pts.append((W, H))
    draw.polygon(pts, fill=color + (255,))


def vignette(img, strength=0.55):
    w, h = img.size
    y, x = np.ogrid[:h, :w]
    cx, cy = w / 2, h / 2
    dist = np.sqrt(((x - cx) / (w * 0.62)) ** 2 + ((y - cy) / (h * 0.62)) ** 2)
    a = np.clip((dist - 0.45) / 0.75, 0, 1) ** 1.5 * strength * 255
    layer = np.zeros((h, w, 4), dtype=np.uint8)
    layer[:, :, 3] = a.astype(np.uint8)
    return Image.alpha_composite(img, Image.fromarray(layer, "RGBA"))


def grain(img, amount=10, seed=2):
    arr = np.asarray(img.convert("RGBA")).astype(np.int16)
    rng = np.random.default_rng(seed)
    n = rng.normal(0, amount, (arr.shape[0], arr.shape[1], 1))
    arr[:, :, :3] = np.clip(arr[:, :, :3] + n, 0, 255)
    return Image.fromarray(arr.astype(np.uint8), "RGBA")


def save(img, name):
    path = os.path.join(ART, name)
    img.convert("RGB").save(path, quality=92)
    print("saved", path)


def base_sky(top, bottom):
    return vgrad(top, bottom)


# ---------------------------------------------------------------- areas

def area1():
    img = base_sky("#3b3444", "#d69a67")
    # low sun haze
    img = Image.alpha_composite(img, radial_glow(W, H, (1280, 760), 700, (242, 183, 116), 95))
    img = Image.alpha_composite(img, stars(4, 80, 240))
    img = Image.alpha_composite(img, ridge(650, 150, hexrgb("#6e5350"), 11, roughness=0.8))
    img = Image.alpha_composite(img, ridge_line(648, 150, (235, 190, 145), 12, 3))
    img = Image.alpha_composite(img, ridge(790, 180, hexrgb("#4b3f44"), 21, roughness=1.0))
    img = Image.alpha_composite(img, ridge(930, 190, hexrgb("#332c35"), 31, roughness=1.1))
    img = Image.alpha_composite(img, mist_band(820, 220, (224, 177, 139), 55, 45, 3))
    # dry cliffs / pass
    img = Image.alpha_composite(img, ridge(980, 120, hexrgb("#241f26"), 41, roughness=1.2))
    d = ImageDraw.Draw(img)
    # distant bridge
    bx, by = 1390, 865
    d.arc([bx - 220, by - 120, bx + 220, by + 90], 200, 340, fill=(38, 30, 31, 230), width=10)
    d.line([(bx - 210, by - 42), (bx + 210, by - 42)], fill=(44, 35, 34, 230), width=6)
    for i in range(-2, 3):
        d.line([(bx + i * 80, by - 40), (bx + i * 80, by + 90)], fill=(36, 30, 31, 200), width=5)
    # pines
    for x, s in [(240, 420), (330, 330), (1560, 390), (1660, 300), (1140, 250)]:
        pine(d, x, 1010 if x < 600 else 1030, s, (20, 24, 24))
    # bamboo cluster left
    for i, (x, h) in enumerate([(120, 620), (170, 540), (215, 690), (255, 470)]):
        bamboo(d, x, 1050, h, (24, 32, 30), 5, lean=(-30 + i * 12), leaves=12, alpha=225)
    # ground
    temple_ground(d, 980, (28, 24, 26), 5)
    # foreground rocks
    rng = random.Random(9)
    for i in range(18):
        x = rng.uniform(0, W)
        y = rng.uniform(990, 1080)
        rw = rng.uniform(60, 220)
        rh = rng.uniform(18, 60)
        d.ellipse([x - rw, y - rh, x + rw, y + rh], fill=(17, 16, 18, 245))
    img = Image.alpha_composite(img, mist_band(950, 190, (230, 190, 150), 40, 55, 8))
    img = vignette(img, 0.62)
    img = grain(img, 9, 12)
    save(img, "bg_area1.png")


def area2():
    img = base_sky("#101424", "#7b6d93")
    img = Image.alpha_composite(img, stars(8, 260, 620))
    img = Image.alpha_composite(img, moon(1450, 300, 105, (228, 220, 204), 220))
    img = Image.alpha_composite(img, ridge(560, 150, hexrgb("#34304c"), 51, roughness=0.9))
    img = Image.alpha_composite(img, ridge(680, 170, hexrgb("#2a2740"), 61, roughness=1.0))
    img = Image.alpha_composite(img, ridge(810, 180, hexrgb("#211f33"), 71, roughness=1.1))
    img = Image.alpha_composite(img, mist_band(760, 260, (168, 154, 196), 85, 55, 5))
    img = Image.alpha_composite(img, ridge(900, 140, hexrgb("#191828"), 81, roughness=1.15))
    d = ImageDraw.Draw(img)
    # pines
    for x, s in [(210, 470), (300, 380), (1680, 440), (1780, 360), (1240, 260), (1320, 220)]:
        pine(d, x, 1020 if x < 600 or x > 1500 else 1010, s, (12, 14, 22))
    # bamboo on right
    for i, (x, h) in enumerate([(1830, 700), (1880, 620), (1920, 540)]):
        bamboo(d, x, 1080, h, (16, 20, 26), 6, lean=(-20 + i * 8), leaves=14, alpha=230)
    # ground
    temple_ground(d, 960, (15, 16, 24), 6)
    # foreground mist
    img = Image.alpha_composite(img, mist_band(930, 240, (140, 132, 176), 70, 60, 12))
    img = vignette(img, 0.72)
    img = grain(img, 11, 22)
    save(img, "bg_area2.png")


def area3():
    img = base_sky("#070910", "#2a2430")
    img = Image.alpha_composite(img, moon(560, 250, 120, (214, 203, 182), 190))
    img = Image.alpha_composite(img, ridge(540, 150, hexrgb("#141520"), 91, roughness=1.0))
    img = Image.alpha_composite(img, ridge(660, 170, hexrgb("#10111b"), 101, roughness=1.1))
    img = Image.alpha_composite(img, ridge(800, 180, hexrgb("#0b0c13"), 111, roughness=1.2))
    img = Image.alpha_composite(img, mist_band(780, 300, (90, 86, 112), 80, 65, 13))
    d = ImageDraw.Draw(img)
    # pagoda on a hill
    pagoda(d, 1290, 880, 360, (7, 8, 13), (3, 4, 7))
    # stone stairs
    for i in range(9):
        y = 900 + i * 24
        w = 420 + i * 60
        d.rectangle([960 - w // 2, y, 960 + w // 2, y + 20], fill=(18, 18, 24, 245))
    # lanterns
    for x, y, s in [(760, 830, 34), (1180, 810, 28), (1420, 880, 38), (700, 900, 26)]:
        d.ellipse([x - s, y - s, x + s, y + s], fill=(196, 72, 52, 240))
        d.ellipse([x - s * 0.45, y - s * 0.45, x + s * 0.45, y + s * 0.45], fill=(240, 154, 96, 220))
    # pines
    for x, s in [(260, 430), (360, 340), (1580, 460), (1680, 350)]:
        pine(d, x, 1010, s, (8, 9, 14))
    # foreground rocks and grass
    temple_ground(d, 960, (10, 11, 16), 7)
    rng = random.Random(17)
    for i in range(35):
        x = rng.uniform(0, W)
        y = rng.uniform(980, 1080)
        rw = rng.uniform(20, 100)
        rh = rng.uniform(6, 26)
        d.ellipse([x - rw, y - rh, x + rw, y + rh], fill=(8, 8, 12, 255))
    img = Image.alpha_composite(img, mist_band(900, 220, (84, 82, 108), 75, 60, 21))
    img = vignette(img, 0.8)
    img = grain(img, 12, 33)
    save(img, "bg_area3.png")


def cave_bg():
    img = base_sky("#05080c", "#151a24")
    img = Image.alpha_composite(img, mist_band(400, 500, (40, 50, 60), 80, 80, 11))
    d = ImageDraw.Draw(img)
    # cave walls
    d.polygon([(0, 1080), (0, 200), (300, 150), (600, 220), (900, 180), (1200, 250), (1500, 200), (1920, 220), (1920, 1080), (0, 1080)], fill=(18, 22, 28, 255))
    d.polygon([(0, 1080), (0, 400), (300, 350), (600, 420), (900, 380), (1200, 450), (1500, 400), (1920, 420), (1920, 1080), (0, 1080)], fill=(14, 18, 24, 255))
    # stalactites
    for x, h in [(200, 320), (450, 280), (700, 340), (950, 260), (1200, 300), (1450, 360), (1700, 280)]:
        d.polygon([(x - 30, 180), (x, 180 + h), (x + 30, 180)], fill=(40, 44, 52, 255))
        d.polygon([(x - 20, 180), (x, 180 + h - 40), (x + 20, 180)], fill=(60, 66, 76, 255))
    # stalagmites
    for x, h in [(180, 200), (400, 240), (680, 180), (880, 220), (1150, 260), (1400, 200), (1650, 240)]:
        d.polygon([(x - 25, 1080), (x, 1080 - h), (x + 25, 1080)], fill=(36, 40, 48, 255))
    # glowing crystals
    for x, y, r in [(380, 680, 28), (820, 720, 22), (1100, 800, 32), (1580, 650, 24), (1720, 780, 20)]:
        glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        gd = ImageDraw.Draw(glow)
        gd.ellipse([x - r * 3, y - r * 3, x + r * 3, y + r * 3], fill=(120, 200, 220, 60))
        glow = glow.filter(ImageFilter.GaussianBlur(25))
        img = Image.alpha_composite(img, glow)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(180, 240, 255, 255))
    # underground pool
    pool_pts = [(0, 1080), (300, 900), (800, 880), (1200, 890), (1700, 900), (1920, 920), (1920, 1080), (0, 1080)]
    d.polygon(pool_pts, fill=(10, 30, 50, 255))
    d.ellipse([300, 860, 1600, 980], fill=(20, 60, 100, 255))
    # water reflection
    for i in range(5):
        d.ellipse([400 + i * 250, 870 + i * 10, 800 + i * 250, 910 + i * 10], fill=(60, 140, 180, 40))
    img = vignette(img, 0.88)
    img = grain(img, 14, 61)
    save(img, "bg_cave.png")


def forest_interior_bg():
    img = base_sky("#0a180e", "#1e3a2a")
    img = Image.alpha_composite(img, mist_band(300, 500, (60, 100, 70), 70, 70, 21))
    d = ImageDraw.Draw(img)
    # massive tree trunks
    for x, base_y, w, h in [(100, 1080, 180, 900), (350, 1080, 140, 800), (600, 1080, 160, 850), (900, 1080, 150, 780), (1200, 1080, 170, 880), (1500, 1080, 140, 820), (1750, 1080, 160, 860)]:
        d.rectangle([x, base_y - h, x + w, base_y], fill=(40, 30, 24, 255))
        # bark lines
        for y in range(base_y - h, base_y, 40):
            d.line([(x, y), (x + w, y + 10)], fill=(50, 38, 30, 255), width=2)
    # canopy layer
    d.pieslice([0, -200, 1920, 800], 0, 180, fill=(16, 40, 24, 255))
    d.pieslice([0, -100, 1920, 700], 0, 180, fill=(24, 50, 32, 255))
    # hanging vines
    for x in range(50, 1870, 120):
        for y in range(100, 600, 80):
            d.line([(x + random.randint(-10, 10), y), (x + random.randint(-15, 15), y + 200)], fill=(50, 100, 50, 180), width=3)
    # shafts of light
    for x, y, w, h in [(200, 0, 120, 900), (800, 0, 100, 900), (1400, 0, 140, 900)]:
        shaft = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        sd = ImageDraw.Draw(shaft)
        sd.polygon([(x, 0), (x + w, 0), (x + w + 200, 1080), (x - 200, 1080)], fill=(120, 180, 100, 15))
        shaft = shaft.filter(ImageFilter.GaussianBlur(60))
        img = Image.alpha_composite(img, shaft)
    # forest floor
    for i in range(80):
        x = random.randint(0, W)
        y = random.randint(900, 1080)
        rw = random.randint(10, 50)
        rh = random.randint(3, 12)
        d.ellipse([x - rw, y - rh, x + rw, y + rh], fill=(20, 40, 24, 255))
    img = vignette(img, 0.85)
    img = grain(img, 12, 41)
    save(img, "bg_forest_interior.png")


def temple_interior_bg():
    img = base_sky("#0c0a08", "#241e18")
    img = Image.alpha_composite(img, mist_band(200, 400, (60, 40, 30), 60, 50, 31))
    d = ImageDraw.Draw(img)
    # massive columns
    for x in [150, 450, 750, 1050, 1350, 1650]:
        d.rectangle([x, 200, x + 120, 1080], fill=(40, 34, 28, 255))
        # column details
        d.ellipse([x - 10, 180, x + 130, 220], fill=(30, 26, 22, 255))
        d.ellipse([x - 10, 1050, x + 130, 1080], fill=(30, 26, 22, 255))
        for y in range(250, 1050, 120):
            d.ellipse([x - 5, y, x + 125, y + 10], fill=(50, 42, 36, 255))
    # altar at back
    d.polygon([(600, 300), (1320, 300), (1400, 500), (520, 500)], fill=(36, 30, 26, 255))
    # glowing runes on floor
    for x, y in [(800, 600), (650, 720), (950, 720), (800, 840)]:
        rune = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        rd = ImageDraw.Draw(rune)
        rd.ellipse([x - 80, y - 80, x + 80, y + 80], fill=(180, 160, 100, 80))
        rune = rune.filter(ImageFilter.GaussianBlur(20))
        img = Image.alpha_composite(img, rune)
        d.ellipse([x - 50, y - 50, x + 50, y + 50], fill=(200, 180, 120, 200))
        # rune symbol
        rd = ImageDraw.Draw(img)
        rd.line([(x, y - 40), (x, y + 40)], fill=(100, 60, 30, 255), width=4)
        rd.line([(x - 40, y), (x + 40, y)], fill=(100, 60, 30, 255), width=4)
        rd.line([(x - 30, y - 30), (x + 30, y + 30)], fill=(100, 60, 30, 255), width=3)
        rd.line([(x - 30, y + 30), (x + 30, y - 30)], fill=(100, 60, 30, 255), width=3)
    # hanging lanterns
    for x in [300, 600, 960, 1320, 1620]:
        d.line([(x, 180), (x, 320)], fill=(80, 60, 30, 255), width=4)
        lantern = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ld = ImageDraw.Draw(lantern)
        ld.ellipse([x - 40, 300, x + 40, 380], fill=(255, 180, 60, 200))
        lantern = lantern.filter(ImageFilter.GaussianBlur(15))
        img = Image.alpha_composite(img, lantern)
        d.ellipse([x - 30, 310, x + 30, 370], fill=(255, 220, 120, 255))
    img = vignette(img, 0.8)
    img = grain(img, 10, 21)
    save(img, "bg_temple_interior.png")


def valley_bg():
    img = base_sky("#0b1118", "#2b3b42")
    img = Image.alpha_composite(img, stars(15, 140, 520))
    img = Image.alpha_composite(img, moon(1450, 240, 128, (220, 226, 214), 210))
    img = Image.alpha_composite(img, ridge(560, 170, hexrgb("#1b2630"), 211, roughness=1.0))
    img = Image.alpha_composite(img, ridge(700, 190, hexrgb("#16202a"), 221, roughness=1.1))
    img = Image.alpha_composite(img, ridge(860, 210, hexrgb("#111a22"), 231, roughness=1.2))
    img = Image.alpha_composite(img, mist_band(760, 320, (120, 150, 158), 75, 70, 31))
    d = ImageDraw.Draw(img)
    temple_ground(d, 980, (8, 14, 18), 9)
    # broken bell on the hill, still humming with moonlight
    bx, by = 1280, 900
    d.polygon([(bx - 150, by - 430), (bx + 150, by - 430), (bx + 250, by - 80), (bx - 250, by - 80)], fill=(28, 30, 34, 255))
    d.ellipse([bx - 250, by - 160, bx + 250, by + 20], fill=(22, 24, 28, 255))
    d.line([(bx + 40, by - 420), (bx - 10, by - 300), (bx + 70, by - 190)], fill=(120, 130, 132, 220), width=6)
    d.ellipse([bx - 120, by - 150, bx + 120, by + 40], fill=(110, 205, 205, 255))
    d.ellipse([bx - 80, by - 115, bx + 80, by + 10], fill=(210, 245, 235, 255))
    d.rectangle([bx - 90, by - 60, bx + 90, by + 40], fill=(18, 20, 24, 255))
    # stone path down to the gate
    path_pts = [(0, 1080), (300, 1000), (620, 960), (900, 920), (1150, 900), (1500, 920), (1920, 1000), (1920, 1080), (0, 1080)]
    d.polygon(path_pts, fill=(24, 30, 34, 255))
    # bamboo and pines
    for x, h, lean in [(180, 760, -18), (260, 640, 12), (1680, 800, 14), (1760, 680, -10), (1560, 620, 18)]:
        bamboo(d, x, 1080, h, (16, 26, 26), 6, lean=lean, leaves=16, alpha=235)
    for x, s in [(420, 380), (1500, 420)]:
        pine(d, x, 1010, s, (8, 14, 16))
    rng = random.Random(77)
    for i in range(60):
        x = rng.uniform(0, W)
        y = rng.uniform(1000, 1080)
        rw = rng.uniform(18, 90)
        rh = rng.uniform(4, 22)
        d.ellipse([x - rw, y - rh, x + rw, y + rh], fill=(6, 12, 16, 255))
    img = Image.alpha_composite(img, mist_band(900, 240, (110, 140, 148), 65, 60, 41))
    img = vignette(img, 0.82)
    img = grain(img, 12, 55)
    save(img, "bg_area4.png")


def title_bg():
    img = base_sky("#141a2a", "#b17b63")
    img = Image.alpha_composite(img, stars(21, 190, 560))
    img = Image.alpha_composite(img, moon(1390, 290, 125, (230, 222, 202), 235))
    img = Image.alpha_composite(img, ridge(610, 160, hexrgb("#403746"), 121, roughness=0.9))
    img = Image.alpha_composite(img, ridge(730, 180, hexrgb("#2f2938"), 131, roughness=1.0))
    img = Image.alpha_composite(img, ridge(870, 190, hexrgb("#221d2b"), 141, roughness=1.1))
    img = Image.alpha_composite(img, mist_band(800, 260, (196, 160, 150), 70, 60, 17))
    d = ImageDraw.Draw(img)
    for x, s in [(300, 470), (400, 360), (1580, 500), (1690, 390)]:
        pine(d, x, 1030, s, (14, 14, 20))
    for i, (x, h) in enumerate([(140, 720), (195, 620), (240, 760), (285, 540)]):
        bamboo(d, x, 1080, h, (18, 22, 24), 6, lean=(-35 + i * 14), leaves=15, alpha=235)
    temple_ground(d, 980, (20, 19, 24), 8)
    img = Image.alpha_composite(img, mist_band(940, 220, (190, 160, 160), 55, 55, 31))
    img = vignette(img, 0.7)
    img = grain(img, 12, 44)
    save(img, "bg_title.png")


def map_bg():
    # Parchment map with ink contours, river and compass rose.
    img = vgrad("#ded0b0", "#cdbb97")
    d = ImageDraw.Draw(img, "RGBA")
    # subtle stains
    rng = random.Random(5)
    for _ in range(26):
        x, y = rng.uniform(0, W), rng.uniform(0, H)
        r = rng.uniform(80, 320)
        d.ellipse([x - r, y - r * 0.55, x + r, y + r * 0.55], fill=(150, 125, 86, rng.randint(4, 13)))
    # contour lines
    for layer, base, amp, col in [
        (1, 260, 90, (92, 76, 55, 55)),
        (2, 330, 110, (86, 70, 50, 50)),
        (3, 420, 120, (80, 64, 46, 48)),
        (4, 540, 130, (72, 58, 42, 45)),
    ]:
        pts = []
        for x in range(0, W + 20, 24):
            y = base + math.sin(x * 0.004 + layer) * amp + math.sin(x * 0.011 + layer * 2) * amp * 0.3
            pts.append((x, y))
        d.line(pts, fill=col, width=2)
    # river
    river = [(0, 900)]
    for x in range(0, W + 40, 40):
        river.append((x, 860 + math.sin(x * 0.0035) * 70 + math.sin(x * 0.011) * 24))
    river += [(W, 1080), (0, 1080)]
    d.polygon(river, fill=(150, 176, 176, 70))
    d.line(river[:-2], fill=(105, 132, 136, 110), width=3)
    # dotted route
    route = [(210, 840), (420, 760), (610, 700), (800, 690), (1000, 610), (1180, 560), (1360, 500), (1560, 430)]
    for i in range(len(route) - 1):
        x1, y1 = route[i]
        x2, y2 = route[i + 1]
        d.line([(x1, y1), (x2, y2)], fill=(96, 64, 44, 130), width=3)
        for t in [0.25, 0.5, 0.75]:
            x = x1 + (x2 - x1) * t
            y = y1 + (y2 - y1) * t
            d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(120, 78, 48, 180))
    # mountains
    for base, amp, col in [(380, 150, (112, 94, 70, 80)), (470, 170, (104, 86, 64, 75)), (600, 180, (94, 78, 58, 70))]:
        pts = [(0, H)]
        for x in range(0, W + 20, 30):
            pts.append((x, base + math.sin(x * 0.005) * amp + math.sin(x * 0.017) * amp * 0.3))
        pts += [(W, H)]
        d.polygon(pts, fill=col)
    # compass
    cx, cy, r = 1660, 260, 95
    d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=(90, 70, 50, 120), width=2)
    d.line([(cx, cy - r), (cx, cy + r)], fill=(90, 70, 50, 80), width=1)
    d.line([(cx - r, cy), (cx + r, cy)], fill=(90, 70, 50, 80), width=1)
    d.polygon([(cx, cy - r), (cx + 12, cy), (cx, cy + r), (cx - 12, cy)], fill=(110, 74, 48, 160))
    # title cartouche
    d.rectangle([120, 90, 620, 200], outline=(100, 76, 50, 150), width=2)
    d.rectangle([132, 102, 608, 188], outline=(100, 76, 50, 80), width=1)
    img = vignette(img, 0.35)
    img = grain(img, 8, 77)
    img.convert("RGB").save(os.path.join(ART, "map_bg.png"), quality=92)
    print("saved map_bg.png")


# ---------------------------------------------------------------- icons

def icon(name, draw_fn, bg=None):
    size = 128
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    draw_fn(d, size)
    img = img.filter(ImageFilter.GaussianBlur(0.2))
    img.save(os.path.join(ICONS, name + ".png"))
    print("icon", name)


def ic_sword(d, s):
    c = (238, 226, 196)
    d.line([(s * 0.30, s * 0.76), (s * 0.72, s * 0.34)], fill=c, width=9, joint="curve")
    d.line([(s * 0.66, s * 0.30), (s * 0.78, s * 0.42)], fill=(205, 186, 148), width=3)
    d.polygon([(s * 0.34, s * 0.72), (s * 0.48, s * 0.76), (s * 0.40, s * 0.90)], fill=(150, 62, 52))
    d.line([(s * 0.55, s * 0.52), (s * 0.66, s * 0.44)], fill=(80, 68, 50), width=5)


def ic_camp(d, s):
    d.polygon([(s * 0.18, s * 0.74), (s * 0.50, s * 0.28), (s * 0.82, s * 0.74)], fill=(220, 205, 168), outline=(90, 68, 44))
    d.line([(s * 0.24, s * 0.70), (s * 0.50, s * 0.45), (s * 0.76, s * 0.70)], fill=(150, 110, 72), width=4)
    d.line([(s * 0.50, s * 0.45), (s * 0.50, s * 0.84)], fill=(120, 90, 60), width=5)


def ic_skull(d, s):
    d.ellipse([s * 0.26, s * 0.22, s * 0.74, s * 0.72], fill=(228, 216, 190))
    d.ellipse([s * 0.38, s * 0.42, s * 0.48, s * 0.54], fill=(40, 36, 32))
    d.ellipse([s * 0.58, s * 0.42, s * 0.68, s * 0.54], fill=(40, 36, 32))
    d.polygon([(s * 0.44, s * 0.62), (s * 0.56, s * 0.62), (s * 0.52, s * 0.84), (s * 0.40, s * 0.84)], fill=(200, 186, 158))
    d.line([(s * 0.47, s * 0.70), (s * 0.53, s * 0.70)], fill=(120, 110, 94), width=2)


def ic_scroll(d, s):
    d.rounded_rectangle([s * 0.26, s * 0.24, s * 0.74, s * 0.78], radius=12, fill=(222, 206, 172), outline=(110, 84, 54))
    d.line([(s * 0.36, s * 0.36), (s * 0.66, s * 0.36)], fill=(140, 112, 76), width=3)
    d.line([(s * 0.36, s * 0.48), (s * 0.62, s * 0.48)], fill=(140, 112, 76), width=3)
    d.line([(s * 0.36, s * 0.60), (s * 0.58, s * 0.60)], fill=(140, 112, 76), width=3)
    d.ellipse([s * 0.20, s * 0.42, s * 0.30, s * 0.52], fill=(166, 58, 48))
    d.ellipse([s * 0.74, s * 0.42, s * 0.84, s * 0.52], fill=(166, 58, 48))


def ic_qi(d, s):
    d.ellipse([s * 0.28, s * 0.32, s * 0.72, s * 0.76], outline=(170, 210, 205), width=6)
    d.ellipse([s * 0.40, s * 0.44, s * 0.60, s * 0.64], fill=(210, 236, 224))
    d.line([(s * 0.50, s * 0.18), (s * 0.50, s * 0.30)], fill=(190, 225, 220), width=4)
    d.line([(s * 0.50, s * 0.70), (s * 0.50, s * 0.82)], fill=(190, 225, 220), width=4)


def ic_moon(d, s):
    d.ellipse([s * 0.20, s * 0.16, s * 0.80, s * 0.76], outline=(226, 206, 160), width=12)
    d.ellipse([s * 0.44, s * 0.14, s * 0.92, s * 0.64], fill=(0, 0, 0, 0))
    d.ellipse([s * 0.66, s * 0.74, s * 0.80, s * 0.88], fill=(190, 168, 120, 220))


def ic_fire(d, s):
    d.polygon([(s * 0.50, s * 0.10), (s * 0.30, s * 0.50), (s * 0.50, s * 0.40), (s * 0.70, s * 0.50)], fill=(255, 140, 40), outline=(255, 80, 20))
    d.polygon([(s * 0.50, s * 0.20), (s * 0.38, s * 0.45), (s * 0.50, s * 0.38), (s * 0.62, s * 0.45)], fill=(255, 200, 80))
    d.ellipse([s * 0.40, s * 0.55, s * 0.60, s * 0.75], fill=(255, 100, 30))


def ic_water(d, s):
    d.ellipse([s * 0.25, s * 0.30, s * 0.75, s * 0.85], fill=(60, 160, 220))
    d.ellipse([s * 0.35, s * 0.25, s * 0.80, s * 0.70], fill=(0, 0, 0, 0))
    d.ellipse([s * 0.55, s * 0.65, s * 0.70, s * 0.80], fill=(140, 220, 240))


def ic_earth(d, s):
    d.rounded_rectangle([s * 0.20, s * 0.30, s * 0.80, s * 0.90], radius=12, fill=(100, 70, 40), outline=(60, 44, 28))
    d.line([(s * 0.30, s * 0.50), (s * 0.70, s * 0.50)], fill=(140, 100, 60), width=4)
    d.line([(s * 0.30, s * 0.65), (s * 0.70, s * 0.65)], fill=(140, 100, 60), width=3)
    d.line([(s * 0.40, s * 0.40), (s * 0.60, s * 0.80)], fill=(80, 60, 36), width=3)


def ic_bamboo(d, s):
    for x in [s * 0.30, s * 0.50, s * 0.70]:
        d.rectangle([x - 8, s * 0.20, x + 8, s * 0.80], fill=(50, 120, 50))
        d.ellipse([x - 18, s * 0.20 - 10, x + 18, s * 0.20 + 10], fill=(40, 100, 40))
        d.ellipse([x - 15, s * 0.50 - 10, x + 15, s * 0.50 + 10], fill=(40, 100, 40))
        d.ellipse([x - 20, s * 0.75 - 12, x + 20, s * 0.75 + 12], fill=(30, 80, 30))


def ic_metal(d, s):
    d.rounded_rectangle([s * 0.25, s * 0.25, s * 0.75, s * 0.75], radius=8, fill=(180, 180, 190), outline=(100, 100, 110))
    d.ellipse([s * 0.40, s * 0.40, s * 0.60, s * 0.60], fill=(140, 140, 150))
    d.line([(s * 0.30, s * 0.30), (s * 0.70, s * 0.70)], fill=(80, 80, 90), width=3)
    d.line([(s * 0.30, s * 0.70), (s * 0.70, s * 0.30)], fill=(80, 80, 90), width=3)


def ic_physical(d, s):
    d.polygon([(s * 0.50, s * 0.12), (s * 0.20, s * 0.88), (s * 0.80, s * 0.88)], fill=(200, 180, 140), outline=(120, 100, 70))
    d.line([(s * 0.50, s * 0.30), (s * 0.50, s * 0.70)], fill=(100, 80, 50), width=5)
    d.line([(s * 0.30, s * 0.55), (s * 0.70, s * 0.55)], fill=(100, 80, 50), width=5)


def ic_poison(d, s):
    d.ellipse([s * 0.25, s * 0.25, s * 0.75, s * 0.75], fill=(80, 160, 60), outline=(40, 100, 30))
    d.ellipse([s * 0.35, s * 0.35, s * 0.65, s * 0.65], fill=(0, 0, 0, 0))
    d.ellipse([s * 0.42, s * 0.42, s * 0.58, s * 0.58], fill=(100, 200, 80))
    d.line([(s * 0.50, s * 0.15), (s * 0.50, s * 0.28)], fill=(255, 255, 100), width=3)
    d.ellipse([s * 0.46, s * 0.08, s * 0.54, s * 0.16], fill=(255, 255, 100))


def ic_stun(d, s):
    d.polygon([(s * 0.50, s * 0.10), (s * 0.75, s * 0.40), (s * 0.85, s * 0.55), (s * 0.70, s * 0.45), (s * 0.90, s * 0.60), (s * 0.55, s * 0.55), (s * 0.50, s * 0.75), (s * 0.45, s * 0.55), (s * 0.10, s * 0.60), (s * 0.30, s * 0.45), (s * 0.15, s * 0.55), (s * 0.25, s * 0.40)], fill=(255, 220, 60), outline=(200, 140, 20))
    d.ellipse([s * 0.40, s * 0.38, s * 0.48, s * 0.46], fill=(40, 30, 20))
    d.ellipse([s * 0.52, s * 0.38, s * 0.60, s * 0.46], fill=(40, 30, 20))


def ic_heal(d, s):
    d.line([(s * 0.50, s * 0.15), (s * 0.50, s * 0.85)], fill=(255, 100, 100), width=8)
    d.line([(s * 0.15, s * 0.50), (s * 0.85, s * 0.50)], fill=(255, 100, 100), width=8)
    d.ellipse([s * 0.35, s * 0.35, s * 0.65, s * 0.65], fill=(0, 0, 0, 0))
    d.line([(s * 0.30, s * 0.50), (s * 0.70, s * 0.50)], fill=(255, 140, 140), width=6)
    d.line([(s * 0.50, s * 0.30), (s * 0.50, s * 0.70)], fill=(255, 140, 140), width=6)


def ic_qi_icon(d, s):
    d.ellipse([s * 0.20, s * 0.20, s * 0.80, s * 0.80], outline=(120, 220, 210), width=8)
    d.ellipse([s * 0.35, s * 0.35, s * 0.65, s * 0.65], fill=(180, 240, 230, 180))
    d.line([(s * 0.50, s * 0.10), (s * 0.50, s * 0.90)], fill=(100, 200, 190), width=3)
    d.ellipse([s * 0.45, s * 0.45, s * 0.55, s * 0.55], fill=(80, 220, 200))


if __name__ == "__main__":
    area1()
    area2()
    area3()
    valley_bg()
    cave_bg()
    forest_interior_bg()
    temple_interior_bg()
    title_bg()
    map_bg()
    icon("sword", ic_sword)
    icon("camp", ic_camp)
    icon("skull", ic_skull)
    icon("scroll", ic_scroll)
    icon("qi", ic_qi)
    icon("moon", ic_moon)
    icon("fire", ic_fire)
    icon("water", ic_water)
    icon("earth", ic_earth)
    icon("bamboo", ic_bamboo)
    icon("metal", ic_metal)
    icon("physical", ic_physical)
    icon("poison", ic_poison)
    icon("stun", ic_stun)
    icon("heal", ic_heal)
    icon("qi_icon", ic_qi_icon)
    print("done")