#!/usr/bin/env python3
"""Generate original offline CITY OF LAWS audio assets and dialogue voices."""
from pathlib import Path
import math, random, struct, subprocess, wave

OUT = Path("assets/audio")
OUT.mkdir(parents=True, exist_ok=True)
RATE = 22050
random.seed(20261222)

def write_wav(name, samples, loop=False):
    path = OUT / name
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        packed = bytearray()
        for sample in samples:
            packed.extend(struct.pack("<h", max(-32767, min(32767, int(sample * 32767)))))
        wav.writeframes(packed)
    return path

# Soft, original urban ambience bed: distant low traffic, air and intermittent birds.
duration = 10.0
ambience = []
for i in range(int(RATE * duration)):
    t = i / RATE
    traffic = 0.035 * math.sin(2 * math.pi * (48 + 5 * math.sin(t * 0.21)) * t)
    air = random.uniform(-0.012, 0.012)
    bird = 0.0
    for start in (1.1, 4.8, 8.1):
        phase = t - start
        if 0 <= phase <= 0.24:
            bird += 0.055 * math.sin(2 * math.pi * (2100 - 900 * phase) * phase) * math.sin(math.pi * phase / 0.24)
    ambience.append(traffic + air + bird)
write_wav("mwangaza_ambience.wav", ambience)

# Concrete footstep: short filtered-noise impact with a low thump.
steps = []
for i in range(int(RATE * 0.17)):
    t = i / RATE
    env = math.exp(-t * 25)
    noise = random.uniform(-1, 1) * 0.12
    thump = 0.22 * math.sin(2 * math.pi * 72 * t) * math.exp(-t * 34)
    steps.append((noise + thump) * env)
write_wav("footstep_concrete.wav", steps)

# Small vehicle horn and door latch effects for interactions.
horn = []
for i in range(int(RATE * 0.65)):
    t = i / RATE
    env = min(1.0, t * 18) * min(1.0, (0.65 - t) * 12)
    horn.append(0.18 * env * (math.sin(2*math.pi*440*t) + 0.7*math.sin(2*math.pi*554*t)) / 1.7)
write_wav("vehicle_horn.wav", horn)

engine = []
for i in range(int(RATE * 2.0)):
    t = i / RATE
    envelope = 0.82 + 0.18 * math.sin(2 * math.pi * 0.5 * t)
    engine.append(envelope * (0.045 * math.sin(2*math.pi*58*t) +
                              0.022 * math.sin(2*math.pi*116*t) +
                              random.uniform(-0.006,0.006)))
write_wav("vehicle_engine.wav", engine)
door = []
for i in range(int(RATE * 0.28)):
    t = i / RATE
    env = math.exp(-t * 18)
    door.append((0.14 * math.sin(2*math.pi*95*t) + random.uniform(-0.12,0.12)) * env)
write_wav("door_latch.wav", door)

# Short voiced NPC dialogue. espeak-ng is installed only in the CI asset builder;
# the resulting WAVs ship in the APK, so no speech service or network is needed.
dialogue = [
    ("npc_morning.wav", "Good morning. Welcome to Mwangaza City."),
    ("npc_work.wav", "The city is busy today. Have a good day."),
    ("npc_news.wav", "Have you heard the news? Things are changing around here."),
    ("npc_goodbye.wav", "Take care. See you around.")
]
for index, (filename, text) in enumerate(dialogue):
    voice = "en-us+m3" if index % 2 == 0 else "en-us+f3"
    subprocess.run(["espeak-ng", "-v", voice, "-s", "148", "-p", str(42 + index * 4),
                    "-a", "145", "-w", str(OUT / filename), text], check=True)
print("Generated offline ambience, footsteps, vehicle horn, door sound and four spoken NPC lines.")
