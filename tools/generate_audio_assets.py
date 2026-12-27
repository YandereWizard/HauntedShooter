#!/usr/bin/env python3
"""Reproduce the HauntedShooter 44.1 kHz audio upgrade.

SFX: 44.1 kHz, 16-bit PCM mono WAV, peak -1.0 dBFS, 5 ms fade-in/out.
Ambience: 44.1 kHz stereo OGG (q=5) with a 1.5 s equal-power loop crossfade.

    python3 tools/generate_audio_assets.py
"""
from __future__ import annotations

import math
import shutil
import subprocess
import wave
from pathlib import Path

import numpy as np
from scipy import signal

RATE = 44100
PEAK = 10.0 ** (-1.0 / 20.0)  # -1.0 dBFS
FADE_S = 0.005
OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
AMBIENCE_SECONDS = 24.0
LOOP_XFADE_S = 1.5

# Sub-heavy cues keep their low end. Everything else is high-passed at 80 Hz.
KEEP_SUB = {
    "shot_shotgun",
    "shot_blunder",
    "thunder",
    "rind_burst",
    "rind_combo",
    "gourd_burst",
    "gourd_carved",
    "house",
    "bishop_spawn",
    "bishop_blast",
    "chandelier_crash",
    "shot_chandelier",
    "shot_toaster",
    "toaster_ding",
}
# Fast repeats roll off around 4.5-5 kHz to limit ear fatigue.
FAST_REPEAT = {
    "shot_smg",
    "hit_body",
    "hit",
    "xp_orb",
    "xp_small",
    "xp_med",
    "xp_large",
    "chime",
    "coin",
    "salt_snag",
    "death_small",
}


def rng_for(seed: int) -> np.random.Generator:
    return np.random.default_rng(seed)


def t_axis(seconds: float) -> np.ndarray:
    n = max(1, int(round(RATE * seconds)))
    return np.arange(n, dtype=np.float64) / RATE


