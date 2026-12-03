"""Thunder Clapping - Phase 7 art additions.

Dialogue portraits with expressions, the two prologue backdrops, chapter and
power icons, and the new region props. Phase 1-6 art is never overwritten.
"""
from __future__ import annotations

import json
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_world import ART, P, add_outline, new, rnd, save  # noqa: E402

OUT = P["outline"]
SKY_D = (18, 24, 44, 255)
SKY_M = (34, 44, 74, 255)
SNOW = (226, 238, 250, 255)
SNOW_D = (168, 190, 216, 255)
REED = (96, 126, 78, 255)
BOG = (58, 82, 66, 255)
EMBER = (236, 122, 58, 255)
EMBER_L = (252, 188, 96, 255)
ASH = (78, 68, 66, 255)
STONE_L = P["stone_l"]
STONE = P["stone"]
STONE_D = P["stone_d"]
GOLD = (232, 190, 92, 255)
GOLD_L = (252, 226, 146, 255)
BOLT = (150, 214, 255, 255)

# ------------------------------------------------------------------ portraits
CHARS = {
    "ashraful": {"skin": (216, 172, 134), "shade": (176, 132, 100), "hair": (38, 34, 42),
                 "cloth": (58, 74, 104), "trim": (126, 158, 198), "style": "short"},
    "talukdar": {"skin": (198, 158, 116), "shade": (160, 120, 84), "hair": (206, 204, 196),
                 "cloth": (112, 94, 62), "trim": (152, 126, 82), "style": "beard"},
    "rahima": {"skin": (186, 146, 110), "shade": (150, 112, 82), "hair": (226, 226, 218),
               "cloth": (86, 74, 106), "trim": (156, 130, 100), "style": "bun"},
    "rafi": {"skin": (176, 128, 90), "shade": (140, 96, 64), "hair": (50, 38, 30),
             "cloth": (134, 76, 58), "trim": (198, 160, 88), "style": "cap"},
    "karim": {"skin": (200, 152, 112), "shade": (160, 114, 82), "hair": (62, 52, 48),
              "cloth": (62, 66, 82), "trim": (172, 144, 94), "style": "bald"},
    "lina": {"skin": (224, 184, 148), "shade": (186, 146, 114), "hair": (122, 74, 46),
             "cloth": (72, 96, 122), "trim": (208, 198, 170), "style": "long"},
    "mitu": {"skin": (230, 192, 154), "shade": (192, 154, 118), "hair": (208, 148, 68),
             "cloth": (152, 98, 122), "trim": (234, 208, 152), "style": "pigtails"},
    "rin": {"skin": (208, 166, 126), "shade": (168, 128, 94), "hair": (32, 36, 48),
            "cloth": (74, 54, 54), "trim": (170, 60, 60), "style": "ponytail"},
}

EXPRESSIONS = ["neutral", "smile", "worried", "angry", "tired"]


