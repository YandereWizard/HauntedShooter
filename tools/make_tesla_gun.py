#!/usr/bin/env python3
"""Paint a coil gun over the defender frames, using the rifle pipeline.

The body, coat, and boots stay put. The canvas grows evenly so the feet and
the sprite center do not shift. The coil is about as long as the rifle, with
copper rings thick enough to read at the on-screen height.
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_guns as guns

ART = guns.ART
POSES = guns.POSES
HEIGHT = guns.HEIGHT


def _blend(a: tuple[float, float], b: tuple[float, float], t: float) -> tuple[float, float]:
    v = (a[0] * (1.0 - t) + b[0] * t, a[1] * (1.0 - t) + b[1] * t)
    length = max(math.hypot(v[0], v[1]), 0.001)
    return (v[0] / length, v[1] / length)


def paint_coil(im: Image.Image, metal: set[tuple[int, int]]) -> tuple[float, float]:
    rear, axis, reach = guns._axis_from(metal)
    down = (-axis[1], axis[0])
    if down[1] < 0:
        down = (-down[0], -down[1])
    scale = 3
    layer = Image.new("RGBA", (im.width * scale, im.height * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    ink = (22, 14, 10, 255)
    wood = (128, 76, 36, 255)
    wood_dark = (78, 44, 22, 255)
    copper = (176, 96, 42, 255)
    copper_dark = (112, 58, 28, 255)
    copper_hi = (232, 168, 92, 255)
    ecto = (78, 214, 96, 255)
    ecto_hot = (186, 255, 170, 255)
    blue = (90, 168, 255, 255)

    def put(along: float, across: float, direction: tuple[float, float], length: float, thick: float, fill: tuple[int, int, int, int], outline: tuple[int, int, int, int], edge: int) -> tuple[float, float]:
        ox = rear[0] + axis[0] * along + down[0] * across
        oy = rear[1] + axis[1] * along + down[1] * across
        guns._box(draw, (ox * scale, oy * scale), direction, length * scale, thick * scale, fill, outline, edge * scale)
        return (ox + direction[0] * length, oy + direction[1] * length)

    def orb(along: float, across: float, radius: float, fill: tuple[int, int, int, int]) -> None:
        ox = (rear[0] + axis[0] * along + down[0] * across) * scale
        oy = (rear[1] + axis[1] * along + down[1] * across) * scale
        r = radius * scale
        draw.ellipse((ox - r, oy - r, ox + r, oy + r), fill=fill, outline=ink, width=max(2, scale))

    # Grip sits in the gloves. A solid copper tube carries the coil so the
    # shirt never shows between the rings. The tip is a short spark gap.
    put(-96, 8, axis, 102, 18, wood, ink, 4)
    put(-96, 16, axis, 30, 12, wood_dark, ink, 3)
    body = max(58.0, reach * 0.40)
    put(-6, 0, axis, body, 20, copper_dark, ink, 3)
    put(4, -9, axis, body * 0.55, 4, copper_hi, copper_hi, 0)
    barrel = max(150.0, reach * 1.22)
    put(body - 18, 0, axis, barrel, 16, copper, ink, 3)
    put(body - 8, -1, axis, barrel * 0.86, 6, ecto, ecto, 0)
    put(body - 4, -4, axis, barrel * 0.7, 3, ecto_hot, ecto_hot, 0)
    rings = 7
    for i in range(rings):
        along = body + (barrel * 0.78) * (float(i) / float(max(rings - 1, 1)))
        put(along, 0, axis, 11, 24, copper_dark if i % 2 == 0 else copper_hi, ink, 3)
    put(body + barrel - 22, 0, axis, 20, 18, copper_dark, ink, 3)
    up = _blend(axis, (-down[0], -down[1]), 0.42)
    fork = _blend(axis, down, 0.42)
    tip_a = put(body + barrel - 6, -2, up, 28, 5, copper_hi, ink, 2)
    tip_b = put(body + barrel - 6, 2, fork, 28, 5, copper_hi, ink, 2)
    muzzle = ((tip_a[0] + tip_b[0]) * 0.5, (tip_a[1] + tip_b[1]) * 0.5)
    orb_along = body + barrel - 2
    orb(orb_along, 0, 5, blue)
    small = layer.resize(im.size, Image.Resampling.BOX)
    sp = small.load()
    dp = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = sp[x, y]
            if a < 90:
                continue
            dp[x, y] = (r, g, b, 255)
    guns._bleed(im, 1)
    return muzzle


def main() -> None:
    muzzles = {}
    for pose in POSES:
        src = Image.open(ART / f"player_{pose}.png").convert("RGBA")
        src = guns.fit_height(src)
        metal = guns.metal_mask(src)
        if len(metal) < 40:
            raise SystemExit(f"no pistol on {pose}")
        frame, shifted = guns.expand(src, metal, 340)
        base = frame.copy()
        hands = guns.hand_pixels(frame)
        guns.erase_pistol(frame, shifted, hands)
        muzzle = paint_coil(frame, shifted)
        guns.restore_hand(base, frame, hands)
        frame, trim = guns.trim_even(frame)
        guns._bleed(frame, 2)
        dest = ART / f"tesla_{pose}.png"
        frame.save(dest, "PNG")
        if pose == "shoot":
            scale = 112.0 / float(HEIGHT)
            tip_x = muzzle[0] - trim
            tip_y = muzzle[1]
            center = frame.width / 2.0
            screen_x = (tip_x - center) * scale
            frac = (HEIGHT - tip_y) / float(HEIGHT)
            muzzles["tesla"] = (round(screen_x - 38.0, 1), round(frac, 3), frame.size, round(screen_x, 1))
        print(f"tesla_{pose} {frame.size}")
    print("MUZZLE", muzzles)


if __name__ == "__main__":
    main()