def fade(samples: np.ndarray, seconds: float = FADE_S) -> np.ndarray:
    out = np.array(samples, dtype=np.float64, copy=True)
    n = min(len(out) // 2, max(1, int(round(RATE * seconds))))
    if n <= 1 or len(out) == 0:
        return out
    ramp = np.linspace(0.0, 1.0, n, endpoint=True)
    out[:n] *= ramp
    out[-n:] *= ramp[::-1]
    return out


def butter_filter(samples: np.ndarray, cutoff, btype: str, order: int = 4) -> np.ndarray:
    nyquist = RATE * 0.5
    if isinstance(cutoff, (list, tuple)):
        wn = [max(10.0, min(nyquist - 100.0, float(c))) / nyquist for c in cutoff]
    else:
        wn = max(10.0, min(nyquist - 100.0, float(cutoff))) / nyquist
    sos = signal.butter(order, wn, btype=btype, output="sos")
    return signal.sosfilt(sos, samples)


def highpass(samples: np.ndarray, hz: float = 80.0) -> np.ndarray:
    return butter_filter(samples, hz, "highpass", 2)


def lowpass(samples: np.ndarray, hz: float) -> np.ndarray:
    return butter_filter(samples, hz, "lowpass", 4)


def bandpass(samples: np.ndarray, lo: float, hi: float) -> np.ndarray:
    return butter_filter(samples, (lo, hi), "bandpass", 3)


def normalize(samples: np.ndarray, peak: float = PEAK) -> np.ndarray:
    mag = float(np.max(np.abs(samples))) if len(samples) else 0.0
    if mag < 1e-12:
        return samples
    return samples * (peak / mag)


def white(n: int, seed: int) -> np.ndarray:
    return rng_for(seed).uniform(-1.0, 1.0, n)


def pink(n: int, seed: int) -> np.ndarray:
    # Voss-McCartney-ish: filtered white noise with a 1/f tilt.
    spectrum = np.fft.rfft(white(n, seed))
    freqs = np.fft.rfftfreq(n, 1.0 / RATE)
    scale = np.ones_like(freqs)
    scale[1:] = 1.0 / np.sqrt(np.maximum(freqs[1:], 1.0))
    tilted = np.fft.irfft(spectrum * scale, n=n)
    return tilted / (np.max(np.abs(tilted)) + 1e-12)


def brown(n: int, seed: int) -> np.ndarray:
    walk = np.cumsum(white(n, seed))
    walk -= np.mean(walk)
    return walk / (np.max(np.abs(walk)) + 1e-12)


def exp_env(t: np.ndarray, decay: float) -> np.ndarray:
    return np.exp(-t * decay)


def pitch_drop_sine(t: np.ndarray, start_hz: float, end_hz: float) -> np.ndarray:
    # Instantaneous frequency falls exponentially across the buffer.
    dur = max(t[-1], 1.0 / RATE) if len(t) else 1.0 / RATE
    k = math.log(max(end_hz, 1.0) / max(start_hz, 1.0)) / dur
    phase = 2.0 * math.pi * start_hz * (np.exp(k * t) - 1.0) / k
    return np.sin(phase)


def mix_at(dest: np.ndarray, src: np.ndarray, at_s: float, gain: float = 1.0) -> None:
    start = int(round(at_s * RATE))
    if start >= len(dest) or len(src) == 0:
        return
    end = min(len(dest), start + len(src))
    dest[start:end] += src[: end - start] * gain


def master_mono(name: str, samples: np.ndarray) -> np.ndarray:
    out = np.nan_to_num(np.asarray(samples, dtype=np.float64), nan=0.0, posinf=0.0, neginf=0.0)
    if name not in KEEP_SUB:
        out = highpass(out, 80.0)
    if name in FAST_REPEAT:
        out = lowpass(out, 4800.0)
    out = fade(out, FADE_S)
    return normalize(out, PEAK)


# Combat cues rebuilt from CC0 recordings by tools/import_cc0_combat_audio.py.
RECORDED_COMBAT = {
    "shot", "shot_2", "shot_3", "shot_4",
    "shot_rifle", "shot_rifle_2", "shot_rifle_3", "shot_rifle_4",
    "shot_revolver", "shot_revolver_2", "shot_revolver_3", "shot_revolver_4",
    "shot_smg", "shot_smg_2", "shot_smg_3", "shot_smg_4",
    "shot_shotgun", "shot_shotgun_2", "shot_shotgun_3", "shot_shotgun_4",
    "shot_blunder", "shot_blunder_2", "shot_blunder_3", "shot_blunder_4",
    "shot_crossbow", "shot_crossbow_2", "shot_crossbow_3", "shot_crossbow_4",
    "hit_body", "hit_body_2", "hit_body_3", "hit_body_4", "hit", "hit_crit", "hit_crit_2", "hit_crit_3",
    "hit_flesh", "hit_flesh_2", "hit_flesh_3", "hit_bone", "hit_bone_2", "hit_bone_3",
    "hit_ethereal", "hit_ethereal_2", "hit_armor", "hit_armor_2", "hit_armor_3",
    "hit_wet", "hit_wet_2", "hit_wet_3",
    "death_small", "death", "death_heavy",
    "zap", "zap_2", "zap_3", "tesla", "tesla_2", "tesla_3",
    "censer", "pumpkin", "organ", "organ_chord",
    "shot_chandelier", "chandelier_splat", "chandelier_reload",
    "shot_phonograph", "phonograph_ping", "phonograph_reload",
    "shot_toaster", "toaster_ding", "toaster_reload",
    "reload_click", "reload_click_2", "reload_click_3",
    "reload_clack", "reload_clack_2", "reload_clack_3", "reload",
    "reload_revolver", "reload_revolver_2", "reload_revolver_clack",
    "reload_shotgun", "reload_shotgun_2", "reload_shotgun_clack",
    "reload_shotgun_clack_2", "reload_shotgun_clack_3",
    "reload_smg", "reload_smg_2", "reload_crossbow", "reload_crossbow_clack", "dry_fire",
}


def write_wav(name: str, samples: np.ndarray) -> Path:
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / f"{name}.wav"
    if name in RECORDED_COMBAT and path.is_file():
        print(f"wav {path.name:24} kept recorded CC0 combat cue")
        return path
    mastered = master_mono(name, samples)
    pcm = np.clip(np.round(mastered * 32767.0), -32767, 32767).astype("<i2")
    with wave.open(str(path), "w") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes(pcm.tobytes())
    print(f"wav {path.name:24} {len(pcm) / RATE:6.3f}s peak={20 * math.log10(max(np.max(np.abs(mastered)), 1e-12)):5.2f} dBFS")
    return path


def write_wav_loop(name: str, samples: np.ndarray) -> Path:
    # Looping fuse hiss: keep a short equal-power join instead of a silent fade.
    out = np.nan_to_num(np.asarray(samples, dtype=np.float64), nan=0.0, posinf=0.0, neginf=0.0)
    out = highpass(out, 80.0)
    n = min(len(out) // 4, int(RATE * 0.02))
    if n > 1:
        ramp = np.linspace(0.0, 1.0, n)
        head = out[:n].copy()
        tail = out[-n:].copy()
        out[:n] = head * np.sin(ramp * math.pi * 0.5) + tail * np.cos(ramp * math.pi * 0.5)
        out[-n:] = out[:n]
    out = normalize(out, PEAK)
    pcm = np.clip(np.round(out * 32767.0), -32767, 32767).astype("<i2")
    path = OUT / f"{name}.wav"
    with wave.open(str(path), "w") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes(pcm.tobytes())
    print(f"wav {path.name:24} {len(pcm) / RATE:6.3f}s loop")
    return path


def encode_ogg(wav_path: Path, ogg_path: Path) -> None:
    ffmpeg = shutil.which("ffmpeg")
    if ffmpeg is None:
        raise RuntimeError("ffmpeg is required to encode ambience OGG files")
    subprocess.check_call(
        [
            ffmpeg,
            "-y",
            "-hide_banner",
            "-loglevel",
            "error",
            "-i",
            str(wav_path),
            "-c:a",
            "libvorbis",
            "-q:a",
            "5",
            str(ogg_path),
        ]
    )


def write_ogg_stereo(name: str, left: np.ndarray, right: np.ndarray) -> Path:
    stereo = np.stack([left, right], axis=1)
    stereo = np.nan_to_num(stereo, nan=0.0, posinf=0.0, neginf=0.0)
    peak = float(np.max(np.abs(stereo)))
    if peak > 1e-12:
        stereo *= PEAK / peak
    pcm = np.clip(np.round(stereo * 32767.0), -32767, 32767).astype("<i2")
    tmp = OUT / f"{name}.tmp.wav"
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(tmp), "w") as handle:
        handle.setnchannels(2)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes(pcm.tobytes())
    ogg_path = OUT / f"{name}.ogg"
    encode_ogg(tmp, ogg_path)
    tmp.unlink(missing_ok=True)
    print(f"ogg {ogg_path.name:24} {len(left) / RATE:6.3f}s stereo")
    return ogg_path


def loop_crossfade(left: np.ndarray, right: np.ndarray, fade_s: float = LOOP_XFADE_S) -> tuple[np.ndarray, np.ndarray]:
    fade_n = int(round(fade_s * RATE))
    if fade_n <= 1 or len(left) <= fade_n * 2:
        return left, right
    ramp = np.linspace(0.0, 1.0, fade_n)
    fade_in = np.sin(ramp * math.pi * 0.5)
    fade_out = np.cos(ramp * math.pi * 0.5)
    out_l = left[:-fade_n].copy()
    out_r = right[:-fade_n].copy()
    out_l[:fade_n] = left[:fade_n] * fade_in + left[-fade_n:] * fade_out
    out_r[:fade_n] = right[:fade_n] * fade_in + right[-fade_n:] * fade_out
    return out_l, out_r


# --- Gunshots -----------------------------------------------------------------

GUN_SPECS = {
    "shot": {"dur": 0.28, "body": (200.0, 72.0), "tail": 0.22, "pump": 0.0, "brass": 0.09, "sub": False, "seed": 11},
    "shot_rifle": {"dur": 0.32, "body": (190.0, 65.0), "tail": 0.26, "pump": 0.0, "brass": 0.09, "sub": False, "seed": 12},
    "shot_revolver": {"dur": 0.30, "body": (190.0, 65.0), "tail": 0.24, "pump": 0.0, "brass": 0.09, "sub": False, "seed": 13},
    "shot_smg": {"dur": 0.16, "body": (220.0, 85.0), "tail": 0.12, "pump": 0.0, "brass": 0.07, "sub": False, "seed": 14},
    "shot_shotgun": {"dur": 0.38, "body": (150.0, 42.0), "tail": 0.32, "pump": 0.065, "brass": 0.0, "sub": True, "seed": 15},
    "shot_blunder": {"dur": 0.40, "body": (150.0, 42.0), "tail": 0.34, "pump": 0.0, "brass": 0.10, "sub": True, "seed": 16},
    "shot_crossbow": {"dur": 0.26, "body": (240.0, 110.0), "tail": 0.18, "pump": 0.0, "brass": 0.0, "sub": False, "seed": 17},
}


def gunshot(name: str) -> np.ndarray:
    spec = GUN_SPECS[name]
    t = t_axis(spec["dur"])
    n = len(t)
    seed = int(spec["seed"])

    snap_n = int(RATE * 0.025)
    snap = bandpass(white(snap_n, seed), 1800.0, 5000.0)
    snap_t = np.arange(snap_n) / RATE
    snap *= np.exp(-snap_t / 0.001)
    transient = np.zeros(n)
    mix_at(transient, snap, 0.0, 0.95)

    body_t = t_axis(0.12)
    body = pitch_drop_sine(body_t, spec["body"][0], spec["body"][1])
    body = np.tanh(body * 2.2) * exp_env(body_t, 18.0)
    punch = np.zeros(n)
    mix_at(punch, body, 0.0, 0.85 if spec["sub"] else 0.7)

    tail_t = t_axis(spec["tail"])
    noise = brown(len(tail_t), seed + 40) if spec["sub"] else pink(len(tail_t), seed + 40)
    tail = lowpass(noise, 900.0) * exp_env(tail_t, 9.0 if spec["sub"] else 12.0)
    body_tail = np.zeros(n)
    mix_at(body_tail, tail, 0.08, 0.42)

    mech = np.zeros(n)
    if spec["pump"] > 0.0:
        ping_t = t_axis(0.08)
        ping = (np.sin(2 * math.pi * 3200.0 * ping_t) + 0.6 * np.sin(2 * math.pi * 4800.0 * ping_t))
        ping *= exp_env(ping_t, 40.0)
        mix_at(mech, ping, spec["pump"], 0.28)
        pump_t = t_axis(0.07)
        pump = lowpass(white(len(pump_t), seed + 7), 1400.0) * exp_env(pump_t, 28.0)
        mix_at(mech, pump, spec["pump"], 0.35)
    if spec["brass"] > 0.0:
        ping_t = t_axis(0.09)
        ping = (np.sin(2 * math.pi * 3200.0 * ping_t) * 0.7 + np.sin(2 * math.pi * 4800.0 * ping_t) * 0.45)
        ping *= exp_env(ping_t, 36.0)
        mix_at(mech, ping, spec["brass"], 0.22)

    if name == "shot_crossbow":
        twang = np.sin(2 * math.pi * (220.0 + np.sin(t * 90.0) * 40.0) * t) * exp_env(t, 12.0)
        mix_at(mech, twang, 0.0, 0.45)

    mixed = transient + punch + body_tail + mech
    if name == "shot_smg":
        mixed = lowpass(mixed, 4800.0)
    return mixed


# --- Impacts, deaths, pickups -------------------------------------------------

def hit_body() -> np.ndarray:
    t = t_axis(0.11)
    thud = pitch_drop_sine(t, 110.0, 55.0) * exp_env(t, 22.0)
    wet = bandpass(white(len(t), 21), 280.0, 650.0) * exp_env(t, 26.0)
    return thud * 0.7 + wet * 0.55


def hit_crit() -> np.ndarray:
    t = t_axis(0.14)
    snap_n = int(RATE * 0.025)
    snap = bandpass(white(snap_n, 22), 2200.0, 2800.0) * exp_env(np.arange(snap_n) / RATE, 80.0)
    clack = (
        np.sin(2 * math.pi * 780.0 * t) * exp_env(t, 28.0)
        + np.sin(2 * math.pi * 1420.0 * t) * exp_env(t, 34.0)
    )
    punch = pitch_drop_sine(t, 180.0, 90.0) * exp_env(t, 20.0)
    out = clack * 0.45 + punch * 0.4
    mix_at(out, snap, 0.0, 0.8)
    return out


def death_small() -> np.ndarray:
    t = t_axis(0.18)
    out = np.zeros_like(t)
    for i, at in enumerate((0.0, 0.045, 0.095)):
        burst_t = t_axis(0.015)
        burst = bandpass(white(len(burst_t), 30 + i), 1200.0, 3000.0) * exp_env(burst_t, 90.0)
        mix_at(out, burst, at, 0.8 - i * 0.12)
    rattle = highpass(white(len(t), 34), 900.0) * exp_env(t, 16.0)
    return out + rattle * 0.18


def death_heavy() -> np.ndarray:
    t = t_axis(0.42)
    saw = signal.sawtooth(2 * math.pi * np.cumsum(np.linspace(95.0, 45.0, len(t))) / RATE)
    groan = lowpass(saw, 420.0) * exp_env(t, 6.5)
    thud = lowpass(white(len(t), 44), 280.0) * exp_env(t, 8.0)
    return groan * 0.7 + thud * 0.4


def rind_crack() -> np.ndarray:
    t = t_axis(0.16)
    knock = (
        np.sin(2 * math.pi * 420.0 * t) * exp_env(t, 22.0)
        + np.sin(2 * math.pi * 680.0 * t) * exp_env(t, 26.0)
    )
    wood = bandpass(white(len(t), 51), 300.0, 900.0) * exp_env(t, 30.0)
    return knock * 0.7 + wood * 0.35


def rind_burst(combo: bool) -> np.ndarray:
    dur = 0.46 if combo else 0.38
    t = t_axis(dur)
    boom = pitch_drop_sine(t, 110.0, 28.0) * exp_env(t, 7.0 if combo else 8.5)
    pulp = bandpass(white(len(t), 61 if combo else 59), 180.0, 1400.0) * exp_env(t, 10.0)
    splash = lowpass(pink(len(t), 62), 1800.0) * exp_env(t, 9.0)
    out = boom * 0.85 + pulp * 0.4 + splash * 0.28
    if combo:
        spark_t = t_axis(0.12)
        spark = np.sin(2 * math.pi * 1760.0 * spark_t) * exp_env(spark_t, 16.0)
        mix_at(out, spark, 0.02, 0.28)
    return out


def rind_chain() -> np.ndarray:
    t = t_axis(0.28)
    rise = 420.0 + t * 1800.0
    tone = np.sin(2 * math.pi * rise * t) * exp_env(t, 9.0)
    grit = white(len(t), 53) * exp_env(t, 18.0)
    return tone * 0.62 + grit * 0.28


def rind_fuse() -> np.ndarray:
    t = t_axis(0.55)
    hiss = lowpass(pink(len(t), 71), 4200.0)
    crackle = np.zeros_like(t)
    sparks = rng_for(72)
    for i in range(len(t)):
        if sparks.random() > 0.972:
            crackle[i] = sparks.uniform(-0.85, 0.85)
    tone = np.sin(2 * math.pi * 190.0 * t) * 0.08
    return hiss * 0.42 + crackle + tone


def xp_chime(tier: str) -> np.ndarray:
    dur = 0.22 if tier == "xp_small" else (0.28 if tier == "xp_med" else 0.34)
    t = t_axis(dur)
    carrier = 587.3  # D5
    mod_index = 1.8 * (1.0 - t / dur)
    modulator = np.sin(2 * math.pi * carrier * 2.0 * t)
    bell = np.sin(2 * math.pi * carrier * t + mod_index * modulator) * exp_env(t, 11.0)
    shimmer = np.sin(2 * math.pi * carrier * 2.0 * t) * exp_env(t, 13.0) * (10 ** (-14.0 / 20.0))
    out = bell * 0.72 + shimmer
    if tier in ("xp_med", "xp_large"):
        grace_t = t_axis(0.12)
        grace = np.sin(2 * math.pi * 880.0 * grace_t) * exp_env(grace_t, 14.0)  # A5
        mix_at(out, grace, 0.045, 0.38 if tier == "xp_med" else 0.5)
    if tier == "xp_large":
        high = np.sin(2 * math.pi * 1174.6 * t) * exp_env(t, 12.0)
        out += high * 0.18
    return lowpass(out, 4800.0)


def coin() -> np.ndarray:
    t = t_axis(0.12)
    tick = (
        np.sin(2 * math.pi * 1860.0 * t) * exp_env(t, 28.0)
        + np.sin(2 * math.pi * 2480.0 * t) * exp_env(t, 34.0) * 0.45
    )
    return lowpass(tick, 5000.0)


# --- Remaining combat / UI cues ----------------------------------------------

def tone_blip(freq: float, dur: float, decay: float, harmonics: list[tuple[float, float]]) -> np.ndarray:
    t = t_axis(dur)
    sample = np.zeros_like(t)
    for mult, amp in harmonics:
        sample += amp * np.sin(2 * math.pi * freq * mult * t)
    return sample * exp_env(t, decay)


def zap() -> np.ndarray:
    t = t_axis(0.12)
    spark = white(len(t), 19) * exp_env(t, 28.0)
    high = np.sin(2 * math.pi * (2400.0 - t * 14000.0) * t)
    mid = np.sin(2 * math.pi * (900.0 - t * 4200.0) * t)
    click = np.sin(2 * math.pi * 3100.0 * t) * exp_env(t, 80.0)
    return (spark * 0.55 + high * 0.22 + mid * 0.22 + click * 0.35) * exp_env(t, 14.0)


def thunder() -> np.ndarray:
    t = t_axis(0.48)
    crack = white(len(t), 27) * exp_env(t, 22.0)
    tick = np.sin(2 * math.pi * 1800.0 * t) * exp_env(t, 40.0)
    body = np.sin(2 * math.pi * 70.0 * t) * exp_env(t, 3.2)
    rumble = lowpass(white(len(t), 28), 180.0) * exp_env(t, 4.5)
    return crack * 0.55 + tick * 0.28 + body * 0.55 + rumble * 0.4


def censer() -> np.ndarray:
    t = t_axis(0.22)
    air = white(len(t), 11) * exp_env(t, 6.0)
    flame = np.sin(2 * math.pi * (180.0 + 40.0 * np.sin(t * 30.0)) * t)
    crack = white(len(t), 12) * exp_env(t, 8.0)
    gate = np.sin(np.minimum(t * 40.0, math.pi)) * np.exp(-np.maximum(t - 0.12, 0.0) * 10.0)
    return (air * 0.45 + flame * 0.22 + crack * 0.28) * gate


def pumpkin() -> np.ndarray:
    t = t_axis(0.20)
    thunk = np.sin(2 * math.pi * 140.0 * t) * exp_env(t, 14.0)
    pop = np.sin(2 * math.pi * (620.0 - t * 900.0) * t) * exp_env(t, 18.0)
    noise = white(len(t), 23) * exp_env(t, 22.0)
    return thunk * 0.7 + pop * 0.35 + noise * 0.22


def shot_chandelier() -> np.ndarray:
    t = t_axis(0.28)
    thoomp = pitch_drop_sine(t, 135.0, 52.0) * exp_env(t, 9.0)
    whoosh = bandpass(white(len(t), 91), 600.0, 1400.0) * exp_env(t, 11.0)
    tink = np.sin(2 * math.pi * 3800.0 * t) * exp_env(t, 28.0)
    return thoomp * 0.72 + whoosh * 0.38 + tink * 0.16


def chandelier_splat() -> np.ndarray:
    t = t_axis(0.22)
    splat = bandpass(white(len(t), 92), 400.0, 2200.0) * exp_env(t, 14.0)
    hiss = highpass(white(len(t), 93), 1800.0) * exp_env(t, 8.0)
    return splat * 0.62 + hiss * 0.28


def chandelier_reload() -> np.ndarray:
    t = t_axis(0.26)
    clack = np.sin(2 * math.pi * 420.0 * t) * exp_env(t, 22.0)
    strike = bandpass(white(len(t), 94), 1400.0, 4200.0) * exp_env(t, 18.0)
    fwoosh = bandpass(white(len(t), 95), 700.0, 1800.0) * exp_env(t, 7.0)
    return clack * 0.45 + strike * 0.4 + fwoosh * 0.35


def shot_phonograph() -> np.ndarray:
    t = t_axis(0.24)
    twang = np.sin(2 * math.pi * (280.0 + 90.0 * np.exp(-t * 18.0)) * t) * exp_env(t, 12.0)
    zip_whoosh = pitch_drop_sine(t, 1400.0, 650.0) * exp_env(t, 10.0)
    pop = white(len(t), 96) * exp_env(t, 50.0)
    return twang * 0.5 + zip_whoosh * 0.38 + pop * 0.12


def phonograph_ping() -> np.ndarray:
    t = t_axis(0.16)
    scritch = bandpass(white(len(t), 97), 1800.0, 5200.0) * exp_env(t, 24.0)
    ping = np.sin(2 * math.pi * 1760.0 * t) * exp_env(t, 16.0)
    return scritch * 0.4 + ping * 0.55


def phonograph_reload() -> np.ndarray:
    t = t_axis(0.30)
    rewind = pitch_drop_sine(t, 1800.0, 420.0) * exp_env(t, 6.0)
    click = np.sin(2 * math.pi * 980.0 * t) * exp_env(t, 30.0)
    scratch = bandpass(white(len(t), 98), 900.0, 3600.0) * exp_env(t, 9.0)
    return rewind * 0.4 + click * 0.35 + scratch * 0.3


def shot_toaster() -> np.ndarray:
    t = t_axis(0.26)
    click = np.sin(2 * math.pi * 2100.0 * t) * exp_env(t, 40.0)
    thump = pitch_drop_sine(t, 160.0, 60.0) * exp_env(t, 10.0)
    puff = bandpass(white(len(t), 99), 300.0, 1400.0) * exp_env(t, 12.0)
    return click * 0.28 + thump * 0.7 + puff * 0.32


def toaster_ding() -> np.ndarray:
    t = t_axis(0.34)
    bell = np.sin(2 * math.pi * 2200.0 * t) * exp_env(t, 7.0)
    over = np.sin(2 * math.pi * 4400.0 * t + 0.6 * np.sin(2 * math.pi * 2200.0 * t)) * exp_env(t, 9.0)
    crunch = bandpass(white(len(t), 100), 200.0, 900.0) * exp_env(t, 18.0)
    return bell * 0.5 + over * 0.28 + crunch * 0.3


def toaster_reload() -> np.ndarray:
    t = t_axis(0.32)
    latch = np.sin(2 * math.pi * 180.0 * t) * exp_env(t, 16.0)
    hum = np.sin(2 * math.pi * (220.0 + 480.0 * t) * t) * exp_env(t, 4.0)
    return latch * 0.55 + hum * 0.4


def organ(chord: bool) -> np.ndarray:
    dur = 0.52 if chord else 0.34
    t = t_axis(dur)
    freqs = (130.0, 196.0, 262.0, 330.0, 392.0) if chord else (196.0, 294.0, 392.0)
    amps = (0.4, 0.35, 0.28, 0.2, 0.16) if chord else (0.45, 0.28, 0.18)
    decay = 3.2 if chord else 4.5
    out = np.zeros_like(t)
    for freq, amp in zip(freqs, amps):
        out += np.sin(2 * math.pi * freq * t) * exp_env(t, decay) * amp
    click = white(len(t), 31 if chord else 37) * exp_env(t, 40.0) * 0.18
    return out + click


def reload_click() -> np.ndarray:
    t = t_axis(0.11)
    return (np.sin(2 * math.pi * 2100.0 * t) * 0.7 + white(len(t), 12) * 0.3) * exp_env(t, 80.0)


def reload_clack() -> np.ndarray:
    t = t_axis(0.20)
    return (np.sin(2 * math.pi * 740.0 * t) * 0.7 + white(len(t), 13) * 0.25) * exp_env(t, 28.0)


def reload_full() -> np.ndarray:
    out = np.zeros(int(RATE * 0.34))
    mix_at(out, reload_click(), 0.0, 0.9)
    mix_at(out, reload_clack(), 0.15, 1.0)
    return out


def house() -> np.ndarray:
    t = t_axis(0.28)
    return np.sin(2 * math.pi * 70.0 * t) * 0.7 * exp_env(t, 8.0) + np.sin(2 * math.pi * 42.0 * t) * 0.3 * exp_env(t, 7.0)


def fanfare(notes: list[float], note_dur: float) -> np.ndarray:
    parts = [tone_blip(freq, note_dur, 8.0, [(1.0, 0.7), (2.0, 0.18)]) for freq in notes]
    return np.concatenate(parts)


def meta_buy() -> np.ndarray:
    return fanfare([392.00, 523.25, 659.25], 0.07)


def meta_unlock() -> np.ndarray:
    return fanfare([523.25, 659.25, 783.99, 1046.5], 0.10)


def ability_tone(freq: float, dur: float, seed: int) -> np.ndarray:
    t = t_axis(dur)
    tone = (
        np.sin(2 * math.pi * freq * t) * 0.5
        + np.sin(2 * math.pi * freq * 2.02 * t) * 0.28
        + np.sin(2 * math.pi * freq * 3.1 * t) * 0.12
    ) * exp_env(t, 9.0)
    sparkle = bandpass(white(len(t), seed), 1200.0, 4200.0) * exp_env(t, 16.0) * 0.18
    return tone + sparkle


def trap_place() -> np.ndarray:
    t = t_axis(0.14)
    thud = np.sin(2 * math.pi * 140.0 * t) * exp_env(t, 16.0)
    grit = white(len(t), 91) * exp_env(t, 28.0)
    return thud * 0.7 + grit * 0.28


def trap_snare() -> np.ndarray:
    t = t_axis(0.18)
    snap = np.sin(2 * math.pi * 620.0 * t) * exp_env(t, 30.0)
    iron = np.sin(2 * math.pi * 210.0 * t) * exp_env(t, 12.0)
    return snap * 0.55 + iron * 0.5


def chandelier_crash() -> np.ndarray:
    t = t_axis(0.42)
    brass = np.sin(2 * math.pi * 196.0 * t) * exp_env(t, 6.0)
    glass = np.sin(2 * math.pi * 1240.0 * t) * exp_env(t, 18.0)
    crash = white(len(t), 44) * exp_env(t, 11.0)
    return brass * 0.55 + glass * 0.28 + crash * 0.42


def greenhouse_grow() -> np.ndarray:
    t = t_axis(0.22)
    sprout = np.sin(2 * math.pi * 392.0 * t) * exp_env(t, 9.0)
    leaf = np.sin(2 * math.pi * 587.0 * t) * exp_env(t, 14.0)
    return sprout * 0.55 + leaf * 0.32


def moon_mirror() -> np.ndarray:
    t = t_axis(0.28)
    env = np.sin(np.clip(t / 0.28, 0.0, 1.0) * math.pi)
    moon = np.sin(2 * math.pi * 740.0 * t) * 0.42
    air = np.sin(2 * math.pi * 1110.0 * t) * 0.18
    return (moon + air) * env


def contraption_built() -> np.ndarray:
    t = t_axis(0.36)
    low = np.sin(2 * math.pi * 164.0 * t) * exp_env(t, 5.0)
    high = np.sin(2 * math.pi * 492.0 * t) * exp_env(t, 10.0)
    return low * 0.5 + high * 0.38


def bargain_accept() -> np.ndarray:
    t = t_axis(0.34)
    low = np.sin(2 * math.pi * 146.0 * t) * exp_env(t, 5.5)
    sting = np.sin(2 * math.pi * 311.0 * t) * exp_env(t, 9.0)
    return low * 0.58 + sting * 0.34


def bargain_payout() -> np.ndarray:
    t = t_axis(0.32)
    coin_hi = np.sin(2 * math.pi * 880.0 * t) * exp_env(t, 12.0)
    fifth = np.sin(2 * math.pi * 1320.0 * t) * exp_env(t, 14.0)
    return coin_hi * 0.5 + fifth * 0.28


def flask_shatter() -> np.ndarray:
    t = t_axis(0.28)
    ceramic = np.sin(2 * math.pi * 2140.0 * t) * exp_env(t, 42.0)
    glass = np.sin(2 * math.pi * 3280.0 * t) * exp_env(t, 55.0)
    body = np.sin(2 * math.pi * 420.0 * t) * exp_env(t, 18.0)
    grit = white(len(t), 91) * exp_env(t, 22.0)
    return ceramic * 0.5 + glass * 0.32 + body * 0.28 + grit * 0.32


def flask_hiss() -> np.ndarray:
    t = t_axis(0.46)
    hiss = lowpass(pink(len(t), 104), 3800.0)
    env = np.sin(np.clip(t / 0.46, 0.0, 1.0) * math.pi)
    holy = np.sin(2 * math.pi * 980.0 * t) * 0.08 * exp_env(t, 4.0)
    return (hiss * 0.5 + holy) * env


def prayer_bell() -> np.ndarray:
    t = t_axis(0.72)
    env = exp_env(t, 3.4)
    bell = np.sin(2 * math.pi * 392.0 * t) * 0.42 + np.sin(2 * math.pi * 784.0 * t) * 0.22 + np.sin(2 * math.pi * 1176.0 * t) * 0.12
    choir = (np.sin(2 * math.pi * 261.6 * t) * 0.16 + np.sin(2 * math.pi * 329.6 * t) * 0.14 + np.sin(2 * math.pi * 392.0 * t) * 0.12)
    choir *= np.clip(t / 0.08, 0.0, 1.0)
    return (bell + choir) * env


def prayer_stagger() -> np.ndarray:
    t = t_axis(0.32)
    thud = np.sin(2 * math.pi * 92.0 * t) * exp_env(t, 10.0)
    gold = np.sin(2 * math.pi * 660.0 * t) * exp_env(t, 14.0)
    return thud * 0.55 + gold * 0.38


def salt_snag() -> np.ndarray:
    t = t_axis(0.22)
    grit = white(len(t), 63) * exp_env(t, 16.0)
    tick = np.sin(2 * math.pi * 1480.0 * t) * exp_env(t, 36.0)
    return lowpass(grit * 0.45 + tick * 0.42, 4800.0)


def salt_flash() -> np.ndarray:
    t = t_axis(0.36)
    crack = np.sin(2 * math.pi * 1860.0 * t) * exp_env(t, 28.0)
    boom = np.sin(2 * math.pi * 110.0 * t) * exp_env(t, 9.0)
    grit = white(len(t), 77) * exp_env(t, 14.0)
    return crack * 0.42 + boom * 0.4 + grit * 0.28


def shriek() -> np.ndarray:
    t = t_axis(0.48)
    u = t / 0.48
    env = np.sin(np.clip(u, 0.0, 1.0) * math.pi) ** 2
    freq = 740.0 + (1680.0 - 740.0) * (u * u)
    vibrato = np.sin(t * 38.0) * 28.0
    tone = np.sin(2 * math.pi * (freq + vibrato) * t)
    over = np.sin(2 * math.pi * (freq * 1.97) * t) * 0.35
    noise = white(len(t), 17) * 0.16
    return (tone + over + noise) * env * 0.72


# --- Stage ambience -----------------------------------------------------------

def _stereo_pan(mono: np.ndarray, pan: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    pan = np.clip(pan, -1.0, 1.0)
    left = mono * np.cos((pan + 1.0) * math.pi * 0.25)
    right = mono * np.sin((pan + 1.0) * math.pi * 0.25)
    return left, right


def ambience_mansion() -> tuple[np.ndarray, np.ndarray]:
    extra = AMBIENCE_SECONDS + LOOP_XFADE_S
    t = t_axis(extra)
    n = len(t)
    sweep = 380.0 + 160.0 * np.sin(2 * math.pi * t / 9.0)
    wind_l = bandpass(pink(n, 201), 220.0, 540.0)
    wind_r = bandpass(pink(n, 202), 230.0, 520.0)
    howl = 0.55 + 0.45 * np.sin(2 * math.pi * t / 9.0 + 0.4)
    left = wind_l * howl * 0.55
    right = wind_r * howl * 0.55
    creak_rng = rng_for(203)
    for at in (2.4, 7.1, 13.8, 19.6):
        creak_t = t_axis(0.35)
        freq = 180.0 + creak_rng.uniform(-20.0, 30.0)
        creak = np.sin(2 * math.pi * freq * creak_t) * np.sin(np.clip(creak_t / 0.35, 0, 1) * math.pi) * 0.12
        mix_at(left, creak, at, 1.0)
        mix_at(right, creak, at + 0.02, 0.8)
    thunder_t = t_axis(2.4)
    rumble = lowpass(brown(len(thunder_t), 204), 90.0) * np.sin(np.clip(thunder_t / 2.4, 0, 1) * math.pi) * 0.35
    mix_at(left, rumble, 10.5, 1.0)
    mix_at(right, rumble, 10.55, 0.92)
    # Gentle sweep motion so the dual beds do not sit still.
    left *= 0.85 + 0.15 * np.sin(2 * math.pi * sweep / 800.0)
    right *= 0.85 + 0.15 * np.cos(2 * math.pi * sweep / 820.0)
    return loop_crossfade(highpass(left, 40.0), highpass(right, 40.0))


def ambience_chapel() -> tuple[np.ndarray, np.ndarray]:
    extra = AMBIENCE_SECONDS + LOOP_XFADE_S
    t = t_axis(extra)
    n = len(t)
    breeze_l = bandpass(pink(n, 301), 180.0, 900.0) * (0.4 + 0.2 * np.sin(2 * math.pi * t / 7.0))
    breeze_r = bandpass(pink(n, 302), 190.0, 860.0) * (0.4 + 0.2 * np.cos(2 * math.pi * t / 7.5))
    drone = np.sin(2 * math.pi * 65.0 * t) * 0.12
    left = breeze_l * 0.5 + drone
    right = breeze_r * 0.5 + drone * 0.96
    for at in (1.5, 13.5):
        bell_t = t_axis(3.2)
        bell = (
            np.sin(2 * math.pi * 146.83 * bell_t) * 0.22  # D3
            + np.sin(2 * math.pi * 220.00 * bell_t) * 0.16  # A3
            + np.sin(2 * math.pi * 349.23 * bell_t) * 0.10  # F4
        ) * np.exp(-bell_t * 1.15)
        mix_at(left, bell, at, 0.9)
        mix_at(right, bell, at + 0.03, 1.0)
    return loop_crossfade(left, right)


def ambience_orchard() -> tuple[np.ndarray, np.ndarray]:
    extra = AMBIENCE_SECONDS + LOOP_XFADE_S
    t = t_axis(extra)
    n = len(t)
    leaves = bandpass(pink(n, 401), 1800.0, 4500.0)
    pan = 0.65 * np.sin(2 * math.pi * t / 5.5)
    left, right = _stereo_pan(leaves * (0.22 + 0.1 * np.sin(2 * math.pi * t / 3.2)), pan)
    cricket_rng = rng_for(402)
    for at in (1.2, 3.8, 6.4, 9.1, 12.0, 15.7, 18.9, 22.2):
        chirp_t = t_axis(0.09)
        chirp = np.sin(2 * math.pi * 4100.0 * chirp_t) * np.sin(np.clip(chirp_t / 0.09, 0, 1) * math.pi)
        chirp *= 0.08 + 0.04 * cricket_rng.random()
        side = -0.7 if cricket_rng.random() < 0.5 else 0.7
        cl, cr = _stereo_pan(chirp, np.full_like(chirp, side))
        mix_at(left, cl, at, 1.0)
        mix_at(right, cr, at, 1.0)
    groan_t = t_axis(1.1)
    groan = np.sin(2 * math.pi * 92.0 * groan_t) * np.sin(np.clip(groan_t / 1.1, 0, 1) * math.pi) * 0.1
    mix_at(left, groan, 8.0, 1.0)
    mix_at(right, groan, 8.04, 0.85)
    mix_at(left, groan, 17.4, 0.8)
    mix_at(right, groan, 17.45, 1.0)
    return loop_crossfade(highpass(left, 80.0), highpass(right, 80.0))


def bishop_spawn() -> np.ndarray:
    # Detuned D-minor gothic organ chord (D2+A2+F3+C4) plus a low iron bell.
    t = t_axis(1.35)
    chord = (
        0.34 * np.sin(2 * math.pi * 73.42 * t)
        + 0.28 * np.sin(2 * math.pi * 110.00 * t)
        + 0.22 * np.sin(2 * math.pi * 174.61 * t)
        + 0.16 * np.sin(2 * math.pi * 261.63 * t)
        + 0.10 * np.sin(2 * math.pi * 74.10 * t)
    )
    chord *= np.clip(t / 0.08, 0.0, 1.0) * exp_env(t, 1.15)
    bell_t = t_axis(1.1)
    bell = np.sin(2 * math.pi * 196.0 * bell_t) * exp_env(bell_t, 3.4)
    bell += 0.35 * np.sin(2 * math.pi * 392.0 * bell_t) * exp_env(bell_t, 5.0)
    out = np.zeros_like(t)
    mix_at(out, chord, 0.0, 1.0)
    mix_at(out, bell, 0.04, 0.55)
    return out


def bishop_blast() -> np.ndarray:
    # 1.2s bellows inhale / rising fifth (D4->A4) into a 90 Hz brass slam.
    inhale_t = t_axis(1.2)
    hiss = bandpass(white(len(inhale_t), 901), 400.0, 2400.0) * np.linspace(0.05, 0.42, len(inhale_t))
    fifth = pitch_drop_sine(inhale_t, 293.66, 440.0) * np.linspace(0.08, 0.28, len(inhale_t))
    slam_t = t_axis(0.42)
    slam = np.sin(2 * math.pi * 90.0 * slam_t) * exp_env(slam_t, 7.5)
    slam += 0.28 * bandpass(white(len(slam_t), 902), 800.0, 3200.0) * exp_env(slam_t, 14.0)
    out = np.zeros(len(inhale_t) + len(slam_t) - int(0.04 * RATE))
    mix_at(out, hiss + fifth, 0.0, 1.0)
    mix_at(out, slam, 1.16, 1.0)
    return out


def bishop_shatter() -> np.ndarray:
    t = t_axis(1.15)
    out = np.zeros_like(t)
    rng = rng_for(910)
    for i, hz in enumerate((2480.0, 3120.0, 3860.0, 4520.0, 4780.0)):
        ct = t_axis(0.28)
        chime = np.sin(2 * math.pi * hz * ct) * exp_env(ct, 9.0 + i)
        mix_at(out, chime, 0.04 * i, 0.22)
    snap = white(int(0.08 * RATE), 911) * exp_env(t_axis(0.08), 28.0)
    mix_at(out, snap, 0.0, 0.45)
    clatter = bandpass(white(int(0.55 * RATE), 912), 180.0, 1400.0) * exp_env(t_axis(0.55), 6.0)
    mix_at(out, clatter, 0.12, 0.38)
    _ = rng
    return out


def generate_sfx() -> None:
    for name in GUN_SPECS:
        write_wav(name, gunshot(name))
    write_wav("hit_body", hit_body())
    write_wav("hit", hit_body())
    write_wav("hit_crit", hit_crit())
    write_wav("death_small", death_small())
    write_wav("death", death_small())
    write_wav("death_heavy", death_heavy())
    write_wav("rind_crack", rind_crack())
    write_wav("rind_burst", rind_burst(False))
    write_wav("rind_combo", rind_burst(True))
    write_wav("rind_chain", rind_chain())
    write_wav_loop("rind_fuse", rind_fuse())
    write_wav("gourd_burst", rind_burst(False))
    write_wav("gourd_carved", rind_burst(True))
    write_wav("xp_small", xp_chime("xp_small"))
    write_wav("xp_med", xp_chime("xp_med"))
    write_wav("xp_large", xp_chime("xp_large"))
    write_wav("xp_orb", xp_chime("xp_small"))
    write_wav("chime", xp_chime("xp_small"))
    write_wav("coin", coin())
    write_wav("zap", zap())
    write_wav("thunder", thunder())
    write_wav("censer", censer())
    write_wav("pumpkin", pumpkin())
    write_wav("organ", organ(False))
    write_wav("organ_chord", organ(True))
    write_wav("shot_chandelier", shot_chandelier())
    write_wav("chandelier_splat", chandelier_splat())
    write_wav("chandelier_reload", chandelier_reload())
    write_wav("shot_phonograph", shot_phonograph())
    write_wav("phonograph_ping", phonograph_ping())
    write_wav("phonograph_reload", phonograph_reload())
    write_wav("shot_toaster", shot_toaster())
    write_wav("toaster_ding", toaster_ding())
    write_wav("toaster_reload", toaster_reload())
    write_wav("reload_click", reload_click())
    write_wav("reload_clack", reload_clack())
    write_wav("reload", reload_full())
    write_wav("house", house())
    write_wav("wave", fanfare([523.25, 659.25, 783.99], 0.09))
    write_wav("win", fanfare([523.25, 659.25, 783.99, 1046.5], 0.12))
    write_wav("lose", fanfare([392.0, 311.13, 233.08], 0.16))
    write_wav("ability_flask", ability_tone(740.0, 0.22, 81))
    write_wav("ability_salt", ability_tone(520.0, 0.34, 82))
    write_wav("ability_spectral", ability_tone(310.0, 0.38, 83))
    write_wav("ability_lantern", ability_tone(660.0, 0.28, 84))
    write_wav("ability_prayer", prayer_bell())
    write_wav("trap_place", trap_place())
    write_wav("trap_snare", trap_snare())
    write_wav("chandelier_crash", chandelier_crash())
    write_wav("greenhouse_grow", greenhouse_grow())
    write_wav("moon_mirror", moon_mirror())
    write_wav("contraption_built", contraption_built())
    write_wav("bargain_accept", bargain_accept())
    write_wav("bargain_payout", bargain_payout())
    write_wav("flask_shatter", flask_shatter())
    write_wav("flask_hiss", flask_hiss())
    write_wav("prayer_bell", prayer_bell())
    write_wav("prayer_stagger", prayer_stagger())
    write_wav("salt_snag", salt_snag())
    write_wav("salt_flash", salt_flash())
    write_wav("shriek", shriek())
    write_wav("bishop_spawn", bishop_spawn())
    write_wav("bishop_blast", bishop_blast())
    write_wav("bishop_shatter", bishop_shatter())
    write_wav("meta_buy", meta_buy())
    write_wav("meta_unlock", meta_unlock())


def generate_ambience() -> None:
    mansion_l, mansion_r = ambience_mansion()
    write_ogg_stereo("ambience_mansion", mansion_l, mansion_r)
    shutil.copyfile(OUT / "ambience_mansion.ogg", OUT / "haunted_ambience.ogg")
    print("ogg haunted_ambience.ogg     copy of ambience_mansion.ogg")
    chapel_l, chapel_r = ambience_chapel()
    write_ogg_stereo("ambience_chapel", chapel_l, chapel_r)
    orchard_l, orchard_r = ambience_orchard()
    write_ogg_stereo("ambience_orchard", orchard_l, orchard_r)


def main() -> None:
    generate_sfx()
    generate_ambience()
    print("generated", OUT)


if __name__ == "__main__":
    main()
