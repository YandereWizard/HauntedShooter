#!/usr/bin/env python3
"""Paint square Armory / Estate Ledger icons for the three wacky guns.

Hard-edged faceted cartoon-comic badges. Ink silhouette, #F5B951 amber rim-light.
These replace the hold-cell crops so the guns stay readable on shop cards.
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
WEAPONS = ROOT / "assets" / "art" / "weapons"

INK = (22, 14, 10, 255)
AMBER = (245, 185, 81, 255)
AMBER_DK = (196, 132, 42, 255)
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
NIGHT = (28, 22, 34, 255)
NIGHT_LT = (48, 36, 52, 255)
PAPER = (246, 231, 200, 255)


def _poly(draw: ImageDraw.ImageDraw, pts, fill, outline=INK, width=5) -> None:
    draw.polygon(pts, fill=fill, outline=outline)
    if width > 1:
        draw.line(pts + [pts[0]], fill=outline, width=width)


def _rim(draw: ImageDraw.ImageDraw, pts, width=6) -> None:
    draw.line(pts, fill=AMBER, width=width)


def _badge() -> tuple[Image.Image, ImageDraw.ImageDraw]:
    im = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    # Faceted octagon plaque so the icon reads as a comic card, not a photo crop.
    plaque = [
        (48, 12), (208, 12), (244, 48), (244, 208),
        (208, 244), (48, 244), (12, 208), (12, 48),
    ]
    _poly(draw, plaque, NIGHT, INK, 7)
    inner = [
        (56, 24), (200, 24), (232, 56), (232, 200),
        (200, 232), (56, 232), (24, 200), (24, 56),
    ]
    _poly(draw, inner, NIGHT_LT, INK, 3)
    _rim(draw, [(56, 24), (200, 24), (232, 56)], 7)
    draw.polygon([(28, 70), (46, 52), (52, 78)], fill=AMBER)
    return im, draw


def paint_chandelier() -> Image.Image:
    im, draw = _badge()
    # Oak stock under a sideways brass chandelier.
    _poly(draw, [(46, 168), (168, 176), (174, 214), (42, 208)], OAK)
    _poly(draw, [(58, 180), (154, 186), (156, 200), (56, 196)], OAK_DK, OAK_DK, 1)
    _rim(draw, [(54, 172), (160, 180)], 5)
    _poly(draw, [(38, 176), (72, 180), (68, 226), (34, 222)], OAK)
    head = [(78, 118), (128, 78), (196, 70), (226, 102), (214, 146), (128, 158), (76, 142)]
    _poly(draw, head, BRASS)
    _poly(draw, [(104, 108), (168, 86), (206, 108), (160, 128), (108, 124)], BRASS_LT, BRASS_DK, 2)
    _rim(draw, [(128, 80), (196, 72), (222, 100)], 6)
    for i, (dx, dy) in enumerate(((-42, 10), (0, -8), (44, 8))):
        ax, ay = 150 + dx, 96 + dy
        _poly(draw, [(ax - 10, ay + 28), (ax + 10, ay + 28), (ax + 8, ay - 4), (ax - 8, ay - 4)], BRASS_DK)
        _poly(draw, [(ax - 8, ay - 4), (ax + 8, ay - 4), (ax + 7, ay - 42), (ax - 7, ay - 42)], WAX)
        flame = FLAME if i != 1 else FLAME_DK
        _poly(draw, [(ax, ay - 62), (ax + 11, ay - 44), (ax, ay - 36), (ax - 11, ay - 44)], flame)
        draw.ellipse((ax - 5, ay + 22, ax + 6, ay + 36), fill=WAX, outline=INK, width=2)
    _poly(draw, [(148, 150), (164, 166), (148, 182), (132, 166)], (210, 230, 245, 255))
    _rim(draw, [(136, 166), (160, 178)], 4)
    return im


def paint_phonograph() -> Image.Image:
    im, draw = _badge()
    _poly(draw, [(40, 118), (150, 110), (160, 198), (34, 206)], MAHOGANY)
    _poly(draw, [(54, 130), (140, 124), (146, 164), (50, 170)], MAHOGANY_DK, MAHOGANY_DK, 1)
    _rim(draw, [(50, 122), (146, 114)], 5)
    cx, cy, r = 96, 108, 40
    draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=VINYL, outline=INK, width=5)
    draw.ellipse((cx - 14, cy - 14, cx + 14, cy + 14), fill=LABEL, outline=INK, width=3)
    draw.arc((cx - 28, cy - 28, cx + 28, cy + 28), 200, 340, fill=CYAN, width=4)
    horn = [(148, 86), (226, 48), (236, 148), (148, 132)]
    _poly(draw, horn, HORN)
    for i in range(4):
        x0 = 160 + i * 16
        draw.line([(x0, 82), (x0 + 8, 138)], fill=BRASS_DK, width=3)
    _rim(draw, [(156, 80), (222, 52)], 6)
    _poly(draw, [(58, 196), (142, 192), (142, 216), (58, 220)], BRASS)
    _poly(draw, [(28, 140), (48, 138), (46, 188), (24, 190)], BRASS_DK)
    _poly(draw, [(150, 156), (184, 168), (184, 186), (150, 176)], STEEL)
    draw.ellipse((174, 154, 206, 186), fill=STEEL, outline=INK, width=3)
    return im


def paint_toaster() -> Image.Image:
    im, draw = _badge()
    body = [(48, 78), (196, 70), (208, 196), (42, 204)]
    _poly(draw, body, IRON)
    _rim(draw, [(62, 80), (186, 72)], 6)
    _poly(draw, [(58, 80), (104, 36), (132, 80)], IRON_DK)
    _poly(draw, [(148, 76), (198, 32), (220, 76)], IRON_DK)
    draw.ellipse((86, 92, 118, 122), fill=COIL, outline=INK, width=3)
    draw.ellipse((150, 90, 182, 120), fill=COIL, outline=INK, width=3)
    _poly(draw, [(78, 70), (118, 66), (122, 92), (74, 96)], IRON_DK)
    _poly(draw, [(146, 68), (188, 64), (192, 90), (142, 94)], IRON_DK)
    _poly(draw, [(78, 128), (186, 122), (190, 180), (74, 186)], IRON_DK)
    for i in range(5):
        y = 136 + i * 9
        draw.line([(90, y), (176, y - 3)], fill=COIL, width=4)
    _poly(draw, [(196, 118), (236, 110), (240, 136), (200, 144)], BRASS)
    draw.ellipse((224, 100, 252, 130), fill=BRASS, outline=INK, width=3)
    _rim(draw, [(200, 114), (234, 108)], 4)
    _poly(draw, [(108, 196), (150, 192), (156, 228), (102, 230)], IRON_DK)
    _poly(draw, [(86, 48), (112, 28), (118, 62), (90, 66)], CRUST)
    return im


def main() -> None:
    WEAPONS.mkdir(parents=True, exist_ok=True)
    painted = {
        "chandelier": paint_chandelier(),
        "phonograph": paint_phonograph(),
        "toaster": paint_toaster(),
    }
    for name, im in painted.items():
        path = WEAPONS / f"{name}.png"
        im.save(path)
        amber = 0
        px = im.load()
        for y in range(im.size[1]):
            for x in range(im.size[0]):
                if px[x, y][:3] == AMBER[:3] and px[x, y][3] > 200:
                    amber += 1
        print(name, im.size, "amber", amber, "bbox", im.getbbox())


if __name__ == "__main__":
    main()
