#!/usr/bin/env python3
"""Draw Sister Agnes and Barnaby Wick on the shared defender grid.

Both sheets use the same 13-column, 2-row layout as p1.png..p4.png
(5382x1028, 414x514 cells). Row 0 is the body. Row 1 is the hands.
Grip anchors stay on the shared defender_anims.json origins, so the
existing guns and reload magazines land on the same pixels.

Pixels are fully opaque or empty, then bled so linear filtering does
not fringe. The silhouette outline is ink, with a #F5B951 amber rim.
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_duo as duo

ROOT = Path(__file__).resolve().parents[1]
SKINS = ROOT / "assets" / "art" / "characters" / "skins"
SHOTS = Path("/opt/cursor/artifacts")

HEIGHT = duo.HEIGHT
CX = duo.CX
SOLE = duo.SOLE
LEFT = 693
WIDTH = 414
AMBER = (245, 185, 81, 255)
INK = duo.INK

WIMPLE = (239, 230, 210, 255)
WIMPLE_S = (196, 184, 164, 255)
WIMPLE_H = (255, 250, 240, 255)
SILVER = (176, 184, 196, 255)
SILVER_S = (112, 120, 136, 255)
SILVER_H = (226, 232, 240, 255)
HABIT = (35, 30, 46, 255)
HABIT_S = (18, 14, 26, 255)
HABIT_H = (72, 64, 88, 255)
BRASS = (200, 155, 84, 255)
BRASS_S = (132, 96, 42, 255)
BRASS_H = (236, 206, 140, 255)
CRIMSON = (142, 46, 43, 255)
CRIMSON_S = (92, 26, 28, 255)
CRIMSON_H = (196, 78, 70, 255)
COPPER = (184, 108, 58, 255)
COPPER_S = (118, 64, 32, 255)
COPPER_H = (226, 156, 92, 255)
SKIN = (224, 186, 168, 255)
SKIN_S = (176, 132, 122, 255)
SKIN_H = (244, 214, 198, 255)
BOOT = (28, 20, 24, 255)
BOOT_S = (12, 8, 12, 255)
BOOT_H = (72, 58, 62, 255)

HAT = (27, 30, 31, 255)
HAT_S = (12, 14, 16, 255)
HAT_H = (62, 68, 70, 255)
MOSS = (92, 225, 184, 255)
MOSS_S = (36, 140, 112, 255)
MOSS_H = (186, 255, 226, 255)
COAT = (44, 59, 53, 255)
COAT_S = (24, 34, 30, 255)
COAT_H = (86, 108, 96, 255)
BURLAP = (181, 142, 90, 255)
BURLAP_S = (122, 90, 50, 255)
BURLAP_H = (220, 184, 128, 255)
WHISKER = (168, 156, 140, 255)
BARN_SKIN = (206, 168, 132, 255)
BARN_SKIN_S = (148, 112, 84, 255)
BARN_SKIN_H = (236, 204, 168, 255)


def _rot_pts(pts: list[tuple[float, float]], origin: tuple[float, float], degrees: float) -> list[tuple[float, float]]:
    rad = math.radians(degrees)
    c, s = math.cos(rad), math.sin(rad)
    out = []
    for x, y in pts:
        dx, dy = x - origin[0], y - origin[1]
        out.append((origin[0] + dx * c - dy * s, origin[1] + dx * s + dy * c))
    return out


def _amber_rim(dest: np.ndarray, bands: int = 4) -> None:
    duo._outline_and_rim(dest, bands)
    # Recolor the warm porch rim to the requested amber, and keep the moon rim.
    warm = (
        (dest[:, :, 3] == 255)
        & (dest[:, :, 0] == 255)
        & (dest[:, :, 1] == 150)
        & (dest[:, :, 2] == 78)
    )
    dest[warm, 0] = AMBER[0]
    dest[warm, 1] = AMBER[1]
    dest[warm, 2] = AMBER[2]
    # Also stamp amber on the upper-left moon rim so the comic outline reads gold.
    moon = (
        (dest[:, :, 3] == 255)
        & (dest[:, :, 0] == duo.RIM[0])
        & (dest[:, :, 1] == duo.RIM[1])
        & (dest[:, :, 2] == duo.RIM[2])
    )
    dest[moon, 0] = AMBER[0]
    dest[moon, 1] = AMBER[1]
    dest[moon, 2] = AMBER[2]


def _agnes_palette() -> dict:
    return {
        "skin": SKIN,
        "skin_s": SKIN_S,
        "skin_h": SKIN_H,
        "pants": HABIT,
        "pants_s": HABIT_S,
        "pants_h": HABIT_H,
        "boot": BOOT,
        "boot_s": BOOT_S,
        "boot_h": BOOT_H,
        "sleeve": HABIT,
        "sleeve_s": HABIT_S,
        "sleeve_h": HABIT_H,
        "glove": (48, 40, 52, 255),
        "glove_s": (24, 18, 28, 255),
        "glove_h": (92, 80, 98, 255),
        "nail": (90, 56, 48, 255),
    }


def _barnaby_palette() -> dict:
    return {
        "skin": BARN_SKIN,
        "skin_s": BARN_SKIN_S,
        "skin_h": BARN_SKIN_H,
        "pants": (32, 28, 26, 255),
        "pants_s": (16, 14, 12, 255),
        "pants_h": (68, 60, 54, 255),
        "boot": (36, 24, 18, 255),
        "boot_s": (16, 10, 8, 255),
        "boot_h": (84, 58, 40, 255),
        "sleeve": COAT,
        "sleeve_s": COAT_S,
        "sleeve_h": COAT_H,
        "glove": (58, 42, 30, 255),
        "glove_s": (28, 18, 12, 255),
        "glove_h": (108, 78, 52, 255),
        "nail": (90, 56, 48, 255),
    }


def _reload_index(pose: dict) -> int:
    name = str(pose["name"])
    if name.startswith("reload_"):
        return int(name.split("_")[1])
    return -1


def _draw_agnes(dest: np.ndarray, pose: dict, grip: tuple[float, float], off: tuple[float, float]) -> None:
    pal = _agnes_palette()
    shift = pose["shift"]
    hx = CX + shift[0]
    hy = shift[1]
    name = pose["name"]
    walk = name in ("walk_a", "walk_b")
    shoot = name == "shoot"
    reload_i = _reload_index(pose)
    # Hem flares back on the march. Shoot kicks the whole upper body.
    hem_kick = 18 if name == "walk_a" else (-16 if name == "walk_b" else (10 if shoot else 0))
    wimple_tilt = 0.0
    if name == "walk_a":
        wimple_tilt = -4.0
    elif name == "walk_b":
        wimple_tilt = 4.0
    elif shoot:
        wimple_tilt = -6.0
    elif name == "idle":
        wimple_tilt = math.sin(0.4) * 1.2
    breath = -3.0 if name == "idle" else 0.0
    hy += breath

    hips = (hx, 328 + hy)
    duo._draw_legs(dest, pal, pose, hips, 96, None)
    # Buckle straps follow the same planted/lifted ankles as the shared walk cycle.
    specs = {
        "idle": ((-34, -8, 0), (30, 6, 0)),
        "brace": ((-46, -16, 0), (36, 18, 0)),
        "walk_a": ((-18, -78, 0), (22, 70, 30)),
        "walk_b": ((-22, -72, 30), (18, 76, 0)),
    }[pose["legs"]]
    for hip_x, foot_x, lift in specs:
        ankle_x = hips[0] + hip_x + foot_x
        sole = SOLE - lift
        duo._paint(dest, duo._poly([
            (ankle_x - 16, sole - 28), (ankle_x + 18, sole - 26),
            (ankle_x + 16, sole - 18), (ankle_x - 16, sole - 20),
        ]), BRASS)

    # Pleated Victorian habit, A-frame, hem above the soles.
    habit = [
        (hx - 52, 168 + hy),
        (hx + 50, 164 + hy),
        (hx + 62, 250 + hy),
        (hx + 78 + hem_kick * 0.2, 430 + hy),
        (hx + 40, 448 + hy),
        (hx + 8, 436 + hy),
        (hx - 18, 450 + hy),
        (hx - 70 - hem_kick * 0.15, 428 + hy),
        (hx - 58, 250 + hy),
    ]
    duo._shade(dest, duo._poly(habit), HABIT, HABIT_S, HABIT_H)
    for px in (-28, -8, 12, 32):
        duo._paint(dest, duo._poly([
            (hx + px, 250 + hy), (hx + px + 8, 250 + hy),
            (hx + px + 14, 430 + hy), (hx + px - 2, 430 + hy),
        ]), HABIT_S)
    # High collar / scapular.
    duo._shade(dest, duo._poly([
        (hx - 28, 148 + hy), (hx + 30, 146 + hy),
        (hx + 26, 188 + hy), (hx - 24, 190 + hy),
    ]), HABIT_H, HABIT, WIMPLE_S)
    # Vertical brass bell-chain down the scapular.
    for i, y in enumerate(range(196, 300, 16)):
        duo._shade(dest, duo._ellipse((hx - 6, y + hy, hx + 8, y + 12 + hy)), BRASS, BRASS_S, BRASS_H)
        if i % 2 == 0:
            duo._paint(dest, duo._disc((hx + 1, y + 6 + hy), 2.2), BRASS_S)
    # Crimson wax-seal shoulder clasp.
    duo._shade(dest, duo._poly([
        (hx + 28, 168 + hy), (hx + 52, 164 + hy),
        (hx + 50, 190 + hy), (hx + 26, 192 + hy),
    ]), CRIMSON, CRIMSON_S, CRIMSON_H)
    duo._paint(dest, duo._disc((hx + 39, 178 + hy), 5.0), CRIMSON_H)

    # Swinging copper hip censer, always below the waist and clear of the hands.
    swing = 10.0 if name == "walk_a" else (-12.0 if name == "walk_b" else (6.0 if shoot else 0.0))
    if reload_i >= 0:
        swing = -8.0 + reload_i * 2.0
    censer_x = hx - 46 + swing
    censer_y = 368 + hy
    duo._paint(dest, duo._capsule((hx - 18, 318 + hy), (censer_x, censer_y - 18), 2.4), BRASS_S)
    duo._shade(dest, duo._poly([
        (censer_x - 14, censer_y - 16),
        (censer_x + 16, censer_y - 14),
        (censer_x + 18, censer_y + 18),
        (censer_x + 4, censer_y + 28),
        (censer_x - 16, censer_y + 16),
    ]), COPPER, COPPER_S, COPPER_H)
    duo._paint(dest, duo._disc((censer_x + 1, censer_y + 4), 4.0), AMBER)

    # Neck and face.
    duo._shade(dest, duo._capsule((hx, 142 + hy), (hx, 176 + hy), 13), SKIN, SKIN_S, SKIN_H)
    head = (hx + 2, 112 + hy)
    duo._shade(dest, duo._ellipse((head[0] - 36, head[1] - 34, head[0] + 38, head[1] + 40)), SKIN, SKIN_S, SKIN_H)
    # Geometric silver bangs.
    duo._shade(dest, duo._poly([
        (head[0] - 28, head[1] - 22),
        (head[0] - 8, head[1] - 28),
        (head[0] + 10, head[1] - 26),
        (head[0] + 26, head[1] - 18),
        (head[0] + 18, head[1] - 6),
        (head[0] - 20, head[1] - 8),
    ]), SILVER, SILVER_S, SILVER_H)
    # Stern eyes.
    for ex, px in ((-14, 3), (14, 4)):
        eye = (head[0] + ex, head[1] + 4)
        duo._paint(dest, duo._ellipse((eye[0] - 9, eye[1] - 6, eye[0] + 9, eye[1] + 6)), (244, 240, 234, 255))
        duo._paint(dest, duo._disc((eye[0] + px, eye[1] + 2), 3.4), (20, 14, 16, 255))
    duo._paint(dest, duo._poly([
        (head[0] + 2, head[1] + 10), (head[0] + 12, head[1] + 12),
        (head[0] + 8, head[1] + 22), (head[0], head[1] + 18),
    ]), SKIN_S)
    duo._paint(dest, duo._capsule((head[0] - 10, head[1] + 28), (head[0] + 12, head[1] + 30), 2.2), (72, 36, 40, 255))

    # Wide-brimmed sharp-faceted winged wimple.
    brim = [
        (head[0] - 108, head[1] - 6),
        (head[0] - 86, head[1] - 28),
        (head[0] - 70, head[1] - 8),
        (head[0] - 52, head[1] - 58),
        (head[0] - 18, head[1] - 74),
        (head[0] + 16, head[1] - 76),
        (head[0] + 54, head[1] - 56),
        (head[0] + 74, head[1] - 6),
        (head[0] + 92, head[1] - 26),
        (head[0] + 112, head[1] - 2),
        (head[0] + 70, head[1] + 18),
        (head[0] + 28, head[1] + 6),
        (head[0] - 24, head[1] + 8),
        (head[0] - 68, head[1] + 20),
    ]
    brim = _rot_pts(brim, head, wimple_tilt)
    duo._shade(dest, duo._poly(brim), WIMPLE, WIMPLE_S, WIMPLE_H)
    # Inner face opening so the bangs and eyes stay readable.
    opening = _rot_pts([
        (head[0] - 30, head[1] - 18),
        (head[0] + 32, head[1] - 20),
        (head[0] + 28, head[1] + 36),
        (head[0] - 26, head[1] + 38),
    ], head, wimple_tilt * 0.4)
    # Repaint the face over the wimple opening.
    duo._shade(dest, duo._poly(opening), SKIN, SKIN_S, SKIN_H)
    duo._shade(dest, duo._poly([
        (head[0] - 28, head[1] - 22),
        (head[0] - 8, head[1] - 28),
        (head[0] + 10, head[1] - 26),
        (head[0] + 26, head[1] - 18),
        (head[0] + 18, head[1] - 6),
        (head[0] - 20, head[1] - 8),
    ]), SILVER, SILVER_S, SILVER_H)
    for ex, px in ((-14, 3), (14, 4)):
        eye = (head[0] + ex, head[1] + 4)
        duo._paint(dest, duo._ellipse((eye[0] - 9, eye[1] - 6, eye[0] + 9, eye[1] + 6)), (244, 240, 234, 255))
        duo._paint(dest, duo._disc((eye[0] + px, eye[1] + 2), 3.4), (20, 14, 16, 255))
    duo._paint(dest, duo._capsule((head[0] - 10, head[1] + 28), (head[0] + 12, head[1] + 30), 2.2), (72, 36, 40, 255))
    # Chin strap of the wimple.
    duo._shade(dest, duo._poly([
        (head[0] - 26, head[1] + 30),
        (head[0] + 28, head[1] + 28),
        (head[0] + 22, head[1] + 48),
        (head[0] - 20, head[1] + 50),
    ]), WIMPLE, WIMPLE_S, WIMPLE_H)

    shoulder_a = (hx + 38, 184 + hy)
    shoulder_b = (hx - 34, 190 + hy)
    lower, upper = (grip, off) if grip[1] >= off[1] else (off, grip)
    duo._draw_arm(dest, shoulder_b, upper, pal, 12, duo._span(shoulder_b, upper))
    duo._draw_arm(dest, shoulder_a, lower, pal, 13, duo._span(shoulder_a, lower))
    # Reload: right hand slams a brass shell from the belt chain.
    if reload_i in (2, 3, 4):
        shell = (hx + 8, 300 + hy - reload_i * 4)
        duo._shade(dest, duo._poly([
            (shell[0] - 6, shell[1] - 10), (shell[0] + 7, shell[1] - 10),
            (shell[0] + 7, shell[1] + 12), (shell[0] - 6, shell[1] + 12),
        ]), BRASS, BRASS_S, BRASS_H)


def _draw_barnaby(dest: np.ndarray, pose: dict, grip: tuple[float, float], off: tuple[float, float]) -> None:
    pal = _barnaby_palette()
    shift = pose["shift"]
    hx = CX + shift[0]
    hy = shift[1]
    name = pose["name"]
    shoot = name == "shoot"
    reload_i = _reload_index(pose)
    hunch = 10.0 if name == "idle" else (0.0 if name == "aim" else 6.0)
    if shoot:
        hunch = 4.0
    hat_bob = 0.0
    hat_tilt = -8.0
    if name == "walk_a":
        hat_bob = -8.0
        hat_tilt = -12.0
    elif name == "walk_b":
        hat_bob = 6.0
        hat_tilt = -4.0
    elif shoot:
        hat_bob = -10.0
        hat_tilt = -14.0
    elif reload_i >= 0:
        # Theatrical hat-tip: brim dips over the eyes mid-reload.
        dip = [0, 6, 14, 22, 18, 10, 4, 0][reload_i]
        hat_bob = float(dip)
        hat_tilt = -8.0 - dip * 0.35
    hy += hunch * 0.15

    # Forked coattails kick up on the wide stride.
    kick = 0
    if name == "walk_a":
        kick = 28
    elif name == "walk_b":
        kick = 22
    elif shoot:
        kick = 12
    coat_l = [
        (hx - 58, 176 + hy), (hx - 10, 186 + hy), (hx - 18, 280 + hy),
        (hx - 86, 478 + hy - kick), (hx - 118, 438 + hy - kick), (hx - 86, 230 + hy),
    ]
    coat_r = [
        (hx + 8, 184 + hy), (hx + 54, 172 + hy), (hx + 96, 236 + hy),
        (hx + 88, 462 + hy - kick * 0.6), (hx + 48, 444 + hy), (hx + 16, 286 + hy),
    ]
    duo._shade(dest, duo._or_mask(duo._poly(coat_l), duo._poly(coat_r)), COAT, COAT_S, COAT_H)
    # Diagonal rolled burlap seed-sack behind the shoulder.
    sack = [
        (hx - 78, 150 + hy), (hx - 28, 138 + hy), (hx + 8, 168 + hy),
        (hx - 18, 250 + hy), (hx - 72, 236 + hy), (hx - 96, 188 + hy),
    ]
    duo._shade(dest, duo._poly(sack), BURLAP, BURLAP_S, BURLAP_H)
    duo._paint(dest, duo._capsule((hx - 70, 168 + hy), (hx - 20, 210 + hy), 2.0), BURLAP_S)

    duo._draw_legs(dest, pal, pose, (hx, 322 + hy), 70, None)
    # Chunky copper belt lantern at the knee.
    lantern_x = hx + 34
    lantern_y = 392 + hy
    if name == "walk_a":
        lantern_y -= 10
    elif name == "walk_b":
        lantern_y += 6
    duo._paint(dest, duo._capsule((hx + 10, 318 + hy), (lantern_x, lantern_y - 16), 2.2), COPPER_S)
    duo._shade(dest, duo._poly([
        (lantern_x - 12, lantern_y - 16),
        (lantern_x + 14, lantern_y - 14),
        (lantern_x + 16, lantern_y + 18),
        (lantern_x - 14, lantern_y + 20),
    ]), COPPER, COPPER_S, COPPER_H)
    duo._paint(dest, duo._disc((lantern_x + 1, lantern_y + 2), 5.0), AMBER)

    # Hunched torso / vest.
    duo._shade(dest, duo._poly([
        (hx - 30, 178 + hy), (hx + 28, 174 + hy),
        (hx + 26, 312 + hy), (hx - 28, 316 + hy),
    ]), (36, 32, 30, 255), (18, 16, 14, 255), (78, 70, 64, 255))
    duo._paint(dest, duo._poly([
        (hx - 28, 292 + hy), (hx + 26, 288 + hy),
        (hx + 28, 312 + hy), (hx - 26, 316 + hy),
    ]), COPPER_S)

    duo._shade(dest, duo._capsule((hx + 2, 150 + hy), (hx + 4, 186 + hy), 12), BARN_SKIN, BARN_SKIN_S, BARN_SKIN_H)
    head = (hx + 4, 118 + hy)
    duo._shade(dest, duo._ellipse((head[0] - 34, head[1] - 32, head[0] + 36, head[1] + 38)), BARN_SKIN, BARN_SKIN_S, BARN_SKIN_H)
    # Tufted geometric whiskers.
    duo._shade(dest, duo._poly([
        (head[0] - 36, head[1] + 10), (head[0] - 8, head[1] + 18),
        (head[0] - 14, head[1] + 40), (head[0] - 42, head[1] + 28),
    ]), WHISKER, (110, 100, 88, 255), (210, 200, 184, 255))
    duo._shade(dest, duo._poly([
        (head[0] + 8, head[1] + 18), (head[0] + 38, head[1] + 8),
        (head[0] + 44, head[1] + 28), (head[0] + 12, head[1] + 40),
    ]), WHISKER, (110, 100, 88, 255), (210, 200, 184, 255))
    for ex, px in ((-12, 3), (13, 4)):
        eye = (head[0] + ex, head[1] + 2)
        duo._paint(dest, duo._ellipse((eye[0] - 8, eye[1] - 6, eye[0] + 8, eye[1] + 6)), (244, 240, 234, 255))
        duo._paint(dest, duo._disc((eye[0] + px, eye[1] + 2), 3.2), (20, 14, 16, 255))
    duo._paint(dest, duo._capsule((head[0] - 8, head[1] + 26), (head[0] + 10, head[1] + 24), 2.0), (72, 40, 36, 255))

    # Tall crooked faceted stovepipe.
    hat_origin = (head[0] + 2, head[1] - 18 + hat_bob)
    crown = [
        (hat_origin[0] - 28, hat_origin[1] + 8),
        (hat_origin[0] - 22, hat_origin[1] - 78),
        (hat_origin[0] - 8, hat_origin[1] - 92),
        (hat_origin[0] + 18, hat_origin[1] - 88),
        (hat_origin[0] + 30, hat_origin[1] - 70),
        (hat_origin[0] + 26, hat_origin[1] + 6),
    ]
    brim = [
        (hat_origin[0] - 48, hat_origin[1] + 10),
        (hat_origin[0] + 50, hat_origin[1] + 6),
        (hat_origin[0] + 46, hat_origin[1] + 20),
        (hat_origin[0] - 44, hat_origin[1] + 24),
    ]
    crown = _rot_pts(crown, hat_origin, hat_tilt)
    brim = _rot_pts(brim, hat_origin, hat_tilt)
    duo._shade(dest, duo._or_mask(duo._poly(crown), duo._poly(brim)), HAT, HAT_S, HAT_H)
    # Glowing patina-copper moss buckle.
    buckle = _rot_pts([
        (hat_origin[0] - 10, hat_origin[1] - 8),
        (hat_origin[0] + 14, hat_origin[1] - 10),
        (hat_origin[0] + 14, hat_origin[1] + 6),
        (hat_origin[0] - 10, hat_origin[1] + 8),
    ], hat_origin, hat_tilt)
    duo._shade(dest, duo._poly(buckle), MOSS, MOSS_S, MOSS_H)
    # Dried thistle tag.
    tag = _rot_pts([
        (hat_origin[0] + 22, hat_origin[1] - 4),
        (hat_origin[0] + 30, hat_origin[1] + 18),
        (hat_origin[0] + 24, hat_origin[1] + 22),
        (hat_origin[0] + 16, hat_origin[1] + 2),
    ], hat_origin, hat_tilt)
    duo._shade(dest, duo._poly(tag), BURLAP, BURLAP_S, BURLAP_H)

    shoulder_a = (hx + 40, 188 + hy)
    shoulder_b = (hx - 32, 196 + hy)
    lower, upper = (grip, off) if grip[1] >= off[1] else (off, grip)
    duo._draw_arm(dest, shoulder_b, upper, pal, 13, duo._span(shoulder_b, upper))
    duo._draw_arm(dest, shoulder_a, lower, pal, 14, duo._span(shoulder_a, lower))
    # Neck again so the head cannot separate after the arms.
    duo._shade(dest, duo._capsule((hx + 2, 150 + hy), (hx + 2, 190 + hy), 11), BARN_SKIN, BARN_SKIN_S, BARN_SKIN_H)


def draw_body(kind: str, pose: dict) -> tuple[np.ndarray, np.ndarray, tuple[float, float], tuple[float, float]]:
    dest = duo._blank()
    hands = duo._blank()
    shift = pose["shift"]
    origin = (pose["origin"][0] + shift[0], pose["origin"][1] + shift[1])
    angle = pose["angle"]
    dual = kind == "barnaby"
    off_local = duo.DUAL if dual else duo.SUPPORT
    grip = origin
    off = duo._hand(origin, angle, off_local)
    pal = _barnaby_palette() if dual else _agnes_palette()
    if dual:
        _draw_barnaby(dest, pose, grip, off)
        duo._draw_hand(hands, grip, angle, pal, 14, True)
        duo._draw_hand(hands, off, angle, pal, 13, True)
    else:
        _draw_agnes(dest, pose, grip, off)
        duo._draw_hand(hands, grip, angle, pal, 13, False)
        duo._draw_hand(hands, off, angle, pal, 10, False)
    _amber_rim(dest)
    _amber_rim(hands)
    return dest, hands, grip, off


def _clip_ok(frame: np.ndarray) -> bool:
    xs = np.nonzero(frame[:, :, 3] > 0)[1]
    if xs.size == 0:
        return False
    return int(xs.min()) >= LEFT and int(xs.max()) < LEFT + WIDTH


def write_sheet(kind: str, key: str) -> tuple[list[Image.Image], list[Image.Image], list[dict]]:
    cells_b: list[Image.Image] = []
    cells_h: list[Image.Image] = []
    metas: list[dict] = []
    errors: list[str] = []
    for pose in duo.POSES:
        body, hand, grip, off = draw_body(kind, pose)
        if not _clip_ok(body) or not _clip_ok(hand):
            errors.append(f"{key}:{pose['name']} silhouette leaves the shared 414px cell")
        cell_b = duo._cell(body, LEFT, WIDTH)
        cell_h = duo._cell(hand, LEFT, WIDTH)
        cells_b.append(cell_b)
        cells_h.append(cell_h)
        errors.extend(duo._qa(f"{key}:{pose['name']}", cell_b, cell_h))
        metas.append({
            "pose": pose,
            "grip": grip,
            "off": off,
            "cell_grip": (grip[0] - LEFT, grip[1]),
            "cell_off": (off[0] - LEFT, off[1]),
        })
        print(f"drew {key} {pose['name']}")
    if errors:
        for line in errors:
            print("QA", line)
        raise SystemExit(f"{len(errors)} checks failed for {key}")
    sheet = Image.new("RGBA", (WIDTH * len(duo.POSES), HEIGHT * 2), (0, 0, 0, 0))
    for i, (body, hand) in enumerate(zip(cells_b, cells_h)):
        sheet.paste(body, (i * WIDTH, 0))
        sheet.paste(hand, (i * WIDTH, HEIGHT))
    SKINS.mkdir(parents=True, exist_ok=True)
    path = SKINS / f"{key}.png"
    sheet.save(path)
    print(f"sheet {key} {sheet.size} -> {path}")
    return cells_b, cells_h, metas


def _load_cells(path: Path) -> tuple[list[Image.Image], list[Image.Image]]:
    sheet = Image.open(path).convert("RGBA")
    bodies, hands = [], []
    for i in range(13):
        bodies.append(sheet.crop((i * WIDTH, 0, (i + 1) * WIDTH, HEIGHT)))
        hands.append(sheet.crop((i * WIDTH, HEIGHT, (i + 1) * WIDTH, HEIGHT * 2)))
    return bodies, hands


def _composite_cell(body: Image.Image, hands: Image.Image) -> Image.Image:
    cell = Image.new("RGBA", (WIDTH, HEIGHT), (0, 0, 0, 0))
    cell.alpha_composite(body)
    cell.alpha_composite(hands)
    return cell


def write_qa_sheet(agnes, barnaby) -> Path:
    p1_b, p1_h = _load_cells(SKINS / "p1.png")
    p2_b, p2_h = _load_cells(SKINS / "p2.png")
    frames = [0, 1, 2, 3, 4, 5, 8, 11]
    labels = ["idle", "walk_a", "walk_b", "aim", "shoot", "reload_0", "reload_3", "reload_6"]
    rows = [
        ("P1 Pistol Guard", p1_b, p1_h),
        ("P2 Rust Gunner", p2_b, p2_h),
        ("P5 Sister Agnes", agnes[0], agnes[1]),
        ("P6 Barnaby Wick", barnaby[0], barnaby[1]),
    ]
    scale = 0.42
    cw, ch = int(WIDTH * scale), int(HEIGHT * scale)
    sheet = Image.new("RGBA", (24 + len(frames) * (cw + 8), 36 + len(rows) * (ch + 28)), (12, 10, 18, 255))
    draw = ImageDraw.Draw(sheet)
    for r, (title, bodies, hands) in enumerate(rows):
        top = 12 + r * (ch + 28)
        draw.text((10, top), title, fill=(245, 233, 211, 255))
        for c, idx in enumerate(frames):
            comp = _composite_cell(bodies[idx], hands[idx]).resize((cw, ch), Image.Resampling.BOX)
            sheet.alpha_composite(comp, (16 + c * (cw + 8), top + 16))
            if r == 0:
                draw.text((16 + c * (cw + 8), 8), labels[c], fill=(168, 155, 179, 255))
    SHOTS.mkdir(parents=True, exist_ok=True)
    path = SHOTS / "agnes_and_barnaby_sheet_qa.png"
    sheet.save(path)
    print(f"qa sheet {path} {sheet.size}")
    return path


def frame_qa_report(key: str, bodies: list[Image.Image], hands: list[Image.Image]) -> list[str]:
    errors = []
    if len(bodies) != 13 or len(hands) != 13:
        errors.append(f"{key} expected 13 frames")
    for i, pose in enumerate(duo.POSES):
        errors.extend(duo._qa(f"{key}:{pose['name']}", bodies[i], hands[i]))
        arr = np.asarray(bodies[i])
        amber = (
            (arr[:, :, 3] == 255)
            & (arr[:, :, 0] > 220)
            & (arr[:, :, 1] > 160)
            & (arr[:, :, 1] < 210)
            & (arr[:, :, 2] < 120)
        )
        if int(amber.sum()) < 40:
            errors.append(f"{key}:{pose['name']} missing amber rim ({int(amber.sum())} px)")
    return errors


def main() -> None:
    agnes = write_sheet("agnes", "p5_agnes")
    barnaby = write_sheet("barnaby", "p6_barnaby")
    extra = frame_qa_report("p5_agnes", agnes[0], agnes[1]) + frame_qa_report("p6_barnaby", barnaby[0], barnaby[1])
    if extra:
        for line in extra:
            print("QA", line)
        raise SystemExit(f"{len(extra)} post checks failed")
    write_qa_sheet(agnes, barnaby)
    print("new defenders ok")


if __name__ == "__main__":
    main()
