"""Synthesize short, mono rubber strikes and the awakening drum for the mod."""
import math
from pathlib import Path
import random
import struct
import wave


OUTPUT = Path(__file__).resolve().parents[1] / "mods-unpacked" / "StrawHat-Luffy" / "audio"
RATE = 22050


def tone(t, base, drop, decay):
    phase = math.tau * (base * t + drop * (1 - math.exp(-22 * t)) / 22)
    return math.sin(phase) * math.exp(-decay * t)


def sample(kind, t, noise):
    if kind == "light":
        return 0.64 * tone(t, 170, 390, 41) + 0.19 * noise * math.exp(-100 * t)
    if kind == "heavy":
        return 0.74 * tone(t, 65, 190, 19) + 0.25 * noise * math.exp(-45 * t)
    if kind == "retract":
        return 0.35 * tone(t, 520, -280, 46) + 0.12 * noise * math.exp(-50 * t)
    first = 0.64 * tone(t, 78, 160, 18)
    return first + (0.82 * tone(t - 0.17, 64, 125, 15) if t >= 0.17 else 0)


def main():
    OUTPUT.mkdir(exist_ok=True)
    for name, length in (("light", 0.13), ("heavy", 0.24), ("retract", 0.12), ("drums", 0.52)):
        rand = random.Random(1901)
        samples = bytearray()
        for i in range(round(RATE * length)):
            t = i / RATE
            envelope = min(1, t * 650, (length - t) * 200)
            level = sample(name, t, rand.uniform(-1, 1)) * envelope
            samples.extend(struct.pack("<h", round(30000 * max(-1, min(1, level)))))
        with wave.open(str(OUTPUT / (name + ".wav")), "wb") as stream:
            stream.setparams((1, 2, RATE, 0, "NONE", ""))
            stream.writeframes(samples)


if __name__ == "__main__":
    main()
