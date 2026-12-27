#!/usr/bin/env python3
"""Build HauntedShooter combat WAVs from verified CC0 recordings.

Downloads (when missing) the Free Firearm SFX Library takes, OpenGameArt CC0
packs, and the Kenney impact mirror, then writes 44.1 kHz mono 16-bit WAVs
into assets/audio/. Gunshots are trimmed to ~0.3-0.6 s and peak-normalized
near -1 dBFS so the transient crest stays intact.

    python3 tools/import_cc0_combat_audio.py
"""
from __future__ import annotations

import math
import shutil
import subprocess
import urllib.request
import wave
import zipfile
from pathlib import Path

import numpy as np
from scipy import signal

RATE = 44100
PEAK = 10.0 ** (-1.0 / 20.0)
ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "audio"
CACHE = Path("/tmp/cc0")
UA = "Mozilla/5.0 (compatible; HauntedShooterAudioImport/1.0)"

FF = "https://raw.githubusercontent.com/buddingmonkey/FreeFirearmsSFXLibrary/main"
KENNEY_DIR = CACHE / "extract/kenney/kenney-impact-sounds-for-godot-main/addons/kenney impact sounds"


def fetch(url: str, dest: Path) -> Path:
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.is_file() and dest.stat().st_size > 0:
        return dest
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=120) as resp, dest.open("wb") as out:
        shutil.copyfileobj(resp, out)
    return dest


def extract_archives() -> None:
    mapping = [
        (CACHE / "kenney/kenney.zip", CACHE / "extract/kenney", "zip"),
        (CACHE / "oga/shotgunsounds.zip", CACHE / "extract/shotgunsounds", "zip"),
        (CACHE / "oga/qubodupImpact.7z", CACHE / "extract/qubodupImpact", "7z"),
        (CACHE / "oga/qubodupPunch.7z", CACHE / "extract/qubodupPunch", "7z"),
        (CACHE / "oga/hits_and_punches.7z", CACHE / "extract/hits", "7z"),
        (CACHE / "oga/wet_squish.7z", CACHE / "extract/wet", "7z"),
        (CACHE / "oga/wet_breaks.zip", CACHE / "extract/wet_breaks", "zip"),
        (CACHE / "oga/bones_rattle.zip", CACHE / "extract/bones", "zip"),
        (CACHE / "oga/wood_metal.zip", CACHE / "extract/wood_metal", "zip"),
        (CACHE / "oga/sfx_breaking_and_falling.zip", CACHE / "extract/breaking", "zip"),
        (CACHE / "oga/swishes.zip", CACHE / "extract/swishes", "zip"),
        (CACHE / "oga/weapons-apparel.zip", CACHE / "extract/apparel", "zip"),
    ]
    for archive, dest, kind in mapping:
        dest.mkdir(parents=True, exist_ok=True)
        if any(dest.rglob("*.*")):
            continue
        if kind == "zip":
            with zipfile.ZipFile(archive) as zf:
                zf.extractall(dest)
        else:
            subprocess.check_call(["7z", "x", "-y", f"-o{dest}", str(archive)], stdout=subprocess.DEVNULL)


