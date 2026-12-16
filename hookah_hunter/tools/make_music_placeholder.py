"""
Makes the placeholder gameplay loop (a slow one-drop reggae-ish groove, 24 s).
  python3 tools/make_music_placeholder.py          (needs numpy + ffmpeg)
Output: assets/audio/music/gameplay.ogg
Delete it or replace it with your own track of the same name (gameplay.ogg / .mp3 / .wav).
"""
import os, subprocess, wave
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "audio", "music")
os.makedirs(OUT_DIR, exist_ok=True)
SR = 44100
BPM = 80
BEAT = 60.0 / BPM
BAR = BEAT * 4
CHORDS = [  # bass, chord tones (Hz)
    (110.00, [220.00, 261.63, 329.63]),   # Am
    (87.31,  [174.61, 220.00, 261.63]),   # F
    (130.81, [261.63, 329.63, 392.00]),   # C
    (98.00,  [196.00, 246.94, 293.66]),   # G
]
BARS = 8
N = int(SR * BAR * BARS)
mix = np.zeros(N, np.float32)
rng = np.random.RandomState(2)

def add(t0, sig):
    i = int(t0 * SR)
    j = min(N, i + len(sig))
    mix[i:j] += sig[: j - i]

def t(dur): return np.arange(int(dur * SR)) / SR

def bass(freq, dur):
    x = t(dur)
    env = np.exp(-x * 3.2) * np.minimum(x * 200, 1)
    return (np.sin(2 * np.pi * freq * x) + 0.35 * np.sin(4 * np.pi * freq * x)) * env * 0.55

def stab(freqs, dur=0.16):
    x = t(dur)
    env = np.exp(-x * 20) * np.minimum(x * 400, 1)
    s = sum(np.sign(np.sin(2 * np.pi * f * x)) * 0.5 + np.sin(2 * np.pi * f * x) for f in freqs)
    return s * env * 0.08

def kick(dur=0.28):
    x = t(dur)
    f = 110 * np.exp(-x * 14) + 42
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-x * 11) * 0.8

def hat(dur=0.05):
    x = t(dur)
    return rng.uniform(-1, 1, len(x)).astype(np.float32) * np.exp(-x * 90) * 0.12

def rim(dur=0.07):
    x = t(dur)
    return np.sin(2 * np.pi * 820 * x) * np.exp(-x * 60) * 0.25

for bar in range(BARS):
    bass_f, chord = CHORDS[bar % 4]
    b0 = bar * BAR
    # walking one-drop bass
    add(b0 + 0 * BEAT, bass(bass_f, BEAT * 1.4))
    add(b0 + 1.5 * BEAT, bass(bass_f * 1.5, BEAT * 0.8))
    add(b0 + 2 * BEAT, bass(bass_f, BEAT * 1.4))
    add(b0 + 3.5 * BEAT, bass(bass_f * 2 if bar % 2 else bass_f * 1.25, BEAT * 0.6))
    # one-drop: kick + rim on beat 3
    add(b0 + 2 * BEAT, kick())
    add(b0 + 2 * BEAT, rim())
    # skank: chord stabs on the off-beats
    for k in range(4):
        add(b0 + (k + 0.5) * BEAT, stab(chord))
    # hats on every eighth
    for k in range(8):
        add(b0 + k * BEAT / 2, hat())

mix = np.tanh(mix * 1.3)
mix /= np.abs(mix).max() / 0.85
wav_path = os.path.join(OUT_DIR, "_tmp.wav")
with wave.open(wav_path, "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((mix * 32000).astype(np.int16).tobytes())
ogg = os.path.join(OUT_DIR, "gameplay.ogg")
r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav_path, "-c:a", "libvorbis", "-q:a", "3", ogg])
os.remove(wav_path)
print("wrote", ogg, "(%.0f KB)" % (os.path.getsize(ogg) / 1024) if r.returncode == 0 else "ffmpeg failed")
