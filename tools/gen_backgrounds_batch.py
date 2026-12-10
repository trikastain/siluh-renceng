#!/usr/bin/env python3
"""Batch generate background variants for Siluh Renceng."""

import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "assets", "art")
os.makedirs(ART, exist_ok=True)

W, H = 1920, 1080
RNG = random.Random(99999)

def save(img, name):
    img.convert("RGB").save(os.path.join(ART, name), quality=92)
    print("saved", name)

def hexrgb(s):
    s = s.lstrip("#")
    return tuple(int(s[i:i+2], 16) for i in (0, 2, 4))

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
    layer.putdata([tuple(p) for p in pixels.reshape(-1, 4)])
    return layer

def ridge(base_y, amp, color, seed=0, freqs=((1, 0.035), (3, 0.018), (7, 0.008)), roughness=1.0):
    rng = np.random.default_rng(seed)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for f, a in freqs:
        x_vals = np.arange(W)
        noise = rng.normal(0, 1, W).astype(np.float32)
        # Smooth
        noise = np.convolve(noise, np.ones(max(1, int(10/f))) / max(1, int(10/f)), mode='same')
        y_vals = base_y + noise * amp * a * roughness
        y_vals = np.clip(y_vals, 0, H-1).astype(int)
        d = ImageDraw.Draw(img)
        for x, y in enumerate(y_vals):
            if y < H:
                d.line([(x, y), (x, H)], fill=color + (min(255, int(200 * a * roughness)),))
    return img.filter(ImageFilter.GaussianBlur(2))

