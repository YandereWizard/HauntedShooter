#!/usr/bin/env python3
"""Draw The Choirless Bishop sprite frames and a labeled QA sheet.

Bold faceted geometric cartoon-comic shapes, ink silhouette, and a #F5B951
amber rim. The figure hovers: chain-wisps stop above a transparent pad so the
view can plant a separate elliptical contact shadow on the hill.

    python3 tools/make_choirless_bishop.py
"""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets" / "art" / "characters"
SHOTS = Path("/opt/cursor/artifacts")

# Grave Colossus walk canvas is 504x620. Bishop is ~1.25x taller and ~1.5x wider.
W, H = 860, 840
CX = W // 2
# Lowest opaque pixel sits above this pad so the hover gap stays readable.
HOVER_PAD = 36
SOLE = H - HOVER_PAD

INK = (14, 8, 16, 255)
ROBE = (35, 26, 44, 255)
ROBE_S = (22, 16, 30, 255)
ROBE_H = (62, 48, 78, 255)
CRIMSON = (142, 46, 43, 255)
CRIMSON_S = (92, 26, 28, 255)
CRIMSON_H = (188, 78, 70, 255)
BRASS = (200, 155, 84, 255)
BRASS_S = (132, 96, 42, 255)
BRASS_H = (236, 206, 140, 255)
CYAN = (92, 225, 230, 255)
CYAN_S = (36, 140, 148, 255)
CYAN_H = (186, 248, 250, 255)
FIRE = (242, 125, 82, 255)
FIRE_S = (168, 62, 36, 255)
FIRE_H = (255, 196, 140, 255)
BONE = (239, 230, 210, 255)
BONE_S = (176, 164, 142, 255)
BONE_H = (255, 250, 240, 255)
AMBER = (245, 185, 81, 255)
CHAIN = (86, 90, 102, 255)
CHAIN_H = (168, 174, 186, 255)
STEAM = (220, 228, 232, 180)


def _poly(draw: ImageDraw.ImageDraw, pts, fill, outline=INK, width: int = 5) -> None:
    draw.polygon(pts, fill=fill, outline=outline)
    if width > 1 and outline is not None:
        draw.line(pts + [pts[0]], fill=outline, width=width, joint="curve")