def _bust(img, d, c, expr, r):
    # shoulders and collar
    d.ellipse([6, 48, 58, 78], fill=c["cloth"])
    d.ellipse([12, 52, 52, 76], fill=tuple(min(255, v + 16) for v in c["cloth"][:3]) + (255,))
    d.polygon([(26, 52), (38, 52), (40, 64), (24, 64)], fill=c["trim"])
    d.line([(32, 54), (32, 64)], fill=tuple(max(0, v - 30) for v in c["trim"][:3]) + (255,))
    # neck
    d.rectangle([27, 42, 37, 54], fill=c["shade"])
    d.rectangle([27, 42, 37, 48], fill=c["skin"])
    # head
    d.ellipse([16, 12, 48, 46], fill=c["skin"])
    d.ellipse([18, 12, 46, 42], fill=c["skin"])
    # cheek shading on the right side
    d.arc([30, 22, 50, 46], 270, 90, fill=c["shade"])
    # ears
    d.ellipse([14, 26, 19, 34], fill=c["skin"])
    d.ellipse([45, 26, 50, 34], fill=c["skin"])

    style = c["style"]
    hair = c["hair"]
    if style == "short":
        d.ellipse([15, 8, 49, 30], fill=hair)
        d.rectangle([15, 18, 21, 26], fill=hair)
        d.rectangle([43, 18, 49, 26], fill=hair)
        d.point((22, 15), fill=tuple(min(255, v + 26) for v in hair[:3]) + (255,))
    elif style == "beard":
        d.ellipse([15, 8, 49, 28], fill=hair)
        d.polygon([(18, 33), (46, 33), (42, 50), (32, 56), (22, 50)], fill=hair)
        d.polygon([(26, 37), (38, 37), (36, 48), (32, 50), (28, 48)], fill=c["skin"])
        d.rectangle([18, 28, 46, 33], fill=hair)
        d.rectangle([17, 30, 20, 40], fill=hair)
        d.rectangle([44, 30, 47, 40], fill=hair)
    elif style == "bun":
        d.ellipse([14, 10, 50, 30], fill=hair)
        d.ellipse([24, 2, 40, 14], fill=hair)
        d.rectangle([13, 20, 18, 34], fill=hair)
        d.rectangle([46, 20, 51, 34], fill=hair)
        d.point((36, 6), fill=(248, 248, 244, 255))
    elif style == "cap":
        d.rectangle([14, 14, 50, 22], fill=(84, 58, 44, 255))
        d.polygon([(12, 16), (52, 16), (52, 10), (12, 10)], fill=(62, 42, 32, 255))
        d.rectangle([12, 10, 52, 15], fill=(96, 68, 48, 255))
        d.polygon([(20, 32), (44, 32), (42, 38), (32, 40), (22, 38)], fill=hair)
        d.rectangle([22, 26, 42, 30], fill=hair)
    elif style == "bald":
        d.arc([16, 12, 48, 40], 200, 340, fill=c["shade"])
        d.line([(38, 20), (42, 26)], fill=(190, 130, 116, 255))
        d.rectangle([18, 26, 46, 30], fill=hair)
        d.arc([20, 28, 44, 40], 200, 340, fill=hair)
        d.line([(22, 24), (42, 24)], fill=hair)
    elif style == "long":
        d.ellipse([13, 8, 51, 28], fill=hair)
        d.rectangle([12, 18, 19, 52], fill=hair)
        d.rectangle([45, 18, 52, 52], fill=hair)
        d.ellipse([10, 44, 21, 54], fill=hair)
        d.ellipse([43, 44, 54, 54], fill=hair)
        d.point((24, 14), fill=tuple(min(255, v + 34) for v in hair[:3]) + (255,))
    elif style == "pigtails":
        d.ellipse([15, 9, 49, 28], fill=hair)
        d.ellipse([6, 18, 18, 34], fill=hair)
        d.ellipse([46, 18, 58, 34], fill=hair)
        d.rectangle([14, 16, 20, 30], fill=hair)
        d.rectangle([44, 16, 50, 30], fill=hair)
        d.point((22, 12), fill=(252, 232, 178, 255))
    elif style == "ponytail":
        d.ellipse([14, 8, 50, 28], fill=hair)
        d.rectangle([14, 16, 20, 34], fill=hair)
        d.rectangle([44, 16, 50, 34], fill=hair)
        d.polygon([(48, 20), (60, 30), (56, 46), (48, 40)], fill=hair)
        d.line([(22, 16), (38, 14)], fill=tuple(min(255, v + 30) for v in hair[:3]) + (255,))

    # eyes
    eye_y = 30
    for ex in (24, 38):
        if expr == "smile":
            d.arc([ex - 4, eye_y - 2, ex + 4, eye_y + 3], 200, 340, fill=OUT)
        elif expr == "angry":
            d.polygon([(ex - 4, eye_y - 2), (ex + 4, eye_y), (ex + 4, eye_y + 3),
                       (ex - 4, eye_y + 1)], fill=(250, 250, 250, 255))
            d.point((ex, eye_y + 1), fill=(38, 34, 44, 255))
            d.line([(ex - 5, eye_y - 4), (ex + 5, eye_y - 2)], fill=OUT)
        elif expr == "worried":
            d.ellipse([ex - 3, eye_y - 1, ex + 3, eye_y + 4], fill=(250, 250, 250, 255))
            d.point((ex, eye_y + 2), fill=(38, 34, 44, 255))
            d.line([(ex - 5, eye_y - 3), (ex + 4, eye_y - 5)], fill=OUT)
        elif expr == "tired":
            d.line([(ex - 4, eye_y + 1), (ex + 4, eye_y + 1)], fill=OUT)
            d.line([(ex - 4, eye_y - 2), (ex + 4, eye_y - 2)], fill=c["shade"])
        else:
            d.rectangle([ex - 3, eye_y - 1, ex + 3, eye_y + 3], fill=(250, 250, 250, 255))
            d.rectangle([ex - 1, eye_y, ex + 1, eye_y + 3], fill=(46, 40, 52, 255))

    # brows
    if expr in ("angry", "worried"):
        d.line([(20, 25), (28, 27 if expr == "angry" else 24)], fill=OUT)
        d.line([(36, 27 if expr == "angry" else 24), (44, 25)], fill=OUT)
    elif expr == "tired":
        d.line([(20, 26), (28, 26)], fill=OUT)
        d.line([(36, 26), (44, 26)], fill=OUT)

    # nose and mouth
    d.line([(32, 32), (31, 36)], fill=c["shade"])
    d.point((31, 37), fill=c["shade"])
    if expr == "smile":
        d.arc([26, 36, 38, 43], 10, 170, fill=(120, 62, 62, 255))
        d.line([(27, 38), (37, 38)], fill=(230, 222, 210, 255))
    elif expr == "worried":
        d.arc([27, 38, 37, 44], 190, 350, fill=(120, 62, 62, 255))
    elif expr == "angry":
        d.rectangle([27, 38, 37, 41], fill=(96, 44, 44, 255))
        d.line([(28, 38), (36, 38)], fill=(240, 236, 226, 255))
    elif expr == "tired":
        d.line([(28, 40), (36, 40)], fill=(120, 70, 66, 255))
    else:
        d.line([(28, 40), (36, 40)], fill=(132, 74, 70, 255))


