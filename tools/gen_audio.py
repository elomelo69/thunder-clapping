"""Thunder Clapping - original audio generator (pure synthesis, no samples).

Writes mono 44.1kHz 16-bit WAVs into assets/audio/{music,sfx,amb}. The higher
rate keeps hi-hats, crackle and consonants from aliasing at 22.05kHz. Looping
beds are seam-crossfaded by ``loopify`` instead of faded to silence, so the
first and last sample join without a dip or a click.
Everything is generated here, so the soundtrack and SFX are original works.
"""
from __future__ import annotations

import math
import os
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUD = os.path.join(ROOT, "assets", "audio")
SR = 44100
RNG = np.random.default_rng(7)


def t_arr(dur):
    return np.arange(int(SR * dur)) / SR


def env(n, a=0.01, d=0.2, s=0.0, r=0.2, sus=0.6):
    total = n
    ai = int(a * SR)
    di = int(d * SR)
    si = int(s * SR)
    ri = int(r * SR)
    e = np.ones(total) * sus
    if ai > 0:
        e[:ai] = np.linspace(0, 1, ai)
    if di > 0:
        seg = e[ai:ai + di]
        e[ai:ai + len(seg)] = np.linspace(1, sus, len(seg))
    if ri > 0:
        e[-ri:] *= np.linspace(1, 0, ri)
    return e


def sine(f, dur, amp=0.3):
    t = t_arr(dur)
    return np.sin(2 * np.pi * f * t) * amp


def tri(f, dur, amp=0.3):
    t = t_arr(dur)
    return (2 / np.pi) * np.arcsin(np.sin(2 * np.pi * f * t)) * amp


def saw(f, dur, amp=0.2):
    t = t_arr(dur)
    return (2 * ((f * t) % 1) - 1) * amp


def noise(dur, amp=0.3):
    return RNG.uniform(-1, 1, int(SR * dur)) * amp


def lowpass(x, alpha):
    y = np.zeros_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += alpha * (x[i] - acc)
        y[i] = acc
    return y


def fast_lowpass(x, alpha):
    # one-pole filter vectorised using lfilter equivalent
    y = np.empty_like(x)
    acc = 0.0
    a = alpha
    for i in range(len(x)):
        acc = acc + a * (x[i] - acc)
        y[i] = acc
    return y


def bandpass_noise(dur, lo, amp=0.3):
    x = noise(dur, 1.0)
    y = fast_lowpass(x, lo)
    y = y - fast_lowpass(y, lo * 0.25)
    m = np.max(np.abs(y)) or 1.0
    return y / m * amp


def place(buf, sound, start, gain=1.0):
    i = int(start * SR)
    if i >= len(buf):
        return
    n = min(len(sound), len(buf) - i)
    buf[i:i + n] += sound[:n] * gain


