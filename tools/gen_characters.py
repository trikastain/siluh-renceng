#!/usr/bin/env python3
"""Generates the original inked character sprites for Siluh Renceng.

Run with: python3 tools/gen_characters.py
"""

import math
import os

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "art")
os.makedirs(OUT, exist_ok=True)

W, H = 640, 960


def save(img, name):
    img.convert("RGBA").save(os.path.join(OUT, name), optimize=True)
    print("saved", name)


def rim(img, color=(176, 201, 214), px=7):
    """Adds a soft light rim around the alpha silhouette."""
    if px % 2 == 0:
        px += 1
    alpha = img.getchannel("A")
    expanded = alpha.filter(ImageFilter.MaxFilter(px))
    outline = ImageChops.subtract(expanded, alpha)
    rim_layer = Image.new("RGBA", img.size, color + (255,))
    rim_layer.putalpha(outline.point(lambda v: int(v * 0.95)))
    # blur the rim slightly and drop its strength
    rim_layer = rim_layer.filter(ImageFilter.GaussianBlur(1.1))
    return Image.alpha_composite(rim_layer, img)


def shadow(img, y=905, width=330, height=54, color=(0, 0, 0, 190)):
    sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(sh)
    d.ellipse([img.width // 2 - width // 2, y - height // 2, img.width // 2 + width // 2, y + height // 2], fill=color)
    sh = sh.filter(ImageFilter.GaussianBlur(18))
    return Image.alpha_composite(img, sh)


def face_details(d, cx, cy, scale=1.0, eye=(230, 210, 170), pupil=(20, 18, 18)):
    # a single eye slit and a brow, enough to read a face in silhouette
    d.arc([cx - 22 * scale, cy - 8 * scale, cx + 22 * scale, cy + 18 * scale], 10, 170, fill=eye + (220,), width=max(2, int(3 * scale)))
    d.rectangle([cx - 12 * scale, cy - 20 * scale, cx + 12 * scale, cy - 12 * scale], fill=(20, 18, 20, 230))


def robe(d, pts, color):
    d.polygon(pts, fill=color)


def sword(d, p1, p2, color=(210, 220, 228), width=7, guard=(150, 116, 72)):
    d.line([p1, p2], fill=color + (255,), width=width)
    # tip
    ang = math.atan2(p2[1] - p1[1], p2[0] - p1[0])
    tip = (p2[0] + math.cos(ang) * 30, p2[1] + math.sin(ang) * 30)
    d.line([p2, tip], fill=color + (255,), width=width - 1)
    # guard perpendicular
    nx, ny = -math.sin(ang), math.cos(ang)
    d.line([(p1[0] + nx * 18, p1[1] + ny * 18), (p1[0] - nx * 18, p1[1] - ny * 18)], fill=guard + (255,), width=8)
    d.ellipse([p1[0] - 7, p1[1] - 7, p1[0] + 7, p1[1] + 7], fill=guard + (255,))


# ---------------------------------------------------------------- hero


def hero():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # cape behind
    d.polygon([(250, 300), (190, 620), (120, 900), (300, 760), (400, 610)], fill=(32, 42, 58, 255))
    # legs / boots
    d.polygon([(260, 760), (330, 760), (320, 900), (250, 900)], fill=(20, 24, 32, 255))
    d.polygon([(330, 760), (405, 760), (420, 900), (330, 900)], fill=(16, 20, 28, 255))
    # robe
    d.polygon([(240, 350), (400, 350), (520, 890), (120, 890)], fill=(45, 58, 80, 255))
    # robe folds
    d.line([(300, 390), (230, 780)], fill=(34, 44, 64, 255), width=7)
    d.line([(380, 390), (470, 790)], fill=(34, 44, 64, 255), width=7)
    d.line([(320, 420), (320, 860)], fill=(54, 68, 92, 255), width=4)
    # sash
    d.polygon([(300, 520), (360, 520), (450, 700), (350, 720)], fill=(150, 58, 50, 255))
    d.polygon([(360, 520), (410, 520), (520, 650), (420, 620)], fill=(120, 44, 42, 255))
    # belt
    d.rectangle([270, 560, 390, 590], fill=(92, 70, 48, 255))
    d.polygon([(320, 560), (342, 560), (336, 620), (312, 620)], fill=(196, 160, 96, 255))
    # arms
    d.polygon([(230, 380), (300, 380), (250, 560), (180, 610), (160, 560), (230, 400)], fill=(45, 58, 80, 255))
    d.polygon([(390, 380), (455, 390), (530, 490), (490, 540), (410, 430)], fill=(45, 58, 80, 255))
    # hand
    d.ellipse([485, 470, 535, 520], fill=(198, 168, 128, 255))
    # neck / head
    d.rectangle([300, 270, 350, 340], fill=(196, 164, 126, 255))
    d.ellipse([250, 165, 392, 350], fill=(52, 44, 44, 255))
    # face
    d.ellipse([270, 205, 375, 340], fill=(198, 168, 130, 255))
    face_details(d, 322, 265, 1.0)
    # hair / topknot
    d.pieslice([248, 150, 394, 370], 180, 360, fill=(22, 20, 24, 255))
    d.polygon([(250, 250), (395, 250), (390, 300), (255, 300)], fill=(22, 20, 24, 255))
    d.ellipse([350, 150, 420, 210], fill=(22, 20, 24, 255))
    d.ellipse([365, 140, 405, 180], fill=(22, 20, 24, 255))
    # sword
    sword(d, (520, 520), (800, 140), (220, 230, 238), 8)
    # sword hilt
    d.ellipse([492, 512, 548, 568], fill=(180, 140, 82, 255))
    # rim
    img = rim(img, (170, 204, 220), 9)
    img = shadow(img, 915, 360, 46)
    # light edge on the sword
    save(img, "sprite_hero.png")


# ---------------------------------------------------------------- bandit


def bandit(hat=True, tint=(122, 92, 62), scarf=(150, 58, 48), name="sprite_bandit.png"):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(260, 760), (340, 760), (350, 900), (245, 900)], fill=(48, 38, 32, 255))
    d.polygon([(330, 760), (410, 760), (425, 900), (340, 900)], fill=(42, 34, 30, 255))
    # robe
    d.polygon([(265, 390), (390, 390), (480, 880), (150, 880)], fill=tint + (255,))
    d.line([(310, 420), (250, 820)], fill=(88, 68, 50, 255), width=6)
    d.line([(370, 420), (445, 830)], fill=(88, 68, 50, 255), width=6)
    # sash
    d.polygon([(300, 560), (360, 560), (430, 720), (350, 730)], fill=scarf + (255,))
    # arms
    d.polygon([(250, 410), (320, 410), (270, 600), (190, 640)], fill=tint + (255,))
    d.polygon([(390, 410), (455, 420), (500, 560), (455, 610), (390, 480)], fill=tint + (255,))
    # head
    d.rectangle([305, 290, 365, 350], fill=(190, 158, 124, 255))
    d.ellipse([260, 210, 395, 390], fill=(52, 42, 40, 255))
    d.ellipse([272, 235, 380, 380], fill=(196, 164, 130, 255))
    if hat:
        d.ellipse([240, 250, 410, 310], fill=(38, 34, 36, 255))
        d.polygon([(285, 260), (360, 260), (345, 175), (300, 175)], fill=(34, 32, 36, 255))
        d.ellipse([300, 160, 350, 195], fill=(30, 28, 32, 255))
    else:
        d.pieslice([255, 210, 390, 390], 180, 360, fill=(34, 30, 34, 255))
    # eye
    d.ellipse([318, 288, 338, 300], fill=(220, 210, 180, 255))
    d.ellipse([323, 291, 331, 299], fill=(20, 18, 18, 255))
    # sabre
    sword(d, (490, 590), (720, 760), (205, 214, 220), 6)
    d.ellipse([470, 570, 520, 620], fill=(150, 116, 72, 255))
    # rim
    img = rim(img, (214, 176, 140), 8)
    img = shadow(img, 915, 330, 44)
    save(img, name)


