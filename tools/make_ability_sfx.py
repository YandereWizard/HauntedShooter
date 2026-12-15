#!/usr/bin/env python3
"""Short cartoon stings for the four abilities. 22.05 kHz mono PCM."""

import math
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"


def write(name: str, samples: list[float]) -> None:
    path = OUT / name
    with wave.open(str(path), "w") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        frames = bytearray()
        for sample in samples:
            clamped = max(-1.0, min(1.0, sample))
            frames += struct.pack("<h", int(clamped * 30000))
        handle.writeframes(frames)
    print(path.name, len(samples))


def env(i: int, n: int, attack: float, decay: float) -> float:
    t = i / RATE
    return (1.0 - math.exp(-t / attack)) * math.exp(-t / decay)


def tone(freq: float, dur: float, attack: float, decay: float, harmonics: list[tuple[float, float]]) -> list[float]:
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        sample = 0.0
        for mult, amp in harmonics:
            sample += amp * math.sin(2.0 * math.pi * freq * mult * t)
        out.append(sample * env(i, n, attack, decay))
    return out


def mix(*parts: list[float]) -> list[float]:
    n = max(len(part) for part in parts)
    out = [0.0] * n
    for part in parts:
        for i, sample in enumerate(part):
            out[i] += sample
    peak = max(1.0, max(abs(sample) for sample in out))
    return [sample / peak * 0.9 for sample in out]


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    write("ability_flask.wav", mix(
        tone(740, 0.22, 0.004, 0.07, [(1, 0.5), (2.02, 0.35), (3.1, 0.16)]),
        tone(1180, 0.16, 0.002, 0.05, [(1, 0.28)]),
    ))
    write("ability_salt.wav", mix(
        tone(520, 0.34, 0.01, 0.12, [(1, 0.25), (2, 0.2), (4.01, 0.18), (6, 0.1)]),
        tone(880, 0.28, 0.008, 0.1, [(1, 0.16), (2.5, 0.1)]),
    ))
    write("ability_spectral.wav", mix(
        tone(310, 0.38, 0.02, 0.16, [(1, 0.4), (2, 0.15)]),
        tone(620, 0.3, 0.01, 0.12, [(1, 0.12), (1.5, 0.18)]),
    ))
    write("ability_lantern.wav", mix(
        tone(660, 0.28, 0.003, 0.09, [(1, 0.45), (2, 0.22), (3, 0.12)]),
        tone(990, 0.2, 0.002, 0.06, [(1, 0.3), (2.01, 0.12)]),
    ))


if __name__ == "__main__":
    main()
