#!/usr/bin/env python3
"""Paint the Cuckoo Clock Cannon and Haunted Vacuum.

Hard-edged faceted cartoon guns. The last guns.png cell holds the cuckoo;
the vacuum lives on guns_extra.png so the 2048x1024 hold sheet stays valid.
"""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
GUNS = ROOT / "assets" / "art" / "characters" / "holds" / "guns.png"
EXTRA = ROOT / "assets" / "art" / "characters" / "holds" / "guns_extra.png"
POSES = ROOT / "assets" / "art" / "characters" / "holds" / "wacky_poses.png"
WEAPONS = ROOT / "assets" / "art" / "weapons"
FX = ROOT / "assets" / "art" / "fx"
AGNES = ROOT / "assets" / "art" / "characters" / "agnes" / "weapons"

INK = (22, 14, 10, 255)
AMBER = (245, 185, 81, 255)
BRASS = (200, 155, 84, 255)
BRASS_DK = (138, 98, 42, 255)
BRASS_LT = (226, 188, 112, 255)
OAK = (74, 46, 32, 255)
OAK_DK = (42, 24, 16, 255)
CREAM = (239, 230, 210, 255)
FLAME = (255, 223, 110, 255)
MAHOGANY = (90, 36, 38, 255)
MAHOGANY_DK = (52, 18, 22, 255)
STEEL = (183, 188, 196, 255)
IRON = (48, 50, 59, 255)
IRON_DK = (28, 30, 36, 255)
GHOST = (168, 214, 196, 255)
GHOST_DK = (72, 128, 118, 255)
VIOLET = (142, 92, 196, 255)
NIGHT = (28, 22, 34, 255)
NIGHT_LT = (48, 36, 52, 255)
COPPER = (184, 108, 62, 255)


def _poly(draw: ImageDraw.ImageDraw, pts, fill, outline=INK, width=4) -> None:
    draw.polygon(pts, fill=fill, outline=outline)
    if width > 1:
        draw.line(pts + [pts[0]], fill=outline, width=width)


def _rim(draw: ImageDraw.ImageDraw, pts, width=5) -> None:
    draw.line(pts, fill=AMBER, width=width)


def paint_cuckoo(im: Image.Image, ox: int, oy: int, pose: str = "idle") -> dict:
    draw = ImageDraw.Draw(im)
    kick = -10 if pose == "fire" else (6 if pose == "reload" else 0)
    # Oak clock-case stock.
    stock = [(ox + 22, oy + 148), (ox + 210, oy + 156), (ox + 218, oy + 214), (ox + 16, oy + 206)]
    _poly(draw, stock, OAK)
    _poly(draw, [(ox + 44, oy + 162), (ox + 188, oy + 168), (ox + 192, oy + 196), (ox + 40, oy + 190)], OAK_DK, OAK_DK, 1)
    _rim(draw, [(ox + 36, oy + 152), (ox + 198, oy + 160)])
    _poly(draw, [(ox + 14, oy + 170), (ox + 62, oy + 174), (ox + 56, oy + 234), (ox + 8, oy + 228)], OAK)
    # Clock house.
    hy = oy + 58 + kick
    house = [
        (ox + 168, hy + 28),
        (ox + 248, hy + 4),
        (ox + 338, hy + 10),
        (ox + 392, hy + 48),
        (ox + 386, hy + 118),
        (ox + 248, hy + 132),
        (ox + 162, hy + 108),
    ]
    _poly(draw, house, MAHOGANY)
    _poly(draw, [(ox + 196, hy + 36), (ox + 330, hy + 28), (ox + 360, hy + 62), (ox + 318, hy + 96), (ox + 204, hy + 92)], MAHOGANY_DK, MAHOGANY_DK, 1)
    _rim(draw, [(ox + 188, hy + 18), (ox + 330, hy + 12), (ox + 384, hy + 50)])
    # Clock face and hands.
    cx, cy, r = ox + 268, hy + 68, 34
    draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=CREAM, outline=INK, width=4)
    draw.ellipse((cx - 8, cy - 8, cx + 8, cy + 8), fill=BRASS, outline=INK, width=2)
    draw.line((cx, cy, cx + 4, cy - 22), fill=INK, width=3)
    draw.line((cx, cy, cx + 18, cy + 8), fill=BRASS_DK, width=3)
    # Cuckoo door and bird beak barrel.
    door_open = 18 if pose == "fire" else 0
    _poly(draw, [(ox + 318, hy + 46), (ox + 352, hy + 42), (ox + 356, hy + 86), (ox + 320, hy + 90)], OAK)
    _poly(draw, [(ox + 348 + door_open, hy + 52), (ox + 392 + door_open, hy + 48), (ox + 398 + door_open, hy + 78), (ox + 350 + door_open, hy + 84)], BRASS)
    _poly(draw, [(ox + 392 + door_open, hy + 56), (ox + 448 + door_open, hy + 62), (ox + 392 + door_open, hy + 74)], AMBER)
    # Hanging pinecone weight.
    wx = ox + 86
    draw.line((wx, oy + 206, wx, oy + 236), fill=BRASS_DK, width=3)
    _poly(draw, [(wx - 12, oy + 232), (wx + 12, oy + 232), (wx + 8, oy + 252), (wx - 8, oy + 252)], COPPER)
    # Exposed gear on the case.
    gx, gy, gr = ox + 214, hy + 96, 16
    draw.ellipse((gx - gr, gy - gr, gx + gr, gy + gr), fill=BRASS, outline=INK, width=3)
    for i in range(8):
        ang = i * math.tau / 8.0
        draw.rectangle((gx + int(math.cos(ang) * 14) - 3, gy + int(math.sin(ang) * 14) - 3,
                        gx + int(math.cos(ang) * 14) + 3, gy + int(math.sin(ang) * 14) + 3), fill=BRASS_LT)
    muzzle = [448 + door_open, 120 + kick]
    grip = [78.0, 198.0]
    grip2 = [188.0, 168.0]
    return {"grip": grip, "muzzle": muzzle, "grip2": grip2}


