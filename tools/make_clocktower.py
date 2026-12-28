#!/usr/bin/env python3
"""Paint the Clocktower Graveyard sprite, overlays, trees, and yard props.

Windows sit on the same texture rects as mansion_v2 so boards, survivors, and
porch geometry stay aligned. Style is bold cartoon-comic: crisp ink outlines,
readable stone, pumpkin-amber glass, twilight rim.
"""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "art" / "clocktower"
W, H = 980, 963

INK = (16, 12, 18, 255)
STONE = (128, 118, 132, 255)
STONE_MID = (96, 88, 108, 255)
STONE_DARK = (62, 54, 74, 255)
STONE_HI = (186, 176, 190, 255)
MOON_RIM = (236, 206, 168, 255)
ROOF = (72, 38, 62, 255)
ROOF_HI = (118, 62, 92, 255)
ROOF_DARK = (42, 22, 40, 255)
WOOD = (118, 72, 40, 255)
WOOD_DARK = (58, 34, 22, 255)
AMBER = (246, 168, 58, 255)
AMBER_DEEP = (206, 108, 28, 255)
PUMPKIN = (232, 112, 36, 255)
PUMPKIN_LIT = (255, 168, 64, 255)
PUMPKIN_DARK = (168, 64, 22, 255)
MOSS = (72, 118, 62, 255)
MOSS_LIT = (118, 158, 78, 255)
GLASS_LEAD = (28, 22, 30, 255)
LANTERN = (255, 186, 72, 255)
WARM = (255, 214, 140, 255)
IRON = (48, 52, 62, 255)
IRON_HI = (148, 156, 168, 255)
BARK = (78, 48, 32, 255)
BARK_HI = (122, 78, 48, 255)
BARK_DARK = (42, 24, 18, 255)
CLOCK = (244, 228, 186, 255)
CLOCK_INK = (42, 28, 36, 255)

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


def mortar(draw, box, step=28, color=(70, 62, 78, 90)):
    x0, y0, x1, y1 = box
    y = y0 + step
    row = 0
    while y < y1 - 4:
        draw.line([(x0 + 3, y), (x1 - 3, y)], fill=color, width=2)
        offset = 0 if row % 2 == 0 else step // 2
        x = x0 + offset
        while x < x1:
            draw.line([(x, y - step), (x, y)], fill=color, width=2)
            x += step
        y += step
        row += 1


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