# ---------------------------------------------------------------- hound


def hound():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # spectral body
    d.ellipse([120, 440, 540, 620], fill=(52, 64, 88, 255))
    d.polygon([(120, 500), (20, 560), (90, 620), (180, 620)], fill=(46, 58, 82, 255))
    d.polygon([(500, 480), (620, 400), (650, 480), (560, 600)], fill=(48, 60, 84, 255))
    # head
    d.polygon([(470, 420), (600, 330), (680, 400), (620, 500), (520, 520)], fill=(58, 70, 96, 255))
    d.polygon([(590, 340), (640, 270), (665, 350)], fill=(52, 64, 90, 255))
    d.polygon([(610, 350), (660, 310), (665, 370)], fill=(44, 56, 82, 255))
    # legs (wispy)
    for x in (210, 300, 420, 500):
        d.line([(x, 570), (x - 20, 720)], fill=(44, 56, 80, 255), width=22)
    # tail
    d.line([(130, 480), (30, 390), (60, 350)], fill=(48, 60, 84, 255), width=18)
    # eyes
    d.ellipse([560, 410, 590, 440], fill=(255, 120, 90, 255))
    d.ellipse([610, 400, 640, 430], fill=(255, 140, 100, 255))
    # mouth
    d.line([(590, 480), (620, 500)], fill=(210, 220, 235, 220), width=4)
    # rim
    img = rim(img, (154, 214, 220), 10)
    img = shadow(img, 760, 420, 44)
    save(img, "sprite_hound.png")


