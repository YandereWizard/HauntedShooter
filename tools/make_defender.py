#!/usr/bin/env python3
"""Draw the Night Warden, the default defender, and rebuild every gun hold.

Victorian monster hunter: a wide slouch hat for the silhouette, an Inverness
coat, an ivory cravat, and riding boots. The coat is the bright orange the
coat shader recolors, so four co-op hunters stay distinguishable. Skin, hat,
cravat, brass, gloves, and the pistol stay outside that orange test.

The pistol is a gray metal shape in the band make_guns.metal_mask scans, with
a wooden grip and chunky brown gloves that touch the coat. Rifle, SMG, coil,
and the later guns are painted by the existing tools from that pistol.

Canvas height stays 514. Feet land on the last row. The torso stays on the
canvas center, which is the sprite pivot. Pixels are fully opaque or empty,
then bled so linear filtering does not fringe.
"""
from __future__ import annotations

import math
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets" / "art" / "characters"
HEIGHT = 514
CX = 520
CANVAS = (1100, HEIGHT)

# Gun-script contracts. Do not drift these without updating make_guns.py.
INK = (22, 14, 10, 255)
COAT = (232, 90, 18, 255)
COAT_HI = (250, 128, 40, 255)
COAT_DK = (196, 68, 12, 255)
COAT_DEEP = (168, 52, 10, 255)
SKIN = (224, 176, 154, 255)
SKIN_HI = (240, 204, 182, 255)
SKIN_DK = (186, 142, 136, 255)
HAT = (34, 28, 38, 255)
HAT_HI = (78, 68, 84, 255)
HAT_DK = (16, 12, 18, 255)
BRASS = (228, 198, 140, 255)
IVORY = (236, 228, 214, 255)
IVORY_DK = (198, 186, 170, 255)
VEST = (42, 46, 60, 255)
VEST_HI = (66, 72, 90, 255)
PANTS = (22, 30, 62, 255)
PANTS_DK = (14, 18, 40, 255)
# Warm leather, not neutral gray. metal_mask treats low-saturation boots as a pistol.
BOOT = (44, 24, 16, 255)
BOOT_HI = (64, 38, 26, 255)
BOOT_DK = (22, 12, 10, 255)
GLOVE = (102, 56, 30, 255)
GLOVE_HI = (118, 64, 36, 255)
GLOVE_DK = (78, 40, 20, 255)
WOOD = (148, 84, 42, 255)
WOOD_DK = (120, 70, 48, 255)
STEEL = (112, 116, 122, 255)
STEEL_HI = (158, 162, 168, 255)
STEEL_DK = (68, 72, 78, 255)
EYE = (244, 240, 234, 255)
PUPIL = (20, 14, 16, 255)

# Face sits high enough that the hat crown starts near y=12, matching the old sprite top.
HY = 116
BOOT_H = 80
HEM = 456


def _ellipse(cx: float, cy: float, rx: float, ry: float, rot: float = 0.0, n: int = 48) -> list[tuple[float, float]]:
    c, s = math.cos(rot), math.sin(rot)
    pts = []
    for i in range(n):
        t = math.tau * i / n
        x, y = math.cos(t) * rx, math.sin(t) * ry
        pts.append((cx + x * c - y * s, cy + x * s + y * c))
    return pts


def _axis(angle: float) -> tuple[tuple[float, float], tuple[float, float]]:
    a = math.radians(angle)
    axis = (math.cos(a), math.sin(a))
    down = (-axis[1], axis[0])
    return axis, down


def _at(rear: tuple[float, float], angle: float, along: float, across: float) -> tuple[float, float]:
    axis, down = _axis(angle)
    return (
        rear[0] + axis[0] * along + down[0] * across,
        rear[1] + axis[1] * along + down[1] * across,
    )


def _box(origin: tuple[float, float], direction: tuple[float, float], length: float, thick: float) -> list[tuple[float, float]]:
    ax, ay = direction
    px, py = -ay, ax
    ox, oy = origin
    pts = []
    for sx, sy in ((0, -1), (1, -1), (1, 1), (0, 1)):
        pts.append((ox + ax * length * sx + px * thick * sy, oy + ay * length * sx + py * thick * sy))
    return pts


