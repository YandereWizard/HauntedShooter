#!/usr/bin/env python3
"""Paint the Cursed Chandelier, Graveyard Phonograph, and Gargoyle Toaster-Cannon.

Hard-edged faceted cartoon guns sized to fill a 512x256 hold cell so they stay
readable beside the 112px defender. Amber rim-light is #F5B951.
"""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
GUNS = ROOT / "assets" / "art" / "characters" / "holds" / "guns.png"
WEAPONS = ROOT / "assets" / "art" / "weapons"
FX = ROOT / "assets" / "art" / "fx"

INK = (22, 14, 10, 255)
AMBER = (245, 185, 81, 255)
BRASS = (200, 155, 84, 255)
BRASS_DK = (138, 98, 42, 255)
BRASS_LT = (226, 188, 112, 255)
OAK = (74, 46, 32, 255)
OAK_DK = (42, 24, 16, 255)
WAX = (239, 230, 210, 255)
FLAME = (255, 223, 110, 255)
FLAME_DK = (242, 125, 82, 255)
HORN = (212, 168, 90, 255)
MAHOGANY = (90, 36, 38, 255)
MAHOGANY_DK = (52, 18, 22, 255)
VINYL = (29, 27, 38, 255)
CYAN = (92, 225, 230, 255)
STEEL = (183, 188, 196, 255)
LABEL = (142, 46, 43, 255)
IRON = (48, 50, 59, 255)
IRON_DK = (28, 30, 36, 255)
COIL = (242, 125, 82, 255)
CRUST = (217, 155, 78, 255)
SOOT = (36, 28, 24, 255)


def _poly(draw: ImageDraw.ImageDraw, pts, fill, outline=INK, width=4) -> None:
    draw.polygon(pts, fill=fill, outline=outline)
    if width > 1:
        draw.line(pts + [pts[0]], fill=outline, width=width)


def _rim(draw: ImageDraw.ImageDraw, pts) -> None:
    draw.line(pts, fill=AMBER, width=5)