def portrait(char, expr):
    c = CHARS[char]
    img = new(64, 64)
    d = ImageDraw.Draw(img)
    r = rnd(hash((char, expr)) & 0xFFFF)
    # backdrop: vertical gradient panel with a soft rim light
    for y in range(64):
        t = y / 63.0
        col = (int(24 + 16 * t), int(30 + 20 * t), int(42 + 26 * t), 255)
        d.line([(0, y), (63, y)], fill=col)
    d.ellipse([-16, -14, 40, 42], fill=(46, 58, 78, 255))
    for _ in range(28):
        x = r.randrange(0, 64)
        y = r.randrange(0, 40)
        d.point((x, y), fill=(70, 88, 112, 255))
    _bust(img, d, c, expr, r)
    # corner vignette
    d.line([(0, 0), (63, 0)], fill=(16, 20, 28, 200))
    d.line([(0, 63), (63, 63)], fill=(16, 20, 28, 200))
    return add_outline(img, OUT, 1)


# ------------------------------------------------------------- prologue cards
def prologue_city():
    img = new(640, 360)
    d = ImageDraw.Draw(img)
    ov = Image.new("RGBA", (640, 360), (0, 0, 0, 0))
    od = ImageDraw.Draw(ov)
    r = rnd(7101)
    for y in range(232):
        t = y / 231.0
        d.line([(0, y), (639, y)], fill=(int(14 + 20 * t), int(20 + 28 * t),
                                         int(38 + 42 * t), 255))
    for i in range(9):
        cx = r.randrange(-40, 660)
        cy = r.randrange(10, 120)
        rw = r.randrange(90, 180)
        rh = r.randrange(16, 34)
        d.ellipse([cx - rw, cy - rh, cx + rw, cy + rh], fill=(28, 36, 56, 255))
    x = 0
    while x < 640:
        w = r.randrange(28, 70)
        h = r.randrange(50, 150)
        top = 232 - h
        d.rectangle([x, top, x + w, 236], fill=(20, 26, 42, 255))
        for wy in range(top + 10, 230, 16):
            for wx in range(x + 6, x + w - 6, 12):
                if r.random() < 0.35:
                    d.rectangle([wx, wy, wx + 4, wy + 6], fill=(214, 176, 96, 255))
                elif r.random() < 0.2:
                    d.rectangle([wx, wy, wx + 4, wy + 6], fill=(96, 118, 150, 255))
        x += w + r.randrange(2, 12)
    for bx in (0, 474):
        d.rectangle([bx, 58, bx + 166, 262], fill=(26, 30, 46, 255))
        d.rectangle([bx + 16, 86, bx + 62, 262], fill=(32, 38, 56, 255))
        d.rectangle([bx + 94, 116, bx + 150, 262], fill=(32, 38, 56, 255))
        for wy in range(96, 252, 26):
            d.rectangle([bx + 24, wy, bx + 46, wy + 12], fill=(232, 196, 112, 255))
            d.rectangle([bx + 104, wy + 12, bx + 126, wy + 24], fill=(120, 146, 178, 255))
        d.rectangle([bx + 12, 58, bx + 154, 62], fill=(44, 50, 70, 255))
    d.rectangle([0, 252, 639, 359], fill=(30, 36, 50, 255))
    d.rectangle([0, 248, 639, 253], fill=(48, 56, 74, 255))
    for i in range(140):
        y = r.randrange(256, 356)
        x0 = r.randrange(0, 620)
        ln = r.randrange(6, 40)
        col = (58, 70, 92, 255) if r.random() < 0.7 else (78, 86, 104, 255)
        d.line([(x0, y), (x0 + ln, y)], fill=col)
    for lx in (120, 300, 512):
        od.polygon([(lx - 16, 260), (lx + 16, 260), (lx + 34, 340), (lx - 34, 340)],
                   fill=(246, 214, 138, 26))
        od.polygon([(lx - 8, 260), (lx + 8, 260), (lx + 18, 320), (lx - 18, 320)],
                   fill=(246, 214, 138, 20))
    d.rectangle([0, 286, 639, 292], fill=(40, 52, 44, 255))
    for i in range(60):
        gx = r.randrange(0, 640)
        d.line([(gx, 292), (gx + r.randrange(-3, 4), 286)], fill=(64, 88, 60, 255))
    for lx in (120, 300, 512):
        d.rectangle([lx, 150, lx + 4, 270], fill=(18, 20, 30, 255))
        d.rectangle([lx - 8, 142, lx + 12, 152], fill=(58, 54, 46, 255))
        d.ellipse([lx - 7, 144, lx + 11, 158], fill=(246, 216, 138, 255))
        od.ellipse([lx - 30, 122, lx + 34, 178], fill=(246, 216, 138, 18))
    od.ellipse([258, 294, 336, 320], fill=(0, 0, 0, 90))
    d.polygon([(268, 300), (318, 296), (326, 308), (272, 312)], fill=(58, 66, 88, 255))
    d.polygon([(276, 302), (312, 299), (316, 305), (278, 307)], fill=(70, 80, 104, 255))
    d.ellipse([250, 292, 272, 310], fill=(198, 160, 126, 255))
    d.ellipse([252, 288, 270, 302], fill=(44, 38, 42, 255))
    d.line([(330, 302), (356, 322)], fill=(86, 66, 48, 255))
    d.polygon([(332, 300), (378, 296), (380, 312), (334, 316)], fill=(142, 118, 84, 255))
    d.line([(340, 303), (372, 301)], fill=(104, 86, 62, 255))
    d.line([(342, 308), (368, 306)], fill=(104, 86, 62, 255))
    d.polygon([(392, 306), (406, 306), (402, 316), (396, 316)], fill=(170, 160, 140, 255))
    for i in range(1000):
        x0 = r.randrange(-20, 660)
        y0 = r.randrange(0, 360)
        ln = r.randrange(6, 16)
        od.line([(x0, y0), (x0 - 4, y0 + ln)], fill=(126, 152, 184, 130))
    img = Image.alpha_composite(img, ov)
    return add_outline(img, OUT, 0)