def loopify(x, fade=0.6):
    """Make a buffer loop seamlessly.

    The tail is crossfaded into the head and then dropped, so the loop point
    continues the same waveform instead of jumping to silence. This replaces
    the old fade-in/fade-out pairs, which produced an audible dip every loop.
    """
    x = np.asarray(x, dtype=np.float64).copy()
    f = int(fade * SR)
    if f < 8 or f * 2 >= len(x):
        return x
    head = x[:f].copy()
    tail = x[-f:].copy()
    w = np.linspace(0.0, 1.0, f)
    x = x[:-f]
    x[:f] = head * w + tail * (1.0 - w)
    # Impulsive beds (rain droplets) can still leave a one-sample step at the
    # splice. A 4 ms de-click notch at both sides removes it without the audible
    # 0.6 s dip that the old fade-out produced.
    m = min(int(0.004 * SR), len(x) // 4)
    if m > 1:
        x[:m] *= np.linspace(0.0, 1.0, m)
        x[-m:] *= np.linspace(1.0, 0.0, m)
    return x


def norm(x, peak=0.85):
    m = np.max(np.abs(x))
    return x if m < 1e-9 else x / m * peak


def echo(x, delay=0.28, fb=0.32, mixes=3):
    out = x.copy()
    d = int(delay * SR)
    g = fb
    for k in range(1, mixes + 1):
        sh = np.concatenate([np.zeros(d * k), x[:len(x) - d * k]])
        out += sh * g
        g *= fb
    return out


def write_wav(name, data, folder="sfx"):
    path = os.path.join(AUD, folder, name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    data = np.clip(data, -1, 1)
    pcm = (data * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    return name


# ---------------------------------------------------------------------- sfx
def sfx_punch_light():
    d = 0.16
    x = np.zeros(int(SR * d))
    t = t_arr(d)
    thump = np.sin(2 * np.pi * (150 - 60 * t / d) * t) * env(len(t), 0.002, 0.06, 0, 0.08, 0.2)
    place(x, thump, 0, 0.9)
    place(x, bandpass_noise(0.05, 0.55, 0.5) * env(int(0.05 * SR), 0.001, 0.03, 0, 0.01, 0.3), 0.005, 0.8)
    return norm(x, 0.8)


def sfx_punch_heavy():
    d = 0.34
    x = np.zeros(int(SR * d))
    t = t_arr(d)
    thump = np.sin(2 * np.pi * (95 - 40 * t / d) * t) * env(len(t), 0.003, 0.14, 0, 0.16, 0.25)
    place(x, thump, 0, 1.0)
    place(x, bandpass_noise(0.12, 0.4, 0.55) * env(int(0.12 * SR), 0.002, 0.1, 0, 0.02, 0.2), 0, 0.7)
    body = np.sin(2 * np.pi * 62 * t) * env(len(t), 0.004, 0.2, 0, 0.1, 0.3)
    place(x, body, 0.01, 0.6)
    return norm(echo(x, 0.07, 0.18, 1), 0.85)


def sfx_kick():
    d = 0.28
    x = np.zeros(int(SR * d))
    t = t_arr(d)
    thud = np.sin(2 * np.pi * (110 - 55 * t / d) * t) * env(len(t), 0.002, 0.1, 0, 0.14, 0.22)
    place(x, thud, 0, 1.0)
    place(x, bandpass_noise(0.09, 0.5, 0.6) * env(int(0.09 * SR), 0.002, 0.06, 0, 0.02, 0.25), 0, 0.8)
    return norm(x, 0.8)


def sfx_whiff():
    d = 0.24
    x = bandpass_noise(0.22, 0.12, 0.5)
    x *= env(len(x), 0.04, 0.12, 0, 0.06, 0.4)
    return norm(x, 0.5)


def sfx_hit_flesh():
    d = 0.22
    x = np.zeros(int(SR * d))
    t = t_arr(d)
    place(x, np.sin(2 * np.pi * 180 * t) * env(len(t), 0.001, 0.05, 0, 0.13, 0.2), 0, 0.8)
    place(x, bandpass_noise(0.1, 0.35, 0.8) * env(int(0.1 * SR), 0.001, 0.06, 0, 0.03, 0.2), 0, 0.9)
    return norm(x, 0.9)


def sfx_dodge():
    d = 0.3
    x = bandpass_noise(0.30, 0.1, 0.6)
    x *= env(len(x), 0.01, 0.2, 0, 0.08, 0.4)
    t = t_arr(d)
    x += np.sin(2 * np.pi * 420 * t) * env(len(t), 0.01, 0.08, 0, 0.15, 0.1) * 0.25
    return norm(x, 0.5)


def sfx_footstep(i):
    d = 0.12
    x = bandpass_noise(0.12, 0.5, 0.5)
    x *= env(len(x), 0.002, 0.05, 0, 0.05, 0.15)
    t = t_arr(d)
    x += np.sin(2 * np.pi * (90 + i * 12) * t) * env(len(t), 0.002, 0.03, 0, 0.06, 0.1) * 0.3
    return norm(x, 0.35)


## Surface footsteps. Each surface is a short filtered noise body plus a small
## resonant thump, so grass is soft, stone is a click, snow is a crunch and
## shallow water splashes. Variants change the seed and the weight slightly.
SURFACES = {
    "grass": {"lo": 0.30, "dur": 0.14, "body": (95, 0.18), "amp": 0.30},
    "dirt": {"lo": 0.20, "dur": 0.16, "body": (82, 0.30), "amp": 0.38},
    "stone": {"lo": 0.55, "dur": 0.10, "body": (150, 0.22), "amp": 0.34},
    "wood": {"lo": 0.42, "dur": 0.12, "body": (180, 0.35), "amp": 0.32},
    "wet": {"lo": 0.62, "dur": 0.22, "body": (70, 0.12), "amp": 0.30},
    "snow": {"lo": 0.12, "dur": 0.18, "body": (62, 0.10), "amp": 0.34},
    "sand": {"lo": 0.18, "dur": 0.17, "body": (78, 0.12), "amp": 0.28},
}


def sfx_footstep_surface(surface, variant):
    spec = SURFACES.get(surface, SURFACES["grass"])
    d = spec["dur"] * (0.92 + 0.08 * variant)
    x = bandpass_noise(d, float(spec["lo"]), 0.5)
    x *= env(len(x), 0.002, d * 0.35, 0, d * 0.5, 0.18)
    t = t_arr(d)
    freq, body = spec["body"]
    x += np.sin(2 * np.pi * freq * t) * env(len(t), 0.001, 0.03, 0, 0.08, 0.1) * body
    if surface == "wet":
        splash = bandpass_noise(0.06, 0.75, 0.16) * env(int(0.06 * SR), 0.001, 0.02, 0, 0.03, 0.1)
        place(x, splash, 0.012, 1.0)
    if surface == "snow":
        x = fast_lowpass(x, 0.16)
    return norm(x, float(spec["amp"]))


def amb_campfire(dur=16.0):
    """Local fire bed for positional use: the village fire without insects."""
    t = t_arr(dur)
    bed = fast_lowpass(noise(dur, 0.5), 0.05) * 0.25
    rumble = lowpass(noise(dur, 0.2), 0.002) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.12 * t))
    x = bed + rumble * 0.35
    for _ in range(70):
        st = RNG.uniform(0, dur - 0.2)
        n = int(RNG.uniform(0.012, 0.04) * SR)
        c = RNG.uniform(-1, 1, n)
        c = fast_lowpass(c, 0.35) - fast_lowpass(c, 0.12)
        c *= env(n, 0.002, 0.02, 0, 0.012, 0.2)
        place(x, c, st, RNG.uniform(0.03, 0.09))
    return norm(loopify(x, 1.0), 0.5)


def amb_water(dur=14.0):
    """Pond/stream bed: filtered wash plus small bubble chirps."""
    t = t_arr(dur)
    x = fast_lowpass(noise(dur, 0.6), 0.18) * 0.7
    x += fast_lowpass(noise(dur, 0.3), 0.04) * 0.5
    for _ in range(38):
        st = RNG.uniform(0, dur - 0.3)
        n = int(RNG.uniform(0.04, 0.11) * SR)
        tt = np.arange(n) / SR
        f = RNG.uniform(380, 900)
        b = np.sin(2 * np.pi * f * tt) * env(n, 0.005, 0.03, 0, 0.04, 0.1)
        place(x, b, st, RNG.uniform(0.03, 0.09))
    return norm(loopify(x, 1.0), 0.38)


def sfx_thunder():
    d = 3.6
    x = np.zeros(int(SR * d))
    crack = bandpass_noise(0.5, 0.5, 1.0) * env(int(0.5 * SR), 0.001, 0.2, 0, 0.25, 0.4)
    place(x, crack, 0, 0.9)
    rumble = fast_lowpass(noise(d, 1.0), 0.035)
    rumble *= env(len(rumble), 0.08, 1.2, 0.8, 2.0, 0.35)
    place(x, rumble, 0.2, 0.95)
    t = t_arr(d)
    sub = np.sin(2 * np.pi * 38 * t) * env(len(t), 0.1, 1.0, 0.7, 2.2, 0.25)
    place(x, sub, 0.25, 0.5)
    return norm(x, 0.9)


def sfx_rain_loop(dur=24.0):
    x = noise(dur, 1.0)
    x = fast_lowpass(x, 0.55) - fast_lowpass(x, 0.08)
    # slow amplitude swells
    t = t_arr(dur)
    x *= 0.75 + 0.15 * np.sin(2 * np.pi * 0.09 * t) + 0.08 * np.sin(2 * np.pi * 0.23 * t + 1.1)
    return norm(loopify(x, 0.6), 0.34)


def sfx_amb_forest(dur=28.0):
    t = t_arr(dur)
    wind = fast_lowpass(noise(dur, 0.6), 0.06) * (0.55 + 0.3 * np.sin(2 * np.pi * 0.05 * t))
    x = wind * 0.5
    # bird chirps
    for _ in range(26):
        st = RNG.uniform(0.5, dur - 1.5)
        f0 = RNG.uniform(1500, 3200)
        n = int(0.18 * SR)
        tt = np.arange(n) / SR
        sweep = f0 * (1 + 0.6 * tt / 0.18)
        ch = np.sin(2 * np.pi * np.cumsum(sweep) / SR) * env(n, 0.01, 0.06, 0, 0.09, 0.2) * 0.12
        place(x, ch, st, 0.8)
    # insect bed
    ins = np.sin(2 * np.pi * 5200 * t) * (0.5 + 0.5 * np.sin(2 * np.pi * 7.3 * t)) * 0.008
    x += ins
    return norm(loopify(x, 0.8), 0.5)


def sfx_amb_village(dur=24.0):
    t = t_arr(dur)
    bed = fast_lowpass(noise(dur, 0.5), 0.05) * 0.3
    # A soft ember rumble under the fire keeps the bed warm without hiss.
    rumble = lowpass(noise(dur, 0.2), 0.002) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.12 * t))
    x = bed + rumble * 0.4
    # Fire crackle: fewer ticks, band-limited to the 300-2500 Hz body of a
    # real ember and 3-6 dB quieter than the first pass, which was read as
    # static. Raw full-band noise bursts were the harsh part.
    for _ in range(90):
        st = RNG.uniform(0, dur - 0.2)
        n = int(RNG.uniform(0.012, 0.04) * SR)
        c = RNG.uniform(-1, 1, n)
        c = fast_lowpass(c, 0.35) - fast_lowpass(c, 0.12)
        c *= env(n, 0.002, 0.02, 0, 0.012, 0.2)
        place(x, c, st, RNG.uniform(0.03, 0.10))
    # distant night insects
    for f in (2600, 3400):
        x += np.sin(2 * np.pi * f * t) * 0.004 * (0.5 + 0.5 * np.sin(2 * np.pi * 3.1 * t))
    return norm(loopify(x, 0.7), 0.42)


