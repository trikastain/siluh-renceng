#!/usr/bin/env python3
"""Generates original ambient music and sound effects for Siluh Renceng.

Run with: python3 tools/gen_audio.py
Outputs OGG Vorbis files to assets/audio/music and assets/audio/sfx.
All audio is synthesized for this project.
"""

import math
import os
import subprocess
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio")
TMP = os.path.join(ROOT, "assets", "audio", "_tmp")
FFMPEG = "/home/flux/.hermes/tools/ffmpeg-9.0.1-linux-arm64/bin/ffmpeg"
SR = 44100
os.makedirs(os.path.join(OUT, "music"), exist_ok=True)
os.makedirs(os.path.join(OUT, "sfx"), exist_ok=True)
os.makedirs(TMP, exist_ok=True)

RNG = np.random.default_rng(42)


def mtof(m):
    return 440.0 * (2.0 ** ((m - 69) / 12.0))


def env_ads(n, attack=0.05, decay=0.1, release=0.3):
    a = max(1, int(attack * SR))
    r = min(n, max(1, int(release * SR)))
    e = np.ones(n, dtype=np.float32)
    if a > 1:
        e[:a] = np.linspace(0.0, 1.0, a, dtype=np.float32)
    if r > 1:
        e[-r:] *= np.linspace(1.0, 0.0, r, dtype=np.float32) ** 1.5
    return e


def env_exp(n, tau=0.25):
    return np.exp(-np.arange(n, dtype=np.float32) / (SR * tau)).astype(np.float32)


def add_note(L, R, start, dur, freq, amp=0.2, voice="sine", pan=0.0, vib=0.0, vib_rate=5.0):
    n = max(1, int(dur * SR))
    t = np.arange(n, dtype=np.float32) / SR
    if voice == "flute":
        phase = 2 * math.pi * freq * t + vib * np.sin(2 * math.pi * vib_rate * t) * t
        sig = np.sin(phase) + 0.20 * np.sin(2 * phase) + 0.06 * np.sin(3 * phase)
        env = env_ads(n, 0.08, 0.15, min(dur * 0.5, 0.5))
        sig *= env
    elif voice == "erhu":
        phase = 2 * math.pi * freq * t + vib * np.sin(2 * math.pi * vib_rate * t) * t
        sig = sum(np.sin((k + 1) * phase) / (k + 1.2) for k in range(7))
        env = env_ads(n, 0.06, 0.12, min(dur * 0.6, 0.7))
        sig *= env
    elif voice == "bell":
        sig = (np.sin(2 * math.pi * freq * t) * 0.7
               + np.sin(2 * math.pi * freq * 2.01 * t) * 0.22
               + np.sin(2 * math.pi * freq * 2.98 * t) * 0.10)
        sig *= env_exp(n, 0.6)
    elif voice == "pad":
        sig = sum(np.sin(2 * math.pi * freq * (1.0 + 0.0015 * d) * t) for d in (-1, 0, 1)) / 3.0
        env = env_ads(n, 0.8, 0.6, min(dur * 0.5, 1.2))
        sig *= env
    elif voice == "bass":
        sig = np.sin(2 * math.pi * freq * t) * 0.7 + np.sin(2 * math.pi * freq * 2 * t) * 0.18
        env = env_ads(n, 0.02, 0.1, min(dur * 0.7, 0.8))
        sig *= env
    elif voice == "pluck":
        sig = np.sin(2 * math.pi * freq * t) + 0.35 * np.sin(4 * math.pi * freq * t) + 0.12 * np.sin(6 * math.pi * freq * t)
        sig *= env_exp(n, 0.35)
    else:
        sig = np.sin(2 * math.pi * freq * t)
        sig *= env_ads(n, 0.02, 0.1, 0.3)
    sig = sig.astype(np.float32) * amp
    i0 = int(start * SR)
    i1 = min(len(L), i0 + n)
    if i1 <= i0:
        return
    n = i1 - i0
    pan = max(-0.9, min(0.9, pan))
    gl = math.sqrt(0.5 * (1 - pan))
    gr = math.sqrt(0.5 * (1 + pan))
    L[i0:i1] += sig[:n] * gl
    R[i0:i1] += sig[:n] * gr


