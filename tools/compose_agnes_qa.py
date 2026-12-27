#!/usr/bin/env python3
"""Compose 1920x1080 Agnes QA contact sheets from capture poses."""
from __future__ import annotations

import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SRC = "/tmp/agnes_qa"
OUT = os.path.join(ROOT, "docs/screenshots")
BG = (27, 36, 48, 255)
INK = (245, 185, 81, 255)
WHITE = (236, 232, 224, 255)


def font(size: int):
    for path in (
        "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
    ):
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def crop_figure(path: str, size: tuple[int, int] = (360, 351)) -> Image.Image:
    im = Image.open(path).convert("RGBA")
    # Character stands near x=960, feet near y=780.
    crop = im.crop((760, 430, 1160, 820))
    return crop.resize(size, Image.NEAREST)


def sheet() -> None:
    canvas = Image.new("RGBA", (1920, 1080), BG)
    draw = ImageDraw.Draw(canvas)
    title = font(26)
    label = font(16)
    draw.text((32, 16), "Sister Agnes modular rig  ·  same-scale comparison with the original Goth Girl", fill=INK, font=title)
    compare = [
        ("goth_front_idle", "Goth Girl  front idle"),
        ("agnes_front_idle", "Sister Agnes  front idle"),
        ("goth_side_idle", "Goth Girl  side idle"),
        ("agnes_side_idle", "Sister Agnes  side idle"),
        ("goth_aim_right", "Goth Girl  aiming"),
        ("agnes_aim_right", "Sister Agnes  aiming"),
    ]
    for i, (key, caption) in enumerate(compare):
        fig = crop_figure(os.path.join(SRC, f"{key}.png"), (280, 273))
        x = 24 + i * 316
        canvas.paste(fig, (x, 52), fig)
        draw.text((x, 328), caption, fill=WHITE, font=label)
    top = [
        ("front_walk", "Agnes front walk"),
        ("side_walk", "Agnes side walk"),
        ("back_idle", "Agnes back idle"),
        ("back_walk", "Agnes back walk"),
        ("aim_down_right", "steep down-right"),
        ("aim_down_left", "down-left"),
    ]
    for i, (key, caption) in enumerate(top):
        fig = crop_figure(os.path.join(SRC, f"{key}.png"), (280, 273))
        x = 24 + i * 316
        canvas.paste(fig, (x, 360), fig)
        draw.text((x, 638), caption, fill=WHITE, font=label)
    aims = [
        ("aim_right", "Agnes horizontal right"),
        ("aim_up_back", "Agnes up-back"),
    ]
    for i, (key, caption) in enumerate(aims):
        fig = crop_figure(os.path.join(SRC, f"{key}.png"), (280, 273))
        x = 360 + i * 640
        canvas.paste(fig, (x, 680), fig)
        draw.text((x, 958), caption, fill=WHITE, font=label)
    draw.text((32, 1044), "Top row: Goth Girl and Sister Agnes at the same capture scale  ·  bare IK arms, nearest filter", fill=INK, font=label)
    canvas.save(os.path.join(OUT, "agnes_rig_sheet_qa.png"))


def rooftop_inset() -> None:
    path = os.path.join(OUT, "agnes_rooftop_ingame.png")
    im = Image.open(path).convert("RGBA")
    # Agnes stands on the upper balcony near the walk center.
    crop = im.crop((980, 8, 1240, 210))
    inset = crop.resize((520, 404), Image.NEAREST)
    canvas = im.copy()
    draw = ImageDraw.Draw(canvas)
    x, y = 1360, 640
    draw.rectangle((x - 8, y - 28, x + inset.width + 8, y + inset.height + 8), fill=(12, 16, 22, 230))
    canvas.paste(inset, (x, y))
    draw.text((x, y - 24), "Agnes close-up", fill=INK, font=font(18))
    canvas.save(path)


def weapons() -> None:
    canvas = Image.new("RGBA", (1920, 1080), BG)
    draw = ImageDraw.Draw(canvas)
    title = font(28)
    label = font(18)
    draw.text((40, 24), "Sister Agnes  ·  per-gun aim and reload", fill=INK, font=title)
    guns = [
        "starter_pistol", "revolver", "shotgun", "smg", "crossbow", "rifle", "blunderbuss",
        "tesla", "censer", "pumpkin", "organ", "chandelier", "phonograph", "toaster",
    ]
    for i, gun in enumerate(guns):
        col = i % 4
        row = i // 4
        x = 24 + col * 474
        y = 64 + row * 250
        aim = crop_figure(os.path.join(SRC, f"gun_{gun}_aim.png"), (220, 214))
        rel = crop_figure(os.path.join(SRC, f"gun_{gun}_reload.png"), (220, 214))
        canvas.paste(aim, (x, y), aim)
        canvas.paste(rel, (x + 228, y), rel)
        draw.text((x, y + 216), f"{gun} aim", fill=WHITE, font=label)
        draw.text((x + 228, y + 216), f"{gun} reload", fill=WHITE, font=label)
    canvas.save(os.path.join(OUT, "agnes_weapons_qa.png"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    sheet()
    weapons()
    rooftop_inset()
    print("composed", OUT)
