#!/usr/bin/env python3
"""Paint the censer, pumpkin launcher, and pipe organ over the defender frames.

Same pipeline as the rifle and the coil: the body stays put, the canvas grows
evenly, and gun pixels are hard-edged then bled so the filter does not fringe.
Each gun is at least as long as the rifle and thick enough to read at the
on-screen height.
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
RIFLE_SHOOT_WIDTH = 544


def _front_hand(hands: set[tuple[int, int]], rear: tuple[float, float], axis: tuple[float, float], down: tuple[float, float]) -> float:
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


def _paint(im: Image.Image, metal: set[tuple[int, int]], hands: set[tuple[int, int]], kind: str) -> tuple[float, float]:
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
    seat = -14.0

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
        draw.ellipse((ox - r, oy - r, ox + r, oy + r), fill=fill, outline=outline, width=max(width, 0))

    def at(along: float, across: float) -> tuple[float, float]:
        return (rear[0] + axis[0] * along + down[0] * across, rear[1] + axis[1] * along + down[1] * across)

    front = _front_hand(hands, rear, axis, down)
    muzzle = at(front + 40.0, seat)
    if kind == "censer":
        muzzle = _censer(put, orb, at, draw, scale, axis, down, front, seat, ink, wood, wood_dark)
    elif kind == "pumpkin":
        muzzle = _pumpkin(put, orb, at, draw, scale, axis, down, front, seat, ink, wood, wood_dark)
    else:
        muzzle = _organ(put, orb, at, draw, scale, axis, down, front, seat, ink, wood, wood_dark)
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


def _censer(put, orb, at, draw, scale, axis, down, front, seat, ink, wood, wood_dark) -> tuple[float, float]:
    brass = (214, 168, 64, 255)
    brass_dark = (120, 78, 28, 255)
    brass_hi = (255, 224, 140, 255)
    flame = (255, 120, 28, 255)
    flame_hot = (255, 236, 150, 255)
    # Stock sits in both gloves. The chain and bowl run past the front hand,
    # overlapping so the thurible is one piece.
    put(-118, seat + 8, axis, 128, 20, wood, ink, 4)
    put(-118, seat + 22, axis, 40, 12, wood_dark, ink, 3)
    put(-8, seat, axis, max(front + 24.0, 110.0), 18, brass_dark, ink, 4)
    # Links start inside the stock and overlap the bowl, so the chain never breaks.
    chain_from = 24.0
    chain_to = max(front, 80.0) + 108.0
    link = chain_from
    while link < chain_to:
        orb(link, seat + 2, 13, brass, scale)
        orb(link, seat + 2, 6, brass_hi, 0)
        link += 14.0
    bowl = chain_to - 6.0
    orb(bowl, seat + 4, 40, brass_dark, scale)
    orb(bowl, seat + 4, 30, brass, scale)
    orb(bowl, seat - 2, 14, brass_hi, 0)
    # Flame climbs out of the bowl along the aim. Each orb overlaps the last.
    orb(bowl + 8, seat - 8, 18, flame, scale)
    orb(bowl + 22, seat - 16, 14, flame, scale)
    orb(bowl + 34, seat - 22, 10, flame_hot, 0)
    orb(bowl + 18, seat - 10, 7, flame_hot, 0)
    put(bowl - 18, seat + 16, down, 18, 8, brass_dark, ink, 3)
    return at(bowl + 40.0, seat - 18.0)


def _pumpkin(put, orb, at, draw, scale, axis, down, front, seat, ink, wood, wood_dark) -> tuple[float, float]:
    iron = (78, 82, 90, 255)
    iron_hi = (196, 200, 208, 255)
    orange = (232, 112, 24, 255)
    orange_dark = (150, 62, 16, 255)
    leaf = (46, 140, 48, 255)
    flame = (255, 210, 70, 255)
    put(-120, seat + 10, axis, 130, 22, wood, ink, 4)
    put(-120, seat + 24, axis, 42, 12, wood_dark, ink, 3)
    tube = max(front + 78.0, 210.0)
    put(-6, seat, axis, tube, 26, iron, ink, 4)
    put(8, seat - 16, axis, tube * 0.55, 6, iron_hi, iron_hi, 0)
    # A lug under the barrel, overlapping the tube so it is not a floating tab.
    put(tube * 0.42, seat + 8, down, 28, 14, iron, ink, 3)
    mouth = tube - 8.0
    # The gourd overlaps the muzzle so the pumpkin is loaded, not floating.
    orb(mouth + 18, seat, 46, orange_dark, scale)
    orb(mouth + 16, seat - 2, 38, orange, scale)
    # Carved face, chunky enough to read after the downscale.
    orb(mouth + 2, seat - 10, 7, ink, 0)
    orb(mouth + 28, seat - 10, 7, ink, 0)
    put(mouth + 8, seat + 12, axis, 22, 5, ink, ink, 0)
    orb(mouth + 16, seat - 36, 12, leaf, scale)
    orb(mouth + 16, seat - 30, 5, flame, 0)
    return at(mouth + 52.0, seat)


def _organ(put, orb, at, draw, scale, axis, down, front, seat, ink, wood, wood_dark) -> tuple[float, float]:
    brass = (212, 170, 72, 255)
    brass_dark = (112, 74, 28, 255)
    brass_hi = (255, 230, 160, 255)
    pipe = (232, 206, 140, 255)
    put(-124, seat + 12, axis, 136, 24, wood, ink, 4)
    put(-124, seat + 26, axis, 46, 14, wood_dark, ink, 3)
    chest = max(front + 20.0, 120.0)
    put(-10, seat, axis, chest, 32, brass_dark, ink, 4)
    put(6, seat - 18, axis, chest * 0.5, 6, brass_hi, brass_hi, 0)
    # A solid manifold every pipe is planted in, so none of them float.
    put(chest - 28, seat - 8, axis, 56, 48, brass_dark, ink, 4)
    # Five pipes, overlapping the chest, fanned a little so the organ reads.
    spans = (-34, -16, 0, 16, 34)
    lengths = (150, 176, 198, 170, 142)
    tip = at(chest, seat)
    up = (-down[0], -down[1])
    for across, length in zip(spans, lengths):
        direction = (
            axis[0] * 0.92 + up[0] * (across / 220.0),
            axis[1] * 0.92 + up[1] * (across / 220.0),
        )
        norm = max(math.hypot(direction[0], direction[1]), 0.001)
        direction = (direction[0] / norm, direction[1] / norm)
        end = put(chest - 18, seat + across * 0.15, direction, length, 13, pipe, ink, 4)
        put(chest - 12, seat + across * 0.15 - 8, direction, length * 0.45, 4, brass_hi, brass_hi, 0)
        if length == max(lengths):
            tip = end
        orb(chest + length * 0.15, seat + across * 0.15, 8, brass, scale)
    return tip


def _gun_touches_hands(frame: Image.Image, base: Image.Image, hands: set[tuple[int, int]]) -> bool:
    fp = frame.load()
    bp = base.load()
    gun: set[tuple[int, int]] = set()
    w, h = frame.size
    for y in range(h):
        for x in range(w):
            if fp[x, y][3] < 250:
                continue
            if bp[x, y] != fp[x, y]:
                gun.add((x, y))
    if len(gun) < 400:
        return False
    touch = 0
    for x, y in hands:
        for dy in range(-2, 3):
            for dx in range(-2, 3):
                if (x + dx, y + dy) in gun:
                    touch += 1
                    break
    return touch >= 12


def main() -> None:
    muzzles = {}
    for pose in POSES:
        src = Image.open(ART / f"player_{pose}.png").convert("RGBA")
        src = guns.fit_height(src)
        metal = guns.metal_mask(src)
        if len(metal) < 40:
            raise SystemExit(f"no pistol on {pose}")
        for kind in ("censer", "pumpkin", "organ"):
            frame, shifted = guns.expand(src, metal, 520)
            base = frame.copy()
            hands = guns.hand_pixels(frame)
            guns.erase_pistol(frame, shifted, hands)
            erased = frame.copy()
            muzzle = _paint(frame, shifted, hands, kind)
            guns.restore_hand(erased, frame, hands)
            if not _gun_touches_hands(frame, erased, hands):
                raise SystemExit(f"{kind}_{pose} does not sit in the hands")
            frame, trim = guns.trim_even(frame)
            guns._bleed(frame, 2)
            if pose == "shoot" and frame.width < RIFLE_SHOOT_WIDTH:
                raise SystemExit(f"{kind} shoot is {frame.width}px, rifle is {RIFLE_SHOOT_WIDTH}")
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