def sfx_ui_move():
    d = 0.07
    x = sine(880, d, 0.3) * env(int(d * SR), 0.001, 0.03, 0, 0.03, 0.2)
    return x


def sfx_ui_confirm():
    d = 0.24
    x = np.zeros(int(SR * d))
    place(x, sine(660, 0.1, 0.3) * env(int(0.1 * SR), 0.002, 0.05, 0, 0.04, 0.3), 0, 0.7)
    place(x, sine(990, 0.14, 0.3) * env(int(0.14 * SR), 0.002, 0.06, 0, 0.07, 0.3), 0.07, 0.6)
    return norm(x, 0.45)


def sfx_ui_back():
    d = 0.18
    x = np.zeros(int(SR * d))
    place(x, sine(440, 0.09, 0.3) * env(int(0.09 * SR), 0.002, 0.05, 0, 0.03, 0.3), 0, 0.6)
    place(x, sine(330, 0.1, 0.3) * env(int(0.1 * SR), 0.002, 0.05, 0, 0.04, 0.3), 0.06, 0.5)
    return norm(x, 0.4)


def sfx_alert():
    d = 0.4
    x = np.zeros(int(SR * d))
    t = t_arr(0.22)
    tone = np.sign(np.sin(2 * np.pi * 740 * t)) * env(len(t), 0.005, 0.08, 0, 0.1, 0.25)
    place(x, tone * 0.25, 0, 1.0)
    place(x, tone * 0.22, 0.2, 1.0)
    return norm(x, 0.5)


