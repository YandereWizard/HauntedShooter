#!/usr/bin/env python3
"""Draw the duo defender skins and the shared animation sheet.

P1 is the muscular pistol guard. P2 is the rust-coated gunner. P3 and P4 are
palette variants of those two bodies. Every skin uses the same frame grid
(idle, walk, aim, shoot, eight reload frames) so a new skin is a sheet plus a
catalog entry.

Weapons are separate sprites. The shared clip data stores the grip point and
the gun angle of every frame; hands and magazines hang off that transform.
Pixels are fully opaque or empty, then bled so the linear filter does not fringe.

The body canvas is 514px tall and the feet sit on the last row. The torso
stays on the cell center, which is the sprite pivot.
"""
from __future__ import annotations

import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets" / "art" / "characters"
SKINS = ART / "skins"
WEAPONS = ROOT / "assets" / "art" / "weapons"
DATA = ROOT / "assets" / "data"
SHOTS = ROOT / "docs" / "screenshots"

HEIGHT = 514
CX = 900
CANVAS = (1800, HEIGHT)
SOLE = HEIGHT - 1

INK = (14, 8, 16, 255)
RIM = (232, 214, 255, 255)

# Gun-local offsets shared by every skin. +x is the barrel, +y is gun-down.
# `support` is the fore hand on a two-handed gun. `dual` is the second pistol.
# On the compact pistol's slide, and still on a long gun's receiver.
SUPPORT = (46, -2)
# Second pistol: left of the primary grip and a little higher, so each
# arm reaches its own gun instead of crossing the chest.
DUAL = (-58, -16)


def _cos_sin(angle: float) -> tuple[float, float]:
    rad = math.radians(angle)
    return math.cos(rad), math.sin(rad)


def _rot(x: float, y: float, angle: float) -> tuple[float, float]:
    c, s = _cos_sin(angle)
    return (x * c - y * s, x * s + y * c)


def _add(a: tuple[float, float], b: tuple[float, float]) -> tuple[float, float]:
    return (a[0] + b[0], a[1] + b[1])


def _hand(origin: tuple[float, float], angle: float, local: tuple[float, float]) -> tuple[float, float]:
    return _add(origin, _rot(local[0], local[1], angle))


# name, grip origin on the draw canvas, angle, mag drop in screen pixels, torso shift, legs
def _pose(name: str, ox: float, oy: float, angle: float, sep: float, shift: tuple[float, float], legs: str) -> dict:
    return {
        "name": name,
        "origin": (CX + ox, oy),
        "angle": angle,
        "mag_sep": sep,
        "shift": shift,
        "legs": legs,
    }


# Reload ends on the exact aim pose so the last frame snaps to ready.
_AIM = _pose("aim", 136, 256, 18.0, 0, (0, 0), "brace")
POSES = [
    _pose("idle", 128, 246, 6.0, 0, (0, 0), "idle"),
    _pose("walk_a", 132, 242, 8.0, 0, (6, -6), "walk_a"),
    _pose("walk_b", 124, 250, 5.0, 0, (-6, 4), "walk_b"),
    _AIM,
    _pose("shoot", 122, 248, 12.0, 0, (-2, -2), "brace"),
    # Guns stay in front of the shoulders while the barrels tip down.
    # The last frame is the aim pose, copied below.
    _pose("reload_0", 132, 262, 24.0, 0, (0, 1), "brace"),
    _pose("reload_1", 126, 268, 30.0, 10, (0, 2), "brace"),
    _pose("reload_2", 120, 272, 33.0, 40, (0, 2), "brace"),
    _pose("reload_3", 116, 270, 34.0, 74, (0, 2), "brace"),
    _pose("reload_4", 124, 266, 30.0, 26, (0, 1), "brace"),
    _pose("reload_5", 130, 260, 24.0, 0, (0, 0), "brace"),
    _pose("reload_6", 134, 256, 20.0, 0, (0, 0), "brace"),
    _pose("aim_snap", _AIM["origin"][0] - CX, _AIM["origin"][1], _AIM["angle"], 0, (0, 0), "brace"),
]

CLIPS = {
    "idle": {"frames": [0], "fps": 1, "loop": True, "advance": "time"},
    "walk": {"frames": [1, 2], "fps": 8, "loop": True, "advance": "distance", "stride": 34},
    "aim": {"frames": [3], "fps": 1, "loop": True, "advance": "time"},
    "shoot": {"frames": [4], "fps": 12, "loop": False, "advance": "cooldown", "above": 0.72},
    "reload": {
        "frames": [5, 6, 7, 8, 9, 10, 11, 12],
        "fps": 8,
        "loop": False,
        "advance": "reload",
        # Holds on each drawing. The last mark is the snap back to aim.
        "marks": [0.0, 0.10, 0.22, 0.34, 0.48, 0.62, 0.76, 0.90],
        "mag_in_mark": 0.62,
    },
}


def _blank() -> np.ndarray:
    return np.zeros((HEIGHT, CANVAS[0], 4), dtype=np.uint8)


def _mask(draw_fn) -> np.ndarray:
    image = Image.new("L", CANVAS, 0)
    draw_fn(ImageDraw.Draw(image))
    return np.asarray(image) >= 128


def _poly(pts: list[tuple[float, float]]) -> np.ndarray:
    return _mask(lambda d: d.polygon(pts, fill=255))


def _ellipse(box: tuple[float, float, float, float]) -> np.ndarray:
    return _mask(lambda d: d.ellipse(box, fill=255))


def _disc(c: tuple[float, float], r: float) -> np.ndarray:
    return _ellipse((c[0] - r, c[1] - r, c[0] + r, c[1] + r))


def _capsule(a: tuple[float, float], b: tuple[float, float], radius: float) -> np.ndarray:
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

    return _mask(draw)


def _or_mask(*masks: np.ndarray) -> np.ndarray:
    out = masks[0].copy()
    for mask in masks[1:]:
        out |= mask
    return out


def _paint(dest: np.ndarray, mask: np.ndarray, color: tuple[int, int, int, int]) -> None:
    dest[mask, 0] = color[0]
    dest[mask, 1] = color[1]
    dest[mask, 2] = color[2]
    dest[mask, 3] = 255


def _shade(dest: np.ndarray, mask: np.ndarray, base: tuple[int, int, int, int], shadow: tuple[int, int, int, int], hi: tuple[int, int, int, int]) -> None:
    ys, xs = np.nonzero(mask)
    if xs.size == 0:
        return
    cx = float(xs.mean())
    cy = float(ys.mean())
    score = (cx - xs) * 0.62 + (cy - ys) * 0.95
    scale = float(np.percentile(np.abs(score), 88)) + 1.0
    lit = score / scale
    rgb = np.empty((xs.size, 3), dtype=np.uint8)
    rgb[:] = base[:3]
    rgb[lit < -0.06] = shadow[:3]
    deep = tuple(max(0, int(channel * 0.62)) for channel in shadow[:3])
    rgb[lit < -0.46] = deep
    rgb[lit > 0.26] = hi[:3]
    dest[ys, xs, 0] = rgb[:, 0]
    dest[ys, xs, 1] = rgb[:, 1]
    dest[ys, xs, 2] = rgb[:, 2]
    dest[ys, xs, 3] = 255