# ---------------------------------------------------------------- witch


def witch():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # dress
    d.polygon([(270, 420), (390, 420), (540, 900), (100, 900)], fill=(58, 72, 48, 255))
    d.line([(300, 450), (220, 850)], fill=(44, 58, 38, 255), width=7)
    d.line([(380, 450), (470, 860)], fill=(44, 58, 38, 255), width=7)
    # cape / mushroom growing from shoulders
    d.polygon([(250, 380), (100, 620), (180, 700), (300, 500)], fill=(68, 82, 54, 255))
    d.polygon([(390, 380), (560, 600), (470, 700), (350, 500)], fill=(68, 82, 54, 255))
    # arms
    d.polygon([(250, 430), (320, 440), (270, 620), (200, 650)], fill=(72, 86, 56, 255))
    d.polygon([(390, 430), (460, 450), (520, 620), (460, 670)], fill=(72, 86, 56, 255))
    # head
    d.ellipse([280, 240, 390, 380], fill=(198, 170, 140, 255))
    d.ellipse([270, 250, 385, 390], fill=(60, 54, 48, 255))
    d.ellipse([282, 262, 378, 375], fill=(204, 176, 146, 255))
    # hat
    d.polygon([(270, 270), (390, 270), (470, 100), (190, 100)], fill=(44, 42, 40, 255))
    d.ellipse([250, 250, 410, 310], fill=(38, 38, 40, 255))
    # mushroom on hat
    d.ellipse([300, 120, 380, 190], fill=(214, 204, 180, 255))
    d.ellipse([310, 135, 370, 180], fill=(150, 54, 54, 255))
    # eyes
    d.ellipse([308, 292, 330, 312], fill=(240, 224, 180, 255))
    d.ellipse([348, 292, 370, 312], fill=(240, 224, 180, 255))
    # staff
    d.line([(520, 900), (620, 220)], fill=(86, 66, 46, 255), width=12)
    d.ellipse([590, 170, 680, 280], fill=(190, 190, 170, 255))
    d.ellipse([600, 185, 670, 265], fill=(160, 60, 60, 255))
    # rim
    img = rim(img, (200, 220, 170), 9)
    img = shadow(img, 915, 420, 48)
    save(img, "sprite_witch.png")


# ---------------------------------------------------------------- ape


