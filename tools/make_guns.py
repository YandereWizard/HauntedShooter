#!/usr/bin/env python3
"""Replace the painted pistol with a rifle or an SMG on the defender frames.

The body, coat, and boots stay on the same pixels. The canvas grows by the
same amount on the left and the right so the feet and the sprite center do
not shift. Gun pixels are hard-edged, then bled, so the filter does not fringe.
"""
from collections import deque
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets" / "art" / "characters"
POSES = ["idle", "walk_a", "walk_b", "shoot"]
HEIGHT = 514


def metal_mask(im: Image.Image) -> set[tuple[int, int]]:
	px = im.load()
	w, h = im.size
	gray: set[tuple[int, int]] = set()
	for y in range(150, min(h, 450)):
		for x in range(w):
			r, g, b, a = px[x, y]
			if a < 160:
				continue
			mx, mn = max(r, g, b), min(r, g, b)
			if mx - mn > 30:
				continue
			if r > g + 18 and r > b + 10:
				continue
			if not (28 <= mx <= 175):
				continue
			gray.add((x, y))
	seen: set[tuple[int, int]] = set()
	comps: list[list[tuple[int, int]]] = []
	for p in list(gray):
		if p in seen:
			continue
		q = deque([p])
		seen.add(p)
		comp = [p]
		while q:
			x, y = q.popleft()
			for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
				n = (x + dx, y + dy)
				if n in gray and n not in seen:
					seen.add(n)
					q.append(n)
					comp.append(n)
		if len(comp) > 30:
			comps.append(comp)
	if not comps:
		return set()
	comps.sort(key=len, reverse=True)
	keep = set(comps[0])
	ax0 = min(p[0] for p in comps[0]) - 24
	ax1 = max(p[0] for p in comps[0]) + 24
	ay0 = min(p[1] for p in comps[0]) - 24
	ay1 = max(p[1] for p in comps[0]) + 24
	for comp in comps[1:]:
		if any(ax0 <= x <= ax1 and ay0 <= y <= ay1 for x, y in comp):
			keep.update(comp)
	return keep


def is_hand(color: tuple[int, int, int, int]) -> bool:
	r, g, b, a = color
	if a < 160:
		return False
	if r > 170 and g > 110 and b < 150:
		return True
	if r > 70 and r > g + 12 and g > b - 5 and (r - b) > 18 and r < 190:
		return True
	return False


