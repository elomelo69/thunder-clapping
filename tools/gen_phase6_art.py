"""Thunder Clapping - Phase 6 art additions.

Only writes the new guild/dungeon props, item icons, weapon overlays and
armour layers. Existing Phase 1-5 art is left untouched.
"""
from __future__ import annotations

import json
import os
import sys

from PIL import ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_world import ART, P, new, save, add_outline, rnd  # noqa: E402

OUT = P["outline"]
ICE = (128, 196, 236, 255)
ICE_L = (206, 242, 255, 255)
ICE_D = (64, 118, 164, 255)
VIOLET = (150, 116, 208, 255)
VIOLET_L = (206, 176, 246, 255)
GOLD = (232, 190, 92, 255)
GOLD_L = (252, 226, 146, 255)
GOLD_D = (166, 122, 48, 255)


def _rock(img, d, box, base, dark, light, r, speck=26):
    d.ellipse(box, fill=dark)
    x0, y0, x1, y1 = box
    d.ellipse([x0 + 3, y0 + 2, x1 - 3, y1 - 2], fill=base)
    for _ in range(speck):
        x = r.randrange(x0 + 4, x1 - 5)
        y = r.randrange(y0 + 4, y1 - 5)
        d.point((x, y), fill=light if r.random() < 0.5 else dark)


def cave_mouth():
    img = new(112, 92)
    d = ImageDraw.Draw(img)
    r = rnd(6121)
    d.ellipse([6, 72, 106, 90], fill=(0, 0, 0, 70))
    _rock(img, d, [2, 22, 108, 88], P["rock"], P["rock_d"], P["rock_l"], r)
    # A dark opening with depth rings and a few glowing crystals.
    d.ellipse([30, 34, 82, 88], fill=(16, 14, 22, 255))
    d.ellipse([34, 40, 78, 86], fill=(8, 8, 14, 255))
    d.ellipse([38, 48, 74, 84], fill=(4, 4, 8, 255))
    for i in range(7):
        x = 24 + i * 10 + r.randrange(-2, 3)
        d.line([(x, 28 + r.randrange(0, 8)), (x + r.randrange(-3, 4), 22)],
               fill=P["rock_l"], width=2)
    for p in ((44, 70), (50, 78), (62, 72), (68, 80)):
        d.polygon([(p[0], p[1] - 7), (p[0] + 4, p[1]), (p[0], p[1] + 3),
                   (p[0] - 4, p[1])], fill=ICE)
        d.point((p[0], p[1] - 3), fill=ICE_L)
    for _ in range(12):
        x = r.randrange(8, 104)
        y = r.randrange(24, 60)
        d.arc([x, y, x + r.randrange(6, 16), y + r.randrange(3, 7)],
              180, 360, fill=P["moss"])
    return add_outline(img, OUT, 1)


def ruin_arch():
    img = new(104, 110)
    d = ImageDraw.Draw(img)
    r = rnd(6222)
    d.ellipse([8, 92, 96, 106], fill=(0, 0, 0, 70))
    for x0, x1 in ((8, 34), (70, 96)):
        d.rectangle([x0, 30, x1, 104], fill=P["stone_d"])
        d.rectangle([x0 + 3, 30, x1 - 3, 102], fill=P["stone"])
        for row in range(6):
            y = 34 + row * 11
            d.line([(x0 + 3, y), (x1 - 3, y)], fill=P["stone_d"])
            d.point((x0 + 6 + r.randrange(0, 8), y + 4), fill=P["stone_l"])
        d.rectangle([x0 - 2, 24, x1 + 2, 34], fill=P["stone_l"])
        d.rectangle([x0 - 2, 24, x1 + 2, 27], fill=P["stone"])
    d.rectangle([26, 16, 78, 30], fill=P["stone_d"])
    d.rectangle([29, 17, 75, 26], fill=P["stone_l"])
    d.rectangle([22, 6, 82, 18], fill=P["stone_d"])
    d.rectangle([25, 8, 79, 15], fill=P["stone"])
    d.ellipse([40, 34, 64, 68], fill=(10, 12, 18, 255))
    for i in range(5):
        d.line([(28 + i * 12, 100), (26 + i * 12, 34)], fill=P["stone_d"])
    for _ in range(18):
        x = r.randrange(8, 96)
        y = r.randrange(12, 100)
        d.arc([x, y, x + r.randrange(5, 14), y + r.randrange(2, 6)],
              180, 360, fill=P["moss"])
    return add_outline(img, OUT, 1)