def prologue_forest():
    img = new(640, 360)
    d = ImageDraw.Draw(img)
    ov = Image.new("RGBA", (640, 360), (0, 0, 0, 0))
    od = ImageDraw.Draw(ov)
    r = rnd(7202)
    for y in range(252):
        t = y / 251.0
        d.line([(0, y), (639, y)], fill=(int(40 + 170 * t * t), int(56 + 152 * t * t),
                                         int(72 + 100 * t * t), 255))
    for rad, alpha in ((104, 16), (72, 22), (44, 34), (26, 60)):
        od.ellipse([520 - rad, 92 - rad, 520 + rad, 92 + rad],
                   fill=(252, 238, 186, alpha))
    d.ellipse([506, 78, 534, 106], fill=(255, 248, 214, 255))
    d.ellipse([510, 82, 530, 102], fill=(255, 252, 234, 255))
    d.polygon([(0, 206), (110, 176), (240, 210), (380, 172), (500, 208), (640, 184),
               (640, 262), (0, 262)], fill=(66, 96, 90, 255))
    d.polygon([(0, 228), (150, 204), (300, 234), (460, 202), (600, 232), (640, 224),
               (640, 270), (0, 270)], fill=(54, 82, 76, 255))
    d.rectangle([0, 246, 639, 359], fill=(62, 94, 58, 255))
    for i in range(1100):
        x = r.randrange(0, 640)
        y = r.randrange(248, 360)
        depth = (y - 248) / 111.0
        d.point((x, y), fill=(int(68 + 30 * depth), int(102 + 34 * depth),
                              int(62 + 22 * depth), 255))
    d.polygon([(232, 359), (296, 300), (340, 302), (380, 359)], fill=(118, 98, 72, 255))
    d.polygon([(250, 359), (303, 307), (333, 307), (358, 359)], fill=(138, 116, 86, 255))
    for i in range(110):
        d.point((r.randrange(244, 372), r.randrange(310, 358)), fill=(158, 134, 100, 255))
    for i in range(15):
        cx = i * 46 + r.randrange(-12, 12)
        cy = 4 + r.randrange(0, 24)
        rad = r.randrange(24, 42)
        d.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], fill=(36, 64, 48, 255))
        d.ellipse([cx - rad + 8, cy - rad + 6, cx + rad - 12, cy + rad - 10],
                  fill=(46, 80, 56, 255))
    for tx, scale in ((48, 1.0), (126, 0.72), (558, 0.95), (616, 0.78), (462, 0.5)):
        top = int(118 - 40 * (scale - 0.5))
        d.rectangle([tx - 11, top + 58, tx + 11, 302], fill=(56, 42, 32, 255))
        d.rectangle([tx - 6, top + 58, tx + 4, 302], fill=(82, 60, 42, 255))
        d.line([(tx + 4, top + 62), (tx + 4, 300)], fill=(62, 46, 36, 255))
        for k in range(4):
            cx = tx + r.randrange(-26, 26)
            cy = top + 18 - k * 16
            rad = int((44 - k * 5) * scale)
            d.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], fill=(42, 72, 50, 255))
            d.ellipse([cx - rad + 6, cy - rad + 4, cx + rad - 8, cy + rad - 8],
                      fill=(56, 94, 60, 255))
            d.ellipse([cx - rad + 12, cy - rad + 8, cx, cy + 4], fill=(72, 114, 70, 255))
    for k, alpha in ((0, 14), (30, 9)):
        od.polygon([(500 + k, 120), (520 + k, 120), (470 + k, 340), (410 + k, 340)],
                   fill=(252, 242, 198, alpha))
    for i in range(150):
        x = r.randrange(0, 640)
        y = r.randrange(252, 356)
        d.line([(x, y), (x - 4, y - 9)], fill=(42, 76, 50, 255))
        d.line([(x, y), (x + 4, y - 10)], fill=(54, 92, 56, 255))
        if r.random() < 0.13:
            d.point((x, y - 11), fill=(228, 200, 108, 255))
        elif r.random() < 0.09:
            d.point((x, y - 9), fill=(206, 128, 148, 255))
    d.line([(404, 330), (452, 322)], fill=(94, 72, 52, 255))
    d.line([(404, 332), (452, 324)], fill=(72, 54, 40, 255))
    od.ellipse([292, 302, 352, 322], fill=(24, 34, 28, 90))
    d.polygon([(306, 292), (338, 288), (344, 318), (302, 322)], fill=(56, 64, 88, 255))
    d.polygon([(312, 294), (332, 291), (334, 306), (310, 308)], fill=(70, 82, 112, 255))
    d.ellipse([310, 268, 338, 298], fill=(198, 160, 126, 255))
    d.ellipse([310, 262, 338, 284], fill=(44, 38, 42, 255))
    d.rectangle([314, 266, 320, 276], fill=(44, 38, 42, 255))
    d.line([(322, 280), (328, 280)], fill=(126, 76, 70, 255))
    img = Image.alpha_composite(img, ov)
    return add_outline(img, OUT, 0)


