"""Generate the original airlock ambience at 24 kHz, mono, signed PCM."""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 24_000
OUTPUT = Path(__file__).resolve().parents[1] / "audio"
TAU = math.tau


def write(name, duration, sample):
    with wave.open(str(OUTPUT / f"{name}.wav"), "wb") as sound:
        sound.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        sound.writeframes(b"".join(
            struct.pack("<h", round(sample(i / RATE) * 32767))
            for i in range(round(duration * RATE))
        ))


def hum(t):
    # Whole periods across the 4 s loop, including each modulation term.
    return (
        0.032 * math.sin(TAU * 47.5 * t)
        + 0.013 * math.sin(TAU * 95 * t + 0.2)
        + 0.009 * math.sin(TAU * 122.5 * t)
    ) * (0.87 + 0.13 * math.sin(TAU * 0.5 * t))


def pipes(t):
    out = 0.0
    for delay, pitch in [(0, 110), (0.21, 83), (0.48, 104), (0.61, 72)]:
        age = t - delay
        if age >= 0:
            env = (1 - math.exp(-55 * age)) * math.exp(-12 * age)
            out += 0.12 * env * math.sin(TAU * (pitch * age + 30 * age * age))
    return out


rng = random.Random(412)


def spark(t):
    env = (1 - math.exp(-800 * t)) * math.exp(-65 * t)
    return env * (0.07 * rng.uniform(-1, 1) + 0.045 * math.sin(TAU * 380 * t))


def knock(t):
    envelope = (1 - math.exp(-120 * t)) * math.exp(-12 * t)
    return envelope * (
        0.16 * math.sin(TAU * (61 * t - 17 * t * t)) + 0.044 * math.sin(TAU * 143 * t)
    )


if __name__ == "__main__":
    OUTPUT.mkdir(exist_ok=True)
    write("ventilation", 4, hum)
    write("pipes", 1.25, pipes)
    write("fixture", 0.2, spark)
    write("door", 0.7, knock)
