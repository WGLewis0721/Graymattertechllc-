"""Procedural score + sound design for 'The Bridge' (90 s). Pure numpy additive synthesis.
Every cue matches 03-SCRIPT-AND-PRODUCTION.md and the picture timings in film.js."""
import numpy as np, wave, sys
SR = 48000; DUR = 90.0; N = int(SR * DUR)
rng = np.random.default_rng(1977)
L = np.zeros(N); R = np.zeros(N)              # dry mix
wetL = np.zeros(N); wetR = np.zeros(N)        # reverb send

def seg(t0, d): a = int(t0 * SR); b = min(N, a + int(d * SR)); return a, b
def tt(n): return np.arange(n) / SR
def env_ar(n, att, rel, curve=2.0):
    t = tt(n); d = n / SR
    a = np.clip(t / max(att, 1e-4), 0, 1) ** curve; r = np.clip((d - t) / max(rel, 1e-4), 0, 1) ** curve
    return a * r
def nz(n): return rng.standard_normal(n)
def lp(x, w):  # box-smoothing lowpass
    w = max(1, int(w)); k = np.ones(w) / w; return np.convolve(x, k, mode='same')
def hp(x, w): return x - lp(x, w)
def add(sig, t0, g=1.0, pan=0.0, wet=0.0):
    a, b = seg(t0, len(sig) / SR)
    if a >= N or b <= a: return
    s = sig[:b - a] * g; l = s * np.sqrt(.5 * (1 - pan)) * 1.414 * .7071 * 1.0; r = s * np.sqrt(.5 * (1 + pan)) * 1.414 * .7071
    L[a:b] += l; R[a:b] += r
    if wet: wetL[a:b] += l * wet; wetR[a:b] += r * wet

def pad(freqs, t0, d, g=.1, att=1.5, rel=1.5, bright=1.0, wet=.5, vib=.0, pan=0.0):
    n = int(d * SR); t = tt(n); out = np.zeros(n)
    for f in freqs:
        for det in (-.004, 0, .004):
            ff = f * (1 + det) * (1 + vib * .003 * np.sin(2 * np.pi * 5.2 * t))
            ph = 2 * np.pi * np.cumsum(ff) / SR if vib else 2 * np.pi * ff * t
            for k in range(1, 7): out += np.sin(k * ph + k) * (bright ** (k - 1)) / k
    out *= env_ar(n, att, rel) * g / len(freqs)
    add(out, t0, 1.0, pan, wet)

def piano(f, t0, g=.18, d=3.0, wet=.45, pan=0.0):
    n = int(d * SR); t = tt(n); out = np.zeros(n)
    for k, a in enumerate([1, .55, .3, .18, .1, .06], 1): out += a * np.sin(2 * np.pi * f * k * (1 + .0004 * k * k) * t) * np.exp(-t * (1.4 + k * 1.1))
    out *= (1 - np.exp(-t * 700)); add(out, t0, g, pan, wet)

def bell(f, t0, g=.07, d=3.0, wet=.7, pan=0.0):
    n = int(d * SR); t = tt(n); out = np.zeros(n)
    for r_, a, dc in [(1, 1, 1.6), (2.76, .6, 2.4), (5.4, .35, 3.5), (8.93, .2, 5)]: out += a * np.sin(2 * np.pi * f * r_ * t) * np.exp(-t * dc)
    out *= (1 - np.exp(-t * 900)); add(out, t0, g, pan, wet)

def thump(t0, f0=62, g=.5, d=.5, wet=.25):
    n = int(d * SR); t = tt(n); f = f0 * (1 + 1.2 * np.exp(-t * 28)); ph = 2 * np.pi * np.cumsum(f) / SR
    out = np.sin(ph) * np.exp(-t * 9) + .3 * lp(nz(n), 90) * np.exp(-t * 40) * 8
    add(out, t0, g, 0, wet)

def taiko(t0, g=.5, pan=0.0):
    n = int(.9 * SR); t = tt(n); f = 52 + 90 * np.exp(-t * 22); ph = 2 * np.pi * np.cumsum(f) / SR
    out = np.sin(ph) * np.exp(-t * 4.2) + lp(nz(n), 30) * np.exp(-t * 14) * 6 + lp(nz(n), 6) * np.exp(-t * 50) * 3
    add(out, t0, g, pan, .45)

def whoosh(t0, d=.8, g=.12, up=True, pan=0.0):
    n = int(d * SR); t = tt(n) / d; x = nz(n)
    a, b, c = lp(x, 300), lp(x, 60), lp(x, 12)
    w1 = np.exp(-((t - (.2 if up else .8)) ** 2) / .04); w2 = np.exp(-((t - .5) ** 2) / .06); w3 = np.exp(-((t - (.8 if up else .2)) ** 2) / .04)
    out = (a * w1 * 5 + b * w2 * 2.2 + c * w3 * 1.0) * np.sin(np.pi * t) ** 1.5
    add(out, t0, g, pan, .35)

