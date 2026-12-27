#!/usr/bin/env python3
"""Build Sister Agnes modular GothRig art: body sheet, IK arms, extra guns.

Cells are 256px. Front idle hair sits on y=50 and the sole on y=250, matching
goth_body.png so player_height 112 plants her boots on the roof deck.
"""
from __future__ import annotations

import math
import os
from typing import Iterable

from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "assets/art/characters/agnes")
WEAPONS = os.path.join(OUT, "weapons")

INK = (22, 16, 26, 255)
AMBER = (245, 185, 81, 255)
SKIN = (214, 164, 140, 255)
SKIN_DK = (176, 122, 104, 255)
SKIN_HI = (236, 196, 172, 255)
VEIL = (28, 24, 34, 255)
VEIL_HI = (48, 42, 56, 255)
CREAM = (232, 220, 198, 255)
CREAM_DK = (196, 180, 156, 255)
COLLAR = (240, 234, 224, 255)
WAX = (168, 32, 44, 255)
WAX_HI = (206, 64, 72, 255)
BODICE = (46, 36, 56, 255)
BODICE_HI = (68, 52, 78, 255)
BODICE_DK = (32, 24, 40, 255)
SKIRT = (38, 30, 48, 255)
SKIRT_HI = (58, 44, 68, 255)
BELT = (168, 122, 72, 255)
BELT_DK = (112, 78, 44, 255)
BRASS = (206, 164, 78, 255)
BRASS_DK = (148, 108, 42, 255)
STOCKING = (42, 36, 44, 255)
STOCKING_HI = (62, 52, 60, 255)
BOOT = (30, 26, 32, 255)
BOOT_HI = (52, 46, 54, 255)
SOLE = (18, 16, 20, 255)
HAIR = (36, 28, 32, 255)
EYE = (42, 28, 36, 255)
IRIS = (78, 96, 118, 255)
WHITE = (236, 232, 228, 255)
GUNMETAL = (58, 56, 64, 255)
GUNMETAL_HI = (92, 90, 100, 255)
WOOD = (112, 72, 42, 255)
WOOD_HI = (148, 102, 62, 255)
BRASS_GUN = (188, 146, 68, 255)
TEAL = (72, 168, 176, 255)
PUMPKIN = (214, 112, 36, 255)
WAX_CANDLE = (236, 214, 168, 255)
TOAST = (196, 142, 72, 255)


def new_cell() -> Image.Image:
    return Image.new("RGBA", (256, 256), (0, 0, 0, 0))


def px(im: Image.Image):
    return im.load()


def put(im: Image.Image, x: int, y: int, color) -> None:
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), color)


def fill_ellipse(im: Image.Image, box, color) -> None:
    ImageDraw.Draw(im).ellipse(box, fill=color)


def fill_rect(im: Image.Image, box, color) -> None:
    ImageDraw.Draw(im).rectangle(box, fill=color)


def fill_poly(im: Image.Image, pts, color) -> None:
    ImageDraw.Draw(im).polygon(pts, fill=color)


def outline_and_rim(im: Image.Image) -> None:
    src = im.copy()
    sp = src.load()
    dp = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            if sp[x, y][3] < 20:
                continue
            edge = False
            left_edge = False
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + dx, y + dy
                if nx < 0 or ny < 0 or nx >= w or ny >= h or sp[nx, ny][3] < 20:
                    edge = True
                    if dx == -1:
                        left_edge = True
            if edge:
                dp[x, y] = INK
            else:
                # warm amber rim one pixel in from the ink, on the lit left/top contour
                lit = False
                for dx, dy in ((-1, 0), (0, -1), (-1, -1)):
                    nx, ny = x + dx, y + dy
                    if nx < 0 or ny < 0 or nx >= w or ny >= h or sp[nx, ny][3] < 20:
                        lit = True
                        break
                    # neighbor is an outline pixel
                    nnx, nny = nx + dx, ny + dy
                    if nnx < 0 or nny < 0 or nnx >= w or nny >= h or sp[nnx, nny][3] < 20:
                        lit = True
                        break
                if lit:
                    r, g, b, a = sp[x, y]
                    dp[x, y] = (
                        min(255, int(r * 0.50 + AMBER[0] * 0.50)),
                        min(255, int(g * 0.50 + AMBER[1] * 0.50)),
                        min(255, int(b * 0.50 + AMBER[2] * 0.50)),
                        255,
                    )


def bob_of(frame: int, walk: bool) -> int:
    if walk:
        return [0, -1, -2, -1, 0, -1, -2, -1][frame]
    return [0, 0, -1, -1, -2, -1, -1, 0][frame]


def draw_boot(im: Image.Image, x: int, y: int, facing: str, flip: int = 1) -> None:
    # buckled combat boot; sole lands on y+22 so deck contact stays solid
    if facing == "side":
        fill_rect(im, (x + 2, y - 10, x + 14, y + 8), BOOT)
        fill_ellipse(im, (x + 1, y - 12, x + 15, y + 2), BOOT)
        fill_rect(im, (x + 2, y + 4, x + 16, y + 17), BOOT)
        fill_rect(im, (x + 12, y + 11, x + 23, y + 18), BOOT)
        fill_ellipse(im, (x + 18, y + 12, x + 26, y + 20), BOOT)
        fill_rect(im, (x + 3, y + 19, x + 26, y + 22), SOLE)
        fill_rect(im, (x + 3, y - 6, x + 14, y - 4), BRASS)
        fill_rect(im, (x + 3, y + 2, x + 14, y + 4), BRASS_DK)
        fill_rect(im, (x + 4, y + 10, x + 13, y + 12), BRASS)
        put(im, x + 8, y - 5, BRASS_DK)
        put(im, x + 3, y - 9, BOOT_HI)
        put(im, x + 17, y + 14, BOOT_HI)
        put(im, x + 20, y + 16, BOOT_HI)
    else:
        fill_rect(im, (x + 2, y - 10, x + 14, y + 8), BOOT)
        fill_ellipse(im, (x + 1, y - 12, x + 15, y + 2), BOOT)
        fill_rect(im, (x + 1, y + 4, x + 15, y + 17), BOOT)
        fill_ellipse(im, (x, y + 14, x + 16, y + 21), BOOT)
        fill_rect(im, (x - 1, y + 19, x + 17, y + 22), SOLE)
        fill_rect(im, (x + 3, y - 6, x + 13, y - 4), BRASS)
        fill_rect(im, (x + 3, y + 2, x + 13, y + 4), BRASS_DK)
        fill_rect(im, (x + 3, y + 10, x + 13, y + 12), BRASS)
        put(im, x + 8, y - 5, BRASS_DK)
        put(im, x + 3, y - 9, BOOT_HI)
        put(im, x + 12, y + 15, BOOT_HI)