def paint_vacuum(im: Image.Image, ox: int, oy: int, pose: str = "idle") -> dict:
    draw = ImageDraw.Draw(im)
    kick = -8 if pose == "fire" else (5 if pose == "reload" else 0)
    # Iron canister body.
    body = [(ox + 36, oy + 118 + kick), (ox + 248, oy + 108 + kick), (ox + 262, oy + 188 + kick), (ox + 42, oy + 198 + kick)]
    _poly(draw, body, IRON)
    _poly(draw, [(ox + 58, oy + 130 + kick), (ox + 228, oy + 124 + kick), (ox + 234, oy + 168 + kick), (ox + 62, oy + 174 + kick)], IRON_DK, IRON_DK, 1)
    _rim(draw, [(ox + 48, oy + 122 + kick), (ox + 240, oy + 112 + kick)])
    # Ghost swirl window.
    draw.ellipse((ox + 96, oy + 128 + kick, ox + 176, oy + 176 + kick), fill=GHOST_DK, outline=INK, width=3)
    draw.arc((ox + 108, oy + 136 + kick, ox + 164, oy + 168 + kick), 200, 40, fill=GHOST, width=4)
    draw.ellipse((ox + 128, oy + 146 + kick, ox + 142, oy + 158 + kick), fill=CREAM)
    # Hose and wide haunted nozzle.
    _poly(draw, [(ox + 248, oy + 128 + kick), (ox + 318, oy + 118 + kick), (ox + 326, oy + 168 + kick), (ox + 252, oy + 176 + kick)], STEEL)
    nozzle = [
        (ox + 318, oy + 96 + kick),
        (ox + 438, oy + 78 + kick),
        (ox + 456, oy + 128 + kick),
        (ox + 438, oy + 176 + kick),
        (ox + 318, oy + 168 + kick),
    ]
    _poly(draw, nozzle, GHOST)
    _poly(draw, [(ox + 338, oy + 112 + kick), (ox + 424, oy + 100 + kick), (ox + 432, oy + 128 + kick), (ox + 424, oy + 154 + kick), (ox + 338, oy + 148 + kick)], GHOST_DK, GHOST_DK, 1)
    _rim(draw, [(ox + 330, oy + 100 + kick), (ox + 436, oy + 82 + kick)])
    # Grip and rear handle.
    _poly(draw, [(ox + 28, oy + 168), (ox + 78, oy + 172), (ox + 72, oy + 232), (ox + 22, oy + 226)], OAK)
    _poly(draw, [(ox + 168, oy + 188 + kick), (ox + 214, oy + 186 + kick), (ox + 210, oy + 228), (ox + 164, oy + 230)], OAK)
    # Poltergeist ribbon.
    draw.arc((ox + 400, oy + 70 + kick, ox + 478, oy + 150 + kick), 250, 80, fill=VIOLET, width=5)
    return {"grip": [64.0, 196.0], "muzzle": [448.0, 126.0 + kick], "grip2": [196.0, 176.0]}


