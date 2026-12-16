#!/usr/bin/env python3
"""Replace the painted pistol with a rifle or an SMG on the defender frames.

The body is drawn by tools/make_defender.py. The coat, boots, and gloves stay
on the same pixels. The canvas grows by the same amount on the left and the
right so the feet and the sprite center do not shift. Gun pixels are
hard-edged, then bled, so the filter does not fringe.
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


def is_glove(color: tuple[int, int, int, int]) -> bool:
	r, g, b, a = color
	if a < 200:
		return False
	# Dark brown gloves only. The coat is a brighter orange and the pistol's
	# wooden grip is lighter, so neither of those is kept on top of the new gun.
	if not (65 <= r <= 125 and 25 <= g <= 65 and 8 <= b <= 40):
		return False
	return r > g + 25


def is_pistol_wood(color: tuple[int, int, int, int]) -> bool:
	r, g, b, a = color
	if a < 160 or is_glove(color):
		return False
	if r > 175 and g < 100:
		return False
	return 100 <= r <= 190 and 45 <= g <= 130 and b < 100 and r > g + 8 and (r - b) > 40


def hand_pixels(im: Image.Image) -> set[tuple[int, int]]:
	px = im.load()
	w, h = im.size
	glove: set[tuple[int, int]] = set()
	for y in range(h):
		for x in range(w):
			if is_glove(px[x, y]):
				glove.add((x, y))
	seen: set[tuple[int, int]] = set()
	keep: set[tuple[int, int]] = set()
	for start in glove:
		if start in seen:
			continue
		q = deque([start])
		seen.add(start)
		comp = [start]
		while q:
			x, y = q.popleft()
			for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
				n = (x + dx, y + dy)
				if n in glove and n not in seen:
					seen.add(n)
					q.append(n)
					comp.append(n)
		if len(comp) < 60:
			continue
		touches_coat = False
		for x, y in comp:
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					xx, yy = x + dx, y + dy
					if not (0 <= xx < w and 0 <= yy < h):
						continue
					r, g, b, a = px[xx, yy]
					if a > 180 and r > 160 and 40 < g < 140 and b < 70:
						touches_coat = True
						break
				if touches_coat:
					break
			if touches_coat:
				break
		if touches_coat:
			keep.update(comp)
	return keep


def erase_pistol(im: Image.Image, metal: set[tuple[int, int]], hands: set[tuple[int, int]]) -> set[tuple[int, int]]:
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
					if a < 40 or is_glove(color):
						continue
					if r > 150 and g > 40 and b < 90 and not is_pistol_wood(color):
						continue
					if max(r, g, b) < 50 or is_pistol_wood(color):
						extra.append((xx, yy))
		mask.update(extra)
	# The wooden grip is brown, so the gray mask misses it. Flood it from the metal.
	wood = set(mask)
	for _ in range(16):
		grown: list[tuple[int, int]] = []
		for x, y in wood:
			for dy in (-1, 0, 1):
				for dx in (-1, 0, 1):
					xx, yy = x + dx, y + dy
					if (xx, yy) in wood or not (0 <= xx < w and 0 <= yy < h):
						continue
					if is_pistol_wood(px[xx, yy]):
						grown.append((xx, yy))
		if not grown:
			break
		wood.update(grown)
	mask.update(wood)
	# Brown furniture on the pistol matches the glove color. Drop it when it sits
	# on the gun and is not part of a glove that touches the sleeve.
	near: set[tuple[int, int]] = set()
	for x, y in metal:
		for dy in range(-14, 15):
			for dx in range(-28, 29):
				near.add((x + dx, y + dy))
	for x, y in near:
		if not (0 <= x < w and 0 <= y < h):
			continue
		r, g, b, a = px[x, y]
		if a < 160:
			continue
		# Leave the orange sleeve. Everything else warm against the pistol is the old grip.
		if r > 175 and g > 50 and b < 90:
			continue
		if is_glove(px[x, y]) or is_pistol_wood(px[x, y]) or (r > 70 and r > g + 8 and b < 110 and (r - b) > 25):
			mask.add((x, y))
	# Fill the coat where the pistol used to be. Barrel pixels out in the air stay clear.
	hole: set[tuple[int, int]] = set()
	for x, y in mask:
		hole.add((x, y))
		px[x, y] = (0, 0, 0, 0)
	for _ in range(80):
		updates: list[tuple[int, int, int, int, int]] = []
		for x, y in hole:
			r = g = b = n = 0
			for dy in (-1, 0, 1):
				for dx in (-1, 0, 1):
					if dx == 0 and dy == 0:
						continue
					xx, yy = x + dx, y + dy
					if (xx, yy) in hole or not (0 <= xx < w and 0 <= yy < h):
						continue
					pr, pg, pb, pa = px[xx, yy]
					if pa < 220:
						continue
					r += pr
					g += pg
					b += pb
					n += 1
			if n:
				updates.append((x, y, r // n, g // n, b // n))
		if not updates:
			break
		for x, y, r, g, b in updates:
			px[x, y] = (r, g, b, 255)
			hole.discard((x, y))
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


def _axis_from(metal: set[tuple[int, int]]) -> tuple[tuple[float, float], tuple[float, float], float]:
	xs = [p[0] for p in metal]
	minx, maxx = min(xs), max(xs)
	tip = [p for p in metal if p[0] >= maxx - 10]
	rear = [p for p in metal if p[0] <= minx + 18]
	def center(pts: list[tuple[int, int]]) -> tuple[float, float]:
		return (sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts))
	rear_c = center(rear)
	tip_c = center(tip)
	dx, dy = tip_c[0] - rear_c[0], tip_c[1] - rear_c[1]
	length = max((dx * dx + dy * dy) ** 0.5, 1.0)
	return rear_c, (dx / length, dy / length), length


def paint_gun(im: Image.Image, kind: str, metal: set[tuple[int, int]]) -> tuple[float, float]:
	rear, axis, reach = _axis_from(metal)
	down = (-axis[1], axis[0])
	if down[1] < 0:
		down = (-down[0], -down[1])
	scale = 3
	layer = Image.new("RGBA", (im.width * scale, im.height * scale), (0, 0, 0, 0))
	draw = ImageDraw.Draw(layer)
	ink = (22, 14, 10, 255)
	steel = (96, 102, 112, 255)
	steel_hi = (214, 220, 228, 255)
	wood = (128, 76, 36, 255)
	wood_dark = (78, 44, 22, 255)

	def put(along: float, across: float, direction: tuple[float, float], length: float, thick: float, fill: tuple[int, int, int, int], outline: tuple[int, int, int, int], edge: int) -> tuple[float, float]:
		ox = rear[0] + axis[0] * along + down[0] * across
		oy = rear[1] + axis[1] * along + down[1] * across
		_box(draw, (ox * scale, oy * scale), direction, length * scale, thick * scale, fill, outline, edge * scale)
		return (ox + direction[0] * length, oy + direction[1] * length)

	# The rear point is the pistol grip, already inside the gloves. The new gun
	# runs through that grip along the same aim the hands were built for.
	if kind == "smg":
		put(-58, 6, axis, 62, 16, wood, ink, 3)
		put(-58, 14, axis, 22, 12, wood_dark, ink, 3)
		body = max(96.0, reach * 0.78)
		put(-4, 0, axis, body, 17, steel, ink, 3)
		put(6, -9, axis, body * 0.62, 4, steel_hi, steel_hi, 0)
		barrel = max(52.0, reach * 0.42)
		muzzle = put(body - 16, -1, axis, barrel, 10, steel, ink, 3)
		put(body + barrel - 34, -1, axis, 20, 14, (62, 66, 74, 255), ink, 3)
		put(18, 12, down, 54, 12, (46, 50, 58, 255), ink, 3)
	else:
		put(-108, 8, axis, 112, 20, wood, ink, 4)
		put(-108, 18, axis, 36, 14, wood_dark, ink, 3)
		body = max(70.0, reach * 0.48)
		put(-6, 0, axis, body, 15, steel, ink, 3)
		put(4, -8, axis, body * 0.7, 4, steel_hi, steel_hi, 0)
		barrel = max(150.0, reach * 1.35)
		muzzle = put(body - 18, -1, axis, barrel, 11, steel, ink, 3)
		put(body + barrel - 36, -1, axis, 22, 15, (62, 66, 74, 255), ink, 3)
		put(16, 10, down, 22, 8, (46, 50, 58, 255), ink, 3)
	small = layer.resize(im.size, Image.Resampling.BOX)
	sp = small.load()
	dp = im.load()
	for y in range(im.height):
		for x in range(im.width):
			r, g, b, a = sp[x, y]
			if a < 90:
				continue
			dp[x, y] = (r, g, b, 255)
	_bleed(im, 1)
	return muzzle


def restore_hand(base: Image.Image, edited: Image.Image, hands: set[tuple[int, int]]) -> None:
	src = base.load()
	dst = edited.load()
	# Keep the palm and the back of the glove. A thin finger that used to wrap
	# the pistol reads as a stick across the new barrel, so it stays under the gun.
	solid: set[tuple[int, int]] = set()
	for x, y in hands:
		count = 0
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				if (x + dx, y + dy) in hands:
					count += 1
		if count >= 28:
			solid.add((x, y))
	keep: set[tuple[int, int]] = set(solid)
	for x, y in hands:
		for dy in (-2, -1, 0, 1, 2):
			for dx in (-2, -1, 0, 1, 2):
				if (x + dx, y + dy) in solid:
					keep.add((x, y))
					break
	for x, y in keep:
		dst[x, y] = src[x, y]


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
			frame, shifted = expand(src, metal, 340)
			base = frame.copy()
			hands = hand_pixels(frame)
			erase_pistol(frame, shifted, hands)
			muzzle = paint_gun(frame, kind, shifted)
			restore_hand(base, frame, hands)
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