def ape():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # legs
    d.ellipse([220, 720, 350, 910], fill=(44, 36, 60, 255))
    d.ellipse([330, 720, 470, 910], fill=(38, 32, 54, 255))
    # body
    d.ellipse([200, 330, 500, 790], fill=(52, 42, 70, 255))
    # arms raised
    d.polygon([(220, 380), (330, 380), (260, 620), (150, 560)], fill=(48, 38, 66, 255))
    d.polygon([(440, 380), (550, 380), (620, 560), (510, 620)], fill=(48, 38, 66, 255))
    # hands
    d.ellipse([120, 520, 200, 610], fill=(44, 36, 62, 255))
    d.ellipse([520, 520, 610, 610], fill=(44, 36, 62, 255))
    # head
    d.ellipse([250, 140, 450, 380], fill=(196, 176, 146, 255))
    d.ellipse([240, 170, 450, 400], fill=(58, 48, 72, 255))
    d.ellipse([265, 190, 435, 360], fill=(210, 188, 156, 255))
    # brow / eyes
    d.rectangle([290, 235, 410, 265], fill=(38, 30, 46, 255))
    d.ellipse([300, 250, 345, 295], fill=(230, 220, 190, 255))
    d.ellipse([340, 250, 385, 295], fill=(230, 220, 190, 255))
    d.ellipse([312, 262, 334, 286], fill=(24, 20, 28, 255))
    d.ellipse([352, 262, 374, 286], fill=(24, 20, 28, 255))
    # mouth
    d.arc([310, 310, 410, 380], 10, 170, fill=(70, 40, 40, 255), width=8)
    # fur tuft
    d.polygon([(300, 140), (340, 60), (390, 140)], fill=(60, 48, 74, 255))
    # rim
    img = rim(img, (190, 170, 230), 10)
    img = shadow(img, 925, 520, 50)
    save(img, "sprite_ape.png")


# ---------------------------------------------------------------- knight


def knight():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # legs / armor
    d.rectangle([270, 720, 350, 910], fill=(72, 72, 80, 255))
    d.rectangle([340, 720, 420, 910], fill=(64, 64, 72, 255))
    # body
    d.polygon([(250, 360), (420, 360), (490, 880), (140, 880)], fill=(92, 92, 104, 255))
    d.polygon([(270, 380), (400, 380), (440, 650), (230, 650)], fill=(118, 118, 130, 255))
    # chest emblem
    d.polygon([(320, 430), (370, 430), (390, 540), (310, 540)], fill=(196, 160, 90, 255))
    # arms
    d.polygon([(235, 400), (310, 410), (300, 620), (220, 640)], fill=(96, 96, 108, 255))
    d.polygon([(400, 400), (470, 410), (520, 600), (450, 630)], fill=(96, 96, 108, 255))
    # shield
    d.ellipse([110, 480, 260, 690], fill=(150, 110, 66, 255))
    d.ellipse([135, 505, 235, 665], fill=(88, 70, 50, 255))
    d.polygon([(180, 520), (210, 520), (200, 650), (170, 650)], fill=(200, 168, 100, 255))
    # head / helm
    d.ellipse([290, 210, 410, 380], fill=(150, 150, 162, 255))
    d.rectangle([300, 250, 400, 360], fill=(38, 38, 46, 255))
    d.ellipse([315, 290, 390, 350], fill=(230, 210, 170, 230))
    # plume
    d.polygon([(330, 215), (360, 90), (400, 210)], fill=(170, 58, 50, 255))
    # sword
    sword(d, (500, 780), (720, 480), (218, 226, 232), 8)
    d.ellipse([480, 760, 530, 810], fill=(170, 132, 82, 255))
    # rim
    img = rim(img, (220, 214, 190), 8)
    img = shadow(img, 920, 400, 48)
    save(img, "sprite_knight.png")


# ---------------------------------------------------------------- boss


