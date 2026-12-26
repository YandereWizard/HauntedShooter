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


def crop_figure(path: str) -> Image.Image:
    im = Image.open(path).convert("RGBA")
    # Character stands near x=960, feet near y=780.
    crop = im.crop((760, 430, 1160, 820))
    return crop.resize((360, 351), Image.NEAREST)


def sheet() -> None:
    canvas = Image.new("RGBA", (1920, 1080), BG)
    draw = ImageDraw.Draw(canvas)
    title = font(28)
    label = font(18)
    draw.text((40, 24), "Sister Agnes modular rig  ·  idle / walk + IK aim", fill=INK, font=title)
    top = [
        ("front_idle", "front idle"),
        ("front_walk", "front walk"),
        ("side_idle", "side idle"),
        ("side_walk", "side walk"),
        ("back_idle", "back idle"),
        ("back_walk", "back walk"),
    ]
    for i, (key, caption) in enumerate(top):
        fig = crop_figure(os.path.join(SRC, f"{key}.png"))
        x = 30 + i * 315
        canvas.paste(fig, (x, 70), fig)
        draw.text((x, 428), caption, fill=WHITE, font=label)
    aims = [
        ("aim_down_right", "steep down-right"),
        ("aim_right", "horizontal right"),
        ("aim_down_left", "down-left"),
        ("aim_up_back", "up-back"),
    ]
    for i, (key, caption) in enumerate(aims):
        fig = crop_figure(os.path.join(SRC, f"{key}.png"))
        x = 80 + i * 460
        canvas.paste(fig, (x, 470), fig)
        draw.text((x, 830), caption, fill=WHITE, font=label)
    draw.text((40, 1020), "Bare IK arms at four aim angles  ·  nearest filter, deck-scale joints", fill=INK, font=label)
    canvas.save(os.path.join(OUT, "agnes_rig_sheet_qa.png"))


def weapons() -> None:
    canvas = Image.new("RGBA", (1920, 1080), BG)
    draw = ImageDraw.Draw(canvas)
    title = font(28)
    label = font(18)
    draw.text((40, 24), "Sister Agnes  ·  per-gun aim and reload", fill=INK, font=title)
    guns = ["starter_pistol", "shotgun", "crossbow", "rifle", "chandelier", "toaster"]
    for i, gun in enumerate(guns):
        col = i % 3
        row = i // 3
        x = 40 + col * 620
        y = 80 + row * 480
        aim = crop_figure(os.path.join(SRC, f"gun_{gun}_aim.png"))
        rel = crop_figure(os.path.join(SRC, f"gun_{gun}_reload.png"))
        canvas.paste(aim, (x, y), aim)
        canvas.paste(rel, (x + 280, y), rel)
        draw.text((x, y + 360), f"{gun} aim", fill=WHITE, font=label)
        draw.text((x + 280, y + 360), f"{gun} reload", fill=WHITE, font=label)
    canvas.save(os.path.join(OUT, "agnes_weapons_qa.png"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    sheet()
    weapons()
    print("composed", OUT)
