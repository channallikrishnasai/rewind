"""Generate the game's sound effects as small WAV files (no external assets or licences needed).

Run from the project folder:  python tools/make_sfx.py
Writes assets/audio/*.wav (22 kHz, 16-bit mono).
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"


def tone(f0, f1, dur, wave_type="sine", vol=0.6, attack=0.005, decay=None, noise=0.0, tremolo=0.0):
    """One sound: frequency glides f0 -> f1 over dur seconds."""
    n = int(RATE * dur)
    out = []
    phase = 0.0
    rng = random.Random(1)
    for i in range(n):
        t = i / RATE
        f = f0 + (f1 - f0) * (i / n)
        phase += 2 * math.pi * f / RATE
        if wave_type == "sine":
            s = math.sin(phase)
        elif wave_type == "square":
            s = 1.0 if math.sin(phase) >= 0 else -1.0
            s *= 0.5
        else:  # triangle
            s = 2 / math.pi * math.asin(math.sin(phase))
        if noise:
            s = s * (1 - noise) + (rng.random() * 2 - 1) * noise
        env = min(1.0, t / attack) if attack else 1.0
        env *= math.exp(-t * decay) if decay else (1 - i / n)
        if tremolo:
            env *= 0.6 + 0.4 * math.sin(2 * math.pi * tremolo * t)
        out.append(s * env * vol)
    return out


def silence(dur):
    return [0.0] * int(RATE * dur)


def seq(*parts):
    return [s for p in parts for s in p]


def mix(a, b):
    n = max(len(a), len(b))
    return [(a[i] if i < len(a) else 0) + (b[i] if i < len(b) else 0) for i in range(n)]


def save(name, samples):
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32000)) for s in samples))


def main():
    save("jump", tone(320, 640, 0.12, vol=0.4, decay=18))
    save("record", seq(tone(880, 880, 0.07, vol=0.4), silence(0.05), tone(1175, 1175, 0.09, vol=0.4)))
    save("rewind", mix(tone(1400, 180, 0.5, "triangle", vol=0.45, tremolo=22), tone(600, 90, 0.5, vol=0.2, noise=0.4)))
    save("plate_on", tone(520, 700, 0.07, "square", vol=0.25, decay=40))
    save("plate_off", tone(420, 300, 0.07, "square", vol=0.2, decay=40))
    save("lever", seq(tone(900, 500, 0.04, "square", vol=0.25), tone(300, 260, 0.08, vol=0.4, decay=30)))
    save("door", tone(110, 170, 0.32, "triangle", vol=0.45, noise=0.25, decay=6))
    save("shard", seq(*(tone(f, f, 0.09, vol=0.35, decay=12) for f in (660, 880, 1320, 1760))))
    save("complete", seq(*(tone(f, f, 0.13, "triangle", vol=0.4, decay=7) for f in (523, 659, 784)), tone(1047, 1047, 0.6, "triangle", vol=0.4, decay=4)))
    save("error", seq(tone(220, 200, 0.12, "square", vol=0.25), silence(0.04), tone(180, 160, 0.16, "square", vol=0.25)))
    save("click", tone(1200, 900, 0.03, vol=0.3, decay=60))


if __name__ == "__main__":
    main()
