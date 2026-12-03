"""Generates the Phase 7 particle/effect textures.

Both textures are drawn procedurally so the project ships no unlicensed art:

* ``power_bolt.png`` is a three-frame horizontal strip of a lightning bolt used by the
  Storm power effects.
* ``snow.png`` is a soft round flake used by the Frostveil snowfall.

Run: ``python tools/gen_phase7_fx.py``
"""

from __future__ import annotations

import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
FX = ROOT / "assets" / "art" / "fx"


def _bolt_frame(width: int, height: int, rng: random.Random) -> Image.Image:
    layer = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    x = width * 0.55
    points = [(x, 0.0)]
    steps = 14
    for i in range(1, steps + 1):
        y = height * (i / steps)
        x = width * 0.5 + rng.uniform(-width * 0.22, width * 0.22)
        points.append((x, y))
    draw.line(points, fill=(196, 228, 255, 255), width=5, joint="curve")
    draw.line(points, fill=(255, 255, 255, 255), width=2, joint="curve")
    # A couple of forks keep the silhouette from reading as a plain zigzag.
    for _ in range(2):
        start = rng.choice(points[3:-2])
        fork = [start]
        fx, fy = start
        for i in range(4):
            fx += rng.uniform(-14, 14)
            fy += height / steps
            fork.append((fx, fy))
        draw.line(fork, fill=(176, 214, 255, 220), width=2, joint="curve")
    return layer.filter(ImageFilter.GaussianBlur(0.6))


def make_bolt() -> None:
    rng = random.Random(7717)
    width, height = 64, 160
    strip = Image.new("RGBA", (width * 3, height), (0, 0, 0, 0))
    for i in range(3):
        frame = _bolt_frame(width, height, rng)
        strip.alpha_composite(frame, (i * width, 0))
    FX.mkdir(parents=True, exist_ok=True)
    strip.save(FX / "power_bolt.png")


def make_snow() -> None:
    size = 9
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    center = (size - 1) / 2
    for y in range(size):
        for x in range(size):
            dist = math.hypot(x - center, y - center)
            alpha = max(0.0, 1.0 - dist / (size / 2.0))
            if alpha <= 0.0:
                continue
            draw.point((x, y), fill=(255, 255, 255, int(alpha * 235)))
    img = img.filter(ImageFilter.GaussianBlur(0.45))
    img.save(FX / "snow.png")


if __name__ == "__main__":
    make_bolt()
    make_snow()
    print("wrote", FX / "power_bolt.png", "and", FX / "snow.png")