def ping(t0, f=1760, g=.08, pan=0.0):
    n = int(.5 * SR); t = tt(n); out = (np.sin(2 * np.pi * f * t) + .5 * np.sin(2 * np.pi * f * 1.5 * t)) * np.exp(-t * 11) * (1 - np.exp(-t * 2500))
    add(out, t0, g, pan, .25)

def click(t0, g=.05, pan=0.0):
    n = int(.012 * SR); t = tt(n); out = hp(nz(n), 6) * np.exp(-t * 500); add(out, t0, g, pan, 0)

def crackle(t0, t1, density=14, g=.05):
    for _ in range(int((t1 - t0) * density)):
        s = rng.uniform(t0, t1); n = int(rng.uniform(.004, .03) * SR); t = tt(n)
        add(hp(nz(n), 8) * np.exp(-t * rng.uniform(120, 400)), s, g * rng.uniform(.3, 1), rng.uniform(-.7, .7), .1)

def drone(t0, d, f=55, g=.12, att=3, rel=3):
    n = int(d * SR); t = tt(n); out = np.zeros(n)
    for fr, a in [(f, 1), (f * 1.5, .5), (f * 2, .3), (f * 3, .12)]: out += a * np.sin(2 * np.pi * fr * t + 3 * np.sin(2 * np.pi * .07 * t)) * (1 + .15 * np.sin(2 * np.pi * .11 * t))
    out += lp(nz(n), 400) * .5
    add(out * env_ar(n, att, rel) * g, t0, 1, 0, .4)

def riser(t0, d, g=.12, f0=180, f1=1600):
    n = int(d * SR); t = tt(n) / d; f = f0 * (f1 / f0) ** (t ** 1.4); ph = 2 * np.pi * np.cumsum(f) / SR
    tone = sum(np.sin(k * ph) / k for k in range(1, 5)) * .5
    noise = hp(nz(n), 40) * (t ** 2.2) * 2.0
    env = (t ** 1.8)
    add((tone + noise) * env, t0, g, 0, .4)

def shimmer(t0, d=3.5, g=.05):
    n = int(d * SR); t = tt(n); out = np.zeros(n)
    for f in [1046.5, 1318.5, 1568, 2093, 2637, 3136, 4186]: out += np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t * rng.uniform(.8, 1.6)) / 7
    add(out * (1 - np.exp(-t * 60)), t0, g, 0, .8)

def boom(t0, g=.9):
    n = int(4 * SR); t = tt(n); f = 34 + 70 * np.exp(-t * 7); ph = 2 * np.pi * np.cumsum(f) / SR
    out = np.sin(ph) * np.exp(-t * 1.1) + lp(nz(n), 60) * np.exp(-t * 3) * 5 + lp(nz(n), 10) * np.exp(-t * 30) * 4
    add(out, t0, g, 0, .6)

def mute(t0, t1, fade=.03):  # hard silence window (for the dramatic drop-outs)
    a, b = seg(t0, t1 - t0); f = int(fade * SR)
    for arr in (L, R, wetL, wetR):
        arr[a:b] *= 0
        if f and a - f >= 0: arr[a - f:a] *= np.linspace(1, 0, f)

N_ = lambda name, o=4: 440 * 2 ** ((dict(C=-9, D=-7, E=-5, F=-4, G=-2, A=0, B=2)[name[0]] + (1 if '#' in name else 0) + 12 * (o - 4)) / 12)
Am = [N_('A', 2), N_('E', 3), N_('A', 3), N_('C', 4)]; F_ = [N_('F', 2), N_('C', 3), N_('F', 3), N_('A', 3)]; C_ = [N_('C', 3), N_('G', 3), N_('C', 4), N_('E', 4)]; G_ = [N_('G', 2), N_('D', 3), N_('G', 3), N_('B', 3)]