def sfx_boss_roar():
    d = 1.5
    t = t_arr(d)
    base = np.sin(2 * np.pi * 74 * t + 3 * np.sin(2 * np.pi * 5 * t))
    x = base * env(len(t), 0.05, 0.5, 0.7, 0.8, 0.35)
    x += fast_lowpass(noise(d, 0.5), 0.08) * env(len(t), 0.05, 0.4, 0.6, 0.9, 0.2)
    return norm(x, 0.85)


def sfx_death():
    d = 0.9
    t = t_arr(d)
    x = np.sin(2 * np.pi * (220 - 140 * t / d) * t) * env(len(t), 0.01, 0.3, 0.4, 0.6, 0.25)
    return norm(x, 0.6)


def sfx_heal():
    d = 0.7
    x = np.zeros(int(SR * d))
    for i, f in enumerate((523, 659, 784, 1046)):
        place(x, sine(f, 0.3, 0.25) * env(int(0.3 * SR), 0.01, 0.1, 0, 0.15, 0.2), i * 0.1, 0.7)
    return norm(echo(x, 0.16, 0.25, 2), 0.5)


def sfx_pickup():
    d = 0.35
    x = np.zeros(int(SR * d))
    for i, f in enumerate((784, 1046)):
        place(x, sine(f, 0.18, 0.3) * env(int(0.18 * SR), 0.002, 0.06, 0, 0.1, 0.2), i * 0.08, 0.7)
    return norm(x, 0.45)


