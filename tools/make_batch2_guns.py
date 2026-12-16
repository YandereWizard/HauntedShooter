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


def _raised(axis: tuple[float, float]) -> tuple[float, float]:
    # The roof rail covers everything near the boots. A barrel that follows
    # the pistol's downhill aim ends up behind that rail. Keep a slight
    # downward tilt so the gun still points at the hill, with the muzzle
    # beside the hands instead of down at the shins.
    dx = abs(axis[0])
    dy = 0.04
    norm = math.hypot(dx, dy) or 1.0
    return (dx / norm, dy / norm)


def _paint(im: Image.Image, metal: set[tuple[int, int]], hands: set[tuple[int, int]], kind: str) -> tuple[float, float]:
    rear, axis, reach = guns._axis_from(metal)
    down = (-axis[1], axis[0])
    if down[1] < 0:
        down = (-down[0], -down[1])
    raised = _raised(axis)
    raised_down = (-raised[1], raised[0])
    if raised_down[1] < 0:
        raised_down = (-raised_down[0], -raised_down[1])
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
    mouth = at(front, seat)

    def fat(along: float, across: float) -> tuple[float, float]:
        return (
            mouth[0] + raised[0] * along + raised_down[0] * across,
            mouth[1] + raised[1] * along + raised_down[1] * across,
        )

    def fput(along: float, across: float, direction: tuple[float, float], length: float, thick: float, fill: tuple[int, int, int, int], outline: tuple[int, int, int, int], edge: int) -> tuple[float, float]:
        ox, oy = fat(along, across)
        guns._box(draw, (ox * scale, oy * scale), direction, length * scale, thick * scale, fill, outline, edge * scale)
        return (ox + direction[0] * length, oy + direction[1] * length)

    def forb(along: float, across: float, radius: float, fill: tuple[int, int, int, int], width: int = 0) -> None:
        ox, oy = fat(along, across)
        ox *= scale
        oy *= scale
        r = radius * scale
        outline = ink if width > 0 else fill
        draw.ellipse((ox - r, oy - r, ox + r, oy + r), fill=fill, outline=outline, width=max(width, 0))

    muzzle = fat(40.0, 0.0)
    if kind == "censer":
        muzzle = _censer(put, fput, forb, fat, draw, scale, axis, down, raised, front, seat, ink, wood, wood_dark)
    elif kind == "pumpkin":
        muzzle = _pumpkin(put, fput, forb, fat, draw, scale, axis, down, raised, front, seat, ink, wood, wood_dark)
    else:
        muzzle = _organ(put, fput, forb, fat, draw, scale, axis, down, raised, front, seat, ink, wood, wood_dark)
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


def _censer(put, fput, forb, fat, draw, scale, axis, down, raised, front, seat, ink, wood, wood_dark) -> tuple[float, float]:
    brass = (214, 168, 64, 255)
    brass_dark = (120, 78, 28, 255)
    brass_hi = (255, 224, 140, 255)
    flame = (255, 120, 28, 255)
    flame_hot = (255, 236, 150, 255)
    # Stock stays in both gloves. The chain runs level from the front hand
    # so the bowl clears the roof rail.
    put(-118, seat + 8, axis, max(front + 36.0, 150.0), 22, wood, ink, 4)
    put(-118, seat + 22, axis, 40, 12, wood_dark, ink, 3)
    chain_to = 132.0
    link = -6.0
    while link < chain_to:
        forb(link, 0.0, 14, brass, scale)
        forb(link, -1.0, 6, brass_hi, 0)
        link += 12.0
    bowl = chain_to - 4.0
    forb(bowl, 2.0, 44, brass_dark, scale)
    forb(bowl, 2.0, 34, brass, scale)
    forb(bowl, -4.0, 16, brass_hi, 0)
    forb(bowl + 16, -10.0, 20, flame, scale)
    forb(bowl + 30, -16.0, 14, flame, scale)
    forb(bowl + 40, -20.0, 10, flame_hot, 0)
    forb(bowl + 22, -8.0, 8, flame_hot, 0)
    fput(bowl - 10, 14.0, down, 16, 8, brass_dark, ink, 3)
    return fat(bowl + 42.0, -18.0)


def _pumpkin(put, fput, forb, fat, draw, scale, axis, down, raised, front, seat, ink, wood, wood_dark) -> tuple[float, float]:
    iron = (78, 82, 90, 255)
    iron_hi = (196, 200, 208, 255)
    orange = (232, 112, 24, 255)
    orange_dark = (150, 62, 16, 255)
    leaf = (46, 140, 48, 255)
    flame = (255, 210, 70, 255)
    put(-120, seat + 10, axis, max(front + 20.0, 150.0), 24, wood, ink, 4)
    put(-120, seat + 24, axis, 42, 12, wood_dark, ink, 3)
    tube = 188.0
    fput(-16, 0, raised, tube, 28, iron, ink, 4)
    fput(8, -16, raised, tube * 0.5, 6, iron_hi, iron_hi, 0)
    fput(tube * 0.4, 8, down, 26, 14, iron, ink, 3)
    mouth = tube - 20.0
    forb(mouth + 18, 0, 48, orange_dark, scale)
    forb(mouth + 16, -2, 40, orange, scale)
    forb(mouth + 2, -10, 8, ink, 0)
    forb(mouth + 30, -10, 8, ink, 0)
    fput(mouth + 6, 12, raised, 24, 6, ink, ink, 0)
    forb(mouth + 16, -38, 13, leaf, scale)
    forb(mouth + 16, -32, 6, flame, 0)
    return fat(mouth + 56.0, 0.0)


def _organ(put, fput, forb, fat, draw, scale, axis, down, raised, front, seat, ink, wood, wood_dark) -> tuple[float, float]:
    brass = (212, 170, 72, 255)
    brass_dark = (112, 74, 28, 255)
    brass_hi = (255, 230, 160, 255)
    pipe = (232, 206, 140, 255)
    put(-124, seat + 12, axis, max(front + 24.0, 160.0), 26, wood, ink, 4)
    put(-124, seat + 26, axis, 46, 14, wood_dark, ink, 3)
    chest = 108.0
    fput(-18, 0, raised, chest, 36, brass_dark, ink, 4)
    fput(4, -18, raised, chest * 0.45, 6, brass_hi, brass_hi, 0)
    fput(chest - 36, -6, raised, 58, 50, brass_dark, ink, 4)
    spans = (-36, -18, 0, 18, 36)
    lengths = (132, 156, 178, 150, 124)
    tip = fat(chest, 0)
    up = (raised[1], -raised[0])
    for across, length in zip(spans, lengths):
        direction = (
            raised[0] * 0.94 + up[0] * (across / 260.0),
            raised[1] * 0.94 + up[1] * (across / 260.0),
        )
        norm = max(math.hypot(direction[0], direction[1]), 0.001)
        direction = (direction[0] / norm, direction[1] / norm)
        end = fput(chest - 24, across * 0.35, direction, length, 14, pipe, ink, 4)
        fput(chest - 16, across * 0.35 - 8, direction, length * 0.4, 4, brass_hi, brass_hi, 0)
        if length == max(lengths):
            tip = end
        forb(chest + length * 0.2, across * 0.35, 8, brass, scale)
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