def boss():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # long cape
    d.polygon([(270, 340), (140, 720), (220, 900), (380, 620)], fill=(150, 140, 122, 255))
    d.polygon([(410, 340), (560, 690), (480, 900), (330, 610)], fill=(136, 126, 110, 255))
    # robe
    d.polygon([(250, 380), (420, 380), (540, 890), (120, 890)], fill=(198, 188, 166, 255))
    d.line([(300, 420), (240, 820)], fill=(150, 140, 122, 255), width=7)
    d.line([(380, 420), (450, 820)], fill=(150, 140, 122, 255), width=7)
    # sash
    d.polygon([(300, 560), (360, 560), (440, 700), (350, 720)], fill=(150, 56, 54, 255))
    # arms
    d.polygon([(240, 400), (320, 410), (300, 610), (210, 640)], fill=(204, 194, 172, 255))
    d.polygon([(410, 400), (490, 420), (540, 610), (470, 650)], fill=(204, 194, 172, 255))
    # head
    d.ellipse([285, 200, 415, 380], fill=(214, 198, 172, 255))
    d.ellipse([275, 210, 405, 390], fill=(232, 220, 198, 255))
    d.ellipse([290, 225, 390, 370], fill=(220, 206, 184, 255))
    # eyes
    d.ellipse([310, 270, 340, 290], fill=(190, 52, 46, 255))
    d.ellipse([360, 270, 390, 290], fill=(190, 52, 46, 255))
    # hair
    d.pieslice([275, 180, 425, 400], 180, 360, fill=(30, 28, 30, 255))
    d.polygon([(280, 270), (400, 270), (390, 330), (285, 330)], fill=(30, 28, 30, 255))
    d.ellipse([370, 150, 440, 220], fill=(30, 28, 30, 255))
    # hairpin
    d.line([(400, 200), (470, 160)], fill=(210, 180, 110, 255), width=5)
    # sword held low / angled
    sword(d, (520, 690), (760, 900), (232, 238, 240), 8)
    d.ellipse([500, 670, 550, 720], fill=(180, 142, 88, 255))
    # red seal tattoo
    d.ellipse([360, 470, 410, 520], fill=(160, 54, 50, 120))
    # rim
    img = rim(img, (240, 220, 190), 10)
    img = shadow(img, 920, 420, 50)
    save(img, "sprite_boss.png")


# ---------------------------------------------------------------- new valley enemies


def larva():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # body mass
    d.ellipse([140, 420, 520, 900], fill=(64, 68, 56, 255))
    d.ellipse([190, 460, 480, 880], fill=(92, 96, 76, 255))
    # segmented plates
    for y in (520, 620, 720):
        d.arc([170, y - 45, 500, y + 130], 200, 340, fill=(48, 52, 42, 255), width=16)
    for y in (470, 560, 650, 740):
        d.arc([210, y - 20, 450, y + 90], 180, 360, fill=(112, 116, 94, 255), width=10)
    # moss
    d.ellipse([210, 430, 390, 590], fill=(74, 104, 66, 255))
    d.ellipse([350, 500, 510, 660], fill=(66, 96, 62, 255))
    # cracks
    d.line([(300, 470), (280, 600), (330, 720)], fill=(44, 48, 40, 255), width=6)
    d.line([(410, 500), (430, 640), (390, 760)], fill=(44, 48, 40, 255), width=5)
    # eyes
    d.ellipse([250, 560, 320, 640], fill=(226, 204, 120, 255))
    d.ellipse([350, 560, 420, 640], fill=(226, 204, 120, 255))
    d.ellipse([280, 590, 300, 620], fill=(30, 28, 22, 255))
    d.ellipse([380, 590, 400, 620], fill=(30, 28, 22, 255))
    # mouth and tendrils
    d.line([(270, 730), (310, 750), (350, 720), (390, 745), (430, 725)], fill=(38, 40, 34, 255), width=8, joint="curve")
    d.line([(180, 820), (140, 900)], fill=(70, 74, 60, 255), width=12)
    d.line([(500, 820), (540, 900)], fill=(70, 74, 60, 255), width=12)
    img = rim(img, (190, 200, 160), 8)
    img = shadow(img, 930, 380, 46)
    save(img, "sprite_larva_batu.png")