def download_sources() -> None:
    guns = {
        "A_42P.wav": f"{FF}/Prepared%20SFX/1911/A_42P.wav",
        "A_34P.wav": f"{FF}/Prepared%20SFX/1911/A_34P.wav",
        "X_39P.wav": f"{FF}/Prepared%20SFX/Walther%20PPQ/X_39P.wav",
        "X_31P.wav": f"{FF}/Prepared%20SFX/Walther%20PPQ/X_31P.wav",
        "F_47P.wav": f"{FF}/Prepared%20SFX/Bersa/F_47P.wav",
        "F_41P.wav": f"{FF}/Prepared%20SFX/Bersa/F_41P.wav",
        "V_27P.wav": f"{FF}/Prepared%20SFX/Smith%20&%20Wesson%20642/V_27P.wav",
        "V_22P.wav": f"{FF}/Prepared%20SFX/Smith%20&%20Wesson%20642/V_22P.wav",
        "S_14P.wav": f"{FF}/Prepared%20SFX/Ruger%20Single%20Six/S_14P.wav",
        "S_11P.wav": f"{FF}/Prepared%20SFX/Ruger%20Single%20Six/S_11P.wav",
        "G_31P.wav": f"{FF}/Prepared%20SFX/Carl%20Gustav%20M45/G_31P.wav",
        "G_20P.wav": f"{FF}/Prepared%20SFX/Carl%20Gustav%20M45/G_20P.wav",
        "P_30P.wav": f"{FF}/Prepared%20SFX/PPSh/P_30P.wav",
        "P_16P.wav": f"{FF}/Prepared%20SFX/PPSh/P_16P.wav",
        "K_22P.wav": f"{FF}/Prepared%20SFX/Model%2012/K_22P.wav",
        "K_17P.wav": f"{FF}/Prepared%20SFX/Model%2012/K_17P.wav",
        "O_21P.wav": f"{FF}/Prepared%20SFX/Nova/O_21P.wav",
        "O_17P.wav": f"{FF}/Prepared%20SFX/Nova/O_17P.wav",
        "I_22P.wav": f"{FF}/Prepared%20SFX/Marlin%20336/I_22P.wav",
        "I_17P.wav": f"{FF}/Prepared%20SFX/Marlin%20336/I_17P.wav",
        "M_21P.wav": f"{FF}/Prepared%20SFX/Mosin%20Nagant/M_21P.wav",
        "M_26P.wav": f"{FF}/Prepared%20SFX/Mosin%20Nagant/M_26P.wav",
        "N_30P.wav": f"{FF}/Prepared%20SFX/Mossberg/N_30P.wav",
        "N_26P.wav": f"{FF}/Prepared%20SFX/Mossberg/N_26P.wav",
        "A_42.wav": f"{FF}/Master%20Tracks/1911/A_42.wav",
        "A_41.wav": f"{FF}/Master%20Tracks/1911/A_41.wav",
        "X_39.wav": f"{FF}/Master%20Tracks/Walther%20PPQ/X_39.wav",
        "G_31.wav": f"{FF}/Master%20Tracks/Carl%20Gustav%20M45_Swedish%20K/G_31.wav",
        "P_30.wav": f"{FF}/Master%20Tracks/PPSh/P_30.wav",
        "M_21.wav": f"{FF}/Master%20Tracks/Mosin%20Nagant/M_21.wav",
        "K_22.wav": f"{FF}/Master%20Tracks/Model%2012/K_22.wav",
        "V_27.wav": f"{FF}/Master%20Tracks/Smith%20&%20Wesson%20642/V_27.wav",
    }
    mech = {
        "A_4.wav": f"{FF}/Master%20Tracks/1911/A_4.wav",
        "A_15.wav": f"{FF}/Master%20Tracks/1911/A_15.wav",
        "A_19.wav": f"{FF}/Master%20Tracks/1911/A_19.wav",
        "V_0.wav": f"{FF}/Master%20Tracks/Smith%20&%20Wesson%20642/V_0.wav",
        "V_1.wav": f"{FF}/Master%20Tracks/Smith%20&%20Wesson%20642/V_1.wav",
        "V_4.wav": f"{FF}/Master%20Tracks/Smith%20&%20Wesson%20642/V_4.wav",
        "K_6.wav": f"{FF}/Master%20Tracks/Model%2012/K_6.wav",
        "K_13.wav": f"{FF}/Master%20Tracks/Model%2012/K_13.wav",
        "G_8.wav": f"{FF}/Master%20Tracks/Carl%20Gustav%20M45_Swedish%20K/G_8.wav",
        "P_6.wav": f"{FF}/Master%20Tracks/PPSh/P_6.wav",
    }
    oga = {
        "reload.wav": "https://opengameart.org/sites/default/files/reload.wav",
        "shotguncock_0.wav": "https://opengameart.org/sites/default/files/shotguncock_0.wav",
        "shotgunsounds.zip": "https://opengameart.org/sites/default/files/shotgunsounds.zip",
        "clipload1.wav": "https://opengameart.org/sites/default/files/clipload1.wav",
        "clipload2.wav": "https://opengameart.org/sites/default/files/clipload2.wav",
        "qubodupImpact.7z": "https://opengameart.org/sites/default/files/qubodupImpact.7z",
        "qubodupPunch.7z": "https://opengameart.org/sites/default/files/qubodupPunch.7z",
        "hits_and_punches.7z": "https://opengameart.org/sites/default/files/independent_nu_ljudbank-hits_and_punches.7z",
        "wet_squish.7z": "https://opengameart.org/sites/default/files/independent_nu_ljudbank-wet_squish_slurp_impacts.7z",
        "wet_breaks.zip": "https://opengameart.org/sites/default/files/wet_breaks.zip",
        "bones_rattle.zip": "https://opengameart.org/sites/default/files/bones_rattle.zip",
        "wood_metal.zip": "https://opengameart.org/sites/default/files/100-CC0-wood-metal-SFX.zip",
        "sfx_breaking_and_falling.zip": "https://opengameart.org/sites/default/files/sfx_breaking_and_falling.zip",
        "swishes.zip": "https://opengameart.org/sites/default/files/swishes.zip",
        "weapons-apparel.zip": "https://opengameart.org/sites/default/files/weapons-apparel.zip",
        "spark.wav": "https://opengameart.org/sites/default/files/spark.wav",
        "continuousspark.wav": "https://opengameart.org/sites/default/files/continuousspark.wav",
    }
    for name, url in guns.items():
        fetch(url, CACHE / "guns" / name)
    for name, url in mech.items():
        fetch(url, CACHE / "mech" / name)
    for name, url in oga.items():
        fetch(url, CACHE / "oga" / name)
    fetch(
        "https://github.com/Boyquotes/kenney-impact-sounds-for-godot/archive/refs/heads/main.zip",
        CACHE / "kenney/kenney.zip",
    )
    extract_archives()


