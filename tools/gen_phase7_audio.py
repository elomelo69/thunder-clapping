"""Thunder Clapping - Phase 7 music, ambience and story SFX.

Reuses the Phase 1-6 synthesis helpers so the new regional tracks share the
same instrument palette as the existing soundtrack. Everything is generated
from code: no samples, no paid libraries.
"""
from __future__ import annotations

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_audio import (  # noqa: E402
    SR, bandpass_noise, echo, env, lowpass, noise, note_freq, pad_chord,
    place, pluck, norm, write_wav,
)


def _pad_triad(semis, dur, amp):
    return pad_chord([note_freq(s) * 2 for s in semis], dur, amp)


def _kick(dur=0.22, pitch=90.0, amp=0.18):
    n = int(dur * SR)
    t = np.arange(n) / SR
    return np.sin(2 * np.pi * (pitch - 34 * t / dur) * t) * np.exp(-t * 22) * amp


def _bell(f, dur=1.4, amp=0.12):
    t = np.arange(int(dur * SR)) / SR
    x = (np.sin(2 * np.pi * f * t) * 0.6 + np.sin(2 * np.pi * f * 2.01 * t) * 0.28 +
         np.sin(2 * np.pi * f * 3.02 * t) * 0.12)
    return x * np.exp(-t * 3.2) * amp


def _track(chords, bpm, bars, *, pad_amp=0.05, bass=True, bells=False,
           drums="soft", melody_scale=None, seed=1, bright=1.0, tail=1.0):
    beat = 60.0 / bpm
    total = beat * 4 * bars
    buf = np.zeros(int(SR * total))
    rng = np.random.default_rng(seed)
    scale = melody_scale or [0, 2, 3, 5, 7, 10, 12]
    for b in range(bars):
        semis = chords[b % len(chords)]
        root = note_freq(semis[0])
        pad = _pad_triad(semis, beat * 4.2, pad_amp)
        place(buf, pad, b * 4 * beat, 0.9)
        if bass:
            for k in (0, 2.5):
                place(buf, pluck(note_freq(semis[0] - 12), 1.1, 0.15),
                      b * 4 * beat + k * beat, 0.75)
        for k in range(4):
            if rng.random() < 0.7:
                semi = scale[int(rng.integers(0, len(scale)))]
                at = b * 4 * beat + k * beat + (0.5 * beat if rng.random() < 0.3 else 0)
                voice = _bell(note_freq(semi + 12), 1.6, 0.09) if bells \
                    else pluck(note_freq(semi), 1.2, 0.09)
                place(buf, voice, at, 0.7 * bright)
        if drums == "soft":
            for k in range(4):
                place(buf, _kick(0.18, 78.0, 0.12), b * 4 * beat + k * beat, 0.6)
        elif drums == "march":
            for k in range(4):
                place(buf, _kick(0.2, 86.0, 0.16), b * 4 * beat + k * beat, 0.7)
            for k in range(8):
                sh = bandpass_noise(0.05, 0.4, 0.16) * env(int(0.05 * SR), 0.001,
                                                          0.03, 0, 0.01, 0.1)
                place(buf, sh, b * 4 * beat + k * beat / 2 + beat / 4, 0.5)
        elif drums == "none":
            for k in range(8):
                sh = bandpass_noise(0.08, 0.2, 0.05) * env(int(0.08 * SR), 0.01,
                                                          0.06, 0, 0.01, 0.1)
                place(buf, sh, b * 4 * beat + k * beat / 2, 0.35)
    x = echo(buf, beat / 2, 0.34, 3)
    fade = int(1.1 * SR * tail)
    x[:fade] *= np.linspace(0, 1, fade)
    x[-fade:] *= np.linspace(1, 0, fade)
    return norm(x, 0.62)


def music_swamp():
    # Dm - Bb - Gm - A, slow and waterlogged, with bell droplets
    return _track([[2, 5, 9], [-2, 2, 5], [0, 3, 7], [-2, 1, 5]], 58, 8,
                  pad_amp=0.06, bells=True, drums="none", seed=71, bright=0.8)


def music_frost():
    # A minor add9, airy bells and no kick
    return _track([[0, 3, 7, 14], [-4, 0, 3, 10], [5, 8, 12, 19], [-2, 2, 5, 12]],
                  66, 8, pad_amp=0.045, bells=True, drums="none",
                  melody_scale=[0, 2, 4, 7, 9, 12, 14], seed=72, bright=1.1)


def music_ember():
    # Warm, driving: C minor march
    return _track([[0, 3, 7], [5, 8, 12], [3, 6, 10], [-2, 2, 5]], 84, 8,
                  pad_amp=0.05, drums="march", seed=73, bright=1.0)


def music_ruins():
    # Wide, choral Bb minor with long tails
    return _track([[-2, 1, 5, 10], [-4, 0, 3, 8], [3, 6, 10, 15], [-5, 1, 5, 8]],
                  52, 8, pad_amp=0.075, bells=True, drums="none",
                  melody_scale=[0, 2, 3, 7, 8, 12], seed=74, bright=0.7, tail=1.6)


def music_city():
    # Stormhold: brighter, walking bass, market-day bells
    return _track([[0, 4, 7], [-5, 0, 4], [-3, 2, 5], [-7, -3, 0]], 92, 8,
                  pad_amp=0.045, drums="soft",
                  melody_scale=[0, 2, 4, 5, 7, 9, 11, 12], seed=75, bright=1.15)


