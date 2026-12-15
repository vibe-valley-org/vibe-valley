#!/usr/bin/env python3
"""Genere les sons de Vibe Valley.

Tout est synthetise ici, sans echantillon externe : les fichiers produits sont
donc du contenu de l'equipe, utilisable sans licence tierce. Relancer ce script
regenere exactement les memes fichiers, puis Godot les reimporte.

Utilisation, depuis la racine du depot :
    python3 tools/generate_audio.py

Sortie : game/assets/audio/sfx/*.wav et game/assets/audio/music/*.ogg
"""

from __future__ import annotations

import math
import shutil
import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np

RATE = 44100
ROOT = Path(__file__).resolve().parent.parent
SFX_DIR = ROOT / "game" / "assets" / "audio" / "sfx"
MUSIC_DIR = ROOT / "game" / "assets" / "audio" / "music"


def _t(seconds: float) -> np.ndarray:
    return np.linspace(0.0, seconds, int(RATE * seconds), endpoint=False)


def _decay(t: np.ndarray, rate: float) -> np.ndarray:
    return np.exp(-t * rate)


def _attack(t: np.ndarray, seconds: float) -> np.ndarray:
    if seconds <= 0.0:
        return np.ones_like(t)
    return np.clip(t / seconds, 0.0, 1.0)


def _tone(
    freq: float, t: np.ndarray, harmonics: tuple[float, ...] = (1.0,)
) -> np.ndarray:
    signal = np.zeros_like(t)
    for index, gain in enumerate(harmonics, start=1):
        signal += gain * np.sin(2.0 * math.pi * freq * index * t)
    return signal


def _place(destination: np.ndarray, note: np.ndarray, start_seconds: float) -> None:
    """Additionne `note` dans `destination` a partir de `start_seconds`, sans depassement."""
    offset = int(RATE * start_seconds)
    if offset >= len(destination):
        return
    end = min(offset + len(note), len(destination))
    destination[offset:end] += note[: end - offset]


def _normalize(signal: np.ndarray, peak: float = 0.85) -> np.ndarray:
    maximum = float(np.max(np.abs(signal)))
    if maximum < 1e-9:
        return signal
    return signal * (peak / maximum)


def _fade_edges(signal: np.ndarray, seconds: float = 0.004) -> np.ndarray:
    count = max(1, int(RATE * seconds))
    if count * 2 >= len(signal):
        return signal
    ramp = np.linspace(0.0, 1.0, count)
    signal[:count] *= ramp
    signal[-count:] *= ramp[::-1]
    return signal


