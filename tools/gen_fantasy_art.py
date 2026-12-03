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
from gen_world import ART, TILE, P, new, save, add_outline, dither, rnd, leaf_cluster  # noqa: E402

OUT = P["outline"]
P.setdefault("metal", (168, 172, 180, 255))
P.setdefault("accent_hi", (240, 190, 110, 255))


def soil(wet=False):
    img = new(TILE, TILE)
    d = ImageDraw.Draw(img)
    r = rnd(3 if wet else 2)
    base = (74, 54, 40, 255) if wet else (112, 84, 58, 255)
    dark = (54, 40, 32, 255) if wet else (88, 64, 44, 255)
    light = (96, 72, 52, 255) if wet else (140, 108, 74, 255)
    d.rectangle([0, 0, TILE - 1, TILE - 1], fill=base)
    for y in range(3, TILE, 7):
        d.line([(2, y), (TILE - 3, y)], fill=dark, width=2)
        d.line([(2, y + 2), (TILE - 3, y + 2)], fill=light)
    dither(d, (0, 0, TILE, TILE), dark, 0.06, r)
    for _ in range(4):
        x, y = r.randrange(4, TILE - 4), r.randrange(3, TILE - 3)
        d.point((x, y), fill=light)
    # plot edging so neighbouring beds read apart
    d.rectangle([0, 0, TILE - 1, TILE - 1], outline=dark)
    d.line([(1, 1), (TILE - 2, 1)], fill=light)
    d.line([(1, 1), (1, TILE - 2)], fill=dark)
    return img


def crop_rice(stage):
    """Rice: blade clusters growing taller, then golden ears."""
    img = new(TILE, 48)
    d = ImageDraw.Draw(img)
    r = rnd(20 + stage)
    heights = [6, 12, 20, 28][stage]
    col = (122, 168, 84, 255) if stage < 3 else (206, 176, 84, 255)
    dark = (84, 128, 66, 255) if stage < 3 else (162, 134, 60, 255)
    for i in range(9):
        bx = 6 + i * 3
        by = 46
        h = heights + (i % 3) * 3
        tip = (bx + (i % 2) * 2 - 1, by - h)
        d.line([(bx, by), tip], fill=dark, width=2)
        d.line([(bx, by), tip], fill=col, width=1)
        if stage >= 3:
            for k in range(3):
                d.point((tip[0] + (k % 2), tip[1] + k * 2), fill=(238, 208, 118, 255))
        else:
            d.line([(tip[0], tip[1] + 2), (tip[0] - 2, tip[1] + 4)], fill=col)
    return img


def crop_carrot(stage):
    img = new(TILE, 40)
    d = ImageDraw.Draw(img)
    r = rnd(40 + stage)
    h = [4, 10, 16, 20][stage]
    for i in range(5):
        bx = 9 + i * 3
        d.line([(bx, 38), (bx + (i % 2), 38 - h - (i % 3))], fill=(58, 112, 60, 255), width=2)
        d.line([(bx, 38), (bx + (i % 2), 38 - h - (i % 3))], fill=(96, 152, 70, 255), width=1)
    if stage >= 3:
        for i in range(3):
            x = 10 + i * 5
            d.polygon([(x - 3, 34), (x + 3, 34), (x, 44)], fill=(224, 138, 52, 255))
            d.line([(x - 2, 36), (x, 42)], fill=(246, 172, 82, 255))
    return img