class Painter:
    def __init__(self) -> None:
        self.im = Image.new("RGBA", CANVAS, (0, 0, 0, 0))

    def stamp(self, mask: Image.Image, fill: tuple[int, int, int, int], outline: int) -> None:
        outer = mask.filter(ImageFilter.MaxFilter(outline * 2 + 1)) if outline > 0 else mask
        ink = Image.new("RGBA", self.im.size, INK)
        col = Image.new("RGBA", self.im.size, fill)
        self.im.paste(ink, (0, 0), outer)
        self.im.paste(col, (0, 0), mask)

    def _draw(self, fn, fill: tuple[int, int, int, int], outline: int) -> None:
        mask = Image.new("L", self.im.size, 0)
        fn(ImageDraw.Draw(mask))
        self.stamp(mask, fill, outline)

    def poly(self, pts: list[tuple[float, float]], fill: tuple[int, int, int, int], outline: int = 4) -> None:
        self._draw(lambda d: d.polygon(pts, fill=255), fill, outline)

    def ellipse(self, box: tuple[float, float, float, float], fill: tuple[int, int, int, int], outline: int = 4) -> None:
        self._draw(lambda d: d.ellipse(box, fill=255), fill, outline)

    def disc(self, c: tuple[float, float], r: float, fill: tuple[int, int, int, int], outline: int = 4) -> None:
        self.ellipse((c[0] - r, c[1] - r, c[0] + r, c[1] + r), fill, outline)

    def capsule(self, a: tuple[float, float], b: tuple[float, float], radius: float, fill: tuple[int, int, int, int], outline: int = 4) -> None:
        def draw(d: ImageDraw.ImageDraw) -> None:
            d.ellipse((a[0] - radius, a[1] - radius, a[0] + radius, a[1] + radius), fill=255)
            d.ellipse((b[0] - radius, b[1] - radius, b[0] + radius, b[1] + radius), fill=255)
            dx, dy = b[0] - a[0], b[1] - a[1]
            length = math.hypot(dx, dy) or 1.0
            px, py = -dy / length * radius, dx / length * radius
            d.polygon(
                [(a[0] + px, a[1] + py), (b[0] + px, b[1] + py), (b[0] - px, b[1] - py), (a[0] - px, a[1] - py)],
                fill=255,
            )

        self._draw(draw, fill, outline)

    def mitten(self, center: tuple[float, float], radius: float, thumb: tuple[float, float], fill: tuple[int, int, int, int], outline: int = 4) -> None:
        def draw(d: ImageDraw.ImageDraw) -> None:
            d.ellipse((center[0] - radius, center[1] - radius, center[0] + radius, center[1] + radius), fill=255)
            tr = radius * 0.62
            d.ellipse((thumb[0] - tr, thumb[1] - tr, thumb[0] + tr, thumb[1] + tr), fill=255)

        self._draw(draw, fill, outline)


def _boot_pts(cx: float, lift: float) -> list[tuple[float, float]]:
    sole = 513 - lift
    top = sole - BOOT_H
    return [
        (cx - 17, top),
        (cx + 13, top + 3),
        (cx + 15, sole - 26),
        (cx + 34, sole - 20),
        (cx + 36, sole - 8),
        (cx + 30, sole),
        (cx - 14, sole),
        (cx - 20, sole - 3),
        (cx - 18, sole - 18),
        (cx - 16, sole - 26),
    ]


def _coat_pts(sway: float) -> list[tuple[float, float]]:
    return [
        (CX - 18, 164),
        (CX + 20, 162),
        (CX + 66, 190),
        (CX + 82, 250),
        (CX + 88 + sway * 0.25, 340),
        (CX + 76 + sway, HEM),
        (CX + 22 + sway * 0.45, HEM + 12),
        (CX + 8 + sway * 0.2, HEM - 18),
        (CX - 8 + sway * 0.2, HEM - 18),
        (CX - 24 + sway * 0.45, HEM + 10),
        (CX - 78 + sway, HEM - 2),
        (CX - 86 + sway * 0.15, 330),
        (CX - 76, 240),
        (CX - 62, 188),
    ]


def _draw_boot(p: Painter, boot_x: float, lift: float) -> None:
    sole = 513 - lift
    top = sole - BOOT_H
    p.poly(_boot_pts(boot_x, lift), BOOT, 4)
    p.poly(
        [
            (boot_x - 12, sole - 6),
            (boot_x + 28, sole - 6),
            (boot_x + 30, sole),
            (boot_x - 14, sole),
        ],
        BOOT_DK,
        0,
    )
    # Shaft highlight and a buckle on the part that clears the hem.
    p.poly([(boot_x - 8, top + 28), (boot_x - 2, top + 30), (boot_x - 4, sole - 16), (boot_x - 12, sole - 18)], BOOT_HI, 0)
    p.ellipse((boot_x + 2, sole - 36, boot_x + 14, sole - 24), BRASS, 2)


