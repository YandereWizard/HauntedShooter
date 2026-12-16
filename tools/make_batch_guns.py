#!/usr/bin/env python3
"""Paint the coffin shotgun, silver revolver, salt blunderbuss, and stake crossbow.

Same pipeline as the coil: grow the canvas evenly, erase the pistol, paint a
hard-edged gun at rifle length or longer, then put the gloves back on top.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_guns as guns

ART = guns.ART
POSES = guns.POSES
HEIGHT = guns.HEIGHT
INK = (22, 14, 10, 255)


def _front(hands, rear, axis, down) -> float:
    best = 70.0
    for x, y in hands:
        dx, dy = x - rear[0], y - rear[1]
        along = dx * axis[0] + dy * axis[1]
        across = dx * down[0] + dy * down[1]
        if abs(across) > 90 or along < -40 or along > 240:
            continue
        if along > best:
            best = along
    return best


def _paint(im: Image.Image, kind: str, metal, hands) -> tuple[float, float]:
    rear, axis, reach = guns._axis_from(metal)
    down = (-axis[1], axis[0])
    if down[1] < 0:
        down = (-down[0], -down[1])
    scale = 3
    layer = Image.new("RGBA", (im.width * scale, im.height * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    wood = (132, 78, 38, 255)
    wood_dark = (78, 44, 22, 255)
    steel = (168, 172, 178, 255)
    steel_dark = (92, 96, 104, 255)
    silver = (214, 220, 228, 255)
    silver_dark = (120, 128, 140, 255)
    brass = (196, 154, 64, 255)
    salt = (236, 232, 214, 255)
    bone = (232, 220, 196, 255)

    def put(along, across, direction, length, thick, fill, outline, edge) -> tuple[float, float]:
        ox = rear[0] + axis[0] * along + down[0] * across
        oy = rear[1] + axis[1] * along + down[1] * across
        guns._box(draw, (ox * scale, oy * scale), direction, length * scale, thick * scale, fill, outline, edge * scale)
        return (ox + direction[0] * length, oy + direction[1] * length)

    def orb(along, across, radius, fill, width=0) -> None:
        ox = (rear[0] + axis[0] * along + down[0] * across) * scale
        oy = (rear[1] + axis[1] * along + down[1] * across) * scale
        r = radius * scale
        outline = INK if width > 0 else fill
        draw.ellipse((ox - r, oy - r, ox + r, oy + r), fill=fill, outline=outline, width=width)

    seat = -18.0
    front = _front(hands, rear, axis, down)
    barrel_at = max(96.0, front + 8.0)
    barrel = max(168.0, reach * 1.2)
    muzzle = (rear[0], rear[1])
    if kind == "shotgun":
        put(-128, seat + 8, axis, 140, 26, wood, INK, 4)
        put(-128, seat + 22, axis, 48, 14, wood_dark, INK, 3)
        put(-8, seat, axis, barrel_at + 24, 22, wood_dark, INK, 4)
        # One solid pair of tubes. The dark rib joins them so the spread is not a hole.
        put(barrel_at - 12, seat, axis, barrel + 8, 28, steel_dark, INK, 4)
        put(barrel_at - 6, seat - 14, axis, barrel, 8, steel, INK, 3)
        put(barrel_at - 6, seat + 14, axis, barrel, 8, steel, INK, 3)
        muzzle = put(barrel_at + barrel - 24, seat, axis, 28, 30, brass, INK, 3)
    elif kind == "revolver":
        put(-118, seat + 10, axis, 110, 20, wood, INK, 4)
        put(-30, seat + 6, axis, barrel_at + 36, 18, silver_dark, INK, 4)
        orb(6, seat + 2, 22, silver, scale)
        orb(6, seat + 2, 8, (40, 44, 52, 255), 0)
        muzzle = put(barrel_at - 4, seat, axis, barrel + 16, 12, silver, INK, 3)
        put(barrel_at + barrel - 8, seat, axis, 22, 16, silver_dark, INK, 3)
    elif kind == "blunderbuss":
        put(-130, seat + 8, axis, 150, 28, wood, INK, 4)
        put(-130, seat + 24, axis, 52, 16, wood_dark, INK, 3)
        put(-10, seat, axis, barrel_at + 28, 24, wood_dark, INK, 4)
        # A continuous barrel, then a bell that starts on top of it.
        put(barrel_at - 8, seat, axis, barrel * 0.78, 16, brass, INK, 4)
        put(barrel_at + barrel * 0.42, seat, axis, barrel * 0.46, 30, salt, INK, 4)
        muzzle = put(barrel_at + barrel * 0.62, seat, axis, barrel * 0.36, 42, (248, 246, 236, 255), INK, 4)
    else:
        put(-120, seat + 10, axis, barrel_at + 40, 22, wood, INK, 4)
        put(-120, seat + 22, axis, 46, 12, wood_dark, INK, 3)
        limb = barrel_at + 6
        up = (-down[0], -down[1])
        put(limb - 16, seat, axis, 48, 16, wood_dark, INK, 3)
        put(limb, seat, down, 74, 12, wood, INK, 3)
        put(limb, seat, up, 74, 12, wood, INK, 3)
        put(limb - 8, seat, axis, 28, 8, brass, INK, 2)
        muzzle = put(limb + 8, seat, axis, barrel, 8, bone, INK, 2)
        put(limb + barrel - 10, seat, axis, 24, 12, steel_dark, INK, 2)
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
    for kind in ("shotgun", "revolver", "blunderbuss", "crossbow"):
        for pose in POSES:
            src = Image.open(ART / f"player_{pose}.png").convert("RGBA")
            src = guns.fit_height(src)
            metal = guns.metal_mask(src)
            if len(metal) < 40:
                raise SystemExit(f"no pistol on {pose}")
            frame, shifted = guns.expand(src, metal, 520)
            base = frame.copy()
            hands = guns.hand_pixels(frame)
            guns.erase_pistol(frame, shifted, hands)
            muzzle = _paint(frame, kind, shifted, hands)
            guns.restore_hand(base, frame, hands)
            frame, trim = guns.trim_even(frame)
            guns._bleed(frame, 2)
            dest = ART / f"{kind}_{pose}.png"
            frame.save(dest, "PNG")
            if pose == "shoot":
                scale = 112.0 / float(HEIGHT)
                tip_x = muzzle[0] - trim
                tip_y = muzzle[1]
                center = frame.width / 2.0
                screen_x = (tip_x - center) * scale
                frac = (HEIGHT - tip_y) / float(HEIGHT)
                muzzles[kind] = (round(screen_x - 38.0, 1), round(frac, 3), frame.size, round(screen_x, 1))
            print(f"{kind}_{pose} {frame.size}")
    print("MUZZLE", muzzles)


if __name__ == "__main__":
    main()