def draw_eye(im: Image.Image, x: int, y: int, facing_right: bool = True) -> None:
    # open stern eye: white sclera, blue-grey iris, pupil, highlight. Never a dark block.
    fill_rect(im, (x, y + 1, x + 6, y + 4), WHITE)
    fill_rect(im, (x + 1, y, x + 5, y), WHITE)
    iris = x + (3 if facing_right else 2)
    fill_rect(im, (iris, y + 1, iris + 1, y + 3), IRIS)
    put(im, iris + (1 if facing_right else 0), y + 2, EYE)
    put(im, iris + (1 if facing_right else 0), y + 3, EYE)
    put(im, x + (1 if facing_right else 5), y + 1, (255, 255, 255, 255))
    fill_rect(im, (x, y - 1, x + 6, y - 1), HAIR)
    # angled brow, inner end lower
    put(im, x, y - 2, HAIR)
    put(im, x + 1, y - 2, HAIR)
    put(im, x + 2, y - 3, HAIR)
    put(im, x + 3, y - 3, HAIR)
    put(im, x + 4, y - 3, HAIR)
    put(im, x + 5, y - 3, HAIR)


def draw_front_body(frame: int, walk: bool) -> Image.Image:
    im = new_cell()
    b = bob_of(frame, walk)
    if walk:
        phase = frame / 8.0 * math.tau
        left_dx = int(round(math.sin(phase) * 6))
        right_dx = int(round(math.sin(phase + math.pi) * 6))
        left_lift = 3 if math.sin(phase) > 0.2 else 0
        right_lift = 3 if math.sin(phase + math.pi) > 0.2 else 0
    else:
        left_dx = right_dx = 0
        left_lift = right_lift = 0

    draw_boot(im, 106 + left_dx, 228 - left_lift, "front")
    draw_boot(im, 134 + right_dx, 228 - right_lift, "front")
    # tapered legs: fuller thigh, narrower calf, knee left bare above the boot
    fill_poly(im, [
        (108 + left_dx, 188 + b), (122 + left_dx, 188 + b),
        (120 + left_dx, 214 - left_lift), (111 + left_dx, 228 - left_lift),
        (109 + left_dx, 214 - left_lift),
    ], STOCKING)
    fill_poly(im, [
        (134 + right_dx, 188 + b), (148 + right_dx, 188 + b),
        (147 + right_dx, 214 - right_lift), (145 + right_dx, 228 - right_lift),
        (136 + right_dx, 214 - right_lift),
    ], STOCKING)
    fill_rect(im, (111 + left_dx, 196 + b, 113 + left_dx, 214 - left_lift), STOCKING_HI)
    fill_rect(im, (137 + right_dx, 196 + b, 139 + right_dx, 214 - right_lift), STOCKING_HI)
    fill_ellipse(im, (109 + left_dx, 182 + b, 123 + left_dx, 198 - left_lift + b), SKIN)
    fill_ellipse(im, (133 + right_dx, 182 + b, 147 + right_dx, 198 - right_lift + b), SKIN)

    # flared pleated mini-habit with a curved hem
    fill_poly(im, [(114, 158 + b), (142, 158 + b), (156, 180 + b), (150, 194 + b), (106, 194 + b), (100, 180 + b)], SKIRT)
    fill_ellipse(im, (100, 178 + b, 156, 198 + b), SKIRT)
    for i, x in enumerate(range(108, 150, 6)):
        fill_rect(im, (x, 166 + b, x + 1, 190 + b), SKIRT_HI if i % 2 == 0 else BODICE_DK)

    fill_rect(im, (114, 150 + b, 142, 160 + b), BELT)
    fill_rect(im, (114, 150 + b, 142, 153 + b), BELT_DK)
    fill_rect(im, (124, 151 + b, 132, 159 + b), BRASS)
    fill_ellipse(im, (102, 152 + b, 114, 166 + b), BELT_DK)
    fill_ellipse(im, (142, 152 + b, 154, 166 + b), BELT_DK)

    # pinched waist, soft bust, bare shoulders left open for IK arms
    fill_poly(im, [(118, 114 + b), (138, 114 + b), (146, 128 + b), (140, 152 + b), (116, 152 + b), (110, 128 + b)], BODICE)
    fill_ellipse(im, (116, 124 + b, 140, 144 + b), BODICE_HI)
    fill_ellipse(im, (114, 116 + b, 128, 132 + b), BODICE)
    fill_ellipse(im, (128, 116 + b, 142, 132 + b), BODICE)
    fill_ellipse(im, (106, 110 + b, 122, 124 + b), BODICE)
    fill_ellipse(im, (134, 110 + b, 150, 124 + b), BODICE)

    # crisp white collar under the jaw, with a small red seal
    fill_poly(im, [(116, 100 + b), (140, 100 + b), (144, 112 + b), (128, 118 + b), (112, 112 + b)], COLLAR)
    fill_ellipse(im, (116, 98 + b, 140, 112 + b), WHITE)
    fill_rect(im, (120, 106 + b, 136, 112 + b), CREAM)
    fill_ellipse(im, (132, 108 + b, 142, 118 + b), WAX)
    fill_ellipse(im, (134, 110 + b, 140, 116 + b), WAX_HI)

    fill_rect(im, (124, 94 + b, 132, 104 + b), SKIN)

    # short curved veil with shoulder drapes, cream coif rim, white headband, open face
    fill_ellipse(im, (110, 50 + b, 146, 70 + b), VEIL)
    fill_poly(im, [(112, 56 + b), (144, 56 + b), (150, 74 + b), (148, 96 + b), (140, 100 + b), (138, 78 + b), (118, 78 + b), (116, 100 + b), (108, 96 + b), (106, 74 + b)], VEIL)
    fill_ellipse(im, (114, 66 + b, 142, 100 + b), CREAM)
    fill_rect(im, (116, 62 + b, 140, 68 + b), WHITE)
    fill_rect(im, (118, 63 + b, 138, 66 + b), COLLAR)
    fill_ellipse(im, (118, 68 + b, 138, 92 + b), SKIN)
    fill_ellipse(im, (120, 84 + b, 136, 98 + b), SKIN)
    fill_ellipse(im, (123, 92 + b, 133, 100 + b), SKIN)
    put(im, 119, 84 + b, WAX_HI)
    put(im, 137, 84 + b, WAX_HI)
    fill_rect(im, (118, 52 + b, 138, 55 + b), VEIL_HI)
    return im


