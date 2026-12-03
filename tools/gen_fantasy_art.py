"""Thunder Clapping - fantasy village / farming art additions.

Builds on the helpers from gen_world.py: soil tiles, crop growth stages,
farm decor, market/guild buildings and inventory item icons.
"""
from __future__ import annotations

import json
import math
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_world import (ART, TILE, P, new, save, add_outline, dither, rnd,
                       leaf_cluster, lighten, darken)  # noqa: E402

OUT = P["outline"]
CROP_COLORS = {
    "rice": (206, 176, 84), "wheat": (224, 192, 104), "potato": (186, 142, 92),
    "carrot": (224, 138, 52), "tomato": (200, 68, 54), "cabbage": (132, 190, 108),
    "onion": (222, 210, 186), "pumpkin": (226, 128, 52),
    "moonbell": (150, 194, 224),
}
P.setdefault("metal", (168, 172, 180, 255))
P.setdefault("accent_hi", (240, 190, 110, 255))


def soil(wet=False):
    """Tilled earth with raised furrows and clods; wet soil darkens and shines."""
    img = new(TILE, TILE)
    d = ImageDraw.Draw(img)
    r = rnd(3 if wet else 2)
    base = (72, 52, 40, 255) if wet else (110, 82, 57, 255)
    dark = (50, 36, 30, 255) if wet else (84, 60, 42, 255)
    light = (94, 70, 52, 255) if wet else (142, 110, 76, 255)
    d.rectangle([0, 0, TILE - 1, TILE - 1], fill=base)
    dither(d, (0, 0, TILE, TILE), dark, 0.16, r, 2)
    dither(d, (0, 0, TILE, TILE), light, 0.09, r, 3)
    # Loose clods and straw rather than regular ridges: a tiled 32px pattern
    # of lines repeats into a woven-mat moire across the field.
    for _ in range(6):
        x = r.randrange(1, TILE - 6)
        y = r.randrange(2, TILE - 3)
        w = r.randrange(4, 9)
        d.line([(x, y), (x + w, y + r.choice((-1, 0, 1)))], fill=dark, width=1)
        d.point((x + 1, y - 1), fill=lighten(base, 0.1))
    for _ in range(4):
        x = r.randrange(2, TILE - 4)
        y = r.randrange(2, TILE - 2)
        d.line([(x, y), (x + 1, y - 3)], fill=(178, 152, 96, 255))
    # clods and small stones
    for _ in range(8):
        x = r.randrange(2, TILE - 4)
        y = r.randrange(2, TILE - 3)
        w = r.randrange(2, 4)
        d.ellipse([x, y, x + w, y + 2], fill=dark)
        d.point((x, y), fill=light)
    for _ in range(3):
        x = r.randrange(3, TILE - 4)
        y = r.randrange(3, TILE - 3)
        d.point((x, y), fill=(148, 140, 128, 255))
    if wet:
        for _ in range(7):
            d.point((r.randrange(TILE), r.randrange(TILE)), fill=(124, 158, 164, 170))
    # No per-tile border: plots sit flush, so any outline repeats into a grid
    # of bricks. The field is separated by the ground it sits on instead.
    return img