# ── ACT I · 0-28 ───────────────────────────────────────────────
drone(0, 28.4, 55, .16, 4, 1.0)
crackle(0, 5.5, 16, .06)
for i, tm in enumerate(np.arange(.9, 5.0, 1.2)): thump(tm, 60, .38); thump(tm + .24, 54, .26)
thump(2.0, 70, .6)                                          # handprint
pad(Am, 5, 4.4, .16, 1.6, 1.0, .75, .6)                     # strings enter
add(hp(nz(int(.4 * SR)), 50) * env_ar(int(.4 * SR), .03, .35) * .03, 6.0, 1, 0, .2)  # brush foley
for i, tm in enumerate([7.1, 7.4, 7.8]): add(lp(nz(int(.25 * SR)), 12) * env_ar(int(.25 * SR), .05, .18) * .05, tm, 1, 0, .1)
for f, tm in [(N_('A', 4), 9.55), (N_('C', 5), 10.25), (N_('E', 5), 10.95)]: piano(f, tm, .22, 3.5)   # 3 ascending notes under "The palette."
pad(Am, 9.2, 5.6, .15, 1.0, 1.4, .8, .6)
for i, f in enumerate([N_('A', 3), N_('E', 4), N_('A', 4), N_('C', 5), N_('E', 4), N_('A', 4)]): piano(f, 11.6 + i * .42, .09, 2.5)
pad([N_('F', 2), N_('C', 3), N_('A', 3)], 14, 6.3, .2, 2.0, 1.5, .8, .6)    # strings swell, lower register
pad([N_('A', 1), N_('A', 2), N_('E', 3)], 14.5, 5.8, .12, 2.0, 1.5, .6, .4)
pad([N_('A', 2), N_('E', 3)], 20, 8.4, .16, 3.0, 0.2, .45, .6, vib=1)       # sustained cello
add(hp(nz(int(2.5 * SR)), 25) * env_ar(int(2.5 * SR), 1.2, 1.2) * .025, 25.2, 1, 0, .6)  # breath
# ── cut to silence at 28 ──────────────────────────────────────
mute(27.96, 28.34, .02)
# ── ACT II · 28-48 ────────────────────────────────────────────
ping(28.35, 1760, .12)
for i, tm in enumerate(np.cumsum(np.r_[28.8, np.maximum(.08, .8 * .9 ** np.arange(60))])):
    if tm < 46.3: ping(tm, rng.choice([1319, 1568, 1760, 2093, 2349]), .05 + .02 * (tm - 28) / 18, rng.uniform(-.8, .8))
tm = 32.0
while tm < 46.3:
    thump(tm, 55, .22 + .1 * (tm - 32) / 14, .3, .1); tm += .5 - .32 * (tm - 32) / 14.3
riser(32, 14.3, .22, 160, 2000)
for tm in np.sort(rng.uniform(38, 44, 220)): click(tm, .035 * rng.uniform(.5, 1.4), rng.uniform(-.9, .9))
for tm in np.arange(38.0, 44.0, .75): whoosh(tm, .45, .05, True, rng.uniform(-.7, .7))
pad([N_('A', 1), N_('E', 2)], 32, 14.3, .14, 2.0, .05, .5, .3)
mute(46.3, 49.3, .015)                                      # TOKENS = 0 → hard stop → silence
thump(49.0, 50, .35, .6, .6)                                # single heartbeat
n = int(2.6 * SR); t = tt(n); add(np.sin(2 * np.pi * 1240 * t) * np.exp(-t * 3.5) * (1 - np.exp(-t * 3000)) * .5 + .25 * np.sin(2 * np.pi * 1860 * t) * np.exp(-t * 5), 49.55, .16, 0, 1.0)  # gold drop
add(lp(nz(int(1.2 * SR)), 25) * np.exp(-tt(int(1.2 * SR)) * 3.5) * .5, 49.57, .07, 0, .7)   # splash
pad([N_('A', 1), N_('E', 2)], 50, 2.4, .09, 1.2, 1.2, .5, .6)
# ── ACT III · 52-70 ───────────────────────────────────────────
pad(Am, 52, 2.2, .22, .6, .2, .9, .6); pad(F_, 54, 2.0, .22, .2, .2, .9, .6); pad(C_, 56, 2.0, .24, .2, .2, .95, .6); pad(G_, 58, 1.8, .26, .1, .1, 1.0, .6)
for tm in np.arange(52.5, 59.7, .5 - np.linspace(0, .22, 15)[:15].mean() * 0): taiko(tm, .38 + .3 * (tm - 52) / 8, rng.uniform(-.3, .3))
for i in range(24): whoosh(52.6 + i * .1 + 1.0 + (i * .17) % 3.6, .9, .06, True, rng.uniform(-.9, .9))
riser(52, 8, .2, 140, 2400)
mute(59.78, 60.0, .01)                                      # pre-hit silence
boom(60.0, .95); shimmer(60.0, 4.0, .08); taiko(60.0, .7)
pad([N_('C', 2), N_('G', 2), N_('C', 3), N_('E', 3), N_('G', 3)], 60.02, 5.0, .26, .1, 1.6, .9, .6)
pad([N_('C', 4), N_('E', 4), N_('G', 4), N_('C', 5)], 60.02, 4.0, .12, .1, 1.5, 1.0, .7)
for i, f in enumerate([N_('C', 4), N_('E', 4), N_('G', 4), N_('C', 5), N_('G', 4), N_('E', 4)] * 3): piano(f, 64.4 + i * .3, .1, 2.2)
pad([N_('C', 2), N_('G', 2), N_('E', 3)], 64, 6.2, .17, 1.2, 1.2, .8, .6); pad([N_('C', 3), N_('G', 3), N_('C', 4), N_('E', 4)], 65, 5.2, .1, 1.5, 1.2, .8, .7)
click(65.2, .12)
# hub · chimes per connection
pad([N_('A', 2), N_('E', 3), N_('A', 3), N_('C', 4)], 70, 6.2, .18, .6, .8, .85, .6)
for i in range(6): bell([N_('A', 5), N_('C', 6), N_('E', 6), N_('G', 5), N_('D', 6), N_('A', 6)][i], 70.3 + i * .38, .09, 3.0, .7, (i - 2.5) * .3)
for tm in np.arange(70.0, 76.0, .5): thump(tm, 58, .2, .3, .2)
# ── ACT IV · 76-90 ────────────────────────────────────────────
pad(F_, 76, 2.6, .26, .2, .2, .95, .6); pad(C_, 78.4, 2.6, .26, .2, .2, .95, .6); pad(G_, 80.5, 1.6, .26, .2, .5, 1.0, .6)
for tm in np.arange(76.0, 81.0, .25): taiko(tm, .22 if int((tm - 76) * 4) % 2 else .42, rng.uniform(-.3, .3)) if int((tm - 76) * 4) % 2 == 0 else click(tm, .05)
for k in range(5): n = int(.14 * SR); t = tt(n); add(np.sin(2 * np.pi * 1568 * t) * np.exp(-t * 28) * .5, 76.6 + k, .08, (k - 2) * .3, .3); bell(N_('G', 6), 76.6 + k, .05, 1.5, .5)
pad([N_('C', 2), N_('G', 2), N_('C', 3), N_('E', 3), N_('G', 3), N_('C', 4), N_('E', 4)], 81, 5.4, .3, 1.2, 1.4, .9, .6)   # peak, then resolve
pad([N_('C', 5), N_('E', 5), N_('G', 5)], 82, 4.2, .07, 1.5, 1.4, 1.0, .8)
shimmer(84.0, 3.0, .05)
boom(86.3, .85); taiko(86.3, .6); shimmer(86.3, 3.5, .08)
pad([N_('C', 2), N_('G', 2), N_('C', 3), N_('E', 3), N_('G', 3), N_('C', 4)], 86.32, 3.0, .26, .05, 1.6, .9, .6)
# the paint drip button, then one clean piano note
n = int(1.6 * SR); t = tt(n); add(np.sin(2 * np.pi * 980 * t) * np.exp(-t * 6) * (1 - np.exp(-t * 3000)) * .5, 88.95, .2, .1, .9)
piano(N_('C', 5), 89.0, .3, 2.0, .7); piano(N_('C', 3), 89.0, .22, 2.0, .5)

