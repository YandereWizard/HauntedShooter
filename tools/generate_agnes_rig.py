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

INK = (22, 16, 28, 255)
SKIN_LINE = (58, 34, 36, 255)
AMBER = (232, 146, 72, 255)
SKIN = (232, 184, 154, 255)
SKIN_MID = (210, 154, 128, 255)
SKIN_DK = (172, 112, 96, 255)
SKIN_HI = (246, 214, 190, 255)
VEIL = (30, 26, 40, 255)
VEIL_MID = (46, 40, 58, 255)
VEIL_HI = (70, 62, 86, 255)
CREAM = (241, 234, 208, 255)
CREAM_DK = (206, 194, 168, 255)
COLLAR = (248, 244, 232, 255)
WAX = (138, 36, 48, 255)
WAX_HI = (176, 58, 68, 255)
BODICE = (42, 38, 58, 255)
BODICE_MID = (56, 50, 74, 255)
BODICE_HI = (78, 70, 98, 255)
BODICE_DK = (26, 22, 36, 255)
SKIRT = (38, 34, 54, 255)
SKIRT_HI = (64, 58, 84, 255)
SKIRT_DK = (24, 20, 34, 255)
BELT = (168, 124, 64, 255)
BELT_DK = (112, 78, 40, 255)
BRASS = (214, 172, 82, 255)
BRASS_DK = (148, 108, 42, 255)
STOCKING = (36, 30, 40, 255)
STOCKING_HI = (62, 52, 64, 255)
STOCKING_DK = (24, 20, 28, 255)
BOOT = (28, 24, 32, 255)
BOOT_HI = (58, 50, 62, 255)
SOLE = (16, 14, 18, 255)
HAIR = (40, 28, 34, 255)
HAIR_HI = (68, 46, 52, 255)
EYE = (36, 24, 32, 255)
IRIS = (92, 118, 148, 255)
WHITE = (248, 244, 236, 255)
BLUSH = (214, 112, 112, 255)
LIP = (168, 64, 78, 255)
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


def _is_skin(color) -> bool:
    r, g, b = color[:3]
    return r > 150 and 90 < g < 230 and 70 < b < 210 and r > g + 6 and g + 8 > b


def _opaque(sp, x, y, w, h) -> bool:
    return 0 <= x < w and 0 <= y < h and sp[x, y][3] >= 20


def outline_and_rim(im: Image.Image) -> None:
    """1px selective outline, then a narrow warm rim just inside the lit edge."""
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
                dp[x, y] = SKIN_LINE if _is_skin(sp[x, y]) else INK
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
        return [0, -1, -2, -1, 0, -1, -2, -1][frame]
    return [0, 0, -1, -1, -2, -1, -1, 0][frame]


def draw_boot(im: Image.Image, x: int, y: int, facing: str, flip: int = 1) -> None:
    # chunky buckled combat boot; sole lands on y+22 so deck contact stays solid
    if facing == "side":
        fill_rect(im, (x, y - 16, x + 16, y + 4), BOOT)
        fill_rect(im, (x + 1, y - 15, x + 5, y + 2), BOOT_HI)
        fill_ellipse(im, (x - 1, y - 18, x + 17, y - 8), BOOT)
        fill_rect(im, (x - 1, y - 17, x + 16, y - 15), BOOT_HI)
        fill_rect(im, (x, y + 2, x + 18, y + 16), BOOT)
        fill_rect(im, (x + 14, y + 8, x + 26, y + 16), BOOT)
        fill_ellipse(im, (x + 20, y + 9, x + 29, y + 18), BOOT)
        fill_rect(im, (x + 22, y + 12, x + 27, y + 15), BOOT_HI)
        fill_rect(im, (x, y + 17, x + 29, y + 22), SOLE)
        fill_rect(im, (x + 1, y + 18, x + 28, y + 19), BOOT_HI)
        fill_rect(im, (x + 1, y - 10, x + 16, y - 8), BRASS)
        fill_rect(im, (x + 1, y - 3, x + 16, y - 1), BRASS_DK)
        fill_rect(im, (x + 2, y + 6, x + 15, y + 8), BRASS)
        put(im, x + 8, y - 9, BRASS_DK)
        put(im, x + 8, y + 7, BRASS_DK)
    else:
        fill_rect(im, (x, y - 16, x + 16, y + 4), BOOT)
        fill_rect(im, (x + 1, y - 15, x + 4, y + 2), BOOT_HI)
        fill_ellipse(im, (x - 1, y - 18, x + 17, y - 8), BOOT)
        fill_rect(im, (x, y - 17, x + 15, y - 15), BOOT_HI)
        fill_rect(im, (x - 1, y + 2, x + 17, y + 16), BOOT)
        fill_ellipse(im, (x - 2, y + 11, x + 18, y + 19), BOOT)
        fill_rect(im, (x - 3, y + 17, x + 19, y + 22), SOLE)
        fill_rect(im, (x - 2, y + 18, x + 18, y + 19), BOOT_HI)
        fill_rect(im, (x + 1, y - 10, x + 15, y - 8), BRASS)
        fill_rect(im, (x + 1, y - 3, x + 15, y - 1), BRASS_DK)
        fill_rect(im, (x + 1, y + 6, x + 15, y + 8), BRASS)
        put(im, x + 8, y - 9, BRASS_DK)
        put(im, x + 8, y + 7, BRASS_DK)
        put(im, x + 13, y + 13, BOOT_HI)