def erase_pistol(im: Image.Image, metal: set[tuple[int, int]]) -> set[tuple[int, int]]:
	px = im.load()
	w, h = im.size
	mask = set(metal)
	# Pull in the dark outline, and stop at the glove and the coat.
	for _ in range(2):
		extra = []
		for x, y in list(mask):
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					xx, yy = x + dx, y + dy
					if not (0 <= xx < w and 0 <= yy < h) or (xx, yy) in mask:
						continue
					color = px[xx, yy]
					r, g, b, a = color
					if a < 40 or is_hand(color):
						continue
					if r > 150 and g > 40 and b < 90:
						continue
					if max(r, g, b) < 50:
						extra.append((xx, yy))
		mask.update(extra)
	# Fill the hole the pistol left in the coat. Pixels out in empty space stay clear.
	fills: dict[tuple[int, int], tuple[int, int, int, int]] = {}
	for x, y in mask:
		if is_hand(px[x, y]):
			mask.discard((x, y)) if False else None
			continue
		r = g = b = n = 0
		for dy in range(-5, 6):
			for dx in range(-5, 6):
				if dx * dx + dy * dy > 25:
					continue
				xx, yy = x + dx, y + dy
				if (xx, yy) in mask or not (0 <= xx < w and 0 <= yy < h):
					continue
				pr, pg, pb, pa = px[xx, yy]
				if pa < 200:
					continue
				r += pr
				g += pg
				b += pb
				n += 1
		if n >= 6:
			fills[(x, y)] = (r // n, g // n, b // n, 255)
		else:
			fills[(x, y)] = (0, 0, 0, 0)
	for (x, y), color in fills.items():
		if is_hand(px[x, y]):
			continue
		px[x, y] = color
	_bleed(im, 2)
	return mask


def _bleed(im: Image.Image, passes: int) -> None:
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


def _rot(x: float, y: float, c: float, s: float) -> tuple[float, float]:
	return (x * c - y * s, x * s + y * c)


def _box(draw: ImageDraw.ImageDraw, origin: tuple[float, float], axis: tuple[float, float], length: float, thick: float, fill: tuple[int, int, int, int], outline: tuple[int, int, int, int], edge: int) -> None:
	ax, ay = axis
	px, py = -ay, ax
	ox, oy = origin
	pts = []
	for sx, sy in ((0, -1), (1, -1), (1, 1), (0, 1)):
		wx = ox + ax * length * sx + px * thick * sy
		wy = oy + ay * length * sx + py * thick * sy
		pts.append((wx, wy))
	if edge > 0:
		draw.polygon(pts, fill=outline)
		inner = []
		for sx, sy in ((0, -1), (1, -1), (1, 1), (0, 1)):
			wx = ox + ax * (edge + (length - edge * 2) * sx) + px * (thick - edge) * sy
			wy = oy + ay * (edge + (length - edge * 2) * sx) + py * (thick - edge) * sy
			inner.append((wx, wy))
		draw.polygon(inner, fill=fill)
	else:
		draw.polygon(pts, fill=fill)


def paint_gun(im: Image.Image, kind: str, metal: set[tuple[int, int]]) -> tuple[float, float]:
	xs = [p[0] for p in metal]
	ys = [p[1] for p in metal]
	x0, x1 = min(xs), max(xs)
	y0, y1 = min(ys), max(ys)
	mid_y = (y0 + y1) / 2.0
	# A slim gun in the old grip. The erased pistol is filled with the coat.
	if kind == "rifle":
		axis = (0.98, 0.20 if (y1 > mid_y) else 0.0)
		extra = 200.0
		thick = 15.0
		body_len = 78.0
	else:
		axis = (1.0, 0.08)
		extra = 64.0
		thick = 18.0
		body_len = 86.0
	norm = (axis[0] ** 2 + axis[1] ** 2) ** 0.5
	axis = (axis[0] / norm, axis[1] / norm)
	scale = 3
	layer = Image.new("RGBA", (im.width * scale, im.height * scale), (0, 0, 0, 0))
	draw = ImageDraw.Draw(layer)
	ink = (28, 18, 14, 255)
	steel = (86, 92, 100, 255)
	steel_hi = (186, 194, 204, 255)
	wood = (104, 64, 34, 255)

	def S(pt: tuple[float, float]) -> tuple[float, float]:
		return (pt[0] * scale, pt[1] * scale)

	origin = (x0 + 4, mid_y)
	_box(draw, S(origin), axis, body_len * scale, thick * scale, steel, ink, 3 * scale)
	hi = (origin[0] + axis[0] * 8, origin[1] + axis[1] * 8 - thick * 0.28)
	_box(draw, S(hi), axis, body_len * scale * 0.55, 4 * scale, steel_hi, steel_hi, 0)
	if kind == "rifle":
		stock = (origin[0] - axis[0] * 48, origin[1] - axis[1] * 48)
		_box(draw, S(stock), axis, 52 * scale, (thick + 2) * scale, wood, ink, 3 * scale)
	barrel_from = (origin[0] + axis[0] * body_len * 0.72, origin[1] + axis[1] * body_len * 0.72)
	barrel_thick = 9.0 if kind == "rifle" else 12.0
	_box(draw, S(barrel_from), axis, extra * scale, barrel_thick * scale, steel, ink, 3 * scale)
	muzzle = (barrel_from[0] + axis[0] * extra, barrel_from[1] + axis[1] * extra)
	_box(draw, S((muzzle[0] - axis[0] * 12, muzzle[1] - axis[1] * 12)), axis, 18 * scale, (barrel_thick + 5) * scale, (58, 62, 70, 255), ink, 3 * scale)
	down = (-axis[1], axis[0])
	if down[1] < 0:
		down = (-down[0], -down[1])
	mag_at = (origin[0] + axis[0] * body_len * 0.45, origin[1] + axis[1] * body_len * 0.45 + thick * 0.2)
	mag_len = 26 if kind == "rifle" else 42
	_box(draw, S(mag_at), down, mag_len * scale, (10 if kind == "rifle" else 13) * scale, (52, 56, 64, 255), ink, 3 * scale)
	small = layer.resize(im.size, Image.Resampling.LANCZOS)
	sp = small.load()
	dp = im.load()
	for y in range(im.height):
		for x in range(im.width):
			r, g, b, a = sp[x, y]
			if a < 140:
				continue
			dp[x, y] = (r, g, b, 255)
	_bleed(im, 1)
	return muzzle


def restore_hand(base: Image.Image, edited: Image.Image, metal: set[tuple[int, int]]) -> None:
	src = base.load()
	dst = edited.load()
	if not metal:
		return
	left = min(p[0] for p in metal) + 28
	for x, y in metal:
		if x > left:
			continue
		for dx in range(-6, 7):
			for dy in range(-6, 7):
				xx, yy = x + dx, y + dy
				if 0 <= xx < base.width and 0 <= yy < base.height and is_hand(src[xx, yy]):
					dst[xx, yy] = src[xx, yy]


def pad_even(im: Image.Image) -> Image.Image:
	bbox = im.getchannel("A").getbbox()
	if bbox is None:
		return im
	# Keep the original height and the original center column.
	left_need = max(0, -bbox[0])
	right_need = max(0, bbox[2] - im.width)
	grow = max(left_need, right_need, 0)
	# Also cover anything that draw wrote inside, plus a bleed pixel.
	if bbox[0] < 2:
		grow = max(grow, 2 - bbox[0])
	if bbox[2] > im.width - 2:
		grow = max(grow, bbox[2] - (im.width - 2))
	if grow <= 0 and im.height == HEIGHT:
		_bleed(im, 2)
		return im
	out = Image.new("RGBA", (im.width + grow * 2, HEIGHT), (0, 0, 0, 0))
	out.paste(im, (grow, 0), im)
	_bleed(out, 2)
	return out


def fit_height(im: Image.Image) -> Image.Image:
	if im.height == HEIGHT:
		return im
	# The source frames are already 514. Refuse to rescale the body.
	raise SystemExit(f"unexpected height {im.height}")


def expand(im: Image.Image, metal: set[tuple[int, int]], pad: int) -> tuple[Image.Image, set[tuple[int, int]]]:
	canvas = Image.new("RGBA", (im.width + pad * 2, HEIGHT), (0, 0, 0, 0))
	canvas.paste(im, (pad, 0), im)
	shifted = {(x + pad, y) for x, y in metal}
	return canvas, shifted


def trim_even(im: Image.Image) -> tuple[Image.Image, int]:
	bbox = im.getchannel("A").getbbox()
	if bbox is None:
		return im, 0
	left_spare = max(0, bbox[0] - 2)
	right_spare = max(0, im.width - bbox[2] - 2)
	trim = min(left_spare, right_spare)
	if trim <= 0:
		return im, 0
	return im.crop((trim, 0, im.width - trim, im.height)), trim


def main() -> None:
	muzzles = {}
	for pose in POSES:
		src = Image.open(ART / f"player_{pose}.png").convert("RGBA")
		src = fit_height(src)
		metal = metal_mask(src)
		if len(metal) < 40:
			raise SystemExit(f"no pistol on {pose}")
		for kind in ("rifle", "smg"):
			frame, shifted = expand(src, metal, 260)
			base = frame.copy()
			erase_pistol(frame, shifted)
			muzzle = paint_gun(frame, kind, shifted)
			restore_hand(base, frame, shifted)
			frame, trim = trim_even(frame)
			_bleed(frame, 2)
			dest = ART / f"{kind}_{pose}.png"
			frame.save(dest, "PNG")
			if pose == "shoot":
				scale = 112.0 / float(HEIGHT)
				tip_x = muzzle[0] - trim
				tip_y = muzzle[1]
				center = frame.width / 2.0
				screen_x = (tip_x - center) * scale
				frac = (HEIGHT - tip_y) / float(HEIGHT)
				muzzles[kind] = (round(screen_x - 38.0, 1), round(frac, 3), frame.size, round(screen_x, 1))
			print(f"{kind}_{pose} {frame.size}")
	print("MUZZLE", muzzles)


if __name__ == "__main__":
	main()
