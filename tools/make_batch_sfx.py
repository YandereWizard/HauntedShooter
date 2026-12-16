#!/usr/bin/env python3
"""Short shots for the coffin shotgun, silver revolver, salt blunderbuss, and stake crossbow."""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"


def save(name: str, samples: list[float]) -> None:
    path = OUT / f"{name}.wav"
    with wave.open(str(path), "w") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        frames = bytearray()
        for sample in samples:
            value = max(-1.0, min(1.0, sample))
            frames += struct.pack("<h", int(value * 32767))
        handle.writeframes(frames)
    print(path, len(samples))


def shotgun() -> None:
    n = int(RATE * 0.22)
    rng = random.Random(21)
    samples = []
    for i in range(n):
        t = i / RATE
        noise = rng.uniform(-1.0, 1.0)
        boom = math.sin(2 * math.pi * (180 - t * 400) * t)
        samples.append((noise * 0.72 + boom * 0.4) * math.exp(-t * 14.0) * 0.85)
    save("shot_shotgun", samples)


def revolver() -> None:
    n = int(RATE * 0.09)
    rng = random.Random(22)
    samples = []
    for i in range(n):
        t = i / RATE
        noise = rng.uniform(-1.0, 1.0)
        crack = math.sin(2 * math.pi * (980 - t * 6000) * t)
        samples.append((noise * 0.35 + crack * 0.7) * math.exp(-t * 42.0) * 0.8)
    save("shot_revolver", samples)


def blunder() -> None:
    n = int(RATE * 0.28)
    rng = random.Random(23)
    samples = []
    for i in range(n):
        t = i / RATE
        noise = rng.uniform(-1.0, 1.0)
        whoom = math.sin(2 * math.pi * (90 - t * 180) * t)
        samples.append((noise * 0.55 + whoom * 0.55) * math.exp(-t * 9.0) * 0.9)
    save("shot_blunder", samples)


def crossbow() -> None:
    n = int(RATE * 0.16)
    samples = []
    for i in range(n):
        t = i / RATE
        twang = math.sin(2 * math.pi * (220 + math.sin(t * 90) * 40) * t)
        tick = math.sin(2 * math.pi * 1400 * t) * math.exp(-t * 80.0)
        samples.append((twang * 0.55 + tick * 0.35) * math.exp(-t * 12.0) * 0.75)
    save("shot_crossbow", samples)


if __name__ == "__main__":
    shotgun()
    revolver()
    blunder()
    crossbow()
