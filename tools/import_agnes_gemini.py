#!/usr/bin/env python3
"""Key the Gemini Sister Agnes sheet and build the GothRig body and arm sprites.

Source sheet: /cursor/stores/bot/sister_agnes_gemini_sheet.jpeg
Cells stay 256px. Every pose is normalized to height 201 with the sole on y=250,
matching goth_body.png so player_height 112 plants her boots on the roof deck.
"""
from __future__ import annotations

import os
from collections import deque

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "assets/art/characters/agnes")
SHEET = "/cursor/stores/bot/sister_agnes_gemini_sheet.jpeg"

# Tight crops around the keyed figures, with a little magenta margin.
POSES = {
    "front_idle": (610, 40, 930, 760),
    "side_idle": (1110, 60, 1540, 760),
    "back_idle": (1730, 40, 2040, 760),
    "front_walk": (650, 780, 890, 1500),
    "side_walk": (1130, 790, 1520, 1480),
    "back_walk": (1750, 790, 1990, 1490),
}
ARMS = {
    "upper": (2200, 860, 2320, 1030),
    "fore": (2190, 1030, 2300, 1185),
    "hand": (2210, 1180, 2330, 1310),
}

TARGET_H = 201
SOLE_Y = 250
INK = (22, 16, 28, 255)


def is_magenta(rgb: np.ndarray) -> np.ndarray:
    r = rgb[:, :, 0].astype(np.int16)
    g = rgb[:, :, 1].astype(np.int16)
    b = rgb[:, :, 2].astype(np.int16)
    return (r > 150) & (b > 150) & (g < 120) & ((r + b) > (2 * g + 60))


def flood_background(rgb: np.ndarray) -> np.ndarray:
    """Mark background by flood-filling magenta from the crop border."""
    mag = is_magenta(rgb)
    h, w = mag.shape
    bg = np.zeros((h, w), dtype=bool)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if mag[y, x] and not bg[y, x]:
                bg[y, x] = True
                q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if mag[y, x] and not bg[y, x]:
                bg[y, x] = True
                q.append((y, x))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and mag[ny, nx] and not bg[ny, nx]:
                bg[ny, nx] = True
                q.append((ny, nx))
    return bg


def key_crop(sheet: Image.Image, box: tuple[int, int, int, int]) -> Image.Image:
    crop = sheet.crop(box).convert("RGB")
    rgb = np.array(crop)
    bg = flood_background(rgb)
    rgba = np.zeros((rgb.shape[0], rgb.shape[1], 4), dtype=np.uint8)
    rgba[:, :, :3] = rgb
    rgba[:, :, 3] = np.where(bg, 0, 255)
    return despill(drop_specks(Image.fromarray(rgba, "RGBA"), min_pixels=40))


def _neighbors_transparent(alpha: np.ndarray, y: int, x: int) -> bool:
    h, w = alpha.shape
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
        ny, nx = y + dy, x + dx
        if ny < 0 or nx < 0 or ny >= h or nx >= w or alpha[ny, nx] < 20:
            return True
    return False