# --------------------------------------------------------------------- icons
def icon(kind):
    img = new(16, 16)
    d = ImageDraw.Draw(img)
    if kind == "map":
        d.polygon([(2, 3), (6, 2), (10, 4), (14, 3), (14, 13), (10, 12), (6, 14), (2, 12)],
                  fill=(202, 176, 128, 255))
        d.line([(6, 2), (6, 14)], fill=(146, 118, 80, 255))
        d.line([(10, 4), (10, 12)], fill=(146, 118, 80, 255))
        d.line([(3, 7), (5, 6)], fill=(120, 96, 66, 255))
        d.point((12, 6), fill=(168, 62, 52, 255))
    elif kind == "journal":
        d.polygon([(3, 2), (13, 2), (13, 14), (3, 14)], fill=(96, 70, 54, 255))
        d.polygon([(4, 3), (12, 3), (12, 13), (4, 13)], fill=(226, 208, 170, 255))
        d.line([(6, 6), (10, 6)], fill=(120, 96, 66, 255))
        d.line([(6, 8), (11, 8)], fill=(120, 96, 66, 255))
        d.line([(6, 10), (9, 10)], fill=(120, 96, 66, 255))
        d.rectangle([3, 2, 4, 14], fill=(62, 44, 36, 255))
    elif kind == "spark":
        d.polygon([(9, 1), (4, 9), (8, 9), (6, 15), (12, 6), (8, 6)], fill=BOLT)
        d.polygon([(9, 3), (6, 8), (9, 8), (8, 12), (11, 6), (9, 6)], fill=(248, 252, 255, 255))
    elif kind == "sight":
        d.ellipse([1, 4, 15, 12], fill=(34, 46, 66, 255))
        d.ellipse([3, 5, 13, 11], fill=BOLT)
        d.ellipse([6, 6, 10, 10], fill=(22, 30, 44, 255))
        d.point((8, 7), fill=(248, 252, 255, 255))
    elif kind == "surge":
        for i in range(3):
            d.line([(2 + i * 4, 3 + i), (5 + i * 4, 13 - i)], fill=BOLT)
        d.polygon([(1, 8), (15, 6), (15, 8), (1, 10)], fill=(198, 234, 255, 255))
    elif kind == "chapter":
        d.polygon([(8, 1), (15, 8), (8, 15), (1, 8)], fill=GOLD)
        d.polygon([(8, 4), (12, 8), (8, 12), (4, 8)], fill=GOLD_L)
        d.point((8, 8), fill=(255, 252, 232, 255))
    else:
        d.ellipse([3, 3, 13, 13], fill=GOLD)
    return add_outline(img, OUT, 1)