# ── reverb (synthetic stereo IR, FFT convolution) ─────────────
def fftconv(x, h):
    n = len(x) + len(h) - 1; m = 1 << (n - 1).bit_length(); return np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(h, m), m)[:len(x)]
irn = int(2.8 * SR); ti = tt(irn)
def ir(seed):
    r = np.random.default_rng(seed); h = r.standard_normal(irn) * np.exp(-ti * 2.2); h = lp(h, 3) * 1.0; h[:int(.02 * SR)] *= np.linspace(0, 1, int(.02 * SR)); return h / np.sqrt((h ** 2).sum())
L += fftconv(wetL, ir(1)) * .9; R += fftconv(wetR, ir(2)) * .9

# hard drop-outs applied again after reverb so the silences are truly dead
for t0, t1 in [(27.99, 28.34), (46.3, 48.95), (59.8, 59.995)]:
    a_, b_ = seg(t0, t1 - t0); f_ = int(.012 * SR)
    for ch in (L, R): ch[a_:b_] = 0; ch[a_ - f_:a_] *= np.linspace(1, 0, f_)

# ── master: dc-block, soft clip, fade, normalise ──────────────
for ch in (L, R):
    ch -= lp(ch, int(SR / 18))
    f = int(.7 * SR); ch[:f] *= np.linspace(0, 1, f); ch[-f:] *= np.linspace(1, 0, f)
pk = max(np.abs(L).max(), np.abs(R).max()); L /= pk; R /= pk
L = np.tanh(L * 1.6) / np.tanh(1.6); R = np.tanh(R * 1.6) / np.tanh(1.6)
L *= .89; R *= .89
st = np.stack([L, R], 1)
out = sys.argv[1] if len(sys.argv) > 1 else 'score.wav'
with wave.open(out, 'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((st * 32767).astype('<i2').tobytes())
print('wrote', out, 'peak', round(float(np.abs(st).max()), 3), 'rms', round(float(np.sqrt((st ** 2).mean())), 3))