def barrow_gate():
    img = new(96, 96)
    d = ImageDraw.Draw(img)
    r = rnd(6333)
    d.ellipse([4, 82, 92, 94], fill=(0, 0, 0, 70))
    d.ellipse([6, 30, 90, 92], fill=P["forest_d"])
    d.ellipse([10, 32, 86, 88], fill=P["forest"])
    for _ in range(30):
        x = r.randrange(12, 84)
        y = r.randrange(32, 84)
        d.line([(x, y), (x + r.randrange(-1, 2), y - r.randrange(2, 5))],
               fill=P["grass_l"])
    # Stone door with a rune band and two flanking standing stones.
    d.rectangle([30, 42, 66, 92], fill=P["stone_d"])
    d.rectangle([33, 45, 63, 90], fill=P["stone"])
    d.polygon([(30, 42), (48, 30), (66, 42)], fill=P["stone_l"])
    for i in range(4):
        d.line([(36, 54 + i * 9), (60, 54 + i * 9)], fill=P["stone_d"])
    d.line([(48, 48), (48, 88)], fill=GOLD_D)
    d.arc([40, 58, 56, 74], 0, 360, fill=GOLD)
    d.point((48, 66), fill=GOLD_L)
    for x0 in (16, 76):
        d.rectangle([x0 - 5, 46, x0 + 5, 92], fill=P["stone_d"])
        d.rectangle([x0 - 3, 45, x0 + 3, 90], fill=P["stone"])
        d.polygon([(x0 - 4, 45), (x0, 38), (x0 + 4, 45)], fill=P["stone_l"])
        d.line([(x0, 52), (x0, 70)], fill=ICE_D)
    d.line([(10, 58), (18, 54)], fill=ICE)
    return add_outline(img, OUT, 1)


def shrine():
    img = new(64, 76)
    d = ImageDraw.Draw(img)
    r = rnd(6444)
    d.ellipse([4, 62, 60, 74], fill=(0, 0, 0, 65))
    d.rectangle([10, 56, 54, 70], fill=P["stone_d"])
    d.rectangle([13, 54, 51, 66], fill=P["stone"])
    d.rectangle([20, 24, 44, 56], fill=P["stone_d"])
    d.rectangle([23, 24, 41, 54], fill=P["stone_l"])
    d.polygon([(14, 24), (32, 10), (50, 24)], fill=P["stone"])
    d.polygon([(17, 23), (32, 12), (47, 23)], fill=P["stone_l"])
    d.rectangle([26, 38, 38, 48], fill=(18, 20, 26, 255))
    d.arc([26, 32, 38, 42], 180, 360, fill=GOLD_D)
    d.ellipse([24, 48, 40, 54], fill=P["stone_d"])
    d.arc([25, 46, 39, 52], 180, 360, fill=GOLD)
    d.point((32, 50), fill=GOLD_L)
    for _ in range(14):
        x = r.randrange(14, 50)
        y = r.randrange(14, 60)
        d.arc([x, y, x + r.randrange(4, 10), y + r.randrange(2, 5)],
              180, 360, fill=P["moss"])
    return add_outline(img, OUT, 1)


def guild_desk():
    img = new(104, 54)
    d = ImageDraw.Draw(img)
    r = rnd(6555)
    d.ellipse([6, 44, 98, 54], fill=(0, 0, 0, 70))
    d.rectangle([6, 22, 98, 50], fill=P["wood_d"])
    d.rectangle([9, 24, 95, 47], fill=P["wood"])
    for i in range(4):
        d.line([(10 + i * 22, 26), (10 + i * 22, 46)], fill=P["wood_d"])
    d.rectangle([3, 16, 101, 26], fill=P["wood_l"])
    d.rectangle([3, 16, 101, 19], fill=(178, 136, 88, 255))
    for _ in range(10):
        x = r.randrange(6, 96)
        d.point((x, 30 + r.randrange(0, 14)), fill=P["wood_l"])
    # Ledger, quill and a guild seal on the counter.
    d.rectangle([30, 8, 54, 18], fill=(232, 220, 194, 255))
    d.line([(33, 11), (51, 11)], fill=(140, 120, 96, 255))
    d.line([(33, 14), (48, 14)], fill=(140, 120, 96, 255))
    d.line([(56, 6), (59, 17)], fill=(226, 222, 210, 255), width=1)
    d.ellipse([70, 8, 82, 18], fill=GOLD_D)
    d.ellipse([72, 9, 80, 17], fill=GOLD)
    d.line([(76, 11), (76, 15)], fill=GOLD_L)
    return add_outline(img, OUT, 1)