def sfx_boss_swing():
    d = 0.4
    x = bandpass_noise(0.4, 0.09, 0.7) * env(int(0.4 * SR), 0.05, 0.2, 0, 0.15, 0.4)
    return norm(x, 0.55)


# -------------------------------------------------------------------- music
def sfx_chop():
    d = 0.22
    x = np.zeros(int(SR * d))
    t = t_arr(d)
    thock = np.sin(2 * np.pi * (210 - 120 * t / d) * t) * env(len(t), 0.002, 0.07, 0, 0.05, 0.2)
    place(x, thock, 0, 0.55)
    place(x, bandpass_noise(0.09, 0.42, 0.7) * env(int(0.09 * SR), 0.001, 0.06, 0, 0.02, 0.25), 0, 0.85)
    place(x, bandpass_noise(0.14, 0.18, 0.4) * env(int(0.14 * SR), 0.004, 0.1, 0, 0.02, 0.3), 0.02, 0.45)
    return norm(x, 0.8)


def sfx_mine():
    d = 0.3
    x = np.zeros(int(SR * d))
    t = t_arr(d)
    for f, a in ((520, 0.45), (780, 0.3), (1170, 0.18)):
        place(x, np.sin(2 * np.pi * f * t) * env(len(t), 0.001, 0.09, 0, 0.12, 0.15), 0, a)
    place(x, bandpass_noise(0.1, 0.5, 0.6) * env(int(0.1 * SR), 0.001, 0.07, 0, 0.02, 0.2), 0, 0.8)
    return norm(echo(x, 0.05, 0.2, 1), 0.8)


def sfx_fish():
    d = 0.5
    x = np.zeros(int(SR * d))
    t = t_arr(d)
    splash = bandpass_noise(0.38, 0.3, 0.6)
    place(x, splash, 0, 0.6)
    place(x, np.sin(2 * np.pi * (900 - 420 * t / d) * t) * env(len(t), 0.005, 0.2, 0, 0.25, 0.2), 0.05, 0.35)
    return norm(x, 0.65)


