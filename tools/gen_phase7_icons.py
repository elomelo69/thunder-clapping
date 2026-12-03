"""Item icons for the Phase 7 regional materials and the gear they forge.

The base game draws every item icon at 18x18 in the same flat pixel style used
by ``gen_phase6_art.py``; this keeps the new drops visually consistent.

Run: ``python tools/gen_phase7_icons.py``
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "art" / "ui" / "items"

WHITE = (244, 248, 255, 255)
SILVER = (196, 208, 224, 255)
SILVER_D = (128, 140, 158, 255)
BONE = (226, 214, 190, 255)
WOOD = (108, 78, 52, 255)
GOLD = (214, 174, 74, 255)
GOLD_D = (140, 104, 38, 255)


def pearl(d: ImageDraw.ImageDraw) -> None:
    d.ellipse([3, 3, 15, 15], fill=(46, 62, 52, 255))
    d.ellipse([4, 4, 14, 14], fill=(126, 158, 138, 255))
    d.ellipse([6, 6, 12, 12], fill=(206, 228, 214, 255))
    d.point((8, 7), fill=WHITE)
    d.arc([4, 4, 14, 14], 200, 320, fill=(90, 118, 100, 255))


def frost_shard(d: ImageDraw.ImageDraw) -> None:
    d.polygon([(9, 1), (14, 8), (11, 16), (6, 16), (3, 8)], fill=(92, 136, 184, 255))
    d.polygon([(9, 2), (12, 8), (10, 15), (7, 15), (5, 8)], fill=(158, 208, 244, 255))
    d.line([(9, 3), (9, 14)], fill=(228, 246, 255, 255))
    d.line([(6, 9), (12, 9)], fill=(214, 238, 255, 255))


def ember_core(d: ImageDraw.ImageDraw) -> None:
    d.ellipse([2, 2, 16, 16], fill=(96, 32, 20, 255))
    d.ellipse([3, 3, 15, 15], fill=(176, 66, 32, 255))
    d.ellipse([5, 5, 13, 13], fill=(232, 122, 48, 255))
    d.ellipse([7, 7, 11, 11], fill=(255, 206, 120, 255))
    d.point((12, 5), fill=(255, 236, 178, 255))


def rune_fragment(d: ImageDraw.ImageDraw) -> None:
    d.polygon([(3, 4), (12, 2), (15, 11), (9, 16), (3, 12)], fill=(104, 108, 124, 255))
    d.polygon([(5, 5), (11, 4), (13, 11), (9, 14), (5, 11)], fill=(156, 160, 178, 255))
    d.line([(8, 6), (8, 12)], fill=(198, 226, 255, 255))
    d.line([(6, 9), (10, 9)], fill=(198, 226, 255, 255))
    d.point((11, 6), fill=(232, 244, 255, 255))


def capital_seal(d: ImageDraw.ImageDraw) -> None:
    d.ellipse([2, 2, 16, 16], fill=GOLD_D)
    d.ellipse([3, 3, 15, 15], fill=GOLD)
    d.ellipse([5, 5, 13, 13], fill=(178, 138, 52, 255))
    d.polygon([(9, 6), (11, 10), (9, 13), (7, 10)], fill=(250, 228, 168, 255))
    d.line([(4, 9), (14, 9)], fill=(250, 228, 168, 200))


def stormfang(d: ImageDraw.ImageDraw) -> None:
    d.line([(3, 15), (13, 3)], fill=(150, 190, 226, 255), width=2)
    d.line([(4, 14), (13, 4)], fill=WHITE, width=1)
    d.line([(2, 12), (6, 16)], fill=GOLD, width=2)
    d.line([(6, 15), (8, 12)], fill=WOOD, width=2)
    d.point((9, 7), fill=(196, 232, 255, 255))


def wayfarer_coat(d: ImageDraw.ImageDraw) -> None:
    d.polygon([(5, 2), (9, 4), (13, 2), (16, 7), (13, 9), (13, 17),
               (5, 17), (5, 9), (2, 7)], fill=(132, 74, 46, 255))
    d.polygon([(6, 4), (9, 5), (12, 4), (14, 7), (12, 9), (12, 15),
               (6, 15), (6, 9), (4, 7)], fill=(176, 108, 66, 255))
    d.line([(9, 5), (9, 15)], fill=(112, 62, 40, 255))
    d.point((9, 8), fill=GOLD)
    d.point((9, 11), fill=GOLD)


ICONS = {
    "bog_pearl": pearl,
    "frost_shard": frost_shard,
    "ember_core": ember_core,
    "rune_fragment": rune_fragment,
    "capital_seal": capital_seal,
    "stormfang": stormfang,
    "wayfarer_coat": wayfarer_coat,
}


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, draw_fn in ICONS.items():
        img = Image.new("RGBA", (18, 18), (0, 0, 0, 0))
        draw_fn(ImageDraw.Draw(img))
        img.save(OUT / f"{name}.png")
    print("wrote", len(ICONS), "icons to", OUT)


if __name__ == "__main__":
    main()
