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
        col = {"rice": (206, 176, 84), "carrot": (224, 138, 52), "cabbage": (132, 190, 108)}.get(crop, (200, 200, 200))
        d.polygon([(9, 2), (15, 10), (9, 16), (3, 10)], fill=(122, 94, 58, 255))
        d.polygon([(9, 4), (13, 10), (9, 14), (5, 10)], fill=(162, 128, 80, 255))
        d.ellipse([7, 7, 11, 11], fill=(*col, 255))
    elif name.startswith("crop_"):
        crop = name.split("_")[1]
        if crop == "rice":
            for i in range(3):
                d.line([(5 + i * 4, 16), (5 + i * 4, 3)], fill=(206, 176, 84, 255), width=1)
                for k in range(3):
                    d.point((4 + i * 4, 5 + k * 3), fill=(238, 208, 118, 255))
        elif crop == "carrot":
            d.polygon([(6, 3), (12, 3), (9, 16)], fill=(224, 138, 52, 255))
            d.line([(7, 4), (9, 14)], fill=(246, 172, 82, 255))
            d.line([(9, 3), (7, 0)], fill=(96, 152, 70, 255))
            d.line([(9, 3), (12, 0)], fill=(120, 176, 84, 255))
        else:
            d.ellipse([2, 4, 16, 16], fill=(96, 156, 82, 255))
            d.ellipse([4, 5, 14, 14], fill=(132, 190, 108, 255))
            d.arc([4, 5, 14, 14], 200, 340, fill=(176, 220, 140, 255), width=1)
    elif name in ("axe", "iron_axe"):
        d.line([(5, 16), (12, 3)], fill=P["wood"], width=3)
        head = P["metal"] if name == "axe" else (198, 210, 224, 255)
        d.polygon([(9, 4), (16, 2), (16, 8), (11, 9)], fill=head)
        d.line([(11, 3), (15, 3)], fill=(236, 242, 248, 255))
    elif name == "sword":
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
    elif name == "water":
        d.rectangle([4, 6, 14, 16], fill=(110, 118, 126, 255))
        d.rectangle([5, 7, 13, 15], fill=(150, 158, 166, 255))
        d.arc([5, 7, 13, 13], 0, 180, fill=(88, 148, 172, 255), width=2)
        d.line([(3, 6), (15, 6)], fill=(74, 80, 88, 255), width=2)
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

    save(scarecrow(), "props/scarecrow.png")
    save(market_stall(), "props/market_stall.png")
    save(notice_board(), "props/notice_board.png")
    save(workbench(), "props/workbench.png")
    save(guild_hall(), "props/guild_hall.png")
    save(banner(), "props/banner.png")
    for n in ("wood", "stone", "fiber", "coin", "seed_rice", "seed_carrot", "seed_cabbage",
              "crop_rice", "crop_carrot", "crop_cabbage", "axe", "iron_axe", "sword", "potion", "hoe",
              "leather_vest", "iron_vest", "goblin_fang", "slime_gel", "ogre_horn",
              "gorehorn_trophy", "ore", "water", "dagger", "war_axe", "spear", "bow"):
        save(item_icon(n), f"ui/items/{n}.png")

    # Held-weapon overlays reuse the icon art; armour gets a worn shoulder layer.
    for n in ("sword", "dagger", "war_axe", "spear", "bow"):
        save(item_icon(n), f"weapons/{n}.png")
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
    })
    json.dump(man, open(man_path, "w", encoding="utf-8"), indent=2)
    print("fantasy art generated")


if __name__ == "__main__":
    main()