def _outline_and_rim(dest: np.ndarray, bands: int = 4) -> None:
    alpha = dest[:, :, 3] > 0
    eroded = alpha.copy()
    for _ in range(2):
        nxt = eroded.copy()
        nxt[1:, :] &= eroded[:-1, :]
        nxt[:-1, :] &= eroded[1:, :]
        nxt[:, 1:] &= eroded[:, :-1]
        nxt[:, :-1] &= eroded[:, 1:]
        eroded = nxt
    edge = alpha & ~eroded
    dest[edge, 0] = INK[0]
    dest[edge, 1] = INK[1]
    dest[edge, 2] = INK[2]
    # Moon rim on the upper-left silhouette. Wide enough to survive the downscale.
    band = alpha.copy()
    core = alpha.copy()
    for _ in range(bands):
        nxt = core.copy()
        nxt[1:, :] &= core[:-1, :]
        nxt[:-1, :] &= core[1:, :]
        nxt[:, 1:] &= core[:, :-1]
        nxt[:, :-1] &= core[:, 1:]
        core = nxt
    band &= ~core
    clear = np.ones_like(alpha)
    clear[bands:, bands:] = ~alpha[:-bands, :-bands]
    rim = band & clear
    # Warm rim on the lower-right, where the porch light hits. Moon rim wins overlaps.
    warm_clear = np.ones_like(alpha)
    warm_clear[:-bands, :-bands] = ~alpha[bands:, bands:]
    warm = band & warm_clear & ~rim
    dest[warm, 0] = 255
    dest[warm, 1] = 150
    dest[warm, 2] = 78
    dest[rim, 0] = RIM[0]
    dest[rim, 1] = RIM[1]
    dest[rim, 2] = RIM[2]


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


def _to_image(dest: np.ndarray) -> Image.Image:
    dest = dest.copy()
    partial = (dest[:, :, 3] > 0) & (dest[:, :, 3] < 255)
    dest[partial, 3] = 255
    return Image.fromarray(np.ascontiguousarray(dest), "RGBA").copy()


def _elbow(shoulder: tuple[float, float], hand: tuple[float, float], l1: float, l2: float) -> tuple[float, float]:
    dx = hand[0] - shoulder[0]
    dy = hand[1] - shoulder[1]
    dist = math.hypot(dx, dy) or 1.0
    reach = l1 + l2
    if dist > reach - 1.0:
        scale = (dist + 1.2) / reach
        l1 *= scale
        l2 *= scale
        dist = l1 + l2 - 0.5
    a = (l1 * l1 - l2 * l2 + dist * dist) / (2 * dist)
    h = math.sqrt(max(l1 * l1 - a * a, 0.0))
    ux, uy = dx / dist, dy / dist
    px, py = -uy, ux
    mid = (shoulder[0] + ux * a, shoulder[1] + uy * a)
    e1 = (mid[0] + px * h, mid[1] + py * h)
    e2 = (mid[0] - px * h, mid[1] - py * h)
    # Sag the elbow. The high solution folded both arms across the chest.
    return e1 if e1[1] >= e2[1] else e2


def _wrist(elbow: tuple[float, float], hand: tuple[float, float], pull: float) -> tuple[float, float]:
    dx, dy = hand[0] - elbow[0], hand[1] - elbow[1]
    length = math.hypot(dx, dy) or 1.0
    return (hand[0] - dx / length * pull, hand[1] - dy / length * pull)


def _boot(cx: float, sole: float, height: float) -> list[tuple[float, float]]:
    top = sole - height
    half = 14 if height > 80 else 15
    return [
        (cx - half, top),
        (cx + half - 2, top + 3),
        (cx + half, sole - 20),
        (cx + half + 16, sole - 16),
        (cx + half + 18, sole - 5),
        (cx + half + 12, sole),
        (cx - half - 2, sole),
        (cx - half - 4, sole - 6),
        (cx - half, sole - 22),
    ]


def _draw_legs(dest: np.ndarray, palette: dict, pose: dict, hips: tuple[float, float], boot_h: float, thigh: tuple[int, int, int, int] | None) -> None:
    # Callers already place the hips with the pose shift.
    hip_y = hips[1]
    specs = {
        "idle": ((-34, -8, 0), (30, 6, 0)),
        "brace": ((-46, -16, 0), (36, 18, 0)),
        "walk_a": ((-18, -78, 0), (22, 70, 30)),
        "walk_b": ((-22, -72, 30), (18, 76, 0)),
    }[pose["legs"]]
    order = [0, 1] if pose["legs"] != "walk_b" else [1, 0]
    for index in order:
        hip_x, foot_x, lift = specs[index]
        hip = (hips[0] + hip_x, hip_y)
        sole = SOLE - lift
        knee = (hip[0] + foot_x * 0.35, hip_y + 78 - lift * 0.15)
        ankle = (hip[0] + foot_x, sole - 30)
        upper = palette["pants"]
        # One mask per limb so the highlight does not break into balls at the knee.
        if thigh is None:
            limb = _or_mask(_capsule(hip, knee, 24), _capsule(knee, ankle, 20), _disc(knee, 22))
            _shade(dest, limb, upper, palette["pants_s"], palette["pants_h"])
        else:
            _shade(dest, _or_mask(_capsule(hip, knee, 17), _disc(knee, 16)), upper, palette["pants_s"], palette["pants_h"])
            _shade(dest, _capsule(knee, ankle, 15), thigh, palette["skin_s"], palette["skin_h"])
        boot = _boot(ankle[0], sole, boot_h)
        _shade(dest, _poly(boot), palette["boot"], palette["boot_s"], palette["boot_h"])
        top = sole - boot_h
        _paint(dest, _poly([(ankle[0] - 16, top), (ankle[0] + 16, top), (ankle[0] + 15, top + 8), (ankle[0] - 15, top + 8)]), palette["boot_h"])
        _paint(dest, _poly([(boot[-4][0], sole - 7), (boot[4][0], sole - 7), (boot[5][0], sole), (boot[6][0], sole)]), palette["boot_s"])


def _span(shoulder: tuple[float, float], hand: tuple[float, float]) -> tuple[float, float]:
    """Bone lengths just past the reach, so the arm stays nearly straight."""
    dist = math.hypot(hand[0] - shoulder[0], hand[1] - shoulder[1]) or 1.0
    return (dist * 0.56, dist * 0.50)


def _draw_arm(dest: np.ndarray, shoulder: tuple[float, float], hand: tuple[float, float], palette: dict, radius: float, lengths: tuple[float, float]) -> tuple[tuple[float, float], tuple[float, float]]:
    elbow = _elbow(shoulder, hand, lengths[0], lengths[1])
    wrist = _wrist(elbow, hand, 16)
    # Shade the whole arm at once. Separate capsules were reading as sausage links.
    limb = _or_mask(
        _capsule(shoulder, elbow, radius),
        _capsule(elbow, wrist, radius - 1),
        _disc(shoulder, radius + 2),
        _disc(elbow, radius),
    )
    _shade(dest, limb, palette["sleeve"], palette["sleeve_s"], palette["sleeve_h"])
    return elbow, wrist


def _draw_hand(dest: np.ndarray, center: tuple[float, float], angle: float, palette: dict, radius: float, fingerless: bool) -> None:
    _shade(dest, _disc(center, radius), palette["glove"], palette["glove_s"], palette["glove_h"])
    direction = _rot(1, 0, angle)
    side = _rot(0, 1, angle)
    for offset in (-0.55, 0.0, 0.55):
        tip = (
            center[0] + direction[0] * (radius * 0.85) + side[0] * offset * radius,
            center[1] + direction[1] * (radius * 0.85) + side[1] * offset * radius,
        )
        if fingerless:
            _paint(dest, _disc(tip, radius * 0.38), palette["skin"])
            _paint(dest, _disc((tip[0] + direction[0] * 3, tip[1] + direction[1] * 3), 2.4), palette["nail"])
        else:
            _paint(dest, _disc(tip, radius * 0.34), palette["nail"])


