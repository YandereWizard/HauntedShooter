#!/usr/bin/env python3
"""Key the generated art onto transparency, bleed edges, and write game PNGs."""
import math
from pathlib import Path

from PIL import Image, ImageChops

SRC = Path("/opt/cursor/artifacts/assets")
ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets" / "art"

# source file, destination, max height, horizontal flip
JOBS = [
    ("mansion.jpg", ART / "mansion.png", 800, False),
    ("moon.jpg", ART / "moon.png", 512, False),
    ("tree_dead.jpg", ART / "tree_dead.png", 800, False),
    ("tree_pine.jpg", ART / "tree_pine.png", 800, False),
    ("player_walk_a.jpg", ART / "characters" / "player_walk_a.png", 512, False),
    ("player_walk_b-2.jpg", ART / "characters" / "player_walk_b.png", 512, False),
    ("player_shoot.jpg", ART / "characters" / "player_shoot.png", 512, False),
    ("zombie_walk_a.jpg", ART / "characters" / "zombie_walk_a.png", 512, False),
    ("zombie_walk_b.jpg", ART / "characters" / "zombie_walk_b.png", 512, False),
    ("zombie_attack.jpg", ART / "characters" / "zombie_attack.png", 512, False),
    ("heavy_walk_a.jpg", ART / "characters" / "heavy_walk_a.png", 512, False),
    ("heavy_walk_b.jpg", ART / "characters" / "heavy_walk_b.png", 512, False),
    ("heavy_attack-2.jpg", ART / "characters" / "heavy_attack.png", 512, False),
    ("skeleton_back_walk.jpg", ART / "characters" / "skeleton_walk_a.png", 512, False),
    ("skeleton_back_walk.jpg", ART / "characters" / "skeleton_walk_b.png", 512, True),
    ("skeleton_attack.jpg", ART / "characters" / "skeleton_attack.png", 512, False),
]


def key_image(src: Path, tolerance: float = 88.0) -> Image.Image:
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    px = im.load()
    samples = [px[x, y] for x, y in ((2, 2), (w - 3, 2), (2, h - 3), (w - 4, h - 4), (w // 2, 2))]
    kr = sum(p[0] for p in samples) / len(samples)
    kg = sum(p[1] for p in samples) / len(samples)
    kb = sum(p[2] for p in samples) / len(samples)
    soft = tolerance * 0.42
    changed = 0
    for y in range(h):
        for x in range(w):
            r, g, b, _a = px[x, y]
            d = math.sqrt((r - kr) ** 2 + (g - kg) ** 2 + (b - kb) ** 2)
            if d <= tolerance:
                px[x, y] = (0, 0, 0, 0)
                changed += 1
            elif d <= tolerance + soft:
                t = (d - tolerance) / soft
                pull = 1.0 - t
                neutral = min(r, g, b)
                rr = int(r + (neutral - r) * pull * 0.7)
                gg = int(g + (neutral - g) * pull * 0.15)
                bb = int(b + (neutral - b) * pull * 0.7)
                px[x, y] = (rr, gg, bb, int(255 * t))
    del px
    bbox = im.getchannel("A").getbbox()
    if bbox is None:
        raise SystemExit(f"empty image {src}")
    cropped = im.crop(bbox)
    _bleed(cropped, passes=4)
    return cropped


def _bleed(im: Image.Image, passes: int) -> None:
    """Copy opaque RGB into transparent neighbors so linear filtering stays clean."""
    w, h = im.size
    px = im.load()
    for _ in range(passes):
        updates = []
        for y in range(h):
            for x in range(w):
                if px[x, y][3] != 0:
                    continue
                r = g = b = n = 0
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    xx, yy = x + dx, y + dy
                    if 0 <= xx < w and 0 <= yy < h and px[xx, yy][3] > 20:
                        pr, pg, pb, _pa = px[xx, yy]
                        r += pr
                        g += pg
                        b += pb
                        n += 1
                if n:
                    updates.append((x, y, r // n, g // n, b // n))
        for x, y, r, g, b in updates:
            px[x, y] = (r, g, b, 0)


def _unpremultiply(channel: Image.Image, alpha: Image.Image) -> Image.Image:
    src = channel.load()
    al = alpha.load()
    out = channel.copy()
    dst = out.load()
    w, h = channel.size
    for y in range(h):
        for x in range(w):
            av = al[x, y]
            dst[x, y] = 0 if av == 0 else min(255, int(src[x, y] * 255 / av))
    return out


def _resize(im: Image.Image, size: tuple[int, int]) -> Image.Image:
    r, g, b, a = im.split()
    pre = Image.merge("RGBA", (ImageChops.multiply(r, a), ImageChops.multiply(g, a), ImageChops.multiply(b, a), a))
    pre = pre.resize(size, Image.Resampling.LANCZOS)
    r, g, b, a = pre.split()
    return Image.merge("RGBA", (_unpremultiply(r, a), _unpremultiply(g, a), _unpremultiply(b, a), a))


def fit(im: Image.Image, max_h: int) -> Image.Image:
    if im.height > max_h:
        width = max(1, int(round(im.width * (max_h / im.height))))
        im = _resize(im, (width, max_h))
    bbox = im.getchannel("A").getbbox()
    if bbox is None:
        raise SystemExit("resize removed the sprite")
    im = im.crop(bbox)
    # One pixel of bled padding so linear filtering does not darken the outline.
    padded = Image.new("RGBA", (im.width + 2, im.height + 2), (0, 0, 0, 0))
    padded.paste(im, (1, 1), im)
    _bleed(padded, passes=1)
    return padded


def main() -> None:
    for src_name, dest, max_h, flip in JOBS:
        image = key_image(SRC / src_name)
        image = fit(image, max_h)
        if flip:
            image = image.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        dest.parent.mkdir(parents=True, exist_ok=True)
        image.save(dest, "PNG", optimize=True)
        print(f"{src_name} -> {dest.relative_to(ROOT)} {image.size}{' flip' if flip else ''}")
    moon = Image.open(ART / "moon.png").convert("RGBA")
    icon_bg = Image.new("RGBA", (128, 128), (12, 16, 36, 255))
    moon.thumbnail((112, 112), Image.Resampling.LANCZOS)
    icon_bg.alpha_composite(moon, ((128 - moon.width) // 2, (128 - moon.height) // 2))
    icon_bg.convert("RGB").save(ROOT / "icon.png", "PNG")
    print("icon.png")


if __name__ == "__main__":
    main()
