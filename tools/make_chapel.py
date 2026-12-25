#!/usr/bin/env python3
"""Paint the Moonlit Cemetery Chapel sprite, overlays, and cemetery props.

Windows sit on the same texture rects as mansion_v2 so boards, survivors, and
porch geometry stay aligned. Style is bold cartoon-comic: crisp ink outlines,
readable stone, warm amber/emerald glass, moonlit rim.
"""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "art" / "chapel"
W, H = 980, 963

INK = (16, 14, 20, 255)
STONE = (142, 146, 150, 255)
STONE_MID = (108, 114, 122, 255)
STONE_DARK = (72, 78, 88, 255)
STONE_HI = (196, 200, 204, 255)
MOON_RIM = (214, 224, 230, 255)
ROOF = (62, 54, 72, 255)
ROOF_HI = (98, 86, 108, 255)
WOOD = (118, 72, 40, 255)
WOOD_DARK = (58, 34, 22, 255)
AMBER = (242, 176, 62, 255)
AMBER_DEEP = (206, 118, 32, 255)
EMERALD = (52, 168, 122, 255)
EMERALD_DEEP = (22, 108, 84, 255)
GLASS_LEAD = (28, 26, 32, 255)
LANTERN = (255, 196, 92, 255)
WARM = (255, 214, 140, 255)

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


def stone_block(draw, box, fill=STONE, outline=INK, width=4):
    draw.rectangle(box, fill=fill, outline=outline, width=width)