def _draw_head(p: Painter) -> None:
    # Tall collar wings sit behind the jaw. The cravat is the light accent.
    p.poly([(CX - 54, 108), (CX - 22, 128), (CX - 16, 178), (CX - 46, 186), (CX - 64, 148)], COAT, 4)
    p.poly([(CX + 28, 112), (CX + 56, 124), (CX + 50, 184), (CX + 22, 176), (CX + 16, 140)], COAT_DK, 4)
    p.poly([(CX - 16, 150), (CX + 18, 148), (CX + 14, 196), (CX - 12, 198)], SKIN_DK, 0)
    p.disc((CX - 34, HY + 4), 13, SKIN, 3)
    p.ellipse((CX - 40, HY - 2, CX - 28, HY + 16), SKIN_DK, 0)
    p.poly(_ellipse(CX + 2, HY, 38, 42), SKIN, 4)
    p.poly(_ellipse(CX - 8, HY + 18, 28, 22), SKIN_DK, 0)
    p.poly(_ellipse(CX + 4, HY - 8, 30, 24), SKIN, 0)
    # Sideburn tucks under the brim.
    # Short sideburns at the edge of the jaw. Long ones read as bars and meet the mustache.
    p.capsule((CX - 36, HY - 8), (CX - 36, HY + 8), 3.2, HAT, 2)
    p.capsule((CX + 36, HY - 6), (CX + 36, HY + 6), 3.0, HAT, 2)
    # Hat: underside first, then the brim, then the crown and band.
    p.poly(_ellipse(CX + 2, 78, 102, 18, 0.05), HAT_DK, 4)
    p.poly(_ellipse(CX, 70, 98, 13, 0.04), HAT, 0)
    p.poly(_ellipse(CX - 16, 66, 62, 7, 0.04), HAT_HI, 0)
    p.poly(
        [
            (CX - 34, 18),
            (CX + 30, 16),
            (CX + 36, 40),
            (CX + 28, 70),
            (CX - 30, 72),
            (CX - 40, 44),
        ],
        HAT,
        4,
    )
    p.poly([(CX - 26, 26), (CX - 10, 24), (CX - 12, 60), (CX - 28, 58)], HAT_HI, 0)
    p.poly(_ellipse(CX - 2, 62, 34, 8), BRASS, 2)
    p.poly([(CX + 8, 52), (CX + 14, 52), (CX + 14, 70), (CX + 8, 70)], BRASS, 2)
    # Features sit under the brim so the hat does not eat the eyes.
    def eye(x: float, y: float) -> None:
        p.ellipse((x - 7, y - 3, x + 7, y + 4), EYE, 2)
        p.ellipse((x + 1, y - 1, x + 5, y + 3), PUPIL, 0)
        p.ellipse((x + 2, y, x + 4, y + 2), EYE, 0)

    eye(CX - 12, HY + 2)
    eye(CX + 14, HY)
    p.capsule((CX - 22, HY - 8), (CX - 4, HY - 5), 2.4, HAT, 2)
    p.capsule((CX + 6, HY - 5), (CX + 24, HY - 10), 2.4, HAT, 2)
    p.ellipse((CX + 12, HY + 8, CX + 22, HY + 18), SKIN_HI, 2)
    p.ellipse((CX - 2, HY + 20, CX + 10, HY + 27), HAT, 2)
    p.ellipse((CX + 6, HY + 20, CX + 18, HY + 27), HAT, 2)
    p.capsule((CX - 2, HY + 32), (CX + 16, HY + 33), 1.6, INK, 0)