def draw_eye(im: Image.Image, x: int, y: int, facing_right: bool = True) -> None:
    # goth-scale eye: lash, white, iris, pupil, catchlight
    fill_rect(im, (x, y, x + 7, y), EYE)
    put(im, x - 1 if not facing_right else x + 8, y + 1, EYE)
    put(im, x + (8 if facing_right else -1), y + 2, EYE)
    fill_rect(im, (x, y + 1, x + 7, y + 5), WHITE)
    fill_rect(im, (x + 1, y + 6, x + 6, y + 6), SKIN_MID)
    iris = x + (3 if facing_right else 2)
    fill_rect(im, (iris, y + 1, iris + 2, y + 5), IRIS)
    fill_rect(im, (iris + 1, y + 2, iris + 2, y + 4), EYE)
    put(im, iris, y + 2, WHITE)
    put(im, iris + 1, y + 2, (220, 230, 240, 255))
    # angled brow
    put(im, x, y - 2, HAIR)
    put(im, x + 1, y - 3, HAIR)
    put(im, x + 2, y - 3, HAIR)
    put(im, x + 3, y - 4, HAIR)
    put(im, x + 4, y - 4, HAIR)
    put(im, x + 5, y - 3, HAIR)
    put(im, x + 6, y - 3, HAIR)
    put(im, x + 7, y - 2, HAIR)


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
    swing = int(round(math.sin(frame / 8.0 * math.tau) * 3)) if walk else 0

    draw_boot(im, 102 + left_dx, 228 - left_lift, "front")
    draw_boot(im, 138 + right_dx, 228 - right_lift, "front")

    # full thighs, stocking welt, shaped calf
    fill_poly(im, [
        (104 + left_dx, 184 + b), (124 + left_dx, 184 + b),
        (123 + left_dx, 202 - left_lift), (120 + left_dx, 214 - left_lift),
        (107 + left_dx, 214 - left_lift), (105 + left_dx, 202 - left_lift),
    ], SKIN)
    fill_poly(im, [
        (132 + right_dx, 184 + b), (152 + right_dx, 184 + b),
        (151 + right_dx, 202 - right_lift), (149 + right_dx, 214 - right_lift),
        (136 + right_dx, 214 - right_lift), (133 + right_dx, 202 - right_lift),
    ], SKIN)
    fill_rect(im, (106 + left_dx, 188 + b, 110 + left_dx, 200 - left_lift), SKIN_HI)
    fill_rect(im, (134 + right_dx, 188 + b, 138 + right_dx, 200 - right_lift), SKIN_MID)
    fill_rect(im, (106 + left_dx, 200 + b, 122 + left_dx, 204 + b), STOCKING_DK)
    fill_rect(im, (134 + right_dx, 200 + b, 150 + right_dx, 204 + b), STOCKING_DK)
    fill_poly(im, [
        (106 + left_dx, 203 + b), (122 + left_dx, 203 + b),
        (121 + left_dx, 216 - left_lift), (119 + left_dx, 230 - left_lift),
        (108 + left_dx, 230 - left_lift), (106 + left_dx, 216 - left_lift),
    ], STOCKING)
    fill_poly(im, [
        (134 + right_dx, 203 + b), (150 + right_dx, 203 + b),
        (150 + right_dx, 216 - right_lift), (148 + right_dx, 230 - right_lift),
        (137 + right_dx, 230 - right_lift), (135 + right_dx, 216 - right_lift),
    ], STOCKING)
    fill_rect(im, (108 + left_dx, 206 + b, 111 + left_dx, 222 - left_lift), STOCKING_HI)
    fill_rect(im, (146 + right_dx, 206 + b, 149 + right_dx, 222 - right_lift), STOCKING_DK)

    # flared mini-habit with curved fold shading
    fill_poly(im, [
        (110, 154 + b), (146, 154 + b),
        (160 + swing, 174 + b), (154 + swing, 190 + b),
        (102 + swing, 190 + b), (96 + swing, 174 + b),
    ], SKIRT)
    fill_ellipse(im, (96 + swing, 174 + b, 160 + swing, 194 + b), SKIRT)
    folds = [
        (101, 5, SKIRT_HI), (107, 4, SKIRT_DK), (112, 6, SKIRT),
        (119, 5, SKIRT_HI), (125, 4, SKIRT_DK), (130, 7, SKIRT),
        (138, 5, SKIRT_HI), (144, 4, SKIRT_DK), (149, 6, SKIRT_HI),
    ]
    for x, width, col in folds:
        fill_poly(im, [
            (x + swing, 160 + b), (x + width + swing, 160 + b),
            (x + width + 2 + swing, 188 + b), (x - 1 + swing, 188 + b),
        ], col)
    fill_ellipse(im, (100 + swing, 184 + b, 156 + swing, 196 + b), SKIRT_DK)
    fill_rect(im, (108 + swing, 186 + b, 148 + swing, 188 + b), SKIRT)

    # double belt, brass buckle, hip pouch, hanging cross
    fill_rect(im, (110, 146 + b, 146, 157 + b), BELT)
    fill_rect(im, (110, 146 + b, 146, 148 + b), BRASS)
    fill_rect(im, (110, 155 + b, 146, 157 + b), BELT_DK)
    fill_rect(im, (122, 147 + b, 134, 156 + b), BRASS)
    fill_rect(im, (124, 149 + b, 132, 154 + b), BELT_DK)
    put(im, 128, 151 + b, BRASS)
    fill_ellipse(im, (98, 148 + b, 114, 166 + b), BELT)
    fill_ellipse(im, (101, 151 + b, 111, 163 + b), BELT_DK)
    fill_rect(im, (140, 157 + b, 143, 170 + b), BRASS)
    fill_rect(im, (136, 161 + b, 147, 164 + b), BRASS)

    # fitted bodice: bust, pinched waist, bare shoulders
    fill_poly(im, [
        (116, 112 + b), (140, 112 + b), (148, 124 + b),
        (140, 146 + b), (116, 146 + b), (108, 124 + b),
    ], BODICE)
    fill_poly(im, [(118, 114 + b), (126, 114 + b), (122, 144 + b), (116, 144 + b), (112, 124 + b)], BODICE_HI)
    fill_poly(im, [(132, 116 + b), (140, 114 + b), (144, 126 + b), (138, 144 + b), (132, 144 + b)], BODICE_MID)
    fill_ellipse(im, (114, 118 + b, 128, 132 + b), BODICE_MID)
    fill_ellipse(im, (128, 118 + b, 144, 132 + b), BODICE)
    fill_rect(im, (126, 122 + b, 129, 144 + b), BODICE_DK)
    fill_ellipse(im, (104, 108 + b, 120, 122 + b), BODICE)
    fill_ellipse(im, (136, 108 + b, 152, 122 + b), BODICE)
    fill_ellipse(im, (106, 110 + b, 118, 120 + b), SKIN)
    fill_ellipse(im, (138, 110 + b, 150, 120 + b), SKIN)
    fill_rect(im, (108, 111 + b, 111, 116 + b), SKIN_HI)

    # sailor collar sitting on the chest, neck still visible, crimson-gold cross
    fill_rect(im, (123, 96 + b, 133, 108 + b), SKIN)
    fill_rect(im, (124, 98 + b, 126, 106 + b), SKIN_HI)
    fill_poly(im, [(116, 104 + b), (140, 104 + b), (144, 112 + b), (128, 118 + b), (112, 112 + b)], COLLAR)
    fill_poly(im, [(118, 105 + b), (138, 105 + b), (140, 111 + b), (128, 115 + b), (116, 111 + b)], CREAM)
    fill_rect(im, (120, 104 + b, 136, 106 + b), WHITE)
    fill_rect(im, (126, 110 + b, 130, 117 + b), BRASS)
    fill_rect(im, (124, 112 + b, 132, 114 + b), BRASS)
    put(im, 128, 113 + b, WAX)

    # short veil: pointed crown, curved side drapes, cream coif, open face
    fill_poly(im, [(126, 50 + b), (130, 50 + b), (138, 56 + b), (118, 56 + b)], VEIL)
    fill_ellipse(im, (110, 54 + b, 146, 74 + b), VEIL)
    fill_poly(im, [
        (110, 58 + b), (128, 51 + b), (146, 58 + b),
        (152, 72 + b), (150, 92 + b), (144, 100 + b),
        (140, 78 + b), (116, 78 + b), (112, 100 + b),
        (106, 92 + b), (104, 72 + b),
    ], VEIL)
    fill_poly(im, [(112, 56 + b), (126, 52 + b), (122, 68 + b), (112, 74 + b)], VEIL_HI)
    fill_poly(im, [(134, 54 + b), (144, 58 + b), (146, 74 + b), (138, 68 + b)], VEIL_MID)
    # veil tails curve out beside the jaw
    fill_poly(im, [(106, 78 + b), (114, 78 + b), (116, 104 + b), (106, 102 + b), (102, 90 + b)], VEIL)
    fill_poly(im, [(142, 78 + b), (150, 78 + b), (154, 90 + b), (150, 102 + b), (140, 104 + b)], VEIL)
    fill_ellipse(im, (114, 66 + b, 142, 98 + b), CREAM)
    fill_rect(im, (115, 70 + b, 118, 94 + b), CREAM_DK)
    fill_rect(im, (138, 70 + b, 141, 94 + b), WHITE)
    fill_ellipse(im, (118, 72 + b, 138, 94 + b), SKIN)
    fill_poly(im, [(120, 88 + b), (136, 88 + b), (134, 98 + b), (128, 101 + b), (122, 98 + b)], SKIN)
    fill_rect(im, (124, 96 + b, 132, 100 + b), SKIN_MID)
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
    swing = int(round(math.sin(frame / 8.0 * math.tau) * 3)) if walk else 0

    draw_boot(im, 102 + left_dx, 228 - left_lift, "front")
    draw_boot(im, 138 + right_dx, 228 - right_lift, "front")
    fill_poly(im, [
        (104 + left_dx, 184 + b), (124 + left_dx, 184 + b),
        (123 + left_dx, 202 - left_lift), (120 + left_dx, 214 - left_lift),
        (107 + left_dx, 214 - left_lift), (105 + left_dx, 202 - left_lift),
    ], SKIN)
    fill_poly(im, [
        (132 + right_dx, 184 + b), (152 + right_dx, 184 + b),
        (151 + right_dx, 202 - right_lift), (149 + right_dx, 214 - right_lift),
        (136 + right_dx, 214 - right_lift), (133 + right_dx, 202 - right_lift),
    ], SKIN)
    fill_rect(im, (106 + left_dx, 200 + b, 122 + left_dx, 204 + b), STOCKING_DK)
    fill_rect(im, (134 + right_dx, 200 + b, 150 + right_dx, 204 + b), STOCKING_DK)
    fill_poly(im, [
        (106 + left_dx, 203 + b), (122 + left_dx, 203 + b),
        (121 + left_dx, 216 - left_lift), (119 + left_dx, 230 - left_lift),
        (108 + left_dx, 230 - left_lift), (106 + left_dx, 216 - left_lift),
    ], STOCKING)
    fill_poly(im, [
        (134 + right_dx, 203 + b), (150 + right_dx, 203 + b),
        (150 + right_dx, 216 - right_lift), (148 + right_dx, 230 - right_lift),
        (137 + right_dx, 230 - right_lift), (135 + right_dx, 216 - right_lift),
    ], STOCKING)

    fill_poly(im, [
        (110, 154 + b), (146, 154 + b),
        (160 + swing, 174 + b), (154 + swing, 190 + b),
        (102 + swing, 190 + b), (96 + swing, 174 + b),
    ], SKIRT)
    fill_ellipse(im, (96 + swing, 174 + b, 160 + swing, 194 + b), SKIRT)
    for i, x in enumerate([102, 110, 118, 126, 134, 142, 150]):
        fill_rect(im, (x + swing, 160 + b, x + swing + 3, 188 + b), SKIRT_HI if i % 2 == 0 else SKIRT_DK)

    fill_rect(im, (110, 146 + b, 146, 157 + b), BELT)
    fill_rect(im, (122, 147 + b, 134, 156 + b), BRASS)
    fill_ellipse(im, (98, 148 + b, 114, 166 + b), BELT_DK)
    fill_ellipse(im, (142, 148 + b, 158, 166 + b), BELT_DK)

    fill_poly(im, [(114, 110 + b), (142, 110 + b), (150, 124 + b), (144, 148 + b), (112, 148 + b), (106, 124 + b)], BODICE)
    fill_rect(im, (124, 116 + b, 132, 146 + b), BODICE_DK)
    fill_poly(im, [(116, 112 + b), (124, 112 + b), (122, 146 + b), (114, 146 + b)], BODICE_HI)
    fill_ellipse(im, (102, 106 + b, 122, 124 + b), BODICE)
    fill_ellipse(im, (134, 106 + b, 154, 124 + b), BODICE)
    fill_ellipse(im, (104, 108 + b, 118, 120 + b), SKIN)
    fill_ellipse(im, (138, 108 + b, 152, 120 + b), SKIN)

    fill_rect(im, (122, 96 + b, 134, 108 + b), SKIN)
    fill_poly(im, [(126, 50 + b), (130, 50 + b), (138, 56 + b), (118, 56 + b)], VEIL)
    fill_ellipse(im, (110, 54 + b, 146, 74 + b), VEIL)
    fill_poly(im, [
        (110, 58 + b), (128, 51 + b), (146, 58 + b),
        (152, 74 + b), (150, 98 + b), (142, 104 + b),
        (114, 104 + b), (106, 98 + b), (104, 74 + b),
    ], VEIL)
    fill_poly(im, [(112, 56 + b), (126, 52 + b), (122, 72 + b), (112, 78 + b)], VEIL_HI)
    fill_poly(im, [(134, 56 + b), (146, 60 + b), (148, 80 + b), (140, 74 + b)], VEIL_MID)
    fill_rect(im, (112, 96 + b, 144, 104 + b), CREAM)
    fill_rect(im, (116, 102 + b, 140, 108 + b), COLLAR)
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
        front_dx = 6
        back_dx = -8
        front_lift = back_lift = 0
    swing = int(round(math.sin(frame / 8.0 * math.tau) * 3)) if walk else 0

    draw_boot(im, 96 + back_dx, 228 - back_lift, "side")
    draw_boot(im, 120 + front_dx, 228 - front_lift, "side")
    fill_poly(im, [
        (100 + back_dx, 184 + b), (118 + back_dx, 184 + b),
        (116 + back_dx, 202 - back_lift), (112 + back_dx, 214 - back_lift),
        (102 + back_dx, 214 - back_lift), (100 + back_dx, 202 - back_lift),
    ], SKIN)
    fill_poly(im, [
        (124 + front_dx, 184 + b), (142 + front_dx, 184 + b),
        (140 + front_dx, 202 - front_lift), (136 + front_dx, 214 - front_lift),
        (126 + front_dx, 214 - front_lift), (124 + front_dx, 202 - front_lift),
    ], SKIN)
    fill_rect(im, (102 + back_dx, 200 + b, 116 + back_dx, 204 + b), STOCKING_DK)
    fill_rect(im, (126 + front_dx, 200 + b, 140 + front_dx, 204 + b), STOCKING_DK)
    fill_poly(im, [
        (102 + back_dx, 203 + b), (116 + back_dx, 203 + b),
        (114 + back_dx, 216 - back_lift), (112 + back_dx, 230 - back_lift),
        (104 + back_dx, 230 - back_lift), (102 + back_dx, 216 - back_lift),
    ], STOCKING)
    fill_poly(im, [
        (126 + front_dx, 203 + b), (140 + front_dx, 203 + b),
        (138 + front_dx, 216 - front_lift), (136 + front_dx, 230 - front_lift),
        (128 + front_dx, 230 - front_lift), (126 + front_dx, 216 - front_lift),
    ], STOCKING)
    fill_rect(im, (104 + back_dx, 208 + b, 107 + back_dx, 222 - back_lift), STOCKING_HI)
    fill_rect(im, (128 + front_dx, 208 + b, 131 + front_dx, 222 - front_lift), STOCKING_HI)

    fill_poly(im, [
        (106, 154 + b), (142, 152 + b),
        (156 + swing, 174 + b), (150 + swing, 190 + b),
        (98 + swing, 190 + b), (94 + swing, 174 + b),
    ], SKIRT)
    fill_ellipse(im, (94 + swing, 174 + b, 156 + swing, 194 + b), SKIRT)
    for i, x in enumerate([100, 108, 116, 124, 132, 140, 148]):
        fill_rect(im, (x + swing, 160 + b, x + swing + 3, 188 + b), SKIRT_HI if i % 2 == 0 else SKIRT_DK)
    fill_rect(im, (100 + swing, 186 + b, 148 + swing, 188 + b), SKIRT_DK)

    fill_rect(im, (106, 146 + b, 142, 157 + b), BELT)
    fill_rect(im, (106, 146 + b, 142, 148 + b), BRASS)
    fill_rect(im, (124, 147 + b, 136, 156 + b), BRASS)
    fill_ellipse(im, (98, 148 + b, 114, 164 + b), BELT_DK)

    # Back edge stays left of the tucked shoulder caps.
    fill_poly(im, [(106, 110 + b), (136, 106 + b), (150, 124 + b), (142, 148 + b), (110, 148 + b), (104, 130 + b)], BODICE)
    fill_poly(im, [(110, 112 + b), (122, 110 + b), (120, 146 + b), (110, 146 + b), (106, 130 + b)], BODICE_HI)
    fill_ellipse(im, (124, 114 + b, 146, 136 + b), BODICE_MID)
    fill_ellipse(im, (130, 108 + b, 150, 126 + b), BODICE)
    fill_ellipse(im, (120, 106 + b, 136, 118 + b), SKIN)

    fill_rect(im, (124, 94 + b, 136, 106 + b), SKIN)
    fill_poly(im, [(112, 100 + b), (144, 100 + b), (148, 112 + b), (112, 118 + b)], COLLAR)
    fill_poly(im, [(116, 102 + b), (140, 102 + b), (142, 110 + b), (116, 112 + b)], CREAM)
    fill_rect(im, (136, 108 + b, 140, 116 + b), BRASS)
    fill_rect(im, (133, 110 + b, 143, 113 + b), BRASS)
    put(im, 138, 111 + b, WAX)

    fill_poly(im, [(126, 50 + b), (132, 50 + b), (140, 56 + b), (118, 56 + b)], VEIL)
    fill_ellipse(im, (112, 54 + b, 144, 74 + b), VEIL)
    fill_poly(im, [
        (112, 58 + b), (128, 51 + b), (144, 58 + b),
        (150, 74 + b), (146, 94 + b), (134, 100 + b),
        (118, 94 + b), (108, 78 + b),
    ], VEIL)
    fill_poly(im, [(114, 56 + b), (126, 52 + b), (122, 70 + b), (112, 76 + b)], VEIL_HI)
    fill_ellipse(im, (118, 66 + b, 146, 96 + b), CREAM)
    fill_ellipse(im, (124, 72 + b, 144, 94 + b), SKIN)
    fill_poly(im, [(126, 88 + b), (142, 88 + b), (140, 98 + b), (132, 101 + b), (126, 96 + b)], SKIN)
    fill_poly(im, [(142, 80 + b), (149, 84 + b), (142, 88 + b)], SKIN)
    return im