def _badge() -> tuple[Image.Image, ImageDraw.ImageDraw]:
    im = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    plaque = [(48, 12), (208, 12), (244, 48), (244, 208), (208, 244), (48, 244), (12, 208), (12, 48)]
    _poly(draw, plaque, NIGHT, INK, 7)
    inner = [(56, 24), (200, 24), (232, 56), (232, 200), (200, 232), (56, 232), (24, 200), (24, 56)]
    _poly(draw, inner, NIGHT_LT, INK, 3)
    _rim(draw, [(56, 24), (200, 24), (232, 56)], 7)
    draw.polygon([(28, 70), (46, 52), (52, 78)], fill=AMBER)
    return im, draw


def paint_cuckoo_icon() -> Image.Image:
    im, draw = _badge()
    _poly(draw, [(42, 168), (150, 176), (156, 214), (38, 208)], OAK)
    house = [(78, 78), (128, 48), (196, 56), (222, 96), (210, 156), (128, 168), (74, 142)]
    _poly(draw, house, MAHOGANY)
    _rim(draw, [(128, 50), (196, 58), (220, 96)], 6)
    draw.ellipse((112, 86, 176, 150), fill=CREAM, outline=INK, width=4)
    draw.line((144, 118, 144, 96), fill=INK, width=3)
    draw.line((144, 118, 162, 128), fill=BRASS_DK, width=3)
    _poly(draw, [(176, 92), (214, 88), (220, 124), (178, 128)], BRASS)
    _poly(draw, [(214, 96), (238, 108), (214, 118)], AMBER)
    draw.ellipse((96, 148, 124, 176), fill=BRASS, outline=INK, width=3)
    return im


def paint_vacuum_icon() -> Image.Image:
    im, draw = _badge()
    _poly(draw, [(40, 118), (150, 108), (160, 176), (46, 186)], IRON)
    _rim(draw, [(48, 122), (148, 112)], 5)
    draw.ellipse((72, 124, 128, 168), fill=GHOST_DK, outline=INK, width=3)
    draw.arc((82, 132, 118, 160), 200, 30, fill=GHOST, width=4)
    _poly(draw, [(148, 96), (222, 78), (236, 128), (222, 176), (148, 162)], GHOST)
    _rim(draw, [(156, 100), (220, 82)], 5)
    draw.arc((198, 70, 246, 150), 250, 80, fill=VIOLET, width=5)
    _poly(draw, [(36, 168), (72, 172), (68, 220), (32, 214)], OAK)
    return im


