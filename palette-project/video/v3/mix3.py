"""v3 mix: two ElevenLabs music pieces edited to picture, 13 VO lines (loudness-normalised), code SFX, sidechain duck."""
import numpy as np, subprocess
SR = 48000; DUR = 61.0; N = int(SR * DUR); rng = np.random.default_rng(3)
def dec(p): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', p, '-f', 'f32le', '-ac', '2', '-ar', str(SR), '-'], capture_output=True, check=True).stdout, np.float32).reshape(-1, 2).copy()
def rms(x): return float(np.sqrt((x ** 2).mean()) + 1e-12)
def db(v): return 10 ** (v / 20)
def fade(x, fi=0., fo=0.):
    n = len(x); a = int(fi * SR); b = int(fo * SR)
    if a: x[:a] *= np.linspace(0, 1, a)[:, None]
    if b: x[n - b:] *= np.linspace(1, 0, b)[:, None]
    return x
def place(buf, x, t):
    a = int(t * SR); b = min(N, a + len(x)); buf[a:b] += x[:b - a]
m1, m2 = dec('music.mp3'), dec('music2.mp3')
music = np.zeros((N, 2), np.float32)
seg = m1[:int(32.4 * SR)].copy(); calm = seg[:int(10 * SR)]; seg *= db(-23) / rms(calm); place(music, fade(seg, 0, .9), 0)
hit = m1[int(47.8 * SR):int(52.6 * SR)].copy(); hit *= db(-23) / rms(calm) ; place(music, fade(hit, .02, 1.4), 32.4)
res = m2.copy(); res *= db(-22) / rms(res[:int(20 * SR)]); place(music, fade(res, .8, 0), 34.3)
# ── VO: every line to the same loudness (fixes the loud-whisper problem) ──
PL = [(1, .8), (2, 5.0), (3, 10.3), (4, 14.4), (5, 19.2), (6, 24.2), (7, 28.8), (8, 33.2), (9, 35.6), (10, 43.3), (11, 49.2), (12, 53.0), (13, 57.0)]
vo = np.zeros(N, np.float32)
for n, t in PL:
    x = dec(f'vo/l{n:02d}.mp3').mean(1); act = x[np.abs(x) > .02]; x *= db(-17) / rms(act if len(act) else x); place(vo[:, None].reshape(-1, 1), x[:, None], t) if False else None
    a = int(t * SR); b = min(N, a + len(x)); vo[a:b] += x[:b - a]
k = 480; vo -= np.convolve(vo, np.ones(k) / k, 'same')
# ── SFX (code) ──
sfx = np.zeros(N, np.float32); tt = lambda n: np.arange(n) / SR
def lp(x, w): return np.convolve(x, np.ones(int(w)) / int(w), 'same')
def whoosh(t, d=.55, g=.07):
    n = int(d * SR); u = tt(n) / d; x = rng.standard_normal(n); y = lp(x, 40) * np.exp(-((u - .55) ** 2) / .05) * 2.5 + lp(x, 220) * np.exp(-((u - .3) ** 2) / .04) * 6
    a = int(t * SR) - int(.6 * n); sfx[max(0, a):a + n] += (y * np.sin(np.pi * u) * g)[:len(sfx[max(0, a):a + n])]
def tick(t, g=.05, f=2600):
    n = int(.03 * SR); u = tt(n); a = int(t * SR); sfx[a:a + n] += (np.sin(2 * np.pi * f * u) * np.exp(-u * 160) + rng.standard_normal(n) * np.exp(-u * 400) * .3) * g
def ping(t, f=1568, g=.03):
    n = int(.4 * SR); u = tt(n); a = int(t * SR); sfx[a:a + n] += (np.sin(2 * np.pi * f * u) + .4 * np.sin(2 * np.pi * f * 1.5 * u)) * np.exp(-u * 12) * g
def bell(t, f, g=.05):
    n = int(2.2 * SR); u = tt(n); a = int(t * SR); y = sum(am * np.sin(2 * np.pi * f * r * u) * np.exp(-u * dc) for r, am, dc in [(1, 1, 1.8), (2.76, .5, 2.8), (5.4, .3, 4)]); sfx[a:a + n] += y * (1 - np.exp(-u * 900)) * g
for t in [10.0, 14.0, 19.0, 24.0, 35.0, 43.0, 49.0, 53.0]: whoosh(t)
for i in range(24): tick(10.75 + i * .035, .025, 1800 + (i % 5) * 220)
for i in range(24): ping(12.05 + ((i * 7) % 24) * .035, 1319 + (i % 4) * 196, .012)
for tm in np.sort(rng.uniform(19.75, 23.4, 140)): tick(tm, .018 * rng.uniform(.5, 1.3), rng.uniform(2500, 4200))
for i, f in enumerate([880, 1047, 1319, 1568, 1760]): bell(37.6 + i * .14, f, .035)
for t in [39.3, 40.55]: ping(t, 2093, .03)
for i in range(6): tick(50.0 + i * .12, .03, 2200)
sfx = lp(sfx, 2)
# ── duck music under VO ──
env = lp(np.abs(vo), int(.03 * SR)); g = np.clip(env / .05, 0, 1); duck = lp(g, int(.25 * SR)); music *= (1 - .5 * np.clip(duck * 1.4, 0, 1))[:, None]
mix = music + vo[:, None] * .95 + sfx[:, None]
mix = fade(mix, .05, .9)
mix /= np.abs(mix).max() / .9
open('mix_raw.f32', 'wb').write(mix.astype('<f4').tobytes())
subprocess.run(['ffmpeg', '-y', '-v', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', 'mix_raw.f32', '-af', 'loudnorm=I=-14:TP=-1.5:LRA=11', '-ar', str(SR), '-c:a', 'pcm_s16le', 'hf/assets/mix.wav'], check=True)
print('mix ok')