def hantu():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # trailing vapour, blurred before the body is drawn
    for x, y, r, a in [(300, 780, 120, 90), (240, 840, 150, 70), (420, 850, 140, 70)]:
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        dd = ImageDraw.Draw(layer)
        dd.ellipse([x - r, y - r, x + r, y + r], fill=(180, 215, 220, a))
        layer = layer.filter(ImageFilter.GaussianBlur(30))
        img = Image.alpha_composite(img, layer)
    d = ImageDraw.Draw(img)
    # robe and hem
    d.polygon([(250, 360), (410, 360), (480, 900), (180, 900)], fill=(186, 212, 216, 242))
    d.ellipse([180, 840, 300, 940], fill=(186, 212, 216, 220))
    d.ellipse([360, 840, 500, 940], fill=(186, 212, 216, 220))
    # head and hollow face
    d.ellipse([265, 210, 405, 400], fill=(206, 230, 232, 245))
    d.ellipse([300, 270, 350, 320], fill=(32, 42, 46, 255))
    d.ellipse([360, 270, 410, 320], fill=(32, 42, 46, 255))
    d.arc([320, 340, 410, 400], 20, 160, fill=(70, 90, 94, 255), width=5)
    # arms
    d.polygon([(240, 400), (160, 560), (220, 620), (300, 470)], fill=(190, 216, 220, 240))
    d.polygon([(420, 400), (500, 560), (440, 620), (360, 470)], fill=(190, 216, 220, 240))
    img = rim(img, (230, 250, 250), 8)
    img = shadow(img, 940, 340, 40)
    save(img, "sprite_hantu.png")


def penjaga():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # cape
    d.polygon([(240, 360), (120, 860), (220, 920), (440, 920), (540, 820)], fill=(54, 64, 76, 255))
    # legs
    d.rectangle([240, 760, 340, 920], fill=(70, 80, 92, 255))
    d.rectangle([400, 760, 500, 920], fill=(70, 80, 92, 255))
    # torso and chest plate
    d.polygon([(240, 380), (430, 380), (540, 900), (130, 900)], fill=(104, 116, 130, 255))
    d.polygon([(270, 410), (400, 410), (470, 700), (240, 700)], fill=(138, 150, 164, 255))
    d.ellipse([300, 470, 390, 570], outline=(140, 220, 220, 255), width=6)
    d.ellipse([320, 490, 370, 550], fill=(190, 240, 235, 255))
    d.line([(250, 420), (220, 700)], fill=(196, 160, 90, 255), width=8)
    d.line([(420, 420), (450, 700)], fill=(196, 160, 90, 255), width=8)
    # shoulders
    d.ellipse([170, 360, 320, 560], fill=(120, 132, 146, 255))
    d.ellipse([360, 360, 510, 560], fill=(120, 132, 146, 255))
    # helmet, visor and horns
    d.ellipse([280, 180, 430, 380], fill=(150, 162, 176, 255))
    d.rectangle([295, 240, 415, 350], fill=(34, 40, 48, 255))
    d.ellipse([315, 280, 385, 340], fill=(150, 235, 230, 255))
    d.polygon([(300, 220), (230, 60), (300, 180)], fill=(196, 188, 170, 255))
    d.polygon([(420, 220), (490, 70), (420, 190)], fill=(196, 188, 170, 255))
    d.polygon([(310, 210), (260, 110), (310, 190)], fill=(160, 152, 134, 255))
    d.polygon([(410, 210), (460, 110), (410, 190)], fill=(160, 152, 134, 255))
    # shield with a qi rune
    d.ellipse([110, 480, 290, 720], fill=(150, 110, 66, 255))
    d.ellipse([140, 510, 260, 690], fill=(88, 70, 50, 255))
    d.ellipse([170, 540, 230, 640], outline=(150, 220, 215, 255), width=6)
    # greatsword
    d.rectangle([520, 260, 560, 800], fill=(218, 226, 232, 255))
    d.polygon([(500, 800), (580, 800), (560, 860), (520, 860)], fill=(170, 132, 82, 255))
    d.rectangle([505, 240, 575, 280], fill=(196, 160, 90, 255))
    img = rim(img, (220, 235, 240), 10)
    img = shadow(img, 930, 420, 50)
    save(img, "sprite_penjaga.png")


# ---------------------------------------------------------------- new enemies for NG+ and variety


