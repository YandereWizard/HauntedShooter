#!/usr/bin/env python3
"""Compose defender IK comparison and reload-drop QA sheets."""
from __future__ import annotations

import os
import shutil

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SRC = "/tmp/defenders_qa"
OUT = os.path.join(ROOT, "docs/screenshots")
ART = "/opt/cursor/artifacts"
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


def crop_figure(path: str, size: tuple[int, int] = (280, 273)) -> Image.Image:
    im = Image.open(path).convert("RGBA")
    crop = im.crop((760, 430, 1160, 820))
    return crop.resize(size, Image.NEAREST)


def sheet() -> None:
    canvas = Image.new("RGBA", (1920, 1080), BG)
    draw = ImageDraw.Draw(canvas)
    title = font(26)
    label = font(16)
    draw.text((32, 16), "Defender modular IK  ·  Goth Girl, Sister Agnes, Barnaby Wick at the same scale", fill=INK, font=title)
    compare = [
        ("goth_front_idle", "Goth Girl  front idle"),
        ("agnes_front_idle", "Sister Agnes  front idle"),
        ("barnaby_front_idle", "Barnaby Wick  front idle"),
        ("goth_side_idle", "Goth Girl  side idle"),
        ("agnes_side_idle", "Sister Agnes  side idle"),
        ("barnaby_side_idle", "Barnaby Wick  side idle"),
    ]
    for i, (key, caption) in enumerate(compare):
        fig = crop_figure(os.path.join(SRC, f"{key}.png"), (280, 273))
        x = 24 + i * 316
        canvas.paste(fig, (x, 52), fig)
        draw.text((x, 328), caption, fill=WHITE, font=label)
    aims = [
        ("goth_aim_right", "Goth Girl aiming"),
        ("agnes_aim_right", "Sister Agnes aiming"),
        ("barnaby_aim_right", "Barnaby Wick aiming"),
        ("barnaby_front_walk", "Barnaby front walk"),
        ("barnaby_side_walk", "Barnaby side walk"),
        ("barnaby_back_idle", "Barnaby back idle"),
    ]
    for i, (key, caption) in enumerate(aims):
        fig = crop_figure(os.path.join(SRC, f"{key}.png"), (280, 273))
        x = 24 + i * 316
        canvas.paste(fig, (x, 360), fig)
        draw.text((x, 638), caption, fill=WHITE, font=label)
    extra = [
        ("barnaby_aim_down_right", "Barnaby steep down-right"),
        ("barnaby_reload", "Barnaby pistol reload"),
        ("agnes_reload", "Sister Agnes pistol reload"),
    ]
    for i, (key, caption) in enumerate(extra):
        fig = crop_figure(os.path.join(SRC, f"{key}.png"), (280, 273))
        x = 200 + i * 520
        canvas.paste(fig, (x, 680), fig)
        draw.text((x, 958), caption, fill=WHITE, font=label)
    draw.text((32, 1044), "Sleeved Barnaby IK arms, downward elbows, nearest filter  ·  Goth Girl and Sister Agnes stay intact", fill=INK, font=label)
    path = os.path.join(OUT, "defenders_ik_sheet_qa.png")
    canvas.save(path)
    os.makedirs(ART, exist_ok=True)
    shutil.copy(path, os.path.join(ART, "defenders_ik_sheet_qa.png"))


def reload_sheet() -> None:
    canvas = Image.new("RGBA", (1920, 1080), BG)
    draw = ImageDraw.Draw(canvas)
    title = font(26)
    label = font(15)
    draw.text((32, 16), "Barnaby Wick  ·  per-gun aim and reload with falling mag / shell / spent props", fill=INK, font=title)
    guns = [
        "starter_pistol", "revolver", "shotgun", "smg", "crossbow", "rifle", "blunderbuss",
        "tesla", "censer", "pumpkin", "organ", "chandelier", "phonograph", "toaster",
    ]
    for i, gun in enumerate(guns):
        col = i % 4
        row = i // 4
        x = 24 + col * 474
        y = 56 + row * 250
        aim = crop_figure(os.path.join(SRC, f"gun_{gun}_aim.png"), (220, 214))
        rel = crop_figure(os.path.join(SRC, f"gun_{gun}_reload.png"), (220, 214))
        canvas.paste(aim, (x, y), aim)
        canvas.paste(rel, (x + 228, y), rel)
        draw.text((x, y + 216), f"{gun} aim", fill=WHITE, font=label)
        draw.text((x + 228, y + 216), f"{gun} reload", fill=WHITE, font=label)
    path = os.path.join(OUT, "defenders_reload_drops_qa.png")
    canvas.save(path)
    shutil.copy(path, os.path.join(ART, "defenders_reload_drops_qa.png"))


if __name__ == "__main__":
    sheet()
    reload_sheet()
    print("wrote defenders QA sheets")