def _face_p1(dest: np.ndarray, c: tuple[float, float], palette: dict) -> None:
    # Short twists sit on the scalp and overlap the skull.
    for i, (dx, dy, r) in enumerate(((-30, -46, 12), (-10, -54, 13), (12, -52, 13), (32, -44, 11), (-22, -38, 9), (22, -36, 9))):
        center = (c[0] + dx, c[1] + dy)
        _shade(dest, _disc(center, r), palette["hair"], palette["hair_s"], palette["hair_h"])
    # Worried brows, inner ends up. Wide eyes, pupils low and toward the hill.
    _paint(dest, _capsule((c[0] - 34, c[1] - 10), (c[0] - 8, c[1] - 20), 3.4), palette["hair"])
    _paint(dest, _capsule((c[0] + 10, c[1] - 20), (c[0] + 36, c[1] - 8), 3.4), palette["hair"])
    for ex, ey, px, py in ((-16, 2, 4, 3), (16, 0, 5, 3)):
        eye = (c[0] + ex, c[1] + ey)
        _paint(dest, _ellipse((eye[0] - 11, eye[1] - 8, eye[0] + 11, eye[1] + 8)), (244, 240, 236, 255))
        _paint(dest, _disc((eye[0] + px, eye[1] + py), 4.2), (16, 10, 14, 255))
        _paint(dest, _disc((eye[0] + px - 2, eye[1] + py - 2), 1.6), (255, 250, 245, 255))
    _paint(dest, _poly([(c[0] + 4, c[1] + 8), (c[0] + 16, c[1] + 10), (c[0] + 12, c[1] + 22), (c[0] + 2, c[1] + 18)]), palette["skin_s"])
    _paint(dest, _capsule((c[0] - 10, c[1] + 30), (c[0] + 14, c[1] + 36), 2.6), (48, 26, 28, 255))
    # Sweat on the temple, touching the skin.
    _paint(dest, _ellipse((c[0] - 36, c[1] - 4, c[0] - 28, c[1] + 12)), (214, 230, 242, 255))
    _paint(dest, _disc((c[0] + 40, c[1] + 8), 8), palette["skin"])


def _face_p2(dest: np.ndarray, c: tuple[float, float], palette: dict) -> None:
    # Face first, then one black mass over it: rounded crown, a straight
    # blunt fringe, and long side locks. A bright crown was reading as a cap.
    _shade(dest, _ellipse((c[0] - 40, c[1] - 46, c[0] + 42, c[1] + 50)), palette["skin"], palette["skin_s"], palette["skin_h"])
    crown = _ellipse((c[0] - 50, c[1] - 84, c[0] + 52, c[1] - 22))
    bangs = _poly([
        (c[0] - 44, c[1] - 48), (c[0] + 46, c[1] - 50),
        (c[0] + 42, c[1] - 18), (c[0] - 42, c[1] - 16),
    ])
    left = _poly([
        (c[0] - 44, c[1] - 28), (c[0] - 18, c[1] - 16), (c[0] - 22, c[1] + 92),
        (c[0] - 56, c[1] + 100), (c[0] - 62, c[1] - 8),
    ])
    right = _poly([
        (c[0] + 18, c[1] - 16), (c[0] + 44, c[1] - 26), (c[0] + 62, c[1] - 6),
        (c[0] + 52, c[1] + 98), (c[0] + 24, c[1] + 86),
    ])
    _shade(dest, _or_mask(crown, bangs, left, right), palette["hair"], palette["hair_s"], (28, 22, 32, 255))
    # One brow arched, the other lazy. Half-lidded eyes and a smirk.
    _paint(dest, _capsule((c[0] - 32, c[1] - 2), (c[0] - 8, c[1] - 1), 2.6), palette["hair"])
    _paint(dest, _capsule((c[0] + 8, c[1] - 12), (c[0] + 22, c[1] - 4), 2.8), palette["hair"])
    _paint(dest, _capsule((c[0] + 20, c[1] - 4), (c[0] + 34, c[1] + 1), 2.4), palette["hair"])
    for ex in (-16, 15):
        eye = (c[0] + ex, c[1] + 12)
        _paint(dest, _ellipse((eye[0] - 10, eye[1] - 6, eye[0] + 10, eye[1] + 6)), (244, 236, 236, 255))
        _paint(dest, _ellipse((eye[0] - 11, eye[1] - 8, eye[0] + 11, eye[1] + 3)), palette["skin"])
        _paint(dest, _disc((eye[0] + 2, eye[1] + 2), 3.4), (20, 12, 18, 255))
    # Closed smirk, higher on the viewer's right. Not an open mouth.
    _paint(dest, _capsule((c[0] - 10, c[1] + 32), (c[0] + 8, c[1] + 30), 2.6), palette["lip"])
    _paint(dest, _capsule((c[0] + 6, c[1] + 30), (c[0] + 16, c[1] + 24), 2.2), palette["lip"])


def _chain(dest: np.ndarray, start: tuple[float, float], palette: dict) -> None:
    # Links overlap each other and the first link sits on the belt.
    point = start
    for _i in range(5):
        _shade(dest, _ellipse((point[0] - 5, point[1] - 5, point[0] + 5, point[1] + 5)), palette["chain"], palette["chain_s"], palette["chain_h"])
        _paint(dest, _disc(point, 1.7), palette["chain_s"])
        point = (point[0] - 7, point[1] + 4)


def draw_body(style: str, palette: dict, pose: dict) -> tuple[np.ndarray, np.ndarray, tuple[float, float], tuple[float, float]]:
    """Return body, hands, grip, and the off hand used by this style."""
    dest = _blank()
    hands = _blank()
    shift = pose["shift"]
    origin = (pose["origin"][0] + shift[0], pose["origin"][1] + shift[1])
    angle = pose["angle"]
    # P1's second hand holds the other pistol. P2's second hand is the foregrip.
    off_local = DUAL if style == "p1" else SUPPORT
    grip = origin
    off = _hand(origin, angle, off_local)
    if style == "p1":
        _draw_p1(dest, palette, pose, grip, off)
        _draw_hand(hands, grip, angle, palette, 14, True)
        _draw_hand(hands, off, angle, palette, 13, True)
    else:
        _draw_p2(dest, palette, pose, grip, off)
        _draw_hand(hands, grip, angle, palette, 13, False)
        _draw_hand(hands, off, angle, palette, 10, False)
    _outline_and_rim(dest)
    _outline_and_rim(hands)
    return dest, hands, grip, off


