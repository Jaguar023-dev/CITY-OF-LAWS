#!/usr/bin/env python3
"""Create original, loopable environmental audio for the offline Mwangaza world."""
from pathlib import Path
import math
import random
import struct
import wave

OUT = Path("assets/audio")
OUT.mkdir(parents=True, exist_ok=True)
RATE = 22050
random.seed(20261226)

def write_loop(name, seconds, sample_fn):
    path = OUT / name
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        frames = bytearray()
        count = int(RATE * seconds)
        for i in range(count):
            t = i / RATE
            fade = min(1.0, i / (RATE * 0.35), (count - i) / (RATE * 0.35))
            value = max(-0.98, min(0.98, sample_fn(t) * fade))
            frames.extend(struct.pack("<h", int(value * 32767)))
        wav.writeframes(frames)
    print(f"generated {path} ({seconds}s)")

def noise():
    return random.uniform(-1.0, 1.0)

def rain(t):
    return 0.055 * noise() + 0.018 * math.sin(2 * math.pi * 88 * t) + 0.012 * math.sin(2 * math.pi * 143 * t)

def wind(t):
    modulation = 0.45 + 0.35 * math.sin(2 * math.pi * 0.07 * t) + 0.15 * math.sin(2 * math.pi * 0.13 * t)
    return modulation * (0.075 * noise() + 0.018 * math.sin(2 * math.pi * 54 * t))

def thunder(t):
    envelope = math.exp(-t * 0.75) * (0.55 + 0.45 * math.sin(2 * math.pi * 0.23 * t) ** 2)
    rumble = 0.22 * math.sin(2 * math.pi * (36 + 8 * math.sin(t * 1.8)) * t)
    return envelope * (rumble + 0.08 * noise())

def water(t):
    ripple = 0.5 + 0.5 * math.sin(2 * math.pi * 0.17 * t)
    return 0.04 * noise() * (0.45 + ripple) + 0.018 * math.sin(2 * math.pi * 170 * t)

def birds(t):
    value = 0.006 * noise()
    for start in (0.7, 2.4, 4.8, 7.1):
        phase = t - start
        if 0.0 <= phase <= 0.28:
            envelope = math.sin(math.pi * phase / 0.28)
            value += 0.075 * math.sin(2 * math.pi * (2300 - 700 * phase) * phase) * envelope
    return value

def insects(t):
    pulse = max(0.0, math.sin(2 * math.pi * 4.7 * t)) ** 8
    return 0.018 * noise() + 0.035 * pulse * math.sin(2 * math.pi * 4200 * t)

write_loop("rain.wav", 8.0, rain)
write_loop("wind.wav", 10.0, wind)
write_loop("thunder.wav", 4.0, thunder)
write_loop("river_ambience.wav", 8.0, water)
write_loop("birds_ambience.wav", 8.0, birds)
write_loop("night_insects.wav", 10.0, insects)