def sfx_craft():
    d = 0.6
    x = np.zeros(int(SR * d))
    for i, start in enumerate((0.0, 0.16, 0.32)):
        t = t_arr(0.2)
        hit = np.sin(2 * np.pi * (420 - 120 * t / 0.2) * t) * env(len(t), 0.001, 0.08, 0, 0.1, 0.2)
        place(x, hit, start, 0.55)
        place(x, bandpass_noise(0.06, 0.5, 0.5) * env(int(0.06 * SR), 0.001, 0.04, 0, 0.01, 0.2), start, 0.6)
    return norm(echo(x, 0.09, 0.2, 2), 0.8)


def sfx_plant():
    d = 0.26
    x = np.zeros(int(SR * d))
    t = t_arr(d)
    place(x, np.sin(2 * np.pi * (130 - 50 * t / d) * t) * env(len(t), 0.003, 0.1, 0, 0.12, 0.2), 0, 0.6)
    place(x, bandpass_noise(0.16, 0.2, 0.4) * env(int(0.16 * SR), 0.01, 0.1, 0, 0.04, 0.3), 0.02, 0.5)
    return norm(x, 0.6)


def sfx_coin():
    d = 0.22
    x = np.zeros(int(SR * d))
    t = t_arr(d)
    for i, f in enumerate((1046, 1318)):
        place(x, np.sin(2 * np.pi * f * t) * env(len(t), 0.001, 0.06, 0, 0.1, 0.2), i * 0.07, 0.4)
    return norm(x, 0.55)


def sfx_cluck():
    d = 0.3
    x = np.zeros(int(SR * d))
    t = t_arr(d)
    chirp = np.sin(2 * np.pi * (700 + 500 * t / d) * t) * env(len(t), 0.01, 0.05, 0, 0.06, 0.3)
    place(x, chirp, 0, 0.5)
    place(x, chirp * 0.7, 0.12, 0.4)
    return norm(x, 0.6)


def sfx_moo():
    d = 0.9
    x = np.zeros(int(SR * d))
    t = t_arr(d)
    vib = 1.0 + 0.02 * np.sin(2 * np.pi * 5.0 * t)
    tone = np.sin(2 * np.pi * (150 - 55 * t / d) * t * vib)
    tone *= env(len(t), 0.06, 0.3, 0.4, 0.35, 0.5)
    place(x, tone, 0, 0.6)
    place(x, np.sin(2 * np.pi * 75 * t) * env(len(t), 0.02, 0.2, 0.3, 0.3, 0.3), 0, 0.4)
    return norm(x, 0.6)


def note_freq(semi, root=146.83):  # D3
    return root * (2 ** (semi / 12))


def pad_chord(freqs, dur, amp=0.1):
    out = np.zeros(int(SR * dur))
    t = t_arr(dur)
    for f in freqs:
        for det in (-0.6, 0.0, 0.7):
            out += np.sin(2 * np.pi * (f + det) * t) * amp / 3
    return out * env(len(out), 0.7, 0.8, 0.6, 1.2, 0.55)


def pluck(f, dur, amp=0.2):
    t = t_arr(dur)
    x = (np.sin(2 * np.pi * f * t) * 0.7 + np.sin(2 * np.pi * f * 2 * t) * 0.2 +
         np.sin(2 * np.pi * f * 3 * t) * 0.08)
    return x * np.exp(-t * 7) * amp


