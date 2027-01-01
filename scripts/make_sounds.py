#!/usr/bin/env python3
"""Generates every app sound from sine waves and noise, so there is nothing to license.

Run from the repo root: python3 scripts/make_sounds.py
"""
import math
import random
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
    "loot": (0.5, BRIGHT, [(0, 79, 0.15, 0.7), (0.07, 84, 0.15, 0.8), (0.14, 91, 0.4, 1)]),
    "loot-rare": (0.6, BRIGHT, [(0, 67, 0.3, 0.7), (0.1, 72, 0.3, 0.8), (0.2, 76, 0.3, 0.9), (0.3, 79, 0.3, 0.9),
                                (0.42, 84, 1.0, 1), (0.42, 88, 1.0, 0.7), (0.5, 91, 0.9, 0.6)]),
}

# Fight sounds are short and dull on purpose, because they repeat while the hero idles.
# Layers: (kind, start, seconds, from Hz, to Hz, loudness).
# "whoosh" and "crack" are filtered noise that swells or snaps. "tone" and "buzz" are a sine and a rough wave that slide.
FIGHT = {
    # Swing and hit in one, a fifth of a second apart, like in the picture.
    "hit-warrior": [("whoosh", 0, 0.2, 500, 1600, 0.35), ("crack", 0.2, 0.16, 1800, 500, 1), ("tone", 0.2, 0.14, 170, 70, 0.9), ("tone", 0.2, 0.2, 1900, 1850, 0.12)],
    "hit-ranger": [("tone", 0, 0.12, 330, 210, 0.5), ("crack", 0, 0.04, 2400, 1500, 0.4), ("whoosh", 0.05, 0.25, 2600, 1500, 0.2), ("crack", 0.3, 0.09, 1300, 500, 1), ("tone", 0.3, 0.09, 200, 100, 0.8)],
    "hit-mage": [("tone", 0, 0.25, 420, 860, 0.3), ("tone", 0.03, 0.25, 630, 1290, 0.15), ("crack", 0.3, 0.18, 1500, 400, 0.7), ("tone", 0.3, 0.22, 700, 180, 0.7)],
    "hit-monk": [("whoosh", 0, 0.17, 700, 1300, 0.25), ("tone", 0.2, 0.12, 210, 80, 1), ("crack", 0.2, 0.05, 1100, 600, 0.8)],
    "hit-engineer": [("crack", 0, 0.03, 3000, 2000, 0.3), ("buzz", 0.18, 0.1, 190, 90, 0.4), ("crack", 0.2, 0.14, 2200, 700, 1), ("tone", 0.2, 0.18, 1150, 1100, 0.25), ("tone", 0.2, 0.1, 150, 75, 0.8)],

    "skill-slashWave": [("whoosh", 0, 0.35, 500, 3000, 0.9), ("crack", 0.3, 0.25, 2500, 500, 0.9), ("tone", 0.3, 0.3, 240, 80, 0.7)],
    "skill-spikes": [("crack", 0, 0.1, 700, 300, 0.7), ("crack", 0.13, 0.1, 900, 350, 0.8), ("crack", 0.26, 0.25, 1100, 300, 1), ("tone", 0.26, 0.3, 120, 50, 1)],
    "skill-aura": [("tone", 0, 0.6, 220, 440, 0.6), ("tone", 0.05, 0.6, 330, 660, 0.4), ("tone", 0.25, 0.5, 880, 890, 0.25), ("whoosh", 0, 0.5, 400, 2000, 0.2)],
    "skill-meteor": [("tone", 0, 0.4, 900, 200, 0.35), ("whoosh", 0, 0.45, 2500, 400, 0.6), ("crack", 0.4, 0.5, 900, 120, 1), ("tone", 0.4, 0.5, 110, 38, 1)],
    "skill-volley": [("whoosh", 0, 0.12, 1800, 2600, 0.4), ("crack", 0.1, 0.08, 1700, 700, 0.8), ("whoosh", 0.14, 0.12, 2000, 2800, 0.4), ("crack", 0.24, 0.08, 1900, 800, 0.9), ("crack", 0.38, 0.14, 1600, 500, 1), ("tone", 0.38, 0.14, 200, 90, 0.7)],
    "skill-rain": [(k, t, 0.09, f, g, l) for i in range(6) for k, t, f, g, l in [("crack", 0.1 * i, 1500 + 260 * (i * 5 % 4), 700, 0.7), ("tone", 0.1 * i, 260 - 20 * (i % 3), 110, 0.4)]],
    "skill-lightning": [("crack", 0, 0.06, 4200, 3000, 0.8), ("buzz", 0.02, 0.25, 140, 60, 0.5), ("crack", 0.1, 0.45, 3500, 250, 1), ("tone", 0.1, 0.4, 90, 45, 0.7)],
    "skill-frostRing": [("tone", 0.06 * i, 0.4, f, f * 0.99, 0.35) for i, f in enumerate([1320, 1760, 2093, 2637])] + [("whoosh", 0, 0.4, 3500, 1200, 0.5), ("crack", 0.25, 0.2, 3200, 1400, 0.5)],
    "skill-bomb": [("tone", 0, 0.16, 500, 900, 0.25), ("crack", 0.2, 0.45, 1300, 150, 1), ("tone", 0.2, 0.4, 140, 42, 1)],
    "skill-beam": [("buzz", 0, 0.5, 180, 420, 0.25), ("tone", 0, 0.55, 500, 1400, 0.5), ("whoosh", 0, 0.5, 1000, 3200, 0.4), ("tone", 0.3, 0.35, 220, 90, 0.7)],

    # The monster's turn.
    "foe-lunge": [("whoosh", 0, 0.1, 500, 900, 0.3), ("crack", 0.08, 0.1, 800, 350, 1), ("tone", 0.08, 0.1, 130, 65, 0.9)],
    "foe-hop": [("tone", 0, 0.1, 180, 340, 0.5), ("tone", 0.1, 0.12, 260, 90, 1), ("crack", 0.1, 0.06, 600, 300, 0.6)],
    "foe-swoop": [("whoosh", 0, 0.2, 1800, 700, 0.7), ("crack", 0.1, 0.07, 1500, 800, 0.8)],
    "foe-throwing": [("whoosh", 0, 0.14, 800, 1500, 0.5), ("crack", 0.13, 0.2, 1000, 300, 0.9)],
    "foe-breath": [("whoosh", 0, 0.45, 400, 1100, 1), ("buzz", 0, 0.35, 75, 55, 0.3)],

    "fall": [("tone", 0, 0.2, 420, 110, 0.9), ("crack", 0.05, 0.18, 1200, 300, 0.7)],
    "fall-boss": [("buzz", 0, 0.5, 260, 80, 0.7), ("crack", 0.15, 0.6, 1400, 250, 1), ("tone", 0.15, 0.6, 120, 36, 1)],
    "fall-dragon": [("buzz", 0, 0.8, 210, 50, 0.7), ("whoosh", 0, 0.7, 1200, 300, 0.7), ("crack", 0.6, 0.6, 1100, 220, 1), ("tone", 0.6, 0.6, 100, 34, 1)],
    "boss": [("buzz", 0, 0.35, 147, 147, 0.7), ("tone", 0, 0.35, 294, 294, 0.5), ("buzz", 0.3, 0.9, 196, 185, 0.8), ("tone", 0.3, 0.9, 392, 370, 0.5), ("crack", 0.3, 0.3, 900, 200, 0.6)],
    "boss-dragon": [("buzz", 0, 1.0, 150, 330, 0.6), ("buzz", 0.03, 1.0, 160, 240, 0.5), ("whoosh", 0, 1.1, 400, 1300, 1), ("tone", 0, 0.9, 60, 48, 0.7)],

    "gather-logging": [("crack", 0, 0.09, 950, 450, 1), ("tone", 0, 0.1, 230, 130, 0.9)],
    "gather-mining": [("crack", 0, 0.04, 3200, 2200, 0.6), ("tone", 0, 0.3, 1480, 1470, 0.5), ("tone", 0, 0.2, 2310, 2300, 0.25), ("tone", 0, 0.07, 240, 140, 0.8)],
    # Jobs of the coming life skills. A job plays the sound with its name.
    "gather-fishing": [("whoosh", 0, 0.12, 1200, 2400, 0.3), ("tone", 0.1, 0.1, 380, 760, 0.7), ("crack", 0.1, 0.16, 1700, 800, 0.5)],
    "gather-harvesting": [("whoosh", 0, 0.14, 2200, 3600, 1), ("crack", 0.09, 0.07, 3200, 1800, 0.5)],
    "gather-skinning": [("whoosh", 0, 0.2, 1300, 2500, 1), ("crack", 0.02, 0.05, 2100, 1400, 0.3)],
    "gather-smelting": [("crack", 0, 0.03, 2600, 1900, 0.5), ("tone", 0, 0.28, 980, 972, 0.5), ("whoosh", 0.02, 0.3, 600, 1400, 0.7)],
    "gather-woodworking": [("whoosh", 0, 0.13, 1500, 2300, 1), ("whoosh", 0.14, 0.13, 2100, 1400, 0.9)],
    "gather-leatherworking": [("crack", 0, 0.07, 750, 400, 1), ("tone", 0, 0.09, 290, 170, 0.7), ("whoosh", 0.1, 0.1, 900, 1300, 0.3)],
    "gather-weaving": [("crack", 0, 0.05, 1400, 900, 0.8), ("tone", 0, 0.06, 480, 400, 0.5), ("crack", 0.13, 0.05, 1100, 700, 0.9), ("tone", 0.13, 0.06, 390, 330, 0.5)],
    # Anything made with a button.
    "craft": [("crack", 0, 0.05, 2800, 1500, 0.8), ("tone", 0, 0.25, 1320, 1315, 0.5), ("crack", 0.16, 0.05, 2800, 1500, 0.8), ("tone", 0.16, 0.45, 1760, 1755, 0.6), ("tone", 0.16, 0.45, 2640, 2630, 0.25)],
}
# These repeat all the time, so each gets three slightly different takes.
TAKES = {name: 3 for name in FIGHT if name.startswith(("hit-", "gather-")) or name == "fall"}
FIGHT_RATE = 22050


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


