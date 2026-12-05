"""Soundtrack + sound effects for the BuckMe reel, synthesised from scratch
(no samples, no copyrighted music).  120 BPM, A minor, Am-F-C-G.

Output: build/reel/audio.wav (44.1 kHz stereo, 31.5 s).
Timeline (seconds) must match make_overlay.py / render.sh.
"""
import os
import wave

import numpy as np
from scipy import signal

SR = 44100
DUR = 31.5
BPM = 120
BEAT = 60 / BPM          # 0.5 s
BAR = 4 * BEAT           # 2.0 s
DROP = 1.5               # logo pop = beat drop
OUTRO = 28.5             # outro card
FREEZE = (10.0, 11.0)    # freeze-frame gag: music cuts out
OUT = 'build/reel/audio.wav'
CAPTION_POPS = True  # render.py --no-captions drops the caption "pop" sounds
FACE_GAG = True      # render.py --no-face: no freeze-frame, music keeps going

rng = np.random.default_rng(7)
N = int(DUR * SR)


def t_axis(d):
    return np.arange(int(d * SR)) / SR


def place(buf, sig, at, gain=1.0):
    i = int(at * SR)
    if i >= len(buf):
        return
    j = min(len(buf), i + len(sig))
    buf[i:j] += gain * sig[: j - i]


def lp(x, fc, order=2):
    return signal.sosfilt(signal.butter(order, fc, 'low', fs=SR, output='sos'), x)


def hp(x, fc, order=2):
    return signal.sosfilt(signal.butter(order, fc, 'high', fs=SR, output='sos'), x)


def bp(x, lo, hi, order=2):
    return signal.sosfilt(signal.butter(order, [lo, hi], 'band', fs=SR, output='sos'), x)


def env_ad(n, a, d):
    """Attack/exponential-decay envelope, times in seconds."""
    t = np.arange(n) / SR
    e = np.minimum(1, t / max(a, 1e-4)) * np.exp(-np.maximum(0, t - a) / d)
    return e


def midi(m):
    return 440 * 2 ** ((m - 69) / 12)


# --------------------------------------------------------------- instruments
def kick():
    t = t_axis(0.4)
    f = 45 + 110 * np.exp(-t / 0.045)
    ph = 2 * np.pi * np.cumsum(f) / SR
    body = np.sin(ph) * np.exp(-t / 0.16)
    click = hp(rng.standard_normal(len(t)), 2000) * np.exp(-t / 0.004) * 0.3
    return np.tanh(1.6 * (body + click))


def clap():
    t = t_axis(0.3)
    n = bp(rng.standard_normal(len(t)), 900, 3200)
    e = np.zeros(len(t))
    for k, off in enumerate((0, 0.011, 0.022)):
        e += np.where(t >= off, np.exp(-(t - off) / (0.012 if k < 2 else 0.11)), 0)
    tone = np.sin(2 * np.pi * 190 * t) * np.exp(-t / 0.05) * 0.4
    return 0.8 * n * e / 2 + tone


def hat(open_=False):
    t = t_axis(0.25 if open_ else 0.06)
    n = hp(rng.standard_normal(len(t)), 7500, 4)
    return n * np.exp(-t / (0.09 if open_ else 0.018))


def pluck(f, d=0.35):
    t = t_axis(d)
    s = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(4 * np.pi * f * t) + 0.12 * np.sin(6 * np.pi * f * t)
    return s * env_ad(len(t), 0.003, 0.13)


def pad_chord(freqs, d):
    t = t_axis(d)
    s = np.zeros(len(t))
    for f in freqs:
        for det in (-0.12, 0.12):  # cents-ish detune for width
            ff = f * (1 + det / 100)
            for h in range(1, 7):
                s += np.sin(2 * np.pi * ff * h * t + rng.uniform(0, 6.28)) / h
    s = lp(s, 1800)
    a = np.minimum(1, t / 0.25) * np.minimum(1, (d - t) / 0.25)
    return s * a / (len(freqs) * 6)


def bass_note(f, d):
    t = t_axis(d)
    f_t = f * (1 + 0.6 * np.exp(-t / 0.03))
    s = np.sin(2 * np.pi * np.cumsum(f_t) / SR)
    s = np.tanh(1.8 * s) * env_ad(len(t), 0.005, d * 0.6)
    return s


