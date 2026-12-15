#!/usr/bin/env python3
"""Coil zap and the thunder crack used by an overload and It's Alive."""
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


def zap() -> None:
    # A short crackle: two falling tones and a dry spark, not a gunshot.
    n = int(RATE * 0.12)
    rng = random.Random(19)
    samples = []
    for i in range(n):
        t = i / RATE
        spark = rng.uniform(-1.0, 1.0) * math.exp(-t * 28.0)
        high = math.sin(2 * math.pi * (2400.0 - t * 14000.0) * t)
        mid = math.sin(2 * math.pi * (900.0 - t * 4200.0) * t)
        click = math.sin(2 * math.pi * 3100.0 * t) * math.exp(-t * 80.0)
        gate = math.exp(-t * 14.0)
        samples.append((spark * 0.55 + high * 0.28 + mid * 0.22 + click * 0.35) * gate * 0.8)
    save("zap", samples)


def thunder() -> None:
    # A crack, then a low rumble. Used when an arc overloads and when a sky bolt lands.
    n = int(RATE * 0.48)
    rng = random.Random(27)
    samples = [0.0] * n
    for i in range(n):
        t = i / RATE
        crack = rng.uniform(-1.0, 1.0) * math.exp(-t * 22.0)
        tick = math.sin(2 * math.pi * 1800.0 * t) * math.exp(-t * 40.0)
        body = math.sin(2 * math.pi * 70.0 * t) * math.exp(-t * 3.2)
        rumble = rng.uniform(-1.0, 1.0) * math.exp(-t * 4.5) * 0.45
        samples[i] = (crack * 0.7 + tick * 0.35 + body * 0.55 + rumble) * 0.85
    save("thunder", samples)


if __name__ == "__main__":
    zap()
    thunder()
