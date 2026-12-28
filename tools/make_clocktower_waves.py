#!/usr/bin/env python3
"""Write the Clocktower Graveyard 30-wave tables.

Same shop cadence and Grave Colossus finale as Northgate, with skeletons,
ghouls, banshees, and coffin bearers arriving on a graveyard clock. Side
lanes carry more of the climb, so early waves stay a little thinner in the
center and late waves pack the flanks.
"""
from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "data" / "waves_clocktower"

# ids, counts, interval, health, speed, lead, live_cap, set_piece, xp, coin
WAVES = [
    (["regular_zombie", "fast_skeleton"], [4, 1], 1.96, 1.00, 1.00, "fast_skeleton", 0, "", 1.1600, 1.1800),
    (["regular_zombie", "fast_skeleton", "heavy_zombie"], [4, 2, 1], 1.72, 1.00, 1.00, "fast_skeleton", 0, "", 1.2000, 1.2200),
    (["regular_zombie", "heavy_zombie", "fast_skeleton"], [3, 2, 3], 1.52, 1.00, 1.00, "heavy_zombie", 0, "", 1.1500, 1.1300),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "ghoul"], [3, 2, 3, 1], 1.38, 1.00, 1.00, "ghoul", 0, "", 1.1800, 1.1500),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "ghoul", "crawler"], [3, 2, 3, 1, 1], 1.24, 1.00, 1.00, "ghoul", 0, "", 1.2100, 1.1700),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "ghoul", "crawler", "banshee"], [3, 2, 4, 1, 1, 1], 1.06, 1.00, 1.00, "banshee", 0, "", 1.2300, 1.1800),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "ghoul", "crawler", "banshee", "rindwalker"], [2, 3, 4, 1, 2, 1, 1], 0.98, 1.00, 1.00, "rindwalker", 0, "", 1.2400, 1.1800),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "crawler", "ghoul", "rindwalker"], [2, 3, 4, 1, 2, 1, 1], 0.92, 1.00, 1.00, "banshee", 0, "", 1.2500, 1.1800),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "crawler", "ghoul", "rindwalker"], [2, 3, 4, 1, 2, 1, 1], 0.86, 1.00, 1.00, "ghoul", 0, "", 1.2500, 1.1800),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "crawler", "ghoul", "coffin_bearer", "rindwalker"], [1, 3, 5, 1, 2, 1, 1, 1], 0.80, 1.02, 1.00, "coffin_bearer", 0, "", 1.2200, 1.1600),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "crawler", "ghoul", "troll", "rindwalker"], [1, 3, 5, 1, 2, 1, 1, 1], 0.74, 1.03, 1.00, "troll", 0, "", 1.2700, 1.2100),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "coffin_bearer", "crawler", "ghoul", "rindwalker"], [1, 3, 5, 1, 1, 2, 1, 1], 0.70, 1.04, 1.00, "coffin_bearer", 0, "", 1.1800, 1.1200),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "coffin_bearer", "crawler", "ghoul", "troll", "rindwalker"], [1, 4, 5, 1, 1, 2, 1, 1, 1], 0.66, 1.05, 1.00, "coffin_bearer", 0, "", 1.2200, 1.1600),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "coffin_bearer", "crawler", "ghoul", "troll", "rindwalker"], [1, 4, 5, 2, 1, 2, 1, 1, 1], 0.62, 1.06, 1.00, "banshee", 0, "", 1.2400, 1.1800),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "coffin_bearer", "crawler", "ghoul", "troll", "rindwalker"], [1, 4, 5, 1, 1, 2, 1, 1, 2], 0.60, 1.08, 1.00, "rindwalker", 0, "", 1.2300, 1.1700),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "coffin_bearer", "crawler", "ghoul", "troll", "grave_brute", "rindwalker"], [1, 4, 5, 1, 1, 2, 1, 1, 1, 1], 0.56, 1.10, 1.00, "grave_brute", 0, "", 1.1200, 1.0800),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "coffin_bearer", "crawler", "ghoul", "troll", "grave_brute", "rindwalker"], [1, 4, 6, 2, 1, 2, 1, 1, 1, 1], 0.53, 1.12, 1.00, "coffin_bearer", 0, "", 1.1000, 1.0700),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "coffin_bearer", "crawler", "ghoul", "troll", "grave_brute", "rindwalker"], [1, 5, 5, 2, 1, 2, 1, 1, 1, 2], 0.51, 1.14, 1.00, "rindwalker", 0, "", 1.0800, 1.0600),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "coffin_bearer", "crawler", "ghoul", "troll", "grave_brute", "rindwalker"], [1, 4, 6, 2, 2, 2, 1, 1, 1, 1], 0.48, 1.16, 1.00, "coffin_bearer", 0, "", 1.0900, 1.0700),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "coffin_bearer", "crawler", "ghoul", "troll", "grave_brute", "grave_colossus"], [1, 5, 6, 1, 1, 2, 1, 1, 1, 1], 0.46, 1.20, 1.00, "grave_colossus", 0, "", 1.1000, 1.1200),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "coffin_bearer", "crawler", "ghoul", "troll", "rindwalker"], [1, 7, 2, 2, 2, 2, 1, 1, 3], 0.43, 1.20, 1.01, "coffin_bearer", 0, "", 1.0800, 1.0500),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "coffin_bearer", "crawler", "ghoul", "troll", "grave_brute", "rindwalker"], [1, 7, 2, 3, 2, 2, 1, 1, 1, 3], 0.40, 1.23, 1.02, "banshee", 0, "", 1.0700, 1.0400),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "coffin_bearer", "crawler", "ghoul", "troll", "grave_brute", "rindwalker"], [1, 8, 3, 3, 2, 2, 1, 1, 1, 3], 0.38, 1.28, 1.03, "coffin_bearer", 0, "", 1.0600, 1.0400),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "coffin_bearer", "crawler", "ghoul", "troll", "grave_brute", "rindwalker"], [1, 8, 3, 3, 3, 2, 1, 1, 1, 3], 0.36, 1.33, 1.04, "coffin_bearer", 0, "", 1.0700, 1.0500),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "coffin_bearer", "crawler", "ghoul", "troll", "grave_brute", "rindwalker"], [2, 10, 4, 3, 3, 2, 1, 1, 1, 2], 0.32, 1.32, 1.05, "banshee", 15, "choir", 1.0873, 1.0876),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "coffin_bearer", "crawler", "ghoul", "troll", "grave_brute", "rindwalker"], [1, 12, 5, 4, 3, 2, 1, 1, 1, 3], 0.30, 1.32, 1.06, "coffin_bearer", 15, "", 1.0656, 1.0628),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "coffin_bearer", "crawler", "ghoul", "troll", "grave_brute", "rindwalker"], [1, 14, 6, 4, 2, 2, 1, 1, 1, 3], 0.29, 1.42, 1.07, "coffin_bearer", 15, "", 1.0608, 1.0514),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "coffin_bearer", "crawler", "ghoul", "troll", "grave_brute", "rindwalker"], [1, 16, 6, 3, 2, 2, 1, 1, 1, 3], 0.26, 1.48, 1.08, "rindwalker", 17, "", 1.0702, 1.0657),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "coffin_bearer", "crawler", "ghoul", "troll", "grave_brute", "rindwalker"], [1, 17, 7, 4, 2, 2, 1, 1, 1, 3], 0.24, 1.54, 1.09, "coffin_bearer", 17, "", 1.0666, 1.0620),
    (["regular_zombie", "heavy_zombie", "fast_skeleton", "banshee", "coffin_bearer", "crawler", "ghoul", "grave_colossus", "rindwalker"], [1, 20, 12, 3, 3, 2, 1, 1, 3], 0.26, 1.54, 1.10, "grave_colossus", 13, "finale", 1.1185, 1.1412),
]