def _write_wav(path: Path, signal: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    samples = np.clip(signal, -1.0, 1.0)
    pcm = (samples * 32767.0).astype("<i2")
    with wave.open(str(path), "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes(pcm.tobytes())


def place() -> np.ndarray:
    """Poser un batiment : un thump court et un tic de matiere."""
    duration = 0.22
    t = _t(duration)
    body = _tone(118.0, t) * _decay(t, 26.0)
    body += 0.35 * _tone(74.0, t) * _decay(t, 20.0)
    click = np.random.default_rng(7).normal(0.0, 1.0, len(t)) * _decay(t, 150.0) * 0.25
    return _fade_edges(_normalize(body + click, 0.7))


def sell() -> np.ndarray:
    """Vente : deux notes qui montent, courtes, type piece qui tombe."""
    duration = 0.16
    t = _t(duration)
    signal = _tone(880.0, t, (1.0, 0.25)) * _decay(t, 34.0)
    shifted = _t(0.105)
    _place(signal, _tone(1320.0, shifted, (1.0, 0.2)) * _decay(shifted, 30.0), 0.055)
    return _fade_edges(_normalize(signal, 0.55))


def error() -> np.ndarray:
    """Refus : un buzz grave et sec."""
    duration = 0.26
    t = _t(duration)
    signal = np.sign(_tone(150.0, t)) * 0.5 + _tone(150.0, t) * 0.5
    signal *= _decay(t, 12.0)
    signal *= 1.0 + 0.08 * np.sin(2.0 * math.pi * 32.0 * t)
    return _fade_edges(_normalize(signal, 0.5))


def level_up() -> np.ndarray:
    """Niveau superieur : arpege de quatre notes."""
    duration = 0.52
    t = _t(duration)
    signal = np.zeros_like(t)
    for index, freq in enumerate((523.25, 659.25, 783.99, 1046.5)):
        start = index * 0.085
        local = _t(duration - start)
        note = (
            _tone(freq, local, (1.0, 0.3, 0.12))
            * _decay(local, 9.0)
            * _attack(local, 0.006)
        )
        _place(signal, note, start)
    return _fade_edges(_normalize(signal, 0.6))


def contract_win() -> np.ndarray:
    """Contrat reussi : petite fanfare de trois notes tenues."""
    duration = 0.72
    t = _t(duration)
    signal = np.zeros_like(t)
    for index, freq in enumerate((659.25, 830.61, 987.77)):
        start = index * 0.12
        local = _t(duration - start)
        note = (
            _tone(freq, local, (1.0, 0.4, 0.2))
            * _decay(local, 4.0)
            * _attack(local, 0.01)
        )
        _place(signal, note * (1.0 - index * 0.15), start)
    return _fade_edges(_normalize(signal, 0.6))


def alert() -> np.ndarray:
    """Evenement : deux bips qui appellent l'attention, sans agresser."""
    duration = 0.42
    t = _t(duration)
    signal = np.zeros_like(t)
    for index, freq in enumerate((740.0, 988.0)):
        start = index * 0.19
        local = _t(0.2)
        note = (
            _tone(freq, local, (1.0, 0.15))
            * _attack(local, 0.008)
            * _decay(local, 11.0)
        )
        _place(signal, note, start)
    return _fade_edges(_normalize(signal, 0.5))


def music_loop(variant: str = "garage") -> np.ndarray:
    """Boucle lo-fi corporate : pad, basse et batterie douce, une par acte."""
    moods = {
        "garage": {
            "bpm": 84.0,
            "chords": [
                (220.00, 261.63, 329.63, 392.00),
                (174.61, 220.00, 261.63, 329.63),
                (130.81, 164.81, 196.00, 246.94),
                (196.00, 246.94, 293.66, 329.63),
            ],
            "pad_gain": 0.16,
            "bass_gain": 0.10,
        },
        "openspace": {
            "bpm": 96.0,
            "chords": [
                (261.63, 329.63, 392.00, 493.88),
                (293.66, 349.23, 440.00, 523.25),
                (174.61, 220.00, 261.63, 329.63),
                (196.00, 246.94, 293.66, 392.00),
            ],
            "pad_gain": 0.14,
            "bass_gain": 0.09,
        },
        "datacenter": {
            "bpm": 72.0,
            "chords": [
                (146.83, 174.61, 220.00, 261.63),
                (116.54, 146.83, 174.61, 220.00),
                (174.61, 220.00, 261.63, 349.23),
                (130.81, 164.81, 196.00, 261.63),
            ],
            "pad_gain": 0.18,
            "bass_gain": 0.12,
        },
    }
    mood = moods.get(variant, moods["garage"])
    bpm = mood["bpm"]
    beat = 60.0 / bpm
    bars = 8
    duration = beat * 4.0 * bars
    t = _t(duration)
    signal = np.zeros_like(t)

    chords = mood["chords"]
    bar_length = beat * 4.0
    for bar in range(bars):
        chord = chords[bar % len(chords)]
        start = bar * bar_length
        local = _t(bar_length)
        pad = np.zeros_like(local)
        for freq in chord:
            pad += _tone(freq, local, (1.0, 0.22, 0.08))
            pad += 0.5 * _tone(freq * 1.003, local, (1.0, 0.15))
        pad *= _attack(local, 0.09) * (1.0 - 0.35 * np.linspace(0.0, 1.0, len(local)))
        _place(signal, pad * float(mood["pad_gain"]), start)

        bass = _tone(chord[0] * 0.5, local, (1.0, 0.3)) * _decay(local, 2.4)
        _place(signal, bass * float(mood["bass_gain"]), start)

    # Percussion : grosse caisse sur les temps, charleston sur les contretemps.
    for index in range(int(bars * 4)):
        start = index * beat
        offset = int(RATE * start)
        if offset >= len(signal):
            break
        local = _t(min(0.28, duration - start))
        kick = _tone(58.0, local) * _decay(local, 16.0)
        _place(signal, kick * 0.22, start)
        hat_start = start + beat * 0.5
        if hat_start < duration:
            rng = np.random.default_rng(index)
            hat = rng.normal(0.0, 1.0, int(RATE * 0.05)) * _decay(_t(0.05), 90.0)
            _place(signal, hat * 0.045, hat_start)

    # Souffle de vinyle, tres bas, pour arrondir les attaques.
    rng = np.random.default_rng(11)
    vinyl = rng.normal(0.0, 1.0, len(t))
    kernel = np.ones(24) / 24.0
    vinyl = np.convolve(vinyl, kernel, mode="same")
    signal += vinyl * 0.012

    return _normalize(signal, 0.55)


def _encode_ogg(source: Path, target: Path) -> bool:
    if shutil.which("ffmpeg") is None:
        return False
    target.parent.mkdir(parents=True, exist_ok=True)
    completed = subprocess.run(
        [
            "ffmpeg",
            "-y",
            "-loglevel",
            "error",
            "-i",
            str(source),
            "-c:a",
            "libvorbis",
            "-q:a",
            "4",
            str(target),
        ],
        check=False,
    )
    return completed.returncode == 0


def main() -> int:
    SFX_DIR.mkdir(parents=True, exist_ok=True)
    MUSIC_DIR.mkdir(parents=True, exist_ok=True)

    for name, builder in (
        ("place", place),
        ("sell", sell),
        ("error", error),
        ("level_up", level_up),
        ("contract_win", contract_win),
        ("alert", alert),
    ):
        path = SFX_DIR / f"{name}.wav"
        _write_wav(path, builder())
        print(f"sfx {path.relative_to(ROOT)}")

    with tempfile.TemporaryDirectory() as folder:
        for variant, filename in (
            ("garage", "music_loop.ogg"),
            ("openspace", "music_openspace.ogg"),
            ("datacenter", "music_datacenter.ogg"),
        ):
            music_wav = Path(folder) / f"{variant}.wav"
            _write_wav(music_wav, music_loop(variant))
            target = MUSIC_DIR / filename
            if _encode_ogg(music_wav, target):
                print(f"music {target.relative_to(ROOT)}")
            else:
                fallback = MUSIC_DIR / filename.replace(".ogg", ".wav")
                shutil.copyfile(music_wav, fallback)
                print(f"music {fallback.relative_to(ROOT)} (ffmpeg absent)")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