def draw_back_body(frame: int, walk: bool) -> Image.Image:
    im = new_cell()
    b = bob_of(frame, walk)
    if walk:
        phase = frame / 8.0 * math.tau
        left_dx = int(round(math.sin(phase) * 6))
        right_dx = int(round(math.sin(phase + math.pi) * 6))
        left_lift = 3 if math.sin(phase) > 0.2 else 0
        right_lift = 3 if math.sin(phase + math.pi) > 0.2 else 0
    else:
        left_dx = right_dx = 0
        left_lift = right_lift = 0

    draw_boot(im, 106 + left_dx, 228 - left_lift, "front")
    draw_boot(im, 134 + right_dx, 228 - right_lift, "front")
    fill_poly(im, [
        (108 + left_dx, 188 + b), (122 + left_dx, 188 + b),
        (120 + left_dx, 214 - left_lift), (111 + left_dx, 228 - left_lift),
        (109 + left_dx, 214 - left_lift),
    ], STOCKING)
    fill_poly(im, [
        (134 + right_dx, 188 + b), (148 + right_dx, 188 + b),
        (147 + right_dx, 214 - right_lift), (145 + right_dx, 228 - right_lift),
        (136 + right_dx, 214 - right_lift),
    ], STOCKING)
    fill_ellipse(im, (109 + left_dx, 182 + b, 123 + left_dx, 198 + b), SKIN)
    fill_ellipse(im, (133 + right_dx, 182 + b, 147 + right_dx, 198 + b), SKIN)

    fill_poly(im, [(114, 158 + b), (142, 158 + b), (156, 180 + b), (150, 194 + b), (106, 194 + b), (100, 180 + b)], SKIRT)
    fill_ellipse(im, (100, 178 + b, 156, 198 + b), SKIRT)
    for i, x in enumerate(range(108, 150, 6)):
        fill_rect(im, (x, 166 + b, x + 1, 190 + b), SKIRT_HI if i % 2 == 0 else BODICE_DK)

    fill_rect(im, (114, 150 + b, 142, 160 + b), BELT)
    fill_rect(im, (124, 151 + b, 132, 159 + b), BRASS)
    fill_ellipse(im, (102, 152 + b, 114, 166 + b), BELT_DK)
    fill_ellipse(im, (142, 152 + b, 154, 166 + b), BELT_DK)

    fill_poly(im, [(118, 114 + b), (138, 114 + b), (146, 128 + b), (140, 152 + b), (116, 152 + b), (110, 128 + b)], BODICE)
    fill_rect(im, (122, 122 + b, 134, 146 + b), BODICE_DK)
    fill_ellipse(im, (106, 110 + b, 122, 124 + b), BODICE)
    fill_ellipse(im, (134, 110 + b, 150, 124 + b), BODICE)

    fill_rect(im, (124, 94 + b, 132, 104 + b), SKIN)
    fill_ellipse(im, (112, 50 + b, 144, 70 + b), VEIL)
    fill_poly(im, [(114, 56 + b), (142, 56 + b), (146, 78 + b), (142, 94 + b), (114, 94 + b), (110, 78 + b)], VEIL)
    fill_rect(im, (118, 52 + b, 138, 54 + b), VEIL_HI)
    fill_rect(im, (116, 88 + b, 140, 96 + b), WHITE)
    fill_rect(im, (118, 62 + b, 138, 66 + b), WHITE)
    fill_rect(im, (118, 52 + b, 138, 54 + b), VEIL_HI)
    fill_rect(im, (118, 94 + b, 138, 102 + b), CREAM)
    return im


def draw_side_body(frame: int, walk: bool) -> Image.Image:
    im = new_cell()
    b = bob_of(frame, walk)
    if walk:
        phase = frame / 8.0 * math.tau
        front_dx = int(round(math.sin(phase) * 10))
        back_dx = int(round(math.sin(phase + math.pi) * 10))
        front_lift = 4 if math.sin(phase) > 0.2 else 0
        back_lift = 4 if math.sin(phase + math.pi) > 0.2 else 0
    else:
        front_dx = 4
        back_dx = -6
        front_lift = back_lift = 0

    # facing right: rear boot left, lead boot right
    draw_boot(im, 100 + back_dx, 228 - back_lift, "side")
    draw_boot(im, 118 + front_dx, 228 - front_lift, "side")
    fill_poly(im, [
        (104 + back_dx, 188 + b), (116 + back_dx, 188 + b),
        (114 + back_dx, 214 - back_lift), (106 + back_dx, 228 - back_lift),
        (103 + back_dx, 214 - back_lift),
    ], STOCKING)
    fill_poly(im, [
        (122 + front_dx, 188 + b), (134 + front_dx, 188 + b),
        (133 + front_dx, 214 - front_lift), (126 + front_dx, 228 - front_lift),
        (122 + front_dx, 214 - front_lift),
    ], STOCKING)
    fill_ellipse(im, (104 + back_dx, 182 + b, 116 + back_dx, 198 + b), SKIN)
    fill_ellipse(im, (122 + front_dx, 182 + b, 134 + front_dx, 198 + b), SKIN)

    fill_poly(im, [(110, 158 + b), (138, 156 + b), (152, 180 + b), (146, 194 + b), (102, 194 + b), (98, 180 + b)], SKIRT)
    fill_ellipse(im, (98, 176 + b, 152, 198 + b), SKIRT)
    for x in range(106, 144, 6):
        fill_rect(im, (x, 166 + b, x + 1, 190 + b), SKIRT_HI)

    fill_rect(im, (110, 150 + b, 138, 160 + b), BELT)
    fill_rect(im, (126, 151 + b, 136, 159 + b), BRASS)
    fill_ellipse(im, (102, 152 + b, 114, 164 + b), BELT_DK)

    # Back stays behind the tucked shoulder caps; waist pinches, chest stays forward.
    fill_poly(im, [(106, 114 + b), (132, 110 + b), (146, 128 + b), (138, 152 + b), (114, 152 + b), (108, 136 + b)], BODICE)
    fill_ellipse(im, (118, 120 + b, 136, 144 + b), BODICE_HI)
    fill_ellipse(im, (126, 112 + b, 146, 130 + b), BODICE)

    fill_poly(im, [(116, 98 + b), (140, 98 + b), (144, 112 + b), (116, 116 + b)], COLLAR)
    fill_ellipse(im, (118, 96 + b, 140, 110 + b), WHITE)
    fill_ellipse(im, (130, 106 + b, 140, 116 + b), WAX)

    fill_rect(im, (124, 92 + b, 134, 102 + b), SKIN)

    fill_ellipse(im, (112, 50 + b, 140, 68 + b), VEIL)
    fill_poly(im, [(114, 56 + b), (136, 56 + b), (140, 72 + b), (136, 94 + b), (122, 98 + b), (114, 90 + b), (110, 72 + b)], VEIL)
    fill_rect(im, (118, 62 + b, 138, 68 + b), WHITE)
    fill_ellipse(im, (122, 68 + b, 140, 94 + b), SKIN)
    fill_ellipse(im, (124, 86 + b, 138, 98 + b), SKIN)
    fill_ellipse(im, (128, 92 + b, 136, 100 + b), SKIN)
    fill_poly(im, [(138, 80 + b), (144, 84 + b), (138, 88 + b)], SKIN)
    fill_rect(im, (116, 52 + b, 132, 55 + b), VEIL_HI)
    return im


