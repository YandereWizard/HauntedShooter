#!/usr/bin/env python3
"""Synthesize the short sound effects used by the milestone."""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"


def save(name: str, samples: list[float]) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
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


def env(i: int, n: int, attack: float = 0.01) -> float:
    t = i / RATE
    dur = n / RATE
    a = min(1.0, t / attack) if attack > 0 else 1.0
    release = max(0.0, 1.0 - t / dur)
    return a * release


def shot() -> None:
    # Short pistol crack: a high click and a fast falling noise, not a rifle boom.
    n = int(RATE * 0.05)
    rng = random.Random(4)
    samples = []
    for i in range(n):
        t = i / RATE
        noise = rng.uniform(-1.0, 1.0)
        tone = math.sin(2 * math.pi * (1400 - t * 14000) * t)
        click = math.sin(2 * math.pi * 2200 * t) * math.exp(-t * 90.0)
        samples.append((noise * 0.5 + tone * 0.22 + click * 0.4) * env(i, n, 0.001) * 0.72)
    save("shot", samples)


def reload() -> None:
    # A magazine click, then the slide clacking home.
    n = int(RATE * 0.34)
    rng = random.Random(12)
    samples = [0.0] * n

    def hit_at(at: float, freq: float, decay: float, amp: float) -> None:
        start = int(at * RATE)
        length = int(0.07 * RATE)
        for i in range(length):
            idx = start + i
            if idx >= n:
                break
            t = i / RATE
            tone = math.sin(2 * math.pi * freq * t)
            noise = rng.uniform(-1.0, 1.0)
            samples[idx] += (tone * 0.7 + noise * 0.3) * math.exp(-t * decay) * amp

    hit_at(0.0, 2100.0, 80.0, 0.55)
    hit_at(0.15, 740.0, 28.0, 0.72)
    save("reload", samples)


def chime() -> None:
    # Soft bell. Pitch is raised by the player on a streak of pickups.
    n = int(RATE * 0.16)
    samples = []
    for i in range(n):
        t = i / RATE
        tone = (
            math.sin(2 * math.pi * 880 * t) * 0.55
            + math.sin(2 * math.pi * 1320 * t) * 0.22
            + math.sin(2 * math.pi * 1760 * t) * 0.1
        )
        samples.append(tone * math.exp(-t * 11.0) * 0.42)
    save("chime", samples)


def hit() -> None:
    n = int(RATE * 0.06)
    samples = []
    for i in range(n):
        t = i / RATE
        body = math.sin(2 * math.pi * 880 * t) * 0.4 + math.sin(2 * math.pi * 1320 * t) * 0.25
        samples.append(body * env(i, n, 0.002) * 0.55)
    save("hit", samples)


def death() -> None:
    n = int(RATE * 0.22)
    rng = random.Random(9)
    samples = []
    for i in range(n):
        t = i / RATE
        noise = rng.uniform(-1.0, 1.0)
        tone = math.sin(2 * math.pi * (240 - t * 500) * t)
        samples.append((noise * 0.45 + tone * 0.4) * env(i, n, 0.005) * 0.6)
    save("death", samples)


def house() -> None:
    n = int(RATE * 0.28)
    samples = []
    for i in range(n):
        t = i / RATE
        body = math.sin(2 * math.pi * 70 * t) * 0.7 + math.sin(2 * math.pi * 42 * t) * 0.3
        samples.append(body * env(i, n, 0.008) * 0.8)
    save("house", samples)


def wave_start() -> None:
    notes = [523.25, 659.25, 783.99]
    samples: list[float] = []
    for freq in notes:
        n = int(RATE * 0.09)
        for i in range(n):
            t = i / RATE
            samples.append(math.sin(2 * math.pi * freq * t) * env(i, n, 0.005) * 0.35)
    save("wave", samples)


def win() -> None:
    notes = [523.25, 659.25, 783.99, 1046.5]
    samples: list[float] = []
    for freq in notes:
        n = int(RATE * 0.12)
        for i in range(n):
            t = i / RATE
            samples.append(math.sin(2 * math.pi * freq * t) * env(i, n, 0.006) * 0.35)
    save("win", samples)


def lose() -> None:
    notes = [392.0, 311.13, 233.08]
    samples: list[float] = []
    for freq in notes:
        n = int(RATE * 0.16)
        for i in range(n):
            t = i / RATE
            samples.append(math.sin(2 * math.pi * freq * t) * env(i, n, 0.008) * 0.4)
    save("lose", samples)


if __name__ == "__main__":
    shot()
    reload()
    chime()
    hit()
    death()
    house()
    wave_start()
    win()
    lose()