def _facet(draw: ImageDraw.ImageDraw, pts, fill, shade=None) -> None:
    _poly(draw, pts, fill)
    if shade is not None and len(pts) >= 3:
        mid = pts[len(pts) // 2]
        _poly(draw, [pts[0], mid, pts[-1]], shade, outline=None, width=0)


def _rim(img: Image.Image) -> None:
    """Amber rim on the lit top-right silhouette, matching existing enemies."""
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


def _bleed(img: Image.Image) -> None:
    import numpy as np
    arr = np.array(img)
    alpha = arr[:, :, 3]
    empty = alpha < 20
    acc = np.zeros(arr.shape[:2] + (3,), dtype=np.int32)
    n = np.zeros(arr.shape[:2], dtype=np.int32)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            shifted = np.roll(np.roll(arr, oy, axis=0), ox, axis=1)
            mask = shifted[:, :, 3] >= 200
            acc[mask] += shifted[:, :, :3][mask]
            n[mask] += 1
    fill = empty & (n > 0)
    arr[fill, 0] = (acc[fill, 0] / n[fill]).astype(np.uint8)
    arr[fill, 1] = (acc[fill, 1] / n[fill]).astype(np.uint8)
    arr[fill, 2] = (acc[fill, 2] / n[fill]).astype(np.uint8)
    arr[fill, 3] = 90
    img.paste(Image.fromarray(arr, "RGBA"))


def _blank() -> tuple[Image.Image, ImageDraw.ImageDraw]:
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def _pipes(draw: ImageDraw.ImageDraw, bob: int, glow: bool, burst: float, phase2: bool, broken: int = 0) -> None:
    """Six organ pipes fanned as jagged wings behind the shoulders."""
    specs = [
        (-268, -318, 50, 258, -18),
        (-210, -352, 44, 300, -10),
        (-150, -372, 40, 326, -4),
        (150, -372, 40, 326, 4),
        (210, -352, 44, 300, 10),
        (268, -318, 50, 258, 18),
    ]
    core = FIRE if phase2 else CYAN
    core_h = FIRE_H if phase2 else CYAN_H
    for i, (ox, top, width, length, tilt) in enumerate(specs):
        spread = burst * (12 + i * 3)
        x = CX + ox + int(math.copysign(spread, ox))
        if burst > 0.0 or broken > 0:
            x = max(92, min(W - 92, x))
        y = 210 + top // 8 + bob + broken * 10
        lean = tilt + burst * (8 if ox > 0 else -8) + broken * (5 if ox > 0 else -5)
        if broken >= 2 and i in (0, 5):
            length = int(length * 0.62)
        if broken >= 3:
            length = int(length * 0.48)
            y += 36
        rad = math.radians(lean)
        dx, dy = math.sin(rad), math.cos(rad)
        px, py = math.cos(rad), -math.sin(rad)
        half = width * 0.5
        tip = (x + dx * 8, y)
        base = (x + dx * length, y + dy * length)
        left_t = (tip[0] - px * half, tip[1] - py * half)
        right_t = (tip[0] + px * half, tip[1] + py * half)
        left_b = (base[0] - px * half * 0.82, base[1] - py * half * 0.82)
        right_b = (base[0] + px * half * 0.82, base[1] + py * half * 0.82)
        body = BRASS_H if glow else BRASS
        shade = BRASS if glow else BRASS_S
        _facet(draw, [left_t, right_t, right_b, left_b], body, shade)
        mouth_y = tip[1] + 18
        draw.rectangle([tip[0] - half * 0.45, mouth_y, tip[0] + half * 0.45, mouth_y + 16], fill=INK)
        if glow:
            draw.ellipse([tip[0] - 10, tip[1] - 8, tip[0] + 10, tip[1] + 14], fill=core_h)
        # Pipe stays visually joined to the shoulder plate.
        join = (CX + int(ox * 0.42), 292 + bob + broken * 8)
        _poly(draw, [left_b, right_b, join], BRASS_S, width=4)
        if broken >= 2 and i in (1, 4):
            crack = (tip[0] + dx * length * 0.45, tip[1] + dy * length * 0.45)
            draw.line([crack, (crack[0] + (10 if ox > 0 else -10), crack[1] + 18)], fill=INK, width=4)


def _rose(draw: ImageDraw.ImageDraw, bob: int, flare: bool, cracked: bool, flash: bool) -> None:
    cx, cy, r = CX, 338 + bob, 62
    glass = FIRE if cracked else CYAN
    glass_h = FIRE_H if cracked else CYAN_H
    glass_s = FIRE_S if cracked else CYAN_S
    if flash:
        glass, glass_h = BONE_H, AMBER
    if flare:
        glass_h = AMBER
    draw.ellipse([cx - r - 8, cy - r - 8, cx + r + 8, cy + r + 8], fill=BRASS_S, outline=INK, width=5)
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=glass_s, outline=INK, width=4)
    for i in range(8):
        a0 = math.radians(i * 45 - 12)
        a1 = math.radians(i * 45 + 12)
        p0 = (cx + math.cos(a0) * 10, cy + math.sin(a0) * 10)
        p1 = (cx + math.cos(a0) * (r - 8), cy + math.sin(a0) * (r - 8))
        p2 = (cx + math.cos(a1) * (r - 8), cy + math.sin(a1) * (r - 8))
        _poly(draw, [p0, p1, p2], glass if i % 2 == 0 else glass_h, width=2)
    draw.ellipse([cx - 16, cy - 16, cx + 16, cy + 16], fill=glass_h, outline=INK, width=3)
    if cracked:
        draw.line([(cx - 28, cy - 40), (cx - 6, cy - 4), (cx + 18, cy + 36)], fill=INK, width=4)
        draw.line([(cx + 8, cy - 44), (cx + 22, cy + 8)], fill=FIRE_H, width=3)
        draw.polygon([(cx - 8, cy + 6), (cx + 26, cy + 18), (cx + 4, cy + 40)], fill=FIRE)
        draw.polygon([(cx - 34, cy - 8), (cx - 10, cy - 22), (cx - 4, cy + 4)], fill=CYAN_H)
        draw.polygon([(cx + 12, cy - 18), (cx + 36, cy - 6), (cx + 18, cy + 16)], fill=FIRE_H)


