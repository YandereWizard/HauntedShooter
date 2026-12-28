#!/usr/bin/env python3
"""Draw Lantern Wisp and Gargoyle Brute sprite frames.

Bold cartoon-comic shapes, ink silhouette, and a #F5B951 amber rim, matching
the existing HauntedShooter roster.

    python3 tools/make_midgame_enemies.py
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets" / "art" / "characters"

INK = (14, 8, 16, 255)
AMBER = (245, 185, 81, 255)
WISP_BODY = (186, 232, 214, 255)
WISP_SHADE = (92, 168, 154, 255)
WISP_GLOW = (255, 214, 96, 255)
WISP_CORE = (255, 244, 186, 255)
LANTERN = (214, 132, 42, 255)
LANTERN_S = (132, 72, 22, 255)
STONE = (148, 154, 168, 255)
STONE_S = (86, 90, 104, 255)
STONE_H = (206, 210, 220, 255)
IRON = (92, 98, 112, 255)
IRON_H = (176, 184, 198, 255)
WING = (64, 58, 78, 255)
EYE = (255, 92, 64, 255)


def _poly(draw: ImageDraw.ImageDraw, pts, fill, outline=INK, width: int = 5) -> None:
    draw.polygon(pts, fill=fill, outline=outline)
    if width > 1 and outline is not None:
        draw.line(pts + [pts[0]], fill=outline, width=width, joint="curve")


def _rim(img: Image.Image) -> None:
    import numpy as np

    arr = np.array(img)
    alpha = arr[:, :, 3]
    opaque = alpha >= 200
    empty = alpha < 40
    edge = np.zeros_like(opaque)
    edge[:, :-1] |= opaque[:, :-1] & empty[:, 1:]
    edge[:-1, :] |= opaque[:-1, :] & empty[1:, :]
    edge[:-1, :-1] |= opaque[:-1, :-1] & empty[1:, 1:]
    arr[edge] = AMBER
    img.paste(Image.fromarray(arr, "RGBA"))


def _blank(w: int, h: int) -> tuple[Image.Image, ImageDraw.ImageDraw]:
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def _wisp(pose: str) -> Image.Image:
    w, h = 220, 260
    img, draw = _blank(w, h)
    bob = {"walk_a": 0, "walk_b": 8, "attack": -6, "hurt": 4}[pose]
    lean = {"walk_a": -10, "walk_b": 12, "attack": 0, "hurt": -16}[pose]
    cx, cy = 110 + lean, 118 + bob
    # Trailing hem wisps.
    hem = [
        (cx - 46, cy + 58),
        (cx - 28, cy + 108),
        (cx - 8, cy + 72),
        (cx + 10, cy + 118),
        (cx + 30, cy + 70),
        (cx + 50, cy + 100),
        (cx + 42, cy + 52),
    ]
    _poly(draw, hem, WISP_SHADE, width=4)
    # Body.
    body = [
        (cx - 52, cy + 18),
        (cx - 40, cy - 36),
        (cx, cy - 58),
        (cx + 42, cy - 34),
        (cx + 54, cy + 20),
        (cx + 28, cy + 62),
        (cx - 26, cy + 64),
    ]
    _poly(draw, body, WISP_BODY)
    draw.ellipse([cx - 28, cy - 18, cx + 30, cy + 36], fill=WISP_SHADE)
    # Face.
    eye_y = cy - 8
    draw.ellipse([cx - 22, eye_y - 10, cx - 6, eye_y + 10], fill=INK)
    draw.ellipse([cx + 8, eye_y - 10, cx + 24, eye_y + 10], fill=INK)
    draw.ellipse([cx - 18, eye_y - 6, cx - 12, eye_y], fill=WISP_CORE)
    draw.ellipse([cx + 12, eye_y - 6, cx + 18, eye_y], fill=WISP_CORE)
    mouth = cy + 18
    if pose == "hurt":
        draw.arc([cx - 16, mouth - 4, cx + 16, mouth + 16], 200, 340, fill=INK, width=4)
    elif pose == "attack":
        draw.ellipse([cx - 14, mouth - 6, cx + 14, mouth + 14], fill=INK)
        draw.ellipse([cx - 8, mouth, cx + 8, mouth + 10], fill=WISP_GLOW)
    else:
        draw.arc([cx - 16, mouth - 10, cx + 16, mouth + 10], 20, 160, fill=INK, width=4)
    # Lantern held in front.
    lx = cx + (18 if pose != "walk_b" else -22)
    ly = cy + (28 if pose != "attack" else 8)
    draw.rectangle([lx - 16, ly - 6, lx + 16, ly + 28], fill=LANTERN, outline=INK, width=4)
    draw.polygon([(lx - 18, ly - 6), (lx, ly - 22), (lx + 18, ly - 6)], fill=LANTERN_S, outline=INK)
    glow = WISP_CORE if pose != "hurt" else WISP_GLOW
    draw.ellipse([lx - 9, ly + 2, lx + 9, ly + 20], fill=glow)
    if pose == "attack":
        draw.ellipse([lx - 22, ly - 10, lx + 22, ly + 34], outline=WISP_GLOW, width=3)
        draw.arc([cx - 70, cy - 70, cx + 70, cy + 50], 200, 340, fill=WISP_GLOW, width=4)
    # Little arms.
    arm_y = cy + 16
    draw.line([(cx - 40, arm_y), (lx - 16, ly + 8)], fill=INK, width=6)
    draw.line([(cx + 38, arm_y), (cx + 58, arm_y + (18 if pose == "walk_a" else 4))], fill=INK, width=6)
    _rim(img)
    return img


def _gargoyle(pose: str) -> Image.Image:
    w, h = 280, 340
    img, draw = _blank(w, h)
    step = {"walk_a": -18, "walk_b": 18, "attack": 0, "hurt": -8}[pose]
    crouch = 12 if pose == "attack" else (8 if pose == "hurt" else 0)
    cx, sole = 140, 322
    hip = 214 + crouch
    # Wings.
    left_wing = [
        (cx - 36, hip - 70),
        (cx - 118, hip - 118 + step),
        (cx - 96, hip - 40),
        (cx - 48, hip - 18),
    ]
    right_wing = [
        (cx + 36, hip - 70),
        (cx + 118, hip - 118 - step),
        (cx + 96, hip - 40),
        (cx + 48, hip - 18),
    ]
    _poly(draw, left_wing, WING)
    _poly(draw, right_wing, WING)
    # Legs.
    draw.polygon(
        [(cx - 38, hip), (cx - 18, hip), (cx - 22 + step, sole), (cx - 50 + step, sole)],
        fill=STONE_S,
        outline=INK,
    )
    draw.polygon(
        [(cx + 16, hip), (cx + 38, hip), (cx + 50 - step, sole), (cx + 20 - step, sole)],
        fill=STONE,
        outline=INK,
    )
    draw.line([(cx - 50 + step, sole), (cx - 18 + step, sole)], fill=INK, width=5)
    draw.line([(cx + 18 - step, sole), (cx + 52 - step, sole)], fill=INK, width=5)
    # Torso and frontal iron plate.
    torso = [
        (cx - 52, hip - 8),
        (cx - 46, hip - 92),
        (cx + 46, hip - 92),
        (cx + 54, hip - 6),
        (cx + 30, hip + 10),
        (cx - 28, hip + 10),
    ]
    _poly(draw, torso, STONE)
    plate = [
        (cx - 34, hip - 78),
        (cx + 34, hip - 78),
        (cx + 30, hip - 8),
        (cx - 30, hip - 8),
    ]
    _poly(draw, plate, IRON, width=4)
    draw.line([(cx, hip - 76), (cx, hip - 10)], fill=IRON_H, width=3)
    draw.ellipse([cx - 8, hip - 50, cx + 8, hip - 34], fill=AMBER, outline=INK, width=3)
    # Arms.
    if pose == "attack":
        _poly(draw, [(cx - 50, hip - 80), (cx - 92, hip - 36), (cx - 70, hip - 18), (cx - 40, hip - 58)], STONE_S)
        _poly(draw, [(cx + 50, hip - 80), (cx + 96, hip - 28), (cx + 74, hip - 10), (cx + 40, hip - 58)], STONE)
        draw.polygon([(cx + 88, hip - 34), (cx + 118, hip - 18), (cx + 92, hip - 8)], fill=IRON_H, outline=INK)
    else:
        swing = 16 if pose == "walk_a" else -12
        _poly(draw, [(cx - 50, hip - 80), (cx - 78, hip - 20 + swing), (cx - 58, hip - 8 + swing), (cx - 38, hip - 62)], STONE_S)
        _poly(draw, [(cx + 50, hip - 80), (cx + 80, hip - 22 - swing), (cx + 60, hip - 8 - swing), (cx + 38, hip - 62)], STONE)
    # Head with horns.
    hy = hip - 118
    draw.polygon([(cx - 28, hy + 8), (cx - 46, hy - 28), (cx - 16, hy - 6)], fill=STONE_S, outline=INK)
    draw.polygon([(cx + 28, hy + 8), (cx + 46, hy - 28), (cx + 16, hy - 6)], fill=STONE, outline=INK)
    draw.ellipse([cx - 34, hy - 8, cx + 34, hy + 52], fill=STONE_H, outline=INK, width=5)
    draw.polygon([(cx - 18, hy + 28), (cx, hy + 46), (cx + 18, hy + 28), (cx, hy + 22)], fill=STONE_S, outline=INK)
    eye_shift = -4 if pose == "hurt" else 0
    draw.ellipse([cx - 20, hy + 12 + eye_shift, cx - 6, hy + 28 + eye_shift], fill=EYE, outline=INK, width=3)
    draw.ellipse([cx + 6, hy + 12 + eye_shift, cx + 20, hy + 28 + eye_shift], fill=EYE, outline=INK, width=3)
    if pose == "hurt":
        draw.line([(cx - 22, hy + 8), (cx - 4, hy + 30)], fill=INK, width=3)
    _rim(img)
    return img


def main() -> None:
    ART.mkdir(parents=True, exist_ok=True)
    for pose, name in (
        ("walk_a", "lantern_wisp_walk_a.png"),
        ("walk_b", "lantern_wisp_walk_b.png"),
        ("attack", "lantern_wisp_attack.png"),
        ("hurt", "lantern_wisp_hurt.png"),
    ):
        _wisp(pose).save(ART / name)
    for pose, name in (
        ("walk_a", "gargoyle_brute_walk_a.png"),
        ("walk_b", "gargoyle_brute_walk_b.png"),
        ("attack", "gargoyle_brute_attack.png"),
        ("hurt", "gargoyle_brute_hurt.png"),
    ):
        _gargoyle(pose).save(ART / name)
    print("wrote mid-game enemy frames")


if __name__ == "__main__":
    main()
