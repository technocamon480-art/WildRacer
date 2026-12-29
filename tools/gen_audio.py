#!/usr/bin/env python3
"""Synthesizes WildRacer's sound effects into assets/sfx (16-bit mono WAV).

Everything is generated with the standard library so the repo needs no external
audio assets. Run from the repository root: python3 tools/gen_audio.py
"""
import math
import os
import struct
import wave

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sfx")


def write_wav(name, samples):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name)
    peak = max(1e-9, max(abs(s) for s in samples))
    scale = 0.85 * 32767.0 / peak
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(
            b"".join(
                struct.pack("<h", int(max(-32768, min(32767, s * scale)))) for s in samples
            )
        )
    print("%-16s %5.2fs %4dKB" % (name, len(samples) / SR, os.path.getsize(path) // 1024))


def n(seconds):
    return int(seconds * SR)


def engine_loop():
    """1 s engine loop. Every component is an integer number of cycles so the
    loop point is seamless; amplitude modulation adds roughness."""
    total = n(1.0)
    out = []
    for i in range(total):
        t = i / SR
        p = 2.0 * math.pi * 55.0 * t
        s = 0.50 * math.sin(p)
        s += 0.28 * math.sin(2.0 * p + 0.3)
        s += 0.16 * math.sin(3.0 * p + 0.7)
        s += 0.07 * math.sin(5.0 * p)
        s *= 1.0 + 0.18 * math.sin(2.0 * math.pi * 7.0 * t)
        out.append(s * 0.62)
    return out


def ring():
    total = n(0.5)
    out = []
    for i in range(total):
        t = i / SR
        env = math.exp(-t * 7.0)
        s = 0.6 * math.sin(2.0 * math.pi * 880.0 * t) + 0.4 * math.sin(2.0 * math.pi * 1318.5 * t)
        out.append(s * env * 0.8)
    return out


def boost():
    total = n(0.7)
    out = []
    phase = 0.0
    for i in range(total):
        t = i / SR
        k = t / 0.7
        phase += 2.0 * math.pi * (180.0 + 900.0 * k) / SR
        env = math.sin(math.pi * min(1.0, k)) ** 1.5
        out.append((0.6 * math.sin(phase) + 0.4 * math.sin(2.0 * phase)) * env * 0.7)
    return out


def beep(freq, dur, decay=18.0, harmonic=0.35):
    total = n(dur)
    out = []
    for i in range(total):
        t = i / SR
        env = math.exp(-t * decay)
        s = math.sin(2.0 * math.pi * freq * t) + harmonic * math.sin(2.0 * math.pi * freq * 2.0 * t)
        out.append(s * env * 0.75)
    return out


def finish():
    total = n(1.1)
    out = []
    notes = [523.25, 659.25, 783.99, 1046.5]
    for i in range(total):
        t = i / SR
        s = 0.0
        for j, f in enumerate(notes):
            start = j * 0.16
            if t >= start:
                lt = t - start
                s += 0.45 * math.sin(2.0 * math.pi * f * lt) * math.exp(-lt * 4.5)
        out.append(s * 0.7)
    return out


if __name__ == "__main__":
    write_wav("engine_loop.wav", engine_loop())
    write_wav("ring.wav", ring())
    write_wav("boost.wav", boost())
    write_wav("count.wav", beep(659.25, 0.16))
    write_wav("go.wav", beep(987.77, 0.4, decay=6.0))
    write_wav("finish.wav", finish())
    write_wav("click.wav", beep(1200.0, 0.06, decay=40.0, harmonic=0.1))
