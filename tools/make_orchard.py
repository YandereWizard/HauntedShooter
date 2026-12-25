#!/usr/bin/env python3
"""Paint The Weeping Orchard mill, overlays, trees, and yard props.

Windows sit on the same texture rects as mansion_v2 so boards, survivors, and
porch geometry stay aligned. Style is bold cartoon-comic: crisp ink outlines,
readable timber, cider-amber glass, plum night rim.
"""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "art" / "orchard"
W, H = 980, 963

INK = (16, 12, 18, 255)
PLASTER = (214, 186, 142, 255)
PLASTER_MID = (176, 142, 104, 255)
PLASTER_DARK = (122, 90, 64, 255)
PLASTER_LIT = (232, 206, 162, 255)
PLASTER_SHADE = (156, 118, 82, 255)
CLAP = (198, 164, 118, 255)
CLAP_LIT = (224, 192, 146, 255)
CLAP_SHADE = (148, 112, 76, 255)
TIMBER = (92, 52, 34, 255)
TIMBER_DARK = (52, 28, 20, 255)
TIMBER_HI = (148, 92, 58, 255)
TIMBER_RIM = (186, 128, 78, 255)
ROOF = (92, 36, 58, 255)
ROOF_HI = (148, 62, 86, 255)
ROOF_DARK = (58, 22, 38, 255)
ROOF_LIT = (168, 74, 98, 255)
MOON_RIM = (236, 214, 168, 255)
STONE_HI = (156, 144, 126, 255)
LEAF_LIT = (128, 158, 78, 255)
LEAF_MID = (78, 118, 58, 255)
BARK = (78, 46, 30, 255)
BARK_HI = (122, 76, 46, 255)
BARK_DARK = (42, 24, 16, 255)
AMBER = (246, 176, 64, 255)
AMBER_DEEP = (206, 112, 36, 255)
ROSE = (214, 78, 96, 255)
ROSE_DEEP = (148, 42, 62, 255)
GLASS_LEAD = (28, 22, 26, 255)
LANTERN = (255, 196, 92, 255)
WARM = (255, 214, 140, 255)
LEAF = (86, 122, 62, 255)
LEAF_DARK = (42, 72, 40, 255)
FRUIT = (214, 72, 64, 255)
WHEEL = (78, 58, 42, 255)
WHEEL_HI = (132, 98, 64, 255)
STONE = (118, 108, 96, 255)
STONE_DARK = (74, 66, 58, 255)

# Same window frames as DefenseView.WINDOWS / SurvivorLayout.FRAMES.
WINDOWS = [
    (68, 360, 84, 160),
    (368, 392, 92, 148),
    (520, 392, 92, 148),
    (786, 392, 86, 148),
    (52, 618, 82, 176),
    (798, 640, 96, 160),
]
DOOR = (430, 690, 120, 250)


def new_canvas() -> Image.Image:
    return Image.new("RGBA", (W, H), (0, 0, 0, 0))


def draw_poly(draw: ImageDraw.ImageDraw, pts, fill, outline=INK, width=5):
    draw.polygon(pts, fill=fill)
    if outline is not None:
        closed = list(pts) + [pts[0]]
        draw.line(closed, fill=outline, width=width, joint="curve")


def clapboard(draw, box, lit_left=True):
    x0, y0, x1, y1 = box
    y = y0
    row = 0
    while y < y1:
        h = 11 if row % 3 else 12
        shade = CLAP_LIT if (lit_left and row % 2 == 0) else (CLAP if row % 2 == 0 else CLAP_SHADE)
        draw.rectangle([x0, y, x1, min(y + h, y1)], fill=shade)
        draw.line([(x0, min(y + h, y1)), (x1, min(y + h, y1))], fill=TIMBER_DARK, width=1)
        # Weather nicks so the siding does not read as a flat wash.
        if row % 4 == 1:
            nx = x0 + 18 + (row * 17) % max(12, x1 - x0 - 36)
            draw.line([(nx, y + 3), (nx + 16, y + 4)], fill=PLASTER_SHADE, width=2)
        y += h
        row += 1
    # Warm moon wash on the left face, cooler shade on the right.
    wash = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    wdraw = ImageDraw.Draw(wash)
    if lit_left:
        wdraw.rectangle([x0, y0, x0 + 28, y1], fill=(255, 220, 160, 28))
        wdraw.rectangle([x1 - 26, y0, x1, y1], fill=(40, 22, 16, 36))
    return wash