def stamp_face(im: Image.Image, facing: str, frame: int, walk: bool) -> None:
    # Draw eyes and mouth after the outline so brows stay one pixel tall.
    b = bob_of(frame, walk)
    if facing == "front":
        draw_eye(im, 118, 75 + b, True)
        draw_eye(im, 131, 75 + b, False)
        put(im, 127, 84 + b, SKIN_DK)
        put(im, 128, 85 + b, SKIN_DK)
        fill_rect(im, (125, 91 + b, 131, 91 + b), WAX)
        put(im, 127, 90 + b, WAX_HI)
    elif facing == "side":
        draw_eye(im, 130, 76 + b, True)
        put(im, 140, 84 + b, SKIN_DK)
        put(im, 136, 91 + b, WAX)
        put(im, 137, 91 + b, WAX)
        put(im, 138, 90 + b, WAX_HI)


def finish_cell(im: Image.Image) -> Image.Image:
    outline_and_rim(im)
    return im


def build_body_sheet() -> Image.Image:
    sheet = Image.new("RGBA", (2048, 1536), (0, 0, 0, 0))
    rows = [
        ("front", False),
        ("front", True),
        ("back", False),
        ("back", True),
        ("side", False),
        ("side", True),
    ]
    drawers = {"front": draw_front_body, "back": draw_back_body, "side": draw_side_body}
    for row, (facing, walk) in enumerate(rows):
        for frame in range(8):
            cell = finish_cell(drawers[facing](frame, walk))
            stamp_face(cell, facing, frame, walk)
            sheet.paste(cell, (frame * 256, row * 256), cell)
    return sheet