def _miter(draw: ImageDraw.ImageDraw, bob: int, cracked: bool, death: int, snap: float) -> None:
    peak_y = 78 + bob + int(snap * 10)
    band_y = 188 + bob
    if not cracked and death <= 0:
        left_peak = (CX - 78, peak_y + 36)
        right_peak = (CX + 78, peak_y + 18)
        _facet(
            draw,
            [left_peak, (CX - 8, peak_y - 8), (CX - 18, band_y), (CX - 92, band_y + 8)],
            BRASS,
            BRASS_S,
        )
        _facet(
            draw,
            [right_peak, (CX + 10, peak_y - 22), (CX + 96, band_y + 4), (CX + 16, band_y)],
            BRASS_H,
            BRASS,
        )
        draw.rectangle([CX - 96, band_y - 6, CX + 96, band_y + 22], fill=CRIMSON, outline=INK, width=4)
        draw.rectangle([CX - 18, band_y - 2, CX + 18, band_y + 18], fill=BRASS_H, outline=INK, width=3)
        return
    # Phase 2 / death: two cracked halves stay centered on the skull.
    gap = 14 + death * 18
    lift = death * 18
    lean = 6 + death * 4
    left_peak = (CX - 62 - gap // 2 - lean, peak_y + 10 - lift)
    right_peak = (CX + 62 + gap // 2 + lean, peak_y + 10 - lift)
    _facet(
        draw,
        [
            left_peak,
            (CX - 8 - gap // 2, peak_y - 18 - lift),
            (CX - 6 - gap // 2, band_y - lift // 2),
            (CX - 92 - gap // 4, band_y + 6),
        ],
        BRASS,
        BRASS_S,
    )
    _facet(
        draw,
        [
            right_peak,
            (CX + 8 + gap // 2, peak_y - 18 - lift),
            (CX + 92 + gap // 4, band_y + 4),
            (CX + 6 + gap // 2, band_y - lift // 2),
        ],
        BRASS_H,
        BRASS,
    )
    draw.rectangle([CX - 96, band_y - 6, CX + 96, band_y + 22], fill=CRIMSON, outline=INK, width=4)
    draw.rectangle([CX - 18, band_y - 2, CX + 18, band_y + 18], fill=BRASS_H, outline=INK, width=3)
    # Jagged crack and furnace glow sit in the split, never off to one side.
    crack = [
        (CX - 2, peak_y + 8 - lift),
        (CX + 6, peak_y + 36 - lift),
        (CX - 8, peak_y + 62 - lift // 2),
        (CX + 4, band_y - 8),
    ]
    draw.line(crack, fill=FIRE_H, width=4)
    draw.line([(CX + 1, peak_y + 18 - lift), (CX - 4, peak_y + 50 - lift)], fill=INK, width=3)
    draw.ellipse([CX - 16, peak_y + 42 - lift, CX + 16, peak_y + 78 - lift], fill=FIRE)
    draw.ellipse([CX - 8, peak_y + 50 - lift, CX + 8, peak_y + 68 - lift], fill=FIRE_H)


def _skull(draw: ImageDraw.ImageDraw, bob: int, snap: float, eyes) -> None:
    ox = int(snap * 16)
    top = 196 + bob + int(snap * 8) - int(max(snap - 1.0, 0.0) * 10)
    _facet(
        draw,
        [(CX - 52 + ox, top + 18), (CX + 50 + ox, top + 10), (CX + 58 + ox, top + 78), (CX - 56 + ox, top + 84)],
        BONE,
        BONE_S,
    )
    draw.ellipse([CX - 28 + ox, top + 32, CX - 6 + ox, top + 56], fill=INK)
    draw.ellipse([CX + 8 + ox, top + 30, CX + 30 + ox, top + 54], fill=INK)
    draw.ellipse([CX - 24 + ox, top + 36, CX - 12 + ox, top + 50], fill=eyes)
    draw.ellipse([CX + 12 + ox, top + 34, CX + 24 + ox, top + 48], fill=eyes)
    draw.polygon(
        [(CX - 8 + ox, top + 58), (CX + 8 + ox, top + 58), (CX + ox, top + 72)],
        fill=BONE_S,
    )
    for i in range(4):
        x = CX - 22 + i * 14 + ox
        draw.rectangle([x, top + 74, x + 8, top + 86], fill=BONE_H, outline=INK)


def _robe(draw: ImageDraw.ImageDraw, bob: int, sway: int, slam: float, crumple: int = 0) -> None:
    shoulder_y = 286 + bob + crumple * 22
    hem = SOLE - 78 + int(slam * 10) + crumple * 10
    if crumple >= 2:
        hem = min(hem, SOLE - 70)
    if crumple >= 3:
        hem = SOLE - 86
        shoulder_y = 520 + bob
    _facet(
        draw,
        [
            (CX - 138, shoulder_y),
            (CX + 138, shoulder_y - 4),
            (CX + 102 + sway, hem),
            (CX + 22 + sway, hem + 28),
            (CX - 26 + sway, hem + 10),
            (CX - 108 + sway, hem - 6),
        ],
        ROBE,
        ROBE_S,
    )
    _facet(
        draw,
        [(CX - 28, shoulder_y + 8), (CX + 34, shoulder_y + 4), (CX + 22 + sway, hem - 8), (CX - 18 + sway, hem)],
        CRIMSON,
        CRIMSON_S,
    )
    # Stole tails stay attached to the chest.
    _poly(draw, [(CX - 70, shoulder_y + 20), (CX - 48, shoulder_y + 20), (CX - 58 + sway, hem - 20), (CX - 82 + sway, hem - 28)], CRIMSON_H, width=3)
    _poly(draw, [(CX + 48, shoulder_y + 18), (CX + 70, shoulder_y + 18), (CX + 78 + sway, hem - 16), (CX + 52 + sway, hem - 24)], CRIMSON, width=3)


def _arms(draw: ImageDraw.ImageDraw, bob: int, pose: str) -> None:
    if pose == "telegraph":
        left = [(CX - 118, 318 + bob), (CX - 188, 168 + bob), (CX - 162, 150 + bob), (CX - 92, 300 + bob)]
        right = [(CX + 118, 318 + bob), (CX + 188, 168 + bob), (CX + 162, 150 + bob), (CX + 92, 300 + bob)]
        hands = [(CX - 198, 138 + bob), (CX + 198, 138 + bob)]
    elif pose == "attack":
        left = [(CX - 118, 318 + bob), (CX - 150, 470 + bob), (CX - 118, 492 + bob), (CX - 86, 340 + bob)]
        right = [(CX + 118, 318 + bob), (CX + 150, 470 + bob), (CX + 118, 492 + bob), (CX + 86, 340 + bob)]
        hands = [(CX - 132, 508 + bob), (CX + 132, 508 + bob)]
    elif pose == "hurt":
        left = [(CX - 108, 318 + bob), (CX - 156, 300 + bob), (CX - 142, 282 + bob), (CX - 86, 304 + bob)]
        right = [(CX + 108, 318 + bob), (CX + 150, 336 + bob), (CX + 132, 354 + bob), (CX + 86, 334 + bob)]
        hands = [(CX - 164, 276 + bob), (CX + 156, 348 + bob)]
    else:
        left = [(CX - 108, 318 + bob), (CX - 154, 368 + bob), (CX - 136, 386 + bob), (CX - 86, 334 + bob)]
        right = [(CX + 108, 318 + bob), (CX + 154, 368 + bob), (CX + 136, 386 + bob), (CX + 86, 334 + bob)]
        hands = [(CX - 160, 392 + bob), (CX + 160, 392 + bob)]
    _facet(draw, left, ROBE_H, ROBE)
    _facet(draw, right, ROBE_H, ROBE)
    for hx, hy in hands:
        draw.ellipse([hx - 16, hy - 14, hx + 16, hy + 16], fill=BONE, outline=INK, width=4)
        draw.rectangle([hx - 10, hy + 8, hx + 10, hy + 22], fill=BONE_S, outline=INK, width=2)


def _wisps(draw: ImageDraw.ImageDraw, bob: int, sway: int, clamp: bool = False) -> None:
    base_y = SOLE - 86 + bob
    if clamp:
        base_y = min(base_y, SOLE - 78)
    links = [(-34, 0), (0, 8), (32, -2)]
    for i, (ox, oy) in enumerate(links):
        x = CX + ox + sway
        y = base_y + oy
        for k in range(4):
            yy = y + k * 16
            draw.ellipse([x - 9, yy, x + 9, yy + 14], outline=CHAIN, width=4)
            draw.arc([x - 7, yy + 2, x + 7, yy + 12], 200, 340, fill=CHAIN_H, width=2)
        # Last link stays above the hover pad.
        tip_y = min(y + 64, SOLE - (12 if clamp else 8))
        draw.polygon([(x - 6, tip_y - 8), (x + 6, tip_y - 8), (x, tip_y)], fill=CHAIN)


def _steam(draw: ImageDraw.ImageDraw, bob: int) -> None:
    for i, ox in enumerate((-210, -150, 150, 210)):
        x = CX + ox
        y = 168 + bob - i * 4
        draw.ellipse([x - 10, y - 18, x + 12, y + 6], fill=STEAM)
        draw.ellipse([x - 6, y - 34, x + 8, y - 12], fill=(236, 242, 244, 120))


def _shards(draw: ImageDraw.ImageDraw, bob: int, stage: int) -> None:
    bits = [
        (-90, 300, FIRE),
        (70, 280, CYAN),
        (-40, 360, FIRE_H),
        (110, 340, BRASS),
        (-130, 250, BRASS_H),
        (40, 400, FIRE),
        (-60, 470, BRASS),
        (86, 500, CYAN_H),
    ]
    for i, (ox, oy, color) in enumerate(bits[: 4 + stage * 2]):
        dist = 10 + stage * 18 + i * 3
        x = CX + ox + int(math.copysign(dist, ox if ox != 0 else 1))
        y = oy + bob + stage * 22
        if stage >= 3:
            y = min(y + 80, SOLE - 36)
        _poly(draw, [(x, y), (x + 16, y + 6), (x + 4, y + 20)], color, width=3)


def _burst_core(draw: ImageDraw.ImageDraw, bob: int, stage: int) -> None:
    cx, cy = CX, 338 + bob
    radius = 78 + stage * 18
    draw.ellipse([cx - radius, cy - radius, cx + radius, cy + radius], outline=FIRE_H, width=6)
    draw.ellipse([cx - radius + 16, cy - radius + 16, cx + radius - 16, cy + radius - 16], outline=CYAN_H, width=4)
    for i in range(10):
        ang = math.radians(i * 36 + stage * 8)
        inner = 34
        outer = radius + 18
        x0 = cx + math.cos(ang) * inner
        y0 = cy + math.sin(ang) * inner
        x1 = cx + math.cos(ang) * outer
        y1 = cy + math.sin(ang) * outer
        color = FIRE_H if i % 2 == 0 else CYAN_H
        draw.line([(x0, y0), (x1, y1)], fill=color, width=5)
        _poly(draw, [(x1, y1), (x1 + 10, y1 + 4), (x1 + 3, y1 + 14)], FIRE if i % 2 == 0 else CYAN, width=2)


def _draw_death(bob: int, sway: int, stage: int) -> Image.Image:
    """Three-beat shatter: crack burst, splay/crumple, then a fading heap."""
    img, draw = _blank()
    eyes = FIRE
    if stage == 1:
        _pipes(draw, bob - 10, True, 0.52, True, broken=1)
        _robe(draw, bob + 8, sway, 0.0, crumple=1)
        _arms(draw, bob - 4, "telegraph")
        _burst_core(draw, bob + 8, 1)
        _rose(draw, bob + 8, True, True, False)
        _miter(draw, bob - 8, True, 1, 2.0)
        _skull(draw, bob - 18, 2.4, eyes)
        _wisps(draw, bob, sway, clamp=True)
        _shards(draw, bob, 1)
    elif stage == 2:
        _pipes(draw, bob + 28, True, 0.58, True, broken=2)
        # Crumpled robe: shoulders drop and the hem bunches instead of hanging straight.
        _facet(
            draw,
            [
                (CX - 156, 368 + bob),
                (CX + 154, 360 + bob),
                (CX + 168 + sway, 560 + bob),
                (CX + 70, 628 + bob),
                (CX - 18, 640 + bob),
                (CX - 150 + sway, 572 + bob),
            ],
            ROBE,
            ROBE_S,
        )
        _poly(draw, [(CX - 36, 380 + bob), (CX + 40, 374 + bob), (CX + 28, 600 + bob), (CX - 30, 612 + bob)], CRIMSON, width=3)
        _arms(draw, bob + 70, "attack")
        _burst_core(draw, bob + 50, 2)
        _rose(draw, bob + 58, True, True, False)
        _miter(draw, bob - 18, True, 2, 1.0)
        _skull(draw, bob + 22, 1.6, eyes)
        # Chain bits stay on the crumpled hem instead of hanging as a detached fringe.
        for ox in (-34, 0, 32):
            x = CX + ox + sway
            y = 628 + bob
            draw.ellipse([x - 9, y, x + 9, y + 14], outline=CHAIN, width=4)
            draw.polygon([(x - 6, y + 16), (x + 6, y + 16), (x, y + 26)], fill=CHAIN)
        _shards(draw, bob + 18, 2)
        # Broken pipe tips stay joined to the splayed wings.
        _poly(draw, [(CX - 228, 268 + bob), (CX - 176, 250 + bob), (CX - 160, 308 + bob), (CX - 214, 324 + bob)], BRASS, width=4)
        _poly(draw, [(CX + 172, 254 + bob), (CX + 226, 272 + bob), (CX + 210, 328 + bob), (CX + 158, 310 + bob)], BRASS_H, width=4)
        draw.line([(CX - 176, 308 + bob), (CX - 128, 368 + bob)], fill=BRASS_S, width=6)
        draw.line([(CX + 172, 310 + bob), (CX + 126, 368 + bob)], fill=BRASS_S, width=6)
    else:
        heap_y = 548 + bob
        _facet(
            draw,
            [
                (CX - 150, heap_y),
                (CX + 146, heap_y - 8),
                (CX + 128 + sway, SOLE - 92),
                (CX + 20, SOLE - 78),
                (CX - 36, SOLE - 84),
                (CX - 132 + sway, SOLE - 96),
            ],
            ROBE,
            ROBE_S,
        )
        _poly(draw, [(CX - 70, heap_y + 10), (CX + 18, heap_y + 4), (CX + 8, SOLE - 110), (CX - 62, SOLE - 104)], CRIMSON, width=3)
        _burst_core(draw, heap_y - 338 + 10, 2)
        _rose(draw, heap_y - 338 + 18, True, True, False)
        _poly(draw, [(CX - 118, heap_y - 18), (CX - 52, heap_y - 46), (CX - 34, heap_y + 8), (CX - 108, heap_y + 22)], BRASS, width=4)
        _poly(draw, [(CX + 40, heap_y - 40), (CX + 112, heap_y - 16), (CX + 96, heap_y + 28), (CX + 28, heap_y + 10)], BRASS_H, width=4)
        draw.line([(CX - 8, heap_y - 28), (CX + 10, heap_y + 6)], fill=FIRE_H, width=4)
        _skull(draw, heap_y - 196 + 8, 0.8, eyes)
        _shards(draw, bob + 40, 3)
        _poly(draw, [(CX - 188, heap_y + 36), (CX - 142, heap_y + 22), (CX - 130, heap_y + 70), (CX - 176, heap_y + 82)], BRASS_S, width=3)
        _poly(draw, [(CX + 138, heap_y + 28), (CX + 186, heap_y + 40), (CX + 170, heap_y + 88), (CX + 124, heap_y + 74)], BRASS, width=3)
        _poly(draw, [(CX - 230, heap_y + 8), (CX - 196, heap_y - 18), (CX - 178, heap_y + 28), (CX - 214, heap_y + 48)], BRASS, width=3)
        _poly(draw, [(CX + 176, heap_y - 10), (CX + 222, heap_y + 6), (CX + 206, heap_y + 52), (CX + 164, heap_y + 34)], BRASS_H, width=3)
        draw.line([(CX - 196, heap_y + 28), (CX - 150, heap_y + 40)], fill=BRASS_S, width=4)
        draw.line([(CX + 176, heap_y + 34), (CX + 138, heap_y + 48)], fill=BRASS_S, width=4)
        draw.ellipse([CX - 48, SOLE - 108, CX + 52, SOLE - 78], fill=CHAIN, outline=INK, width=3)
    _rim(img)
    _bleed(img)
    if stage >= 3:
        import numpy as np
        arr = np.array(img)
        fade = arr[:, :, 3] >= 40
        arr[fade, 3] = np.maximum((arr[fade, 3].astype(np.float32) * 0.62).astype(np.uint8), 188)
        img.paste(Image.fromarray(arr, "RGBA"))
    return img


def draw_frame(
    *,
    bob: int = 0,
    sway: int = 0,
    pose: str = "idle",
    phase2: bool = False,
    death: int = 0,
    flash: bool = False,
) -> Image.Image:
    if death:
        return _draw_death(bob, sway, death)
    img, draw = _blank()
    glow = pose in ("telegraph", "attack")
    snap = 1.0 if pose == "hurt" else 0.0
    slam = 1.0 if pose == "attack" else 0.0
    eyes = FIRE if phase2 else CYAN
    _pipes(draw, bob, glow, 0.0, phase2)
    _robe(draw, bob, sway, slam)
    _arms(draw, bob, pose)
    _rose(draw, bob, pose == "telegraph" or flash, phase2, flash)
    _miter(draw, bob, phase2, 0, snap)
    _skull(draw, bob, snap, eyes)
    _wisps(draw, bob, sway)
    if pose == "telegraph":
        _steam(draw, bob)
    _rim(img)
    _bleed(img)
    return img


FRAMES = {
    "choirless_bishop_walk_a": dict(bob=0, sway=-4, pose="idle"),
    "choirless_bishop_walk_b": dict(bob=-10, sway=3, pose="idle"),
    "choirless_bishop_walk_c": dict(bob=-4, sway=6, pose="idle"),
    "choirless_bishop_idle": dict(bob=-6, sway=0, pose="idle"),
    "choirless_bishop_telegraph_a": dict(bob=-8, sway=-2, pose="telegraph"),
    "choirless_bishop_telegraph_b": dict(bob=-14, sway=2, pose="telegraph"),
    "choirless_bishop_attack_a": dict(bob=-2, sway=0, pose="attack"),
    "choirless_bishop_attack_b": dict(bob=4, sway=-3, pose="attack"),
    "choirless_bishop_hurt": dict(bob=-2, sway=8, pose="hurt", flash=True),
    "choirless_bishop_death_a": dict(bob=0, sway=0, pose="hurt", death=1, phase2=True),
    "choirless_bishop_death_b": dict(bob=6, sway=-6, pose="hurt", death=2, phase2=True),
    "choirless_bishop_death_c": dict(bob=12, sway=4, pose="hurt", death=3, phase2=True),
    "choirless_bishop_p2_walk_a": dict(bob=0, sway=-4, pose="idle", phase2=True),
    "choirless_bishop_p2_walk_b": dict(bob=-10, sway=3, pose="idle", phase2=True),
    "choirless_bishop_p2_walk_c": dict(bob=-4, sway=6, pose="idle", phase2=True),
    "choirless_bishop_p2_telegraph_a": dict(bob=-8, sway=-2, pose="telegraph", phase2=True),
    "choirless_bishop_p2_telegraph_b": dict(bob=-14, sway=2, pose="telegraph", phase2=True),
    "choirless_bishop_p2_attack_a": dict(bob=-2, sway=0, pose="attack", phase2=True),
    "choirless_bishop_p2_attack_b": dict(bob=4, sway=-3, pose="attack", phase2=True),
}


def _opaque_bbox(img: Image.Image) -> tuple[int, int, int, int] | None:
    return img.getbbox()


def _edge_clipped(img: Image.Image, margin: int = 6) -> bool:
    box = img.getbbox()
    if box is None:
        return True
    l, t, r, b = box
    return l < margin or t < margin or r > img.size[0] - margin or b > img.size[1] - margin


def _components(img: Image.Image) -> int:
    pix = img.load()
    w, h = img.size
    seen = [[False] * w for _ in range(h)]
    count = 0
    for y in range(h):
        for x in range(w):
            if seen[y][x] or pix[x, y][3] < 40:
                continue
            count += 1
            stack = [(x, y)]
            seen[y][x] = True
            while stack:
                cx, cy = stack.pop()
                for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = cx + ox, cy + oy
                    if nx < 0 or ny < 0 or nx >= w or ny >= h or seen[ny][nx]:
                        continue
                    if pix[nx, ny][3] < 40:
                        continue
                    seen[ny][nx] = True
                    stack.append((nx, ny))
    return count


def qa_frames(paths: dict[str, Path]) -> list[str]:
    problems: list[str] = []
    for name, path in paths.items():
        img = Image.open(path).convert("RGBA")
        if _edge_clipped(img):
            problems.append("%s clipped the canvas edge" % name)
        parts = _components(img)
        # Death frames may shed a few glass shards; keep that bounded.
        limit = 8 if "death" in name else 1
        if parts > limit:
            problems.append("%s has %d detached parts" % (name, parts))
        box = _opaque_bbox(img)
        if box is None:
            problems.append("%s is empty" % name)
            continue
        if box[3] > H - 18:
            problems.append("%s has no hover pad under the wisps" % name)
        # Amber rim should appear on the silhouette.
        amber = 0
        pix = img.load()
        for y in range(0, img.size[1], 2):
            for x in range(0, img.size[0], 2):
                if pix[x, y][:3] == AMBER[:3] and pix[x, y][3] > 180:
                    amber += 1
        if amber < 12:
            problems.append("%s is missing the amber rim-light" % name)
        if name.startswith("choirless_bishop_p2_") or "death" in name:
            crown = []
            for y in range(36, 190):
                for x in range(CX - 130, CX + 130):
                    r, g, b, a = pix[x, y]
                    if a > 180 and r > 150 and 90 < g < 220 and b < 170 and r >= g - 5:
                        crown.append(x)
            if crown:
                left = CX - min(crown)
                right = max(crown) - CX
                if abs(right - left) > 28:
                    problems.append("%s mitre is skewed (left %d right %d)" % (name, left, right))
                if max(crown) > CX + 148 or min(crown) < CX - 148:
                    problems.append("%s mitre leaves the skull crown" % name)
    return problems


def write_sheet(paths: dict[str, Path]) -> Path:
    labels = list(paths.keys())
    cols = 5
    rows = math.ceil(len(labels) / cols)
    cell_w, cell_h = 220, 250
    scale_h = 400
    sheet = Image.new("RGBA", (cols * cell_w + 32, rows * cell_h + 56 + scale_h), (18, 16, 24, 255))
    draw = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 14)
        title = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 18)
    except OSError:
        font = ImageFont.load_default()
        title = font
    draw.text((16, 10), "Choirless Bishop frames", fill=BONE, font=title)
    for i, name in enumerate(labels):
        img = Image.open(paths[name]).convert("RGBA")
        img.thumbnail((200, 210))
        c, r = i % cols, i // cols
        x = 16 + c * cell_w
        y = 40 + r * cell_h
        sheet.paste(img, (x, y), img)
        draw.text((x, y + 214), name.replace("choirless_bishop_", ""), fill=AMBER, font=font)
    # Scale check beside Grave Colossus, planted on one ground line.
    colossus_path = ART / "grave_colossus_walk_a.png"
    if colossus_path.exists():
        col = Image.open(colossus_path).convert("RGBA")
        bishop = Image.open(paths["choirless_bishop_walk_a"]).convert("RGBA")
        col_box = col.split()[-1].getbbox()
        bis_box = bishop.split()[-1].getbbox()
        col_opaque_h = max(1, col_box[3] - col_box[1])
        bis_opaque_h = max(1, bis_box[3] - bis_box[1])
        target_h = 228
        bishop_h = int(round(target_h * 1.25))
        col_s = target_h / col_opaque_h
        bis_s = bishop_h / bis_opaque_h
        col = col.resize((max(1, int(col.size[0] * col_s)), max(1, int(col.size[1] * col_s))), Image.Resampling.NEAREST)
        bishop = bishop.resize((max(1, int(bishop.size[0] * bis_s)), max(1, int(bishop.size[1] * bis_s))), Image.Resampling.NEAREST)
        base_x = 40
        ground_y = rows * cell_h + 72 + 300
        draw.text((base_x, ground_y - 328), "Scale vs Grave Colossus", fill=BONE, font=title)
        sheet.paste(col, (base_x, ground_y - col.size[1]), col)
        bishop_x = base_x + col.size[0] + 36
        hover = 12
        sheet.paste(bishop, (bishop_x, ground_y - bishop.size[1] - hover), bishop)
        sx = bishop_x + bishop.size[0] // 2
        draw.ellipse([sx - 70, ground_y - 8, sx + 70, ground_y + 14], fill=(4, 6, 8, 200))
        draw.text((base_x, ground_y + 22), "Colossus 228px", fill=BONE, font=font)
        draw.text((bishop_x, ground_y + 22), "Bishop ~1.25x tall / 12px hover", fill=AMBER, font=font)
    SHOTS.mkdir(parents=True, exist_ok=True)
    out = SHOTS / "choirless_bishop_sheet_qa.png"
    sheet.save(out)
    return out


def main() -> None:
    ART.mkdir(parents=True, exist_ok=True)
    written: dict[str, Path] = {}
    for name, kwargs in FRAMES.items():
        img = draw_frame(**kwargs)
        path = ART / ("%s.png" % name)
        img.save(path)
        written[name] = path
        print("wrote", path.name, img.size)
    problems = qa_frames(written)
    sheet = write_sheet(written)
    print("sheet", sheet)
    if problems:
        for row in problems:
            print("QA", row)
        raise SystemExit(1)
    print("BISHOP ART QA PASS")


if __name__ == "__main__":
    main()
