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


def _front_hand(hands: set[tuple[int, int]], rear: tuple[float, float], axis: tuple[float, float], down: tuple[float, float]) -> float:
    best = 70.0
    for x, y in hands:
        dx, dy = x - rear[0], y - rear[1]
        along = dx * axis[0] + dy * axis[1]
        across = dx * down[0] + dy * down[1]
        if abs(across) > 80 or along < -40 or along > 220:
            continue
        if along > best:
            best = along
    return best


def paint_coil(im: Image.Image, metal: set[tuple[int, int]], hands: set[tuple[int, int]]) -> tuple[float, float]:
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
    bronze = (92, 58, 40, 255)
    copper = (196, 92, 32, 255)
    copper_dark = (132, 54, 22, 255)
    copper_hi = (244, 164, 64, 255)
    ecto = (78, 214, 96, 255)
    ecto_hot = (210, 255, 196, 255)
    glass = (214, 255, 220, 255)
    blue = (110, 190, 255, 255)

    def put(along: float, across: float, direction: tuple[float, float], length: float, thick: float, fill: tuple[int, int, int, int], outline: tuple[int, int, int, int], edge: int) -> tuple[float, float]:
        ox = rear[0] + axis[0] * along + down[0] * across
        oy = rear[1] + axis[1] * along + down[1] * across
        guns._box(draw, (ox * scale, oy * scale), direction, length * scale, thick * scale, fill, outline, edge * scale)
        return (ox + direction[0] * length, oy + direction[1] * length)

    def orb(along: float, across: float, radius: float, fill: tuple[int, int, int, int], width: int = 0) -> None:
        ox = (rear[0] + axis[0] * along + down[0] * across) * scale
        oy = (rear[1] + axis[1] * along + down[1] * across) * scale
        r = radius * scale
        outline = ink if width > 0 else fill
        draw.ellipse((ox - r, oy - r, ox + r, oy + r), fill=fill, outline=outline, width=width)

    # `thick` is the half-height. The canvas filter is linear, so a gap
    # thinner than the bar disappears. The coil is one solid mass, with
    # the windings in front of both gloves so they stay readable.
    # Negative seat lifts the barrel off the porch rail. A longer barrel
    # follows the aim down into the railing and only a thin edge shows.
    seat = -16.0
    put(-116, seat + 6, axis, 122, 22, wood, ink, 4)
    put(-116, seat + 20, axis, 44, 12, wood_dark, ink, 3)
    front = _front_hand(hands, rear, axis, down)
    coil_at = max(88.0, front + 10.0)
    put(-10, seat, axis, coil_at + 16, 20, bronze, ink, 4)
    put(2, seat - 16, axis, min(64.0, coil_at * 0.45), 4, copper_hi, copper_hi, 0)
    barrel = max(112.0, reach * 0.85)
    put(coil_at, seat, axis, barrel, 22, bronze, ink, 4)
    put(coil_at + 4, seat - 2, axis, barrel * 0.7, 7, ecto, ecto, 0)
    rings = 4
    for i in range(rings):
        along = coil_at + 6 + (barrel * 0.55) * (float(i) / float(max(rings - 1, 1)))
        put(along, seat, axis, 20, 36, copper if i % 2 == 0 else copper_hi, ink, 4)
    cap_at = coil_at + barrel * 0.72
    put(cap_at, seat, axis, 28, 24, copper_dark, ink, 4)
    bulb_at = cap_at + 22
    orb(bulb_at, seat, 24, glass, scale)
    orb(bulb_at, seat, 14, ecto, 0)
    orb(bulb_at, seat, 7, ecto_hot, 0)
    up = _blend(axis, (-down[0], -down[1]), 0.4)
    fork = _blend(axis, down, 0.4)
    tip_a = put(bulb_at - 4, seat - 6, up, 30, 6, copper_hi, ink, 2)
    tip_b = put(bulb_at - 4, seat + 6, fork, 30, 6, copper_hi, ink, 2)
    orb(bulb_at + 12, seat, 5, blue, scale)
    muzzle = ((tip_a[0] + tip_b[0]) * 0.5, (tip_a[1] + tip_b[1]) * 0.5)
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
        frame, shifted = guns.expand(src, metal, 480)
        base = frame.copy()
        hands = guns.hand_pixels(frame)
        guns.erase_pistol(frame, shifted, hands)
        muzzle = paint_coil(frame, shifted, hands)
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
