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
TIMBER = (92, 52, 34, 255)
TIMBER_DARK = (52, 28, 20, 255)
TIMBER_HI = (148, 92, 58, 255)
ROOF = (92, 36, 58, 255)
ROOF_HI = (148, 62, 86, 255)
ROOF_DARK = (58, 22, 38, 255)
MOON_RIM = (236, 214, 168, 255)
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


def timber_frame(draw, box, step=36):
    x0, y0, x1, y1 = box
    y = y0 + step
    while y < y1 - 6:
        draw.line([(x0 + 4, y), (x1 - 4, y)], fill=TIMBER, width=4)
        y += step
    x = x0 + step
    while x < x1 - 6:
        draw.line([(x, y0 + 4), (x, y1 - 4)], fill=TIMBER_DARK, width=3)
        x += step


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
    draw.ellipse([cx - radius, cy - radius, cx + radius, cy + radius], fill=WHEEL, outline=INK, width=5)
    draw.ellipse(
        [cx - radius + 16, cy - radius + 16, cx + radius - 16, cy + radius - 16],
        fill=TIMBER_DARK,
        outline=INK,
        width=3,
    )
    for i in range(8):
        ang = math.radians(i * 45)
        x2 = cx + math.cos(ang) * (radius - 8)
        y2 = cy + math.sin(ang) * (radius - 8)
        draw.line([(cx, cy), (x2, y2)], fill=WHEEL_HI, width=5)
        draw.line([(cx, cy), (x2, y2)], fill=INK, width=2)
    draw.ellipse([cx - 14, cy - 14, cx + 14, cy + 14], fill=TIMBER_HI, outline=INK, width=3)
    # Paddle buckets
    for i in range(8):
        ang = math.radians(i * 45 + 18)
        px = cx + math.cos(ang) * (radius - 4)
        py = cy + math.sin(ang) * (radius - 4)
        draw.rectangle([px - 8, py - 6, px + 8, py + 6], fill=WHEEL_HI, outline=INK, width=2)