def music_storm():
    # Prologue tension: low drone, no beat, thunder under the surface
    beat = 60.0 / 50.0
    bars = 6
    total = beat * 4 * bars
    buf = np.zeros(int(SR * total))
    rng = np.random.default_rng(76)
    for b in range(bars):
        drone = pad_chord([note_freq(-10), note_freq(-5), note_freq(-3)], beat * 4.4, 0.09)
        place(buf, drone, b * 4 * beat, 0.9)
        if rng.random() < 0.6:
            rumble = lowpass(noise(1.6, 0.5), 0.02) * env(int(1.6 * SR), 0.3, 1.0, 0, 0.4, 0.5)
            place(buf, rumble, b * 4 * beat + rng.random() * 2 * beat, 0.5)
        for k in range(3):
            pl = pluck(note_freq(-5 + int(rng.integers(0, 12))), 1.4, 0.05)
            place(buf, pl, b * 4 * beat + (k + 0.5) * beat, 0.5)
    x = echo(buf, beat, 0.4, 3)
    fade = int(1.4 * SR)
    x[:fade] *= np.linspace(0, 1, fade)
    x[-fade:] *= np.linspace(1, 0, fade)
    return norm(x, 0.6)


def amb_swamp(dur=22.0):
    buf = lowpass(noise(dur, 0.4), 0.01) * 0.5
    rng = np.random.default_rng(77)
    for _ in range(90):
        at = rng.random() * (dur - 0.6)
        f = 120 + rng.random() * 160
        croak = (np.sin(2 * np.pi * f * np.arange(int(0.18 * SR)) / SR) *
                 np.exp(-np.arange(int(0.18 * SR)) / SR * 18) * 0.12)
        place(buf, croak, at, 0.7)
    for _ in range(16):
        at = rng.random() * (dur - 1.2)
        chirp = bandpass_noise(0.6, 0.7, 0.05)
        place(buf, chirp, at, 0.5)
    x = lowpass(buf, 0.08)
    return norm(x, 0.5)


def amb_wind(dur=24.0):
    buf = np.zeros(int(SR * dur))
    rng = np.random.default_rng(78)
    for i in range(6):
        at = i * dur / 6.0
        gust = bandpass_noise(dur / 5.5, 0.05 + i * 0.01, 0.28)
        bush = env(len(gust), 1.4, 1.2, 0, 1.6, 0.6)
        place(buf, gust * bush, at, 0.8)
    for _ in range(22):
        at = rng.random() * (dur - 1.0)
        whistle = bandpass_noise(0.9, 0.3, 0.06)
        place(buf, whistle, at, 0.5)
    return norm(lowpass(buf, 0.12), 0.5)


def amb_city(dur=22.0):
    buf = lowpass(noise(dur, 0.3), 0.03) * 0.6
    rng = np.random.default_rng(79)
    for _ in range(120):
        at = rng.random() * (dur - 0.4)
        step = bandpass_noise(0.09, 0.2, 0.05)
        place(buf, step, at, 0.4)
    for i in range(4):
        f = note_freq([0, 7, 12, 5][i])
        place(buf, _bell(f, 2.4, 0.08), i * dur / 4.0 + 1.0, 0.8)
    return norm(lowpass(buf, 0.2), 0.5)


def sfx_heartbeat():
    dur = 1.6
    buf = np.zeros(int(SR * dur))
    for at, amp in ((0.0, 0.9), (0.34, 0.6), (0.86, 0.35)):
        place(buf, _kick(0.3, 58.0, 0.4 * amp), at, 1.0)
    x = lowpass(buf, 0.05)
    return norm(x, 0.7)


def sfx_spark():
    dur = 0.8
    buf = np.zeros(int(SR * dur))
    crack = bandpass_noise(0.28, 0.75, 0.5)
    place(buf, crack, 0.0, 0.9)
    t = np.arange(int(0.45 * SR)) / SR
    zap = np.sin(2 * np.pi * (900 - 1400 * t) * t) * np.exp(-t * 9) * 0.25
    place(buf, zap, 0.02, 0.9)
    for _ in range(9):
        place(buf, bandpass_noise(0.05, 0.8, 0.3), 0.05 + np.random.default_rng(
            int(_ * 13)).random() * 0.5, 0.6)
    x = echo(buf, 0.12, 0.3, 2)
    return norm(x, 0.8)


def sfx_lore():
    dur = 1.2
    buf = np.zeros(int(SR * dur))
    place(buf, _bell(note_freq(12), 1.2, 0.16), 0.0, 1.0)
    place(buf, _bell(note_freq(19), 1.0, 0.1), 0.12, 0.8)
    return norm(echo(buf, 0.16, 0.25, 2), 0.7)


def main() -> None:
    print("music...")
    write_wav("swamp.wav", music_swamp(), "music")
    write_wav("frost.wav", music_frost(), "music")
    write_wav("ember.wav", music_ember(), "music")
    write_wav("ruins.wav", music_ruins(), "music")
    write_wav("city.wav", music_city(), "music")
    write_wav("storm.wav", music_storm(), "music")
    print("ambience...")
    write_wav("swamp.wav", amb_swamp(), "amb")
    write_wav("wind.wav", amb_wind(), "amb")
    write_wav("city.wav", amb_city(), "amb")
    print("sfx...")
    write_wav("heartbeat.wav", sfx_heartbeat())
    write_wav("spark.wav", sfx_spark())
    write_wav("lore.wav", sfx_lore())
    print("phase 7 audio generated")


if __name__ == "__main__":
    main()
