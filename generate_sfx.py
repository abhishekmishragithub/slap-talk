#!/usr/bin/env python3
"""
Procedurally generate cartoon SFX as 24kHz mono WAVs (matches voice rate
so AVAudioPlayer doesn't have to resample). Self-contained — no SFX
licensing concerns.

Output: audio/sfx/{slap,fart,doorslam,rimshot,whoosh,wilhelm}.wav
"""

import math
import struct
import wave
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parent
SFX_DIR = ROOT / "audio" / "sfx"
SR = 24000


def write_wav(name: str, samples: list[float], gain: float = 0.85):
    SFX_DIR.mkdir(parents=True, exist_ok=True)
    path = SFX_DIR / f"{name}.wav"
    peak = max(abs(s) for s in samples) or 1.0
    norm = gain / peak
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        data = b"".join(struct.pack("<h", max(-32767, min(32767, int(s * norm * 32767))))
                        for s in samples)
        w.writeframes(data)
    print(f"  → {path.name}  ({len(samples)/SR:.2f}s, peak={peak:.3f})")


def slap(duration=0.18):
    """Cartoon SMACK — fast attack, low+high hit, quick decay."""
    n = int(duration * SR)
    out = []
    for i in range(n):
        t = i / SR
        env = math.exp(-t * 28)
        low  = math.sin(2 * math.pi * 90 * t) * 0.7
        mid  = math.sin(2 * math.pi * 1200 * t) * 0.5 * math.exp(-t * 60)
        click = (random.random() * 2 - 1) * math.exp(-t * 200) * 0.8
        out.append((low + mid + click) * env)
    return out


def fart(duration=0.45):
    """Low-frequency wobbly buzz with random pitch jitter."""
    n = int(duration * SR)
    out = []
    base = 90  # base hz
    phase = 0.0
    for i in range(n):
        t = i / SR
        # wobble pitch + add noise harmonics for realism
        f = base + 25 * math.sin(2 * math.pi * 6 * t) + random.gauss(0, 8)
        phase += 2 * math.pi * f / SR
        # square-ish wave
        s = 1.0 if math.sin(phase) > 0 else -1.0
        # add some noise
        s += (random.random() * 2 - 1) * 0.4
        env = (1 - math.exp(-t * 18)) * math.exp(-t * 3.5)
        out.append(s * env)
    return out


def doorslam(duration=0.7):
    """Low boom + reverberant tail."""
    n = int(duration * SR)
    out = []
    for i in range(n):
        t = i / SR
        boom = math.sin(2 * math.pi * 70 * t) * math.exp(-t * 6)
        crack = (random.random() * 2 - 1) * math.exp(-t * 30) * 0.5
        # tail reverb (simulated with multiple decaying echoes)
        tail = 0
        for delay in [0.05, 0.12, 0.22, 0.34]:
            if t > delay:
                tail += math.sin(2 * math.pi * 70 * (t - delay)) * \
                        math.exp(-(t - delay) * 8) * 0.3
        out.append(boom + crack + tail)
    return out


def rimshot(duration=0.35):
    """Ba-dum-tss style snare hit + cymbal."""
    n = int(duration * SR)
    out = []
    for i in range(n):
        t = i / SR
        # snare
        snare = (random.random() * 2 - 1) * math.exp(-t * 40)
        snare += math.sin(2 * math.pi * 200 * t) * math.exp(-t * 30) * 0.3
        # cymbal hit at 0.12s
        cy = 0
        if t > 0.12:
            ct = t - 0.12
            cy = (random.random() * 2 - 1) * math.exp(-ct * 6) * 0.6
        out.append(snare + cy)
    return out


def whoosh(duration=0.5):
    """Filtered noise sweep — for combo / build-up."""
    n = int(duration * SR)
    out = []
    prev = 0.0
    for i in range(n):
        t = i / SR
        n_sample = (random.random() * 2 - 1)
        # variable lowpass that rises then falls
        cutoff = 0.05 + 0.4 * math.sin(math.pi * t / duration)
        prev = prev * (1 - cutoff) + n_sample * cutoff
        env = math.sin(math.pi * t / duration)
        out.append(prev * env)
    return out


if __name__ == "__main__":
    print("generating SFX...")
    write_wav("slap", slap())
    write_wav("fart", fart())
    write_wav("doorslam", doorslam())
    write_wav("rimshot", rimshot())
    write_wav("whoosh", whoosh())
    print("done.")