def _draw_body(p: Painter, pose: dict) -> None:
    sway = pose["sway"]
    # Shoulder cape. Only the part past the coat remains, which flares the silhouette.
    p.poly(_ellipse(CX + 2, 208, 112, 52, -0.04), COAT, 4)
    for boot_x, lift in pose["boots"]:
        if lift == 0:
            _draw_boot(p, CX + boot_x, lift)
    p.poly(_coat_pts(sway), COAT, 4)
    # A narrow lit edge and a narrow shade, not a pair of triangles across the whole coat.
    p.poly(
        [
            (CX - 70, 210),
            (CX - 52, 200),
            (CX - 58, 400),
            (CX - 74 + sway * 0.15, HEM - 8),
        ],
        COAT_HI,
        0,
    )
    p.poly(
        [
            (CX + 58, 214),
            (CX + 76, 230),
            (CX + 70 + sway * 0.4, HEM - 6),
            (CX + 50, 360),
        ],
        COAT_DK,
        0,
    )
    # Opening, waistcoat, cravat.
    p.poly([(CX - 10, 176), (CX + 16, 174), (CX + 20, 318), (CX - 4, 328), (CX - 16, 240)], VEST, 3)
    p.poly([(CX - 4, 190), (CX + 10, 188), (CX + 12, 300), (CX - 2, 304)], VEST_HI, 0)
    p.poly([(CX - 12, 162), (CX + 14, 160), (CX + 10, 196), (CX - 2, 208), (CX - 14, 188)], IVORY, 3)
    p.poly([(CX - 4, 196), (CX + 6, 198), (CX + 2, 228), (CX - 8, 224)], IVORY_DK, 0)
    p.poly([(CX + 2, 188), (CX + 12, 196), (CX + 4, 206), (CX - 4, 198)], IVORY, 2)
    for i, y in enumerate((208, 242, 276)):
        p.disc((CX + 30, y), 5, BRASS, 2)
    p.poly([(CX - 62, 330), (CX - 30, 324), (CX - 28, 338), (CX - 60, 346)], COAT_DEEP, 2)
    _draw_head(p)
    for boot_x, lift in pose["boots"]:
        if lift != 0:
            # The boot overlaps the hem so the stride stays attached.
            _draw_boot(p, CX + boot_x, lift)


def _hands(pose: dict) -> tuple[tuple[float, float], tuple[float, float], tuple[float, float]]:
    rear = (CX + pose["rear"][0], pose["rear"][1])
    angle = pose["angle"]
    length = pose["length"]
    grip = _at(rear, angle, 8, 18)
    front = _at(rear, angle, length * pose.get("front_along", 0.60), 16)
    return rear, grip, front


def _draw_arms(p: Painter, pose: dict, grip: tuple[float, float], front: tuple[float, float]) -> None:
    # Sleeves bend out past the coat so the arm reads, then come back to the gun.
    pairs = (
        (pose["shoulder_l"], pose["elbow_l"], grip),
        (pose["shoulder_r"], pose["elbow_r"], front),
    )
    for shoulder, elbow, hand in pairs:
        p.capsule(shoulder, elbow, 17, COAT, 4)
        p.capsule(elbow, hand, 15, COAT, 4)
        p.capsule(elbow, hand, 6, COAT_HI, 0)


def _draw_hands(p: Painter, pose: dict, grip: tuple[float, float], front: tuple[float, float]) -> None:
    # Mittens go on last, over the pistol, so they stay solid instead of a ring.
    # An orange cuff with no outline bridges the ink gap so the glove still
    # touches the coat (make_guns only keeps gloves that do).
    for hand, elbow, radius, thumb_up in (
        (grip, pose["elbow_l"], 24, -1),
        (front, pose["elbow_r"], 22, 1),
    ):
        thumb = (hand[0] + thumb_up * 6, hand[1] - radius + 4)
        p.mitten(hand, radius, thumb, GLOVE, 4)
        p.disc((hand[0] - 6, hand[1] - 8), 7, GLOVE_HI, 0)
        dx, dy = elbow[0] - hand[0], elbow[1] - hand[1]
        length = math.hypot(dx, dy) or 1.0
        cuff = (hand[0] + dx / length * 8, hand[1] + dy / length * 8)
        outer = (hand[0] + dx / length * 20, hand[1] + dy / length * 20)
        p.capsule(outer, cuff, 8, COAT, 0)


def _draw_pistol(p: Painter, rear: tuple[float, float], angle: float, length: float) -> None:
    axis, down = _axis(angle)
    # Grip overlaps the barrel. One gray barrel gives metal_mask a single axis.
    # Stay inside the mitten. A longer grip is cut off by the glove and left as a floating block.
    p.poly(_box(_at(rear, angle, -2, 6), down, 34, 10), WOOD, 3)
    p.poly(_box(_at(rear, angle, 4, 12), down, 30, 6), WOOD_DK, 0)
    p.poly(_box(rear, axis, length, 9), STEEL, 3)
    p.poly(_box(_at(rear, angle, 6, -5), axis, length * 0.7, 3), STEEL_HI, 0)
    p.poly(_box(_at(rear, angle, length - 14, 0), axis, 14, 11), STEEL_DK, 3)


