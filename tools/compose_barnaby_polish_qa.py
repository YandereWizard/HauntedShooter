#!/usr/bin/env python3
"""Compose Barnaby walk-frame and combat/reload QA contact sheets."""
from __future__ import annotations

import os
import shutil

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SRC = "/tmp/barnaby_polish"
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


def figure(path: str, box: tuple[int, int, int, int], size: tuple[int, int]) -> Image.Image:
    im = Image.open(path).convert("RGBA")
    return im.crop(box).resize(size, Image.NEAREST)


def save(canvas: Image.Image, name: str) -> None:
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(ART, exist_ok=True)
    dest = os.path.join(OUT, name)
    canvas.save(dest)
    shutil.copy2(dest, os.path.join(ART, name))
    print("wrote", dest)


def walk_sheet() -> None:
    canvas = Image.new("RGBA", (1920, 1080), BG)
    draw = ImageDraw.Draw(canvas)
    draw.text((28, 16), "Barnaby Wick  ·  walk cycle while holding the pistol", fill=INK, font=font(26))
    draw.text((28, 52), "Eight consecutive side-walk frames. Soles stay on the deck; the gun bobs with the stride.", fill=WHITE, font=font(16))
    body_box = (820, 470, 1140, 820)
    grip_box = (860, 500, 1140, 740)
    hand_box = (900, 520, 1140, 720)
    for i in range(8):
        fig = figure(f"{SRC}/walk_{i}.png", body_box, (228, 250))
        x = 24 + i * 236
        canvas.paste(fig, (x, 78), fig)
        draw.text((x + 8, 332), f"walk {i}", fill=WHITE, font=font(15))
        zoom = figure(f"{SRC}/walk_{i}.png", grip_box, (228, 200))
        canvas.paste(zoom, (x, 362), zoom)
        draw.text((x + 8, 566), f"wrists / elbows / grip  {i}", fill=WHITE, font=font(13))
        close = figure(f"{SRC}/walk_{i}.png", hand_box, (228, 210))
        canvas.paste(close, (x, 600), close)
        draw.text((x + 8, 816), f"grip close-up  {i}", fill=WHITE, font=font(13))
    draw.text((28, 1028), "Nearest filter. Downward elbows, planted shoulder sockets, wrists tracking the pistol grip.", fill=INK, font=font(16))
    save(canvas, "barnaby_walk_frames_qa.png")


def combat_sheet() -> None:
    canvas = Image.new("RGBA", (1920, 1080), BG)
    draw = ImageDraw.Draw(canvas)
    draw.text((28, 16), "Barnaby Wick  ·  aim angles, firing recoil, and reload drop", fill=INK, font=font(26))
    cells = [
        ("aim_right", "aim right"),
        ("aim_down", "aim down"),
        ("aim_up", "aim up"),
        ("aim_left", "aim left"),
        ("shoot_1", "recoil kick"),
        ("shoot_2", "recoil recover"),
        ("shoot_4", "recoil settle"),
        ("shoot_9", "ready again"),
        ("reload_0", "reload start"),
        ("reload_3", "mag drop"),
        ("reload_6", "reload belt"),
        ("reload_8", "seat mag"),
        ("reload_12", "rack"),
        ("reload_16", "reload end"),
        ("reload_drop", "falling mag"),
        ("walk_2", "walk passing"),
    ]
    box = (820, 470, 1140, 820)
    for i, (name, label) in enumerate(cells):
        path = f"{SRC}/{name}.png"
        if not os.path.exists(path):
            # pistol shoot clip is 10 frames, so the last recover frame is 9.
            continue
        fig = figure(path, box, (228, 250))
        col = i % 8
        row = i // 8
        x = 28 + col * 236
        y = 58 + row * 278
        canvas.paste(fig, (x, y), fig)
        draw.text((x + 8, y + 252), label, fill=WHITE, font=font(15))
    # zoom row for recoil and reload grip
    zooms = [
        ("shoot_1", "kick wrists"),
        ("shoot_9", "recovered wrists"),
        ("reload_3", "drop wrists"),
        ("reload_drop", "mag falling"),
        ("aim_down", "down aim elbows"),
        ("aim_up", "up aim elbows"),
        ("aim_left", "left aim wrists"),
        ("walk_5", "walk grip"),
    ]
    grip_box = (860, 500, 1140, 800)
    for i, (name, label) in enumerate(zooms):
        path = f"{SRC}/{name}.png"
        if not os.path.exists(path):
            continue
        zoom = figure(path, grip_box, (228, 244))
        x = 24 + i * 236
        canvas.paste(zoom, (x, 640), zoom)
        draw.text((x + 8, 890), label, fill=WHITE, font=font(13))
    draw.text((28, 1036), "Recoil kicks back along the barrel and recovers. Reload drops a falling magazine.", fill=INK, font=font(16))
    save(canvas, "barnaby_combat_reload_qa.png")


if __name__ == "__main__":
    walk_sheet()
    combat_sheet()
