#!/usr/bin/env python3
"""Remove the flat key-color background from generated art and crop to content."""
import math
import sys
from PIL import Image


def key_and_crop(src: str, dst: str, tolerance: float = 86.0) -> None:
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    px = im.load()
    samples = []
    for x, y in ((3, 3), (w - 4, 3), (3, h - 4), (w - 4, h - 4), (w // 2, 3), (3, h // 2)):
        samples.append(px[x, y])
    kr = sum(p[0] for p in samples) / len(samples)
    kg = sum(p[1] for p in samples) / len(samples)
    kb = sum(p[2] for p in samples) / len(samples)

    def dist(r, g, b) -> float:
        return math.sqrt((r - kr) ** 2 + (g - kg) ** 2 + (b - kb) ** 2)

    soft = tolerance * 0.45
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            d = dist(r, g, b)
            if d <= tolerance:
                px[x, y] = (r, g, b, 0)
            elif d <= tolerance + soft:
                t = (d - tolerance) / soft
                # Pull the key hue out of the fringe so edges are not pink.
                pull = 1.0 - t
                rr = int(r + (min(r, g, b) - r) * pull * 0.65)
                gg = int(g + (min(r, g, b) - g) * pull * 0.15)
                bb = int(b + (min(r, g, b) - b) * pull * 0.65)
                px[x, y] = (rr, gg, bb, int(255 * t))

    bbox = im.getbbox()
    if bbox is None:
        raise SystemExit(f"no opaque pixels: {src}")
    cropped = im.crop(bbox)
    cropped.save(dst, "PNG")
    print(f"{src} key=({kr:.0f},{kg:.0f},{kb:.0f}) {w}x{h} -> {cropped.size} bbox={bbox}")


def main() -> None:
    if len(sys.argv) < 3 or len(sys.argv) % 2 != 1:
        raise SystemExit("usage: chroma_key.py src dst [src dst ...]")
    args = sys.argv[1:]
    for i in range(0, len(args), 2):
        key_and_crop(args[i], args[i + 1])


if __name__ == "__main__":
    main()