def drop_specks(im: Image.Image, min_pixels: int = 18) -> Image.Image:
    """Remove tiny keyed fragments that are not part of the figure."""
    arr = np.array(im)
    alpha = arr[:, :, 3] >= 20
    h, w = alpha.shape
    seen = np.zeros_like(alpha)
    keep = np.zeros_like(alpha)
    for y in range(h):
        for x in range(w):
            if not alpha[y, x] or seen[y, x]:
                continue
            q = deque([(y, x)])
            seen[y, x] = True
            pts = [(y, x)]
            while q:
                cy, cx = q.popleft()
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < h and 0 <= nx < w and alpha[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        q.append((ny, nx))
                        pts.append((ny, nx))
            if len(pts) >= min_pixels:
                for py, px in pts:
                    keep[py, px] = True
    arr[:, :, 3] = np.where(keep, arr[:, :, 3], 0)
    return Image.fromarray(arr, "RGBA")


def despill(im: Image.Image) -> Image.Image:
    """Trim magenta fringe and recolor leftover pink edge pixels to the outline."""
    arr = np.array(im)
    for _ in range(3):
        alpha = arr[:, :, 3]
        rgb = arr[:, :, :3].astype(np.int16)
        r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
        hot = (alpha >= 20) & (r > 160) & (b > 160) & (g < 100)
        pink = (alpha >= 20) & (r > 140) & (b > 120) & (g < 130) & (r > g + 25) & (b > g + 15)
        h, w = alpha.shape
        changed = False
        for y in range(h):
            for x in range(w):
                if not (hot[y, x] or pink[y, x]):
                    continue
                if not _neighbors_transparent(alpha, y, x) and not hot[y, x]:
                    continue
                # Prefer a dark outline neighbor; otherwise drop the fringe pixel.
                best = None
                for dy in range(-2, 3):
                    for dx in range(-2, 3):
                        ny, nx = y + dy, x + dx
                        if ny < 0 or nx < 0 or ny >= h or nx >= w or alpha[ny, nx] < 20:
                            continue
                        pr, pg, pb = (int(v) for v in arr[ny, nx, :3])
                        if pr > 160 and pb > 160 and pg < 100:
                            continue
                        lum = pr + pg + pb
                        if best is None or lum < best[0]:
                            best = (lum, pr, pg, pb)
                if hot[y, x] or best is None or best[0] > 220:
                    arr[y, x] = (0, 0, 0, 0)
                else:
                    arr[y, x] = (best[1], best[2], best[3], 255)
                changed = True
        if not changed:
            break
    cleaned = Image.fromarray(arr, "RGBA")
    assert_no_magenta(cleaned)
    return cleaned


def assert_no_magenta(im: Image.Image, label: str = "") -> None:
    arr = np.array(im.convert("RGBA"))
    rgb = arr[:, :, :3].astype(np.int16)
    hot = (arr[:, :, 3] >= 20) & (rgb[:, :, 0] > 160) & (rgb[:, :, 2] > 160) & (rgb[:, :, 1] < 100)
    count = int(hot.sum())
    if count:
        raise SystemExit(f"magenta halo remains on {label or 'sprite'}: {count} pixels")


def premult_resize(im: Image.Image, size: tuple[int, int]) -> Image.Image:
    arr = np.array(im.convert("RGBA")).astype(np.float32)
    alpha = arr[:, :, 3:4] / 255.0
    arr[:, :, :3] *= alpha
    prem = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    scaled = prem.resize(size, Image.Resampling.LANCZOS)
    out = np.array(scaled).astype(np.float32)
    a = out[:, :, 3:4] / 255.0
    rgb = np.divide(out[:, :, :3], np.maximum(a, 1e-4))
    out[:, :, :3] = np.where(a > 0.02, np.clip(rgb, 0, 255), 0)
    # Hard key after resize so Lanczos fringe cannot reintroduce magenta.
    result = Image.fromarray(out.astype(np.uint8), "RGBA")
    return despill(result)


def content_bbox(im: Image.Image) -> tuple[int, int, int, int]:
    bbox = im.getbbox()
    if bbox is None:
        raise SystemExit("keyed sprite is empty")
    return bbox


def normalize_pose(im: Image.Image) -> Image.Image:
    box = content_bbox(im)
    cropped = im.crop(box)
    scale = TARGET_H / cropped.height
    new_w = max(1, int(round(cropped.width * scale)))
    scaled = premult_resize(cropped, (new_w, TARGET_H))
    cell = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    x = 128 - new_w // 2
    y = SOLE_Y - TARGET_H + 1
    cell.paste(scaled, (x, y), scaled)
    assert_no_magenta(cell, "pose")
    return cell


def bob_upper(cell: Image.Image, dy: int, hip_y: int = 168) -> Image.Image:
    """Shift the torso and head, leaving the planted boots where they are."""
    if dy == 0:
        return cell.copy()
    src = cell.copy()
    out = Image.new("RGBA", cell.size, (0, 0, 0, 0))
    legs = src.crop((0, hip_y, 256, 256))
    upper = src.crop((0, 0, 256, hip_y + 8))
    out.paste(legs, (0, hip_y), legs)
    out.paste(upper, (0, dy), upper)
    return out


def shift_cell(cell: Image.Image, dx: int, dy: int) -> Image.Image:
    out = Image.new("RGBA", cell.size, (0, 0, 0, 0))
    out.paste(cell, (dx, dy), cell)
    return out


def idle_frames(pose: Image.Image) -> list[Image.Image]:
    # Subtle breathing: head and chest rise, boots stay planted.
    bobs = [0, 0, -1, -1, -2, -1, -1, 0]
    shifts = [0, 0, 0, 1, 0, -1, 0, 0]
    frames = []
    for bob, dx in zip(bobs, shifts):
        frame = bob_upper(pose, bob)
        if dx:
            frame = shift_cell(frame, dx, 0)
        frames.append(frame)
    return frames


def opposite_side_stride(stride: Image.Image) -> Image.Image:
    """Swap the stride legs while the torso keeps facing right."""
    box = content_bbox(stride)
    hip = box[1] + int((box[3] - box[1]) * 0.62)
    upper = stride.crop((0, 0, 256, hip))
    legs = stride.crop((0, hip - 4, 256, 256)).transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    # Re-center the mirrored legs under the hips.
    out = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    out.paste(upper, (0, 0), upper)
    leg_box = legs.getbbox()
    upper_box = upper.getbbox()
    if leg_box and upper_box:
        hip_cx = (upper_box[0] + upper_box[2]) // 2
        leg_cx = (leg_box[0] + leg_box[2]) // 2
        out.paste(legs, (hip_cx - leg_cx, hip - 4), legs)
    else:
        out.paste(legs, (0, hip - 4), legs)
    # Keep the sole on the baseline.
    placed = out.getbbox()
    if placed and placed[3] - 1 != SOLE_Y:
        out = shift_cell(out, 0, SOLE_Y - (placed[3] - 1))
    return out


def walk_frames(idle: Image.Image, stride: Image.Image, opposite: Image.Image) -> list[Image.Image]:
    # Contact, down, passing, up, opposite contact, down, passing, up.
    cycle = [
        (stride, 0),
        (stride, 1),
        (idle, -1),
        (idle, -2),
        (opposite, 0),
        (opposite, 1),
        (idle, -1),
        (idle, -2),
    ]
    frames = []
    for pose, dy in cycle:
        frame = pose if dy == 0 else bob_upper(pose, dy)
        # Keep the sole planted after the upper-body bounce.
        box = frame.getbbox()
        if box and box[3] - 1 != SOLE_Y:
            frame = shift_cell(frame, 0, SOLE_Y - (box[3] - 1))
        frames.append(frame)
    return frames


def thicker_end_on_left(im: Image.Image) -> Image.Image:
    """Rotate a limb onto the horizontal bone axis, thicker joint on the left."""
    box = content_bbox(im)
    cropped = im.crop(box)
    # Pick the rotation that lays the limb flattest; PCA is pulled off-axis
    # by the rounded shoulder cap.
    best = None
    for angle in range(-90, 91):
        candidate = cropped.rotate(angle, expand=True, resample=Image.Resampling.BICUBIC)
        box = candidate.getbbox()
        if box is None:
            continue
        width = box[2] - box[0]
        height = box[3] - box[1]
        score = height / max(1, width)
        if best is None or score < best[0]:
            best = (score, candidate)
    rotated = despill(best[1])
    box = content_bbox(rotated)
    cropped = rotated.crop(box)
    arr = np.array(cropped)
    alpha = arr[:, :, 3] > 20
    # Thickness is the vertical span near each end.
    span = max(2, cropped.width // 5)
    left_h = int(alpha[:, :span].any(axis=1).sum())
    right_h = int(alpha[:, -span:].any(axis=1).sum())
    if right_h > left_h:
        cropped = cropped.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    return cropped


def fit_arm(im: Image.Image, size: tuple[int, int]) -> Image.Image:
    limb = thicker_end_on_left(im)
    # Leave a 1px margin so the outline survives the downscale.
    fitted = premult_resize(limb, (size[0] - 2, size[1] - 2))
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    canvas.paste(fitted, (1, 1), fitted)
    assert_no_magenta(canvas, "arm")
    return canvas


OUTLINE = (72, 46, 48, 255)
SHADOW = (150, 112, 100, 255)
MID = (189, 151, 135, 255)
HI = (214, 180, 164, 255)
DEEP = (124, 88, 80, 255)


def paint_limb(width: int, height: int, r0: float, r1: float) -> Image.Image:
    im = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    px = im.load()
    cy = (height - 1) / 2.0
    for x in range(width):
        t = x / max(1, width - 1)
        rad = r0 + (r1 - r0) * t
        rad += 0.7 * np.sin(np.pi * min(1.0, t * 1.15)) * (1.0 - t)
        end = min(x, width - 1 - x)
        joint = end < 2
        if end < rad:
            rad = min(rad, np.sqrt(max(0.0, rad * rad - (rad - end) * (rad - end))) + 0.35)
        for y in range(height):
            dy = y - cy
            if abs(dy) > rad + 0.15:
                continue
            if abs(dy) > rad - 1.05 and not joint:
                px[x, y] = OUTLINE
            elif dy < -rad * 0.22:
                px[x, y] = HI
            elif dy > rad * 0.30:
                px[x, y] = SHADOW if dy < rad * 0.68 else DEEP
            else:
                px[x, y] = MID
    return im


def grade_hand(im: Image.Image) -> Image.Image:
    """Keep the painted grip, shifted onto the body skin median."""
    arr = np.array(im.convert("RGBA"))
    opaque = arr[:, :, 3] > 20
    src = arr[:, :, :3].astype(np.float32)
    med = np.median(src[opaque], 0)
    target = np.array([189.0, 151.0, 135.0])
    out = arr.copy()
    out[:, :, :3] = np.clip(src + (target - med), 0, 255).astype(np.uint8)
    out[:, :, 3] = arr[:, :, 3]
    return Image.fromarray(out, "RGBA")


def recolor_hand(im: Image.Image) -> Image.Image:
    arr = np.array(im.convert("RGBA"))
    rgb = arr[:, :, :3].astype(int)
    lum = rgb[:, :, 0] * 0.30 + rgb[:, :, 1] * 0.50 + rgb[:, :, 2] * 0.20
    out = arr.copy()
    for y in range(arr.shape[0]):
        for x in range(arr.shape[1]):
            if arr[y, x, 3] <= 20:
                continue
            v = lum[y, x]
            if v < 70:
                col = OUTLINE
            elif v < 140:
                col = SHADOW
            elif v < 190:
                col = MID
            else:
                col = HI
            out[y, x] = col
    return Image.fromarray(out, "RGBA")


def build() -> None:
    sheet = Image.open(SHEET).convert("RGB")
    keyed = {name: normalize_pose(key_crop(sheet, box)) for name, box in POSES.items()}

    # Opposite stride: mirror front/back. Side keeps facing right, so the
    # opposite contact is the idle passing pose held on the other foot timing;
    # the stride itself is the contact pose.
    opposite = {
        "front": keyed["front_walk"].transpose(Image.Transpose.FLIP_LEFT_RIGHT),
        "back": keyed["back_walk"].transpose(Image.Transpose.FLIP_LEFT_RIGHT),
        "side": opposite_side_stride(keyed["side_walk"]),
    }

    rows = [
        idle_frames(keyed["front_idle"]),
        walk_frames(keyed["front_idle"], keyed["front_walk"], opposite["front"]),
        idle_frames(keyed["back_idle"]),
        walk_frames(keyed["back_idle"], keyed["back_walk"], opposite["back"]),
        idle_frames(keyed["side_idle"]),
        walk_frames(keyed["side_idle"], keyed["side_walk"], opposite["side"]),
    ]
    body = Image.new("RGBA", (2048, 1536), (0, 0, 0, 0))
    for row, frames in enumerate(rows):
        for col, frame in enumerate(frames):
            assert_no_magenta(frame, f"row {row} frame {col}")
            body.paste(frame, (col * 256, row * 256), frame)
    os.makedirs(OUT, exist_ok=True)
    body.save(os.path.join(OUT, "agnes_body.png"))

    arms = {name: key_crop(sheet, box) for name, box in ARMS.items()}
    # Tapered limbs in the body palette. Length matches the IK bones so the
    # shoulder and elbow joints meet without a second overlapping cap.
    paint_limb(32, 16, 6.4, 4.6).save(os.path.join(OUT, "agnes_arm_upper.png"))
    paint_limb(50, 14, 4.8, 3.3).save(os.path.join(OUT, "agnes_arm_fore.png"))
    grade_hand(fit_arm(arms["hand"], (18, 18))).save(os.path.join(OUT, "agnes_arm_hand.png"))

    front = body.crop((0, 0, 256, 256))
    print("front idle bbox", front.getbbox())
    for name in ("front_idle", "side_idle", "back_idle", "front_walk", "side_walk", "back_walk"):
        print(name, keyed[name].getbbox())
    print("wrote gemini body and arms", OUT)


if __name__ == "__main__":
    build()