def pack_strings(values: list[str]) -> str:
    inner = ", ".join(f'"{v}"' for v in values)
    return f"PackedStringArray({inner})"


def pack_ints(values: list[int]) -> str:
    inner = ", ".join(str(v) for v in values)
    return f"PackedInt32Array({inner})"


def with_midgame(index: int, ids: list[str], counts: list[int]) -> tuple[list[str], list[int]]:
    """Match the other nights: Lantern Wisp from wave 11, Gargoyle Brute from wave 13."""
    ids = list(ids)
    counts = list(counts)
    wave = index
    if wave >= 11 and "lantern_wisp" not in ids:
        ids.append("lantern_wisp")
        counts.append(2 if wave >= 21 else 1)
    if wave >= 13 and "gargoyle_brute" not in ids:
        ids.append("gargoyle_brute")
        counts.append(2 if wave >= 24 else 1)
    return ids, counts


def write_wave(index: int, spec: tuple) -> None:
    ids, counts, interval, health, speed, lead, live_cap, set_piece, xp, coin = spec
    ids, counts = with_midgame(index, ids, counts)
    lines = [
        '[gd_resource type="Resource" script_class="WaveData" load_steps=2 format=3]',
        "",
        '[ext_resource type="Script" path="res://scripts/data/wave_data.gd" id="1_wave"]',
        "",
        "[resource]",
        'script = ExtResource("1_wave")',
        f"enemy_ids = {pack_strings(ids)}",
        f"enemy_counts = {pack_ints(counts)}",
        f"spawn_interval = {interval:.2f}",
        f"health_scale = {health:.2f}",
        f"speed_scale = {speed:.2f}",
    ]
    if lead:
        lines.append(f'lead_with = "{lead}"')
    if live_cap:
        lines.append(f"live_cap = {live_cap}")
    if set_piece:
        lines.append(f'set_piece = "{set_piece}"')
    lines.append(f"xp_mult = {xp:.4f}")
    lines.append(f"coin_mult = {coin:.4f}")
    lines.append("")
    (OUT / f"wave_{index:02d}.tres").write_text("\n".join(lines), encoding="utf-8")


def main() -> None:
    if len(WAVES) != 30:
        raise SystemExit(f"expected 30 clocktower waves, got {len(WAVES)}")
    OUT.mkdir(parents=True, exist_ok=True)
    for i, spec in enumerate(WAVES, start=1):
        ids, counts = spec[0], spec[1]
        if len(ids) != len(counts):
            raise SystemExit(f"wave {i} ids/counts mismatch")
        write_wave(i, spec)
    print("wrote", len(WAVES), "clocktower waves to", OUT)


if __name__ == "__main__":
    main()