def _draw_p1(dest: np.ndarray, palette: dict, pose: dict, grip: tuple[float, float], off: tuple[float, float]) -> None:
    shift = pose["shift"]
    hx = CX + shift[0]
    hy = shift[1]
    _draw_legs(dest, palette, pose, (hx, 318 + hy), 58, None)
    torso = [
        (hx - 78, 176 + hy),
        (hx + 74, 172 + hy),
        (hx + 58, 250 + hy),
        (hx + 40, 312 + hy),
        (hx - 36, 318 + hy),
        (hx - 62, 250 + hy),
    ]
    _shade(dest, _poly(torso), palette["tank"], palette["tank_s"], palette["tank_h"])
    _paint(dest, _poly([(hx - 70, 188 + hy), (hx + 66, 184 + hy), (hx + 60, 210 + hy), (hx - 64, 214 + hy)]), palette["tank_h"])
    _paint(dest, _poly([(hx - 28, 300 + hy), (hx + 24, 296 + hy), (hx + 30, 316 + hy), (hx - 24, 318 + hy)]), palette["belt"])
    _paint(dest, _ellipse((hx + 18, 300 + hy, hx + 32, 314 + hy)), palette["buckle"])
    # Cargo pocket on the near thigh.
    _paint(dest, _poly([(hx + 18, 360 + hy), (hx + 46, 364 + hy), (hx + 44, 392 + hy), (hx + 16, 388 + hy)]), palette["pants_s"])
    _paint(dest, _capsule((hx + 18, 360 + hy), (hx + 46, 364 + hy), 2.0), palette["pants_h"])
    neck = (hx + 2, 168 + hy)
    _shade(dest, _capsule((hx, 150 + hy), (hx, 188 + hy), 16), palette["skin"], palette["skin_s"], palette["skin_h"])
    head = (hx + 2, 112 + hy)
    _shade(dest, _ellipse((head[0] - 46, head[1] - 50, head[0] + 48, head[1] + 52)), palette["skin"], palette["skin_s"], palette["skin_h"])
    _face_p1(dest, head, palette)
    # Dog tags overlap the chest.
    _paint(dest, _capsule((hx - 6, 168 + hy), (hx + 4, 206 + hy), 2.2), palette["chain_s"])
    _shade(dest, _ellipse((hx - 18, 198 + hy, hx - 2, 228 + hy)), palette["tag"], palette["chain_s"], palette["chain_h"])
    _shade(dest, _ellipse((hx - 2, 202 + hy, hx + 16, 234 + hy)), palette["tag"], palette["chain_s"], palette["chain_h"])
    _chain(dest, (hx - 30, 312 + hy), palette)
    shoulder_a = (hx + 48, 188 + hy)
    shoulder_b = (hx - 36, 196 + hy)
    # Far shoulder takes the higher pistol, near shoulder the lower one.
    lower, upper = (grip, off) if grip[1] >= off[1] else (off, grip)
    _draw_arm(dest, shoulder_b, upper, palette, 15, _span(shoulder_b, upper))
    _draw_arm(dest, shoulder_a, lower, palette, 16, _span(shoulder_a, lower))
    # Neck again so the head cannot separate from the tank after the arms.
    _shade(dest, _capsule(neck, (hx, 196 + hy), 14), palette["skin"], palette["skin_s"], palette["skin_h"])


def _draw_p2(dest: np.ndarray, palette: dict, pose: dict, grip: tuple[float, float], off: tuple[float, float]) -> None:
    shift = pose["shift"]
    hx = CX + shift[0]
    hy = shift[1]
    # Two hanging panels, open in front, so the coat does not collapse into a skirt.
    left_panel = [
        (hx - 46, 166 + hy), (hx - 8, 178 + hy), (hx - 16, 280 + hy),
        (hx - 58, 470 + hy), (hx - 96, 448 + hy), (hx - 88, 230 + hy),
    ]
    right_panel = [
        (hx + 8, 176 + hy), (hx + 50, 164 + hy), (hx + 92, 236 + hy),
        (hx + 78, 468 + hy), (hx + 42, 448 + hy), (hx + 18, 286 + hy),
    ]
    _shade(dest, _or_mask(_poly(left_panel), _poly(right_panel)), palette["coat"], palette["coat_s"], palette["coat_h"])
    _paint(dest, _poly([(hx - 90, 236 + hy), (hx - 74, 228 + hy), (hx - 64, 430 + hy), (hx - 84, 440 + hy)]), palette["coat_h"])
    _paint(dest, _poly([(hx + 70, 230 + hy), (hx + 88, 248 + hy), (hx + 74, 440 + hy), (hx + 54, 420 + hy)]), palette["coat_s"])
    _draw_legs(dest, palette, pose, (hx, 330 + hy), 108, palette["skin"])
    _shade(dest, _poly([(hx - 34, 300 + hy), (hx + 32, 296 + hy), (hx + 34, 356 + hy), (hx - 32, 360 + hy)]), palette["shorts"], palette["shorts_s"], palette["shorts_h"])
    _shade(dest, _poly([(hx - 32, 176 + hy), (hx + 30, 172 + hy), (hx + 28, 308 + hy), (hx - 30, 312 + hy)]), palette["corset"], palette["corset_s"], palette["corset_h"])
    for x in (-16, 0, 16):
        _paint(dest, _capsule((hx + x, 188 + hy), (hx + x, 300 + hy), 1.6), palette["lace"])
    for y in (210, 246, 282):
        _paint(dest, _capsule((hx - 26, y + hy), (hx + 24, y + hy), 1.4), palette["lace"])
    _paint(dest, _poly([(hx - 30, 292 + hy), (hx + 28, 288 + hy), (hx + 32, 310 + hy), (hx - 28, 314 + hy)]), palette["belt"])
    _paint(dest, _ellipse((hx + 8, 292 + hy, hx + 24, 310 + hy)), palette["buckle"])
    head = (hx, 118 + hy)
    _shade(dest, _capsule((hx, 156 + hy), (hx, 188 + hy), 12), palette["skin"], palette["skin_s"], palette["skin_h"])
    _shade(dest, _ellipse((head[0] - 40, head[1] - 46, head[0] + 42, head[1] + 48)), palette["skin"], palette["skin_s"], palette["skin_h"])
    shoulder_a = (hx + 36, 186 + hy)
    shoulder_b = (hx - 34, 192 + hy)
    lower, upper = (grip, off) if grip[1] >= off[1] else (off, grip)
    _draw_arm(dest, shoulder_b, upper, palette, 12, _span(shoulder_b, upper))
    elbow, wrist = _draw_arm(dest, shoulder_a, lower, palette, 13, _span(shoulder_a, lower))
    # Fishnet is a regular crosshatch on the near forearm.
    for t in (0.28, 0.48, 0.68, 0.86):
        point = (elbow[0] + (wrist[0] - elbow[0]) * t, elbow[1] + (wrist[1] - elbow[1]) * t)
        _paint(dest, _capsule((point[0] - 9, point[1] - 7), (point[0] + 9, point[1] + 7), 1.3), palette["net"])
        _paint(dest, _capsule((point[0] - 9, point[1] + 7), (point[0] + 9, point[1] - 7), 1.3), palette["net"])
    _face_p2(dest, head, palette)


P1 = {
    "skin": (118, 74, 52, 255),
    "skin_s": (74, 44, 32, 255),
    "skin_h": (176, 118, 82, 255),
    "hair": (32, 20, 24, 255),
    "hair_s": (16, 10, 14, 255),
    "hair_h": (72, 48, 56, 255),
    "tank": (242, 238, 232, 255),
    "tank_s": (186, 178, 170, 255),
    "tank_h": (255, 252, 248, 255),
    "pants": (34, 36, 46, 255),
    "pants_s": (18, 18, 26, 255),
    "pants_h": (64, 68, 82, 255),
    "boot": (22, 18, 24, 255),
    "boot_s": (10, 8, 12, 255),
    "boot_h": (58, 52, 64, 255),
    "sleeve": (118, 74, 52, 255),
    "sleeve_s": (74, 44, 32, 255),
    "sleeve_h": (176, 118, 82, 255),
    "glove": (26, 26, 32, 255),
    "glove_s": (12, 12, 16, 255),
    "glove_h": (70, 70, 80, 255),
    "nail": (90, 56, 48, 255),
    "belt": (20, 18, 24, 255),
    "buckle": (196, 186, 150, 255),
    "chain": (186, 184, 176, 255),
    "chain_s": (96, 94, 90, 255),
    "chain_h": (230, 228, 220, 255),
    "tag": (214, 210, 198, 255),
}
P1_BLUE = dict(P1)
P1_BLUE.update({
    "tank": (42, 96, 188, 255),
    "tank_s": (24, 58, 128, 255),
    "tank_h": (132, 176, 230, 255),
})