def render_fight(layers, seed, shift):
    luck = random.Random(seed)
    samples = [0.0] * int(FIGHT_RATE * (max(start + seconds for _, start, seconds, *_ in layers) + 0.02))
    for kind, start, seconds, low, high, loudness in layers:
        low, high = low * shift, high * shift
        phase = luck.random()
        # State of a band-pass filter for the noise.
        slow = band = 0.0
        for i in range(int(seconds * FIGHT_RATE)):
            t = i / FIGHT_RATE
            part = t / seconds
            pitch = low * (high / low) ** part
            fade = min(1, t / 0.003, (seconds - t) / 0.01)
            if kind in ("whoosh", "crack"):
                turn = 2 * math.sin(math.pi * min(pitch, 4800) / FIGHT_RATE)
                slow += turn * band
                band += turn * (luck.uniform(-1, 1) - slow - 0.9 * band)
                value = band * (math.sin(math.pi * part) if kind == "whoosh" else math.exp(-5 * part))
            else:
                phase = (phase + pitch / FIGHT_RATE) % 1
                wave = math.sin(2 * math.pi * phase)
                if kind == "buzz":
                    wave = sum(math.sin(2 * math.pi * n * phase) / n for n in range(1, 8))
                value = wave * math.exp(-4 * part)
            samples[int(start * FIGHT_RATE) + i] += value * loudness * fade
    return samples


def level(samples):
    """Loudness of the loudest 50 ms, without the deep part that a phone speaker can't play."""
    step = FIGHT_RATE // 20
    low, heard = 0.0, []
    for sample in samples:
        low += 0.08 * (sample - low)
        heard.append(sample - low)
    samples = heard
    return max(math.sqrt(sum(s * s for s in samples[i:i + step]) / step) for i in range(0, len(samples), step))


def save(name, rate, samples, scale):
    with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(rate)
        file.writeframes(b"".join(struct.pack("<h", round(s * scale)) for s in samples))


OUT.mkdir(exist_ok=True)
for name, (peak, tone, notes) in SOUNDS.items():
    samples = render(tone, notes)
    save(name, RATE, samples, peak * 32767 / max(map(abs, samples)))
for name, layers in FIGHT.items():
    takes = TAKES.get(name, 1)
    for take in range(takes):
        samples = render_fight(layers, f"{name}{take}", [1, 0.93, 1.08][take])
        # The same loudness for all, without clipping.
        scale = min(0.15 / level(samples), 0.85 / max(map(abs, samples)))
        save(f"{name}-{take + 1}" if takes > 1 else name, FIGHT_RATE, samples, scale * 32767)