def paint_fx(kind: str) -> Image.Image:
    im = Image.new("RGBA", (256 * 6, 256), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    for i in range(6):
        cx, cy = i * 256 + 128, 128
        if kind == "cuckoo":
            if i < 2:
                r = 54
                draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=BRASS, outline=INK, width=7)
                draw.ellipse((cx - 16, cy - 16, cx + 16, cy + 16), fill=BRASS_LT, outline=INK, width=3)
                for k in range(8):
                    ang = k * math.tau / 8.0 + i * 0.3
                    px = cx + int(math.cos(ang) * 48)
                    py = cy + int(math.sin(ang) * 48)
                    draw.rectangle((px - 8, py - 8, px + 8, py + 8), fill=BRASS_DK, outline=INK)
            else:
                r = 28 + (i - 2) * 16
                draw.ellipse((cx - r, cy - r, cx + r, cy + r), outline=AMBER, width=8)
                draw.ellipse((cx - r // 2, cy - r // 2, cx + r // 2, cy + r // 2), outline=FLAME, width=5)
        else:
            if i < 2:
                draw.ellipse((cx - 70, cy - 48, cx + 70, cy + 48), fill=GHOST, outline=INK, width=7)
                draw.arc((cx - 40, cy - 28, cx + 40, cy + 28), 200, 40, fill=VIOLET, width=6)
            else:
                r = 30 + (i - 2) * 16
                draw.ellipse((cx - r, cy - r, cx + r, cy + r), outline=GHOST, width=8)
                draw.ellipse((cx - r // 2, cy - r // 2, cx + r // 2, cy + r // 2), outline=VIOLET, width=5)
    return im


def paint_flash(kind: str) -> Image.Image:
    im = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    cx, cy = 70, 128
    if kind == "cuckoo":
        for i, col in enumerate((FLAME, AMBER, CREAM, BRASS, FLAME)):
            ang = i * 1.256
            dx = int(40 * math.cos(ang))
            dy = int(28 * math.sin(ang))
            draw.polygon([(cx + dx, cy + dy - 16), (cx + dx + 20, cy + dy), (cx + dx, cy + dy + 16), (cx + dx - 20, cy + dy)], fill=col)
        draw.ellipse((cx + 22, cy - 10, cx + 58, cy + 18), fill=BRASS_LT)
    else:
        for r, col in ((28, GHOST), (52, VIOLET), (78, GHOST_DK)):
            draw.ellipse((cx - r, cy - r, cx + r + 56, cy + r), outline=col, width=7)
        draw.polygon([(cx + 20, cy - 18), (cx + 86, cy), (cx + 20, cy + 18)], fill=GHOST)
    return im


def paint_agnes_sheet(kind: str) -> Image.Image:
    im = Image.new("RGBA", (4608, 768), (0, 0, 0, 0))
    painter = paint_cuckoo if kind == "cuckoo" else paint_vacuum
    # Aim: 8 frames, shoot: 10, reload: 18. Guns fill the 256 cell so they
    # stay readable beside the 112px defender after the rig fit.
    rows = [("idle", 8, 0), ("fire", 10, 1), ("reload", 18, 2)]
    for pose, count, row in rows:
        for i in range(count):
            cell = Image.new("RGBA", (512, 256), (0, 0, 0, 0))
            painter(cell, 0, 0, pose if not (pose == "fire" and i > 2) else "idle")
            fitted = cell.resize((256, 128), Image.Resampling.NEAREST)
            im.paste(fitted, (i * 256, row * 256 + 64), fitted)
    return im


def expand_poses(existing: Image.Image) -> Image.Image:
    sheet = Image.new("RGBA", (2560, 512), (0, 0, 0, 0))
    sheet.paste(existing, (0, 0))
    paint_cuckoo(sheet, 1536, 0, "fire")
    paint_vacuum(sheet, 2048, 0, "fire")
    paint_cuckoo(sheet, 1536, 256, "reload")
    paint_vacuum(sheet, 2048, 256, "reload")
    return sheet


def main() -> None:
    WEAPONS.mkdir(parents=True, exist_ok=True)
    FX.mkdir(parents=True, exist_ok=True)
    AGNES.mkdir(parents=True, exist_ok=True)
    guns = Image.open(GUNS).convert("RGBA")
    if guns.size != (2048, 1024):
        raise SystemExit("guns.png must stay 2048x1024")
    clear = Image.new("RGBA", (512, 256), (0, 0, 0, 0))
    guns.paste(clear, (1536, 768))
    grips = paint_cuckoo(guns, 1536, 768, "idle")
    guns.save(GUNS)
    extra = Image.new("RGBA", (512, 256), (0, 0, 0, 0))
    vac = paint_vacuum(extra, 0, 0, "idle")
    extra.save(EXTRA)
    poses = Image.open(POSES).convert("RGBA")
    expand_poses(poses if poses.size[0] >= 1536 else poses).save(POSES)
    paint_cuckoo_icon().save(WEAPONS / "cuckoo.png")
    paint_vacuum_icon().save(WEAPONS / "vacuum.png")
    paint_fx("cuckoo").save(FX / "fx_cuckoo.png")
    paint_fx("vacuum").save(FX / "fx_vacuum.png")
    paint_flash("cuckoo").save(FX / "flash_cuckoo.png")
    paint_flash("vacuum").save(FX / "flash_vacuum.png")
    paint_agnes_sheet("cuckoo").save(AGNES / "cuckoo.png")
    paint_agnes_sheet("vacuum").save(AGNES / "vacuum.png")
    print("cuckoo grips", grips)
    print("vacuum grips", vac)
    print("painted late wacky guns")


if __name__ == "__main__":
    main()