def stained_glass(draw, rect, warm=True, flicker=0.0):
    x, y, w, h = rect
    inset = 8
    inner = (x + inset, y + inset + 10, w - inset * 2, h - inset * 2 - 10)
    ix, iy, iw, ih = inner
    gothic_arch(draw, (x, y, w, h), STONE_DARK, INK, 5)
    glass_a = AMBER if warm else PUMPKIN
    glass_b = AMBER_DEEP if warm else PUMPKIN_DARK
    if flicker:
        glass_a = tuple(min(255, int(c + flicker * 18)) if i < 3 else c for i, c in enumerate(glass_a))
        glass_b = tuple(min(255, int(c + flicker * 12)) if i < 3 else c for i, c in enumerate(glass_b))
    gothic_arch(draw, (ix, iy, iw, ih), glass_a, GLASS_LEAD, 3)
    cx, cy = ix + iw // 2, iy + ih // 2 + 6
    draw.line([(cx, iy + 8), (cx, iy + ih - 6)], fill=GLASS_LEAD, width=3)
    draw.line([(ix + 6, cy), (ix + iw - 6, cy)], fill=GLASS_LEAD, width=3)
    draw.ellipse([cx - 16, cy - 16, cx + 16, cy + 16], fill=glass_b, outline=GLASS_LEAD, width=3)
    draw.ellipse([cx - 7, cy - 7, cx + 7, cy + 7], fill=WARM)
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(glow)
    gdraw.ellipse([cx - iw // 3, cy - ih // 3, cx + iw // 3, cy + ih // 3], fill=(*WARM[:3], 50))
    return glow


def jack_o_lantern(draw, cx, cy, scale=1.0):
    rx = int(18 * scale)
    ry = int(15 * scale)
    draw.ellipse([cx - rx - 2, cy - ry - 2, cx + rx + 2, cy + ry + 2], fill=INK)
    draw.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=PUMPKIN)
    draw.ellipse([cx - rx + 4, cy - ry + 3, cx - 2, cy + 2], fill=PUMPKIN_LIT)
    draw.arc([cx - rx + 3, cy - ry + 2, cx + rx - 3, cy + ry - 2], 20, 160, fill=PUMPKIN_DARK, width=2)
    draw.polygon([(cx - 7, cy - 2), (cx - 2, cy - 8), (cx - 1, cy - 1)], fill=INK)
    draw.polygon([(cx + 7, cy - 2), (cx + 2, cy - 8), (cx + 1, cy - 1)], fill=INK)
    draw.polygon([(cx - 8, cy + 5), (cx, cy + 11), (cx + 8, cy + 4), (cx, cy + 7)], fill=(58, 22, 12, 255))
    draw.rectangle([cx - 3, cy - ry - 8, cx + 3, cy - ry + 1], fill=MOSS, outline=INK, width=2)
    draw.polygon([(cx + 2, cy - ry - 4), (cx + 12, cy - ry - 8), (cx + 6, cy - ry + 1)], fill=MOSS_LIT, outline=INK)


def paint_clock_face(draw, cx, cy, radius, glow=0.0):
    draw.ellipse([cx - radius - 8, cy - radius - 8, cx + radius + 8, cy + radius + 8], fill=STONE_DARK, outline=INK, width=5)
    face = tuple(min(255, int(c + glow * 16)) if i < 3 else c for i, c in enumerate(CLOCK))
    draw.ellipse([cx - radius, cy - radius, cx + radius, cy + radius], fill=face, outline=INK, width=4)
    for i in range(12):
        ang = math.radians(i * 30 - 90)
        inner = radius - 10
        outer = radius - 3
        draw.line(
            [
                (cx + math.cos(ang) * inner, cy + math.sin(ang) * inner),
                (cx + math.cos(ang) * outer, cy + math.sin(ang) * outer),
            ],
            fill=CLOCK_INK,
            width=3 if i % 3 == 0 else 2,
        )
    # Hands sit near ten-past-ten so the face reads at a glance.
    draw.line([(cx, cy), (cx - 16, cy - 18)], fill=INK, width=5)
    draw.line([(cx, cy), (cx + 22, cy - 8)], fill=INK, width=4)
    draw.ellipse([cx - 5, cy - 5, cx + 5, cy + 5], fill=PUMPKIN, outline=INK, width=2)


def paint_clocktower() -> Image.Image:
    im = new_canvas()
    draw = ImageDraw.Draw(im)

    draw.ellipse([210, 900, 790, 958], fill=(14, 10, 16, 90))

    # Tall gothic clocktower on the left, rising well above the porch.
    draw_poly(draw, [(34, 168), (196, 168), (208, 930), (24, 930)], STONE_MID)
    mortar(draw, (40, 180, 200, 920), 30)
    draw.rectangle([28, 156, 204, 184], fill=STONE_HI, outline=INK, width=4)
    draw_poly(draw, [(22, 168), (118, 28), (214, 168)], ROOF)
    for i, y in enumerate(range(48, 164, 16)):
        inset = 10 + i * 10
        draw.line([(40 + inset, y), (196 - inset, y)], fill=ROOF_HI, width=2)
    draw.line([(118, 28), (118, 8)], fill=INK, width=5)
    draw.polygon([(118, 4), (108, 22), (128, 22)], fill=PUMPKIN_LIT, outline=INK)
    paint_clock_face(draw, 118, 118, 42)
    gothic_arch(draw, (78, 196, 80, 78), (28, 22, 32, 255), INK, 4)
    draw.ellipse([100, 214, 136, 252], fill=(48, 42, 54, 255), outline=INK, width=3)
    draw.rectangle([114, 246, 122, 268], fill=WOOD, outline=INK, width=2)
    jack_o_lantern(draw, 118, 292, 0.85)

    # Right buttress wing with a smaller lantern turret.
    draw_poly(draw, [(786, 300), (952, 338), (960, 930), (778, 930)], STONE_DARK)
    mortar(draw, (792, 348, 952, 920), 28)
    draw_poly(draw, [(778, 312), (868, 214), (958, 338)], ROOF)
    jack_o_lantern(draw, 868, 292, 0.72)

    # Main keep
    draw_poly(draw, [(168, 292), (812, 292), (830, 932), (150, 932)], STONE)
    mortar(draw, (176, 312, 808, 920), 34, (78, 70, 86, 80))
    draw_poly(draw, [(150, 304), (490, 108), (830, 304), (800, 328), (490, 148), (180, 328)], ROOF)
    for i, y in enumerate(range(160, 300, 18)):
        inset = 18 + i * 16
        draw.line([(180 + inset, y), (800 - inset, y)], fill=ROOF_HI, width=2)
    draw.line([(156, 300), (488, 112)], fill=MOON_RIM, width=4)
    draw.polygon([(478, 100), (490, 68), (502, 100)], fill=STONE_HI, outline=INK)
    # Second clock in the gable, smaller than the tower face.
    paint_clock_face(draw, 490, 214, 34)
    draw.rectangle([160, 284, 820, 312], fill=STONE_HI, outline=INK, width=4)

    glows = []
    for i, rect in enumerate(WINDOWS):
        glows.append(stained_glass(draw, rect, warm=(i % 2 == 0)))

    gothic_arch(draw, DOOR, WOOD_DARK, INK, 6)
    dx, dy, dw, dh = DOOR
    draw.rectangle([dx + 16, dy + 70, dx + dw - 16, dy + dh - 8], fill=WOOD, outline=INK, width=4)
    draw.line([(dx + dw // 2, dy + 74), (dx + dw // 2, dy + dh - 12)], fill=WOOD_DARK, width=4)
    draw.ellipse([dx + dw // 2 + 18, dy + 150, dx + dw // 2 + 32, dy + 164], fill=LANTERN, outline=INK, width=2)
    draw.pieslice([dx + 18, dy + 10, dx + dw - 18, dy + 78], 180, 360, fill=AMBER, outline=INK)

    for i, step in enumerate([(400, 900, 580, 932), (384, 918, 596, 948), (368, 936, 612, 962)]):
        draw.rectangle(step, fill=STONE_MID if i % 2 == 0 else STONE_DARK, outline=INK, width=3)
        draw.line([(step[0] + 8, step[1] + 5), (step[2] - 8, step[1] + 5)], fill=MOSS, width=2)

    # Jack-o'-lantern porch posts instead of plain lantern boxes.
    for lx in (392, 572):
        draw.rectangle([lx, 760, lx + 10, 900], fill=IRON, outline=INK, width=3)
        draw.polygon([(lx - 12, 758), (lx + 22, 758), (lx + 16, 728), (lx - 6, 728)], fill=INK)
        jack_o_lantern(draw, lx + 5, 742, 0.95)

    draw_poly(draw, [(150, 520), (196, 500), (196, 930), (142, 930)], STONE_DARK)
    draw_poly(draw, [(784, 500), (830, 520), (838, 930), (784, 930)], STONE_DARK)
    draw.polygon([(220, 640), (236, 628), (248, 652), (228, 658)], fill=STONE_DARK)
    draw.polygon([(700, 540), (722, 528), (730, 552)], fill=STONE_HI)
    draw.line([(40, 176), (48, 920)], fill=MOON_RIM, width=3)
    # Moss patches on the foundation.
    for mx, my in ((188, 900), (760, 908), (250, 918), (700, 922)):
        draw.ellipse([mx, my, mx + 36, my + 14], fill=(*MOSS[:3], 160))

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
            color = AMBER if i % 2 == 0 else PUMPKIN
            alpha = int(70 + 90 * flicker)
            gothic_arch(draw, (x + 10, y + 18, w - 20, h - 28), (*color[:3], alpha), None, 0)
        sheet.paste(cell, (frame * W, 0), cell)
    return sheet


def paint_lantern_sheet() -> Image.Image:
    sheet = Image.new("RGBA", (W * 6, H), (0, 0, 0, 0))
    for frame in range(6):
        pulse = 0.55 + 0.45 * (0.5 + 0.5 * math.sin(frame / 6 * math.tau + 0.6))
        cell = new_canvas()
        for lx in (392, 572):
            glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            g = ImageDraw.Draw(glow)
            r = int(30 + 12 * pulse)
            g.ellipse([lx - r, 710 - r, lx + 18 + r, 772 + r], fill=(255, 156, 48, int(80 * pulse)))
            glow = glow.filter(ImageFilter.GaussianBlur(6))
            cell = Image.alpha_composite(cell, glow)
            draw = ImageDraw.Draw(cell)
            jack_o_lantern(draw, lx + 5, 742, 0.95)
        sheet.paste(cell, (frame * W, 0), cell)
    return sheet


def paint_attic_sheet() -> Image.Image:
    sheet = Image.new("RGBA", (W * 6, H), (0, 0, 0, 0))
    for frame in range(6):
        pulse = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(frame / 6 * math.tau))
        cell = new_canvas()
        draw = ImageDraw.Draw(cell)
        paint_clock_face(draw, 118, 118, 42, glow=pulse)
        paint_clock_face(draw, 490, 214, 34, glow=pulse * 0.8)
        draw.ellipse([86, 86, 150, 150], fill=(255, 196, 92, int(28 + 40 * pulse)))
        sheet.paste(cell, (frame * W, 0), cell)
    return sheet


def paint_fanlight() -> Image.Image:
    im = new_canvas()
    draw = ImageDraw.Draw(im)
    dx, dy, dw, dh = DOOR
    draw.pieslice([dx + 18, dy + 10, dx + dw - 18, dy + 78], 180, 360, fill=(255, 176, 72, 120))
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
            draw.line([(x + 12, y + 20), (x + w * 0.55, y + h * 0.48), (x + w * 0.3, y + h - 16)], fill=(28, 18, 14, 220), width=3)
        if stage >= 2:
            draw.polygon(
                [(x + w * 0.2, y + h * 0.3), (x + w * 0.48, y + h * 0.22), (x + w * 0.4, y + h * 0.55)],
                fill=(18, 16, 20, 180),
            )
            draw.line([(x + 8, y + h * 0.7), (x + w - 10, y + h * 0.62)], fill=(40, 28, 22, 230), width=4)
        if stage >= 3:
            draw.rectangle([x + 6, y + h * 0.35, x + w - 6, y + h * 0.42], fill=(92, 58, 36, 230), outline=INK)
            draw.rectangle([x + 6, y + h * 0.55, x + w - 6, y + h * 0.62], fill=(78, 48, 30, 230), outline=INK)
            draw.polygon([(x + 10, y + h - 8), (x + 28, y + h - 36), (x + 40, y + h - 6)], fill=STONE_DARK, outline=INK)
    return im


def paint_headstone(kind: int) -> Image.Image:
    im = Image.new("RGBA", (96, 128), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    if kind == 0:
        draw.rounded_rectangle([18, 18, 78, 118], radius=28, fill=STONE, outline=INK, width=4)
        draw.rectangle([22, 70, 74, 118], fill=STONE_MID, outline=INK, width=3)
        draw.ellipse([30, 108, 66, 122], fill=(*MOSS[:3], 180))
    elif kind == 1:
        draw.polygon([(48, 10), (82, 40), (82, 118), (14, 118), (14, 40)], fill=STONE_MID, outline=INK)
        draw.line([(48, 10), (82, 40), (82, 118), (14, 118), (14, 40), (48, 10)], fill=INK, width=4)
        draw.ellipse([28, 108, 70, 122], fill=(*MOSS[:3], 170))
    else:
        draw.rectangle([40, 8, 56, 118], fill=STONE_DARK, outline=INK, width=3)
        draw.rectangle([16, 36, 80, 52], fill=STONE, outline=INK, width=3)
        jack_o_lantern(draw, 48, 96, 0.7)
    draw.line([(28, 78), (68, 78)], fill=STONE_HI, width=3)
    draw.line([(32, 90), (64, 90)], fill=STONE_HI, width=2)
    return im


def paint_cemetery_gate() -> Image.Image:
    im = Image.new("RGBA", (360, 280), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    # Crooked stone posts, the right one shorter and leaning.
    draw.polygon([(28, 78), (78, 70), (86, 262), (22, 268)], fill=STONE, outline=INK)
    draw.polygon([(286, 96), (338, 88), (346, 258), (278, 266)], fill=STONE_MID, outline=INK)
    draw.rectangle([24, 62, 84, 86], fill=STONE_HI, outline=INK, width=4)
    draw.rectangle([280, 80, 344, 104], fill=STONE_HI, outline=INK, width=4)
    jack_o_lantern(draw, 54, 48, 0.72)
    jack_o_lantern(draw, 312, 64, 0.62)
    # Iron arch sags toward the short post.
    draw.arc([70, 78, 300, 188], 200, 350, fill=INK, width=10)
    draw.arc([74, 82, 296, 184], 200, 350, fill=IRON_HI, width=4)
    # One leaf hangs open and crooked.
    draw.polygon([(86, 118), (188, 108), (196, 248), (78, 256)], fill=(36, 38, 46, 230), outline=INK)
    for i, x in enumerate((102, 124, 146, 168)):
        lean = 10 if i % 2 == 0 else -8
        draw.line([(x, 122), (x + lean, 246)], fill=INK, width=6)
        draw.line([(x, 122), (x + lean, 246)], fill=IRON, width=3)
        draw.polygon([(x - 5 + lean, 246), (x + lean, 228), (x + 5 + lean, 246)], fill=IRON_HI, outline=INK)
    draw.line([(90, 168), (190, 160)], fill=IRON_HI, width=4)
    draw.line([(84, 214), (192, 206)], fill=IRON, width=4)
    # Other leaf stays mostly shut, bars still leaning.
    draw.polygon([(196, 112), (292, 124), (286, 250), (198, 248)], fill=(32, 34, 42, 220), outline=INK)
    for i, x in enumerate((214, 236, 258, 278)):
        lean = -9 if i % 2 == 0 else 7
        draw.line([(x, 126), (x + lean, 244)], fill=INK, width=6)
        draw.line([(x, 126), (x + lean, 244)], fill=IRON, width=3)
    draw.ellipse([176, 176, 196, 196], fill=LANTERN, outline=INK, width=3)
    draw.ellipse([20, 250, 96, 274], fill=(*MOSS[:3], 170))
    draw.ellipse([276, 248, 350, 274], fill=(*MOSS[:3], 150))
    return im


def paint_prop(kind: int) -> Image.Image:
    im = Image.new("RGBA", (96, 128), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    if kind == 0:
        jack_o_lantern(draw, 48, 78, 1.35)
        draw.ellipse([22, 108, 74, 124], fill=(18, 12, 16, 90))
    elif kind == 1:
        # Crooked iron fence stub
        draw.rectangle([18, 36, 26, 120], fill=IRON, outline=INK, width=3)
        draw.rectangle([70, 42, 78, 120], fill=IRON, outline=INK, width=3)
        draw.line([(22, 52), (74, 46)], fill=IRON_HI, width=4)
        draw.line([(22, 78), (74, 84)], fill=IRON, width=4)
        draw.polygon([(18, 36), (22, 18), (26, 36)], fill=IRON_HI, outline=INK)
        draw.polygon([(70, 42), (74, 22), (78, 42)], fill=IRON_HI, outline=INK)
    else:
        # Mossy urn
        draw.ellipse([24, 36, 72, 58], fill=STONE_HI, outline=INK, width=3)
        draw.polygon([(28, 50), (68, 50), (62, 112), (34, 112)], fill=STONE, outline=INK)
        draw.ellipse([30, 100, 66, 120], fill=STONE_DARK, outline=INK, width=3)
        draw.ellipse([34, 44, 62, 56], fill=MOSS)
    return im


def paint_gnarled_tree() -> Image.Image:
    im = Image.new("RGBA", (520, 760), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    # Twisted bole with a moon rim on the left.
    draw.polygon([(236, 250), (292, 250), (318, 748), (206, 748)], fill=BARK, outline=INK)
    draw.line([(248, 270), (228, 740)], fill=BARK_HI, width=4)
    draw.line([(286, 270), (308, 740)], fill=BARK_DARK, width=4)
    draw.line([(240, 256), (214, 742)], fill=MOON_RIM, width=3)
    limbs = [
        ((250, 280), (120, 160), 16),
        ((278, 270), (410, 148), 15),
        ((246, 340), (86, 268), 12),
        ((292, 330), (448, 250), 12),
        ((258, 220), (210, 92), 11),
        ((274, 214), (330, 78), 11),
    ]
    for (x0, y0), (x1, y1), width in limbs:
        draw.line([(x0, y0), (x1, y1)], fill=INK, width=width + 6)
        draw.line([(x0, y0), (x1, y1)], fill=BARK, width=width)
        draw.line([(x0 - 2, y0), (x1 - 2, y1)], fill=BARK_HI, width=max(2, width // 4))
        # Bare comic twigs
        draw.line([(x1, y1), (x1 - 28, y1 - 36)], fill=INK, width=5)
        draw.line([(x1, y1), (x1 + 24, y1 - 30)], fill=INK, width=4)
        draw.line([(x1, y1), (x1 - 8, y1 - 42)], fill=BARK_DARK, width=3)
    # Sparse dead leaves so the tree still reads as a cartoon silhouette.
    for lx, ly in ((118, 148), (402, 136), (92, 258), (444, 242), (208, 86), (332, 72)):
        draw.polygon([(lx, ly - 10), (lx + 10, ly), (lx, ly + 8), (lx - 9, ly)], fill=MOSS, outline=INK)
    # Root flare
    draw.polygon([(206, 748), (160, 756), (188, 732), (236, 740)], fill=BARK_DARK, outline=INK)
    draw.polygon([(318, 748), (368, 756), (336, 730), (292, 740)], fill=BARK, outline=INK)
    return im


def paint_gallery() -> Image.Image:
    im = Image.new("RGBA", (1128, 168), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    draw.rectangle([8, 48, 1120, 150], fill=STONE_MID, outline=INK, width=5)
    mortar(draw, (16, 56, 1112, 146), 36, (70, 62, 78, 110))
    draw.rectangle([8, 40, 1120, 62], fill=STONE_HI, outline=INK, width=4)
    for x in range(28, 1100, 46):
        draw.rectangle([x, 18, x + 18, 48], fill=STONE, outline=INK, width=3)
        if x % 92 == 28:
            jack_o_lantern(draw, x + 9, 22, 0.42)
    draw.rectangle([420, 70, 700, 96], fill=(255, 168, 72, 55))
    return im


def paint_rail() -> Image.Image:
    im = Image.new("RGBA", (1216, 123), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    draw.rectangle([0, 18, 1216, 34], fill=IRON, outline=INK, width=3)
    draw.rectangle([0, 96, 1216, 118], fill=(36, 38, 48, 255), outline=INK, width=3)
    for x in range(16, 1216, 28):
        lean = 2 if (x // 28) % 3 == 0 else (-2 if (x // 28) % 3 == 1 else 0)
        draw.rectangle([x + lean, 22, x + 8 + lean, 108], fill=(58, 62, 74, 255), outline=INK, width=2)
        draw.polygon([(x - 2 + lean, 22), (x + 4 + lean, 6), (x + 10 + lean, 22)], fill=IRON_HI, outline=INK)
    return im


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    paint_clocktower().save(OUT / "clocktower.png")
    paint_glow_sheet().save(OUT / "window_glow_sheet.png")
    paint_lantern_sheet().save(OUT / "porch_lantern_sheet.png")
    paint_attic_sheet().save(OUT / "attic_pulse_sheet.png")
    paint_fanlight().save(OUT / "door_fanlight_glow.png")
    for kind in ("w5", "w6", "door"):
        for stage in range(4):
            paint_damage(kind, stage).save(OUT / f"damage_{kind}_stage{stage}.png")
    for i in range(3):
        paint_headstone(i).save(OUT / f"headstone_{i}.png")
        paint_prop(i).save(OUT / f"prop_{i}.png")
    paint_gnarled_tree().save(OUT / "tree_gnarled.png")
    paint_cemetery_gate().save(OUT / "cemetery_gate.png")
    paint_gallery().save(OUT / "clocktower_gallery.png")
    paint_rail().save(OUT / "clocktower_rail.png")
    print("wrote clocktower art to", OUT)


if __name__ == "__main__":
    main()