def draw_capsule(w: int, h: int, fill, shade, hi) -> Image.Image:
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    # rounded capsule with darker underside, matching goth arm topology
    fill_ellipse(im, (0, 1, h - 1, h - 2), fill)
    fill_ellipse(im, (w - h, 1, w - 1, h - 2), fill)
    fill_rect(im, (h // 2, 1, w - h // 2, h - 2), fill)
    fill_rect(im, (h // 2, h // 2 + 1, w - h // 2, h - 3), shade)
    fill_rect(im, (h // 2, 2, w - h // 2, 4), hi)
    outline_and_rim(im)
    # Joint caps stay bare skin: no ink ring and no amber rim, so overlapping
    # shoulder/elbow circles read as one continuous arm.
    px = im.load()
    r = h // 2
    for cy, cx in ((r, r), (r, w - r)):
        for y in range(h):
            for x in range(w):
                if (x - cx) ** 2 + (y - cy) ** 2 <= (r + 1) ** 2 and px[x, y][3] > 20:
                    col = px[x, y][:3]
                    if col == INK[:3] or col == AMBER[:3] or (
                        col[0] > 180 and col[1] > 140 and col[2] < 140
                    ):
                        px[x, y] = fill if y < cy else shade
    return im


def draw_hand() -> Image.Image:
    im = Image.new("RGBA", (18, 18), (0, 0, 0, 0))
    fill_ellipse(im, (1, 1, 16, 16), SKIN)
    fill_ellipse(im, (3, 8, 15, 16), SKIN_DK)
    fill_ellipse(im, (4, 3, 10, 8), SKIN_HI)
    outline_and_rim(im)
    # soften the wrist rim so the hand seats on the forearm without a dark ring
    px = im.load()
    for y in range(18):
        for x in range(18):
            col = px[x, y][:3]
            if (x - 9) ** 2 + (y - 9) ** 2 <= 49 and px[x, y][3] > 20 and (
                col == INK[:3] or (col[0] > 180 and col[1] > 140 and col[2] < 140)
            ):
                edge = False
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if nx < 0 or ny < 0 or nx >= 18 or ny >= 18 or px[nx, ny][3] < 20:
                        edge = True
                        break
                if not edge:
                    px[x, y] = SKIN
    return im


def write_body_frames_tres() -> None:
    lines = [
        '[gd_resource type="SpriteFrames" load_steps=50 format=3]',
        "",
        '[ext_resource type="Texture2D" path="res://assets/art/characters/agnes/agnes_body.png" id="1_sheet"]',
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
        frames = []
        for i in range(8):
            frames.append(
                '{\n"duration": 1.0,\n"texture": SubResource("AtlasTexture_%d")\n}' % (start + i)
            )
        chunk = '"frames": [%s],\n"loop": true,\n"name": &"%s",\n"speed": %.1f\n}' % (
            ", ".join(frames),
            name,
            speed,
        )
        chunks.append(chunk)
    lines.append(", {\n".join(chunks))
    lines.append("]")
    path = os.path.join(OUT, "agnes_body_frames.tres")
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")


# --- extra guns -----------------------------------------------------------

GUN_SPECS = {
    "rifle": {
        "grip": (40.0, 3.0),
        "support": (58.0, 1.0),
        "muzzle": (92.0, -6.0),
        "reload_item": "pmag",
        "drop": "pmag",
        "kind": "rifle",
    },
    "blunderbuss": {
        "grip": (36.0, 4.0),
        "support": (56.0, 2.0),
        "muzzle": (84.0, -4.0),
        "reload_item": "shells2",
        "drop": "redshell",
        "kind": "blunder",
    },
    "tesla": {
        "grip": (38.0, 3.0),
        "support": (56.0, 1.0),
        "muzzle": (86.0, -5.0),
        "reload_item": "battery",
        "drop": "brass",
        "kind": "tesla",
    },
    "censer": {
        "grip": (34.0, 6.0),
        "support": (48.0, 10.0),
        "muzzle": (62.0, 18.0),
        "reload_item": "incense",
        "drop": "",
        "kind": "censer",
    },
    "pumpkin": {
        "grip": (34.0, 4.0),
        "support": (54.0, 2.0),
        "muzzle": (80.0, -2.0),
        "reload_item": "gourd",
        "drop": "",
        "kind": "pumpkin",
    },
    "organ": {
        "grip": (30.0, 6.0),
        "support": (52.0, 4.0),
        "muzzle": (84.0, -8.0),
        "reload_item": "pipe",
        "drop": "",
        "kind": "organ",
    },
    "chandelier": {
        "grip": (32.0, 5.0),
        "support": (54.0, 2.0),
        "muzzle": (88.0, -4.0),
        "reload_item": "candle",
        "drop": "",
        "kind": "chandelier",
    },
    "phonograph": {
        "grip": (34.0, 4.0),
        "support": (54.0, 0.0),
        "muzzle": (84.0, -6.0),
        "reload_item": "vinyl",
        "drop": "",
        "kind": "phonograph",
    },
    "toaster": {
        "grip": (34.0, 5.0),
        "support": (54.0, 2.0),
        "muzzle": (80.0, -3.0),
        "reload_item": "toast",
        "drop": "",
        "kind": "toaster",
    },
}


def gun_canvas() -> tuple[Image.Image, ImageDraw.ImageDraw]:
    im = new_cell()
    return im, ImageDraw.Draw(im)


def draw_gun(kind: str, bob: float, recoil: float, reload_t: float, flash: bool) -> Image.Image:
    im, d = gun_canvas()
    ox = 128 - recoil * 6
    oy = 128 + bob + reload_t * 8
    tilt = reload_t * 10

    def R(x, y):
        # local gun space (right, down) -> cell, slight reload dip
        return (ox + x, oy + y + tilt * 0.15)

    def rect(x0, y0, x1, y1, color):
        a = R(x0, y0)
        b = R(x1, y1)
        d.rectangle([min(a[0], b[0]), min(a[1], b[1]), max(a[0], b[0]), max(a[1], b[1])], fill=color)

    def ell(x0, y0, x1, y1, color):
        a = R(x0, y0)
        b = R(x1, y1)
        d.ellipse([min(a[0], b[0]), min(a[1], b[1]), max(a[0], b[0]), max(a[1], b[1])], fill=color)

    if kind == "rifle":
        rect(18, 0, 40, 8, WOOD)
        rect(38, -2, 88, 4, GUNMETAL)
        rect(40, -3, 86, -1, GUNMETAL_HI)
        rect(36, 4, 44, 14, WOOD)
        rect(50, 3, 58, 12, GUNMETAL)  # mag
        if reload_t > 0.35:
            rect(50, 8, 58, 18, GUNMETAL)
        rect(86, -3, 94, 3, GUNMETAL_HI)
    elif kind == "blunder":
        rect(16, 1, 38, 9, WOOD)
        rect(36, -1, 70, 6, GUNMETAL)
        d.polygon([R(68, -2), R(86, -10), R(86, 10), R(68, 6)], fill=GUNMETAL_HI)
        rect(34, 5, 42, 14, WOOD)
        if reload_t > 0.4:
            rect(70, -2, 78, 4, BRASS_GUN)
    elif kind == "tesla":
        rect(18, 1, 40, 9, GUNMETAL)
        rect(38, -3, 78, 6, GUNMETAL)
        ell(70, -10, 90, 10, TEAL)
        ell(74, -6, 86, 6, (180, 240, 245, 255))
        rect(36, 5, 44, 14, GUNMETAL)
        rect(48, 4, 58, 12, (40, 80, 90, 255))
        if reload_t > 0.4:
            rect(48, 10, 58, 18, TEAL)
    elif kind == "censer":
        rect(28, 2, 40, 8, BRASS_GUN)
        # chain
        for i in range(6):
            ell(38 + i * 3, 6 + i * 2, 42 + i * 3, 10 + i * 2, BRASS_DK)
        ell(50, 16, 68, 34, BRASS_GUN)
        ell(54, 20, 64, 30, (80, 50, 24, 255))
        if flash:
            ell(56, 12, 64, 20, AMBER)
    elif kind == "pumpkin":
        rect(16, 2, 38, 10, WOOD)
        rect(36, -2, 70, 8, GUNMETAL)
        ell(62, -10, 84, 12, PUMPKIN)
        rect(70, -12, 74, -8, (60, 90, 40, 255))
        rect(34, 6, 42, 15, WOOD)
        if reload_t > 0.45:
            ell(48, 8, 62, 22, PUMPKIN)
    elif kind == "organ":
        rect(12, 0, 36, 16, WOOD)
        rect(34, -10, 78, 12, WOOD_HI)
        for i, x in enumerate(range(40, 76, 6)):
            rect(x, -14 - (i % 3), x + 4, 0, BRASS_GUN)
        rect(28, 8, 38, 18, WOOD)
        if flash:
            rect(78, -8, 86, 4, AMBER)
    elif kind == "chandelier":
        rect(14, 4, 36, 14, BRASS_DK)
        rect(34, -2, 78, 10, BRASS_GUN)
        ell(70, -10, 92, 12, BRASS)
        rect(40, -12, 44, -2, WAX_CANDLE)
        rect(52, -14, 56, -2, WAX_CANDLE)
        rect(64, -12, 68, -2, WAX_CANDLE)
        rect(30, 8, 40, 18, BRASS_DK)
        if reload_t > 0.4:
            rect(46, 8, 50, 20, WAX_CANDLE)
    elif kind == "phonograph":
        rect(16, 2, 38, 12, WOOD)
        rect(36, -4, 70, 10, GUNMETAL)
        ell(48, -16, 72, 8, (28, 24, 30, 255))
        ell(56, -8, 64, 0, BRASS)
        d.polygon([R(68, -6), R(86, -14), R(86, 8), R(68, 6)], fill=BRASS_GUN)
        rect(32, 8, 40, 16, WOOD)
        if reload_t > 0.4:
            ell(40, 8, 56, 24, (28, 24, 30, 255))
    elif kind == "toaster":
        rect(16, 4, 36, 14, GUNMETAL)
        rect(34, -6, 72, 12, (70, 68, 74, 255))
        rect(38, -2, 50, 8, (20, 18, 22, 255))
        rect(54, -2, 66, 8, (20, 18, 22, 255))
        rect(72, -2, 82, 6, BRASS_GUN)
        rect(32, 10, 42, 18, GUNMETAL)
        if reload_t > 0.4:
            rect(42, 8, 54, 16, TOAST)
        if flash:
            rect(80, -4, 90, 6, AMBER)

    if flash and kind not in ("censer", "organ", "toaster"):
        mx, my = GUN_SPECS[[k for k, v in GUN_SPECS.items() if v["kind"] == kind][0]]["muzzle"]
        ell(mx - 2, my - 6, mx + 10, my + 6, AMBER)
        ell(mx + 2, my - 3, mx + 8, my + 3, WHITE)

    outline_and_rim(im)
    return im


def sheet_for_gun(gun_id: str) -> Image.Image:
    spec = GUN_SPECS[gun_id]
    kind = spec["kind"]
    aim_n, shoot_n, reload_n = 8, 10, 18
    cols = max(aim_n, shoot_n, reload_n)
    sheet = Image.new("RGBA", (cols * 256, 768), (0, 0, 0, 0))
    for i in range(aim_n):
        bob = math.sin(i / aim_n * math.tau) * 1.0
        cell = draw_gun(kind, bob, 0.0, 0.0, False)
        sheet.paste(cell, (i * 256, 0), cell)
    for i in range(shoot_n):
        t = i / max(shoot_n - 1, 1)
        recoil = math.sin(min(t * 2.2, 1.0) * math.pi) * (0.2 if i == 0 else 1.0)
        if i == 0:
            recoil = 0.0
        flash = i == 1
        cell = draw_gun(kind, 0.0, recoil, 0.0, flash)
        sheet.paste(cell, (i * 256, 256), cell)
    for i in range(reload_n):
        t = i / max(reload_n - 1, 1)
        # dip down then back up
        if t < 0.25:
            rt = t / 0.25
        elif t < 0.75:
            rt = 1.0
        else:
            rt = 1.0 - (t - 0.75) / 0.25
        cell = draw_gun(kind, 0.0, 0.15, rt, False)
        sheet.paste(cell, (i * 256, 512), cell)
    return sheet


def write_gun_frames_tres(gun_id: str, aim_n: int, shoot_n: int, reload_n: int) -> None:
    cols = max(aim_n, shoot_n, reload_n)
    total = aim_n + shoot_n + reload_n
    lines = [
        f'[gd_resource type="SpriteFrames" load_steps={total + 2} format=3]',
        "",
        f'[ext_resource type="Texture2D" path="res://assets/art/characters/agnes/weapons/{gun_id}.png" id="1_sheet"]',
        "",
    ]
    idx = 0
    mapping = []
    for row, count in ((0, aim_n), (1, shoot_n), (2, reload_n)):
        row_ids = []
        for col in range(count):
            lines += [
                f'[sub_resource type="AtlasTexture" id="AtlasTexture_{idx}"]',
                'atlas = ExtResource("1_sheet")',
                f"region = Rect2({col * 256}, {row * 256}, 256, 256)",
                "",
            ]
            row_ids.append(idx)
            idx += 1
        mapping.append(row_ids)
    lines.append("[resource]")
    lines.append("animations = [{")
    chunks = []
    names = [("aim", mapping[0], True, 8.0), ("shoot", mapping[1], False, 30.0), ("reload", mapping[2], False, 22.0)]
    for name, ids, loop, speed in names:
        frames = [
            '{\n"duration": 1.0,\n"texture": SubResource("AtlasTexture_%d")\n}' % i for i in ids
        ]
        chunks.append(
            '"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %.1f\n}'
            % (", ".join(frames), "true" if loop else "false", name, speed)
        )
    lines.append(", {\n".join(chunks))
    lines.append("]")
    with open(os.path.join(WEAPONS, f"{gun_id}_frames.tres"), "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")


def draw_item(name: str) -> Image.Image:
    sizes = {
        "battery": (10, 14),
        "incense": (8, 12),
        "gourd": (14, 14),
        "pipe": (6, 16),
        "candle": (6, 14),
        "vinyl": (14, 14),
        "toast": (12, 10),
    }
    w, h = sizes[name]
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if name == "battery":
        d.rectangle((1, 2, w - 2, h - 2), fill=TEAL)
        d.rectangle((3, 0, w - 4, 2), fill=BRASS)
    elif name == "incense":
        d.rectangle((2, 1, w - 3, h - 2), fill=WAX_CANDLE)
        d.ellipse((1, 0, w - 2, 4), fill=AMBER)
    elif name == "gourd":
        d.ellipse((1, 2, w - 2, h - 2), fill=PUMPKIN)
        d.rectangle((w // 2 - 1, 0, w // 2 + 1, 3), fill=(60, 90, 40, 255))
    elif name == "pipe":
        d.rectangle((1, 0, w - 2, h - 1), fill=BRASS_GUN)
    elif name == "candle":
        d.rectangle((1, 3, w - 2, h - 1), fill=WAX_CANDLE)
        d.ellipse((1, 0, w - 2, 5), fill=AMBER)
    elif name == "vinyl":
        d.ellipse((0, 0, w - 1, h - 1), fill=(28, 24, 30, 255))
        d.ellipse((5, 5, 9, 9), fill=BRASS)
    elif name == "toast":
        d.rectangle((1, 1, w - 2, h - 2), fill=TOAST)
        d.rectangle((2, 2, w - 3, 4), fill=(220, 176, 96, 255))
    outline_and_rim(im)
    return im


def fmt_row(vals: Iterable[float]) -> str:
    return "[" + ", ".join(f"{v:.1f}" if isinstance(v, float) else str(v) for v in vals) + "]"


def hands_for(gun_id: str) -> dict:
    spec = GUN_SPECS[gun_id]
    gx, gy = spec["grip"]
    sx, sy = spec["support"]
    aim = []
    for i in range(8):
        bob = math.sin(i / 8.0 * math.tau) * 0.7
        aim.append([gx, gy + bob, sx, sy + bob, 0.0, 0.0, 0.0])
    shoot = []
    for i in range(10):
        kick = 0.0 if i == 0 else max(0.0, 4.0 - i * 0.45)
        shoot.append([gx - kick, gy, sx - kick, sy, 0.0, 0.0, 0.0])
    reload = []
    for i in range(18):
        t = i / 17.0
        if t < 0.2:
            belt = 0.0
            hx, hy = gx - 4, gy
            ix, iy = sx - 4, sy
        elif t < 0.45:
            belt = (t - 0.2) / 0.25
            hx, hy = gx - 8, gy
            ix, iy = sx, sy
        elif t < 0.7:
            belt = 1.0
            hx, hy = gx - 8, gy
            ix, iy = sx, sy
        elif t < 0.88:
            belt = 1.0 - (t - 0.7) / 0.18
            hx, hy = gx - 6, gy
            ix, iy = sx - 2, sy + 4
        else:
            belt = 0.0
            hx, hy = gx, gy
            ix, iy = sx, sy
        reload.append([hx, hy, ix, iy, round(belt, 2), 2.0, -2.8])
    return {"aim": aim, "shoot": shoot, "reload": reload}


def held_for(gun_id: str) -> dict:
    item = GUN_SPECS[gun_id]["reload_item"]
    aim = [""] * 8
    shoot = [""] * 10
    reload = []
    for i in range(18):
        if 8 <= i <= 12:
            reload.append([item, -8.0])
        else:
            reload.append("")
    return {"aim": aim, "shoot": shoot, "reload": reload}


def drops_for(gun_id: str) -> dict:
    drop = GUN_SPECS[gun_id]["drop"]
    reload = []
    if drop:
        reload = [[3, drop, 36.0, 12.0, -28.0]]
    return {"aim": [], "shoot": [], "reload": reload}


def write_rig_data() -> None:
    # Reuse goth shoulder/arm/belt numbers so the shared IK solve still lands.
    goth_path = os.path.join(ROOT, "assets/art/characters/goth/goth_rig_data.gd")
    with open(goth_path, encoding="utf-8") as f:
        goth = f.read()
    # Keep the goth tables through ITEM_ROOT / SHOT_FRAME, then rewrite weapon books.
    head = goth.split("const HANDS :=")[0]
    head = head.replace("Goth rig data", "Sister Agnes rig data")
    head = head.replace("assets/art/characters/goth/", "assets/art/characters/agnes/")
    # extend weapon order / muzzles / items
    extra_muzzles = ", ".join(
        f'"{gid}": Vector2({spec["muzzle"][0]}, {spec["muzzle"][1]})' for gid, spec in GUN_SPECS.items()
    )
    head = head.replace(
        'const WEAPON_ORDER := ["pistol", "revolver", "sawed_off", "smg", "pump", "crossbow"]',
        'const WEAPON_ORDER := ["pistol", "revolver", "sawed_off", "smg", "pump", "crossbow", "rifle", "blunderbuss", "tesla", "censer", "pumpkin", "organ", "chandelier", "phonograph", "toaster"]',
    )
    head = head.replace(
        'const MUZZLES := {"pistol": Vector2(66.67, -9.43), "revolver": Vector2(85.2, -7.6), "sawed_off": Vector2(80.4, -4.4), "smg": Vector2(72.8, -6.2), "pump": Vector2(82.0, -6.4), "crossbow": Vector2(86.4, -9.6)}',
        'const MUZZLES := {"pistol": Vector2(66.67, -9.43), "revolver": Vector2(85.2, -7.6), "sawed_off": Vector2(80.4, -4.4), "smg": Vector2(72.8, -6.2), "pump": Vector2(82.0, -6.4), "crossbow": Vector2(86.4, -9.6), '
        + extra_muzzles
        + "}",
    )
    head = head.replace(
        'const ITEM_ROOT := {"pmag": Vector2(5, 2), "smgmag": Vector2(5, 2), "shell": Vector2(4, 6), "shells2": Vector2(6, 6), "speedloader": Vector2(7, 7), "stake": Vector2(16, 7), "brass": Vector2(3, 4), "redshell": Vector2(4, 5)}',
        'const ITEM_ROOT := {"pmag": Vector2(5, 2), "smgmag": Vector2(5, 2), "shell": Vector2(4, 6), "shells2": Vector2(6, 6), "speedloader": Vector2(7, 7), "stake": Vector2(16, 7), "brass": Vector2(3, 4), "redshell": Vector2(4, 5), "battery": Vector2(5, 2), "incense": Vector2(4, 2), "gourd": Vector2(7, 7), "pipe": Vector2(3, 2), "candle": Vector2(3, 2), "vinyl": Vector2(7, 7), "toast": Vector2(6, 5)}',
    )
    # Tuck side shoulders inside Agnes's torso, and lift the front
    # gun anchor so a downward aim still reads as a chest-high ready hold.
    head = head.replace(
        'const BELT := {"front": Vector2(16.8, 39.2), "back": Vector2(-16.8, 39.2), "side": Vector2(-20.0, 41.2)}',
        'const BELT := {"front": Vector2(14.0, 36.0), "back": Vector2(-14.0, 36.0), "side": Vector2(-6.0, 38.0)}',
    )
    head = head.replace("const FORE_LEN := 25.2", "const FORE_LEN := 40.0")
    head = head.replace(
        '"front_idle": [[-16.0, -5.6, 16.0, -5.6, 0, -2.4], [-16.0, -5.31, 16.0, -5.31, 0, -2.11], [-16.0, -4.6, 16.0, -4.6, 0, -1.4], [-16.0, -3.89, 16.0, -3.89, 0, -0.69], [-16.0, -3.6, 16.0, -3.6, 0, -0.4], [-16.0, -3.89, 16.0, -3.89, 0, -0.69], [-16.0, -4.6, 16.0, -4.6, 0, -1.4], [-16.0, -5.31, 16.0, -5.31, 0, -2.11]]',
        '"front_idle": [[-15.0, -7.2, 15.0, -7.2, 8.0, -10.0], [-15.0, -6.91, 15.0, -6.91, 8.0, -9.71], [-15.0, -6.2, 15.0, -6.2, 8.0, -9.0], [-15.0, -5.49, 15.0, -5.49, 8.0, -8.29], [-15.0, -5.2, 15.0, -5.2, 8.0, -8.0], [-15.0, -5.49, 15.0, -5.49, 8.0, -8.29], [-15.0, -6.2, 15.0, -6.2, 8.0, -9.0], [-15.0, -6.91, 15.0, -6.91, 8.0, -9.71]]',
    )
    head = head.replace(
        '"front_walk": [[-14.6, -5.6, 17.4, -5.6, 1.4, -2.4], [-15.01, -7.01, 16.99, -7.01, 0.99, -3.81], [-16.0, -7.6, 16.0, -7.6, 0.0, -4.4], [-16.99, -7.01, 15.01, -7.01, -0.99, -3.81], [-17.4, -5.6, 14.6, -5.6, -1.4, -2.4], [-16.99, -7.01, 15.01, -7.01, -0.99, -3.81], [-16.0, -7.6, 16.0, -7.6, 0.0, -4.4], [-15.01, -7.01, 16.99, -7.01, 0.99, -3.81]]',
        '"front_walk": [[-13.6, -7.2, 16.4, -7.2, 9.0, -10.0], [-14.01, -8.61, 15.99, -8.61, 8.6, -11.41], [-15.0, -9.2, 15.0, -9.2, 8.0, -12.0], [-15.99, -8.61, 14.01, -8.61, 7.4, -11.41], [-16.4, -7.2, 13.6, -7.2, 7.0, -10.0], [-15.99, -8.61, 14.01, -8.61, 7.4, -11.41], [-15.0, -9.2, 15.0, -9.2, 8.0, -12.0], [-14.01, -8.61, 15.99, -8.61, 8.6, -11.41]]',
    )
    head = head.replace(
        '"side_idle": [[-24.56, -7.72, -30.56, -9.72, -27.56, -8.72], [-24.56, -7.13, -30.56, -9.13, -27.56, -8.13], [-24.56, -5.72, -30.56, -7.72, -27.56, -6.72], [-24.56, -4.3, -30.56, -6.3, -27.56, -5.3], [-24.56, -3.72, -30.56, -5.72, -27.56, -4.72], [-24.56, -4.3, -30.56, -6.3, -27.56, -5.3], [-24.56, -5.72, -30.56, -7.72, -27.56, -6.72], [-24.56, -7.13, -30.56, -9.13, -27.56, -8.13]]',
        '"side_idle": [[-2.0, -8.2, -6.0, -9.4, -4.0, -10.0], [-2.0, -7.61, -6.0, -8.81, -4.0, -9.41], [-2.0, -6.2, -6.0, -7.4, -4.0, -8.0], [-2.0, -4.78, -6.0, -5.98, -4.0, -6.58], [-2.0, -4.2, -6.0, -5.4, -4.0, -6.0], [-2.0, -4.78, -6.0, -5.98, -4.0, -6.58], [-2.0, -6.2, -6.0, -7.4, -4.0, -8.0], [-2.0, -7.61, -6.0, -8.81, -4.0, -9.41]]',
    )
    head = head.replace(
        '"side_walk": [[-24.56, -6.12, -30.56, -8.12, -27.56, -7.12], [-24.56, -7.52, -30.56, -9.52, -27.56, -8.52], [-24.56, -8.92, -30.56, -10.92, -27.56, -9.92], [-24.56, -7.52, -30.56, -9.52, -27.56, -8.52], [-24.56, -6.12, -30.56, -8.12, -27.56, -7.12], [-24.56, -7.52, -30.56, -9.52, -27.56, -8.52], [-24.56, -8.92, -30.56, -10.92, -27.56, -9.92], [-24.56, -7.52, -30.56, -9.52, -27.56, -8.52]]',
        '"side_walk": [[-2.0, -6.6, -6.0, -7.8, -4.0, -8.4], [-2.0, -8.0, -6.0, -9.2, -4.0, -9.8], [-2.0, -9.4, -6.0, -10.6, -4.0, -11.2], [-2.0, -8.0, -6.0, -9.2, -4.0, -9.8], [-2.0, -6.6, -6.0, -7.8, -4.0, -8.4], [-2.0, -8.0, -6.0, -9.2, -4.0, -9.8], [-2.0, -9.4, -6.0, -10.6, -4.0, -11.2], [-2.0, -8.0, -6.0, -9.2, -4.0, -9.8]]',
    )

    # parse existing HANDS/HELD/DROPS from goth by exec? easier to splice original blocks
    hands_block = "const HANDS :=" + goth.split("const HANDS :=")[1].split("const HELD :=")[0]
    held_block = "const HELD :=" + goth.split("const HELD :=")[1].split("const DROPS :=")[0]
    drops_block = "const DROPS :=" + goth.split("const DROPS :=")[1]

    def insert_before_last_brace(block: str, extra: str) -> str:
        stripped = block.rstrip()
        idx = stripped.rfind("}")
        prefix = stripped[:idx].rstrip()
        if not prefix.endswith(","):
            prefix += ","
        return prefix + "\n" + extra + stripped[idx:] + "\n"

    extra_hands = ""
    extra_held = ""
    extra_drops = ""
    for gid in GUN_SPECS:
        h = hands_for(gid)
        extra_hands += f'\t"{gid}": {{\n'
        for anim, rows in h.items():
            extra_hands += f'\t\t"{anim}": [{", ".join(fmt_row(r) for r in rows)}],\n'
        extra_hands += "\t},\n"
        held = held_for(gid)
        extra_held += f'\t"{gid}": {{\n'
        for anim, rows in held.items():
            bits = []
            for row in rows:
                if row == "":
                    bits.append('""')
                else:
                    bits.append(f'["{row[0]}", {row[1]}]')
            extra_held += f'\t\t"{anim}": [{", ".join(bits)}],\n'
        extra_held += "\t},\n"
        drops = drops_for(gid)
        extra_drops += f'\t"{gid}": {{\n'
        for anim, rows in drops.items():
            if not rows:
                extra_drops += f'\t\t"{anim}": [],\n'
            else:
                extra_drops += f'\t\t"{anim}": {rows},\n'.replace("'", '"')
        extra_drops += "\t},\n"

    text = (
        head
        + insert_before_last_brace(hands_block, extra_hands)
        + insert_before_last_brace(held_block, extra_held)
        + insert_before_last_brace(drops_block, extra_drops)
    )
    with open(os.path.join(OUT, "agnes_rig_data.gd"), "w", encoding="utf-8") as f:
        f.write(text)


def main() -> None:
    os.makedirs(WEAPONS, exist_ok=True)
    body = build_body_sheet()
    body.save(os.path.join(OUT, "agnes_body.png"))
    write_body_frames_tres()
    draw_capsule(45, 20, SKIN, SKIN_DK, SKIN_HI).save(os.path.join(OUT, "agnes_arm_upper.png"))
    draw_capsule(39, 17, SKIN, SKIN_DK, SKIN_HI).save(os.path.join(OUT, "agnes_arm_fore.png"))
    draw_hand().save(os.path.join(OUT, "agnes_arm_hand.png"))
    for gun_id in GUN_SPECS:
        sheet_for_gun(gun_id).save(os.path.join(WEAPONS, f"{gun_id}.png"))
        write_gun_frames_tres(gun_id, 8, 10, 18)
    for item in ("battery", "incense", "gourd", "pipe", "candle", "vinyl", "toast"):
        draw_item(item).save(os.path.join(WEAPONS, f"item_{item}.png"))
    write_rig_data()
    # sanity: sole / hair
    cell = body.crop((0, 0, 256, 256))
    bbox = cell.getbbox()
    print("front idle bbox", bbox)
    print("wrote", OUT)


if __name__ == "__main__":
    main()