# --------------------------------------------------------------------- props
def waystone():
    img = new(48, 70)
    d = ImageDraw.Draw(img)
    d.ellipse([6, 60, 44, 70], fill=(0, 0, 0, 70))
    d.polygon([(10, 64), (16, 14), (32, 8), (39, 60)], fill=STONE_D)
    d.polygon([(13, 62), (19, 17), (31, 12), (36, 58)], fill=STONE)
    d.polygon([(19, 17), (31, 12), (33, 40), (23, 44)], fill=STONE_L)
    for i in range(4):
        d.line([(21, 24 + i * 8), (31, 22 + i * 8)], fill=BOLT if i % 2 == 0 else (86, 140, 168, 255))
    d.line([(26, 16), (26, 52)], fill=(96, 150, 178, 255))
    d.point((26, 30), fill=(240, 250, 255, 255))
    for i in range(10):
        d.point((15 + i * 2, 58), fill=REED)
    return add_outline(img, OUT, 1)


def snow_tree():
    img = new(78, 108)
    d = ImageDraw.Draw(img)
    d.ellipse([8, 98, 70, 108], fill=(0, 0, 0, 60))
    d.rectangle([35, 60, 43, 104], fill=(72, 62, 58, 255))
    d.rectangle([36, 60, 40, 104], fill=(96, 82, 72, 255))
    layers = ((92, 30, 62), (74, 24, 54), (56, 17, 44), (38, 10, 32))
    for cy, half, h in layers:
        d.polygon([(39, cy - h), (39 + half, cy), (39 - half, cy)], fill=(46, 84, 76, 255))
        d.polygon([(39, cy - h + 4), (39 + half - 6, cy - 2), (39 - half + 6, cy - 2)],
                  fill=(62, 106, 90, 255))
        d.polygon([(39 - half + 8, cy - 3), (39 + half - 8, cy - 3), (39 + half - 16, cy - 10),
                   (39 - half + 16, cy - 10)], fill=SNOW)
    d.polygon([(39, 6), (47, 24), (31, 24)], fill=SNOW)
    for i in range(18):
        d.point((rnd(7303).randrange(20, 60), rnd(7303).randrange(20, 96)), fill=SNOW_D)
    return add_outline(img, OUT, 1)