def timber_posts(draw, xs, y0, y1, width=14):
    for x in xs:
        draw.rectangle([x, y0, x + width, y1], fill=TIMBER, outline=INK, width=3)
        draw.line([(x + 4, y0 + 6), (x + 4, y1 - 6)], fill=TIMBER_RIM, width=2)
        draw.line([(x + width - 3, y0 + 6), (x + width - 3, y1 - 6)], fill=TIMBER_DARK, width=2)


def timber_band(draw, box):
    draw.rectangle(box, fill=TIMBER, outline=INK, width=3)
    x0, y0, x1, y1 = box
    draw.line([(x0 + 4, y0 + 4), (x1 - 4, y0 + 4)], fill=TIMBER_HI, width=2)


def brace(draw, a, b):
    draw.line([a, b], fill=INK, width=7)
    draw.line([a, b], fill=TIMBER_HI, width=3)


def _rake_x(peak, eave, y):
    px, py = peak
    ex, ey = eave
    if ey == py:
        return float(ex)
    t = (y - py) / float(ey - py)
    return px + (ex - px) * t


def shingle_gable(im, draw, peak, left, right, eave_y):
    # Paint shingles on a mask clipped to the gable so arcs cannot float into the sky.
    px, py = peak
    lx, ly = left
    rx, ry = right
    body = [left, peak, right, (rx, eave_y), (lx, eave_y)]
    draw.polygon(body, fill=ROOF)

    overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    odraw = ImageDraw.Draw(overlay)
    y = py + 18
    row = 0
    while y < eave_y - 6:
        x_left = _rake_x(peak, left, y) + 10
        x_right = _rake_x(peak, right, y) - 10
        x_left = max(x_left, min(lx, rx) + 8)
        x_right = min(x_right, max(lx, rx) - 8)
        if x_right - x_left > 16:
            color = ROOF_LIT if row % 2 == 0 else ROOF_HI
            odraw.line([(x_left, y), (x_right, y)], fill=color, width=3)
            step = 22
            x = x_left + (10 if row % 2 else 0)
            while x < x_right - 10:
                odraw.arc([x, y - 6, x + 14, y + 6], 200, 340, fill=ROOF_DARK, width=2)
                x += step
        y += 12
        row += 1
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(body, fill=255)
    clipped = Image.new("L", (W, H), 0)
    clipped.paste(overlay.split()[-1], mask=mask)
    overlay.putalpha(clipped)
    im.alpha_composite(overlay)

    draw.line([left, peak], fill=INK, width=5)
    draw.line([peak, right], fill=INK, width=5)
    draw.line([left, (lx, eave_y)], fill=INK, width=4)
    draw.line([right, (rx, eave_y)], fill=INK, width=4)
    draw.line([(lx, eave_y), (rx, eave_y)], fill=INK, width=5)
    # Moon rim stays on the left rake only.
    draw.line([(lx + 6, ly - 4), (px - 4, py + 6)], fill=MOON_RIM, width=4)


def stone_foundation(draw, box):
    x0, y0, x1, y1 = box
    draw.rectangle(box, fill=STONE, outline=INK, width=4)
    y = y0 + 16
    row = 0
    while y < y1 - 4:
        draw.line([(x0 + 3, y), (x1 - 3, y)], fill=STONE_DARK, width=2)
        offset = 0 if row % 2 == 0 else 22
        x = x0 + offset
        while x < x1:
            draw.line([(x, y - 16), (x, y)], fill=STONE_DARK, width=2)
            x += 44
        y += 16
        row += 1
    draw.line([(x0 + 4, y0 + 4), (x1 - 4, y0 + 4)], fill=STONE_HI, width=2)


