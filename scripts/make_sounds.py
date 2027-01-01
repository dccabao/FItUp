#!/usr/bin/env python3
"""Generates every app sound from plain sine waves, so there is nothing to license.

Run from the repo root: python3 scripts/make_sounds.py
"""
import math
import struct
import wave
from pathlib import Path

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "FitUp" / "Sounds"
# Overtones (multiple, loudness, decay speed): a bright bell for rewards, a soft one for timers and reminders.
BRIGHT = [(1, 1.0, 1.0), (2, 0.45, 1.6), (3, 0.22, 2.4), (5.4, 0.08, 5.0)]
SOFT = [(1, 1.0, 1.0), (2, 0.18, 1.8), (4, 0.05, 4.0)]

# name: (peak, tone, [(start, MIDI note, ring seconds, loudness)])
SOUNDS = {
    "task": (0.5, BRIGHT, [(0, 76, 0.18, 0.7), (0.07, 83, 0.35, 1)]),
    "badge": (0.55, BRIGHT, [(0, 74, 0.2, 0.7), (0.09, 78, 0.2, 0.8), (0.18, 81, 0.25, 0.9), (0.27, 86, 0.6, 1)]),
    "level-up": (0.6, BRIGHT, [(0, 60, 0.3, 0.7), (0.1, 64, 0.3, 0.8), (0.2, 67, 0.3, 0.9),
                               (0.32, 72, 0.8, 1), (0.32, 76, 0.8, 0.7), (0.32, 79, 0.8, 0.6)]),
    "rank-up": (0.65, BRIGHT, [(0, 50, 0.5, 1), (0, 57, 0.5, 0.8), (0.18, 62, 0.4, 0.8), (0.3, 66, 0.4, 0.8),
                               (0.42, 69, 0.4, 0.9), (0.58, 50, 1.2, 0.8), (0.58, 62, 1.2, 0.8),
                               (0.58, 74, 1.2, 1), (0.58, 78, 1.2, 0.8), (0.58, 81, 1.2, 0.7)]),
    "crit": (0.5, BRIGHT, [(0, 64, 0.1, 1), (0.02, 88, 0.16, 0.7), (0.05, 95, 0.22, 0.5)]),
    "step": (0.5, SOFT, [(0, 81, 0.3, 1), (0.14, 81, 0.35, 0.9)]),
    "finish": (0.55, SOFT, [(0, 69, 0.4, 0.8), (0.15, 74, 0.4, 0.9), (0.3, 78, 0.9, 1), (0.3, 81, 0.9, 0.6)]),
    "reminder": (0.6, SOFT, [(0, 74, 0.5, 0.9), (0.18, 79, 0.5, 1), (0.36, 83, 0.7, 0.9),
                             (0.9, 79, 0.5, 0.8), (1.08, 83, 0.9, 0.9)]),
}


def render(tone, notes):
    samples = [0.0] * int(RATE * max(start + ring for start, _, ring, _ in notes))
    for start, note, ring, loudness in notes:
        pitch = 440 * 2 ** ((note - 69) / 12)
        first, count = int(start * RATE), int(ring * RATE)
        for i in range(min(count, len(samples) - first)):
            t = i / RATE
            # Short fades at both ends, so there is no click.
            edge = min(1, t / 0.005, (ring - t) / 0.03)
            samples[first + i] += loudness * edge * sum(
                level * math.exp(-5 * decay * t / ring) * math.sin(2 * math.pi * pitch * multiple * t)
                for multiple, level, decay in tone)
    return samples


OUT.mkdir(exist_ok=True)
for name, (peak, tone, notes) in SOUNDS.items():
    samples = render(tone, notes)
    scale = peak * 32767 / max(map(abs, samples))
    with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(b"".join(struct.pack("<h", round(s * scale)) for s in samples))