def mortar(draw, box, step=28, color=(70, 74, 80, 90)):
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
    # Outline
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
    glass_a = AMBER if warm else EMERALD
    glass_b = AMBER_DEEP if warm else EMERALD_DEEP
    if flicker:
        glass_a = tuple(min(255, int(c + flicker * 18)) if i < 3 else c for i, c in enumerate(glass_a))
        glass_b = tuple(min(255, int(c + flicker * 12)) if i < 3 else c for i, c in enumerate(glass_b))
    gothic_arch(draw, (ix, iy, iw, ih), glass_a, GLASS_LEAD, 3)
    # Lead came: a simple comic rose / cross, kept off the pane center so the glow reads.
    cx, cy = ix + iw // 2, iy + ih // 2 + 6
    draw.line([(cx, iy + 8), (cx, iy + ih - 6)], fill=GLASS_LEAD, width=3)
    draw.line([(ix + 6, cy), (ix + iw - 6, cy)], fill=GLASS_LEAD, width=3)
    draw.ellipse([cx - 16, cy - 16, cx + 16, cy + 16], fill=glass_b, outline=GLASS_LEAD, width=3)
    draw.ellipse([cx - 7, cy - 7, cx + 7, cy + 7], fill=WARM)
    # Warm inner glow so the panes read at night.
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(glow)
    gdraw.ellipse([cx - iw // 3, cy - ih // 3, cx + iw // 3, cy + ih // 3], fill=(*WARM[:3], 50))
    return glow


def paint_chapel() -> Image.Image:
    im = new_canvas()
    draw = ImageDraw.Draw(im)

    # Ground shadow / foundation
    draw.ellipse([210, 900, 790, 958], fill=(12, 14, 16, 90))

    # Left bell tower
    draw_poly(
        draw,
        [(36, 250), (176, 250), (186, 930), (28, 930)],
        STONE_MID,
    )
    mortar(draw, (40, 260, 180, 920), 32)
    # Tower cap and spire
    draw_poly(draw, [(28, 250), (106, 78), (184, 250)], ROOF)
    draw.line([(106, 78), (106, 42)], fill=INK, width=5)
    draw.polygon([(106, 28), (96, 52), (116, 52)], fill=STONE_HI, outline=INK)
    # Bell opening
    gothic_arch(draw, (70, 168, 72, 70), (28, 24, 32, 255), INK, 4)
    draw.ellipse([92, 188, 120, 220], fill=(42, 40, 48, 255), outline=INK, width=3)
    draw.rectangle([102, 214, 110, 232], fill=WOOD, outline=INK, width=2)

    # Right buttress wing
    draw_poly(
        draw,
        [(790, 330), (948, 360), (956, 930), (782, 930)],
        STONE_DARK,
    )
    mortar(draw, (796, 370, 948, 920), 30)

    # Main nave
    draw_poly(
        draw,
        [(168, 300), (812, 300), (830, 932), (150, 932)],
        STONE,
    )
    mortar(draw, (176, 320, 808, 920), 34, (78, 82, 88, 80))

    # Gable roof with comic tile bands
    draw_poly(draw, [(150, 312), (490, 118), (830, 312), (800, 332), (490, 156), (180, 332)], ROOF)
    for i, y in enumerate(range(168, 310, 18)):
        inset = 18 + i * 16
        draw.line([(180 + inset, y), (800 - inset, y)], fill=ROOF_HI, width=2)
    draw.line([(490, 118), (490, 156)], fill=ROOF_HI, width=4)
    # Moon rim on the left roof edge
    draw.line([(156, 308), (488, 122)], fill=MOON_RIM, width=4)
    draw.polygon([(478, 108), (490, 78), (502, 108)], fill=STONE_HI, outline=INK)

    # Rose window in the gable
    draw.ellipse([448, 188, 532, 272], fill=STONE_DARK, outline=INK, width=5)
    draw.ellipse([460, 200, 520, 260], fill=EMERALD, outline=GLASS_LEAD, width=3)
    draw.ellipse([478, 218, 502, 242], fill=AMBER, outline=GLASS_LEAD, width=2)
    for ang in range(0, 360, 45):
        rad = math.radians(ang)
        draw.line(
            [(490, 230), (490 + math.cos(rad) * 28, 230 + math.sin(rad) * 28)],
            fill=GLASS_LEAD,
            width=2,
        )

    # Facade cornice
    draw.rectangle([160, 292, 820, 318], fill=STONE_HI, outline=INK, width=4)

    glows = []
    for i, rect in enumerate(WINDOWS):
        glows.append(stained_glass(draw, rect, warm=(i % 2 == 0)))

    # Crypt door
    gothic_arch(draw, DOOR, WOOD_DARK, INK, 6)
    dx, dy, dw, dh = DOOR
    draw.rectangle([dx + 16, dy + 70, dx + dw - 16, dy + dh - 8], fill=WOOD, outline=INK, width=4)
    draw.line([(dx + dw // 2, dy + 74), (dx + dw // 2, dy + dh - 12)], fill=WOOD_DARK, width=4)
    draw.ellipse([dx + dw // 2 + 18, dy + 150, dx + dw // 2 + 32, dy + 164], fill=LANTERN, outline=INK, width=2)
    # Fanlight
    draw.pieslice([dx + 18, dy + 10, dx + dw - 18, dy + 78], 180, 360, fill=AMBER, outline=INK)

    # Porch steps
    for i, step in enumerate([(400, 900, 580, 932), (384, 918, 596, 948), (368, 936, 612, 962)]):
        draw.rectangle(step, fill=STONE_MID if i % 2 == 0 else STONE_DARK, outline=INK, width=3)

    # Lantern posts
    for lx in (392, 572):
        draw.rectangle([lx, 760, lx + 10, 900], fill=STONE_DARK, outline=INK, width=3)
        draw.polygon([(lx - 10, 760), (lx + 20, 760), (lx + 16, 732), (lx - 6, 732)], fill=INK)
        draw.rectangle([lx - 6, 736, lx + 16, 762], fill=LANTERN, outline=INK, width=3)

    # Side buttresses
    draw_poly(draw, [(150, 520), (196, 500), (196, 930), (142, 930)], STONE_DARK)
    draw_poly(draw, [(784, 500), (830, 520), (838, 930), (784, 930)], STONE_DARK)

    # Weather chips
    draw.polygon([(220, 640), (236, 628), (248, 652), (228, 658)], fill=STONE_DARK)
    draw.polygon([(700, 540), (722, 528), (730, 552)], fill=STONE_HI)

    # Moon rim on the left tower
    draw.line([(40, 256), (48, 920)], fill=MOON_RIM, width=3)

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
            color = AMBER if i % 2 == 0 else EMERALD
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
        draw.ellipse([456, 196, 524, 264], fill=(80, 210, 160, int(50 + 70 * pulse)))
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
    elif kind == 1:
        draw.polygon([(48, 10), (82, 40), (82, 118), (14, 118), (14, 40)], fill=STONE_MID, outline=INK)
        draw.line([(48, 10), (82, 40), (82, 118), (14, 118), (14, 40), (48, 10)], fill=INK, width=4)
    else:
        draw.rectangle([40, 8, 56, 118], fill=STONE_DARK, outline=INK, width=3)
        draw.rectangle([16, 36, 80, 52], fill=STONE, outline=INK, width=3)
    draw.line([(28, 78), (68, 78)], fill=STONE_HI, width=3)
    draw.line([(32, 90), (64, 90)], fill=STONE_HI, width=2)
    return im


def paint_gallery() -> Image.Image:
    im = Image.new("RGBA", (1128, 168), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    draw.rectangle([8, 48, 1120, 150], fill=STONE_MID, outline=INK, width=5)
    mortar(draw, (16, 56, 1112, 146), 36, (70, 74, 80, 110))
    draw.rectangle([8, 40, 1120, 62], fill=STONE_HI, outline=INK, width=4)
    for x in range(28, 1100, 46):
        draw.rectangle([x, 18, x + 18, 48], fill=STONE, outline=INK, width=3)
    # Warm spill from the chapel below
    draw.rectangle([420, 70, 700, 96], fill=(255, 186, 90, 55))
    return im


def paint_rail() -> Image.Image:
    im = Image.new("RGBA", (1216, 123), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    draw.rectangle([0, 18, 1216, 34], fill=(42, 48, 56, 255), outline=INK, width=3)
    draw.rectangle([0, 96, 1216, 118], fill=(36, 40, 48, 255), outline=INK, width=3)
    for x in range(16, 1216, 28):
        draw.rectangle([x, 22, x + 8, 108], fill=(54, 62, 72, 255), outline=INK, width=2)
        draw.polygon([(x - 2, 22), (x + 4, 6), (x + 10, 22)], fill=(168, 176, 186, 255), outline=INK)
    return im


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    paint_chapel().save(OUT / "chapel.png")
    paint_glow_sheet().save(OUT / "window_glow_sheet.png")
    paint_lantern_sheet().save(OUT / "porch_lantern_sheet.png")
    paint_attic_sheet().save(OUT / "attic_pulse_sheet.png")
    paint_fanlight().save(OUT / "door_fanlight_glow.png")
    for kind in ("w5", "w6", "door"):
        for stage in range(4):
            paint_damage(kind, stage).save(OUT / f"damage_{kind}_stage{stage}.png")
    for i in range(3):
        paint_headstone(i).save(OUT / f"headstone_{i}.png")
    paint_gallery().save(OUT / "chapel_gallery.png")
    paint_rail().save(OUT / "chapel_rail.png")
    print("wrote chapel art to", OUT)


if __name__ == "__main__":
    main()