def paint_chandelier(im: Image.Image, ox: int, oy: int, pose: str = "idle") -> dict:
    draw = ImageDraw.Draw(im)
    pitch = -14 if pose == "fire" else (8 if pose == "reload" else 0)
    # Thick dark-oak broom-handle stock with a rear notch grip.
    stock = [(ox + 28, oy + 156), (ox + 214, oy + 164), (ox + 222, oy + 214), (ox + 22, oy + 206)]
    _poly(draw, stock, OAK)
    _poly(draw, [(ox + 46, oy + 168), (ox + 196, oy + 174), (ox + 200, oy + 196), (ox + 42, oy + 190)], OAK_DK, OAK_DK, 1)
    _rim(draw, [(ox + 40, oy + 160), (ox + 200, oy + 168)])
    _poly(draw, [(ox + 18, oy + 176), (ox + 68, oy + 180), (ox + 62, oy + 236), (ox + 12, oy + 230)], OAK)
    _poly(draw, [(ox + 28, oy + 192), (ox + 54, oy + 194), (ox + 50, oy + 222), (ox + 24, oy + 220)], OAK_DK, OAK_DK, 1)
    # Wide sideways brass chandelier head.
    hy = oy + 92 + pitch
    head = [
        (ox + 168, hy + 52),
        (ox + 248, hy + 18),
        (ox + 348, hy + 10),
        (ox + 438, hy + 36),
        (ox + 452, hy + 92),
        (ox + 348, hy + 118),
        (ox + 236, hy + 112),
        (ox + 164, hy + 86),
    ]
    _poly(draw, head, BRASS)
    _poly(draw, [(ox + 196, hy + 48), (ox + 340, hy + 28), (ox + 420, hy + 52), (ox + 332, hy + 78), (ox + 210, hy + 74)], BRASS_LT, BRASS_DK, 2)
    _rim(draw, [(ox + 188, hy + 28), (ox + 348, hy + 14), (ox + 430, hy + 40)])
    # Three curved brass arms and stubby dripping candles.
    arms = [(-78, 22), (0, -10), (82, 20)]
    for i, (dx, dy) in enumerate(arms):
        ax = ox + 318 + dx
        ay = hy + 28 + dy
        _poly(draw, [(ax - 14, ay + 36), (ax + 14, ay + 36), (ax + 12, ay - 8), (ax - 12, ay - 8)], BRASS_DK)
        _poly(draw, [(ax - 12, ay - 8), (ax + 12, ay - 8), (ax + 10, ay - 58), (ax - 10, ay - 58)], WAX)
        flame_h = 20 if pose != "reload" else 26
        _poly(draw, [(ax, ay - 58 - flame_h), (ax + 14, ay - 54), (ax, ay - 46), (ax - 14, ay - 54)], FLAME if i != 1 else FLAME_DK)
        draw.ellipse((ax - 6, ay - 4, ax + 7, ay + 12), fill=WAX)
        draw.ellipse((ax - 4, ay + 10, ax + 5, ay + 22), fill=WAX)
    # Crystal prism seated on the brass tray so it never reads as a loose spark.
    swing = 8 if pose == "fire" else (-4 if pose == "reload" else 0)
    px = ox + 318 + swing
    py = hy + 96
    _poly(draw, [(px, py), (px + 16, py + 16), (px, py + 30), (px - 16, py + 16)], (210, 230, 245, 255))
    _rim(draw, [(px - 10, py + 16), (px + 12, py + 28)])
    if pose == "reload":
        _poly(draw, [(ox + 248, hy + 18), (ox + 392, hy - 8), (ox + 400, hy + 12), (ox + 256, hy + 38)], (196, 92, 48, 255))
        _poly(draw, [(ox + 368, hy - 16), (ox + 404, hy - 28), (ox + 412, hy - 8), (ox + 376, hy + 4)], FLAME)
    grip = (ox + 62, oy + 204)
    muzzle = (ox + 448, hy + 62)
    return {"grip": grip, "muzzle": muzzle}


def paint_phonograph(im: Image.Image, ox: int, oy: int, pose: str = "idle") -> dict:
    draw = ImageDraw.Draw(im)
    flare = 1.12 if pose == "fire" else 1.0
    crank = 28 if pose == "reload" else (18 if pose == "fire" else 0)
    # Chunky mahogany box.
    box = [(ox + 36, oy + 108), (ox + 236, oy + 100), (ox + 250, oy + 214), (ox + 28, oy + 222)]
    _poly(draw, box, MAHOGANY)
    _poly(draw, [(ox + 52, oy + 122), (ox + 220, oy + 116), (ox + 228, oy + 164), (ox + 48, oy + 170)], MAHOGANY_DK, MAHOGANY_DK, 1)
    _rim(draw, [(ox + 48, oy + 112), (ox + 228, oy + 104)])
    # Spinning vinyl on top.
    cx, cy, r = ox + 138, oy + 96, 54
    draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=VINYL, outline=INK, width=5)
    draw.ellipse((cx - 18, cy - 18, cx + 18, cy + 18), fill=LABEL, outline=INK, width=3)
    draw.arc((cx - 40, cy - 40, cx + 40, cy + 40), 200, 340, fill=CYAN, width=4)
    # Huge flared fluted brass horn.
    hx = ox + 236
    hy = oy + 58
    hw = int(196 * flare)
    hh = int(112 * flare)
    horn = [(hx, hy + 34), (hx + hw, hy - 10), (hx + hw + 10, hy + hh), (hx, hy + 86)]
    _poly(draw, horn, HORN)
    for i in range(5):
        x0 = hx + 16 + i * 34
        draw.line([(x0, hy + 24), (x0 + 12, hy + 92)], fill=BRASS_DK, width=3)
    _rim(draw, [(hx + 10, hy + 20), (hx + hw - 6, hy - 4)])
    # Underside brass rail and rear box handle.
    _poly(draw, [(ox + 62, oy + 214), (ox + 214, oy + 210), (ox + 214, oy + 236), (ox + 62, oy + 240)], BRASS)
    _poly(draw, [(ox + 16, oy + 142), (ox + 44, oy + 140), (ox + 42, oy + 206), (ox + 12, oy + 208)], BRASS_DK)
    # Crank.
    _poly(draw, [(ox + 236, oy + 164), (ox + 276, oy + 164 + crank), (ox + 276, oy + 186 + crank), (ox + 236, oy + 186)], STEEL)
    draw.ellipse((ox + 266, oy + 154 + crank, ox + 300, oy + 190 + crank), fill=STEEL, outline=INK, width=3)
    if pose == "reload":
        _poly(draw, [(ox + 318, oy + 78), (ox + 376, oy + 68), (ox + 382, oy + 118), (ox + 324, oy + 128)], VINYL)
        draw.ellipse((ox + 334, oy + 84, ox + 362, oy + 112), fill=LABEL)
    grip = (ox + 88, oy + 220)
    muzzle = (ox + 236 + hw, oy + 112)
    return {"grip": grip, "muzzle": muzzle}