def paint_mill() -> Image.Image:
    im = new_canvas()
    draw = ImageDraw.Draw(im)

    draw.ellipse([210, 900, 790, 958], fill=(18, 12, 10, 90))

    # Left mill tower with the waterwheel landmark.
    draw_poly(draw, [(28, 268), (188, 248), (198, 930), (22, 930)], PLASTER_MID)
    timber_frame(draw, (36, 268, 190, 920), 34)
    draw_poly(draw, [(18, 268), (108, 92), (198, 258)], ROOF)
    draw.line([(108, 92), (108, 48)], fill=INK, width=5)
    draw.polygon([(108, 28), (96, 54), (120, 54)], fill=FRUIT, outline=INK)
    # Wheel sits in front of the tower so the silhouette reads at a glance.
    paint_wheel(draw, 108, 620, 92)
    draw.rectangle([96, 700, 120, 900], fill=TIMBER, outline=INK, width=3)

    # Right cider-press wing.
    draw_poly(draw, [(786, 338), (952, 368), (958, 930), (778, 930)], PLASTER_DARK)
    timber_frame(draw, (792, 378, 948, 920), 32)
    draw_poly(draw, [(770, 348), (868, 214), (962, 368), (940, 382), (868, 246), (790, 382)], ROOF_DARK)

    # Main mill house.
    draw_poly(draw, [(168, 308), (812, 308), (830, 932), (150, 932)], PLASTER)
    timber_frame(draw, (176, 328, 808, 920), 38)

    # Gable roof with comic tile bands.
    draw_poly(draw, [(148, 320), (490, 108), (832, 320), (802, 340), (490, 148), (178, 340)], ROOF)
    for i, y in enumerate(range(160, 318, 18)):
        inset = 18 + i * 16
        draw.line([(180 + inset, y), (800 - inset, y)], fill=ROOF_HI, width=2)
    draw.line([(490, 108), (490, 148)], fill=ROOF_HI, width=4)
    draw.line([(154, 316), (488, 112)], fill=MOON_RIM, width=4)
    draw.polygon([(478, 98), (490, 68), (502, 98)], fill=FRUIT, outline=INK)

    # Harvest wreath in the gable.
    draw.ellipse([448, 188, 532, 272], fill=TIMBER_DARK, outline=INK, width=5)
    draw.ellipse([460, 200, 520, 260], fill=LEAF, outline=INK, width=3)
    draw.ellipse([478, 218, 502, 242], fill=FRUIT, outline=INK, width=2)
    for ang in range(0, 360, 45):
        rad = math.radians(ang)
        draw.ellipse(
            [
                490 + math.cos(rad) * 26 - 6,
                230 + math.sin(rad) * 26 - 6,
                490 + math.cos(rad) * 26 + 6,
                230 + math.sin(rad) * 26 + 6,
            ],
            fill=LEAF_DARK,
            outline=INK,
        )

    draw.rectangle([160, 292, 820, 318], fill=TIMBER_HI, outline=INK, width=4)

    glows = []
    for i, rect in enumerate(WINDOWS):
        glows.append(orchard_window(draw, rect, warm=(i % 2 == 0)))

    gothic_arch(draw, DOOR, TIMBER_DARK, INK, 6)
    dx, dy, dw, dh = DOOR
    draw.rectangle([dx + 16, dy + 70, dx + dw - 16, dy + dh - 8], fill=TIMBER, outline=INK, width=4)
    draw.line([(dx + dw // 2, dy + 74), (dx + dw // 2, dy + dh - 12)], fill=TIMBER_DARK, width=4)
    draw.ellipse([dx + dw // 2 + 18, dy + 150, dx + dw // 2 + 32, dy + 164], fill=LANTERN, outline=INK, width=2)
    draw.pieslice([dx + 18, dy + 10, dx + dw - 18, dy + 78], 180, 360, fill=AMBER, outline=INK)

    for i, step in enumerate([(400, 900, 580, 932), (384, 918, 596, 948), (368, 936, 612, 962)]):
        draw.rectangle(step, fill=STONE if i % 2 == 0 else STONE_DARK, outline=INK, width=3)

    for lx in (392, 572):
        draw.rectangle([lx, 760, lx + 10, 900], fill=TIMBER_DARK, outline=INK, width=3)
        draw.polygon([(lx - 10, 760), (lx + 20, 760), (lx + 16, 732), (lx - 6, 732)], fill=INK)
        draw.rectangle([lx - 6, 736, lx + 16, 762], fill=LANTERN, outline=INK, width=3)

    # Cider barrels flanking the steps, kept off the door climb lane.
    for bx, by in ((318, 868), (640, 868)):
        draw.ellipse([bx, by, bx + 54, by + 22], fill=TIMBER_HI, outline=INK, width=3)
        draw.rectangle([bx, by + 10, bx + 54, by + 58], fill=TIMBER, outline=INK, width=3)
        draw.ellipse([bx, by + 46, bx + 54, by + 68], fill=TIMBER_DARK, outline=INK, width=3)
        draw.arc([bx + 4, by + 18, bx + 50, by + 50], 20, 160, fill=TIMBER_HI, width=3)

    draw_poly(draw, [(150, 528), (196, 508), (196, 930), (142, 930)], TIMBER)
    draw_poly(draw, [(784, 508), (830, 528), (838, 930), (784, 930)], TIMBER)

    draw.polygon([(228, 648), (246, 632), (258, 658), (236, 666)], fill=PLASTER_DARK)
    draw.polygon([(704, 548), (726, 534), (734, 560)], fill=PLASTER_MID)

    draw.line([(36, 274), (44, 920)], fill=MOON_RIM, width=3)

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


def paint_weeping_tree() -> Image.Image:
    im = Image.new("RGBA", (541, 802), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    # Trunk sits in the same lower band the planter expects.
    draw.polygon([(248, 430), (292, 430), (318, 790), (222, 790)], fill=TIMBER, outline=INK)
    draw.line([(268, 450), (262, 770)], fill=TIMBER_HI, width=4)
    # Root flare
    draw.polygon([(222, 760), (168, 798), (248, 790)], fill=TIMBER_DARK, outline=INK)
    draw.polygon([(318, 760), (372, 798), (292, 790)], fill=TIMBER_DARK, outline=INK)
    # Weeping canopy: hanging comic strands, readable against the plum sky.
    canopy = [
        (270, 86, 210),
        (168, 150, 150),
        (372, 156, 148),
        (120, 250, 120),
        (420, 248, 118),
        (210, 210, 130),
        (330, 214, 128),
    ]
    for cx, cy, r in canopy:
        draw.ellipse([cx - r, cy - r * 0.72, cx + r, cy + r * 0.72], fill=LEAF_DARK, outline=INK, width=4)
        draw.ellipse(
            [cx - r + 18, cy - r * 0.72 + 12, cx + r - 22, cy + r * 0.42],
            fill=LEAF,
        )
    rng_x = [86, 118, 150, 184, 220, 256, 292, 328, 364, 400, 436, 468]
    for i, x in enumerate(rng_x):
        top = 168 + (i % 3) * 18
        length = 210 + (i % 4) * 28
        sway = 10 if i % 2 == 0 else -12
        draw.line([(x, top), (x + sway, top + length)], fill=LEAF_DARK, width=5)
        draw.line([(x + 2, top), (x + sway + 2, top + length)], fill=LEAF, width=2)
        if i % 2 == 0:
            fy = top + length - 8
            draw.ellipse([x + sway - 7, fy, x + sway + 7, fy + 14], fill=FRUIT, outline=INK, width=2)
    return im


def paint_fruit_tree() -> Image.Image:
    im = Image.new("RGBA", (466, 802), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    draw.polygon([(214, 470), (252, 470), (270, 790), (196, 790)], fill=TIMBER, outline=INK)
    draw.polygon([(196, 762), (150, 798), (230, 790)], fill=TIMBER_DARK, outline=INK)
    draw.polygon([(270, 762), (316, 798), (236, 790)], fill=TIMBER_DARK, outline=INK)
    blobs = [(233, 210, 150), (150, 280, 110), (316, 276, 112), (233, 320, 128)]
    for cx, cy, r in blobs:
        draw.ellipse([cx - r, cy - r, cx + r, cy + int(r * 0.86)], fill=LEAF_DARK, outline=INK, width=4)
        draw.ellipse([cx - r + 16, cy - r + 14, cx + r - 18, cy + int(r * 0.5)], fill=LEAF)
    for fx, fy in ((168, 250), (214, 188), (268, 206), (312, 258), (196, 312), (270, 330), (240, 268)):
        draw.ellipse([fx, fy, fx + 16, fy + 16], fill=FRUIT, outline=INK, width=2)
        draw.ellipse([fx + 4, fy + 3, fx + 9, fy + 8], fill=WARM)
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
    im = Image.new("RGBA", (1128, 168), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    draw.rectangle([8, 48, 1120, 150], fill=TIMBER, outline=INK, width=5)
    for x in range(24, 1100, 42):
        draw.rectangle([x, 56, x + 28, 142], fill=TIMBER_HI if (x // 42) % 2 == 0 else TIMBER, outline=INK, width=2)
    draw.rectangle([8, 40, 1120, 62], fill=TIMBER_HI, outline=INK, width=4)
    for x in range(28, 1100, 46):
        draw.rectangle([x, 18, x + 18, 48], fill=TIMBER, outline=INK, width=3)
        draw.ellipse([x + 2, 8, x + 16, 22], fill=FRUIT, outline=INK, width=2)
    draw.rectangle([420, 70, 700, 96], fill=(255, 186, 90, 55))
    return im


def paint_rail() -> Image.Image:
    im = Image.new("RGBA", (1216, 123), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    draw.rectangle([0, 18, 1216, 34], fill=TIMBER, outline=INK, width=3)
    draw.rectangle([0, 96, 1216, 118], fill=TIMBER_DARK, outline=INK, width=3)
    for x in range(16, 1216, 28):
        draw.rectangle([x, 22, x + 8, 108], fill=TIMBER_HI, outline=INK, width=2)
        draw.polygon([(x - 2, 22), (x + 4, 6), (x + 10, 22)], fill=FRUIT, outline=INK)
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