def decode_mono(path: Path) -> np.ndarray:
    tmp = CACHE / "decode" / (path.stem + ".f32")
    tmp.parent.mkdir(parents=True, exist_ok=True)
    subprocess.check_call(
        [
            "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
            "-i", str(path), "-ac", "1", "-ar", str(RATE), "-f", "f32le", str(tmp),
        ]
    )
    samples = np.fromfile(tmp, dtype="<f4").astype(np.float64)
    tmp.unlink(missing_ok=True)
    return np.nan_to_num(samples, nan=0.0, posinf=0.0, neginf=0.0)


def fade(samples: np.ndarray, fade_in: float = 0.002, fade_out: float = 0.018) -> np.ndarray:
    out = np.array(samples, dtype=np.float64, copy=True)
    n_in = min(len(out) // 3, max(1, int(RATE * fade_in)))
    n_out = min(len(out) // 3, max(1, int(RATE * fade_out)))
    if n_in > 1:
        out[:n_in] *= np.linspace(0.0, 1.0, n_in)
    if n_out > 1:
        out[-n_out:] *= np.linspace(1.0, 0.0, n_out)
    return out


def peak_normalize(samples: np.ndarray, peak: float = PEAK) -> np.ndarray:
    mag = float(np.max(np.abs(samples))) if len(samples) else 0.0
    if mag < 1e-9:
        return samples
    return samples * (peak / mag)


def onset_index(samples: np.ndarray, ratio: float = 0.12) -> int:
    if len(samples) == 0:
        return 0
    peak = float(np.max(np.abs(samples)))
    if peak < 1e-9:
        return 0
    thresh = peak * ratio
    hits = np.flatnonzero(np.abs(samples) >= thresh)
    if len(hits) == 0:
        return 0
    start = int(hits[0])
    pre = int(RATE * 0.004)
    return max(0, start - pre)


def trim_from_onset(samples: np.ndarray, seconds: float, ratio: float = 0.12) -> np.ndarray:
    start = onset_index(samples, ratio)
    n = max(1, int(round(RATE * seconds)))
    clip = samples[start : start + n]
    if len(clip) < n:
        clip = np.pad(clip, (0, n - len(clip)))
    return clip


def highpass(samples: np.ndarray, hz: float, order: int = 2) -> np.ndarray:
    if len(samples) < 16:
        return samples
    sos = signal.butter(order, hz, btype="highpass", fs=RATE, output="sos")
    return signal.sosfilt(sos, samples)


def band_energy(samples: np.ndarray, lo: float, hi: float) -> float:
    if len(samples) < 32:
        return 0.0
    spec = np.abs(np.fft.rfft(samples * np.hanning(len(samples)))) ** 2
    freqs = np.fft.rfftfreq(len(samples), 1.0 / RATE)
    mask = (freqs >= lo) & (freqs < hi)
    return float(np.sum(spec[mask]))


def write_wav(name: str, samples: np.ndarray) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    mastered = peak_normalize(fade(samples))
    pcm = np.clip(np.round(mastered * 32767.0), -32767, 32767).astype("<i2")
    path = OUT / f"{name}.wav"
    with wave.open(str(path), "w") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes(pcm.tobytes())
    crack = band_energy(mastered, 1000.0, 4000.0)
    sub = band_energy(mastered, 20.0, 200.0)
    total = crack + sub + band_energy(mastered, 200.0, 1000.0) + band_energy(mastered, 4000.0, 16000.0) + 1e-12
    peak_db = 20.0 * math.log10(max(float(np.max(np.abs(mastered))), 1e-12))
    print(
        f"wav {name:22} {len(pcm) / RATE:5.3f}s peak={peak_db:5.2f} dBFS  "
        f"1-4kHz={100.0 * crack / total:4.1f}%  <200Hz={100.0 * sub / total:4.1f}%"
    )


ORIG = CACHE / "orig_wacky"


def snapshot_wacky() -> None:
    ORIG.mkdir(parents=True, exist_ok=True)
    for name in [
        "shot_chandelier", "shot_phonograph", "shot_toaster", "censer", "pumpkin",
        "organ", "organ_chord", "chandelier_reload", "phonograph_reload",
        "toaster_reload", "chandelier_splat", "toaster_ding", "phonograph_ping",
    ]:
        src = OUT / f"{name}.wav"
        dest = ORIG / f"{name}.wav"
        if src.is_file() and not dest.is_file():
            shutil.copyfile(src, dest)


def load_game_wav(name: str) -> np.ndarray:
    path = ORIG / f"{name}.wav"
    if not path.is_file():
        path = OUT / f"{name}.wav"
    with wave.open(str(path), "r") as handle:
        raw = handle.readframes(handle.getnframes())
        ch = handle.getnchannels()
    samples = np.frombuffer(raw, dtype="<i2").astype(np.float64) / 32767.0
    if ch > 1:
        samples = samples.reshape(-1, ch).mean(axis=1)
    return samples


def mix_at(base: np.ndarray, overlay: np.ndarray, gain: float, delay_s: float = 0.0) -> np.ndarray:
    delay = int(RATE * delay_s)
    n = max(len(base), delay + len(overlay))
    out = np.zeros(n, dtype=np.float64)
    out[: len(base)] += base
    out[delay : delay + len(overlay)] += overlay * gain
    return out


def layer_character(base: np.ndarray, overlay: np.ndarray, overlay_gain: float = 0.95) -> np.ndarray:
    # Keep the wacky signature, but carve the sub mud so the recorded crack survives peak normalize.
    body = highpass(base, 260.0, 4) * 0.42
    crack = peak_normalize(overlay, 0.95)
    return mix_at(body, crack, overlay_gain)


def render_shot(src: Path, seconds: float) -> np.ndarray:
    clip = trim_from_onset(decode_mono(src), seconds, 0.10)
    clip = highpass(clip, 40.0)
    return clip


def render_mech(src: Path, seconds: float) -> np.ndarray:
    clip = trim_from_onset(decode_mono(src), seconds, 0.08)
    return highpass(clip, 80.0)


def render_hit(src: Path, seconds: float, hp: float = 60.0) -> np.ndarray:
    clip = trim_from_onset(decode_mono(src), seconds, 0.10)
    return highpass(clip, hp)


def kenney(name: str) -> Path:
    return KENNEY_DIR / name


def build() -> None:
    download_sources()
    snapshot_wacky()
    g = CACHE / "guns"
    m = CACHE / "mech"
    o = CACHE / "oga"
    punch = CACHE / "extract/qubodupPunch/qubodupPunch"
    impact = CACHE / "extract/qubodupImpact/qubodupImpact"
    hits = CACHE / "extract/hits/hits"
    wet = CACHE / "extract/wet/impsplat"
    bones = CACHE / "extract/bones"
    wood = CACHE / "extract/wood_metal"
    breaking = CACHE / "extract/breaking"
    swish = CACHE / "extract/swishes/swishes"
    apparel = CACHE / "extract/apparel/sfx"
    sg = CACHE / "extract/shotgunsounds/ShotgunSounds"

    # Pistol
    write_wav("shot", render_shot(g / "A_42P.wav", 0.48))
    write_wav("shot_2", render_shot(g / "X_39P.wav", 0.46))
    write_wav("shot_3", render_shot(g / "F_47P.wav", 0.44))
    write_wav("shot_4", render_shot(g / "A_41.wav", 0.50))

    # Rifle
    write_wav("shot_rifle", render_shot(g / "M_21P.wav", 0.56))
    write_wav("shot_rifle_2", render_shot(g / "I_22P.wav", 0.54))
    write_wav("shot_rifle_3", render_shot(g / "M_26P.wav", 0.58))
    write_wav("shot_rifle_4", render_shot(g / "I_17P.wav", 0.52))

    # SMG
    write_wav("shot_smg", render_shot(g / "G_31P.wav", 0.34))
    write_wav("shot_smg_2", render_shot(g / "P_30P.wav", 0.32))
    write_wav("shot_smg_3", render_shot(g / "G_20P.wav", 0.36))
    write_wav("shot_smg_4", render_shot(g / "P_16P.wav", 0.34))

    # Shotgun / blunderbuss
    write_wav("shot_shotgun", render_shot(g / "K_22P.wav", 0.58))
    write_wav("shot_shotgun_2", render_shot(g / "O_21P.wav", 0.56))
    write_wav("shot_shotgun_3", render_shot(g / "K_17P.wav", 0.60))
    write_wav("shot_shotgun_4", render_shot(g / "N_30P.wav", 0.58))
    write_wav("shot_blunder", render_shot(g / "O_21P.wav", 0.60))
    write_wav("shot_blunder_2", render_shot(g / "N_30P.wav", 0.58))
    write_wav("shot_blunder_3", render_shot(g / "K_22.wav", 0.60))
    write_wav("shot_blunder_4", render_shot(g / "O_17P.wav", 0.56))

    # Revolver
    write_wav("shot_revolver", render_shot(g / "V_27P.wav", 0.50))
    write_wav("shot_revolver_2", render_shot(g / "S_14P.wav", 0.46))
    write_wav("shot_revolver_3", render_shot(g / "V_22P.wav", 0.52))
    write_wav("shot_revolver_4", render_shot(g / "S_11P.wav", 0.48))

    # Crossbow
    write_wav("shot_crossbow", render_mech(swish / "swish-4.wav", 0.32))
    write_wav("shot_crossbow_2", render_mech(swish / "swish-8.wav", 0.34))
    write_wav("shot_crossbow_3", render_mech(apparel / "arrow-grab-from-quiver-01.wav", 0.28))
    write_wav("shot_crossbow_4", render_mech(swish / "swish-11.wav", 0.36))

    # Tesla / zap
    spark = render_hit(o / "spark.wav", 0.28, 200.0)
    spark2 = render_hit(o / "continuousspark.wav", 0.30, 180.0)
    write_wav("zap", spark)
    write_wav("zap_2", spark2)
    write_wav("zap_3", peak_normalize(mix_at(spark, spark2, 0.45, 0.02)))
    write_wav("tesla", spark)
    write_wav("tesla_2", spark2)
    write_wav("tesla_3", peak_normalize(mix_at(spark2, spark, 0.55, 0.015)))

    # Reloads / handling
    write_wav("reload_click", render_mech(m / "A_4.wav", 0.42))
    write_wav("reload_click_2", render_mech(o / "clipload1.wav", 0.36))
    write_wav("reload_click_3", render_mech(m / "G_8.wav", 0.40))
    write_wav("reload_clack", render_mech(m / "A_15.wav", 0.38))
    write_wav("reload_clack_2", render_mech(o / "clipload2.wav", 0.32))
    write_wav("reload_clack_3", render_mech(o / "reload.wav", 0.55))
    write_wav("reload", render_mech(o / "reload.wav", 0.70))
    write_wav("reload_revolver", render_mech(m / "V_0.wav", 0.40))
    write_wav("reload_revolver_2", render_mech(m / "V_4.wav", 0.36))
    write_wav("reload_revolver_clack", render_mech(m / "V_1.wav", 0.38))
    write_wav("reload_shotgun", render_mech(m / "K_13.wav", 0.42))
    write_wav("reload_shotgun_2", render_mech(sg / "First Shell.mp3", 0.40))
    write_wav("reload_shotgun_clack", render_mech(m / "K_6.wav", 0.40))
    write_wav("reload_shotgun_clack_2", render_mech(o / "shotguncock_0.wav", 0.36))
    write_wav("reload_shotgun_clack_3", render_mech(sg / "Rack.mp3", 0.38))
    write_wav("reload_smg", render_mech(m / "P_6.wav", 0.40))
    write_wav("reload_smg_2", render_mech(m / "G_8.wav", 0.38))
    write_wav("reload_crossbow", render_mech(apparel / "arrow-return-to-quiver-01.wav", 0.34))
    write_wav("reload_crossbow_clack", render_mech(apparel / "quiver-leather-squeeze-06.wav", 0.32))
    write_wav("dry_fire", render_mech(m / "A_19.wav", 0.22))

    # Material hits
    write_wav("hit_body", render_hit(punch / "qubodupPunch01.flac", 0.28))
    write_wav("hit_body_2", render_hit(punch / "qubodupPunch03.flac", 0.26))
    write_wav("hit_body_3", render_hit(hits / "hit08.mp3.flac", 0.28))
    write_wav("hit_body_4", render_hit(kenney("impact_punch_medium_001.ogg"), 0.24))
    write_wav("hit", load_game_wav("hit_body"))
    write_wav("hit_flesh", render_hit(impact / "qubodupImpactMeat01.ogg", 0.30))
    write_wav("hit_flesh_2", render_hit(impact / "qubodupImpactMeat02.ogg", 0.28))
    write_wav("hit_flesh_3", render_hit(punch / "qubodupPunch05.flac", 0.26))
    write_wav("hit_bone", render_hit(bones / "2.ogg", 0.32, 120.0))
    write_wav("hit_bone_2", render_hit(CACHE / "extract/wet_breaks/Wet Break 3.wav", 0.30, 90.0))
    write_wav("hit_bone_3", render_hit(bones / "6.ogg", 0.34, 120.0))
    write_wav("hit_ethereal", render_hit(swish / "swish-2.wav", 0.30, 180.0))
    write_wav("hit_ethereal_2", render_hit(swish / "swish-6.wav", 0.32, 160.0))
    write_wav("hit_armor", render_hit(kenney("impact_metal_heavy_001.ogg"), 0.30, 80.0))
    write_wav("hit_armor_2", render_hit(wood / "metal_hit_01.ogg", 0.28, 80.0))
    write_wav("hit_armor_3", render_hit(impact / "qubodupImpactMetal.ogg", 0.30, 80.0))
    write_wav("hit_wet", render_hit(wet / "impactsplat03.mp3.flac", 0.32, 50.0))
    write_wav("hit_wet_2", render_hit(wet / "impactsplat06.mp3.flac", 0.30, 50.0))
    write_wav("hit_wet_3", render_hit(CACHE / "extract/wet_breaks/Wet Break 7.wav", 0.32, 50.0))
    write_wav("hit_crit", render_hit(breaking / "bfh1_hit_09.ogg", 0.22, 400.0))
    write_wav("hit_crit_2", render_hit(kenney("impact_glass_medium_002.ogg"), 0.20, 500.0))
    write_wav("hit_crit_3", render_hit(CACHE / "extract/wet_breaks/Wet Break 1.wav", 0.24, 300.0))

    # Deaths keep a recorded body, not a sub-only synth thud.
    write_wav("death_small", render_hit(hits / "hit21.mp3.flac", 0.42))
    write_wav("death", load_game_wav("death_small"))
    write_wav(
        "death_heavy",
        mix_at(render_hit(punch / "qubodupPunch02.flac", 0.46), render_hit(impact / "qubodupImpactMeat02.ogg", 0.42), 0.7),
    )

    # Layer recorded crack/mechanics under the wacky signature cues.
    crack = render_shot(g / "K_22P.wav", 0.28)
    pistol = render_shot(g / "A_42P.wav", 0.26)
    metal = render_hit(kenney("impact_metal_medium_002.ogg"), 0.22)
    punchy = render_hit(punch / "qubodupPunch04.flac", 0.22)
    wet_hit = render_hit(wet / "impactsplat02.mp3.flac", 0.24)
    write_wav("shot_chandelier", layer_character(load_game_wav("shot_chandelier"), crack, 1.05))
    write_wav("shot_phonograph", layer_character(load_game_wav("shot_phonograph"), pistol, 0.95))
    write_wav("shot_toaster", layer_character(load_game_wav("shot_toaster"), mix_at(metal, crack, 0.7), 1.0))
    write_wav("censer", layer_character(load_game_wav("censer"), metal, 0.85))
    write_wav("pumpkin", layer_character(load_game_wav("pumpkin"), wet_hit, 0.95))
    organ_crack = peak_normalize(mix_at(pistol, crack, 0.85), 0.98)
    write_wav("organ", mix_at(highpass(load_game_wav("organ"), 420.0, 4) * 0.14, organ_crack, 1.35))
    write_wav("organ_chord", mix_at(highpass(load_game_wav("organ_chord"), 420.0, 4) * 0.14, organ_crack, 1.32))
    write_wav("chandelier_reload", layer_character(load_game_wav("chandelier_reload"), render_mech(m / "A_4.wav", 0.30), 0.80))
    write_wav("phonograph_reload", layer_character(load_game_wav("phonograph_reload"), render_mech(m / "A_15.wav", 0.28), 0.75))
    write_wav("toaster_reload", layer_character(load_game_wav("toaster_reload"), metal, 0.85))
    write_wav("chandelier_splat", layer_character(load_game_wav("chandelier_splat"), wet_hit, 0.80))
    write_wav("toaster_ding", layer_character(load_game_wav("toaster_ding"), metal, 0.55))
    write_wav("phonograph_ping", layer_character(load_game_wav("phonograph_ping"), punchy, 0.50))


if __name__ == "__main__":
    build()