def _draw_spine(p: Painter, rear: tuple[float, float], angle: float, length: float) -> None:
    """A thin barrel on top of the mittens keeps the metal one connected piece."""
    axis, _down = _axis(angle)
    p.poly(_box(_at(rear, angle, -2, 0), axis, length + 4, 4), STEEL, 2)
    p.poly(_box(_at(rear, angle, 8, -2), axis, length * 0.55, 1.5), STEEL_HI, 0)


def _bleed(im: Image.Image, passes: int = 2) -> None:
    px = im.load()
    w, h = im.size
    for _ in range(passes):
        updates = []
        for y in range(h):
            for x in range(w):
                if px[x, y][3] != 0:
                    continue
                r = g = b = n = 0
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    xx, yy = x + dx, y + dy
                    if 0 <= xx < w and 0 <= yy < h and px[xx, yy][3] > 20:
                        pr, pg, pb, _pa = px[xx, yy]
                        r += pr
                        g += pg
                        b += pb
                        n += 1
                if n:
                    updates.append((x, y, r // n, g // n, b // n))
        for x, y, r, g, b in updates:
            px[x, y] = (r, g, b, 0)


def _crop(im: Image.Image) -> Image.Image:
    bbox = im.getchannel("A").getbbox()
    if bbox is None:
        raise SystemExit("defender drew nothing")
    pad = 2
    half = max(CX - bbox[0], bbox[2] - CX) + pad
    out = Image.new("RGBA", (half * 2, HEIGHT), (0, 0, 0, 0))
    out.paste(im, (half - CX, 0), im)
    _bleed(out, 2)
    return out


def draw_pose(pose: dict) -> Image.Image:
    p = Painter()
    _draw_body(p, pose)
    _rear, grip, front = _hands(pose)
    rear = (CX + pose["rear"][0], pose["rear"][1])
    _draw_arms(p, pose, grip, front)
    _draw_pistol(p, rear, pose["angle"], pose["length"])
    _draw_hands(p, pose, grip, front)
    _draw_spine(p, rear, pose["angle"], pose["length"])
    return _crop(p.im)


POSES = [
    {
        "name": "idle",
        "rear": (-36, 254),
        "angle": 9.0,
        "length": 104,
        "sway": 0,
        "boots": [(-46, 0), (38, 0)],
        "shoulder_l": (CX - 52, 200),
        "shoulder_r": (CX + 48, 196),
        "elbow_l": (CX - 82, 252),
        "elbow_r": (CX + 86, 246),
        "front_along": 0.70,
    },
    {
        "name": "walk_a",
        "rear": (-30, 250),
        "angle": 11.0,
        "length": 104,
        "sway": -22,
        "boots": [(-78, 32), (54, 0)],
        "shoulder_l": (CX - 54, 198),
        "shoulder_r": (CX + 50, 194),
        "elbow_l": (CX - 86, 246),
        "elbow_r": (CX + 88, 250),
        "front_along": 0.68,
    },
    {
        "name": "walk_b",
        "rear": (-32, 258),
        "angle": 7.0,
        "length": 104,
        "sway": 20,
        "boots": [(-44, 0), (82, 34)],
        "shoulder_l": (CX - 50, 204),
        "shoulder_r": (CX + 46, 202),
        "elbow_l": (CX - 80, 258),
        "elbow_r": (CX + 90, 252),
        "front_along": 0.66,
    },
    {
        "name": "shoot",
        "rear": (50, 290),
        "angle": 21.5,
        "length": 132,
        "sway": 4,
        "boots": [(-76, 0), (50, 0)],
        "shoulder_l": (CX - 36, 208),
        "shoulder_r": (CX + 58, 204),
        "elbow_l": (CX - 8, 268),
        "elbow_r": (CX + 108, 286),
        "front_along": 0.58,
    },
]


def _smooth(edge0: float, edge1: float, x: float) -> float:
    t = max(0.0, min(1.0, (x - edge0) / (edge1 - edge0))) if edge1 != edge0 else 0.0
    return t * t * (3.0 - 2.0 * t)


def orange_amount(r: int, g: int, b: int) -> float:
    """Same mask as shaders/coat.gdshader. Above ~0.2 the pixel is recolored."""
    rr, gg, bb = r / 255.0, g / 255.0, b / 255.0
    sat = max(rr, gg, bb) - min(rr, gg, bb)
    luma = 0.30 * rr + 0.55 * gg + 0.15 * bb
    amount = _smooth(0.10, 0.26, sat)
    amount *= _smooth(0.38, 0.58, rr)
    amount *= _smooth(0.06, 0.16, rr - gg)
    amount *= _smooth(0.18, 0.36, rr - bb)
    amount *= 1.0 - _smooth(0.58, 0.78, gg)
    amount *= 1.0 - _smooth(0.34, 0.52, bb)
    amount *= _smooth(0.18, 0.36, luma)
    return amount


def _components(im: Image.Image, pred) -> list[list[tuple[int, int]]]:
    w, h = im.size
    px = im.load()
    seen: set[tuple[int, int]] = set()
    out = []
    for y in range(h):
        for x in range(w):
            if (x, y) in seen or not pred(px[x, y]):
                continue
            stack = [(x, y)]
            seen.add((x, y))
            comp = [(x, y)]
            while stack:
                cx, cy = stack.pop()
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    n = (cx + dx, cy + dy)
                    if n in seen or not (0 <= n[0] < w and 0 <= n[1] < h):
                        continue
                    if not pred(px[n]):
                        continue
                    seen.add(n)
                    stack.append(n)
                    comp.append(n)
            out.append(comp)
    out.sort(key=len, reverse=True)
    return out


def check_frame(name: str, im: Image.Image) -> list[str]:
    import make_guns as guns

    errors = []
    if im.height != HEIGHT:
        errors.append(f"{name} height {im.height}")
    px = im.load()
    partial = 0
    opaque = 0
    for y in range(im.height):
        for x in range(im.width):
            a = px[x, y][3]
            if a not in (0, 255):
                partial += 1
            if a == 255:
                opaque += 1
    if partial:
        errors.append(f"{name} has {partial} partial-alpha pixels")
    comps = _components(im, lambda c: c[3] == 255)
    if len(comps) != 1:
        errors.append(f"{name} has {len(comps)} pieces, largest {len(comps[0]) if comps else 0}")
    bottom = [x for x in range(im.width) if px[x, im.height - 1][3] == 255]
    if not bottom:
        errors.append(f"{name} feet do not reach the last row")
    else:
        # Planted soles should be a solid run, not a fringe speck.
        if max(bottom) - min(bottom) < 18:
            errors.append(f"{name} ground contact is only {max(bottom) - min(bottom)}px")
    head_tint = 0
    coat_tint = 0
    # The collar is orange on purpose. Only the hat and the face, above it, must stay put.
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a != 255:
                continue
            if orange_amount(r, g, b) > 0.25:
                if y < 100:
                    head_tint += 1
                else:
                    coat_tint += 1
    if head_tint:
        errors.append(f"{name} tints {head_tint} hat or face pixels")
    if coat_tint < 4000:
        errors.append(f"{name} coat tint covers only {coat_tint} pixels")
    metal = guns.metal_mask(im)
    hands = guns.hand_pixels(im)
    if len(metal) < 400:
        errors.append(f"{name} pistol metal is {len(metal)}px")
    if len(hands) < 400:
        errors.append(f"{name} gloves are {len(hands)}px")
    else:
        # Both mittens have to survive. One blob means a hand will not be restored.
        glove_comps = []
        seen: set[tuple[int, int]] = set()
        for start in hands:
            if start in seen:
                continue
            stack = [start]
            seen.add(start)
            comp = [start]
            while stack:
                x, y = stack.pop()
                for dy in range(-2, 3):
                    for dx in range(-2, 3):
                        n = (x + dx, y + dy)
                        if n in hands and n not in seen:
                            seen.add(n)
                            stack.append(n)
                            comp.append(n)
            glove_comps.append(comp)
        glove_comps.sort(key=len, reverse=True)
        big = [c for c in glove_comps if len(c) > 200]
        if len(big) < 2:
            errors.append(f"{name} has {len(big)} glove masses, wanted both hands")
    center = im.width / 2
    # The head is the dark hat. Its center should sit on the pivot.
    xs = [x for y in range(8, 80) for x in range(im.width) if px[x, y][3] == 255 and px[x, y][0] < 90]
    if xs:
        hat_cx = (min(xs) + max(xs)) / 2
        if abs(hat_cx - center) > 28:
            errors.append(f"{name} hat center is {hat_cx - center:.0f}px off the pivot")
    return errors


def preview(frames: dict[str, Image.Image], dest: Path) -> None:
    """Contact sheet on black, plus gameplay scale and the four coat colors."""
    scale = 112.0 / HEIGHT
    cell_w = max(im.width for im in frames.values())
    poses = [frames[p["name"]] for p in POSES]
    sheet_h = HEIGHT + 140 + 160
    sheet = Image.new("RGBA", (cell_w * 4 + 40, sheet_h), (12, 16, 32, 255))
    draw = ImageDraw.Draw(sheet)
    for i, im in enumerate(poses):
        x = 10 + i * cell_w + (cell_w - im.width) // 2
        sheet.alpha_composite(im, (x, 8))
        small = im.resize((max(1, int(im.width * scale)), 112), Image.Resampling.BOX)
        sx = 10 + i * cell_w + (cell_w - small.width) // 2
        gy = HEIGHT + 24
        draw.rectangle((sx - 4, gy + 112 - 2, sx + small.width + 4, gy + 118), fill=(92, 58, 40, 255))
        sheet.alpha_composite(small, (sx, gy))
    # Four coats from the idle frame, gameplay size, standing on one rail.
    idle = frames["idle"]
    coats = [(None, "orange"), ((0x1A, 0x4F, 0xA8), "blue"), ((0x1B, 0x7A, 0x3A), "green"), ((0x6E, 0x2E, 0x9A), "purple")]
    for i, (target, _label) in enumerate(coats):
        dyed = idle if target is None else _recolor(idle, target)
        small = dyed.resize((max(1, int(dyed.width * scale)), 112), Image.Resampling.BOX)
        sx = 30 + i * 140
        gy = HEIGHT + 24 + 130
        draw.rectangle((sx - 8, gy + 112 - 2, sx + small.width + 8, gy + 118), fill=(92, 58, 40, 255))
        sheet.alpha_composite(small, (sx, gy))
    dest.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(dest)


def _recolor(im: Image.Image, target: tuple[int, int, int]) -> Image.Image:
    out = im.copy()
    px = out.load()
    tr, tg, tb = (c / 255.0 for c in target)
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            amount = orange_amount(r, g, b)
            if amount < 0.02 or a == 0:
                continue
            rr, gg, bb = r / 255.0, g / 255.0, b / 255.0
            shade = 0.22 * rr + 0.68 * gg + 0.10 * bb
            gain = 0.30 + shade * 1.55
            dr, dg, db = tr * gain, tg * gain, tb * gain
            px[x, y] = (
                max(0, min(255, int((rr + (dr - rr) * amount) * 255))),
                max(0, min(255, int((gg + (dg - gg) * amount) * 255))),
                max(0, min(255, int((bb + (db - bb) * amount) * 255))),
                a,
            )
    return out


def build_base() -> dict[str, Image.Image]:
    frames = {}
    errors = []
    for pose in POSES:
        im = draw_pose(pose)
        frames[pose["name"]] = im
        rear = (im.width / 2 + pose["rear"][0], pose["rear"][1])
        tip = _at(rear, pose["angle"], pose["length"], 0)
        print(
            f"player_{pose['name']} {im.size} tip_off=({tip[0] - im.width / 2:.0f},{tip[1]:.0f})"
        )
        errors.extend(check_frame(pose["name"], im))
    if errors:
        for line in errors:
            print("QA", line)
        raise SystemExit(f"{len(errors)} defender checks failed")
    for pose in POSES:
        dest = ART / f"player_{pose['name']}.png"
        frames[pose["name"]].save(dest, "PNG")
    return frames


def rebuild_guns() -> None:
    tools = Path(__file__).resolve().parent
    for script in ("make_guns.py", "make_tesla_gun.py", "make_batch_guns.py", "make_batch2_guns.py"):
        print(f"--- {script}")
        subprocess.run([sys.executable, str(tools / script)], check=True)


def main() -> None:
    # The duo sheets replaced the single warden body. Running this file
    # rebuilds those sheets instead of painting the old coat again.
    import runpy
    runpy.run_path(str(Path(__file__).resolve().with_name("make_duo.py")), run_name="__main__")


if __name__ == "__main__":
    main()