def music_explore():
    bpm = 76
    beat = 60 / bpm
    bars = 12
    total = beat * 4 * bars
    buf = np.zeros(int(SR * total))
    # chords: Dm, Bb, F, C  (root D3)
    chords = [
        ([0, 3, 7, 12], [0, 3, 7]),
        ([-4, 3, 7, 12], [-4, 3, 7]),
        ([-7, 0, 5, 12], [-7, 0, 5]),
        ([5, 9, 12, 16], [5, 9, 12]),
    ]
    for b in range(bars):
        ch, _ = chords[b % 4]
        root = note_freq(ch[0])
        pad = pad_chord([root * 2, note_freq(ch[1]) * 2, note_freq(ch[2]) * 2],
                        beat * 4.2, 0.055)
        place(buf, pad, b * 4 * beat, 0.9)
        # bass pulse
        for k in (0, 2.5):
            place(buf, pluck(note_freq(ch[0] - 12), 0.9, 0.16), b * 4 * beat + k * beat, 0.8)
        # sparse melody
        melody = [12, 15, 19, 17, 12, 10, 7, 10]
        rng = np.random.default_rng(100 + b)
        for k in range(4):
            if rng.random() < 0.78:
                semi = melody[(b * 4 + k) % len(melody)] + rng.choice([0, 0, 12])
                st = b * 4 * beat + k * beat + rng.choice([0, 0.5]) * beat
                place(buf, pluck(note_freq(semi), 1.1, 0.11), st, 0.75)
        # soft frame drum
        for k in range(8):
            if k % 2 == 0:
                n = int(0.16 * SR)
                tt = np.arange(n) / SR
                drum = np.sin(2 * np.pi * (84 - 30 * tt / 0.16) * tt) * np.exp(-tt * 26) * 0.16
                place(buf, drum, b * 4 * beat + k * beat / 2, 0.7)
        # shaker
        for k in range(8):
            sh = bandpass_noise(0.04, 0.6, 0.2) * env(int(0.04 * SR), 0.001, 0.02, 0, 0.01, 0.1)
            place(buf, sh, b * 4 * beat + k * beat / 2 + beat / 4, 0.5)
    x = echo(buf, beat / 2, 0.3, 2)
    return norm(loopify(x, 1.2), 0.62)


def music_boss():
    bpm = 104
    beat = 60 / bpm
    bars = 10
    total = beat * 4 * bars
    buf = np.zeros(int(SR * total))
    chords = [([0, 3, 7], 0), ([1, 5, 8], 1), ([-2, 2, 5], -2), ([3, 7, 10], 3)]
    for b in range(bars):
        ch, bass = chords[b % 4]
        root = note_freq(bass - 12)
        # driving bass eighths
        for k in range(8):
            f = root * (1 if k % 4 != 3 else 1.5)
            tt = np.arange(int(0.12 * SR)) / SR
            bnote = (np.sin(2 * np.pi * f * tt) + 0.4 * np.sign(np.sin(2 * np.pi * f * tt)))
            bnote *= np.exp(-tt * 12) * 0.18
            place(buf, bnote, b * 4 * beat + k * beat / 2, 0.8)
        # minor-second tension pad
        pad = pad_chord([note_freq(ch[0]) * 2, note_freq(ch[1]) * 2, note_freq(ch[2]) * 2],
                        beat * 4, 0.05)
        place(buf, pad, b * 4 * beat, 0.85)
        # taiko pattern
        steps = [0, 0.75, 1.5, 2, 2.5, 3, 3.5]
        for k, st in enumerate(steps):
            n = int(0.3 * SR)
            tt = np.arange(n) / SR
            drum = np.sin(2 * np.pi * (72 - 26 * tt / 0.3) * tt) * np.exp(-tt * 14) * 0.3
            drum += bandpass_noise(0.3, 0.25, 0.12) * np.exp(-tt * 24)
            place(buf, drum, b * 4 * beat + st * beat, 0.9 if k % 2 == 0 else 0.6)
        # fast string ostinato
        for k in range(16):
            f = note_freq(ch[k % 3] + 12)
            tt = np.arange(int(0.07 * SR)) / SR
            s = saw(f, 0.07, 0.09) * np.exp(-tt * 22)
            place(buf, s, b * 4 * beat + k * beat / 4, 0.5)
        # brass stabs
        if b % 2 == 1:
            stab = np.zeros(int(0.5 * SR))
            for f in (note_freq(ch[0]), note_freq(ch[1]), note_freq(ch[2])):
                place(stab, saw(f * 2, 0.5, 0.1) * env(int(0.5 * SR), 0.01, 0.15, 0, 0.3, 0.25), 0, 0.6)
            place(buf, stab, b * 4 * beat + 3.5 * beat, 0.8)
    x = echo(buf, beat / 3, 0.2, 1)
    return norm(loopify(x, 0.8), 0.72)