def gothic_arch(draw, rect, fill, outline=INK, width=4):
    x, y, w, h = rect
    arch_h = min(int(w * 0.55), h // 2)
    body = [x, y + arch_h, x + w, y + h]
    draw.rectangle(body, fill=fill)
    draw.pieslice([x, y, x + w, y + arch_h * 2], 180, 360, fill=fill)
    draw.arc([x, y, x + w, y + arch_h * 2], 180, 360, fill=outline, width=width)
    draw.line([(x, y + arch_h), (x, y + h)], fill=outline, width=width)
    draw.line([(x + w, y + arch_h), (x + w, y + h)], fill=outline, width=width)
    draw.line([(x, y + h), (x + w, y + h)], fill=outline, width=width)


def orchard_window(draw, rect, warm=True, flicker=0.0):
    x, y, w, h = rect
    inset = 8
    inner = (x + inset, y + inset + 10, w - inset * 2, h - inset * 2 - 10)
    ix, iy, iw, ih = inner
    gothic_arch(draw, (x, y, w, h), TIMBER_DARK, INK, 5)
    glass_a = AMBER if warm else ROSE
    glass_b = AMBER_DEEP if warm else ROSE_DEEP
    if flicker:
        glass_a = tuple(min(255, int(c + flicker * 18)) if i < 3 else c for i, c in enumerate(glass_a))
        glass_b = tuple(min(255, int(c + flicker * 12)) if i < 3 else c for i, c in enumerate(glass_b))
    gothic_arch(draw, (ix, iy, iw, ih), glass_a, GLASS_LEAD, 3)
    cx, cy = ix + iw // 2, iy + ih // 2 + 6
    draw.line([(cx, iy + 8), (cx, iy + ih - 6)], fill=GLASS_LEAD, width=3)
    draw.line([(ix + 6, cy), (ix + iw - 6, cy)], fill=GLASS_LEAD, width=3)
    # Cider-press diamond, kept off the pane center so the glow reads.
    draw.polygon(
        [(cx, cy - 14), (cx + 14, cy), (cx, cy + 14), (cx - 14, cy)],
        fill=glass_b,
        outline=GLASS_LEAD,
    )
    draw.ellipse([cx - 6, cy - 6, cx + 6, cy + 6], fill=WARM)
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(glow)
    gdraw.ellipse([cx - iw // 3, cy - ih // 3, cx + iw // 3, cy + ih // 3], fill=(*WARM[:3], 50))
    return glow


def paint_wheel(draw, cx, cy, radius):
    # Outer rim with a warm moon lip so the wheel reads against the night yard.
    draw.ellipse([cx - radius - 6, cy - radius - 6, cx + radius + 6, cy + radius + 6], fill=INK)
    draw.ellipse([cx - radius, cy - radius, cx + radius, cy + radius], fill=WHEEL, outline=INK, width=6)
    draw.arc([cx - radius + 2, cy - radius + 2, cx + radius - 2, cy + radius - 2], 190, 350, fill=MOON_RIM, width=6)
    draw.arc([cx - radius + 8, cy - radius + 8, cx + radius - 8, cy + radius - 8], 200, 340, fill=TIMBER_RIM, width=4)
    draw.ellipse(
        [cx - radius + 20, cy - radius + 20, cx + radius - 20, cy + radius - 20],
        fill=TIMBER_DARK,
        outline=INK,
        width=3,
    )
    for i in range(10):
        ang = math.radians(i * 36 - 8)
        x2 = cx + math.cos(ang) * (radius - 12)
        y2 = cy + math.sin(ang) * (radius - 12)
        draw.line([(cx, cy), (x2, y2)], fill=INK, width=10)
        draw.line([(cx, cy), (x2, y2)], fill=TIMBER_HI, width=5)
        draw.line([(cx - 2, cy - 2), (x2 - 2, y2 - 2)], fill=MOON_RIM, width=2)
    draw.ellipse([cx - 18, cy - 18, cx + 18, cy + 18], fill=TIMBER, outline=INK, width=4)
    draw.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill=TIMBER_RIM, outline=INK, width=2)
    for i in range(10):
        ang = math.radians(i * 36 + 10)
        px = cx + math.cos(ang) * (radius - 2)
        py = cy + math.sin(ang) * (radius - 2)
        draw.polygon(
            [(px - 9, py - 5), (px + 9, py - 5), (px + 7, py + 8), (px - 7, py + 8)],
            fill=WHEEL_HI,
            outline=INK,
        )
        draw.line([(px - 5, py - 2), (px + 5, py - 2)], fill=TIMBER_RIM, width=2)


def paint_mill() -> Image.Image:
    im = new_canvas()
    draw = ImageDraw.Draw(im)
    washes = []

    draw.ellipse([210, 900, 790, 958], fill=(18, 12, 10, 90))

    # Left mill tower with the waterwheel landmark.
    draw_poly(draw, [(28, 268), (188, 248), (198, 868), (22, 868)], PLASTER_MID)
    washes.append(clapboard(draw, (36, 268, 190, 868), True))
    timber_posts(draw, [30, 176], 258, 868, 16)
    timber_band(draw, (28, 318, 192, 338))
    timber_band(draw, (28, 848, 198, 872))
    stone_foundation(draw, (22, 868, 200, 932))
    shingle_gable(im, draw, (108, 92), (18, 268), (198, 258), 268)
    draw = ImageDraw.Draw(im)
    draw.line([(108, 92), (108, 48)], fill=INK, width=5)
    draw.polygon([(108, 28), (96, 54), (120, 54)], fill=FRUIT, outline=INK)
    draw.rectangle([94, 708, 122, 868], fill=TIMBER, outline=INK, width=3)
    draw.line([(100, 716), (100, 860)], fill=TIMBER_RIM, width=2)

    # Right cider-press wing.
    draw_poly(draw, [(786, 338), (952, 368), (958, 868), (778, 868)], PLASTER_DARK)
    washes.append(clapboard(draw, (792, 378, 948, 868), False))
    timber_posts(draw, [786, 936], 348, 868, 14)
    stone_foundation(draw, (776, 868, 960, 932))
    shingle_gable(im, draw, (868, 214), (770, 348), (962, 368), 368)
    draw = ImageDraw.Draw(im)

    # Main mill house: clapboard field, corner posts, mid posts, braces.
    draw_poly(draw, [(168, 308), (812, 308), (830, 868), (150, 868)], PLASTER)
    washes.append(clapboard(draw, (176, 328, 808, 868), True))
    timber_posts(draw, [156, 348, 500, 640, 800], 318, 868, 16)
    timber_band(draw, (160, 318, 820, 342))
    timber_band(draw, (154, 560, 826, 582))
    timber_band(draw, (150, 848, 830, 872))
    brace(draw, (176, 342), (348, 430))
    brace(draw, (348, 342), (176, 430))
    brace(draw, (656, 342), (800, 430))
    brace(draw, (800, 342), (656, 430))
    stone_foundation(draw, (146, 868, 834, 934))

    # Gable roof with clipped shingles and a clean eave above the loft.
    shingle_gable(im, draw, (490, 108), (148, 320), (832, 320), 328)
    draw = ImageDraw.Draw(im)
    draw.polygon([(478, 110), (490, 78), (502, 110)], fill=FRUIT, outline=INK)
    draw.polygon([(156, 328), (824, 328), (812, 352), (168, 352)], fill=(28, 16, 18, 160))
    draw.rectangle([160, 328, 820, 348], fill=TIMBER_HI, outline=INK, width=4)
    draw.line([(166, 332), (814, 332)], fill=TIMBER_RIM, width=2)

    # Harvest wreath in the gable, kept above the eave.
    draw.ellipse([448, 188, 532, 272], fill=TIMBER_DARK, outline=INK, width=5)
    draw.ellipse([460, 200, 520, 260], fill=LEAF_MID, outline=INK, width=3)
    draw.ellipse([478, 218, 502, 242], fill=FRUIT, outline=INK, width=2)
    for ang in range(0, 360, 45):
        rad = math.radians(ang)
        draw.ellipse(
            [
                490 + math.cos(rad) * 26 - 7,
                230 + math.sin(rad) * 26 - 7,
                490 + math.cos(rad) * 26 + 7,
                230 + math.sin(rad) * 26 + 7,
            ],
            fill=LEAF_DARK,
            outline=INK,
        )
        draw.ellipse(
            [
                490 + math.cos(rad) * 26 - 3,
                230 + math.sin(rad) * 26 - 4,
                490 + math.cos(rad) * 26 + 2,
                230 + math.sin(rad) * 26 + 1,
            ],
            fill=LEAF_LIT,
        )

    glows = []
    for i, rect in enumerate(WINDOWS):
        glows.append(orchard_window(draw, rect, warm=(i % 2 == 0)))

    gothic_arch(draw, DOOR, TIMBER_DARK, INK, 6)
    dx, dy, dw, dh = DOOR
    draw.rectangle([dx + 16, dy + 70, dx + dw - 16, dy + dh - 8], fill=TIMBER, outline=INK, width=4)
    draw.line([(dx + dw // 2, dy + 74), (dx + dw // 2, dy + dh - 12)], fill=TIMBER_DARK, width=4)
    for plank_y in range(dy + 86, dy + dh - 20, 22):
        draw.line([(dx + 20, plank_y), (dx + dw - 20, plank_y)], fill=TIMBER_HI, width=2)
    draw.ellipse([dx + dw // 2 + 18, dy + 150, dx + dw // 2 + 32, dy + 164], fill=LANTERN, outline=INK, width=2)
    draw.pieslice([dx + 18, dy + 10, dx + dw - 18, dy + 78], 180, 360, fill=AMBER, outline=INK)

    for i, step in enumerate([(400, 900, 580, 932), (384, 918, 596, 948), (368, 936, 612, 962)]):
        draw.rectangle(step, fill=STONE if i % 2 == 0 else STONE_DARK, outline=INK, width=3)
        draw.line([(step[0] + 6, step[1] + 4), (step[2] - 6, step[1] + 4)], fill=STONE_HI, width=2)

    for lx in (392, 572):
        draw.rectangle([lx, 760, lx + 10, 900], fill=TIMBER_DARK, outline=INK, width=3)
        draw.polygon([(lx - 10, 760), (lx + 20, 760), (lx + 16, 732), (lx - 6, 732)], fill=INK)
        draw.rectangle([lx - 6, 736, lx + 16, 762], fill=LANTERN, outline=INK, width=3)

    for bx, by in ((318, 868), (640, 868)):
        draw.ellipse([bx, by, bx + 54, by + 22], fill=TIMBER_HI, outline=INK, width=3)
        draw.rectangle([bx, by + 10, bx + 54, by + 58], fill=TIMBER, outline=INK, width=3)
        draw.ellipse([bx, by + 46, bx + 54, by + 68], fill=TIMBER_DARK, outline=INK, width=3)
        draw.arc([bx + 4, by + 18, bx + 50, by + 50], 20, 160, fill=TIMBER_RIM, width=3)

    # Keep the left buttress on the mill corner so it does not cover the wheel.
    draw_poly(draw, [(188, 528), (228, 512), (228, 868), (184, 868)], TIMBER)
    draw_poly(draw, [(784, 508), (830, 528), (838, 868), (784, 868)], TIMBER)
    draw.line([(196, 530), (196, 860)], fill=TIMBER_RIM, width=2)
    draw.line([(822, 530), (822, 860)], fill=TIMBER_DARK, width=2)

    draw.line([(36, 274), (44, 860)], fill=MOON_RIM, width=3)

    for wash in washes:
        im = Image.alpha_composite(im, wash)
    draw = ImageDraw.Draw(im)
    # Wheel sits in front of the tower; windows are redrawn so boards stay aligned.
    # Keep the full rim on the mill texture so the left spokes are not clipped.
    paint_wheel(draw, 118, 630, 98)
    for i, rect in enumerate(WINDOWS):
        orchard_window(draw, rect, warm=(i % 2 == 0))
    gothic_arch(draw, DOOR, TIMBER_DARK, INK, 6)
    dx, dy, dw, dh = DOOR
    draw.rectangle([dx + 16, dy + 70, dx + dw - 16, dy + dh - 8], fill=TIMBER, outline=INK, width=4)
    draw.line([(dx + dw // 2, dy + 74), (dx + dw // 2, dy + dh - 12)], fill=TIMBER_DARK, width=4)
    for plank_y in range(dy + 86, dy + dh - 20, 22):
        draw.line([(dx + 20, plank_y), (dx + dw - 20, plank_y)], fill=TIMBER_HI, width=2)
    draw.ellipse([dx + dw // 2 + 18, dy + 150, dx + dw // 2 + 32, dy + 164], fill=LANTERN, outline=INK, width=2)
    draw.pieslice([dx + 18, dy + 10, dx + dw - 18, dy + 78], 180, 360, fill=AMBER, outline=INK)
    for glow in glows:
        im = Image.alpha_composite(im, glow)
    return im


def paint_glow_sheet() -> Image.Image:
    sheet = Image.new("RGBA", (W * 6, H), (0, 0, 0, 0))
    for frame in range(6):
        flicker = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(frame / 6 * math.tau))
        cell = new_canvas()
        draw = ImageDraw.Draw(cell)
        for i, rect in enumerate(WINDOWS):
            x, y, w, h = rect
            color = AMBER if i % 2 == 0 else ROSE
            alpha = int(70 + 90 * flicker)
            gothic_arch(draw, (x + 10, y + 18, w - 20, h - 28), (*color[:3], alpha), None, 0)
        sheet.paste(cell, (frame * W, 0), cell)
    return sheet


def paint_lantern_sheet() -> Image.Image:
    sheet = Image.new("RGBA", (W * 6, H), (0, 0, 0, 0))
    for frame in range(6):
        pulse = 0.55 + 0.45 * (0.5 + 0.5 * math.sin(frame / 6 * math.tau + 0.6))
        cell = new_canvas()
        draw = ImageDraw.Draw(cell)
        for lx in (392, 572):
            glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            g = ImageDraw.Draw(glow)
            r = int(28 + 10 * pulse)
            g.ellipse([lx - r, 720 - r, lx + 16 + r, 770 + r], fill=(255, 186, 80, int(70 * pulse)))
            glow = glow.filter(ImageFilter.GaussianBlur(6))
            cell = Image.alpha_composite(cell, glow)
            draw = ImageDraw.Draw(cell)
            draw.rectangle([lx - 6, 736, lx + 16, 762], fill=(*LANTERN[:3], int(180 + 60 * pulse)))
        sheet.paste(cell, (frame * W, 0), cell)
    return sheet


def paint_attic_sheet() -> Image.Image:
    sheet = Image.new("RGBA", (W * 6, H), (0, 0, 0, 0))
    for frame in range(6):
        pulse = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(frame / 6 * math.tau))
        cell = new_canvas()
        draw = ImageDraw.Draw(cell)
        draw.ellipse([456, 196, 524, 264], fill=(214, 86, 78, int(50 + 70 * pulse)))
        sheet.paste(cell, (frame * W, 0), cell)
    return sheet


def paint_fanlight() -> Image.Image:
    im = new_canvas()
    draw = ImageDraw.Draw(im)
    dx, dy, dw, dh = DOOR
    draw.pieslice([dx + 18, dy + 10, dx + dw - 18, dy + 78], 180, 360, fill=(255, 196, 92, 120))
    return im


def paint_damage(kind: str, stage: int) -> Image.Image:
    im = new_canvas()
    if stage <= 0:
        return im
    draw = ImageDraw.Draw(im)
    if kind == "w5":
        targets = [WINDOWS[1], WINDOWS[4]]
    elif kind == "w6":
        targets = [WINDOWS[2], WINDOWS[3], WINDOWS[5]]
    else:
        targets = [DOOR, WINDOWS[0]]
    for rect in targets:
        x, y, w, h = rect
        if stage >= 1:
            draw.line(
                [(x + 12, y + 20), (x + w * 0.55, y + h * 0.48), (x + w * 0.3, y + h - 16)],
                fill=(28, 18, 14, 220),
                width=3,
            )
        if stage >= 2:
            draw.polygon(
                [(x + w * 0.2, y + h * 0.3), (x + w * 0.48, y + h * 0.22), (x + w * 0.4, y + h * 0.55)],
                fill=(18, 16, 20, 180),
            )
            draw.line([(x + 8, y + h * 0.7), (x + w - 10, y + h * 0.62)], fill=(40, 28, 22, 230), width=4)
        if stage >= 3:
            draw.rectangle([x + 6, y + h * 0.35, x + w - 6, y + h * 0.42], fill=(92, 58, 36, 230), outline=INK)
            draw.rectangle([x + 6, y + h * 0.55, x + w - 6, y + h * 0.62], fill=(78, 48, 30, 230), outline=INK)
            draw.polygon([(x + 10, y + h - 8), (x + 28, y + h - 36), (x + 40, y + h - 6)], fill=TIMBER, outline=INK)
    return im


def bark_trunk(draw, x0, x1, y0, y1, flare=46):
    mid = (x0 + x1) // 2
    draw.polygon([(x0, y0), (x1, y0), (x1 + 18, y1), (x0 - 18, y1)], fill=BARK, outline=INK)
    draw.line([(mid - 4, y0 + 12), (mid - 10, y1 - 16)], fill=BARK_HI, width=4)
    draw.line([(mid + 8, y0 + 18), (mid + 12, y1 - 20)], fill=BARK_DARK, width=3)
    for i, y in enumerate(range(y0 + 28, y1 - 24, 26)):
        wobble = 6 if i % 2 == 0 else -5
        draw.arc([x0 - 4, y, x1 + 6, y + 18], 200, 340, fill=BARK_DARK, width=2)
        draw.line([(mid + wobble, y + 4), (mid + wobble + 10, y + 10)], fill=BARK_HI, width=2)
    draw.polygon([(x0 - 18, y1 - 28), (x0 - flare, y1 + 8), (mid - 8, y1 - 4)], fill=BARK_DARK, outline=INK)
    draw.polygon([(x1 + 18, y1 - 28), (x1 + flare, y1 + 8), (mid + 8, y1 - 4)], fill=BARK_DARK, outline=INK)
    draw.polygon([(x0 - 10, y1 - 18), (x0 - flare + 16, y1 + 2), (mid - 16, y1 - 2)], fill=BARK, outline=INK)


def leaf_cluster(draw, cx, cy, rx, ry, fill, hi=None):
    draw.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=fill, outline=INK, width=3)
    if hi is not None:
        draw.ellipse([cx - rx + 10, cy - ry + 8, cx + rx - 16, cy + 4], fill=hi)
    # A few pointed comic leaves on the rim so the mass is not a plain oval.
    for ang, scale in ((-40, 0.72), (20, 0.8), (80, 0.66), (150, 0.7), (210, 0.62)):
        rad = math.radians(ang)
        lx = cx + math.cos(rad) * rx * scale
        ly = cy + math.sin(rad) * ry * scale
        draw.polygon(
            [(lx, ly - 10), (lx + 9, ly + 2), (lx, ly + 11), (lx - 8, ly + 1)],
            fill=hi or fill,
            outline=INK,
        )


def paint_weeping_tree() -> Image.Image:
    im = Image.new("RGBA", (541, 802), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    bark_trunk(draw, 248, 292, 430, 790, 52)
    # Layered canopy masses, dark behind and lit in front.
    clusters = [
        (270, 92, 168, 78, LEAF_DARK, LEAF_MID),
        (168, 148, 118, 70, LEAF_DARK, LEAF),
        (374, 154, 116, 68, LEAF_DARK, LEAF_MID),
        (118, 236, 92, 62, LEAF_MID, LEAF_LIT),
        (424, 232, 90, 60, LEAF, LEAF_LIT),
        (214, 198, 104, 64, LEAF_MID, LEAF_LIT),
        (332, 206, 102, 62, LEAF, LEAF_LIT),
        (270, 168, 90, 54, LEAF_LIT, None),
    ]
    for cx, cy, rx, ry, fill, hi in clusters:
        leaf_cluster(draw, cx, cy, rx, ry, fill, hi)
    # Willow vines with leaf ticks and hanging fruit.
    vine_x = [78, 108, 138, 168, 198, 228, 258, 288, 318, 348, 378, 408, 438, 468]
    for i, x in enumerate(vine_x):
        top = 156 + (i % 4) * 14
        length = 230 + (i % 5) * 22
        sway = 14 if i % 2 == 0 else -16
        draw.line([(x, top), (x + sway, top + length)], fill=INK, width=5)
        draw.line([(x + 1, top), (x + sway + 1, top + length)], fill=LEAF_MID, width=2)
        for step in range(4):
            ly = top + 36 + step * 42
            lx = x + int(sway * (ly - top) / max(1, length))
            side = 11 if step % 2 == 0 else -11
            draw.polygon(
                [(lx, ly), (lx + side, ly + 8), (lx + side // 2, ly + 16), (lx - 2, ly + 8)],
                fill=LEAF_LIT if step % 2 == 0 else LEAF,
                outline=INK,
            )
        if i % 2 == 0:
            fy = top + length - 6
            fx = x + sway
            draw.ellipse([fx - 8, fy, fx + 8, fy + 16], fill=FRUIT, outline=INK, width=2)
            draw.ellipse([fx - 3, fy + 3, fx + 2, fy + 8], fill=WARM)
    return im


def paint_fruit_tree() -> Image.Image:
    im = Image.new("RGBA", (466, 802), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    bark_trunk(draw, 214, 252, 468, 790, 44)
    # Forked limbs into the crown.
    draw.line([(233, 500), (168, 360)], fill=INK, width=8)
    draw.line([(233, 500), (168, 360)], fill=BARK, width=4)
    draw.line([(233, 492), (308, 352)], fill=INK, width=8)
    draw.line([(233, 492), (308, 352)], fill=BARK_HI, width=4)
    clusters = [
        (233, 196, 128, 96, LEAF_DARK, LEAF_MID),
        (148, 268, 96, 78, LEAF_DARK, LEAF),
        (318, 262, 98, 80, LEAF_MID, LEAF_LIT),
        (233, 292, 110, 82, LEAF, LEAF_LIT),
        (188, 214, 70, 54, LEAF_MID, LEAF_LIT),
        (286, 208, 68, 52, LEAF, LEAF_LIT),
    ]
    for cx, cy, rx, ry, fill, hi in clusters:
        leaf_cluster(draw, cx, cy, rx, ry, fill, hi)
    for fx, fy in (
        (156, 246), (198, 176), (248, 188), (302, 236), (176, 304),
        (268, 318), (228, 248), (214, 286), (292, 286), (168, 278),
    ):
        draw.ellipse([fx, fy, fx + 16, fy + 16], fill=FRUIT, outline=INK, width=2)
        draw.ellipse([fx + 4, fy + 3, fx + 9, fy + 8], fill=WARM)
        draw.line([(fx + 8, fy), (fx + 10, fy - 7)], fill=BARK_DARK, width=2)
    return im


def paint_prop(kind: int) -> Image.Image:
    im = Image.new("RGBA", (96, 128), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    if kind == 0:
        # Cider barrel
        draw.ellipse([18, 28, 78, 52], fill=TIMBER_HI, outline=INK, width=3)
        draw.rectangle([18, 40, 78, 108], fill=TIMBER, outline=INK, width=3)
        draw.ellipse([18, 96, 78, 120], fill=TIMBER_DARK, outline=INK, width=3)
        draw.arc([24, 52, 72, 96], 20, 160, fill=TIMBER_HI, width=3)
    elif kind == 1:
        # Fruit basket
        draw.polygon([(18, 58), (78, 58), (70, 118), (26, 118)], fill=TIMBER, outline=INK)
        draw.ellipse([16, 46, 80, 70], fill=TIMBER_HI, outline=INK, width=3)
        for fx, fy in ((28, 40), (44, 34), (60, 42), (36, 50), (54, 50)):
            draw.ellipse([fx, fy, fx + 14, fy + 14], fill=FRUIT, outline=INK, width=2)
    else:
        # Harvest lantern post
        draw.rectangle([42, 36, 54, 120], fill=TIMBER_DARK, outline=INK, width=3)
        draw.polygon([(28, 36), (68, 36), (62, 16), (34, 16)], fill=INK)
        draw.rectangle([32, 20, 64, 42], fill=LANTERN, outline=INK, width=3)
        draw.ellipse([40, 8, 56, 20], fill=FRUIT, outline=INK, width=2)
    return im


def paint_gallery() -> Image.Image:
    # Keep the walk deck in the upper band so the loft sits on the eave
    # and stops above the mill's upper windows.
    im = Image.new("RGBA", (1128, 168), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    draw.rectangle([8, 36, 1120, 108], fill=TIMBER, outline=INK, width=5)
    for x in range(20, 1104, 36):
        shade = TIMBER_HI if (x // 36) % 2 == 0 else TIMBER
        draw.rectangle([x, 42, x + 30, 102], fill=shade, outline=INK, width=2)
        draw.line([(x + 4, 48), (x + 26, 48)], fill=TIMBER_RIM, width=2)
    draw.rectangle([8, 28, 1120, 48], fill=TIMBER_HI, outline=INK, width=4)
    draw.rectangle([8, 100, 1120, 114], fill=TIMBER_DARK, outline=INK, width=3)
    for x in range(28, 1100, 46):
        draw.rectangle([x, 10, x + 16, 36], fill=TIMBER, outline=INK, width=3)
        draw.ellipse([x + 1, 2, x + 15, 16], fill=FRUIT, outline=INK, width=2)
    draw.rectangle([420, 54, 700, 78], fill=(255, 186, 90, 55))
    return im


def paint_rail() -> Image.Image:
    im = Image.new("RGBA", (1216, 123), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    draw.rectangle([0, 18, 1216, 36], fill=TIMBER, outline=INK, width=3)
    draw.line([(4, 22), (1212, 22)], fill=TIMBER_RIM, width=2)
    draw.rectangle([0, 96, 1216, 118], fill=TIMBER_DARK, outline=INK, width=3)
    for x in range(16, 1216, 28):
        draw.rectangle([x, 24, x + 9, 108], fill=TIMBER_HI, outline=INK, width=2)
        draw.line([(x + 3, 28), (x + 3, 102)], fill=TIMBER_RIM, width=1)
        draw.polygon([(x - 2, 24), (x + 4, 6), (x + 11, 24)], fill=FRUIT, outline=INK)
    return im


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    paint_mill().save(OUT / "mill.png")
    paint_glow_sheet().save(OUT / "window_glow_sheet.png")
    paint_lantern_sheet().save(OUT / "porch_lantern_sheet.png")
    paint_attic_sheet().save(OUT / "attic_pulse_sheet.png")
    paint_fanlight().save(OUT / "door_fanlight_glow.png")
    for kind in ("w5", "w6", "door"):
        for stage in range(4):
            paint_damage(kind, stage).save(OUT / f"damage_{kind}_stage{stage}.png")
    for i in range(3):
        paint_prop(i).save(OUT / f"prop_{i}.png")
    paint_weeping_tree().save(OUT / "tree_weeping.png")
    paint_fruit_tree().save(OUT / "tree_fruit.png")
    paint_gallery().save(OUT / "mill_loft.png")
    paint_rail().save(OUT / "mill_rail.png")
    print("wrote orchard art to", OUT)


if __name__ == "__main__":
    main()