def paint_toaster(im: Image.Image, ox: int, oy: int, pose: str = "idle") -> dict:
    draw = ImageDraw.Draw(im)
    lever_up = pose == "fire"
    lever_down = pose == "reload"
    # Wide cast-iron cube.
    body = [(ox + 58, oy + 62), (ox + 338, oy + 52), (ox + 356, oy + 206), (ox + 50, oy + 216)]
    _poly(draw, body, IRON)
    _rim(draw, [(ox + 74, oy + 62), (ox + 322, oy + 54)])
    # Gargoyle brow ridges and glowing eyes.
    _poly(draw, [(ox + 78, oy + 64), (ox + 148, oy + 18), (ox + 184, oy + 64)], IRON_DK)
    _poly(draw, [(ox + 236, oy + 58), (ox + 308, oy + 14), (ox + 344, oy + 58)], IRON_DK)
    draw.ellipse((ox + 118, oy + 84, ox + 154, oy + 118), fill=COIL, outline=INK, width=3)
    draw.ellipse((ox + 252, oy + 80, ox + 288, oy + 114), fill=COIL, outline=INK, width=3)
    # Two bread slots.
    _poly(draw, [(ox + 108, oy + 54), (ox + 168, oy + 50), (ox + 172, oy + 80), (ox + 104, oy + 84)], IRON_DK)
    _poly(draw, [(ox + 220, oy + 50), (ox + 282, oy + 46), (ox + 286, oy + 76), (ox + 216, oy + 80)], IRON_DK)
    if pose == "reload":
        _poly(draw, [(ox + 116, oy + 16), (ox + 164, oy + 12), (ox + 168, oy + 54), (ox + 112, oy + 58)], CRUST)
        _poly(draw, [(ox + 228, oy + 12), (ox + 278, oy + 8), (ox + 282, oy + 50), (ox + 224, oy + 54)], CRUST)
    # Front grille and coils.
    _poly(draw, [(ox + 108, oy + 122), (ox + 312, oy + 114), (ox + 318, oy + 188), (ox + 102, oy + 196)], IRON_DK)
    glow = COIL if pose != "idle" else (180, 78, 48, 255)
    for i in range(6):
        y = oy + 130 + i * 10
        draw.line([(ox + 120, y), (ox + 304, y - 4)], fill=glow, width=4)
    # Side lever.
    ly = oy + 78 if lever_up else (oy + 176 if lever_down else oy + 128)
    _poly(draw, [(ox + 338, ly), (ox + 404, ly - 10), (ox + 410, ly + 18), (ox + 344, ly + 28)], BRASS)
    draw.ellipse((ox + 392, ly - 18, ox + 430, ly + 20), fill=BRASS, outline=INK, width=3)
    # Bottom spade grip.
    _poly(draw, [(ox + 168, oy + 206), (ox + 226, oy + 202), (ox + 236, oy + 248), (ox + 158, oy + 250)], IRON_DK)
    grip = (ox + 196, oy + 232)
    muzzle = (ox + 408, oy + 128)
    return {"grip": grip, "muzzle": muzzle}