def ice_spire():
    img = new(44, 60)
    d = ImageDraw.Draw(img)
    d.ellipse([4, 52, 40, 60], fill=(0, 0, 0, 60))
    d.polygon([(8, 54), (16, 10), (26, 6), (36, 54)], fill=SNOW_D)
    d.polygon([(12, 52), (19, 14), (25, 10), (31, 52)], fill=(198, 226, 244, 255))
    d.polygon([(19, 14), (25, 10), (26, 34), (20, 38)], fill=(244, 252, 255, 255))
    d.line([(22, 16), (23, 48)], fill=(150, 194, 220, 255))
    d.polygon([(30, 54), (34, 30), (38, 28), (40, 54)], fill=(176, 208, 232, 255))
    return add_outline(img, OUT, 1)


def swamp_reed():
    img = new(40, 48)
    d = ImageDraw.Draw(img)
    r = rnd(7404)
    for i in range(7):
        x = 6 + i * 5 + r.randrange(-1, 2)
        h = r.randrange(20, 40)
        d.line([(x, 46), (x + r.randrange(-4, 5), 46 - h)], fill=REED if i % 2 else (74, 104, 62, 255))
        d.ellipse([x - 2, 46 - h - 3, x + 2, 46 - h + 1], fill=(146, 120, 70, 255))
    d.ellipse([2, 40, 38, 48], fill=None, outline=(52, 76, 62, 255))
    return add_outline(img, OUT, 1)