def _crystal(d, cx, cy, w, h, col, light):
    d.polygon([(cx, cy - h), (cx + w, cy), (cx + w // 2, cy + h),
               (cx - w // 2, cy + h), (cx - w, cy)], fill=col)
    d.line([(cx, cy - h + 2), (cx, cy + h - 2)], fill=light)
    d.point((cx - 2, cy - h + 4), fill=light)


def item_icon(name):
    img = new(18, 18)
    d = ImageDraw.Draw(img)
    if name == "cave_crystal":
        _crystal(d, 6, 10, 3, 7, ICE_D, ICE)
        _crystal(d, 12, 9, 3, 9, ICE, ICE_L)
        _crystal(d, 9, 13, 2, 4, ICE_D, ICE)
        d.line([(3, 16), (15, 16)], fill=(74, 90, 104, 255))
    elif name == "wraith_essence":
        d.polygon([(6, 3), (12, 3), (10, 6), (8, 6)], fill=(210, 206, 220, 255))
        d.ellipse([4, 5, 14, 17], fill=VIOLET)
        d.ellipse([6, 8, 12, 14], fill=VIOLET_L)
        d.arc([6, 8, 12, 13], 200, 320, fill=(246, 236, 255, 255))
        d.point((8, 9), fill=(255, 255, 255, 255))
    elif name == "ancient_relic":
        d.ellipse([2, 2, 16, 16], fill=GOLD_D)
        d.ellipse([3, 3, 15, 15], fill=GOLD)
        d.ellipse([5, 5, 13, 13], fill=(196, 152, 62, 255))
        d.line([(9, 6), (9, 12)], fill=GOLD_L, width=1)
        d.line([(6, 9), (12, 9)], fill=GOLD_L, width=1)
        d.arc([6, 6, 12, 12], 200, 340, fill=(126, 88, 36, 255))
    elif name == "ruins_tablet":
        d.rounded_rectangle([4, 1, 14, 17], radius=2, fill=(120, 124, 136, 255))
        d.rectangle([5, 2, 13, 16], fill=(176, 180, 192, 255))
        for i in range(4):
            d.line([(6, 5 + i * 3), (12, 5 + i * 3)], fill=(112, 116, 130, 255))
        d.point((8, 7), fill=ICE_L)
        d.point((11, 13), fill=ICE)
    elif name == "beast_hide":
        d.polygon([(3, 4), (6, 2), (9, 3), (12, 2), (15, 5), (13, 9),
                   (15, 14), (11, 16), (7, 14), (4, 16), (2, 10)], fill=(120, 84, 56, 255))
        d.polygon([(5, 5), (8, 4), (11, 4), (13, 6), (11, 10), (12, 14),
                   (9, 13), (7, 14), (5, 11), (4, 8)], fill=(158, 116, 78, 255))
        for p in ((7, 7), (10, 9), (8, 11)):
            d.point(p, fill=(190, 150, 108, 255))
    elif name == "venom_sac":
        d.ellipse([3, 4, 15, 16], fill=(46, 92, 52, 255))
        d.ellipse([5, 6, 13, 14], fill=(96, 168, 78, 255))
        d.ellipse([7, 8, 11, 12], fill=(172, 222, 120, 255))
        d.point((8, 9), fill=(232, 255, 206, 255))
        d.line([(9, 2), (9, 5)], fill=(58, 104, 58, 255))
    elif name == "thunder_core":
        d.ellipse([2, 2, 16, 16], fill=(166, 122, 40, 255))
        d.ellipse([3, 3, 15, 15], fill=GOLD)
        d.ellipse([5, 5, 13, 13], fill=GOLD_L)
        d.line([(10, 5), (7, 10), (10, 10), (8, 14)], fill=(120, 86, 26, 255), width=1)
        d.point((11, 7), fill=(255, 250, 214, 255))
    elif name == "fang_dagger":
        d.line([(4, 15), (11, 5)], fill=(206, 214, 226, 255), width=2)
        d.line([(5, 14), (11, 6)], fill=(244, 250, 255, 255), width=1)
        d.line([(3, 11), (7, 14)], fill=GOLD, width=2)
        d.polygon([(2, 16), (5, 12), (6, 16)], fill=(222, 214, 190, 255))
    elif name == "bone_spear":
        d.line([(2, 16), (12, 4)], fill=(132, 94, 58, 255), width=2)
        d.polygon([(11, 5), (17, 1), (15, 7), (12, 8)], fill=(222, 210, 184, 255))
        d.line([(12, 5), (15, 3)], fill=(246, 240, 226, 255))
        d.line([(9, 8), (13, 10)], fill=GOLD, width=2)
    elif name == "guild_blade":
        d.line([(3, 15), (13, 3)], fill=(214, 226, 240, 255), width=2)
        d.line([(4, 14), (13, 4)], fill=(250, 254, 255, 255), width=1)
        d.line([(2, 11), (7, 15)], fill=GOLD, width=2)
        d.ellipse([7, 7, 11, 11], fill=ICE)
        d.line([(2, 16), (4, 17)], fill=(86, 58, 38, 255), width=2)
    elif name == "wraith_blade":
        d.line([(3, 15), (13, 3)], fill=(150, 140, 190, 255), width=2)
        d.line([(4, 14), (13, 4)], fill=VIOLET_L, width=1)
        d.line([(2, 11), (7, 15)], fill=VIOLET, width=2)
        d.point((10, 7), fill=(246, 236, 255, 255))
        d.point((5, 12), fill=(214, 198, 250, 255))
    elif name == "crystal_vest":
        d.polygon([(4, 3), (7, 2), (9, 2), (12, 3), (14, 9), (12, 16), (4, 16), (2, 9)],
                  fill=ICE_D)
        d.polygon([(4, 3), (7, 2), (9, 2), (12, 3), (11, 7), (5, 7)], fill=ICE)
        _crystal(d, 8, 11, 3, 4, ICE, ICE_L)
        d.line([(4, 5), (6, 5)], fill=ICE_L)
        d.line([(10, 5), (12, 5)], fill=ICE_L)
    elif name == "expedition_cloak":
        d.polygon([(5, 2), (9, 3), (13, 2), (15, 10), (12, 16), (6, 16), (3, 10)],
                  fill=(62, 96, 68, 255))
        d.polygon([(6, 3), (9, 4), (12, 3), (13, 10), (11, 15), (7, 15), (5, 10)],
                  fill=(82, 126, 86, 255))
        d.line([(9, 4), (9, 15)], fill=(54, 88, 62, 255))
        d.ellipse([7, 6, 11, 10], fill=GOLD_D)
        d.point((9, 8), fill=GOLD_L)
    else:
        d.rounded_rectangle([3, 4, 15, 16], radius=3, fill=(120, 100, 78, 255))
        d.point((9, 10), fill=(232, 208, 160, 255))
    return add_outline(img, OUT, 1)


def armor_overlay(name):
    img = new(24, 14)
    d = ImageDraw.Draw(img)
    if name == "crystal_vest":
        for x0, x1 in ((2, 9), (13, 21)):
            d.polygon([(x0, 2), (x1, 3), (x1 - 1, 8), (x0 + 1, 9)], fill=ICE_D)
            d.line([(x0 + 1, 3), (x1 - 1, 4)], fill=ICE_L)
        d.rectangle([9, 3, 13, 8], fill=ICE)
        d.point((11, 5), fill=(250, 254, 255, 255))
    else:
        for x0, x1 in ((1, 9), (13, 22)):
            d.polygon([(x0, 1), (x1, 2), (x1 - 1, 10), (x0 + 1, 9)], fill=(62, 96, 68, 255))
            d.line([(x0 + 1, 2), (x1 - 1, 3)], fill=(104, 150, 106, 255))
    return add_outline(img, OUT, 1)


def main():
    save(cave_mouth(), "props/cave_mouth.png")
    save(ruin_arch(), "props/ruin_arch.png")
    save(barrow_gate(), "props/barrow_gate.png")
    save(shrine(), "props/shrine.png")
    save(guild_desk(), "props/guild_desk.png")

    icons = ["cave_crystal", "wraith_essence", "ancient_relic", "ruins_tablet",
             "beast_hide", "venom_sac", "thunder_core", "fang_dagger", "bone_spear",
             "guild_blade", "wraith_blade", "crystal_vest", "expedition_cloak"]
    for n in icons:
        save(item_icon(n), f"ui/items/{n}.png")
    for n in ("fang_dagger", "bone_spear", "guild_blade", "wraith_blade"):
        save(item_icon(n), f"weapons/{n}.png")
    for n in ("crystal_vest", "expedition_cloak"):
        save(armor_overlay(n), f"armor/{n}.png")

    man_path = os.path.join(ART, "props.json")
    man = json.load(open(man_path, encoding="utf-8"))
    man.update({
        "cave_mouth": {"frames": 1, "fps": 1, "size": [112, 92], "origin": [56, 88],
                       "collision": [92, 30, 0, -14], "occluder": True},
        "ruin_arch": {"frames": 1, "fps": 1, "size": [104, 110], "origin": [52, 106],
                      "collision": [78, 26, 0, -12], "occluder": True},
        "barrow_gate": {"frames": 1, "fps": 1, "size": [96, 96], "origin": [48, 92],
                        "collision": [70, 28, 0, -14], "occluder": True,
                        "light": [0.66, 0.78, 1.0, 0.5]},
        "shrine": {"frames": 1, "fps": 1, "size": [64, 76], "origin": [32, 72],
                   "collision": [40, 16, 0, -8], "occluder": True,
                   "light": [0.96, 0.84, 0.56, 0.55]},
        "guild_desk": {"frames": 1, "fps": 1, "size": [104, 54], "origin": [52, 50],
                       "collision": [88, 18, 0, -9], "occluder": False,
                       "light": [0.96, 0.8, 0.5, 0.5]},
    })
    json.dump(man, open(man_path, "w", encoding="utf-8"), indent=2)
    print("phase 6 art generated")


if __name__ == "__main__":
    main()
