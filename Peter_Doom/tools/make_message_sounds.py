"""
Placeholder sounds for the on-screen kill messages (see scripts/ui/kill_messages.gd).
  python3 tools/make_message_sounds.py        (needs numpy)
Writes assets/audio/sfx/msg_*.wav. Replace any of them with your own: same file name,
.wav / .ogg / .mp3.
"""
import os, wave
import numpy as np
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio", "sfx")
SR = 22050
rng = np.random.RandomState(8)

def t(d): return np.arange(int(d * SR)) / SR
def tone(d, f0, f1=None, wave_="sine", amp=0.5, decay=4.0):
    f1 = f0 if f1 is None else f1
    x = t(d); f = f0 + (f1 - f0) * x / d
    ph = 2 * np.pi * np.cumsum(f) / SR
    s = {"sine": np.sin(ph), "saw": 2 * ((ph / (2 * np.pi)) % 1) - 1, "sq": np.sign(np.sin(ph))}[wave_]
    return s * amp * np.exp(-x * decay) * np.minimum(x * 300, 1)
def noise(d, amp=0.3, decay=6.0):
    x = t(d); y = rng.uniform(-1, 1, len(x))
    y = np.convolve(y, np.ones(12) / 12, mode="same")
    return y * amp * np.exp(-x * decay)
def seq(*parts): return np.concatenate(parts)
def at(base, extra, start):
    i = int(start * SR); base[i:i + len(extra)] += extra[: len(base) - i]; return base
def save(name, s):
    s = s / max(1.0, np.abs(s).max() / 0.9)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((s * 30000).astype(np.int16).tobytes())

save("msg_stoned", tone(0.6, 220, 110, "saw", 0.45, 3) + noise(0.6, 0.12, 5))
save("msg_chill", seq(tone(0.16, 660, 660, "sine", 0.4, 6), tone(0.3, 880, 880, "sine", 0.4, 5)))
save("msg_cloud", noise(0.7, 0.25, 3) + tone(0.7, 1046, 1046, "sine", 0.25, 4))
save("msg_smoked", seq(tone(0.1, 330, 330, "sq", 0.3, 9), tone(0.2, 495, 495, "sq", 0.3, 7)))
save("msg_blazed", seq(*[tone(0.09, f, f, "sq", 0.28, 8) for f in (392, 494, 587, 784)]))

d = np.zeros(int(0.9 * SR)); at(d, tone(0.18, 660, 660, "sine", 0.5, 7), 0); at(d, tone(0.5, 990, 990, "sine", 0.55, 4), 0.2); at(d, noise(0.5, 0.15, 5), 0.2)
save("msg_double", d)
d = np.zeros(int(1.2 * SR))
for i, f in enumerate((523, 659, 784)): at(d, tone(0.18, f, f, "sq", 0.3, 8), i * 0.16)
for f in (523, 659, 784, 1046): at(d, tone(0.6, f, f, "saw", 0.16, 3), 0.5)
at(d, noise(0.5, 0.2, 5), 0.5)
save("msg_triple", d)
print("message sounds written to", OUT)