def add_chord(L, R, start, dur, midis, amp=0.08, voice="pad", pan_spread=0.25):
    for i, m in enumerate(midis):
        pan = -pan_spread + (pan_spread * 2 * i / max(1, len(midis) - 1))
        add_note(L, R, start, dur, mtof(m), amp / max(1, len(midis) ** 0.55), voice, pan)


def kick(L, R, start, amp=0.5, tone=110.0, drop=0.18):
    n = int(0.45 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    f = tone * np.exp(-t * 22.0) + 42.0
    phase = 2 * np.pi * np.cumsum(f) / SR
    sig = np.sin(phase) * np.exp(-t * 6.5)
    sig += RNG.normal(0, 0.03, n).astype(np.float32) * np.exp(-t * 80)
    i0 = int(start * SR)
    i1 = min(len(L), i0 + n)
    if i1 > i0:
        L[i0:i1] += sig[: i1 - i0] * amp
        R[i0:i1] += sig[: i1 - i0] * amp


def taiko(L, R, start, amp=0.4):
    n = int(0.7 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    f = 130.0 * np.exp(-t * 14.0) + 55.0
    sig = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 4.0)
    sig += RNG.normal(0, 0.04, n).astype(np.float32) * np.exp(-t * 30)
    i0 = int(start * SR)
    i1 = min(len(L), i0 + n)
    if i1 > i0:
        L[i0:i1] += sig[: i1 - i0] * amp
        R[i0:i1] += sig[: i1 - i0] * amp * 0.9


def bell(L, R, start, freq, amp=0.12, pan=0.0):
    add_note(L, R, start, 3.0, freq, amp, "bell", pan, 0.0, 0.0)


def render(spec):
    bpm = spec["bpm"]
    bars = spec["bars"]
    beat = 60.0 / bpm
    total = bars * 4 * beat
    L = np.zeros(int(total * SR) + 2, dtype=np.float32)
    R = np.zeros_like(L)
    prog = spec["prog"]
    for i in range(bars):
        chord = prog[i % len(prog)]
        start = i * 4 * beat
        if spec.get("pad", True):
            add_chord(L, R, start, 4 * beat * 0.98, chord, spec.get("pad_amp", 0.10), "pad", spec.get("pad_spread", 0.3))
        if spec.get("bass", True):
            root = chord[0] - 12
            add_note(L, R, start, 3.6 * beat, mtof(root), spec.get("bass_amp", 0.14), "bass", 0.0)
        if spec.get("pluck"):
            # a quiet arpeggio
            for j, m in enumerate(chord[:3]):
                add_note(L, R, start + j * beat * 0.75, beat * 1.4, mtof(m + 12), spec.get("pluck_amp", 0.035), "pluck", -0.2 + j * 0.2)
    # melody patterns are relative to 8 bars
    pattern = spec["melody"]
    for rep in range(int(math.ceil(bars / 8.0))):
        for (bar, beat_off, midi, dur, voice, amp) in pattern:
            if rep * 8 + bar >= bars:
                continue
            start = (rep * 8 + bar) * 4 * beat + beat_off * beat
            add_note(L, R, start, dur * beat, mtof(midi), amp, voice, spec.get("melody_pan", -0.12), spec.get("vib", 0.0), spec.get("vib_rate", 5.0))
    # drums
    for i in range(bars):
        start = i * 4 * beat
        if spec.get("drums", "none") == "gentle":
            if i % 2 == 0:
                taiko(L, R, start, 0.12)
        elif spec.get("drums") == "drive":
            for b in range(4):
                if b in (0, 2):
                    taiko(L, R, start + b * beat, 0.22 if b == 0 else 0.15)
                else:
                    kick(L, R, start + b * beat, 0.10)
            kick(L, R, start + 3.5 * beat, 0.12)
        elif spec.get("drums") == "boss":
            for b in range(4):
                if b in (0, 2):
                    taiko(L, R, start + b * beat, 0.34)
                else:
                    kick(L, R, start + b * beat, 0.14)
            kick(L, R, start + 3.75 * beat, 0.18)
            if i % 4 == 3:
                taiko(L, R, start + 3.0 * beat, 0.22)
    # end bell
    if spec.get("end_bell"):
        bell(L, R, total - 2.5, mtof(spec["end_bell"]), 0.16, 0.0)
    # normalize and fade
    peak = max(0.001, float(np.max(np.abs(L))), float(np.max(np.abs(R))))
    gain = 0.82 / peak
    L *= gain
    R *= gain
    # 40 ms fades to avoid loop clicks
    f = int(0.04 * SR)
    L[:f] *= np.linspace(0, 1, f)
    R[:f] *= np.linspace(0, 1, f)
    L[-f:] *= np.linspace(1, 0, f)
    R[-f:] *= np.linspace(1, 0, f)
    return L, R


def write_wav(L, R, path):
    stereo = np.stack([L, R], axis=1)
    pcm = (np.clip(stereo, -1, 1) * 32767).astype(np.int16)
    with wave.open(path, "w") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def encode(src, dst):
    cmd = [FFMPEG, "-y", "-hide_banner", "-loglevel", "error", "-i", src, "-c:a", "libvorbis", "-q:a", "5", dst]
    subprocess.run(cmd, check=True)


# ---------------------------------------------------------------- compositions

Dm = [38, 41, 45, 50, 53, 57]
Bb = [34, 46, 50, 53, 58]
F = [41, 48, 53, 57, 60]
C = [36, 48, 52, 55, 60]
Am = [45, 52, 57, 60, 64]
A = [45, 57, 61, 65]

# melody: (bar within 8, beat offset, midi, dur in beats, voice, amp)
mel_area1 = [
    (0, 0.0, 62, 2.0, "flute", 0.10), (0, 2.0, 65, 1.0, "flute", 0.07),
    (1, 0.0, 69, 1.5, "flute", 0.09), (1, 1.5, 67, 1.0, "flute", 0.06),
    (2, 0.0, 65, 2.0, "flute", 0.09), (2, 2.0, 62, 2.0, "flute", 0.07),
    (3, 0.0, 60, 3.0, "flute", 0.08),
    (4, 0.0, 62, 1.0, "flute", 0.08), (4, 1.0, 65, 1.0, "flute", 0.06),
    (5, 2.0, 69, 1.5, "flute", 0.08), (5, 3.5, 67, 0.5, "flute", 0.05),
    (6, 0.0, 65, 1.0, "flute", 0.07), (6, 1.0, 62, 1.0, "flute", 0.07),
    (7, 0.0, 60, 4.0, "flute", 0.09),
]

mel_area2 = [
    (0, 0.0, 69, 3.0, "bell", 0.10), (0, 3.0, 72, 2.0, "bell", 0.07),
    (1, 0.0, 67, 2.0, "bell", 0.08), (1, 2.0, 65, 3.0, "bell", 0.08),
    (2, 0.0, 62, 2.0, "bell", 0.09), (2, 2.0, 65, 2.0, "bell", 0.07),
    (3, 0.0, 69, 4.0, "bell", 0.09),
    (4, 0.0, 65, 2.0, "flute", 0.07), (4, 2.0, 69, 2.0, "flute", 0.07),
    (5, 0.0, 72, 3.0, "flute", 0.08), (5, 3.0, 69, 1.0, "flute", 0.05),
    (6, 0.0, 67, 2.0, "flute", 0.07), (6, 2.0, 65, 2.0, "flute", 0.06),
    (7, 0.0, 62, 4.0, "flute", 0.08),
]

mel_area3 = [
    (0, 0.0, 62, 2.0, "erhu", 0.12), (0, 2.0, 65, 1.0, "erhu", 0.09),
    (1, 0.0, 69, 2.0, "erhu", 0.11), (1, 2.0, 67, 2.0, "erhu", 0.08),
    (2, 0.0, 65, 2.0, "erhu", 0.10), (2, 2.0, 62, 2.0, "erhu", 0.08),
    (3, 0.0, 60, 4.0, "erhu", 0.10),
    (4, 0.0, 65, 1.5, "erhu", 0.09), (4, 1.5, 69, 1.0, "erhu", 0.08),
    (5, 2.0, 72, 2.0, "erhu", 0.10), (5, 4.0, 69, 2.0, "erhu", 0.08),
    (6, 0.0, 67, 2.0, "erhu", 0.09), (6, 2.0, 65, 2.0, "erhu", 0.08),
    (7, 0.0, 62, 4.0, "erhu", 0.10),
]

mel_valley = [
    (0, 0.0, 65, 3.0, "bell", 0.10), (0, 3.0, 69, 2.0, "bell", 0.07),
    (1, 0.0, 67, 2.0, "erhu", 0.10), (1, 2.0, 65, 3.0, "erhu", 0.09),
    (2, 0.0, 62, 2.0, "erhu", 0.10), (2, 2.0, 65, 2.0, "erhu", 0.08),
    (3, 0.0, 60, 4.0, "erhu", 0.10),
    (4, 0.0, 65, 1.5, "erhu", 0.09), (4, 1.5, 69, 1.0, "erhu", 0.08),
    (5, 2.0, 72, 2.0, "erhu", 0.10), (5, 4.0, 69, 2.0, "erhu", 0.08),
    (6, 0.0, 67, 2.0, "erhu", 0.09), (6, 2.0, 65, 2.0, "erhu", 0.08),
    (7, 0.0, 62, 4.0, "bell", 0.11),
]

mel_battle = [
    (0, 0.0, 62, 1.0, "erhu", 0.12), (0, 1.0, 65, 1.0, "erhu", 0.10),
    (0, 2.0, 69, 1.0, "erhu", 0.11), (0, 3.0, 67, 1.0, "erhu", 0.09),
    (1, 0.0, 65, 1.0, "erhu", 0.11), (1, 1.0, 62, 1.0, "erhu", 0.10),
    (1, 2.0, 60, 2.0, "erhu", 0.11),
    (2, 0.0, 62, 1.0, "flute", 0.11), (2, 1.0, 65, 1.0, "flute", 0.10),
    (2, 2.0, 69, 1.0, "flute", 0.11), (2, 3.0, 72, 1.0, "flute", 0.10),
    (3, 0.0, 69, 2.0, "flute", 0.11), (3, 2.0, 67, 2.0, "flute", 0.09),
    (4, 0.0, 65, 1.0, "erhu", 0.11), (4, 1.0, 62, 1.0, "erhu", 0.10),
    (4, 2.0, 60, 2.0, "erhu", 0.11),
    (5, 0.0, 62, 1.0, "flute", 0.11), (5, 1.0, 65, 1.0, "flute", 0.10),
    (5, 2.0, 69, 2.0, "flute", 0.11),
    (6, 0.0, 67, 1.0, "erhu", 0.10), (6, 1.0, 65, 1.0, "erhu", 0.10),
    (6, 2.0, 62, 2.0, "erhu", 0.10),
    (7, 0.0, 60, 4.0, "flute", 0.12),
]

mel_boss = [
    (0, 0.0, 62, 2.0, "erhu", 0.14), (0, 2.0, 65, 1.0, "erhu", 0.12),
    (1, 0.0, 69, 2.0, "erhu", 0.13), (1, 2.0, 67, 2.0, "erhu", 0.11),
    (2, 0.0, 65, 2.0, "erhu", 0.12), (2, 2.0, 62, 2.0, "erhu", 0.12),
    (3, 0.0, 60, 4.0, "erhu", 0.13),
    (4, 0.0, 65, 1.0, "flute", 0.12), (4, 1.0, 69, 1.0, "flute", 0.12),
    (4, 2.0, 72, 2.0, "flute", 0.13),
    (5, 0.0, 69, 2.0, "flute", 0.12), (5, 2.0, 67, 2.0, "flute", 0.11),
    (6, 0.0, 65, 2.0, "erhu", 0.12), (6, 2.0, 62, 2.0, "erhu", 0.12),
    (7, 0.0, 60, 4.0, "flute", 0.14),
]

mel_end = [
    (0, 0.0, 65, 3.0, "flute", 0.11), (0, 3.0, 69, 2.0, "flute", 0.08),
    (1, 0.0, 72, 4.0, "flute", 0.10),
    (2, 0.0, 69, 2.0, "flute", 0.09), (2, 2.0, 65, 2.0, "flute", 0.08),
    (3, 0.0, 62, 4.0, "flute", 0.10),
    (4, 0.0, 65, 2.0, "flute", 0.09), (4, 2.0, 69, 2.0, "flute", 0.08),
    (5, 0.0, 72, 3.0, "flute", 0.10), (5, 3.0, 69, 1.0, "flute", 0.07),
    (6, 0.0, 65, 4.0, "flute", 0.10),
    (7, 0.0, 62, 4.0, "flute", 0.11),
]

mel_cave = [
    (0, 0.0, 57, 4.0, "bell", 0.10), (0, 4.0, 60, 2.0, "bell", 0.07),
    (1, 0.0, 62, 3.0, "erhu", 0.09), (1, 3.0, 65, 2.0, "erhu", 0.08),
    (2, 0.0, 60, 4.0, "erhu", 0.09), (2, 4.0, 62, 2.0, "erhu", 0.07),
    (3, 0.0, 57, 4.0, "bell", 0.10),
    (4, 0.0, 60, 2.0, "bell", 0.08), (4, 2.0, 65, 2.0, "erhu", 0.09),
    (5, 2.0, 69, 2.0, "erhu", 0.10), (5, 4.0, 67, 2.0, "erhu", 0.08),
    (6, 0.0, 65, 3.0, "erhu", 0.09), (6, 3.0, 62, 1.0, "erhu", 0.07),
    (7, 0.0, 60, 4.0, "bell", 0.11),
]

mel_forest = [
    (0, 0.0, 62, 3.0, "flute", 0.10), (0, 3.0, 65, 2.0, "flute", 0.07),
    (1, 0.0, 69, 3.0, "flute", 0.10), (1, 3.0, 67, 2.0, "flute", 0.08),
    (2, 0.0, 65, 2.0, "erhu", 0.10), (2, 2.0, 62, 2.0, "erhu", 0.08),
    (3, 0.0, 60, 4.0, "flute", 0.10),
    (4, 0.0, 65, 2.0, "flute", 0.09), (4, 2.0, 69, 2.0, "flute", 0.08),
    (5, 0.0, 72, 3.0, "flute", 0.10), (5, 3.0, 69, 1.0, "flute", 0.07),
    (6, 0.0, 67, 2.0, "erhu", 0.09), (6, 2.0, 65, 2.0, "erhu", 0.08),
    (7, 0.0, 62, 4.0, "flute", 0.11),
]

mel_temple = [
    (0, 0.0, 60, 4.0, "bell", 0.11), (0, 4.0, 64, 2.0, "bell", 0.08),
    (1, 0.0, 67, 3.0, "erhu", 0.11), (1, 3.0, 65, 3.0, "erhu", 0.09),
    (2, 0.0, 62, 4.0, "bell", 0.12),
    (3, 0.0, 65, 2.0, "flute", 0.10), (3, 2.0, 69, 2.0, "flute", 0.08),
    (4, 0.0, 72, 3.0, "erhu", 0.11), (4, 3.0, 69, 1.0, "erhu", 0.08),
    (5, 0.0, 67, 2.0, "flute", 0.10), (5, 2.0, 65, 2.0, "flute", 0.08),
    (6, 0.0, 62, 4.0, "bell", 0.12),
    (7, 0.0, 60, 4.0, "erhu", 0.11),
]


def make_track(name, bpm, bars, prog, melody, pad_amp=0.10, bass_amp=0.14,
               drums="none", pad=True, bass=True, end_bell=None, melody_pan=-0.12, vib=0.0):
    spec = {
        "bpm": bpm, "bars": bars, "prog": prog, "melody": melody,
        "pad_amp": pad_amp, "bass_amp": bass_amp, "drums": drums,
        "pad": pad, "bass": bass, "end_bell": end_bell,
        "melody_pan": melody_pan, "vib": vib,
    }
    L, R = render(spec)
    write_wav(L, R, os.path.join(TMP, name + ".wav"))
    encode(os.path.join(TMP, name + ".wav"), os.path.join(OUT, "music", name + ".ogg"))
    print("music", name, round(len(L) / SR, 1), "s")


# ---------------------------------------------------------------- sfx


def render_sfx(name, fn):
    n = int(5.0 * SR)
    L = np.zeros(n, dtype=np.float32)
    R = np.zeros(n, dtype=np.float32)
    fn(L, R)
    peak = max(0.001, float(np.max(np.abs(L))), float(np.max(np.abs(R))))
    gain = 0.75 / peak
    L *= gain
    R *= gain
    write_wav(L, R, os.path.join(TMP, name + ".wav"))
    encode(os.path.join(TMP, name + ".wav"), os.path.join(OUT, "sfx", name + ".ogg"))
    print("sfx", name)


def sfx_click(L, R):
    t = np.arange(int(0.06 * SR)) / SR
    s = np.sin(2 * math.pi * 1800 * t) * np.exp(-t * 90)
    add_note(L, R, 0.0, 0.08, 1800, 0.25, "sine")


def sfx_hover(L, R):
    add_note(L, R, 0.0, 0.08, 1200, 0.10, "sine")


def sfx_swing(L, R):
    n = int(0.28 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    noise = RNG.normal(0, 1, n).astype(np.float32)
    # simple one-pole low-pass via cumulative moving average
    k = 120
    noise = np.convolve(noise, np.ones(k) / k, mode="same")
    sig = noise * np.exp(-t * 12) * np.minimum(1, t * 30)
    # add a sine whoosh
    sig += np.sin(2 * math.pi * (600 + 900 * t) * t) * np.exp(-t * 7) * 0.5
    i0 = 0
    L[:n] += sig
    R[:n] += sig


def sfx_hit(L, R):
    n = int(0.6 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    f = 120 * np.exp(-t * 20) + 45
    sig = np.sin(2 * math.pi * np.cumsum(f) / SR) * np.exp(-t * 8)
    sig += RNG.normal(0, 0.5, n).astype(np.float32) * np.exp(-t * 25)
    sig += np.sin(2 * math.pi * 1400 * t) * np.exp(-t * 30) * 0.2
    L[:n] += sig
    R[:n] += sig


def sfx_magic(L, R):
    n = int(1.0 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    f = 380 + 900 * (1 - np.exp(-t * 3))
    sig = np.sin(2 * math.pi * f * t) * 0.5 + np.sin(2 * math.pi * f * 1.5 * t) * 0.2
    sig *= np.minimum(1, t * 25) * np.exp(-t * 2.2)
    L[:n] += sig
    R[:n] += sig
    # echo
    for delay in [0.18, 0.34]:
        i = int(delay * SR)
        if i < len(L):
            m = min(n - i, len(L) - i)
            L[i:i + m] += sig[:m] * 0.25
            R[i:i + m] += sig[:m] * 0.25


def sfx_heal(L, R):
    for i, m in enumerate([60, 64, 67, 72]):
        add_note(L, R, i * 0.10, 1.4, mtof(m), 0.14, "bell", -0.3 + i * 0.2)


def sfx_poison(L, R):
    n = int(1.4 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    noise = RNG.normal(0, 1, n).astype(np.float32)
    noise = np.convolve(noise, np.ones(80) / 80, mode="same")
    sig = noise * (0.35 + 0.25 * np.sin(2 * math.pi * 7 * t)) * np.exp(-t * 1.2)
    sig += np.sin(2 * math.pi * 180 * t) * np.exp(-t * 3) * 0.3
    L[:n] += sig
    R[:n] += sig


def sfx_stun(L, R):
    n = int(0.7 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    f = 300 * np.exp(-t * 4) + 90
    sig = np.sign(np.sin(2 * math.pi * f * t)) * 0.4 * np.exp(-t * 3)
    L[:n] += sig
    R[:n] += sig


def sfx_flee(L, R):
    n = int(0.9 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    f = 600 * np.exp(-t * 3) + 200
    sig = np.sin(2 * math.pi * f * t) * 0.4
    sig *= np.exp(-t * 1.5)
    L[:n] += sig
    R[:n] += sig


def sfx_critical(L, R):
    n = int(0.6 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    # Sharp metallic ring
    sig = np.sin(2 * math.pi * 2200 * t) * np.exp(-t * 15) * 0.5
    sig += np.sin(2 * math.pi * 3300 * t) * np.exp(-t * 20) * 0.3
    sig += np.sin(2 * math.pi * 4400 * t) * np.exp(-t * 25) * 0.2
    L[:n] += sig
    R[:n] += sig


def sfx_resonance(L, R):
    n = int(1.0 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    # Harmonic chord that blooms
    for i, m in enumerate([60, 64, 67, 72, 76]):
        add_note(L, R, i * 0.08, 1.8, mtof(m), 0.10, "bell", -0.4 + i * 0.2)
    # Shimmer
    sig = np.sin(2 * math.pi * 1200 * t) * np.exp(-t * 3) * 0.15
    L[:n] += sig
    R[:n] += sig


def sfx_element_fire(L, R):
    n = int(0.8 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    # Crackling fire
    noise = RNG.normal(0, 1, n).astype(np.float32)
    noise = np.convolve(noise, np.ones(30) / 30, mode="same")
    sig = noise * (0.4 + 0.3 * np.sin(2 * math.pi * 12 * t)) * np.exp(-t * 2)
    sig += np.sin(2 * math.pi * 180 * t) * np.exp(-t * 4) * 0.2
    L[:n] += sig
    R[:n] += sig


def sfx_element_water(L, R):
    n = int(1.0 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    # Water droplets and flow
    for i in range(8):
        add_note(L, R, i * 0.12, 0.6, mtof(72 + i * 2), 0.08, "sine", -0.3 + (i % 2) * 0.6)
    flow = RNG.normal(0, 1, n).astype(np.float32)
    flow = np.convolve(flow, np.ones(200) / 200, mode="same")
    flow *= np.exp(-t * 1.5) * 0.2
    L[:n] += flow
    R[:n] += flow


def sfx_element_earth(L, R):
    n = int(0.7 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    # Deep thud
    f = 60 * np.exp(-t * 3) + 25
    sig = np.sin(2 * math.pi * f * t) * 0.7
    sig *= np.exp(-t * 4)
    # Debris
    sig += RNG.normal(0, 0.3, n).astype(np.float32) * np.exp(-t * 8)
    L[:n] += sig
    R[:n] += sig


def sfx_element_bamboo(L, R):
    n = int(0.6 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    # Whip crack + wood creak
    sig = np.sin(2 * math.pi * (2000 - 1500 * t) * t) * np.exp(-t * 25) * 0.6
    sig += np.sin(2 * math.pi * 120 * t) * np.exp(-t * 5) * 0.3
    L[:n] += sig
    R[:n] += sig


def sfx_element_metal(L, R):
    n = int(0.9 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    # Metallic ring
    for freq in [880, 1320, 1760, 2200]:
        add_note(L, R, 0.0, 0.9, freq, 0.05, "sine")
    # Decay
    sig = np.sin(2 * math.pi * 440 * t) * np.exp(-t * 1.5) * 0.3
    L[:n] += sig
    R[:n] += sig


def sfx_dodge(L, R):
    n = int(0.3 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    # Quick whoosh
    sig = np.sin(2 * math.pi * (800 + 1200 * t) * t) * np.exp(-t * 30) * 0.4
    L[:n] += sig
    R[:n] += sig


def sfx_block(L, R):
    n = int(0.5 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    # Solid impact
    f = 180 * np.exp(-t * 8) + 50
    sig = np.sin(2 * math.pi * f * t) * 0.5
    sig *= np.exp(-t * 6)
    sig += np.sin(2 * math.pi * 60 * t) * np.exp(-t * 4) * 0.3
    L[:n] += sig
    R[:n] += sig


def sfx_levelup(L, R):
    for i, m in enumerate([57, 60, 64, 67, 72, 76]):
        add_note(L, R, i * 0.12, 2.0, mtof(m), 0.14, "bell", -0.4 + i * 0.16)


def sfx_defeat(L, R):
    n = int(3.0 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    f = 220 * np.exp(-t * 1.2) + 40
    sig = np.sin(2 * math.pi * f * t) * 0.6 + np.sin(2 * math.pi * f * 0.5 * t) * 0.3
    sig *= np.exp(-t * 0.7)
    L[:n] += sig
    R[:n] += sig


def sfx_victory(L, R):
    for i, m in enumerate([60, 64, 67, 72, 76, 79]):
        add_note(L, R, i * 0.16, 2.6, mtof(m), 0.15, "bell", -0.4 + i * 0.16)


def sfx_qi(L, R):
    n = int(0.8 * SR)
    t = np.arange(n, dtype=np.float32) / SR
    f = 900 + 1400 * (1 - np.exp(-t * 4))
    sig = np.sin(2 * math.pi * f * t) * 0.4 + np.sin(2 * math.pi * f * 2 * t) * 0.15
    sig *= np.minimum(1, t * 40) * np.exp(-t * 2.0)
    L[:n] += sig
    R[:n] += sig


if __name__ == "__main__":
    make_track("area1", 66, 16, [Dm, Bb, F, C, Dm, Bb, F, C], mel_area1,
               pad_amp=0.085, bass_amp=0.12, drums="gentle", end_bell=62)
    make_track("area2", 58, 16, [Dm, Am, Bb, F, Dm, Am, Bb, F], mel_area2,
               pad_amp=0.095, bass_amp=0.10, drums="none", end_bell=65)
    make_track("area3", 72, 16, [Dm, Dm, Bb, A, Dm, Dm, Bb, A], mel_area3,
               pad_amp=0.10, bass_amp=0.15, drums="gentle", end_bell=62)
    make_track("area4", 64, 16, [Dm, Dm, Bb, F, Dm, Dm, Bb, A], mel_valley,
               pad_amp=0.10, bass_amp=0.13, drums="none", end_bell=74)
    make_track("battle", 112, 16, [Dm, Dm, Bb, A, Dm, Dm, Bb, A], mel_battle,
               pad_amp=0.075, bass_amp=0.16, drums="drive", end_bell=None)
    make_track("boss", 100, 16, [Dm, Bb, F, A, Dm, Bb, F, A], mel_boss,
               pad_amp=0.10, bass_amp=0.18, drums="boss", end_bell=62)
    make_track("end", 62, 16, [F, C, Dm, Bb, F, C, Dm, Bb], mel_end,
               pad_amp=0.10, bass_amp=0.12, drums="none", end_bell=77)
    make_track("cave", 54, 16, [Dm, Bb, F, C, Dm, Bb, F, C], mel_cave,
               pad_amp=0.11, bass_amp=0.14, drums="none", end_bell=59)
    make_track("forest_interior", 60, 16, [Dm, Am, Bb, F, Dm, Am, Bb, F], mel_forest,
               pad_amp=0.10, bass_amp=0.11, drums="gentle", end_bell=64)
    make_track("temple_interior", 56, 16, [Dm, Dm, Bb, F, Dm, Dm, Bb, F], mel_temple,
               pad_amp=0.12, bass_amp=0.13, drums="none", end_bell=67)

    render_sfx("click", sfx_click)
    render_sfx("hover", sfx_hover)
    render_sfx("swing", sfx_swing)
    render_sfx("hit", sfx_hit)
    render_sfx("magic", sfx_magic)
    render_sfx("heal", sfx_heal)
    render_sfx("poison", sfx_poison)
    render_sfx("stun", sfx_stun)
    render_sfx("levelup", sfx_levelup)
    render_sfx("defeat", sfx_defeat)
    render_sfx("victory", sfx_victory)
    render_sfx("qi", sfx_qi)
    render_sfx("flee", sfx_flee)
    render_sfx("critical", sfx_critical)
    render_sfx("resonance", sfx_resonance)
    render_sfx("element_fire", sfx_element_fire)
    render_sfx("element_water", sfx_element_water)
    render_sfx("element_earth", sfx_element_earth)
    render_sfx("element_bamboo", sfx_element_bamboo)
    render_sfx("element_metal", sfx_element_metal)
    render_sfx("dodge", sfx_dodge)
    render_sfx("block", sfx_block)

    for d in ["music", "sfx"]:
        for f in sorted(os.listdir(os.path.join(OUT, d))):
            print(os.path.join(d, f), round(os.path.getsize(os.path.join(OUT, d, f)) / 1024), "KB")
    print("audio done")