def mist_band(y, height, color=(210, 200, 220), strength=70, blur=40, seed=0):
    rng = np.random.default_rng(seed)
    band = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # Generate noise at target resolution
    arr = rng.normal(0, 1, (height, W)).astype(np.float32)
    for o in range(3):
        s = 2 ** o
        small_h = max(2, height // s)
        small_w = max(2, W // s)
        small = rng.normal(0, 1, (small_h, small_w)).astype(np.float32)
        up = Image.fromarray((small * 127 + 127).astype(np.uint8)).resize((W, height), Image.BICUBIC)
        up_arr = np.asarray(up, dtype=np.float32) / 255.0
        arr = arr * 0.7 + up_arr * 0.3
    arr = np.clip(arr, 0, 1)
    # Create band image
    band = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    band_arr = np.zeros((height, W, 4), dtype=np.uint8)
    band_arr[:, :, :3] = color
    band_arr[:, :, 3] = (arr * strength).astype(np.uint8)
    band.paste(Image.fromarray(band_arr, "RGBA"), (0, y))
    return band.filter(ImageFilter.GaussianBlur(blur))

def stars(seed=3, count=180, y_max=520):
    rng = random.Random(seed)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for _ in range(count):
        x = rng.uniform(0, W)
        y = rng.uniform(0, y_max)
        s = rng.uniform(1, 3)
        alpha = rng.randint(100, 255)
        d.ellipse([x-s, y-s, x+s, y+s], fill=(255, 255, 240, alpha))
    return img

def moon(cx, cy, radius, color=(232, 224, 205), glow=240):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for r in range(radius + 60, radius, -2):
        a = int(glow * (1 - (r - radius) / 60) * 0.3)
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=color + (a,))
    d.ellipse([cx - radius, cy - radius, cx + radius, cy + radius], fill=color)
    return img

def vignette(img, strength=0.55):
    arr = np.asarray(img, dtype=np.float32)
    y_grad = np.linspace(1.0, 1.0 - strength, H)[:, None]
    x_grad = np.linspace(1.0, 1.0 - strength * 0.7, W)[None, :]
    vignette = y_grad * x_grad
    arr[:, :, :3] *= vignette[:, :, None]
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")

def grain(img, amount=10, seed=2):
    rng = np.random.default_rng(seed)
    arr = np.asarray(img, dtype=np.int16)
    noise = rng.normal(0, amount, arr.shape[:2]).astype(np.int16)
    arr[:, :, :3] += noise[:, :, None]
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")

def base_sky(top, bottom):
    img = vgrad(top, bottom)
    img = Image.alpha_composite(img, noise_layer(alpha=12, seed=5))
    return img

# ============================================================
# NEW BACKGROUNDS
# ============================================================

def valley_bg():
    img = base_sky("#0b1118", "#2b3b42")
    img = Image.alpha_composite(img, stars(15, 140, 520))
    img = Image.alpha_composite(img, moon(1450, 240, 128, (220, 226, 214), 210))
    img = Image.alpha_composite(img, ridge(560, 170, hexrgb("#1b2630"), 211, roughness=1.0))
    img = Image.alpha_composite(img, ridge(700, 190, hexrgb("#16202a"), 221, roughness=1.1))
    img = Image.alpha_composite(img, ridge(860, 210, hexrgb("#111a22"), 231, roughness=1.2))
    img = Image.alpha_composite(img, mist_band(760, 320, (120, 150, 158), 75, 70, 31))
    d = ImageDraw.Draw(img)
    # temple ground
    for x in range(0, W, 60):
        h = 80 + RNG.randint(-20, 20)
        d.rectangle([x, 1080-h, x+60, 1080], fill=(8, 14, 18))
    # broken bell
    bx, by = 1280, 900
    d.polygon([(bx-150, by-430), (bx+150, by-430), (bx+250, by-80), (bx-250, by-80)], fill=(28, 30, 34, 255))
    d.ellipse([bx-250, by-160, bx+250, by+20], fill=(22, 24, 28, 255))
    d.ellipse([bx-120, by-150, bx+120, by+40], fill=(110, 205, 205, 255))
    d.ellipse([bx-80, by-115, bx+80, by+10], fill=(210, 245, 235, 255))
    # stone path
    d.polygon([(0, 1080), (300, 1000), (620, 960), (900, 920), (1150, 900), (1500, 920), (1920, 1000), (1920, 1080)], fill=(24, 30, 34))
    # bamboo
    for x, h, lean in [(180, 760, -18), (260, 640, 12), (1680, 800, 14), (1760, 680, -10), (1560, 620, 18)]:
        for i in range(16):
            y = 1080 - h + i * (h // 16)
            d.rectangle([x + int(lean * i / 16) - 3, y, x + int(lean * i / 16) + 3, y + 8], fill=(16, 26, 26))
    img = Image.alpha_composite(img, mist_band(900, 240, (110, 140, 148), 65, 60, 41))
    img = vignette(img, 0.82)
    img = grain(img, 12, 55)
    save(img, "bg_area4.png")

def swamp_bg():
    img = base_sky("#08140a", "#1a2e1e")
    img = Image.alpha_composite(img, mist_band(200, 600, (60, 100, 70), 90, 80, 11))
    d = ImageDraw.Draw(img)
    # twisted trees
    for x, h in [(150, 700), (400, 600), (700, 750), (1100, 650), (1400, 720), (1700, 680)]:
        d.rectangle([x-20, 1080-h, x+20, 1080], fill=(30, 22, 18))
        for y in range(1080-h, 1080, 40):
            d.ellipse([x-30, y, x+30, y+20], fill=(40, 60, 40))
    # water pools
    for x, y, w, h in [(200, 850, 300, 80), (600, 900, 250, 60), (1000, 880, 350, 90), (1500, 920, 280, 70)]:
        pool = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        pd = ImageDraw.Draw(pool)
        pd.ellipse([x, y, x+w, y+h], fill=(10, 40, 50, 200))
        pool = pool.filter(ImageFilter.GaussianBlur(15))
        img = Image.alpha_composite(img, pool)
        d.ellipse([x+10, y+10, x+w-10, y+h-10], fill=(20, 80, 100, 255))
    # fog
    img = Image.alpha_composite(img, mist_band(800, 300, (80, 120, 90), 80, 90, 21))
    img = vignette(img, 0.85)
    img = grain(img, 14, 61)
    save(img, "bg_swamp.png")

def desert_ruins_bg():
    img = base_sky("#2a1a0a", "#4a3a20")
    img = Image.alpha_composite(img, stars(21, 200, 600))
    d = ImageDraw.Draw(img)
    # sand dunes
    for i in range(5):
        base = 600 + i * 80
        amp = 100
        pts = [(0, 1080)]
        for x in range(0, W, 20):
            y = base + int(amp * math.sin(x * 0.01 + i) * math.sin(x * 0.005))
            pts.append((x, y))
        pts.append((W, 1080))
        d.polygon(pts, fill=(180 - i*20, 150 - i*15, 100 - i*10))
    # ruins
    for x, h in [(300, 400), (800, 500), (1300, 350), (1600, 450)]:
        d.rectangle([x-40, 1080-h, x+40, 1080], fill=(120, 100, 80))
        d.polygon([(x-60, 1080-h), (x, 1080-h-80), (x+60, 1080-h)], fill=(100, 80, 60))
        for y in range(1080-h, 1080, 60):
            d.ellipse([x-50, y, x+50, y+10], fill=(140, 120, 100))
    # sun
    img = Image.alpha_composite(img, moon(1700, 150, 100, (255, 220, 160), 300))
    img = vignette(img, 0.7)
    img = grain(img, 16, 71)
    save(img, "bg_desert_ruins.png")

def frozen_peak_bg():
    img = base_sky("#0a1a2a", "#1a3a5a")
    img = Image.alpha_composite(img, stars(31, 100, 700))
    d = ImageDraw.Draw(img)
    # mountain peaks
    for i, (x, h) in enumerate([(200, 700), (550, 850), (950, 750), (1400, 900), (1700, 650)]):
        pts = [(x-200, 1080), (x, 1080-h), (x+200, 1080)]
        d.polygon(pts, fill=(60 + i*10, 80 + i*10, 120 + i*15))
        # snow cap
        d.polygon([(x-80, 1080-h+100), (x, 1080-h), (x+80, 1080-h+100)], fill=(230, 240, 255))
    # aurora
    for i in range(5):
        y = 100 + i * 80
        aurora = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ad = ImageDraw.Draw(aurora)
        pts = [(0, y), (W, y + int(50 * math.sin(i))), (W, y + 100), (0, y + 100)]
        ad.polygon(pts, fill=(100, 220, 180, 30))
        aurora = aurora.filter(ImageFilter.GaussianBlur(80))
        img = Image.alpha_composite(img, aurora)
    img = vignette(img, 0.75)
    img = grain(img, 12, 81)
    save(img, "bg_frozen_peak.png")

def volcanic_bg():
    img = base_sky("#2a0808", "#4a1a1a")
    d = ImageDraw.Draw(img)
    # lava flows
    for x, y, w, h in [(0, 700, 1920, 380)]:
        lava = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ld = ImageDraw.Draw(lava)
        for i in range(20):
            fx = RNG.randint(0, W)
            fy = RNG.randint(y, y+h)
            fr = RNG.randint(30, 120)
            ld.ellipse([fx-fr, fy-fr, fx+fr, fy+fr], fill=(255, 100 + RNG.randint(0, 80), 20, 180))
        lava = lava.filter(ImageFilter.GaussianBlur(40))
        img = Image.alpha_composite(img, lava)
    # volcanic peaks
    for x, h in [(400, 500), (1000, 600), (1500, 450)]:
        d.polygon([(x-150, 1080), (x, 1080-h), (x+150, 1080)], fill=(60, 30, 30))
        d.ellipse([x-100, 1080-h-50, x+100, 1080-h+50], fill=(255, 80, 40))
    # embers
    embers = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ed = ImageDraw.Draw(embers)
    for _ in range(200):
        x = RNG.randint(0, W)
        y = RNG.randint(0, 800)
        s = RNG.uniform(1, 4)
        ed.ellipse([x-s, y-s, x+s, y+s], fill=(255, RNG.randint(150, 200), 50, RNG.randint(100, 255)))
    embers = embers.filter(ImageFilter.GaussianBlur(2))
    img = Image.alpha_composite(img, embers)
    img = vignette(img, 0.8)
    img = grain(img, 18, 91)
    save(img, "bg_volcanic.png")

def bamboo_sea_bg():
    img = base_sky("#0a180e", "#1e3a2a")
    img = Image.alpha_composite(img, mist_band(300, 500, (60, 100, 70), 70, 70, 21))
    d = ImageDraw.Draw(img)
    # massive bamboo forest
    for i in range(30):
        x = RNG.randint(0, W)
        base_y = 1080
        h = RNG.randint(600, 900)
        lean = RNG.uniform(-30, 30)
        for y in range(base_y - h, base_y, 40):
            seg_w = 6 + int((base_y - y) / h * 4)
            lx = x + int(lean * (base_y - y) / h)
            d.rectangle([lx - seg_w, y, lx + seg_w, y + 20], fill=(40, 80 + RNG.randint(0, 40), 40))
            # nodes
            if RNG.random() < 0.1:
                d.ellipse([lx - 15, y - 10, lx + 15, y + 10], fill=(50, 100, 50))
    # light shafts
    for i in range(5):
        x = 200 + i * 350
        shaft = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        sd = ImageDraw.Draw(shaft)
        sd.polygon([(x, 0), (x + 150, 0), (x + 300, 1080), (x - 150, 1080)], fill=(150, 220, 150, 12))
        shaft = shaft.filter(ImageFilter.GaussianBlur(100))
        img = Image.alpha_composite(img, shaft)
    img = vignette(img, 0.82)
    img = grain(img, 12, 41)
    save(img, "bg_bamboo_sea.png")

def ancient_city_bg():
    img = base_sky("#0c0a08", "#241e18")
    d = ImageDraw.Draw(img)
    # tiered city
    for tier in range(4):
        y_base = 900 - tier * 150
        for x in range(0, W, 200):
            h = 120 + tier * 40
            w = 160
            d.rectangle([x+20, y_base-h, x+w-20, y_base], fill=(40 + tier*10, 34 + tier*8, 28 + tier*6))
            # windows
            for wx in range(x+40, x+w-40, 40):
                for wy in range(y_base-h+20, y_base-20, 50):
                    d.rectangle([wx, wy, wx+20, wy+30], fill=(80, 60, 40))
    # grand staircase
    for i in range(20):
        y = 900 - i * 40
        d.rectangle([760, y, 1160, y+35], fill=(60, 50, 40))
    # hanging gardens
    for x in [200, 600, 1000, 1400, 1720]:
        d.rectangle([x-60, 700, x+60, 800], fill=(50, 80, 50))
        d.ellipse([x-80, 680, x+80, 720], fill=(80, 120, 80))
    # lanterns
    for x in range(100, 1820, 180):
        d.line([(x, 200), (x, 350)], fill=(100, 80, 40), width=3)
        l = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ld = ImageDraw.Draw(l)
        ld.ellipse([x-30, 320, x+30, 380], fill=(255, 200, 80, 200))
        l = l.filter(ImageFilter.GaussianBlur(20))
        img = Image.alpha_composite(img, l)
        d.ellipse([x-20, 330, x+20, 370], fill=(255, 230, 150, 255))
    img = vignette(img, 0.75)
    img = grain(img, 10, 21)
    save(img, "bg_ancient_city.png")

def spirit_realm_bg():
    img = base_sky("#080818", "#181030")
    img = Image.alpha_composite(img, stars(51, 50, 600))
    d = ImageDraw.Draw(img)
    # floating islands
    for i in range(8):
        x = RNG.randint(100, 1820)
        y = RNG.randint(200, 800)
        w = RNG.randint(150, 300)
        h = RNG.randint(80, 150)
        island = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        idr = ImageDraw.Draw(island)
        idr.ellipse([x-w//2, y-h//2, x+w//2, y+h//2], fill=(60, 50, 80, 200))
        island = island.filter(ImageFilter.GaussianBlur(10))
        img = Image.alpha_composite(img, island)
        # glow
        glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        gd = ImageDraw.Draw(glow)
        gd.ellipse([x-w//2-20, y-h//2-20, x+w//2+20, y+h//2+20], fill=(150, 120, 200, 50))
        glow = glow.filter(ImageFilter.GaussianBlur(40))
        img = Image.alpha_composite(img, glow)
    # spirit wisps
    for _ in range(100):
        x = RNG.randint(0, W)
        y = RNG.randint(0, H)
        s = RNG.uniform(2, 8)
        wisp = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        wd = ImageDraw.Draw(wisp)
        wd.ellipse([x-s, y-s, x+s, y+s], fill=(200, 180, 255, RNG.randint(80, 200)))
        wisp = wisp.filter(ImageFilter.GaussianBlur(10))
        img = Image.alpha_composite(img, wisp)
    # central pillar
    pillar = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    pd = ImageDraw.Draw(pillar)
    pd.rectangle([900, 200, 1020, 900], fill=(80, 60, 120, 180))
    pillar = pillar.filter(ImageFilter.GaussianBlur(5))
    img = Image.alpha_composite(img, pillar)
    img = vignette(img, 0.85)
    img = grain(img, 14, 31)
    save(img, "bg_spirit_realm.png")

if __name__ == "__main__":
    valley_bg()
    swamp_bg()
    desert_ruins_bg()
    frozen_peak_bg()
    volcanic_bg()
    bamboo_sea_bg()
    ancient_city_bg()
    spirit_realm_bg()
    print("All new backgrounds generated!")