def music_village():
    bpm = 92
    beat = 60 / bpm
    bars = 10
    total = beat * 4 * bars
    buf = np.zeros(int(SR * total))
    chords = [([-7, 0, 3], -7), ([-2, 2, 7], -2), ([0, 5, 9], 0), ([-5, 0, 3], -5)]
    for b in range(bars):
        ch, bass = chords[b % 4]
        pad = pad_chord([note_freq(ch[0]) * 2, note_freq(ch[1]) * 2, note_freq(ch[2]) * 2],
                        beat * 4.1, 0.05)
        place(buf, pad, b * 4 * beat, 0.95)
        # warm plucked accompaniment
        for k in range(4):
            place(buf, pluck(note_freq(ch[k % 3] + 12), 0.7, 0.09),
                  b * 4 * beat + k * beat + 0.05, 0.7)
        # simple melody
        mel = [7, 10, 12, 10, 7, 5, 3, 5]
        rng = np.random.default_rng(50 + b)
        for k in range(4):
            if rng.random() < 0.65:
                f = note_freq(mel[(b * 4 + k) % len(mel)])
                place(buf, pluck(f, 1.4, 0.1), b * 4 * beat + k * beat + 0.1, 0.8)
    x = echo(buf, beat * 0.75, 0.28, 2)
    return norm(loopify(x, 1.0), 0.55)


def main():
    print("sfx...")
    write_wav("punch_light.wav", sfx_punch_light())
    write_wav("punch_heavy.wav", sfx_punch_heavy())
    write_wav("kick.wav", sfx_kick())
    write_wav("whiff.wav", sfx_whiff())
    write_wav("hit_flesh.wav", sfx_hit_flesh())
    write_wav("dodge.wav", sfx_dodge())
    for i in range(3):
        write_wav(f"footstep_{i}.wav", sfx_footstep(i))
    write_wav("thunder.wav", sfx_thunder())
    write_wav("ui_move.wav", sfx_ui_move())
    write_wav("ui_confirm.wav", sfx_ui_confirm())
    write_wav("ui_back.wav", sfx_ui_back())
    write_wav("alert.wav", sfx_alert())
    write_wav("boss_roar.wav", sfx_boss_roar())
    write_wav("boss_swing.wav", sfx_boss_swing())
    write_wav("death.wav", sfx_death())
    write_wav("heal.wav", sfx_heal())
    write_wav("pickup.wav", sfx_pickup())
    write_wav("chop.wav", sfx_chop())
    write_wav("mine.wav", sfx_mine())
    write_wav("fish.wav", sfx_fish())
    write_wav("craft.wav", sfx_craft())
    write_wav("plant.wav", sfx_plant())
    write_wav("coin.wav", sfx_coin())
    write_wav("cluck.wav", sfx_cluck())
    write_wav("moo.wav", sfx_moo())
    for surface in SURFACES:
        for variant in range(3):
            write_wav(f"footstep_{surface}_{variant}.wav",
                      sfx_footstep_surface(surface, variant))
    print("ambience...")
    write_wav("rain.wav", sfx_rain_loop(), "amb")
    write_wav("forest.wav", sfx_amb_forest(), "amb")
    write_wav("village.wav", sfx_amb_village(), "amb")
    write_wav("campfire.wav", amb_campfire(), "amb")
    write_wav("water.wav", amb_water(), "amb")
    print("music...")
    write_wav("explore.wav", music_explore(), "music")
    write_wav("boss.wav", music_boss(), "music")
    write_wav("village.wav", music_village(), "music")
    print("audio generated")


if __name__ == "__main__":
    main()
