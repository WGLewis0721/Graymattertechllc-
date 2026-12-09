#!/usr/bin/env python3
"""Placeholder sound for the Detail Caddy animatics: synthesized effects only.
No music and no recorded voice. Usage: make-sfx.py <crew|conservator> <out.wav>"""
import math
import random
import struct
import sys
import wave

SR, DUR = 44100, 15.0
N = int(SR * DUR)
TAU = 2 * math.pi


def place(buf, start, length, fn):
    """Add fn(t) into buf, starting at `start` seconds, for `length` seconds."""
    i0 = int(start * SR)
    for k in range(int(length * SR)):
        j = i0 + k
        if 0 <= j < N:
            buf[j] += fn(k / SR)


def click(rng, amp, decay):
    return lambda t: amp * math.exp(-decay * t) * rng.uniform(-1, 1)


def ping(f, amp, decay):
    return lambda t: amp * math.exp(-decay * t) * math.sin(TAU * f * t)


def blop(f0, f1, amp):
    """Short bubble: pitch sweeps up over 80 ms, then decays."""
    def fn(t):
        f = f0 + (f1 - f0) * min(1.0, t / 0.08)
        return amp * math.exp(-25 * t) * math.sin(TAU * f * t)
    return fn


def crew(buf, rng):
    # Polisher spinning down to a stop
    place(buf, 0.0, 1.8, lambda t: 0.10 * (1 - t / 1.8) * (0.7 + 0.3 * math.sin(TAU * 38 * t)) * math.sin(TAU * 140 * t)
          + 0.03 * (1 - t / 1.8) * rng.uniform(-1, 1))
    # Neighbour's sprinkler, a soft swish under the spot
    place(buf, 2.0, 11.0, lambda t: 0.012 * (0.6 + 0.4 * math.sin(TAU * 1.3 * t)) * rng.uniform(-1, 1))
    # Checklist tap at 8.0s
    place(buf, 8.0, 0.2, click(rng, 0.5, 300))
    place(buf, 8.0, 0.06, ping(2400, 0.25, 120))
    # Van side door latch at 12.2s
    place(buf, 12.2, 0.3, click(rng, 0.6, 120))
    place(buf, 12.2, 0.1, ping(1400, 0.2, 60))


def conservator(buf, rng):
    # One low synth note under the opening
    place(buf, 0.0, 2.0, lambda t: 0.05 * min(1, t / 0.3) * min(1, (2.0 - t) / 0.4) * math.sin(TAU * 110 * t))
    # Pour: faint hiss and a few bubbles
    place(buf, 0.2, 1.2, lambda t: 0.015 * rng.uniform(-1, 1) * (1 - t / 1.2))
    for ts in (0.6, 0.9, 1.25, 1.55, 1.8):
        place(buf, ts, 0.15, blop(380, 620, 0.22))
    # Microfiber squeak on the panel
    place(buf, 2.2, 2.4, lambda t: 0.025 * (0.5 + 0.5 * math.sin(TAU * 6 * t)) * math.sin(TAU * 2700 * t)
          * min(1, t / 0.1) * min(1, (2.4 - t) / 0.2))
    # Metal tap at 8.2s, when the panel turns out to be a car door
    place(buf, 8.2, 0.8, lambda t: 0.4 * math.exp(-6 * t) * math.sin(TAU * 1800 * t)
          + 0.15 * math.exp(-9 * t) * math.sin(TAU * 3600 * t))
    # Label flip tick at 12.25s
    place(buf, 12.25, 0.03, click(rng, 0.25, 400))


def write(path, buf):
    peak = max(1e-9, max(abs(s) for s in buf))
    scale = min(1.0, 0.9 / peak)
    frames = b''.join(struct.pack('<h', int(max(-1.0, min(1.0, s * scale)) * 32767)) for s in buf)
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(frames)


if __name__ == '__main__':
    if len(sys.argv) != 3 or sys.argv[1] not in ('crew', 'conservator'):
        sys.exit('usage: make-sfx.py <crew|conservator> <out.wav>')
    rng = random.Random(3)
    buf = [0.0] * N
    {'crew': crew, 'conservator': conservator}[sys.argv[1]](buf, rng)
    write(sys.argv[2], buf)
    print('wrote', sys.argv[2])
