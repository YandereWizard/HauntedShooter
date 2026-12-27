#!/usr/bin/env python3
"""Build Barnaby Wick modular GothRig art: 4-direction body, sleeved IK arms.

Cells are 256px. The stovepipe crown sits on y=50 and the sole on y=250,
matching goth_body.png so player_height 112 plants his boots on the roof deck.
Shoulder sockets are recorded while drawing so the 2-bone IK arms land on the coat.
"""
from __future__ import annotations

import math
import os
from typing import Iterable

from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "assets/art/characters/barnaby")

INK = (18, 14, 16, 255)
SKIN_LINE = (92, 58, 40, 255)
AMBER = (232, 146, 72, 255)
SKIN = (220, 184, 128, 255)
SKIN_MID = (196, 154, 104, 255)
SKIN_DK = (158, 116, 74, 255)
SKIN_HI = (236, 208, 160, 255)
HAT = (22, 20, 22, 255)
HAT_HI = (48, 44, 46, 255)
HAT_DK = (10, 9, 11, 255)
BAND = (214, 172, 82, 255)
BAND_DK = (148, 108, 42, 255)
COAT = (62, 86, 74, 255)
COAT_MID = (78, 104, 90, 255)
COAT_HI = (102, 128, 110, 255)
COAT_DK = (40, 56, 50, 255)
VEST = (86, 62, 42, 255)
VEST_HI = (118, 86, 56, 255)
SHIRT = (210, 200, 184, 255)
TROUSER = (48, 46, 44, 255)
TROUSER_HI = (72, 68, 64, 255)
TROUSER_DK = (30, 28, 28, 255)
BOOT = (36, 28, 24, 255)
BOOT_HI = (68, 52, 42, 255)
SOLE = (16, 14, 14, 255)
BEARD = (168, 154, 132, 255)
BEARD_DK = (122, 108, 90, 255)
HAIR = (54, 42, 34, 255)
EYE = (36, 24, 22, 255)
IRIS = (78, 96, 72, 255)
WHITE = (248, 244, 236, 255)
LANTERN = (214, 172, 82, 255)
LANTERN_DK = (148, 108, 42, 255)
GLOW = (255, 196, 84, 255)
GLOW_HI = (255, 232, 160, 255)
BRASS = (214, 172, 82, 255)


def new_cell() -> Image.Image:
    return Image.new("RGBA", (256, 256), (0, 0, 0, 0))


def put(im: Image.Image, x: int, y: int, color) -> None:
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), color)


def fill_ellipse(im: Image.Image, box, color) -> None:
    ImageDraw.Draw(im).ellipse(box, fill=color)


def fill_rect(im: Image.Image, box, color) -> None:
    ImageDraw.Draw(im).rectangle(box, fill=color)


def fill_poly(im: Image.Image, pts, color) -> None:
    ImageDraw.Draw(im).polygon(pts, fill=color)


def _opaque(sp, x, y, w, h) -> bool:
    return 0 <= x < w and 0 <= y < h and sp[x, y][3] >= 20