def crop_rice(stage):
    """Paddy rice: splayed blades that thicken, then bend under golden ears."""
    img = new(TILE, 48)
    d = ImageDraw.Draw(img)
    heights = [7, 14, 22, 30][stage]
    tip_col = (206, 176, 84, 255) if stage >= 3 else (128, 176, 86, 255)
    dark = (74, 118, 60, 255) if stage < 3 else (150, 124, 54, 255)
    light = (156, 198, 104, 255) if stage < 3 else (236, 206, 116, 255)
    # water shimmer in the paddy bed
    if stage >= 1:
        d.line([(3, 46), (29, 46)], fill=(72, 116, 122, 160))
        d.point((11, 45), fill=(148, 196, 200, 150))
        d.point((22, 45), fill=(148, 196, 200, 150))
    blades = 8 + stage * 2
    for i in range(blades):
        bx = 5 + (i * 23) // blades
        by = 45
        h = heights + (i % 3) * 2 - (1 if i % 4 == 0 else 0)
        lean = (i % 3) - 1
        tip = (bx + lean * (1 + stage), by - h)
        d.line([(bx, by), (bx + lean, by - h // 2), tip], fill=dark, width=2)
        d.line([(bx, by), (bx + lean, by - h // 2), tip], fill=tip_col, width=1)
        d.point(tip, fill=light)
        if stage >= 3:
            for k in range(3):
                d.point((tip[0] + (k % 2) * 2 - 1, tip[1] + 1 + k * 2),
                        fill=(240, 214, 128, 255))
            d.point((tip[0], tip[1] - 1), fill=(250, 232, 168, 255))
        else:
            d.line([(tip[0], tip[1] + 2), (tip[0] - 2, tip[1] + 4)], fill=light)
    return img


def crop_carrot(stage):
    """Carrot: feathered tops that fill out, orange shoulders at maturity."""
    img = new(TILE, 40)
    d = ImageDraw.Draw(img)
    h = [5, 11, 17, 21][stage]
    for i in range(6):
        bx = 8 + i * 3
        top = 38 - h - (i % 3)
        d.line([(bx, 38), (bx + (i % 2) - 1 + (i - 3) // 2, top)],
               fill=(54, 104, 56, 255), width=2)
        d.line([(bx, 37), (bx + (i % 2) - 1 + (i - 3) // 2, top + 1)],
               fill=(98, 156, 72, 255), width=1)
        # feathery leaflets
        for k in range(1, 4):
            t = k / 4.0
            lx = bx + int(((i % 2) - 1 + (i - 3) // 2) * t)
            ly = 38 - int(h * t)
            d.point((lx - 2, ly + 1), fill=(132, 188, 92, 255))
            d.point((lx + 2, ly + 2), fill=(74, 128, 60, 255))
    if stage >= 2:
        for i in range(3):
            x = 10 + i * 5
            top_y = 34 + (i % 2)
            d.polygon([(x - 3, top_y), (x + 3, top_y), (x, top_y + 9)],
                      fill=(206, 116, 44, 255))
            d.line([(x - 2, top_y + 1), (x, top_y + 8)], fill=(238, 156, 72, 255))
            d.line([(x + 1, top_y + 2), (x + 1, top_y + 6)], fill=(164, 88, 34, 255))
            d.point((x - 1, top_y), fill=(246, 186, 104, 255))
    return img


def crop_cabbage(stage):
    """Cabbage: a seed leaf, then spreading outer leaves, then a tight head."""
    img = new(TILE, 36)
    d = ImageDraw.Draw(img)
    cx, base_y = 16, 34
    if stage == 0:
        d.line([(16, base_y), (16, base_y - 3)], fill=(84, 130, 62, 255))
        d.point((14, base_y - 3), fill=(120, 176, 88, 255))
        d.point((18, base_y - 4), fill=(120, 176, 88, 255))
        return img
    if stage == 1:
        for i in range(4):
            ang = -2.4 + i * 0.55
            ex = cx + int(6 * math.cos(ang) * 1.5)
            ey = base_y - 4 + int(3 * math.sin(ang))
            d.line([(cx, base_y), ((cx + ex) // 2, ey + 2), (ex, ey)],
                   fill=(72, 124, 62, 255), width=2)
            d.line([(cx, base_y - 1), ((cx + ex) // 2, ey + 1), (ex, ey - 1)],
                   fill=(116, 172, 86, 255), width=1)
        return img
    # outer wrapper leaves
    for i in range(5):
        ang = -2.6 + i * 0.42
        ex = cx + int(11 * math.cos(ang))
        ey = base_y - 6 + int(6 * math.sin(ang))
        d.polygon([(cx - 3, base_y - 2), (cx + 3, base_y - 2), (ex, ey)],
                  fill=(70, 122, 60, 255))
        d.polygon([(cx - 2, base_y - 3), (cx + 2, base_y - 3), (ex, ey + 1)],
                  fill=(124, 180, 94, 255))
    rad = 6 if stage == 2 else 9
    cy = base_y - rad - 1
    d.ellipse([cx - rad, cy - rad, cx + rad, cy + rad + 1], fill=(58, 106, 54, 255))
    d.ellipse([cx - rad + 1, cy - rad + 1, cx + rad - 1, cy + rad], fill=(140, 198, 112, 255))
    d.arc([cx - rad + 2, cy - rad + 2, cx + rad - 2, cy + rad - 1], 200, 340,
          fill=(184, 226, 146, 255), width=2)
    for i in range(3):
        d.line([(cx - 4 + i * 4, cy - rad + 3), (cx - 2 + i * 4, cy + 3)],
               fill=(102, 158, 84, 255))
    return img


def scarecrow():
    img = new(44, 74)
    d = ImageDraw.Draw(img)
    d.rectangle([20, 18, 24, 72], fill=P["wood_d"])
    d.rectangle([21, 19, 23, 71], fill=P["wood"])
    d.line([(6, 30), (38, 30)], fill=P["wood_d"], width=4)
    d.line([(7, 29), (37, 29)], fill=P["wood"], width=2)
    # straw body
    d.polygon([(14, 30), (30, 30), (32, 54), (12, 54)], fill=(178, 148, 86, 255))
    d.polygon([(16, 32), (28, 32), (29, 51), (15, 51)], fill=(206, 176, 108, 255))
    for i in range(5):
        d.line([(16 + i * 3, 34), (15 + i * 3, 50)], fill=(166, 136, 76, 255))
    # head sack
    d.ellipse([15, 8, 29, 26], fill=(206, 178, 126, 255))
    d.ellipse([16, 9, 28, 25], fill=(228, 204, 152, 255))
    d.point((19, 16), fill=OUT)
    d.point((25, 16), fill=OUT)
    d.line([(19, 21), (25, 21)], fill=(120, 88, 62, 255))
    # hat
    d.ellipse([9, 7, 35, 14], fill=P["thatch_d"])
    d.ellipse([10, 6, 34, 12], fill=P["thatch"])
    d.rectangle([17, 1, 27, 8], fill=P["thatch_d"])
    # straw hands
    for x in (8, 36):
        d.line([(x, 30), (x + (1 if x > 20 else -1), 38)], fill=(190, 158, 92, 255), width=2)
    return add_outline(img, OUT, 1)


def market_stall():
    """Timber stall with a scalloped awning, hanging goods and stacked produce."""
    img = new(132, 104)
    d = ImageDraw.Draw(img)
    # counter with apron boards and legs
    d.rectangle([6, 52, 126, 100], fill=P["wood_d"])
    d.rectangle([8, 54, 124, 96], fill=P["wood"])
    for x in range(12, 122, 14):
        d.line([(x, 56), (x, 94)], fill=(84, 60, 40, 255))
        d.line([(x + 1, 58), (x + 1, 92)], fill=(132, 96, 62, 255))
    d.rectangle([4, 46, 128, 56], fill=P["wood_l"])
    d.line([(4, 48), (128, 48)], fill=(188, 150, 100, 255))
    d.line([(4, 55), (128, 55)], fill=(96, 68, 44, 255))
    for x in (10, 116):
        d.rectangle([x, 16, x + 6, 58], fill=P["wood_d"])
        d.rectangle([x + 1, 17, x + 5, 57], fill=P["wood"])
    # awning: alternating red and cream, scalloped hem, shadow beneath
    for i in range(6):
        x0 = 2 + i * 22
        col = (176, 70, 58, 255) if i % 2 == 0 else (228, 212, 178, 255)
        d.polygon([(x0, 20), (x0 + 22, 20), (x0 + 20, 38), (x0 + 2, 38)], fill=col)
        d.line([(x0 + 2, 21), (x0 + 20, 21)], fill=lighten(col, 0.2))
        hem = (146, 54, 46, 255) if i % 2 == 0 else (198, 184, 154, 255)
        d.polygon([(x0 + 2, 38), (x0 + 20, 38), (x0 + 18, 44), (x0 + 4, 44)], fill=hem)
        d.pieslice([x0 + 8, 42, x0 + 16, 50], 0, 180, fill=hem)
    d.rectangle([0, 16, 132, 22], fill=P["wood_d"])
    d.line([(0, 17), (132, 17)], fill=(158, 118, 72, 255))
    # hanging produce strings
    for i, col in enumerate([(214, 140, 58, 255), (146, 190, 96, 255), (198, 76, 66, 255)]):
        hx = 26 + i * 40
        d.line([(hx, 22), (hx, 28)], fill=(96, 82, 60, 255))
        for k in range(3):
            d.ellipse([hx - 3, 28 + k * 6, hx + 3, 34 + k * 6], fill=col)
            d.point((hx - 1, 30 + k * 6), fill=(250, 232, 190, 255))
    # produce baskets on the counter
    for i, col in enumerate([(216, 138, 52, 255), (142, 188, 98, 255), (204, 80, 70, 255)]):
        bx = 20 + i * 32
        d.ellipse([bx - 9, 38, bx + 9, 48], fill=(120, 88, 56, 255))
        d.arc([bx - 9, 38, bx + 9, 48], 0, 180, fill=(160, 122, 78, 255), width=1)
        for k in range(3):
            cx = bx - 5 + k * 5
            d.ellipse([cx - 3, 38 - (k % 2), cx + 3, 44 - (k % 2)], fill=col)
            d.point((cx - 1, 39 - (k % 2)), fill=(250, 236, 198, 255))
    # crate and sack at the sides
    d.rectangle([98, 74, 124, 96], fill=P["wood_d"])
    d.rectangle([100, 76, 122, 94], fill=P["wood_l"])
    d.line([(100, 76), (122, 94)], fill=P["wood_d"])
    d.line([(122, 76), (100, 94)], fill=P["wood_d"])
    d.ellipse([6, 82, 26, 98], fill=(206, 190, 156, 255))
    d.ellipse([8, 83, 24, 96], fill=(224, 210, 178, 255))
    d.line([(11, 88), (21, 88)], fill=(178, 160, 126, 255))
    return add_outline(img, OUT, 1)


def notice_board():
    img = new(84, 76)
    d = ImageDraw.Draw(img)
    for x in (8, 72):
        d.rectangle([x, 26, x + 5, 74], fill=P["wood_d"])
        d.rectangle([x + 1, 27, x + 4, 73], fill=P["wood"])
    d.rectangle([2, 6, 82, 54], fill=P["wood_d"])
    d.rectangle([4, 8, 80, 52], fill=(160, 122, 78, 255))
    r = rnd(88)
    for i in range(5):
        x = 8 + (i % 3) * 24
        y = 11 + (i // 3) * 20
        d.rectangle([x, y, x + 20, y + 15], fill=(232, 224, 198, 255))
        d.rectangle([x, y, x + 20, y + 15], outline=(120, 94, 66, 255))
        for k in range(3):
            d.line([(x + 2, y + 4 + k * 3), (x + 16 - (k % 2) * 4, y + 4 + k * 3)],
                   fill=(96, 88, 78, 255))
        d.point((x + 10, y + 1), fill=(180, 62, 52, 255))
    d.polygon([(2, 6), (42, -2), (82, 6)], fill=P["thatch_d"])
    d.polygon([(4, 6), (42, 0), (80, 6)], fill=P["thatch"])
    return add_outline(img, OUT, 1)


def workbench():
    img = new(76, 54)
    d = ImageDraw.Draw(img)
    d.rectangle([4, 20, 72, 30], fill=P["wood_d"])
    d.rectangle([5, 21, 71, 28], fill=P["wood_l"])
    for x in (8, 62):
        d.rectangle([x, 28, x + 6, 52], fill=P["wood_d"])
        d.rectangle([x + 1, 29, x + 5, 51], fill=P["wood"])
    # tools on bench
    d.line([(14, 20), (24, 8)], fill=P["wood"], width=3)
    d.polygon([(22, 10), (30, 4), (33, 9), (25, 15)], fill=P["metal"])
    d.rectangle([38, 10, 44, 20], fill=(120, 92, 62, 255))
    d.line([(41, 10), (41, 2)], fill=P["metal"], width=2)
    d.rectangle([54, 14, 66, 20], fill=(150, 120, 80, 255))
    d.line([(55, 16), (65, 16)], fill=(96, 72, 48, 255))
    # shavings
    for i in range(5):
        d.point((16 + i * 9, 34 + (i % 2) * 8), fill=(196, 162, 108, 255))
    return add_outline(img, OUT, 1)


def guild_hall():
    """Ashmara's guild hall: stone footing, plaster and beam walls, tiled roof,
    arched door, shuttered windows, hanging banners and a carved sign."""
    w, h = 264, 216
    img = new(w, h)
    d = ImageDraw.Draw(img)
    r = rnd(303)
    # stone footing with courses
    d.rectangle([20, 152, 244, 200], fill=P["stone_d"])
    for row, y in enumerate(range(154, 200, 9)):
        x = 22 - (row % 2) * 9
        while x < 242:
            bw = 20 + (x * 7 + row * 3) % 7
            d.rectangle([x, y, x + bw, y + 7], fill=P["stone"])
            d.line([(x + 1, y), (x + bw - 1, y)], fill=P["stone_l"])
            d.line([(x + 1, y + 7), (x + bw - 1, y + 7)], fill=darken(P["stone"], 0.22))
            x += bw + 1
    # steps
    d.rectangle([98, 190, 166, 208], fill=P["stone_d"])
    d.rectangle([100, 192, 164, 202], fill=P["stone_l"])
    for x in range(102, 162, 12):
        d.line([(x, 192), (x, 202)], fill=P["stone"])
    # plaster wall with dark timber framing
    d.rectangle([30, 86, 234, 160], fill=P["plaster_d"])
    d.rectangle([32, 88, 232, 158], fill=P["plaster"])
    for x in (34, 96, 168, 226):
        d.rectangle([x, 88, x + 6, 158], fill=P["wood_d"])
        d.line([(x + 1, 88), (x + 1, 157)], fill=P["wood"])
    for y in (90, 118, 156):
        d.rectangle([32, y, 232, y + 5], fill=P["wood_d"])
    for x in range(42, 226, 24):
        d.point((x, 104), fill=(184, 170, 148, 255))
    # arched double door
    d.rectangle([112, 112, 152, 160], fill=(40, 32, 30, 255))
    d.pieslice([112, 98, 152, 136], 180, 360, fill=(40, 32, 30, 255))
    d.rectangle([115, 116, 149, 159], fill=(104, 68, 46, 255))
    d.pieslice([115, 102, 149, 138], 180, 360, fill=(104, 68, 46, 255))
    for k in range(3):
        d.line([(120 + k * 9, 112), (120 + k * 9, 158)], fill=(82, 52, 36, 255))
    d.line([(132, 106), (132, 158)], fill=(58, 40, 32, 255))
    d.ellipse([124, 136, 129, 141], fill=P["glow"])
    d.ellipse([137, 136, 142, 141], fill=P["glow"])
    d.line([(118, 159), (146, 159)], fill=(250, 196, 108, 90))
    # shuttered windows with warm light
    for wx in (52, 184):
        d.rectangle([wx - 3, 96, wx + 31, 120], fill=P["wood_d"])
        d.rectangle([wx, 99, wx + 28, 117], fill=(44, 34, 30, 255))
        d.pieslice([wx, 92, wx + 28, 116], 180, 360, fill=P["wood_d"])
        d.rectangle([wx + 2, 101, wx + 26, 115], fill=P["glass"])
        d.line([(wx + 14, 100), (wx + 14, 115)], fill=(74, 48, 34, 255))
        d.line([(wx + 2, 108), (wx + 26, 108)], fill=(74, 48, 34, 255))
        for sx0 in (wx - 10, wx + 29):
            d.rectangle([sx0, 99, sx0 + 8, 118], fill=(126, 84, 56, 255))
            d.line([(sx0 + 2, 99), (sx0 + 2, 118)], fill=(96, 62, 42, 255))
    # tiled roof with barge boards
    d.polygon([(8, 92), (256, 92), (216, 36), (132, 4), (48, 36)], fill=P["tile_red_d"])
    d.polygon([(20, 88), (244, 88), (208, 42), (132, 12), (56, 42)], fill=P["tile_red"])
    for i in range(11):
        y = 44 + i * 4
        d.line([(22 + i, y + 5), (242 - i, y + 5)], fill=P["tile_red_d"])
        d.line([(24 + i, y + 3), (240 - i, y + 3)], fill=P["tile_red_l"])
    d.line([(132, 6), (132, 92)], fill=(84, 44, 38, 255), width=3)
    d.line([(48, 36), (8, 92)], fill=(74, 66, 72, 255), width=3)
    d.line([(216, 36), (256, 92)], fill=(74, 66, 72, 255), width=3)
    # gable banners
    for bx, flip in ((52, 1), (212, -1)):
        d.line([(bx, 88), (bx, 26)], fill=P["wood_d"], width=3)
        d.polygon([(bx, 30), (bx + flip * 30, 36), (bx, 70)], fill=(92, 54, 46, 255))
        d.polygon([(bx, 34), (bx + flip * 24, 38), (bx, 66)], fill=(176, 72, 58, 255))
        d.line([(bx + flip * 8, 44), (bx + flip * 16, 45)], fill=P["accent_hi"], width=2)
        d.polygon([(bx + flip * 6, 50), (bx + flip * 14, 50), (bx + flip * 10, 60)],
                  fill=P["accent_hi"])
    # carved sign over the door
    d.rectangle([100, 78, 164, 92], fill=P["wood_d"])
    d.rectangle([102, 80, 162, 90], fill=(198, 160, 100, 255))
    d.line([(108, 84), (156, 84)], fill=(120, 88, 58, 255))
    d.line([(112, 87), (152, 87)], fill=(120, 88, 58, 255))
    # lantern pair beside the door
    for lx in (104, 160):
        d.line([(lx, 90), (lx, 100)], fill=(60, 48, 40, 255))
        d.rectangle([lx - 4, 100, lx + 4, 110], fill=(56, 48, 44, 255))
        d.rectangle([lx - 2, 102, lx + 2, 108], fill=P["glow"])
    # moss and weathering
    for _ in range(34):
        d.point((r.randrange(24, 244), r.randrange(96, 154)), fill=(96, 128, 78, 255))
    for _ in range(20):
        d.point((r.randrange(40, 230), r.randrange(40, 90)), fill=(102, 138, 72, 255))
    return add_outline(img, OUT, 1)


def banner():
    img = new(26, 72)
    d = ImageDraw.Draw(img)
    d.rectangle([11, 8, 15, 70], fill=P["wood_d"])
    d.rectangle([12, 9, 14, 69], fill=P["wood"])
    d.polygon([(3, 10), (23, 10), (23, 46), (13, 56), (3, 46)], fill=(88, 50, 44, 255))
    d.polygon([(5, 12), (21, 12), (21, 43), (13, 52), (5, 43)], fill=(176, 74, 58, 255))
    d.line([(13, 18), (13, 42)], fill=P["accent_hi"], width=2)
    d.line([(8, 26), (18, 26)], fill=P["accent_hi"], width=2)
    return add_outline(img, OUT, 1)



def crop_wheat(stage):
    """Wheat: thin blades that stiffen into golden ears."""
    img = new(TILE, 48)
    d = ImageDraw.Draw(img)
    heights = [8, 16, 26, 35][stage]
    blades = 7 + stage
    for i in range(blades):
        bx = 5 + (i * 22) // blades
        h = heights + (i % 3) * 2 - (2 if i % 5 == 0 else 0)
        lean = (i % 3) - 1
        tip = (bx + lean, 46 - h)
        d.line([(bx, 46), (bx + lean, 46 - h // 2), tip], fill=(88, 136, 64, 255), width=2)
        d.line([(bx, 46), (bx + lean, 46 - h // 2), tip], fill=(138, 186, 92, 255), width=1)
        if stage >= 2:
            for k in range(3):
                d.point((tip[0] - 1 + k % 2, tip[1] + 1 + k * 2), fill=(228, 196, 104, 255))
            d.point((tip[0], tip[1] - 1), fill=(246, 222, 140, 255))
        if stage >= 3:
            d.line([(tip[0] - 1, tip[1] + 1), (tip[0] + 2, tip[1] + 4)], fill=(206, 172, 88, 255))
    return img


def crop_potato(stage):
    """Potato: low leafy bush, tubers pushing out of the soil at maturity."""
    img = new(TILE, 44)
    d = ImageDraw.Draw(img)
    rad = [5, 9, 12, 13][stage]
    for i in range(6):
        ang = i * 0.9
        cx = 16 + int(math.cos(ang) * rad * 0.7)
        cy = 33 + int(math.sin(ang) * rad * 0.4)
        d.ellipse([cx - 5, cy - 4, cx + 5, cy + 3], fill=(62, 108, 58, 255))
        d.ellipse([cx - 4, cy - 3, cx + 4, cy + 2], fill=(96, 148, 74, 255))
        d.point((cx - 2, cy - 2), fill=(140, 188, 104, 255))
    if stage >= 3:
        for x, y in ((9, 38), (21, 40), (15, 42)):
            d.ellipse([x - 3, y - 2, x + 3, y + 2], fill=(176, 132, 82, 255))
            d.point((x - 1, y - 1), fill=(208, 170, 112, 255))
    return img


def crop_tomato(stage):
    """Tomato: climbing vine with red fruit late in the cycle."""
    img = new(TILE, 48)
    d = ImageDraw.Draw(img)
    stem_h = [9, 18, 27, 31][stage]
    d.line([(16, 46), (16, 46 - stem_h)], fill=(72, 118, 60, 255), width=2)
    for i in range(2 + stage):
        y = 44 - i * (stem_h // max(1, 2 + stage))
        d.line([(16, y), (8 + (i % 2) * 14, y - 5)], fill=(94, 146, 72, 255), width=1)
        d.ellipse([5 + (i % 2) * 14, y - 9, 13 + (i % 2) * 14, y - 4], fill=(110, 164, 82, 255))
    if stage >= 2:
        for x, y in ((9, 33), (22, 29), (13, 22)):
            d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(198, 62, 48, 255))
            d.ellipse([x - 2, y - 3, x + 1, y + 1], fill=(230, 96, 72, 255))
            d.point((x, y - 4), fill=(104, 152, 72, 255))
    return img


def crop_onion(stage):
    """Onion: blue-green shoots over a pale bulb."""
    img = new(TILE, 40)
    d = ImageDraw.Draw(img)
    h = [6, 12, 18, 21][stage]
    for i in range(5):
        bx = 10 + i * 3
        d.line([(16, 37), (bx, 37 - h - (i % 2) * 2)], fill=(96, 148, 96, 255), width=1)
    if stage >= 2:
        w = 5 if stage == 2 else 7
        d.ellipse([16 - w, 30, 16 + w, 39], fill=(206, 190, 158, 255))
        d.ellipse([16 - w + 1, 31, 16 + w - 1, 37], fill=(232, 218, 190, 255))
        d.line([(16 - w + 2, 33), (16 + w - 2, 33)], fill=(184, 164, 136, 255))
        d.line([(16, 30), (16, 38)], fill=(190, 170, 142, 255))
    return img


def crop_pumpkin(stage):
    """Pumpkin: broad leaves and a ribbed orange gourd."""
    img = new(TILE, 44)
    d = ImageDraw.Draw(img)
    for i in range(4):
        cx = 8 + i * 6
        cy = 36 - (i % 2) * 3 - stage
        d.ellipse([cx - 5, cy - 3, cx + 5, cy + 2], fill=(72, 118, 58, 255))
        d.line([(cx - 4, cy - 2), (cx + 3, cy + 1)], fill=(104, 156, 78, 255))
    if stage >= 2:
        w = 6 if stage == 2 else 9
        h = 5 if stage == 2 else 7
        d.ellipse([16 - w, 37 - h, 16 + w, 37 + h], fill=(196, 110, 44, 255))
        for k in range(-1, 2):
            d.arc([16 - w + k, 37 - h, 16 + w + k, 37 + h], 100, 260,
                  fill=(224, 142, 62, 255))
        d.line([(16, 30), (16, 26)], fill=(96, 130, 64, 255), width=2)
    return img


def crop_moonbell(stage):
    """Moonbell: a rare autumn flower with pale blue bells."""
    img = new(TILE, 52)
    d = ImageDraw.Draw(img)
    h = [7, 15, 24, 30][stage]
    for i in range(3):
        bx = 9 + i * 7
        d.line([(bx, 50), (bx + (i - 1), 50 - h)], fill=(72, 118, 92, 255), width=1)
        if stage >= 2:
            tip = (bx + (i - 1), 50 - h)
            d.ellipse([tip[0] - 3, tip[1] - 1, tip[0] + 3, tip[1] + 5],
                      fill=(150, 194, 224, 255))
            d.ellipse([tip[0] - 3, tip[1] + 2, tip[0] + 3, tip[1] + 6],
                      fill=(108, 154, 202, 255))
            d.point((tip[0], tip[1] + 1), fill=(236, 248, 255, 255))
    if stage >= 3:
        d.point((15, 18), fill=(226, 244, 255, 255))
        d.point((23, 23), fill=(226, 244, 255, 255))
    return img


def kitchen():
    """Village kitchen: stone hearth, iron pot and hanging herbs."""
    img = new(84, 68)
    d = ImageDraw.Draw(img)
    d.rectangle([6, 30, 78, 62], fill=(112, 116, 122, 255))
    for row in range(3):
        for col in range(6):
            x = 8 + col * 12 + (row % 2) * 5
            y = 32 + row * 10
            d.rectangle([x, y, x + 10, y + 8], fill=(136, 140, 148, 255),
                        outline=(88, 92, 100, 255))
    d.rectangle([22, 14, 62, 46], fill=(96, 100, 108, 255))
    d.ellipse([28, 30, 56, 44], fill=(48, 50, 56, 255))
    d.ellipse([30, 31, 54, 41], fill=(74, 78, 86, 255))
    d.rectangle([26, 12, 58, 18], fill=(160, 164, 170, 255))
    d.line([(36, 8), (36, 14)], fill=(74, 78, 84, 255))
    d.line([(48, 8), (48, 14)], fill=(74, 78, 84, 255))
    for i in range(3):
        d.line([(68, 22 + i * 4), (76, 18 + i * 4)], fill=(120, 154, 88, 255))
        d.ellipse([73, 16 + i * 4, 78, 21 + i * 4], fill=(94, 134, 72, 255))
    d.rectangle([10, 8, 18, 30], fill=(122, 92, 58, 255))
    return add_outline(img, OUT, 1)


def forge():
    """Village forge: squat furnace, glowing coals and an anvil."""
    img = new(88, 72)
    d = ImageDraw.Draw(img)
    d.rectangle([8, 26, 50, 64], fill=(94, 88, 84, 255))
    d.rectangle([10, 28, 48, 60], fill=(112, 104, 98, 255))
    for row in range(3):
        d.line([(12, 34 + row * 9), (46, 34 + row * 9)], fill=(78, 72, 70, 255))
    d.rectangle([18, 38, 40, 56], fill=(48, 38, 36, 255))
    d.ellipse([22, 46, 36, 54], fill=(224, 118, 44, 255))
    d.ellipse([25, 48, 33, 52], fill=(250, 196, 88, 255))
    d.polygon([(54, 58), (84, 58), (78, 52), (60, 52)], fill=(76, 80, 88, 255))
    d.rectangle([62, 50, 78, 58], fill=(104, 110, 120, 255))
    d.rectangle([64, 58, 76, 64], fill=(72, 76, 84, 255))
    d.line([(56, 62), (84, 62)], fill=(58, 62, 68, 255))
    d.line([(54, 34), (66, 44)], fill=(96, 90, 84, 255), width=3)
    d.rectangle([62, 40, 70, 46], fill=(110, 104, 98, 255))
    return add_outline(img, OUT, 1)


def animal(kind):
    """Coop and barn residents as small standing sprites."""
    img = new(20, 18)
    d = ImageDraw.Draw(img)
    if kind == "chicken":
        d.ellipse([4, 6, 15, 14], fill=(238, 232, 214, 255))
        d.ellipse([5, 7, 14, 13], fill=(250, 246, 232, 255))
        d.ellipse([11, 3, 17, 10], fill=(246, 240, 224, 255))
        d.polygon([(16, 6), (20, 7), (16, 9)], fill=(224, 154, 54, 255))
        d.polygon([(12, 3), (14, 0), (15, 3)], fill=(206, 66, 54, 255))
        d.point((15, 5), fill=(36, 30, 34, 255))
        d.line([(7, 14), (7, 17)], fill=(216, 150, 54, 255))
        d.line([(12, 14), (12, 17)], fill=(216, 150, 54, 255))
        d.polygon([(2, 7), (5, 9), (4, 12)], fill=(232, 226, 208, 255))
    elif kind == "cow":
        d.ellipse([3, 5, 17, 14], fill=(236, 234, 228, 255))
        d.ellipse([5, 6, 15, 13], fill=(250, 248, 242, 255))
        d.ellipse([7, 7, 11, 10], fill=(52, 46, 44, 255))
        d.ellipse([12, 8, 15, 11], fill=(52, 46, 44, 255))
        d.ellipse([13, 2, 19, 9], fill=(244, 242, 236, 255))
        d.point((17, 5), fill=(34, 30, 30, 255))
        d.line([(15, 2), (14, 0)], fill=(214, 202, 172, 255))
        d.line([(18, 2), (19, 0)], fill=(214, 202, 172, 255))
        d.line([(5, 14), (5, 17)], fill=(228, 226, 220, 255))
        d.line([(14, 14), (14, 17)], fill=(228, 226, 220, 255))
    else:
        d.ellipse([3, 6, 16, 14], fill=(196, 188, 174, 255))
        d.ellipse([5, 7, 14, 13], fill=(218, 210, 196, 255))
        d.ellipse([12, 3, 18, 10], fill=(212, 204, 190, 255))
        d.point((16, 6), fill=(40, 34, 32, 255))
        d.line([(13, 2), (11, 0)], fill=(154, 144, 128, 255))
        d.line([(17, 2), (19, 0)], fill=(154, 144, 128, 255))
        d.line([(15, 9), (15, 11)], fill=(180, 172, 158, 255))
        d.line([(5, 14), (5, 17)], fill=(120, 108, 94, 255))
        d.line([(14, 14), (14, 17)], fill=(120, 108, 94, 255))
        d.polygon([(2, 5), (4, 8), (1, 8)], fill=(188, 180, 166, 255))
    return add_outline(img, OUT, 1)


def item_icon(name):
    img = new(18, 18)
    d = ImageDraw.Draw(img)
    if name == "wood":
        d.rounded_rectangle([2, 5, 16, 13], radius=4, fill=P["bark_d"])
        d.rounded_rectangle([3, 6, 15, 12], radius=3, fill=P["bark"])
        d.ellipse([2, 6, 7, 12], fill=P["wood_l"])
    elif name == "stone":
        d.ellipse([2, 5, 15, 16], fill=P["rock_d"])
        d.ellipse([3, 4, 13, 13], fill=P["rock"])
        d.ellipse([5, 5, 10, 9], fill=P["rock_l"])
    elif name == "fiber":
        for i in range(4):
            d.line([(4 + i * 3, 16), (7 + i * 2, 3 + i % 2)], fill=(112, 156, 78, 255), width=2)
        d.line([(3, 11), (15, 11)], fill=(178, 154, 92, 255))
    elif name == "coin":
        d.ellipse([2, 2, 16, 16], fill=(178, 132, 48, 255))
        d.ellipse([3, 3, 15, 15], fill=(240, 200, 96, 255))
        d.ellipse([5, 5, 13, 13], fill=(206, 158, 62, 255))
        d.line([(9, 6), (9, 12)], fill=(250, 228, 150, 255))
    elif name.startswith("seed_"):
        crop = name.split("_")[1]
        col = CROP_COLORS.get(crop, (200, 200, 200))
        d.polygon([(9, 2), (15, 10), (9, 16), (3, 10)], fill=(122, 94, 58, 255))
        d.polygon([(9, 4), (13, 10), (9, 14), (5, 10)], fill=(162, 128, 80, 255))
        d.ellipse([7, 7, 11, 11], fill=(*col, 255))
    elif name.startswith("crop_"):
        parts = name.split("_")
        crop = parts[1]
        quality = parts[2] if len(parts) > 2 else ""
        col = CROP_COLORS.get(crop, (200, 200, 200))
        dark = tuple(max(0, c - 52) for c in col)
        light = tuple(min(255, c + 44) for c in col)
        if crop == "rice":
            for i in range(3):
                d.line([(5 + i * 4, 16), (5 + i * 4, 3)], fill=(*col, 255), width=1)
                for k in range(3):
                    d.point((4 + i * 4, 5 + k * 3), fill=(*light, 255))
        elif crop == "wheat":
            for i in range(3):
                d.line([(5 + i * 4, 16), (6 + i * 4, 4)], fill=(*col, 255), width=1)
                d.ellipse([3 + i * 4, 2, 8 + i * 4, 8], fill=(*light, 255))
        elif crop == "carrot":
            d.polygon([(6, 4), (12, 4), (9, 16)], fill=(*col, 255))
            d.line([(7, 5), (9, 14)], fill=(*light, 255))
            d.line([(9, 4), (7, 1)], fill=(96, 152, 70, 255))
            d.line([(9, 4), (12, 1)], fill=(120, 176, 84, 255))
        elif crop == "potato":
            d.ellipse([3, 6, 16, 16], fill=(*dark, 255))
            d.ellipse([4, 6, 14, 14], fill=(*col, 255))
            for p in ((6, 8), (10, 7), (8, 12), (12, 11)):
                d.point(p, fill=(*light, 255))
        elif crop == "tomato":
            d.ellipse([3, 4, 16, 16], fill=(*dark, 255))
            d.ellipse([4, 4, 14, 14], fill=(*col, 255))
            d.ellipse([6, 5, 10, 9], fill=(*light, 255))
            d.line([(9, 3), (7, 1)], fill=(96, 152, 70, 255))
            d.line([(9, 3), (11, 1)], fill=(120, 176, 84, 255))
        elif crop == "onion":
            d.ellipse([3, 6, 16, 16], fill=(*dark, 255))
            d.ellipse([4, 7, 14, 15], fill=(*col, 255))
            d.line([(9, 6), (9, 1)], fill=(108, 160, 96, 255))
            d.line([(9, 6), (6, 2)], fill=(132, 180, 108, 255))
        elif crop == "pumpkin":
            d.ellipse([2, 5, 17, 16], fill=(*dark, 255))
            d.ellipse([3, 5, 15, 15], fill=(*col, 255))
            for k in range(3):
                d.arc([4 + k * 3, 6, 11 + k * 3, 15], 90, 270, fill=(*light, 255))
            d.line([(9, 5), (9, 2)], fill=(102, 138, 68, 255), width=2)
        elif crop == "cabbage":
            d.ellipse([2, 4, 16, 16], fill=(*dark, 255))
            d.ellipse([4, 5, 14, 14], fill=(*col, 255))
            d.arc([4, 5, 14, 14], 200, 340, fill=(*light, 255), width=1)
        elif crop == "moonbell":
            d.line([(9, 16), (9, 5)], fill=(104, 148, 106, 255))
            d.ellipse([5, 3, 13, 12], fill=(*col, 255))
            d.ellipse([6, 5, 12, 11], fill=(*light, 255))
            d.point((9, 6), fill=(244, 252, 255, 255))
        if quality == "fine":
            d.arc([1, 1, 17, 17], 0, 360, fill=(204, 210, 222, 255))
        elif quality == "prime":
            d.arc([1, 1, 17, 17], 0, 360, fill=(246, 208, 106, 255))
            d.point((15, 3), fill=(255, 240, 180, 255))
    elif name in ("axe", "iron_axe"):
        d.line([(5, 16), (12, 3)], fill=P["wood"], width=3)
        head = P["metal"] if name == "axe" else (198, 210, 224, 255)
        d.polygon([(9, 4), (16, 2), (16, 8), (11, 9)], fill=head)
        d.line([(11, 3), (15, 3)], fill=(236, 242, 248, 255))
    elif name in ("sword", "steel_sword"):
        d.line([(4, 14), (13, 3)], fill=(214, 222, 232, 255), width=2)
        d.line([(5, 13), (13, 4)], fill=(248, 252, 255, 255), width=1)
        d.line([(3, 11), (8, 15)], fill=(196, 158, 78, 255), width=2)
        d.line([(2, 15), (5, 16)], fill=P["wood_d"], width=2)
    elif name == "dagger":
        d.line([(4, 14), (12, 4)], fill=(214, 222, 232, 255), width=2)
        d.line([(5, 13), (12, 5)], fill=(250, 254, 255, 255), width=1)
        d.line([(3, 11), (7, 15)], fill=(206, 168, 84, 255), width=2)
        d.line([(2, 15), (5, 16)], fill=(86, 58, 38, 255), width=2)
    elif name == "war_axe":
        d.line([(4, 16), (12, 4)], fill=(102, 68, 42, 255), width=3)
        d.polygon([(2, 3), (9, 1), (12, 4), (7, 8), (2, 7)], fill=(176, 188, 202, 255))
        d.polygon([(13, 4), (17, 6), (15, 11), (11, 9)], fill=(196, 208, 220, 255))
        d.line([(4, 3), (8, 3)], fill=(240, 248, 255, 255))
        d.line([(13, 6), (15, 8)], fill=(238, 246, 252, 255))
    elif name == "spear":
        d.line([(2, 16), (13, 4)], fill=(132, 94, 58, 255), width=2)
        d.line([(3, 15), (12, 5)], fill=(158, 116, 74, 255), width=1)
        d.polygon([(12, 5), (17, 1), (16, 6), (13, 8)], fill=(206, 216, 228, 255))
        d.line([(13, 5), (16, 2)], fill=(244, 250, 255, 255))
        d.line([(10, 8), (14, 10)], fill=(196, 158, 78, 255))
    elif name == "bow":
        d.arc([1, 2, 17, 16], 250, 110, fill=(122, 88, 52, 255), width=2)
        d.arc([2, 3, 15, 15], 250, 110, fill=(158, 118, 72, 255), width=1)
        d.line([(3, 4), (3, 14)], fill=(226, 220, 198, 255))
        d.line([(9, 9), (17, 9)], fill=(206, 216, 228, 255))
        d.polygon([(16, 8), (18, 9), (16, 10)], fill=(198, 208, 220, 255))
    elif name == "iron_vest":
        d.polygon([(4, 3), (7, 2), (9, 2), (12, 3), (14, 9), (12, 16), (4, 16), (2, 9)],
                  fill=(150, 162, 176, 255))
        d.polygon([(4, 3), (7, 2), (9, 2), (12, 3), (11, 7), (5, 7)],
                  fill=(182, 194, 208, 255))
        d.line([(5, 8), (11, 8)], fill=(120, 132, 146, 255))
        d.line([(8, 2), (8, 15)], fill=(128, 140, 154, 255))
        d.line([(4, 5), (6, 5)], fill=(230, 238, 246, 255))
        d.line([(10, 5), (12, 5)], fill=(230, 238, 246, 255))
    elif name == "potion":
        d.rectangle([7, 1, 11, 5], fill=(188, 186, 170, 255))
        d.ellipse([3, 5, 15, 17], fill=(64, 46, 46, 255))
        d.ellipse([4, 6, 14, 16], fill=(168, 56, 62, 255))
        d.ellipse([5, 7, 13, 13], fill=(214, 92, 88, 255))
        d.point((7, 9), fill=(248, 190, 176, 255))
    elif name == "hoe":
        d.line([(5, 16), (12, 4)], fill=P["wood"], width=2)
        d.rectangle([10, 2, 16, 6], fill=P["metal"])
    elif name == "ore":
        d.polygon([(4, 15), (2, 8), (8, 4), (14, 7), (15, 15)], fill=P["rock_d"])
        d.polygon([(5, 13), (4, 8), (9, 6), (12, 9), (12, 13)], fill=(122, 126, 136, 255))
        for p in ((7, 9), (10, 8), (9, 12)):
            d.point(p, fill=(220, 196, 128, 255))
    elif name == "leather_vest":
        d.polygon([(4, 4), (7, 3), (9, 3), (12, 4), (13, 9), (12, 16), (4, 16), (3, 9)],
                  fill=(126, 84, 54, 255))
        d.polygon([(4, 4), (7, 3), (9, 3), (12, 4), (11, 8), (5, 8)],
                  fill=(158, 112, 72, 255))
        d.line([(5, 9), (11, 9)], fill=(92, 58, 38, 255))
        d.line([(8, 3), (8, 15)], fill=(104, 68, 44, 255))
        d.point((6, 6), fill=(206, 168, 116, 255))
        d.point((10, 6), fill=(206, 168, 116, 255))
    elif name == "goblin_fang":
        d.polygon([(7, 2), (10, 3), (9, 10), (7, 12), (6, 8)], fill=(226, 216, 190, 255))
        d.line([(8, 4), (8, 10)], fill=(180, 168, 142, 255))
        d.polygon([(4, 9), (7, 16), (9, 12)], fill=(94, 138, 82, 255))
    elif name == "slime_gel":
        d.ellipse([4, 6, 14, 16], fill=(70, 150, 120, 255))
        d.ellipse([5, 7, 13, 14], fill=(110, 196, 158, 255))
        d.arc([6, 8, 12, 13], 200, 320, fill=(176, 232, 204, 255), width=1)
        d.point((8, 9), fill=(236, 252, 246, 255))
    elif name == "ogre_horn":
        d.polygon([(5, 15), (4, 8), (7, 3), (10, 2), (13, 5), (12, 9), (9, 12)],
                  fill=(204, 186, 150, 255))
        d.line([(7, 4), (11, 6)], fill=(160, 142, 110, 255))
        d.line([(5, 13), (9, 11)], fill=(158, 136, 104, 255))
    elif name == "gorehorn_trophy":
        d.polygon([(3, 16), (5, 8), (8, 4), (11, 2), (15, 4), (14, 9), (11, 13), (8, 16)],
                  fill=(214, 188, 130, 255))
        d.polygon([(5, 7), (9, 3), (12, 3), (10, 8), (7, 11)], fill=(236, 214, 162, 255))
        d.line([(6, 15), (12, 15)], fill=(122, 70, 56, 255))
    elif name == "wood_fine":
        d.rounded_rectangle([2, 4, 16, 14], radius=4, fill=(96, 58, 34, 255))
        d.rounded_rectangle([3, 5, 15, 13], radius=3, fill=(138, 86, 48, 255))
        d.ellipse([3, 5, 8, 13], fill=(196, 146, 92, 255))
        d.line([(9, 7), (14, 7)], fill=(116, 70, 40, 255))
    elif name == "stone_fine":
        d.polygon([(2, 15), (3, 7), (8, 3), (15, 6), (16, 14)], fill=(120, 126, 140, 255))
        d.polygon([(4, 13), (6, 7), (10, 5), (13, 8), (13, 12)], fill=(164, 172, 186, 255))
        d.line([(6, 7), (10, 5)], fill=(214, 222, 234, 255))
    elif name == "fiber_fine":
        for i in range(4):
            d.line([(4 + i * 3, 16), (8 + i * 2, 3 + i % 2)],
                   fill=(214, 206, 238, 255), width=2)
        d.line([(3, 11), (15, 11)], fill=(174, 158, 96, 255))
    elif name == "ore_fine":
        d.polygon([(3, 15), (2, 7), (7, 3), (15, 6), (15, 15)], fill=(74, 66, 70, 255))
        d.polygon([(5, 13), (5, 8), (9, 5), (12, 8), (12, 13)], fill=(142, 132, 136, 255))
        for p in ((7, 9), (10, 7), (9, 12), (12, 11)):
            d.point(p, fill=(246, 214, 126, 255))
    elif name == "firewood":
        for i in range(3):
            d.rounded_rectangle([2, 4 + i * 4, 16, 8 + i * 4], radius=2,
                                fill=(122, 84, 50, 255))
            d.ellipse([2, 4 + i * 4, 6, 8 + i * 4], fill=(196, 154, 96, 255))
    elif name == "plank":
        d.polygon([(2, 12), (6, 4), (16, 4), (12, 12)], fill=(176, 138, 88, 255))
        d.polygon([(3, 11), (7, 5), (15, 5), (12, 11)], fill=(210, 174, 116, 255))
        d.line([(6, 8), (13, 8)], fill=(160, 122, 76, 255))
    elif name == "flour":
        d.rounded_rectangle([3, 6, 15, 17], radius=3, fill=(178, 158, 126, 255))
        d.rectangle([4, 8, 14, 16], fill=(232, 224, 206, 255))
        d.line([(5, 6), (13, 6)], fill=(150, 128, 98, 255), width=2)
        d.ellipse([6, 9, 12, 14], fill=(246, 240, 226, 255))
    elif name == "ingot":
        d.polygon([(3, 12), (6, 6), (15, 6), (12, 12)], fill=(96, 104, 116, 255))
        d.polygon([(4, 11), (7, 7), (14, 7), (11, 11)], fill=(176, 188, 202, 255))
        d.line([(7, 7), (11, 11)], fill=(222, 232, 244, 255))
    elif name == "compost":
        d.ellipse([2, 6, 16, 17], fill=(78, 58, 40, 255))
        d.ellipse([4, 8, 14, 16], fill=(112, 82, 54, 255))
        for p in ((6, 11), (10, 9), (9, 14), (12, 13)):
            d.ellipse([p[0], p[1], p[0] + 2, p[1] + 1], fill=(84, 128, 66, 255))
    elif name == "feed":
        d.polygon([(3, 7), (15, 7), (13, 17), (5, 17)], fill=(156, 132, 92, 255))
        d.polygon([(4, 8), (14, 8), (12, 16), (6, 16)], fill=(196, 172, 124, 255))
        for p in ((6, 10), (10, 9), (8, 13), (11, 13)):
            d.point(p, fill=(230, 208, 152, 255))
    elif name == "egg":
        d.ellipse([4, 3, 14, 17], fill=(238, 230, 212, 255))
        d.ellipse([5, 4, 12, 13], fill=(250, 246, 236, 255))
        d.point((7, 6), fill=(255, 255, 250, 255))
    elif name == "milk":
        d.rectangle([5, 4, 13, 16], fill=(226, 228, 232, 255))
        d.polygon([(5, 4), (13, 4), (11, 1), (7, 1)], fill=(198, 204, 214, 255))
        d.rectangle([6, 7, 12, 15], fill=(250, 250, 246, 255))
        d.line([(6, 10), (12, 10)], fill=(196, 206, 216, 255))
    elif name == "cheese":
        d.polygon([(2, 13), (6, 5), (16, 9), (12, 16)], fill=(232, 194, 92, 255))
        d.polygon([(4, 12), (7, 7), (14, 10), (11, 14)], fill=(250, 218, 126, 255))
        d.ellipse([8, 9, 11, 12], fill=(214, 170, 72, 255))
    elif name in ("fish", "trout", "carp"):
        col = {"fish": (130, 166, 178), "trout": (176, 196, 208),
               "carp": (156, 132, 82)}[name]
        d.ellipse([3, 6, 14, 14], fill=(*col, 255))
        d.polygon([(13, 10), (17, 6), (17, 14)], fill=(*col, 255))
        d.point((6, 9), fill=(30, 34, 40, 255))
        d.line([(8, 11), (11, 11)], fill=(70, 84, 92, 255))
    elif name == "herb":
        for i in range(3):
            d.line([(9, 16), (5 + i * 4, 3 + i % 2)], fill=(72, 128, 66, 255), width=1)
            d.ellipse([3 + i * 4, 2 + i % 2, 8 + i * 4, 6 + i % 2],
                      fill=(118, 176, 92, 255))
        d.line([(9, 15), (9, 6)], fill=(88, 148, 74, 255))
    elif name == "mushroom":
        d.rectangle([7, 9, 11, 16], fill=(214, 196, 166, 255))
        d.ellipse([3, 3, 15, 11], fill=(150, 66, 60, 255))
        d.ellipse([5, 4, 13, 9], fill=(196, 92, 78, 255))
        for p in ((6, 6), (11, 7), (9, 5)):
            d.point(p, fill=(238, 224, 206, 255))
    elif name in ("bread", "stew", "fish_soup", "pumpkin_pie", "moon_tea"):
        if name == "bread":
            d.ellipse([2, 6, 16, 14], fill=(190, 136, 74, 255))
            d.ellipse([4, 7, 14, 12], fill=(224, 176, 106, 255))
            for p in ((6, 9), (10, 8), (12, 10)):
                d.point(p, fill=(160, 108, 58, 255))
        elif name in ("stew", "fish_soup"):
            d.ellipse([2, 7, 16, 16], fill=(96, 78, 66, 255))
            d.ellipse([4, 8, 14, 14], fill=(170, 96, 58, 255))
            d.ellipse([6, 9, 12, 12], fill=(210, 138, 78, 255))
            d.line([(4, 6), (14, 6)], fill=(196, 202, 210, 255))
        elif name == "pumpkin_pie":
            d.ellipse([2, 6, 16, 16], fill=(206, 158, 92, 255))
            d.ellipse([4, 7, 14, 14], fill=(228, 140, 62, 255))
            d.arc([4, 7, 14, 14], 200, 340, fill=(246, 196, 118, 255))
        else:
            d.ellipse([4, 5, 14, 16], fill=(190, 196, 206, 255))
            d.ellipse([5, 6, 13, 13], fill=(160, 206, 232, 255))
            d.line([(6, 3), (8, 6)], fill=(150, 172, 128, 255))
            d.line([(12, 3), (10, 6)], fill=(150, 172, 128, 255))
    elif name in ("hoe", "iron_hoe", "steel_hoe"):
        head = {"hoe": P["metal"], "iron_hoe": (198, 210, 224, 255),
                "steel_hoe": (224, 236, 246, 255)}[name]
        d.line([(5, 16), (12, 4)], fill=P["wood"], width=2)
        d.rectangle([10, 2, 16, 6], fill=head)
        d.point((14, 3), fill=(250, 252, 255, 255))
    elif name in ("water", "iron_can"):
        body = (110, 118, 126, 255) if name == "water" else (158, 170, 184, 255)
        d.rectangle([4, 6, 13, 16], fill=body)
        d.rectangle([5, 7, 12, 15], fill=(196, 204, 212, 255) if name == "iron_can"
                    else (150, 158, 166, 255))
        d.arc([5, 7, 12, 13], 0, 180, fill=(88, 148, 172, 255), width=2)
        d.line([(3, 6), (14, 6)], fill=(74, 80, 88, 255), width=2)
        d.line([(13, 8), (17, 5)], fill=body, width=2)
    elif name in ("axe", "iron_axe", "steel_axe"):
        head = {"axe": P["metal"], "iron_axe": (198, 210, 224, 255),
                "steel_axe": (228, 238, 248, 255)}[name]
        d.line([(5, 16), (12, 3)], fill=P["wood"], width=3)
        d.polygon([(9, 4), (16, 2), (16, 8), (11, 9)], fill=head)
        d.line([(11, 3), (15, 3)], fill=(240, 246, 252, 255))
    elif name in ("pickaxe", "iron_pickaxe"):
        head = (176, 186, 198, 255) if name == "pickaxe" else (216, 228, 240, 255)
        d.line([(7, 17), (11, 3)], fill=(132, 94, 58, 255), width=2)
        d.arc([2, 1, 17, 10], 200, 340, fill=head, width=3)
    elif name in ("fishing_rod", "fine_rod"):
        d.line([(3, 16), (14, 2)], fill=(150, 110, 66, 255), width=1)
        d.line([(14, 2), (15, 9)], fill=(226, 226, 218, 255))
        d.ellipse([13, 9, 17, 12], fill=(206, 78, 62, 255))
        if name == "fine_rod":
            d.point((9, 8), fill=(246, 210, 120, 255))
    elif name in ("steel_sword",):
        d.line([(4, 14), (14, 3)], fill=(222, 232, 244, 255), width=2)
        d.line([(5, 13), (14, 4)], fill=(252, 255, 255, 255), width=1)
        d.line([(3, 11), (8, 15)], fill=(206, 172, 96, 255), width=2)
        d.line([(2, 15), (5, 16)], fill=(70, 48, 32, 255), width=2)
        d.point((13, 3), fill=(255, 255, 255, 255))
    elif name == "water":
        d.rectangle([4, 6, 14, 16], fill=(110, 118, 126, 255))
        d.rectangle([5, 7, 13, 15], fill=(150, 158, 166, 255))
        d.arc([5, 7, 13, 13], 0, 180, fill=(88, 148, 172, 255), width=2)
        d.line([(3, 6), (15, 6)], fill=(74, 80, 88, 255), width=2)
    else:
        # Unknown ids still get a readable sack instead of an empty slot.
        d.rounded_rectangle([3, 4, 15, 16], radius=3, fill=(120, 100, 78, 255))
        d.line([(5, 7), (13, 7)], fill=(196, 170, 128, 255))
        d.point((9, 11), fill=(232, 208, 160, 255))
    return add_outline(img, OUT, 1)


def armor_overlay(name):
    """Shoulder-and-collar layer drawn over the player sprite."""
    img = new(24, 14)
    d = ImageDraw.Draw(img)
    if name == "iron_vest":
        for x0, x1 in ((2, 9), (13, 21)):
            d.polygon([(x0, 2), (x1, 3), (x1 - 1, 8), (x0 + 1, 9)], fill=(150, 162, 176, 255))
            d.line([(x0 + 1, 3), (x1 - 1, 4)], fill=(224, 234, 244, 255))
            d.line([(x0 + 1, 8), (x1 - 1, 9)], fill=(104, 116, 130, 255))
        d.rectangle([9, 3, 13, 8], fill=(176, 188, 202, 255))
        d.point((10, 5), fill=(238, 246, 252, 255))
    else:
        d.polygon([(3, 3), (10, 2), (10, 7), (3, 8)], fill=(132, 90, 58, 255))
        d.polygon([(13, 3), (20, 2), (20, 8), (13, 7)], fill=(148, 102, 66, 255))
        d.line([(4, 3), (9, 3)], fill=(196, 152, 104, 255))
        d.line([(14, 3), (19, 3)], fill=(196, 152, 104, 255))
        d.rectangle([10, 3, 13, 8], fill=(110, 74, 48, 255))
    return add_outline(img, OUT, 1)


def arrow_fx():
    img = new(16, 16)
    d = ImageDraw.Draw(img)
    d.line([(2, 13), (12, 3)], fill=(158, 118, 72, 255), width=2)
    d.polygon([(12, 3), (15, 2), (14, 6), (11, 6)], fill=(212, 222, 234, 255))
    d.line([(2, 13), (4, 15)], fill=(200, 208, 218, 255))
    d.line([(2, 13), (1, 11)], fill=(206, 214, 224, 255))
    return add_outline(img, OUT, 1)


def main():
    save(soil(False), "tiles/soil.png")
    save(soil(True), "tiles/soil_wet.png")
    for stage in range(4):
        save(crop_rice(stage), f"crops/rice_{stage}.png")
        save(crop_carrot(stage), f"crops/carrot_{stage}.png")
    for stage in range(3):
        save(crop_cabbage(stage), f"crops/cabbage_{stage}.png")
    for name, fn in (("wheat", crop_wheat), ("potato", crop_potato),
                     ("tomato", crop_tomato), ("onion", crop_onion),
                     ("pumpkin", crop_pumpkin), ("moonbell", crop_moonbell)):
        for stage in range(4):
            save(fn(stage), f"crops/{name}_{stage}.png")

    save(scarecrow(), "props/scarecrow.png")
    save(market_stall(), "props/market_stall.png")
    save(notice_board(), "props/notice_board.png")
    save(workbench(), "props/workbench.png")
    save(kitchen(), "props/kitchen.png")
    save(forge(), "props/forge.png")
    save(guild_hall(), "props/guild_hall.png")
    save(banner(), "props/banner.png")
    crops = ("rice", "wheat", "potato", "carrot", "tomato", "cabbage", "onion",
             "pumpkin", "moonbell")
    icons = ["wood", "wood_fine", "stone", "stone_fine", "fiber", "fiber_fine",
             "ore", "ore_fine", "herb", "mushroom", "fish", "trout", "carp",
             "firewood", "plank", "flour", "ingot", "compost", "feed",
             "egg", "milk", "cheese", "bread", "stew", "fish_soup",
             "pumpkin_pie", "moon_tea", "coin", "potion",
             "hoe", "iron_hoe", "steel_hoe", "water", "iron_can",
             "axe", "iron_axe", "steel_axe", "pickaxe", "iron_pickaxe",
             "fishing_rod", "fine_rod", "sword", "steel_sword", "dagger",
             "war_axe", "spear", "bow", "leather_vest", "iron_vest",
             "goblin_fang", "slime_gel", "ogre_horn", "gorehorn_trophy"]
    for c in crops:
        icons.append(f"seed_{c}")
        icons.append(f"crop_{c}")
        icons.append(f"crop_{c}_fine")
        icons.append(f"crop_{c}_prime")
    for n in icons:
        save(item_icon(n), f"ui/items/{n}.png")

    # Held-weapon overlays reuse the icon art; armour gets a worn shoulder layer.
    for n in ("sword", "steel_sword", "dagger", "war_axe", "spear", "bow"):
        save(item_icon(n), f"weapons/{n}.png")
    for n in ("chicken", "cow", "goat"):
        save(animal(n), f"animals/{n}.png")
    for n in ("leather_vest", "iron_vest"):
        save(armor_overlay(n), f"armor/{n}.png")
    save(arrow_fx(), "fx/arrow.png")

    # extend prop metadata
    man_path = os.path.join(ART, "props.json")
    man = json.load(open(man_path, encoding="utf-8"))
    man.update({
        "scarecrow": {"frames": 1, "fps": 1, "size": [44, 74], "origin": [22, 72],
                      "collision": [10, 6, 0, -3], "occluder": False},
        "market_stall": {"frames": 1, "fps": 1, "size": [132, 104], "origin": [66, 100],
                         "collision": [118, 34, 0, -16], "occluder": True, "light": [0.9, 0.6, 0.3, 0.8]},
        "notice_board": {"frames": 1, "fps": 1, "size": [84, 76], "origin": [42, 74],
                         "collision": [72, 10, 0, -5], "occluder": False},
        "workbench": {"frames": 1, "fps": 1, "size": [76, 54], "origin": [38, 52],
                      "collision": [60, 14, 0, -7], "occluder": False},
        "guild_hall": {"frames": 1, "fps": 1, "size": [264, 216], "origin": [132, 208],
                       "collision": [190, 54, 0, -26], "occluder": True,
                       "light": [0.95, 0.66, 0.34, 1.0]},
        "banner": {"frames": 1, "fps": 1, "size": [26, 72], "origin": [13, 70],
                   "collision": [8, 5, 0, -2], "occluder": False},
        "kitchen": {"frames": 1, "fps": 1, "size": [84, 68], "origin": [42, 66],
                    "collision": [72, 20, 0, -10], "occluder": True,
                    "light": [0.95, 0.62, 0.3, 0.7]},
        "forge": {"frames": 1, "fps": 1, "size": [88, 72], "origin": [44, 70],
                  "collision": [76, 24, 0, -12], "occluder": True,
                  "light": [0.98, 0.55, 0.24, 0.9]},
    })
    json.dump(man, open(man_path, "w", encoding="utf-8"), indent=2)
    print("fantasy art generated")


if __name__ == "__main__":
    main()