# ------------------------------------------------------------------- sfx
def key_click():
    t = t_axis(0.05)
    n = bp(rng.standard_normal(len(t)), 2500, 7000) * np.exp(-t / 0.006)
    thock = np.sin(2 * np.pi * rng.uniform(280, 360) * t) * np.exp(-t / 0.012) * 0.5
    return (n + thock) * rng.uniform(0.7, 1.0)


def whoosh(d=0.5, rising=True):
    t = t_axis(d)
    n = rng.standard_normal(len(t))
    out = np.zeros(len(t))
    seg = 512
    for i in range(0, len(t), seg):
        k = i / len(t)
        fc = 300 + (5000 if rising else 2500) * (k if rising else 1 - k)
        b, a = signal.butter(2, [max(fc * 0.5, 60), min(fc * 1.5, SR / 2 - 100)], 'band', fs=SR)
        out[i:i + seg] = signal.lfilter(b, a, n[i:i + seg])
    e = np.sin(np.pi * np.clip(t / d, 0, 1)) ** 1.5
    return out * e * 1.6


def riser(d):
    t = t_axis(d)
    k = t / d
    noise = whoosh(d, True) * k
    f = 200 * 2 ** (3 * k)
    tone = np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.15 * k ** 2
    return noise * 0.6 + tone


def impact():
    t = t_axis(1.4)
    sub = np.sin(2 * np.pi * (38 + 40 * np.exp(-t / 0.08)) * t) * np.exp(-t / 0.45)
    crash = hp(rng.standard_normal(len(t)), 4000) * np.exp(-t / 0.35) * 0.35
    return np.tanh(1.4 * sub) + crash


def coin():
    """'Ka-ching': B5 then E6 with metallic partials."""
    out = np.zeros(int(0.9 * SR))
    for at, f in ((0.0, 987.8), (0.075, 1318.5)):
        t = t_axis(0.8)
        s = sum(a * np.sin(2 * np.pi * f * r * t) for r, a in ((1, 1), (2.76, 0.45), (5.4, 0.2), (2.0, 0.25)))
        place(out, s * np.exp(-t / 0.22) * env_ad(len(t), 0.002, 10), at)
    return out * 0.5


def pop():
    t = t_axis(0.12)
    f = 900 * np.exp(-t / 0.03) + 220
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.035)


def scratch(d=0.45):
    """Vinyl scratch: band-passed noise with fast back-and-forth pitch."""
    t = t_axis(d)
    n = rng.standard_normal(len(t))
    wob = np.sin(2 * np.pi * 7 * t)
    out = np.zeros(len(t))
    seg = 256
    for i in range(0, len(t), seg):
        fc = 1200 + 900 * wob[i]
        b, a = signal.butter(2, [fc * 0.6, fc * 1.4], 'band', fs=SR)
        out[i:i + seg] = signal.lfilter(b, a, n[i:i + seg])
    tone = np.sin(2 * np.pi * np.cumsum(400 + 250 * wob) / SR) * 0.3
    return (out * 1.5 + tone) * np.sin(np.pi * t / d)


def boing():
    t = t_axis(0.6)
    f = 160 + 120 * np.exp(-t / 0.25) + 18 * np.sin(2 * np.pi * 11 * t)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.25)


def shimmer(d=1.2):
    out = np.zeros(int(d * SR))
    for i in range(10):
        f = midi(rng.choice([81, 84, 88, 93, 96]))
        place(out, pluck(f, 0.5) * 0.25, i * d / 12)
    return out