def bandit_archer():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # body
    d.polygon([(250, 380), (400, 380), (440, 880), (160, 880)], fill=(112, 92, 68, 255))
    d.polygon([(270, 400), (380, 400), (400, 650), (250, 650)], fill=(138, 116, 88, 255))
    # legs
    d.rectangle([260, 720, 320, 900], fill=(72, 60, 48, 255))
    d.rectangle([360, 720, 420, 900], fill=(64, 52, 42, 255))
    # arms - holding bow
    d.polygon([(220, 420), (180, 560), (240, 600), (280, 480)], fill=(118, 96, 72, 255))
    d.polygon([(400, 420), (450, 480), (490, 520), (440, 460)], fill=(118, 96, 72, 255))
    # bow
    d.arc([430, 400, 520, 600], 90, 270, fill=(180, 140, 80, 255), width=6)
    d.line([(430, 480), (480, 480)], fill=(200, 190, 160, 255), width=2)
    # quiver
    d.rectangle([460, 560, 510, 780], fill=(100, 80, 56, 255))
    d.line([(465, 580), (505, 760)], fill=(180, 160, 120, 255), width=3)
    # head with hood
    d.ellipse([270, 200, 380, 350], fill=(190, 170, 140, 255))
    d.polygon([(260, 280), (220, 220), (340, 200), (390, 240)], fill=(82, 68, 52, 255))
    d.ellipse([300, 250, 330, 290], fill=(30, 28, 26, 255))
    # rim
    img = rim(img, (190, 160, 120), 8)
    img = shadow(img, 920, 360, 44)
    save(img, "sprite_bandit_archer.png")


def bandit_heavy():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # massive armor
    d.polygon([(200, 400), (480, 400), (560, 900), (120, 900)], fill=(90, 90, 100, 255))
    d.polygon([(240, 430), (440, 430), (480, 750), (200, 750)], fill=(120, 120, 130, 255))
    # shoulder plates
    d.ellipse([140, 380, 300, 580], fill=(150, 150, 160, 255))
    d.ellipse([380, 380, 540, 580], fill=(150, 150, 160, 255))
    # legs
    d.rectangle([240, 760, 300, 920], fill=(100, 100, 110, 255))
    d.rectangle([380, 760, 440, 920], fill=(100, 100, 110, 255))
    # arms with greatsword
    d.polygon([(180, 430), (260, 450), (240, 700), (160, 720)], fill=(110, 110, 120, 255))
    d.polygon([(420, 430), (500, 450), (580, 800), (500, 820)], fill=(110, 110, 120, 255))
    # greatsword
    d.rectangle([520, 200, 570, 800], fill=(210, 218, 224, 255))
    d.polygon([(500, 800), (590, 800), (570, 880), (520, 880)], fill=(160, 124, 76, 255))
    d.rectangle([510, 180, 580, 220], fill=(180, 144, 84, 255))
    # helmet
    d.ellipse([260, 160, 420, 360], fill=(140, 140, 150, 255))
    d.rectangle([280, 220, 400, 330], fill=(30, 30, 36, 255))
    d.ellipse([300, 250, 360, 310], fill=(220, 60, 50, 255))
    # rim
    img = rim(img, (200, 190, 170), 10)
    img = shadow(img, 940, 400, 50)
    save(img, "sprite_bandit_heavy.png")


def cultist_fire():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # burning robes
    d.polygon([(250, 360), (410, 360), (480, 900), (180, 900)], fill=(180, 60, 40, 255))
    for y in (400, 500, 600, 700):
        d.arc([220, y - 30, 440, y + 80], 180, 360, fill=(255, 140, 40, 180), width=8)
    d.polygon([(230, 380), (390, 380), (430, 650), (250, 650)], fill=(200, 80, 50, 255))
    # arms with flame
    d.polygon([(230, 400), (150, 520), (190, 600), (270, 480)], fill=(190, 70, 40, 255))
    d.polygon([(410, 400), (530, 500), (470, 600), (370, 480)], fill=(190, 70, 40, 255))
    # flame in hand
    flame = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    fd = ImageDraw.Draw(flame)
    for i in range(12):
        fd.polygon([(390 + i * 2, 480), (400 + i * 2, 320 - i * 8), (410 + i * 2, 480)], fill=(255, 180, 40, 200 - i * 15))
    flame = flame.filter(ImageFilter.GaussianBlur(8))
    img = Image.alpha_composite(img, flame)
    # head with mask
    d = ImageDraw.Draw(img)
    d.ellipse([280, 200, 400, 380], fill=(220, 90, 60, 255))
    d.ellipse([300, 240, 370, 310], fill=(40, 20, 20, 255))
    d.line([(310, 280), (360, 280)], fill=(255, 200, 100, 255), width=3)
    # rim
    img = rim(img, (255, 180, 80), 8)
    img = shadow(img, 920, 360, 42)
    save(img, "sprite_cultist_fire.png")