def crop_cabbage(stage):
    img = new(TILE, 36)
    d = ImageDraw.Draw(img)
    r = rnd(60 + stage)
    if stage == 0:
        for i in range(3):
            d.point((14 + i * 2, 32), fill=(96, 152, 70, 255))
        return img
    rad = [0, 6, 11][stage]
    cx, cy = 16, 32 - rad // 2
    d.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], fill=(60, 110, 58, 255))
    d.ellipse([cx - rad + 1, cy - rad + 1, cx + rad - 1, cy + rad - 1], fill=(132, 190, 108, 255))
    d.arc([cx - rad + 2, cy - rad + 2, cx + rad - 2, cy + rad - 2], 200, 340,
          fill=(176, 220, 140, 255), width=2)
    for i in range(3):
        d.line([(cx - 4 + i * 4, cy - rad + 3), (cx - 2 + i * 4, cy + 2)], fill=(96, 156, 82, 255))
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
    img = new(132, 104)
    d = ImageDraw.Draw(img)
    # counter
    d.rectangle([6, 52, 126, 100], fill=P["wood_d"])
    d.rectangle([8, 54, 124, 96], fill=P["wood"])
    for x in range(12, 122, 16):
        d.line([(x, 56), (x, 94)], fill=(84, 60, 40, 255))
    d.rectangle([4, 48, 128, 56], fill=P["wood_l"])
    d.line([(4, 50), (128, 50)], fill=(176, 140, 90, 255))
    # posts
    for x in (10, 116):
        d.rectangle([x, 18, x + 5, 56], fill=P["wood_d"])
    # striped awning
    for i in range(6):
        x0 = 2 + i * 22
        col = (178, 68, 56, 255) if i % 2 == 0 else (226, 210, 176, 255)
        d.polygon([(x0, 22), (x0 + 22, 22), (x0 + 20, 40), (x0 + 2, 40)], fill=col)
        d.polygon([(x0 + 2, 40), (x0 + 20, 40), (x0 + 18, 46), (x0 + 4, 46)],
                  fill=(150, 54, 46, 255) if i % 2 == 0 else (196, 184, 156, 255))
    d.rectangle([0, 18, 132, 24], fill=P["wood_d"])
    # produce on counter
    for i, col in enumerate([(214, 132, 48, 255), (140, 186, 96, 255), (206, 76, 66, 255)]):
        for k in range(3):
            cx = 22 + i * 34 + k * 7
            d.ellipse([cx - 3, 42 - (k % 2), cx + 3, 48 - (k % 2)], fill=col)
            d.point((cx - 1, 43 - (k % 2)), fill=(250, 232, 190, 255))
    # crate at side
    d.rectangle([96, 74, 122, 96], fill=P["wood_d"])
    d.rectangle([98, 76, 120, 94], fill=P["wood_l"])
    d.line([(98, 76), (120, 94)], fill=P["wood_d"])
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
    w, h = 264, 216
    img = new(w, h)
    d = ImageDraw.Draw(img)
    r = rnd(303)
    # stone base
    d.rectangle([26, 150, 238, 206], fill=P["stone_d"])
    for y in range(152, 206, 10):
        for x in range(28 + (y // 10) % 2 * 8, 236, 22):
            d.rounded_rectangle([x, y, x + 20, y + 8], radius=2, fill=P["stone"])
            d.line([(x + 1, y + 1), (x + 18, y + 1)], fill=P["stone_l"])
    # walls
    d.rectangle([34, 92, 230, 158], fill=P["wood_d"])
    d.rectangle([38, 96, 226, 154], fill=(150, 112, 74, 255))
    for x in range(44, 222, 18):
        d.line([(x, 98), (x, 152)], fill=(118, 88, 58, 255))
    d.line([(38, 124), (226, 124)], fill=(118, 88, 58, 255))
    # door
    d.rectangle([112, 112, 152, 158], fill=(40, 32, 30, 255))
    d.rectangle([116, 116, 148, 156], fill=(96, 62, 44, 255))
    d.line([(132, 118), (132, 155)], fill=(52, 40, 34, 255))
    d.ellipse([124, 134, 128, 138], fill=P["glow"])
    d.point((140, 134), fill=P["glow"])
    # windows
    for wx in (58, 176):
        d.rectangle([wx, 106, wx + 28, 134], fill=(44, 34, 30, 255))
        d.rectangle([wx + 2, 108, wx + 26, 132], fill=(246, 194, 108, 255))
        d.rectangle([wx + 2, 108, wx + 26, 118], fill=(252, 222, 152, 255))
        d.line([(wx + 14, 108), (wx + 14, 132)], fill=(74, 48, 34, 255))
        d.line([(wx + 2, 120), (wx + 26, 120)], fill=(74, 48, 34, 255))
    # roof
    d.polygon([(10, 100), (254, 100), (214, 40), (132, 8), (50, 40)], fill=(64, 62, 78, 255))
    d.polygon([(22, 96), (242, 96), (206, 44), (132, 16), (58, 44)], fill=(92, 88, 106, 255))
    for i in range(12):
        y = 44 + i * 4
        d.line([(24 + i, y + 4), (240 - i, y + 4)], fill=(74, 72, 88, 255))
        d.line([(26 + i, y + 2), (238 - i, y + 2)], fill=(112, 108, 126, 255))
    d.line([(132, 12), (132, 96)], fill=(66, 64, 78, 255), width=2)
    # guild banner
    d.line([(64, 100), (64, 30)], fill=P["wood_d"], width=3)
    d.polygon([(64, 34), (100, 40), (64, 74)], fill=(92, 54, 46, 255))
    d.polygon([(64, 38), (94, 42), (64, 70)], fill=(178, 72, 58, 255))
    d.line([(72, 48), (86, 48)], fill=P["accent_hi"], width=2)
    d.polygon([(78, 44), (84, 44), (81, 58)], fill=P["accent_hi"])
    # sign board over door
    d.rectangle([100, 88, 164, 104], fill=P["wood_d"])
    d.rectangle([102, 90, 162, 102], fill=(198, 160, 100, 255))
    d.line([(108, 96), (156, 96)], fill=(120, 88, 58, 255), width=1)
    # lanterns
    for lx in (100, 164):
        d.line([(lx, 96), (lx, 102)], fill=(60, 48, 40, 255))
        d.rectangle([lx - 3, 102, lx + 3, 108], fill=P["glow"])
    # moss
    for _ in range(30):
        d.point((r.randrange(20, 250), r.randrange(100, 150)), fill=(96, 128, 78, 255))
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
              "leather_vest", "goblin_fang", "slime_gel", "ogre_horn", "gorehorn_trophy",
              "ore", "water"):
        save(item_icon(n), f"ui/items/{n}.png")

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