# ------------------------------------------------------------------- music
def build_music():
    drums = np.zeros(N)
    synths = np.zeros(N)
    bass = np.zeros(N)
    kick_env = np.zeros(N)

    prog = [  # (bass root midi, chord midi notes) — Am F C G
        (45, [57, 60, 64]),
        (41, [57, 60, 65]),
        (48, [55, 60, 64]),
        (43, [55, 59, 62]),
    ]
    K, C = kick(), clap()

    # Intro (0 → drop): filtered pad on Am only.
    place(synths, lp(pad_chord([midi(n) for n in prog[0][1]], DROP + 0.3), 700), 0, 0.9)

    bar = 0
    t0 = DROP
    while t0 < OUTRO - 1e-6:
        root, chord = prog[bar % 4]
        freqs = [midi(n) for n in chord]
        place(synths, pad_chord(freqs, BAR + 0.05), t0, 1.0)
        # Arp: 8th notes over chord tones, up an octave on the second half.
        arp = [chord[0], chord[1], chord[2], chord[1] + 12, chord[2], chord[0] + 12, chord[2] + 12, chord[1]]
        for i, m in enumerate(arp):
            place(synths, pluck(midi(m + 12)), t0 + i * BEAT / 2, 0.22)
        # Bass: 1, "and" of 2, 3, (and of 4 on odd bars)
        hits = [(0, 0.45), (1.5, 0.3), (2, 0.45)] + ([(3.5, 0.25)] if bar % 2 else [])
        for b_, d in hits:
            place(bass, bass_note(midi(root - 12), d), t0 + b_ * BEAT, 0.55)
        # Drums
        for b_ in (0, 2) + ((2.5,) if bar % 2 else ()):
            place(drums, K, t0 + b_ * BEAT, 0.9)
            place(kick_env, np.exp(-t_axis(0.3) / 0.11), t0 + b_ * BEAT)
        for b_ in (1, 3):
            place(drums, C, t0 + b_ * BEAT, 0.55)
        for i in range(8):
            place(drums, hat(open_=(i % 4 == 3)), t0 + i * BEAT / 2, 0.16 if i % 2 else 0.24)
        if bar % 4 == 3:  # 16th hat roll into the next phrase
            for i in range(4):
                place(drums, hat(), t0 + 3 * BEAT + i * BEAT / 4, 0.18)
        bar += 1
        t0 += BAR

    # Echo on the arp for space (dotted 8th).
    d = int(0.375 * SR)
    echo = np.zeros(N)
    echo[d:] = synths[:-d]
    synths = synths + 0.25 * lp(echo, 3000)

    # Sidechain pump.
    duck = 1 - 0.55 * np.clip(kick_env, 0, 1)
    music = drums + (synths + bass) * duck

    # Freeze-frame gag: everything drops to a muffled tail, then back in.
    if FACE_GAG:
        a, b = (int(x * SR) for x in FREEZE)
        music[a:b] = lp(music[a:b], 350) * np.linspace(0.6, 0.15, b - a)

    # Outro: stop the groove, keep a long Am pad.
    o = int(OUTRO * SR)
    music[o:] = 0
    place(music, pad_chord([midi(n) for n in (57, 60, 64, 69)], DUR - OUTRO), OUTRO, 1.2)
    return music


def build_sfx():
    s = np.zeros(N)
    # Hook: typing "Vibecoding..." (must match make_overlay.HOOK_TYPING)
    for i in range(13):
        place(s, key_click(), 0.15 + i * 0.085, 0.55)
    place(s, riser(1.3), 0.2, 0.5)
    place(s, whoosh(0.35), 1.2, 0.5)
    # Drop / logo pop
    place(s, impact(), DROP, 0.8)
    place(s, coin(), DROP + 0.08, 0.9)
    place(s, shimmer(1.0), DROP + 0.3, 0.6)
    # Card exit
    place(s, whoosh(0.4, rising=False), 2.8, 0.6)
    # Caption pops
    for at in (3.0, 6.0, 8.5, 12.5, 16.5, 20.5, 23.5) if CAPTION_POPS else ():
        place(s, pop(), at, 0.35)
    # Freeze-frame gag
    if FACE_GAG:
        place(s, scratch(), FREEZE[0] - 0.05, 0.7)
        place(s, boing(), FREEZE[0] + 0.25, 0.55)
        place(s, whoosh(0.3), FREEZE[1] - 0.15, 0.4)
    # Section whoosh into the demo
    place(s, whoosh(0.4), 12.3, 0.45)
    # Outro
    place(s, whoosh(0.45, rising=False), OUTRO - 0.2, 0.6)
    place(s, impact(), OUTRO + 0.1, 0.6)
    place(s, coin(), OUTRO + 0.18, 0.9)
    place(s, shimmer(1.4), OUTRO + 0.5, 0.5)
    return s


def main():
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    music = build_music()
    sfx = build_sfx()
    mix = 0.75 * music + sfx
    # Gentle stereo: tiny Haas delay on the music bed.
    d = int(0.012 * SR)
    left = mix
    right = np.concatenate([np.zeros(d), 0.75 * music[:-d]]) + sfx
    st = np.stack([left, right], axis=1)
    # Fade out the very end, soft clip, normalise peak (loudness done in ffmpeg).
    fade = int(1.0 * SR)
    st[-fade:] *= np.linspace(1, 0, fade)[:, None]
    st = np.tanh(st / np.max(np.abs(st)) * 1.3) * 0.89
    pcm = (st * 32767).astype(np.int16)
    with wave.open(OUT, 'wb') as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print('wrote', OUT)


if __name__ == '__main__':
    main()