def spirit_water():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # water body
    for x, y, r, a in [(300, 680, 180, 120), (240, 780, 220, 90), (420, 760, 200, 90)]:
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        ld.ellipse([x - r, y - r, x + r, y + r], fill=(100, 180, 220, a))
        layer = layer.filter(ImageFilter.GaussianBlur(40))
        img = Image.alpha_composite(img, layer)
    d = ImageDraw.Draw(img)
    # humanoid water form
    d.polygon([(250, 380), (410, 380), (460, 880), (200, 880)], fill=(120, 200, 230, 200))
    d.ellipse([260, 200, 400, 380], fill=(140, 210, 240, 220))
    # water eyes
    d.ellipse([300, 260, 340, 300], fill=(30, 120, 180, 255))
    d.ellipse([360, 260, 400, 300], fill=(30, 120, 180, 255))
    # water arms
    d.polygon([(230, 400), (130, 540), (190, 620), (270, 480)], fill=(100, 190, 220, 180))
    d.polygon([(410, 400), (510, 540), (450, 620), (370, 480)], fill=(100, 190, 220, 180))
    # rim
    img = rim(img, (180, 240, 255), 8)
    img = shadow(img, 930, 340, 38)
    save(img, "sprite_spirit_water.png")


def guardian_tree():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # massive trunk
    d.polygon([(250, 380), (410, 380), (520, 900), (140, 900)], fill=(70, 50, 36, 255))
    d.line([(280, 400), (280, 860)], fill=(50, 36, 24, 255), width=8)
    d.line([(340, 400), (340, 860)], fill=(50, 36, 24, 255), width=6)
    d.line([(380, 400), (380, 860)], fill=(50, 36, 24, 255), width=6)
    # bark texture
    for y in range(400, 880, 30):
        d.arc([240, y, 420, y + 60], 180, 360, fill=(90, 66, 48, 255), width=4)
    # branches as arms
    d.polygon([(200, 420), (80, 380), (140, 600), (280, 520)], fill=(60, 44, 32, 255))
    d.polygon([(440, 420), (580, 380), (520, 600), (380, 520)], fill=(60, 44, 32, 255))
    # leaves on branches
    for x, y in [(100, 400), (120, 500), (560, 400), (540, 500)]:
        d.ellipse([x - 40, y - 40, x + 40, y + 40], fill=(60, 140, 60, 255))
        d.ellipse([x - 30, y - 30, x + 30, y + 30], fill=(90, 180, 90, 255))
    # face in trunk
    d.ellipse([300, 500, 360, 560], fill=(30, 20, 16, 255))
    d.ellipse([310, 510, 350, 550], fill=(100, 200, 100, 255))
    # canopy top
    d.pieslice([140, 80, 520, 480], 0, 180, fill=(40, 120, 40, 255))
    d.pieslice([160, 100, 500, 460], 0, 180, fill=(60, 150, 60, 255))
    d.pieslice([180, 120, 480, 440], 0, 180, fill=(80, 180, 80, 255))
    # rim
    img = rim(img, (100, 180, 100), 10)
    img = shadow(img, 940, 420, 52)
    save(img, "sprite_guardian_tree.png")


if __name__ == "__main__":
    hero()
    bandit()
    hound()
    witch()
    ape()
    knight()
    boss()
    larva()
    hantu()
    penjaga()
    bandit_archer()
    bandit_heavy()
    cultist_fire()
    spirit_water()
    guardian_tree()
    print("characters done")