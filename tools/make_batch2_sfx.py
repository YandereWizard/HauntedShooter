#!/usr/bin/env python3
"""Whoosh for the censer, a hollow pop for the pumpkin, and two organ blasts."""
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
    print(path.name, len(samples))


def censer() -> None:
    # A short roar: air, a low flame, and a dry crackle. Loops by retrigger.
    n = int(RATE * 0.22)
    rng = random.Random(11)
    samples = []
    for i in range(n):
        t = i / RATE
        air = rng.uniform(-1.0, 1.0) * math.exp(-t * 6.0)
        flame = math.sin(2 * math.pi * (180.0 + 40.0 * math.sin(t * 30.0)) * t)
        crack = rng.uniform(-1.0, 1.0) * (1.0 if rng.random() > 0.72 else 0.15)
        crack *= math.exp(-t * 8.0)
        gate = math.sin(min(t * 40.0, math.pi)) * math.exp(-max(t - 0.12, 0.0) * 10.0)
        samples.append((air * 0.45 + flame * 0.22 + crack * 0.35) * gate * 0.8)
    save("censer", samples)


def pumpkin() -> None:
    # A hollow thunk, then a soft fiery pop.
    n = int(RATE * 0.2)
    rng = random.Random(23)
    samples = []
    for i in range(n):
        t = i / RATE
        thunk = math.sin(2 * math.pi * 140.0 * t) * math.exp(-t * 14.0)
        pop = math.sin(2 * math.pi * (620.0 - t * 900.0) * t) * math.exp(-t * 18.0)
        noise = rng.uniform(-1.0, 1.0) * math.exp(-t * 22.0)
        samples.append((thunk * 0.7 + pop * 0.35 + noise * 0.25) * 0.85)
    save("pumpkin", samples)


def _tone(samples: list[float], freq: float, amp: float, decay: float) -> None:
    for i in range(len(samples)):
        t = i / RATE
        samples[i] += math.sin(2 * math.pi * freq * t) * math.exp(-t * decay) * amp


def organ() -> None:
    n = int(RATE * 0.34)
    samples = [0.0] * n
    _tone(samples, 196.0, 0.45, 4.5)
    _tone(samples, 294.0, 0.28, 5.5)
    _tone(samples, 392.0, 0.18, 6.5)
    rng = random.Random(31)
    for i in range(n):
        t = i / RATE
        click = rng.uniform(-1.0, 1.0) * math.exp(-t * 40.0) * 0.25
        samples[i] = max(-1.0, min(1.0, (samples[i] + click) * 0.9))
    save("organ", samples)


def organ_chord() -> None:
    n = int(RATE * 0.52)
    samples = [0.0] * n
    for freq, amp in ((130.0, 0.4), (196.0, 0.35), (262.0, 0.28), (330.0, 0.2), (392.0, 0.16)):
        _tone(samples, freq, amp, 3.2)
    rng = random.Random(37)
    for i in range(n):
        t = i / RATE
        rumble = rng.uniform(-1.0, 1.0) * math.exp(-t * 5.0) * 0.18
        samples[i] = max(-1.0, min(1.0, (samples[i] + rumble) * 0.9))
    save("organ_chord", samples)


if __name__ == "__main__":
    censer()
    pumpkin()
    organ()
    organ_chord()