def _cell() -> Image.Image:
    return Image.new("RGBA", (512, 256), (0, 0, 0, 0))


def paint_icon(kind: str) -> Image.Image:
    from make_wacky_icons import paint_chandelier as icon_chandelier
    from make_wacky_icons import paint_phonograph as icon_phonograph
    from make_wacky_icons import paint_toaster as icon_toaster
    if kind == "chandelier":
        return icon_chandelier()
    if kind == "phonograph":
        return icon_phonograph()
    return icon_toaster()


def paint_fx(kind: str) -> Image.Image:
    frames = 6
    im = Image.new("RGBA", (256 * frames, 256), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    for i in range(frames):
        ox = i * 256
        cx, cy = ox + 128, 128
        if kind == "chandelier":
            if i < 2:
                r = 58 + i * 4
                draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=WAX, outline=INK, width=7)
                draw.polygon([(cx, cy - r + 10), (cx + 22, cy), (cx, cy + 20), (cx - 22, cy)], fill=FLAME)
                draw.ellipse((cx - 12, cy + r - 10, cx + 10, cy + r + 28), fill=WAX)
                draw.ellipse((cx - 6, cy + r + 22, cx + 6, cy + r + 40), fill=FLAME_DK)
            else:
                r = 34 + (i - 2) * 18
                draw.ellipse((cx - r, cy - r, cx + r, cy + r), outline=FLAME_DK, width=8)
                draw.ellipse((cx - r // 2, cy - r // 2, cx + r // 2, cy + r // 2), fill=FLAME)
        elif kind == "phonograph":
            if i < 2:
                r = 86
                draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=VINYL, outline=INK, width=7)
                draw.ellipse((cx - 26, cy - 26, cx + 26, cy + 26), fill=LABEL if i == 0 else CYAN, outline=INK, width=4)
                draw.arc((cx - 60, cy - 60, cx + 60, cy + 60), 210, 330, fill=CYAN, width=5)
            else:
                r = 36 + (i - 2) * 20
                draw.ellipse((cx - r, cy - r, cx + r, cy + r), outline=CYAN, width=8)
                draw.ellipse((cx - r + 18, cy - r + 18, cx + r - 18, cy + r - 18), outline=AMBER, width=5)
        else:
            if i < 2:
                w, h = 92, 68
                draw.rounded_rectangle((cx - w, cy - h, cx + w, cy + h), radius=12, fill=CRUST, outline=INK, width=7)
                draw.rectangle((cx - w + 12, cy - 10, cx + w - 12, cy + 10), fill=FLAME_DK)
                draw.polygon([(cx + 24, cy - h - 22), (cx + 42, cy - h + 6), (cx + 10, cy - h + 2)], fill=SOOT)
            else:
                r = 32 + (i - 2) * 20
                draw.ellipse((cx - r, cy - r, cx + r, cy + r), outline=COIL, width=8)
                draw.ellipse((cx - r // 2, cy - r // 2, cx + r // 2, cy + r // 2), fill=FLAME)
                for k in range(6):
                    ang = k * 1.047
                    px = cx + int(r * 0.7 * math.cos(ang))
                    py = cy + int(r * 0.7 * math.sin(ang))
                    draw.polygon([(px, py - 10), (px + 10, py), (px, py + 10), (px - 10, py)], fill=CRUST)
    return im


def paint_flash(kind: str) -> Image.Image:
    im = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    cx, cy = 70, 128
    if kind == "chandelier":
        for i, col in enumerate((FLAME, FLAME_DK, WAX, AMBER, FLAME)):
            ang = i * 1.256
            dx = int(42 * math.cos(ang))
            dy = int(32 * math.sin(ang))
            draw.polygon([(cx + dx, cy + dy - 18), (cx + dx + 22, cy + dy), (cx + dx, cy + dy + 18), (cx + dx - 22, cy + dy)], fill=col)
        draw.ellipse((cx + 18, cy + 18, cx + 52, cy + 46), fill=SOOT)
    elif kind == "phonograph":
        for r, col in ((32, CYAN), (56, AMBER), (82, CYAN)):
            draw.ellipse((cx - r, cy - r, cx + r + 48, cy + r), outline=col, width=7)
    else:
        draw.rectangle((cx - 36, cy - 42, cx + 64, cy + 42), fill=COIL, outline=INK, width=5)
        for i in range(6):
            draw.polygon([(cx - 8 + i * 14, cy - 32), (cx + 6 + i * 14, cy - 8), (cx - 16 + i * 14, cy - 6)], fill=CRUST)
    return im


def expand_sheet() -> Image.Image:
    src = Image.open(GUNS).convert("RGBA")
    if src.size == (2048, 1024):
        sheet = src
    else:
        sheet = Image.new("RGBA", (2048, 1024), (0, 0, 0, 0))
        sheet.paste(src, (0, 0))
    clear = Image.new("RGBA", (2048, 256), (0, 0, 0, 0))
    sheet.paste(clear, (0, 768))
    paint_chandelier(sheet, 0, 768, "idle")
    paint_phonograph(sheet, 512, 768, "idle")
    paint_toaster(sheet, 1024, 768, "idle")
    return sheet


HOLDS = ROOT / "assets" / "art" / "characters" / "holds"


def paint_poses() -> Image.Image:
    im = Image.new("RGBA", (1536, 512), (0, 0, 0, 0))
    paint_chandelier(im, 0, 0, "fire")
    paint_phonograph(im, 512, 0, "fire")
    paint_toaster(im, 1024, 0, "fire")
    paint_chandelier(im, 0, 256, "reload")
    paint_phonograph(im, 512, 256, "reload")
    paint_toaster(im, 1024, 256, "reload")
    return im


def main() -> None:
    WEAPONS.mkdir(parents=True, exist_ok=True)
    FX.mkdir(parents=True, exist_ok=True)
    sheet = expand_sheet()
    sheet.save(GUNS)
    print("guns", sheet.size)
    poses = paint_poses()
    poses.save(HOLDS / "wacky_poses.png")
    print("poses", poses.size)
    grips = {}
    idle = Image.new("RGBA", (512, 256), (0, 0, 0, 0))
    grips["chandelier"] = paint_chandelier(idle, 0, 0, "idle")
    idle = Image.new("RGBA", (512, 256), (0, 0, 0, 0))
    grips["phonograph"] = paint_phonograph(idle, 0, 0, "idle")
    idle = Image.new("RGBA", (512, 256), (0, 0, 0, 0))
    grips["toaster"] = paint_toaster(idle, 0, 0, "idle")
    for kind, name in (("chandelier", "chandelier"), ("phonograph", "phonograph"), ("toaster", "toaster")):
        paint_icon(kind).save(WEAPONS / f"{name}.png")
        paint_fx(kind).save(FX / f"fx_{name}.png")
        paint_flash(kind).save(FX / f"flash_{name}.png")
        print("painted", name, grips[kind])
    # Report cell bounds so hold grips can stay on the painted pixels.
    sheet = Image.open(GUNS).convert("RGBA")
    for name, x in (("chandelier", 0), ("phonograph", 512), ("toaster", 1024)):
        cell = sheet.crop((x, 768, x + 512, 1024))
        print(name, "bbox", cell.getbbox())


if __name__ == "__main__":
    main()