def dead_tree():
    img = new(92, 112)
    d = ImageDraw.Draw(img)
    r = rnd(7505)
    d.ellipse([8, 102, 84, 112], fill=(0, 0, 0, 60))
    d.polygon([(40, 108), (44, 30), (52, 30), (56, 108)], fill=(58, 50, 46, 255))
    d.polygon([(44, 108), (47, 32), (51, 32), (52, 108)], fill=(82, 70, 60, 255))
    for i in range(7):
        y = 34 + i * 10
        side = -1 if i % 2 == 0 else 1
        ln = r.randrange(14, 30)
        d.line([(48, y), (48 + side * ln, y - r.randrange(6, 16))], fill=(72, 60, 52, 255), width=2)
        d.line([(48 + side * ln // 2, y - 4), (48 + side * ln, y - r.randrange(10, 22))],
               fill=(64, 54, 48, 255))
    for i in range(8):
        d.arc([20 + i * 6, 20 + r.randrange(0, 30), 34 + i * 6, 44 + r.randrange(0, 30)],
              200, 340, fill=BOG)
    return add_outline(img, OUT, 1)


def ember_rock():
    img = new(58, 42)
    d = ImageDraw.Draw(img)
    r = rnd(7606)
    d.ellipse([4, 32, 54, 42], fill=(0, 0, 0, 60))
    d.ellipse([2, 10, 54, 38], fill=(60, 54, 56, 255))
    d.ellipse([6, 8, 50, 34], fill=(82, 74, 74, 255))
    d.polygon([(10, 24), (22, 12), (36, 14), (46, 26), (30, 28), (18, 28)], fill=(104, 92, 88, 255))
    for i in range(5):
        x = r.randrange(14, 44)
        y = r.randrange(18, 32)
        d.line([(x, y), (x + r.randrange(-6, 6), y + r.randrange(2, 8))], fill=EMBER)
        d.point((x, y), fill=EMBER_L)
    return add_outline(img, OUT, 1)


def ruin_column():
    img = new(44, 100)
    d = ImageDraw.Draw(img)
    r = rnd(7707)
    d.ellipse([2, 92, 42, 100], fill=(0, 0, 0, 60))
    d.rectangle([10, 86, 34, 96], fill=STONE_D)
    d.rectangle([12, 76, 32, 88], fill=STONE)
    d.rectangle([14, 22, 30, 78], fill=STONE)
    d.rectangle([16, 22, 22, 78], fill=STONE_L)
    d.rectangle([26, 22, 30, 78], fill=STONE_D)
    for i in range(6):
        d.line([(14, 28 + i * 9), (30, 28 + i * 9)], fill=(90, 92, 102, 255))
    d.rectangle([10, 14, 34, 24], fill=STONE_L)
    d.rectangle([12, 16, 32, 20], fill=STONE)
    d.polygon([(30, 14), (40, 18), (34, 26)], fill=STONE_D)
    for i in range(9):
        d.point((r.randrange(14, 30), r.randrange(24, 86)), fill=P["moss"])
    return add_outline(img, OUT, 1)


def city_gate():
    img = new(132, 108)
    d = ImageDraw.Draw(img)
    for x0, x1 in ((4, 44), (88, 128)):
        d.rectangle([x0, 26, x1, 102], fill=(96, 92, 96, 255))
        d.rectangle([x0 + 3, 26, x1 - 3, 100], fill=(128, 124, 126, 255))
        for row in range(8):
            y = 32 + row * 9
            d.line([(x0 + 3, y), (x1 - 3, y)], fill=(104, 100, 104, 255))
        d.rectangle([x0 - 2, 18, x1 + 2, 28], fill=(154, 150, 148, 255))
        d.rectangle([x0 - 2, 18, x1 + 2, 21], fill=(182, 178, 174, 255))
    d.rectangle([36, 12, 96, 34], fill=(110, 106, 108, 255))
    d.rectangle([39, 14, 93, 28], fill=(142, 138, 138, 255))
    d.polygon([(30, 12), (66, 2), (102, 12)], fill=(92, 88, 92, 255))
    # arch shadow and portcullis
    d.rectangle([44, 34, 88, 102], fill=(30, 32, 40, 255))
    for i in range(5):
        d.rectangle([46 + i * 9, 34, 48 + i * 9, 100], fill=(56, 56, 62, 255))
    # banners
    for bx, col in ((52, (150, 52, 54, 255)), (72, (52, 74, 130, 255))):
        d.polygon([(bx, 38), (bx + 8, 38), (bx + 8, 70), (bx + 4, 64), (bx, 70)], fill=col)
        d.line([(bx + 4, 40), (bx + 4, 56)], fill=GOLD)
    return add_outline(img, OUT, 1)


def main():
    for char in CHARS:
        for expr in EXPRESSIONS:
            save(portrait(char, expr), f"portraits/{char}_{expr}.png")
    save(prologue_city(), "ui/prologue_city.png")
    save(prologue_forest(), "ui/prologue_forest.png")
    for name in ("map", "journal", "spark", "sight", "surge", "chapter"):
        save(icon(name), f"ui/{name}.png")

    save(waystone(), "props/waystone.png")
    save(snow_tree(), "props/snow_tree.png")
    save(ice_spire(), "props/ice_spire.png")
    save(swamp_reed(), "props/swamp_reed.png")
    save(dead_tree(), "props/dead_tree.png")
    save(ember_rock(), "props/ember_rock.png")
    save(ruin_column(), "props/ruin_column.png")
    save(city_gate(), "props/city_gate.png")

    man_path = os.path.join(ART, "props.json")
    with open(man_path, encoding="utf-8") as fh:
        man = json.load(fh)
    man.update({
        "waystone": {"frames": 1, "fps": 1, "size": [48, 70], "origin": [24, 66],
                     "collision": [26, 12, 0, -6], "occluder": True,
                     "light": [0.58, 0.82, 1.0, 0.75]},
        "snow_tree": {"frames": 1, "fps": 1, "size": [78, 108], "origin": [39, 104],
                      "collision": [18, 10, 0, -5], "occluder": True},
        "ice_spire": {"frames": 1, "fps": 1, "size": [44, 60], "origin": [22, 56],
                      "collision": [18, 10, 0, -5], "occluder": True},
        "swamp_reed": {"frames": 1, "fps": 1, "size": [40, 48], "origin": [20, 46],
                       "collision": [0, 0, 0, 0], "occluder": False},
        "dead_tree": {"frames": 1, "fps": 1, "size": [92, 112], "origin": [46, 108],
                      "collision": [18, 12, 0, -6], "occluder": True},
        "ember_rock": {"frames": 1, "fps": 1, "size": [58, 42], "origin": [29, 38],
                       "collision": [40, 14, 0, -7], "occluder": False,
                       "light": [1.0, 0.6, 0.32, 0.7]},
        "ruin_column": {"frames": 1, "fps": 1, "size": [44, 100], "origin": [22, 96],
                        "collision": [22, 12, 0, -6], "occluder": True},
        "city_gate": {"frames": 1, "fps": 1, "size": [132, 108], "origin": [66, 104],
                      "collision": [124, 22, 0, -11], "occluder": True,
                      "light": [0.96, 0.84, 0.6, 0.45]},
    })
    with open(man_path, "w", encoding="utf-8") as fh:
        json.dump(man, fh, indent=2)
    print("phase 7 art generated")


if __name__ == "__main__":
    main()