P2 = {
    "skin": (236, 214, 214, 255),
    "skin_s": (196, 162, 168, 255),
    "skin_h": (255, 238, 238, 255),
    "hair": (16, 12, 20, 255),
    "hair_s": (8, 6, 12, 255),
    "hair_h": (64, 52, 82, 255),
    "lip": (150, 58, 96, 255),
    "coat": (184, 74, 34, 255),
    "coat_s": (118, 44, 22, 255),
    "coat_h": (222, 118, 56, 255),
    "corset": (24, 16, 30, 255),
    "corset_s": (12, 8, 16, 255),
    "corset_h": (58, 44, 68, 255),
    "lace": (132, 112, 142, 255),
    "shorts": (18, 14, 22, 255),
    "shorts_s": (8, 6, 12, 255),
    "shorts_h": (48, 42, 58, 255),
    "pants": (18, 14, 22, 255),
    "pants_s": (8, 6, 12, 255),
    "pants_h": (48, 42, 58, 255),
    "boot": (14, 10, 16, 255),
    "boot_s": (6, 4, 8, 255),
    "boot_h": (52, 44, 62, 255),
    "sleeve": (236, 214, 214, 255),
    "sleeve_s": (196, 162, 168, 255),
    "sleeve_h": (255, 238, 238, 255),
    "glove": (236, 214, 214, 255),
    "glove_s": (196, 162, 168, 255),
    "glove_h": (255, 238, 238, 255),
    "nail": (48, 16, 28, 255),
    "belt": (16, 12, 18, 255),
    "buckle": (206, 196, 170, 255),
    "net": (36, 28, 44, 255),
}
P2_PURPLE = dict(P2)
P2_PURPLE.update({
    "coat": (118, 58, 168, 255),
    "coat_s": (70, 30, 112, 255),
    "coat_h": (176, 118, 216, 255),
})


def _weapon_mask(size: tuple[int, int], polys: list[list[tuple[float, float]]], pad: tuple[float, float]) -> np.ndarray:
    image = Image.new("L", size, 0)
    draw = ImageDraw.Draw(image)
    for poly in polys:
        draw.polygon([(x + pad[0], y + pad[1]) for x, y in poly], fill=255)
    return np.asarray(image) >= 128


def _raster_weapon(parts: list[tuple[list[tuple[float, float]], tuple, tuple, tuple]], pad: int = 80) -> tuple[Image.Image, tuple[float, float]]:
    xs = [p[0] for part, *_ in parts for p in part]
    ys = [p[1] for part, *_ in parts for p in part]
    min_x, max_x = min(xs) - 8, max(xs) + 8
    min_y, max_y = min(ys) - 8, max(ys) + 8
    size = (int(max_x - min_x + pad * 2), int(max_y - min_y + pad * 2))
    origin = (pad - min_x, pad - min_y)
    dest = np.zeros((size[1], size[0], 4), dtype=np.uint8)
    for poly, base, shadow, hi in parts:
        mask = _weapon_mask(size, [poly], origin)
        _shade(dest, mask, base, shadow, hi)
    _outline_and_rim(dest, 2)
    image = _to_image(dest)
    _bleed(image, 2)
    grip = (origin[0], origin[1])  # gun-local (0, 0)
    return image, grip


STEEL = ((128, 134, 146, 255), (58, 62, 74, 255), (214, 220, 230, 255))
WOOD = ((104, 64, 38, 255), (62, 36, 22, 255), (154, 102, 64, 255))
DARK = ((36, 38, 48, 255), (16, 16, 22, 255), (78, 82, 96, 255))
BRASS = ((196, 154, 64, 255), (120, 86, 28, 255), (236, 206, 120, 255))
COIL = ((64, 196, 168, 255), (20, 96, 88, 255), (186, 255, 236, 255))


def _box(x0: float, y0: float, x1: float, y1: float) -> list[tuple[float, float]]:
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def _handle() -> list[tuple[list[tuple[float, float]], tuple, tuple, tuple]]:
    """Rear block every long gun shares so both hand styles touch it."""
    return [
        (_box(-28, 4, 30, 52), WOOD[0], WOOD[1], WOOD[2]),
        (_box(-8, -62, 54, -28), DARK[0], DARK[1], DARK[2]),
        (_box(20, -36, 34, -8), DARK[0], DARK[1], DARK[2]),
    ]