def outline_and_rim(im: Image.Image) -> None:
    src = im.copy()
    sp = src.load()
    dp = im.load()
    w, h = im.size
    edge = [[False] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            if not _opaque(sp, x, y, w, h):
                continue
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                if not _opaque(sp, x + dx, y + dy, w, h):
                    edge[y][x] = True
                    break
            if edge[y][x]:
                dp[x, y] = INK
    for y in range(h):
        for x in range(w):
            if edge[y][x] or not _opaque(sp, x, y, w, h):
                continue
            lit = False
            for dx, dy in ((-1, 0), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and edge[ny][nx]:
                    lit = True
                    break
            if not lit:
                continue
            r, g, b, a = sp[x, y]
            dp[x, y] = (
                min(255, int(r * 0.72 + AMBER[0] * 0.28)),
                min(255, int(g * 0.72 + AMBER[1] * 0.28)),
                min(255, int(b * 0.78 + AMBER[2] * 0.22)),
                255,
            )


def bob_of(frame: int, walk: bool) -> int:
    if walk:
        # Contact and down sit the coat; passing and up lift it. Feet stay planted.
        return [0, 1, -1, -3, 0, 1, -1, -3][frame]
    return [0, 0, -1, -1, -2, -1, -1, 0][frame]


def hat_bob_of(frame: int, walk: bool) -> int:
    if not walk:
        return bob_of(frame, False)
    # Stovepipe lags the torso by one frame so the crown follows through.
    return bob_of((frame - 1) % 8, True)


def stride_of(frame: int, walk: bool) -> tuple[int, int, int, int]:
    if not walk:
        return 0, 0, 0, 0
    # left/near dx, right/far dx, left lift, right lift. One foot stays down.
    table = (
        (9, -8, 0, 0),
        (8, -7, 0, 0),
        (3, -1, 0, 7),
        (-2, 6, 0, 4),
        (-8, 9, 0, 0),
        (-7, 8, 0, 0),
        (-1, 3, 7, 0),
        (6, -2, 4, 0),
    )
    return table[frame]


def draw_boot(im: Image.Image, x: int, y: int, facing: str) -> None:
    if facing == "side":
        fill_rect(im, (x, y - 14, x + 18, y + 4), BOOT)
        fill_rect(im, (x + 1, y - 13, x + 6, y + 2), BOOT_HI)
        fill_rect(im, (x + 14, y + 2, x + 28, y + 14), BOOT)
        fill_ellipse(im, (x + 22, y + 6, x + 31, y + 16), BOOT)
        fill_rect(im, (x, y + 15, x + 31, y + 22), SOLE)
        fill_rect(im, (x + 1, y + 16, x + 30, y + 17), BOOT_HI)
        fill_rect(im, (x + 2, y - 8, x + 16, y - 6), BAND_DK)
    else:
        fill_rect(im, (x, y - 14, x + 18, y + 4), BOOT)
        fill_rect(im, (x + 1, y - 13, x + 5, y + 2), BOOT_HI)
        fill_rect(im, (x - 1, y + 2, x + 19, y + 16), BOOT)
        fill_ellipse(im, (x - 2, y + 10, x + 20, y + 18), BOOT)
        fill_rect(im, (x - 3, y + 17, x + 21, y + 22), SOLE)
        fill_rect(im, (x - 2, y + 18, x + 20, y + 19), BOOT_HI)
        fill_rect(im, (x + 2, y - 8, x + 16, y - 6), BAND_DK)


def draw_hat(im: Image.Image, cx: int, top: int, facing: str) -> None:
    if facing == "side":
        fill_rect(im, (cx - 10, top, cx + 12, top + 36), HAT)
        fill_rect(im, (cx - 9, top + 1, cx - 6, top + 34), HAT_HI)
        fill_rect(im, (cx + 8, top + 2, cx + 11, top + 34), HAT_DK)
        fill_ellipse(im, (cx - 12, top - 2, cx + 14, top + 6), HAT)
        fill_rect(im, (cx - 16, top + 32, cx + 18, top + 38), HAT)
        fill_rect(im, (cx - 15, top + 33, cx + 17, top + 35), HAT_HI)
        fill_rect(im, (cx - 10, top + 26, cx + 12, top + 31), BAND)
        fill_rect(im, (cx - 10, top + 29, cx + 12, top + 31), BAND_DK)
    else:
        fill_rect(im, (cx - 14, top, cx + 14, top + 36), HAT)
        fill_rect(im, (cx - 13, top + 1, cx - 9, top + 34), HAT_HI)
        fill_rect(im, (cx + 9, top + 2, cx + 13, top + 34), HAT_DK)
        fill_ellipse(im, (cx - 16, top - 2, cx + 16, top + 6), HAT)
        fill_rect(im, (cx - 22, top + 32, cx + 22, top + 38), HAT)
        fill_rect(im, (cx - 21, top + 33, cx + 21, top + 35), HAT_HI)
        fill_rect(im, (cx - 14, top + 26, cx + 14, top + 31), BAND)
        fill_rect(im, (cx - 14, top + 29, cx + 14, top + 31), BAND_DK)
        put(im, cx, top + 28, BAND_DK)


def draw_lantern(im: Image.Image, x: int, y: int) -> None:
    fill_rect(im, (x + 4, y, x + 8, y + 4), LANTERN_DK)
    fill_rect(im, (x + 2, y + 4, x + 10, y + 6), LANTERN)
    fill_rect(im, (x + 1, y + 6, x + 11, y + 18), LANTERN_DK)
    fill_rect(im, (x + 3, y + 8, x + 9, y + 16), GLOW)
    fill_rect(im, (x + 4, y + 9, x + 8, y + 13), GLOW_HI)
    fill_rect(im, (x + 2, y + 18, x + 10, y + 20), LANTERN)


def draw_eye(im: Image.Image, x: int, y: int, facing_right: bool = True) -> None:
    fill_rect(im, (x, y, x + 6, y), EYE)
    fill_rect(im, (x, y + 1, x + 6, y + 4), WHITE)
    iris = x + (3 if facing_right else 1)
    fill_rect(im, (iris, y + 1, iris + 2, y + 4), IRIS)
    put(im, iris + 1, y + 2, EYE)
    put(im, iris, y + 2, WHITE)
    put(im, x + 1, y - 2, HAIR)
    put(im, x + 3, y - 3, HAIR)
    put(im, x + 5, y - 2, HAIR)


def socket(im: Image.Image, x: int, y: int) -> None:
    fill_ellipse(im, (x - 8, y - 8, x + 8, y + 8), COAT)
    fill_ellipse(im, (x - 5, y - 5, x + 4, y + 4), COAT_HI)
    fill_ellipse(im, (x - 3, y - 1, x + 5, y + 6), COAT_DK)


def draw_front_body(frame: int, walk: bool) -> tuple[Image.Image, list[float]]:
    im = new_cell()
    b = bob_of(frame, walk)
    left_dx, right_dx, left_lift, right_lift = stride_of(frame, walk)
    swing = int(round(math.sin(frame / 8.0 * math.tau) * 3)) if walk else 0

    draw_boot(im, 100 + left_dx, 228 - left_lift, "front")
    draw_boot(im, 138 + right_dx, 228 - right_lift, "front")
    fill_poly(im, [
        (104 + left_dx, 188 + b), (122 + left_dx, 188 + b),
        (121 + left_dx, 214 - left_lift), (118 + left_dx, 228 - left_lift),
        (106 + left_dx, 228 - left_lift), (104 + left_dx, 214 - left_lift),
    ], TROUSER)
    fill_poly(im, [
        (134 + right_dx, 188 + b), (152 + right_dx, 188 + b),
        (152 + right_dx, 214 - right_lift), (150 + right_dx, 228 - right_lift),
        (138 + right_dx, 228 - right_lift), (135 + right_dx, 214 - right_lift),
    ], TROUSER)
    fill_rect(im, (107 + left_dx, 192 + b, 111 + left_dx, 214 - left_lift), TROUSER_HI)
    fill_rect(im, (146 + right_dx, 192 + b, 150 + right_dx, 214 - right_lift), TROUSER_DK)

    # long orchard coat with swinging hem
    fill_poly(im, [
        (108, 118 + b), (148, 118 + b),
        (162 + swing, 168 + b), (158 + swing, 198 + b),
        (98 + swing, 198 + b), (94 + swing, 168 + b),
    ], COAT)
    fill_poly(im, [(112, 120 + b), (126, 120 + b), (122, 194 + b), (104 + swing, 194 + b), (100 + swing, 168 + b)], COAT_HI)
    fill_poly(im, [(136, 122 + b), (148, 120 + b), (156 + swing, 168 + b), (152 + swing, 194 + b), (134, 194 + b)], COAT_MID)
    fill_rect(im, (124, 128 + b, 132, 196 + b), COAT_DK)
    for by in (136, 150, 164, 178):
        fill_ellipse(im, (125, by + b, 131, by + 6 + b), BRASS)
    fill_rect(im, (108, 148 + b, 148, 156 + b), VEST)
    fill_rect(im, (108, 148 + b, 148, 150 + b), VEST_HI)
    fill_rect(im, (122, 149 + b, 134, 155 + b), BRASS)
    draw_lantern(im, 150 + swing, 156 + b)

    # high collar, vest, beard, face
    fill_rect(im, (120, 108 + b, 136, 122 + b), SKIN)
    fill_poly(im, [(112, 112 + b), (144, 112 + b), (140, 124 + b), (116, 124 + b)], COAT_DK)
    fill_rect(im, (118, 114 + b, 138, 118 + b), SHIRT)
    fill_ellipse(im, (112, 78 + b, 144, 112 + b), SKIN)
    fill_poly(im, [(114, 96 + b), (142, 96 + b), (140, 112 + b), (128, 118 + b), (116, 112 + b)], BEARD)
    fill_rect(im, (118, 100 + b, 138, 108 + b), BEARD_DK)
    fill_rect(im, (124, 108 + b, 132, 112 + b), SKIN_MID)
    draw_eye(im, 116, 88 + b, False)
    draw_eye(im, 132, 88 + b, True)
    fill_rect(im, (124, 96 + b, 132, 99 + b), SKIN_DK)
    draw_hat(im, 128, 52 + hat_bob_of(frame, walk), "front")

    sway = int(round(math.sin(frame / 8.0 * math.tau) * 2)) if walk else 0
    grip = (106 + sway, 110 + b)
    support = (152 + sway, 110 + b)
    socket(im, grip[0], grip[1])
    socket(im, support[0], support[1])
    outline_and_rim(im)
    # sockets after outline so the arm caps sit on a clean coat pad
    socket(im, grip[0], grip[1])
    socket(im, support[0], support[1])
    shoulders = [
        grip[0] - 128.0, grip[1] - 128.0,
        support[0] - 128.0, support[1] - 128.0,
        10.0 + sway * 0.4, -34.0 + b,
    ]
    return im, shoulders


def draw_back_body(frame: int, walk: bool) -> tuple[Image.Image, list[float]]:
    im = new_cell()
    b = bob_of(frame, walk)
    left_dx, right_dx, left_lift, right_lift = stride_of(frame, walk)
    swing = int(round(math.sin(frame / 8.0 * math.tau) * 3)) if walk else 0

    draw_boot(im, 100 + left_dx, 228 - left_lift, "front")
    draw_boot(im, 138 + right_dx, 228 - right_lift, "front")
    fill_poly(im, [
        (104 + left_dx, 188 + b), (122 + left_dx, 188 + b),
        (121 + left_dx, 214 - left_lift), (118 + left_dx, 228 - left_lift),
        (106 + left_dx, 228 - left_lift), (104 + left_dx, 214 - left_lift),
    ], TROUSER)
    fill_poly(im, [
        (134 + right_dx, 188 + b), (152 + right_dx, 188 + b),
        (152 + right_dx, 214 - right_lift), (150 + right_dx, 228 - right_lift),
        (138 + right_dx, 228 - right_lift), (135 + right_dx, 214 - right_lift),
    ], TROUSER)

    fill_poly(im, [
        (108, 118 + b), (148, 118 + b),
        (162 + swing, 168 + b), (158 + swing, 198 + b),
        (98 + swing, 198 + b), (94 + swing, 168 + b),
    ], COAT)
    fill_poly(im, [(112, 120 + b), (128, 120 + b), (124, 194 + b), (104 + swing, 194 + b)], COAT_MID)
    fill_rect(im, (126, 124 + b, 130, 196 + b), COAT_DK)
    fill_rect(im, (108, 148 + b, 148, 156 + b), VEST)
    draw_lantern(im, 96 + swing, 156 + b)
    fill_rect(im, (120, 108 + b, 136, 122 + b), SKIN_DK)
    fill_ellipse(im, (114, 80 + b, 142, 112 + b), HAIR)
    fill_poly(im, [(112, 112 + b), (144, 112 + b), (140, 122 + b), (116, 122 + b)], COAT_DK)
    draw_hat(im, 128, 52 + hat_bob_of(frame, walk), "front")

    sway = int(round(math.sin(frame / 8.0 * math.tau) * 2)) if walk else 0
    grip = (152 - sway, 110 + b)
    support = (104 - sway, 110 + b)
    socket(im, grip[0], grip[1])
    socket(im, support[0], support[1])
    outline_and_rim(im)
    socket(im, grip[0], grip[1])
    socket(im, support[0], support[1])
    shoulders = [
        grip[0] - 128.0, grip[1] - 128.0,
        support[0] - 128.0, support[1] - 128.0,
        0.0 - sway * 0.4, -16.0 + b,
    ]
    return im, shoulders


def draw_side_body(frame: int, walk: bool) -> tuple[Image.Image, list[float]]:
    im = new_cell()
    b = bob_of(frame, walk)
    near_dx, far_dx, near_lift, far_lift = stride_of(frame, walk)

    # Far leg sits behind the coat, then the near stride reads in front.
    draw_boot(im, 118 + far_dx, 228 - far_lift, "side")
    fill_poly(im, [
        (122 + far_dx, 186 + b), (140 + far_dx, 186 + b),
        (140 + far_dx, 214 - far_lift), (136 + far_dx, 228 - far_lift),
        (122 + far_dx, 228 - far_lift), (120 + far_dx, 214 - far_lift),
    ], TROUSER_DK)
    draw_boot(im, 104 + near_dx, 228 - near_lift, "side")
    fill_poly(im, [
        (108 + near_dx, 186 + b), (130 + near_dx, 186 + b),
        (132 + near_dx, 214 - near_lift), (126 + near_dx, 228 - near_lift),
        (110 + near_dx, 228 - near_lift), (106 + near_dx, 214 - near_lift),
    ], TROUSER)
    fill_rect(im, (112 + near_dx, 190 + b, 116 + near_dx, 214 - near_lift), TROUSER_HI)

    fill_poly(im, [
        (112, 116 + b), (146, 118 + b),
        (154, 160 + b), (150, 198 + b),
        (108, 198 + b), (104, 160 + b),
    ], COAT)
    fill_poly(im, [(114, 120 + b), (128, 118 + b), (126, 194 + b), (110, 194 + b), (106, 160 + b)], COAT_HI)
    fill_rect(im, (136, 124 + b, 148, 194 + b), COAT_DK)
    fill_rect(im, (112, 148 + b, 148, 156 + b), VEST)
    fill_rect(im, (126, 149 + b, 136, 155 + b), BRASS)
    draw_lantern(im, 100, 158 + b)

    fill_rect(im, (128, 106 + b, 140, 120 + b), SKIN)
    fill_poly(im, [(120, 112 + b), (146, 112 + b), (142, 122 + b), (122, 122 + b)], COAT_DK)
    fill_ellipse(im, (122, 78 + b, 150, 112 + b), SKIN)
    fill_poly(im, [(128, 96 + b), (150, 94 + b), (148, 112 + b), (132, 116 + b), (124, 108 + b)], BEARD)
    fill_rect(im, (132, 100 + b, 146, 108 + b), BEARD_DK)
    draw_eye(im, 136, 88 + b, True)
    fill_rect(im, (144, 96 + b, 150, 99 + b), SKIN_DK)
    draw_hat(im, 134, 52 + hat_bob_of(frame, walk), "side")

    sway = int(round(math.sin(frame / 8.0 * math.tau) * 2)) if walk else 0
    grip = (118 + sway, 110 + b)
    support = (112 + sway, 110 + b)
    socket(im, grip[0], grip[1])
    socket(im, support[0], support[1])
    outline_and_rim(im)
    socket(im, grip[0], grip[1])
    socket(im, support[0], support[1])
    shoulders = [
        grip[0] - 128.0, grip[1] - 128.0,
        support[0] - 128.0, support[1] - 128.0,
        0.0 + sway * 0.5, -26.0 + b,
    ]
    return im, shoulders


def paint_limb(width: int, height: int, r0: float, r1: float) -> Image.Image:
    im = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    px = im.load()
    cy = (height - 1) / 2.0
    for x in range(width):
        t = x / max(1, width - 1)
        rad = r0 + (r1 - r0) * t
        rad += 0.6 * math.sin(math.pi * min(1.0, t * 1.15)) * (1.0 - t)
        end = min(x, width - 1 - x)
        joint = end < 2
        if end < rad:
            rad = min(rad, math.sqrt(max(0.0, rad * rad - (rad - end) * (rad - end))) + 0.35)
        for y in range(height):
            dy = y - cy
            if abs(dy) > rad + 0.15:
                continue
            if abs(dy) > rad - 1.05 and not joint:
                px[x, y] = INK
            elif dy < -rad * 0.22:
                px[x, y] = COAT_HI
            elif dy > rad * 0.30:
                px[x, y] = COAT_MID if dy < rad * 0.68 else COAT_DK
            else:
                px[x, y] = COAT
    return im


def draw_hand() -> Image.Image:
    im = Image.new("RGBA", (18, 18), (0, 0, 0, 0))
    fill_ellipse(im, (1, 2, 15, 16), SKIN)
    fill_ellipse(im, (3, 8, 15, 16), SKIN_MID)
    fill_ellipse(im, (3, 3, 10, 9), SKIN_HI)
    fill_ellipse(im, (11, 6, 17, 13), SKIN)
    fill_rect(im, (12, 8, 16, 10), SKIN_HI)
    put(im, 6, 12, SKIN_DK)
    put(im, 9, 13, SKIN_DK)
    put(im, 12, 12, SKIN_DK)
    outline_and_rim(im)
    return im


def write_body_frames_tres() -> None:
    lines = [
        '[gd_resource type="SpriteFrames" load_steps=50 format=3]',
        "",
        '[ext_resource type="Texture2D" path="res://assets/art/characters/barnaby/barnaby_body.png" id="1_sheet"]',
        "",
    ]
    idx = 0
    for row in range(6):
        for col in range(8):
            lines += [
                f'[sub_resource type="AtlasTexture" id="AtlasTexture_{idx}"]',
                'atlas = ExtResource("1_sheet")',
                f"region = Rect2({col * 256}, {row * 256}, 256, 256)",
                "",
            ]
            idx += 1
    anims = [
        ("front_idle", 0, 8.0),
        ("front_walk", 8, 10.0),
        ("back_idle", 16, 8.0),
        ("back_walk", 24, 10.0),
        ("side_idle", 32, 8.0),
        ("side_walk", 40, 10.0),
    ]
    lines.append("[resource]")
    lines.append("animations = [{")
    chunks = []
    for name, start, speed in anims:
        frames = [
            '{\n"duration": 1.0,\n"texture": SubResource("AtlasTexture_%d")\n}' % (start + i)
            for i in range(8)
        ]
        chunks.append(
            '"frames": [%s],\n"loop": true,\n"name": &"%s",\n"speed": %.1f\n}'
            % (", ".join(frames), name, speed)
        )
    lines.append(", {\n".join(chunks))
    lines.append("]")
    with open(os.path.join(OUT, "barnaby_body_frames.tres"), "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")


def fmt_shoulders(book: dict[str, list[list[float]]]) -> str:
    lines = ["const SHOULDERS := {"]
    for name, rows in book.items():
        bits = []
        for row in rows:
            bits.append("[" + ", ".join(f"{v:.1f}" for v in row) + "]")
        lines.append(f'\t"{name}": [{", ".join(bits)}],')
    lines.append("}")
    return "\n".join(lines)


def write_rig_data(shoulders: dict[str, list[list[float]]]) -> None:
    src = os.path.join(ROOT, "assets/art/characters/agnes/agnes_rig_data.gd")
    with open(src, encoding="utf-8") as f:
        text = f.read()
    text = text.replace("Sister Agnes rig data", "Barnaby Wick rig data")
    text = text.replace("assets/art/characters/agnes/", "assets/art/characters/barnaby/")
    start = text.index("const SHOULDERS :=")
    end = text.index("const UPPER_LEN")
    text = text[:start] + fmt_shoulders(shoulders) + "\n\n" + text[end:]
    text = text.replace(
        'const BELT := {"front": Vector2(14.0, 36.0), "back": Vector2(-14.0, 36.0), "side": Vector2(-6.0, 38.0)}',
        'const BELT := {"front": Vector2(16.0, 40.0), "back": Vector2(-16.0, 40.0), "side": Vector2(-4.0, 40.0)}',
    )
    with open(os.path.join(OUT, "barnaby_rig_data.gd"), "w", encoding="utf-8") as f:
        f.write(text)


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    drawers = {
        "front_idle": lambda f: draw_front_body(f, False),
        "front_walk": lambda f: draw_front_body(f, True),
        "back_idle": lambda f: draw_back_body(f, False),
        "back_walk": lambda f: draw_back_body(f, True),
        "side_idle": lambda f: draw_side_body(f, False),
        "side_walk": lambda f: draw_side_body(f, True),
    }
    order = ["front_idle", "front_walk", "back_idle", "back_walk", "side_idle", "side_walk"]
    body = Image.new("RGBA", (2048, 1536), (0, 0, 0, 0))
    shoulders: dict[str, list[list[float]]] = {}
    for row, name in enumerate(order):
        shoulders[name] = []
        for col in range(8):
            cell, sh = drawers[name](col)
            body.paste(cell, (col * 256, row * 256), cell)
            shoulders[name].append(sh)
    body.save(os.path.join(OUT, "barnaby_body.png"))
    paint_limb(32, 16, 6.4, 4.6).save(os.path.join(OUT, "barnaby_arm_upper.png"))
    paint_limb(50, 14, 4.8, 3.3).save(os.path.join(OUT, "barnaby_arm_fore.png"))
    draw_hand().save(os.path.join(OUT, "barnaby_arm_hand.png"))
    write_body_frames_tres()
    write_rig_data(shoulders)
    front = body.crop((0, 0, 256, 256))
    print("front idle bbox", front.getbbox())
    print("front idle shoulders", shoulders["front_idle"][0])
    print("side idle shoulders", shoulders["side_idle"][0])
    for name, row in (("front_walk", 1), ("side_walk", 5), ("back_walk", 3)):
        soles = []
        for col in range(8):
            cell = body.crop((col * 256, row * 256, (col + 1) * 256, (row + 1) * 256))
            box = cell.getbbox()
            soles.append(box[3] - 1 if box else -1)
        print(name, "sole rows", soles)
    print("wrote", OUT)


if __name__ == "__main__":
    main()