def stamp_face(im: Image.Image, facing: str, frame: int, walk: bool) -> None:
    # Face is painted after the outline so bangs, eyes, and mouth stay crisp.
    b = bob_of(frame, walk)
    if facing == "front":
        # separated bang clumps, forehead still visible between them
        fill_poly(im, [(117, 70 + b), (122, 68 + b), (123, 76 + b), (118, 75 + b)], HAIR)
        fill_poly(im, [(124, 69 + b), (129, 67 + b), (130, 75 + b), (125, 76 + b)], HAIR)
        fill_poly(im, [(131, 68 + b), (137, 69 + b), (138, 76 + b), (132, 75 + b)], HAIR)
        fill_rect(im, (118, 69 + b, 121, 72 + b), HAIR_HI)
        put(im, 127, 70 + b, HAIR_HI)
        draw_eye(im, 117, 78 + b, True)
        draw_eye(im, 131, 78 + b, False)
        put(im, 127, 87 + b, SKIN_DK)
        put(im, 128, 88 + b, SKIN_MID)
        put(im, 126, 89 + b, SKIN_HI)
        # small confident smile
        put(im, 124, 92 + b, LIP)
        fill_rect(im, (125, 93 + b, 131, 93 + b), LIP)
        put(im, 132, 92 + b, LIP)
        put(im, 127, 92 + b, WAX_HI)
        put(im, 118, 86 + b, BLUSH)
        put(im, 119, 87 + b, BLUSH)
        put(im, 137, 86 + b, BLUSH)
        put(im, 138, 87 + b, BLUSH)
    elif facing == "side":
        fill_poly(im, [(126, 70 + b), (132, 68 + b), (134, 76 + b), (127, 75 + b)], HAIR)
        fill_poly(im, [(135, 69 + b), (142, 70 + b), (143, 76 + b), (136, 76 + b)], HAIR)
        fill_rect(im, (128, 69 + b, 131, 72 + b), HAIR_HI)
        draw_eye(im, 131, 78 + b, True)
        put(im, 144, 84 + b, SKIN_DK)
        put(im, 145, 85 + b, SKIN)
        put(im, 143, 86 + b, SKIN_MID)
        put(im, 136, 92 + b, LIP)
        put(im, 137, 93 + b, LIP)
        put(im, 138, 92 + b, WAX_HI)
        put(im, 136, 86 + b, BLUSH)
        put(im, 137, 87 + b, BLUSH)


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
    # rounded limb with a curved highlight and a wrapped underside shadow
    fill_ellipse(im, (0, 1, h - 1, h - 2), fill)
    fill_ellipse(im, (w - h, 1, w - 1, h - 2), fill)
    fill_rect(im, (h // 2, 1, w - h // 2, h - 2), fill)
    px = im.load()
    cy = h // 2
    for y in range(h):
        for x in range(w):
            if px[x, y][3] < 20:
                continue
            if y <= cy - 3:
                px[x, y] = hi
            elif y <= cy - 1:
                px[x, y] = fill
            elif y <= cy + 2:
                px[x, y] = SKIN_MID
            else:
                px[x, y] = shade
    # taper the wrist and mark a soft elbow crease
    wrist = w - h // 2
    for y in range(h):
        for x in range(wrist, w):
            if px[x, y][3] < 20:
                continue
            if y < 3 or y > h - 4:
                px[x, y] = (0, 0, 0, 0)
    crease = w - h // 2 - 3
    for y in range(cy - 2, cy + 3):
        if 0 <= crease < w and px[crease, y][3] > 20:
            px[crease, y] = SKIN_DK
    outline_and_rim(im)
    # Keep the outer silhouette outlined. Soften only the inner joint overlap
    # so shoulder and elbow caps meet without a dark ring.
    px = im.load()
    r = h // 2
    for cx in (r, w - r):
        for y in range(h):
            for x in range(w):
                if (x - cx) ** 2 + (y - cy) ** 2 > (r - 2) ** 2:
                    continue
                if px[x, y][3] < 20:
                    continue
                edge = False
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if nx < 0 or ny < 0 or nx >= w or ny >= h or px[nx, ny][3] < 20:
                        edge = True
                        break
                if edge:
                    continue
                col = px[x, y][:3]
                if col in (INK[:3], SKIN_LINE[:3]) or (col[0] > 190 and col[1] > 130 and col[2] < 140):
                    px[x, y] = hi if y < cy - 2 else (fill if y < cy + 1 else shade)
    return im


def draw_hand() -> Image.Image:
    im = Image.new("RGBA", (18, 18), (0, 0, 0, 0))
    fill_ellipse(im, (1, 2, 15, 16), SKIN)
    fill_ellipse(im, (3, 8, 15, 16), SKIN_MID)
    fill_ellipse(im, (3, 3, 10, 9), SKIN_HI)
    # thumb and two finger grooves so the grip reads as a hand
    fill_ellipse(im, (11, 6, 17, 13), SKIN)
    fill_rect(im, (12, 8, 16, 10), SKIN_HI)
    put(im, 6, 12, SKIN_DK)
    put(im, 9, 13, SKIN_DK)
    put(im, 12, 12, SKIN_DK)
    outline_and_rim(im)
    px = im.load()
    for y in range(18):
        for x in range(18):
            if px[x, y][3] < 20:
                continue
            edge = False
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + dx, y + dy
                if nx < 0 or ny < 0 or nx >= 18 or ny >= 18 or px[nx, ny][3] < 20:
                    edge = True
                    break
            if edge:
                continue
            col = px[x, y][:3]
            if (x - 4) ** 2 + (y - 9) ** 2 <= 16 and col in (INK[:3], SKIN_LINE[:3]):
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
        "drop": "battery",
        "kind": "tesla",
    },
    "censer": {
        "grip": (34.0, 6.0),
        "support": (48.0, 10.0),
        "muzzle": (62.0, 18.0),
        "reload_item": "incense",
        "drop": "incense",
        "kind": "censer",
    },
    "pumpkin": {
        "grip": (34.0, 4.0),
        "support": (54.0, 2.0),
        "muzzle": (80.0, -2.0),
        "reload_item": "gourd",
        "drop": "gourd",
        "kind": "pumpkin",
    },
    "organ": {
        "grip": (30.0, 6.0),
        "support": (52.0, 4.0),
        "muzzle": (84.0, -8.0),
        "reload_item": "pipe",
        "drop": "pipe",
        "kind": "organ",
    },
    "chandelier": {
        "grip": (32.0, 5.0),
        "support": (54.0, 2.0),
        "muzzle": (88.0, -4.0),
        "reload_item": "candle",
        "drop": "candle",
        "kind": "chandelier",
    },
    "phonograph": {
        "grip": (34.0, 4.0),
        "support": (54.0, 0.0),
        "muzzle": (84.0, -6.0),
        "reload_item": "vinyl",
        "drop": "vinyl",
        "kind": "phonograph",
    },
    "toaster": {
        "grip": (34.0, 5.0),
        "support": (54.0, 2.0),
        "muzzle": (80.0, -3.0),
        "reload_item": "toast",
        "drop": "toast",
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
        if reload_t < 0.28:
            rect(50, 3, 58, 12, GUNMETAL)  # seated mag
        elif reload_t < 0.62:
            rect(50, 10, 58, 22, GUNMETAL)  # mag dropping free
        rect(62, -6 if reload_t > 0.55 else -3, 70, -1 if reload_t > 0.55 else 0, GUNMETAL_HI)  # racked bolt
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
        if reload_t < 0.35:
            rect(48, 4, 58, 12, (40, 80, 90, 255))
        elif reload_t < 0.7:
            rect(48, 12, 58, 22, TEAL)  # spent battery dropping
        else:
            rect(48, 4, 58, 12, TEAL)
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
        if reload_t < 0.3:
            rect(40, -12, 44, -2, WAX_CANDLE)
        elif reload_t < 0.65:
            rect(46, 10, 50, 22, WAX_CANDLE)  # spent candle dropping
        else:
            rect(40, -12, 44, -2, WAX_CANDLE)
    elif kind == "phonograph":
        rect(16, 2, 38, 12, WOOD)
        rect(36, -4, 70, 10, GUNMETAL)
        ell(48, -16, 72, 8, (28, 24, 30, 255))
        ell(56, -8, 64, 0, BRASS)
        d.polygon([R(68, -6), R(86, -14), R(86, 8), R(68, 6)], fill=BRASS_GUN)
        rect(32, 8, 40, 16, WOOD)
        if reload_t < 0.3:
            ell(48, -16, 72, 8, (28, 24, 30, 255))
        elif reload_t < 0.65:
            ell(40, 10, 56, 26, (28, 24, 30, 255))  # spent vinyl dropping
        else:
            ell(48, -16, 72, 8, (28, 24, 30, 255))
    elif kind == "toaster":
        rect(16, 4, 36, 14, GUNMETAL)
        rect(34, -6, 72, 12, (70, 68, 74, 255))
        rect(38, -2, 50, 8, (20, 18, 22, 255))
        rect(54, -2, 66, 8, (20, 18, 22, 255))
        rect(72, -2, 82, 6, BRASS_GUN)
        rect(32, 10, 42, 18, GUNMETAL)
        if reload_t < 0.3:
            rect(42, -10, 54, -2, TOAST)
        elif reload_t < 0.65:
            rect(42, 10, 54, 20, TOAST)  # spent toast dropping
        else:
            rect(42, -10, 54, -2, TOAST)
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
    # Gemini shoulder sockets are tuned in agnes_rig_data.gd. Do not rebuild them.
    data_path = os.path.join(OUT, "agnes_rig_data.gd")
    if os.path.exists(data_path):
        return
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
    head = head.replace("const UPPER_LEN := 26.4", "const UPPER_LEN := 28.0")
    head = head.replace("const FORE_LEN := 25.2", "const FORE_LEN := 48.0")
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
        '"side_idle": [[2.0, -8.2, -2.0, -9.4, 0.0, -10.0], [2.0, -7.61, -2.0, -8.81, 0.0, -9.41], [2.0, -6.2, -2.0, -7.4, 0.0, -8.0], [2.0, -4.78, -2.0, -5.98, 0.0, -6.58], [2.0, -4.2, -2.0, -5.4, 0.0, -6.0], [2.0, -4.78, -2.0, -5.98, 0.0, -6.58], [2.0, -6.2, -2.0, -7.4, 0.0, -8.0], [2.0, -7.61, -2.0, -8.81, 0.0, -9.41]]',
    )
    head = head.replace(
        '"side_walk": [[-24.56, -6.12, -30.56, -8.12, -27.56, -7.12], [-24.56, -7.52, -30.56, -9.52, -27.56, -8.52], [-24.56, -8.92, -30.56, -10.92, -27.56, -9.92], [-24.56, -7.52, -30.56, -9.52, -27.56, -8.52], [-24.56, -6.12, -30.56, -8.12, -27.56, -7.12], [-24.56, -7.52, -30.56, -9.52, -27.56, -8.52], [-24.56, -8.92, -30.56, -10.92, -27.56, -9.92], [-24.56, -7.52, -30.56, -9.52, -27.56, -8.52]]',
        '"side_walk": [[2.0, -6.6, -2.0, -7.8, 0.0, -8.4], [2.0, -8.0, -2.0, -9.2, 0.0, -9.8], [2.0, -9.4, -2.0, -10.6, 0.0, -11.2], [2.0, -8.0, -2.0, -9.2, 0.0, -9.8], [2.0, -6.6, -2.0, -7.8, 0.0, -8.4], [2.0, -8.0, -2.0, -9.2, 0.0, -9.8], [2.0, -9.4, -2.0, -10.6, 0.0, -11.2], [2.0, -8.0, -2.0, -9.2, 0.0, -9.8]]',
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
    # Body and bare arms come from tools/import_agnes_gemini.py.
    # Regenerating weapons must not replace those illustrated sprites.
    write_body_frames_tres()
    for gun_id in GUN_SPECS:
        sheet_for_gun(gun_id).save(os.path.join(WEAPONS, f"{gun_id}.png"))
        write_gun_frames_tres(gun_id, 8, 10, 18)
    for item in ("battery", "incense", "gourd", "pipe", "candle", "vinyl", "toast"):
        draw_item(item).save(os.path.join(WEAPONS, f"item_{item}.png"))
    write_rig_data()
    # sanity: sole / hair. Body art itself comes from the Gemini import.
    body_path = os.path.join(OUT, "agnes_body.png")
    if os.path.exists(body_path):
        cell = Image.open(body_path).crop((0, 0, 256, 256))
        print("front idle bbox", cell.getbbox())
    print("wrote", OUT)


if __name__ == "__main__":
    main()