def _gun_parts(kind: str) -> tuple[list, tuple[float, float], tuple[float, float]]:
    """Polygons, muzzle local, mag-well local."""
    parts: list = []
    if kind == "starter_pistol":
        # About a forearm long: slide, grip, and a trigger guard. The slide
        # still reaches the shared support point so the fore hand can rest on it.
        # Compact: grip, slide, and trigger guard, about a forearm long.
        parts = [
            (_box(-8, -14, 58, 4), STEEL[0], STEEL[1], STEEL[2]),
            (_box(48, -17, 66, 0), STEEL[0], STEEL[1], STEEL[2]),
            (_box(-14, 2, 12, 50), WOOD[0], WOOD[1], WOOD[2]),
            (_box(10, 6, 32, 12), DARK[0], DARK[1], DARK[2]),
            (_box(26, 6, 34, 28), DARK[0], DARK[1], DARK[2]),
            (_box(10, 22, 34, 28), DARK[0], DARK[1], DARK[2]),
            (_box(16, 12, 22, 22), STEEL[0], STEEL[1], STEEL[2]),
        ]
        return parts, (66, -6), (2, 18)
    parts.extend(_handle())
    if kind == "rifle":
        parts += [
            (_box(-78, -18, 40, 28), WOOD[0], WOOD[1], WOOD[2]),
            (_box(28, -16, 120, 18), STEEL[0], STEEL[1], STEEL[2]),
            (_box(108, -8, 348, 8), STEEL[0], STEEL[1], STEEL[2]),
            (_box(300, -14, 348, 14), DARK[0], DARK[1], DARK[2]),
            (_box(18, 10, 42, 58), DARK[0], DARK[1], DARK[2]),
        ]
        return parts, (348, 0), (28, 12)
    if kind == "smg":
        parts += [
            (_box(-20, -14, 150, 20), STEEL[0], STEEL[1], STEEL[2]),
            (_box(120, -8, 230, 10), STEEL[0], STEEL[1], STEEL[2]),
            (_box(24, 12, 48, 78), DARK[0], DARK[1], DARK[2]),
            (_box(70, -6, 130, 16), DARK[0], DARK[1], DARK[2]),
        ]
        return parts, (230, 0), (34, 14)
    if kind == "shotgun":
        parts += [
            (_box(-70, -16, 36, 26), WOOD[0], WOOD[1], WOOD[2]),
            (_box(20, -18, 300, 18), STEEL[0], STEEL[1], STEEL[2]),
            (_box(250, -28, 312, 28), DARK[0], DARK[1], DARK[2]),
            (_box(60, -8, 130, 20), WOOD[0], WOOD[1], WOOD[2]),
        ]
        return parts, (312, 0), (48, 14)
    if kind == "revolver":
        parts += [
            (_box(-6, 6, 28, 50), WOOD[0], WOOD[1], WOOD[2]),
            (_box(18, -14, 64, 18), STEEL[0], STEEL[1], STEEL[2]),
            (_box(48, -12, 196, 12), STEEL[0], STEEL[1], STEEL[2]),
            ([(40, -18), (78, -18), (78, 22), (40, 22)], BRASS[0], BRASS[1], BRASS[2]),
        ]
        return parts, (196, 0), (52, 8)
    if kind == "blunderbuss":
        parts += [
            (_box(-60, -12, 30, 24), WOOD[0], WOOD[1], WOOD[2]),
            (_box(16, -16, 180, 18), BRASS[0], BRASS[1], BRASS[2]),
            ([(160, -16), (250, -40), (258, 40), (160, 18)], BRASS[0], BRASS[1], BRASS[2]),
        ]
        return parts, (254, 0), (40, 16)
    if kind == "crossbow":
        parts += [
            (_box(-70, -10, 70, 16), WOOD[0], WOOD[1], WOOD[2]),
            (_box(40, -8, 210, 8), WOOD[0], WOOD[1], WOOD[2]),
            ([(150, -48), (168, -48), (210, 0), (168, 48), (150, 48), (188, 0)], DARK[0], DARK[1], DARK[2]),
            (_box(70, -16, 150, -6), STEEL[0], STEEL[1], STEEL[2]),
        ]
        return parts, (210, 0), (90, -16)
    if kind == "tesla":
        parts += [
            (_box(-30, -16, 80, 22), DARK[0], DARK[1], DARK[2]),
            (_box(60, -22, 200, 22), STEEL[0], STEEL[1], STEEL[2]),
            (_box(150, -36, 176, 36), COIL[0], COIL[1], COIL[2]),
            (_box(186, -30, 200, -8), COIL[0], COIL[1], COIL[2]),
            (_box(186, 8, 200, 30), COIL[0], COIL[1], COIL[2]),
            (_box(24, 14, 52, 48), COIL[0], COIL[1], COIL[2]),
        ]
        return parts, (198, -18), (36, 16)
    if kind == "censer":
        parts += [
            (_box(-10, -8, 150, 8), BRASS[0], BRASS[1], BRASS[2]),
            ([(140, -28), (190, -28), (200, 0), (176, 36), (132, 20), (128, -8)], BRASS[0], BRASS[1], BRASS[2]),
            (_box(150, -8, 168, 16), DARK[0], DARK[1], DARK[2]),
        ]
        return parts, (196, 4), (160, 8)
    if kind == "pumpkin":
        parts += [
            (_box(-40, -14, 40, 20), WOOD[0], WOOD[1], WOOD[2]),
            (_box(28, -20, 210, 22), DARK[0], DARK[1], DARK[2]),
            ([(70, -30), (130, -30), (140, 30), (60, 30)], (214, 112, 28, 255), (140, 58, 16, 255), (255, 170, 70, 255)),
            (_box(180, -16, 230, 16), STEEL[0], STEEL[1], STEEL[2]),
        ]
        return parts, (230, 0), (86, 18)
    if kind == "organ":
        parts += [
            (_box(-50, -8, 40, 18), WOOD[0], WOOD[1], WOOD[2]),
            (_box(30, -12, 120, 16), DARK[0], DARK[1], DARK[2]),
        ]
        for x, top in ((110, -20), (130, -70), (150, -36), (170, -88), (190, -28)):
            parts.append((_box(x, top, x + 16, 14), BRASS[0], BRASS[1], BRASS[2]))
        return parts, (198, -80), (70, 10)
    raise KeyError(kind)


WEAPON_IDS = [
    "starter_pistol",
    "rifle",
    "smg",
    "shotgun",
    "revolver",
    "blunderbuss",
    "crossbow",
    "tesla",
    "censer",
    "pumpkin",
    "organ",
]


def build_weapons() -> dict[str, dict]:
    WEAPONS.mkdir(parents=True, exist_ok=True)
    mag_image = Image.new("L", (28, 52), 0)
    ImageDraw.Draw(mag_image).rectangle((4, 2, 23, 47), fill=255)
    mag = np.zeros((52, 28, 4), dtype=np.uint8)
    _shade(mag, np.asarray(mag_image) >= 128, DARK[0], DARK[1], DARK[2])
    _outline_and_rim(mag, 2)
    mag_im = _to_image(mag)
    _bleed(mag_im, 2)
    mag_im.save(WEAPONS / "mag.png")
    out = {}
    for kind in WEAPON_IDS:
        parts, muzzle, mag_at = _gun_parts(kind)
        image, grip = _raster_weapon(parts)
        image.save(WEAPONS / f"{kind}.png")
        out[kind] = {
            "texture": f"res://assets/art/weapons/{kind}.png",
            "grip": [round(grip[0], 1), round(grip[1], 1)],
            "muzzle": [round(grip[0] + muzzle[0], 1), round(grip[1] + muzzle[1], 1)],
            "mag": [round(mag_at[0], 1), round(mag_at[1], 1)],
            "mag_texture": "res://assets/art/weapons/mag.png",
            "mag_origin": [14, 2],
            "muzzle_local": [round(muzzle[0], 1), round(muzzle[1], 1)],
        }
        print(f"weapon {kind} {image.size} grip={grip}")
    return out


def _crop_box(frames: list[np.ndarray]) -> tuple[int, int]:
    left = CANVAS[0]
    right = 0
    for frame in frames:
        xs = np.nonzero(frame[:, :, 3] > 0)[1]
        if xs.size == 0:
            continue
        left = min(left, int(xs.min()))
        right = max(right, int(xs.max()) + 1)
    half = max(CX - left, right - CX) + 10
    return CX - half, half * 2


def _cell(frame: np.ndarray, left: int, width: int) -> Image.Image:
    piece = frame[:, left : left + width, :]
    if piece.shape[1] != width:
        piece = piece[:, :width, :]
    image = _to_image(piece)
    _bleed(image, 2)
    return image


def _components(alpha: np.ndarray) -> list[int]:
    seen = np.zeros_like(alpha, dtype=bool)
    sizes = []
    h, w = alpha.shape
    ys, xs = np.nonzero(alpha)
    for y, x in zip(ys.tolist(), xs.tolist()):
        if seen[y, x]:
            continue
        stack = [(y, x)]
        seen[y, x] = True
        count = 0
        while stack:
            cy, cx = stack.pop()
            count += 1
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                ny, nx = cy + dy, cx + dx
                if 0 <= ny < h and 0 <= nx < w and alpha[ny, nx] and not seen[ny, nx]:
                    seen[ny, nx] = True
                    stack.append((ny, nx))
        sizes.append(count)
    sizes.sort(reverse=True)
    return sizes


