#!/usr/bin/env python3
"""Makes the soft game sounds of the app (BK-132) by pure synthesis.

No samples, no recordings, no network: every sound is a sum of decaying sine
partials (a soft marimba bar or a small bell) with a rounded attack.

    python3 design/explorations/2026-12-22_game_sounds/make_sounds.py

Needs numpy and ffmpeg (libmp3lame). Writes the MP3 files to
apps/binaa_app/assets/audio/sfx/ and the measured loudness, next to the
voice clips of the app, to measurements.json beside this script.
"""

import json
import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np

RATE = 44100
HERE = Path(__file__).resolve().parent
APP = HERE.parents[2] / "apps" / "binaa_app" / "assets"
OUT = APP / "audio" / "sfx"

# (frequency ratio, level, decay time in s at 440 Hz)
MARIMBA = [(1.0, 1.0, 0.20), (3.93, 0.10, 0.05), (2.0, 0.06, 0.10)]
BELL = [(1.0, 1.0, 0.38), (2.0, 0.22, 0.24), (3.0, 0.07, 0.12)]

NOTE = {
    "D4": 293.66, "A4": 440.00, "C5": 523.25, "E5": 659.26, "G5": 783.99,
    "A5": 880.00, "C6": 1046.50, "D6": 1174.66,
}

# name: (peak in dBFS, length in s, attack in s, voice, [(start, note, level)])
SOUNDS = {
    # One small wooden tap: the app felt the finger.
    "touch": (-24, 0.16, 0.006, MARIMBA, [(0, "A4", 1)]),
    # Two notes up: found it.
    "match": (-18, 0.65, 0.010, MARIMBA, [(0, "C5", 0.8), (0.13, "G5", 1)]),
    # One low open fifth, neither up nor down: neutral, never a buzzer.
    "try_again": (-22, 0.50, 0.018, MARIMBA, [(0, "D4", 1), (0, "A4", 0.45)]),
    # A short calm arpeggio: the game is finished.
    "game_end": (-18, 1.40, 0.012, MARIMBA,
                 [(0, "C5", 0.8), (0.16, "E5", 0.8), (0.32, "G5", 0.9),
                  (0.50, "C6", 1)]),
    # Small bells: a new sticker.
    "sticker": (-19, 1.60, 0.012, BELL,
                [(0, "G5", 0.8), (0.18, "A5", 0.8), (0.36, "D6", 1)]),
}


def note(freq, length, attack, partials):
    t = np.arange(int(length * RATE)) / RATE
    out = np.zeros_like(t)
    for ratio, level, decay in partials:
        # Higher notes and partials fade faster, as on a real bar.
        tau = decay * (440 / freq) ** 0.35
        out += level * np.exp(-t / tau) * np.sin(2 * np.pi * freq * ratio * t)
    rise = min(len(t), int(attack * RATE))
    out[:rise] *= 0.5 - 0.5 * np.cos(np.pi * np.arange(rise) / rise)
    return out


def render(peak_db, length, attack, partials, notes):
    out = np.zeros(int(length * RATE))
    for start, name, level in notes:
        at = int(start * RATE)
        tone = note(NOTE[name], length - start, attack, partials)
        out[at:at + len(tone)] += level * tone[: len(out) - at]
    fade = int(min(0.12, length * 0.4) * RATE)
    out[-fade:] *= 0.5 + 0.5 * np.cos(np.pi * np.arange(fade) / fade)
    return out / np.abs(out).max() * 10 ** (peak_db / 20)


def encode(samples, target):
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / "sound.wav"
        with wave.open(str(wav), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes((samples * 32767).round().astype("<i2").tobytes())
        subprocess.run(
            ["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-map_metadata",
             "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a",
             "libmp3lame", "-b:a", "64k", str(target)],
            check=True,
        )


def measure(path):
    """Peak and loudest 50 ms (RMS), in dBFS, of the encoded file."""
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", str(path), "-f", "s16le", "-ac", "1",
         "-ar", str(RATE), "-"],
        check=True, capture_output=True,
    ).stdout
    x = np.frombuffer(raw, "<i2") / 32768
    size = int(0.05 * RATE)
    blocks = [x[i:i + size] for i in range(0, max(1, len(x) - size), size // 2)]
    rms = max(np.sqrt(np.mean(b ** 2)) for b in blocks)
    return {
        "peakDb": round(float(20 * np.log10(np.abs(x).max())), 1),
        "loudest50msDb": round(float(20 * np.log10(rms)), 1),
        "seconds": round(len(x) / RATE, 2),
    }


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    sounds = {}
    for name, spec in SOUNDS.items():
        target = OUT / f"{name}.mp3"
        encode(render(*spec), target)
        sounds[name] = {**measure(target), "bytes": target.stat().st_size}
    voices = [
        measure(p)
        for folder in ["audio/ar", "audio/en", "content/ar/audio/instr",
                       "content/en/audio/instr"]
        for p in sorted((APP / folder).glob("*.mp3"))
    ]
    quietest = {k: min(v[k] for v in voices) for k in
                ("peakDb", "loudest50msDb")}
    loudest = max(s["loudest50msDb"] for s in sounds.values())
    report = {
        "sounds": sounds,
        "voices": {
            "clips": len(voices),
            "quietest": quietest,
            "medianLoudest50msDb": round(float(np.median(
                [v["loudest50msDb"] for v in voices])), 1),
        },
        "loudestSoundBelowQuietestVoiceDb": round(
            quietest["loudest50msDb"] - loudest, 1),
    }
    (HERE / "measurements.json").write_text(
        json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