def _qa(name: str, body: Image.Image, hands: Image.Image) -> list[str]:
    errors = []
    for label, image in (("body", body), ("hands", hands)):
        arr = np.asarray(image)
        partial = int(np.sum((arr[:, :, 3] > 0) & (arr[:, :, 3] < 255)))
        if partial:
            errors.append(f"{name} {label} has {partial} partial-alpha pixels")
        if image.height != HEIGHT:
            errors.append(f"{name} {label} height {image.height}")
    arr = np.asarray(body)
    alpha = arr[:, :, 3] == 255
    sizes = [s for s in _components(alpha) if s > 30]
    if len(sizes) != 1:
        errors.append(f"{name} body has {len(sizes)} pieces {sizes[:4]}")
    ground = np.nonzero(alpha[-1])[0]
    if ground.size == 0 or int(ground.max() - ground.min()) < 18:
        errors.append(f"{name} feet miss the ground line")
    # Hands must land on the wrists: a dilated body touches both fists.
    hand = np.asarray(hands)[:, :, 3] == 255
    h_sizes = [s for s in _components(hand) if s > 40]
    if len(h_sizes) < 2:
        errors.append(f"{name} expected two hands, found {len(h_sizes)}")
    dilated = alpha.copy()
    for _ in range(6):
        nxt = dilated.copy()
        nxt[1:, :] |= dilated[:-1, :]
        nxt[:-1, :] |= dilated[1:, :]
        nxt[:, 1:] |= dilated[:, :-1]
        nxt[:, :-1] |= dilated[:, 1:]
        dilated = nxt
    if not np.any(hand & dilated):
        errors.append(f"{name} hands do not meet the arms")
    else:
        # Each fist, not just one of them.
        seen = np.zeros_like(hand, dtype=bool)
        met = 0
        ys, xs = np.nonzero(hand)
        for y, x in zip(ys.tolist(), xs.tolist()):
            if seen[y, x]:
                continue
            stack = [(y, x)]
            seen[y, x] = True
            touches = False
            pts = []
            while stack:
                cy, cx = stack.pop()
                pts.append((cy, cx))
                if dilated[cy, cx]:
                    touches = True
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < hand.shape[0] and 0 <= nx < hand.shape[1] and hand[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        stack.append((ny, nx))
            if len(pts) > 40 and touches:
                met += 1
        if met < 2:
            errors.append(f"{name} only {met} hand meets an arm")
    return errors


def _composite(body: Image.Image, hands: Image.Image, weapons: dict, pose: dict, dual: bool, kind: str, origin_cell: tuple[float, float]) -> Image.Image:
    # Guns hang past the body cell. Pad both sides so the torso stays on center.
    pad = 460
    out = Image.new("RGBA", (body.width + pad * 2, body.height), (0, 0, 0, 0))
    out.paste(body, (pad, 0), body)
    origin = (origin_cell[0] + pad, origin_cell[1])
    angle = pose["angle"]
    gun = weapons[kind]
    _stamp_gun(out, gun, origin, angle, pose["mag_sep"])
    if dual and kind == "starter_pistol":
        off = _add(origin, _rot(DUAL[0], DUAL[1], angle))
        _stamp_gun(out, gun, off, angle, pose["mag_sep"])
    layer = Image.new("RGBA", out.size, (0, 0, 0, 0))
    layer.paste(hands, (pad, 0), hands)
    out.alpha_composite(layer)
    return out


def _blit(dest: Image.Image, src: Image.Image, xy: tuple[int, int]) -> None:
    x, y = xy
    src_x = max(0, -x)
    src_y = max(0, -y)
    dst_x = max(0, x)
    dst_y = max(0, y)
    width = min(src.width - src_x, dest.width - dst_x)
    height = min(src.height - src_y, dest.height - dst_y)
    if width <= 0 or height <= 0:
        return
    piece = src.crop((src_x, src_y, src_x + width, src_y + height))
    dest.alpha_composite(piece, (dst_x, dst_y))


def _stamp_sprite(dest: Image.Image, texture: Image.Image, anchor: tuple[float, float], pivot: tuple[float, float], angle: float) -> None:
    """Forward-map each pixel so `pivot` lands on `anchor`. Clockwise, y down."""
    src = np.asarray(texture)
    ys, xs = np.nonzero(src[:, :, 3] > 0)
    if xs.size == 0:
        return
    c, s = _cos_sin(angle)
    dx = xs.astype(np.float64) - float(pivot[0])
    dy = ys.astype(np.float64) - float(pivot[1])
    ox = np.rint(anchor[0] + dx * c - dy * s).astype(np.int32)
    oy = np.rint(anchor[1] + dx * s + dy * c).astype(np.int32)
    base = np.array(dest)
    height, width = base.shape[:2]
    keep = (ox >= 0) & (oy >= 0) & (ox < width) & (oy < height)
    base[oy[keep], ox[keep]] = src[ys[keep], xs[keep]]
    dest.paste(Image.fromarray(base, "RGBA"))


def _stamp_gun(dest: Image.Image, gun: dict, origin: tuple[float, float], angle: float, sep: float) -> None:
    texture = Image.open(WEAPONS / Path(gun["texture"]).name).convert("RGBA")
    _stamp_sprite(dest, texture, origin, (gun["grip"][0], gun["grip"][1]), angle)
    mag = Image.open(WEAPONS / "mag.png").convert("RGBA")
    well = _add(origin, _rot(gun["mag"][0], gun["mag"][1], angle))
    drop = (well[0] - sep * 0.22, well[1] + sep)
    _stamp_sprite(dest, mag, drop, (14, 2), angle)


def _game_scale(image: Image.Image) -> Image.Image:
    scale = 112.0 / HEIGHT
    return image.resize((max(1, int(image.width * scale)), 112), Image.Resampling.BOX)


def draw_frames(style: str, palette: dict, key: str) -> tuple[list[np.ndarray], list[np.ndarray], list[dict]]:
    raw_body = []
    raw_hands = []
    metas = []
    for pose in POSES:
        body, hand, grip, off = draw_body(style, palette, pose)
        raw_body.append(body)
        raw_hands.append(hand)
        metas.append({"pose": pose, "grip": grip, "off": off})
        print(f"drew {key} {pose['name']}")
    return raw_body, raw_hands, metas


def write_sheet(style: str, key: str, raw_body: list[np.ndarray], raw_hands: list[np.ndarray], metas: list[dict], left: int, width: int, weapons: dict) -> tuple[list[Image.Image], list[Image.Image], dict]:
    cells_b = []
    cells_h = []
    errors = []
    for i, pose in enumerate(POSES):
        body = _cell(raw_body[i], left, width)
        hand = _cell(raw_hands[i], left, width)
        cells_b.append(body)
        cells_h.append(hand)
        errors.extend(_qa(f"{key}:{pose['name']}", body, hand))
        metas[i]["cell_grip"] = (metas[i]["grip"][0] - left, metas[i]["grip"][1])
        metas[i]["cell_off"] = (metas[i]["off"][0] - left, metas[i]["off"][1])
    if errors:
        for line in errors:
            print("QA", line)
        # Still save a preview so the failure is visible.
        _save_preview(key, cells_b, cells_h, metas, weapons, style == "p1")
        raise SystemExit(f"{len(errors)} checks failed for {key}")
    sheet = Image.new("RGBA", (width * len(POSES), HEIGHT * 2), (0, 0, 0, 0))
    for i, (body, hand) in enumerate(zip(cells_b, cells_h)):
        sheet.paste(body, (i * width, 0))
        sheet.paste(hand, (i * width, HEIGHT))
    SKINS.mkdir(parents=True, exist_ok=True)
    path = SKINS / f"{key}.png"
    sheet.save(path)
    print(f"sheet {key} {sheet.size}")
    return cells_b, cells_h, {"width": width, "metas": metas, "path": path}


def _save_preview(key, cells_b, cells_h, metas, weapons, dual) -> None:
    if not cells_b:
        return
    w = cells_b[0].width
    row = Image.new("RGBA", (w * len(cells_b), HEIGHT), (12, 10, 20, 255))
    for i, pose in enumerate(POSES[: len(cells_b)]):
        comp = _composite(cells_b[i], cells_h[i], weapons, pose, dual, "starter_pistol", metas[i]["cell_grip"])
        row.alpha_composite(comp, (i * w, 0))
    row.save(Path("/tmp") / f"{key}_preview.png")


def contact_sheet(p1, p2, weapons: dict) -> Path:
    cells_b, cells_h, meta = p1
    b2, h2, meta2 = p2
    sample = _composite(cells_b[0], cells_h[0], weapons, POSES[0], True, "starter_pistol", meta["metas"][0]["cell_grip"])
    w = sample.width
    # Full cells are very wide. Fit the contact sheet to a readable strip
    # plus a native-scale reload crop saved beside it.
    show = 0.34
    sw = max(8, int(w * show))
    sh = int(HEIGHT * show)
    sheet = Image.new("RGBA", (sw * len(POSES) + 20, (sh + 130) * 2 + 36), (10, 8, 18, 255))
    draw = ImageDraw.Draw(sheet)
    labels = [p["name"] for p in POSES]
    for row, (bodies, hands, info, dual, title) in enumerate((
        (cells_b, cells_h, meta, True, "P1"),
        (b2, h2, meta2, False, "P2"),
    )):
        top = 8 + row * (sh + 130)
        draw.text((8, top), title, fill=(236, 220, 255, 255))
        for i, pose in enumerate(POSES):
            comp = _composite(bodies[i], hands[i], weapons, pose, dual, "starter_pistol", info["metas"][i]["cell_grip"])
            small = comp.resize((sw - 4, sh), Image.Resampling.BOX)
            sheet.alpha_composite(small, (6 + i * sw, top + 16))
            game = _game_scale(comp)
            gx = 6 + i * sw + max(0, (sw - game.width) // 2)
            gy = top + 20 + sh
            # The bar overlaps the sole, then the sprite paints over it, so the boots read as planted.
            draw.rectangle((gx, gy + 108, gx + game.width, gy + 116), fill=(120, 78, 48, 255))
            sheet.alpha_composite(game, (gx, gy))
            draw.text((6 + i * sw, top + sh + 18 + 112), labels[i][:8], fill=(180, 170, 200, 255))
    SHOTS.mkdir(parents=True, exist_ok=True)
    path = SHOTS / "duo_sheet.png"
    sheet.save(path)
    # Native reload strip for frame QA, both characters.
    reload_idx = list(range(5, 13))
    native = Image.new("RGBA", (w * len(reload_idx) + 16, HEIGHT * 2 + 24), (10, 8, 18, 255))
    for row, (bodies, hands, info, dual) in enumerate(((cells_b, cells_h, meta, True), (b2, h2, meta2, False))):
        for n, i in enumerate(reload_idx):
            comp = _composite(bodies[i], hands[i], weapons, POSES[i], dual, "starter_pistol", info["metas"][i]["cell_grip"])
            native.alpha_composite(comp, (8 + n * w, 8 + row * HEIGHT))
    native_path = SHOTS / "duo_reload.png"
    native.save(native_path)
    print(f"contact {path} {sheet.size} reload {native.size}")
    return path


def write_legacy(p1_pack, weapons: dict) -> None:
    """Keep the old per-weapon filenames loading the new guard, pistol included."""
    cells_b, cells_h, meta = p1_pack
    # idle, walk_a, walk_b, aim goes to the shoot slot the old view treated as the braced pose.
    mapping = {"idle": 0, "walk_a": 1, "walk_b": 2, "shoot": 3}
    for kind in WEAPON_IDS:
        prefix = "player" if kind == "starter_pistol" else kind
        for pose_name, index in mapping.items():
            pose = POSES[index]
            comp = _composite(
                cells_b[index],
                cells_h[index],
                weapons,
                pose,
                True,
                kind,
                meta["metas"][index]["cell_grip"],
            )
            comp.save(ART / f"{prefix}_{pose_name}.png")
            print(f"legacy {prefix}_{pose_name} {comp.size}")


def write_data(cell_w: int, metas: list[dict], weapons: dict) -> None:
    frames = []
    for item, pose in zip(metas, POSES):
        frames.append({
            "name": pose["name"],
            "origin": [round(item["cell_grip"][0], 1), round(item["cell_grip"][1], 1)],
            "angle": pose["angle"],
            "mag_sep": pose["mag_sep"],
        })
    anim = {
        "cell": [cell_w, HEIGHT],
        "columns": len(POSES),
        "hands_row": 1,
        "support": [SUPPORT[0], SUPPORT[1]],
        "dual": [DUAL[0], DUAL[1]],
        "mag_drop": [-0.22, 1.0],
        "clips": CLIPS,
        "frames": frames,
    }
    # The snap frame must be the aim pose.
    aim = frames[3]
    snap = frames[12]
    if aim["origin"] != snap["origin"] or aim["angle"] != snap["angle"] or snap["mag_sep"] != 0:
        raise SystemExit(f"snap frame drifted from aim: {snap} vs {aim}")
    rifle = weapons["rifle"]["muzzle_local"]
    for item in frames:
        tip = _add((item["origin"][0], item["origin"][1]), _rot(rifle[0], rifle[1], item["angle"]))
        if tip[1] > HEIGHT - 8:
            raise SystemExit(f"rifle muzzle leaves the cell on {item['name']}: y={tip[1]:.0f}")
    (DATA / "defender_anims.json").write_text(json.dumps(anim, indent=2) + "\n")
    public = {}
    for kind, gun in weapons.items():
        public[kind] = {k: v for k, v in gun.items() if k != "muzzle_local"}
    (DATA / "defender_weapons.json").write_text(json.dumps(public, indent=2) + "\n")
    # Gameplay muzzles stay on the tuned weapon resources. Moving them to the
    # drawn tip puts the shot origin past zombies that have reached the roof.
    _report_muzzles(weapons, frames[3], cell_w)


def _report_muzzles(weapons: dict, aim: dict, cell_w: int) -> None:
    scale = 112.0 / HEIGHT
    origin = aim["origin"]
    angle = aim["angle"]
    for kind, gun in weapons.items():
        tip = _add(origin, _rot(gun["muzzle_local"][0], gun["muzzle_local"][1], angle))
        screen_x = (tip[0] - cell_w / 2) * scale
        frac = (HEIGHT - tip[1]) / HEIGHT
        forward = round(screen_x - 38.0, 1)
        frac_r = round(frac, 3)
        print(f"drawn muzzle {kind} forward={forward} frac={frac_r}")


def main() -> None:
    weapons = build_weapons()
    # One crop for every skin, so the shared grip anchors land on the same pixels.
    order = (("p1", "p1", P1), ("p2", "p2", P2), ("p3", "p1", P1_BLUE), ("p4", "p2", P2_PURPLE))
    drawn = {key: draw_frames(style, palette, key) for key, style, palette in order}
    union: list[np.ndarray] = []
    for raw_body, raw_hands, _metas in drawn.values():
        union.extend(raw_body)
        union.extend(raw_hands)
    left, width = _crop_box(union)
    packed = {}
    for key, style, _palette in order:
        raw_body, raw_hands, metas = drawn[key]
        packed[key] = write_sheet(style, key, raw_body, raw_hands, metas, left, width, weapons)
    p1 = packed["p1"]
    p2 = packed["p2"]
    contact_sheet(p1, p2, weapons)
    write_legacy(p1, weapons)
    write_data(p1[2]["width"], p1[2]["metas"], weapons)
    # P2's grip must sit on the same cell column as P1 or the shared anchors are a lie.
    for a, b in zip(p1[2]["metas"], p2[2]["metas"]):
        dg = abs(a["cell_grip"][0] - b["cell_grip"][0]) + abs(a["cell_grip"][1] - b["cell_grip"][1])
        if dg > 1.5:
            raise SystemExit(f"grip drifted between skins on {a['pose']['name']}: {dg}")
    print("duo ok")


if __name__ == "__main__":
    main()
