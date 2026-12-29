"""Final mix: procedural score (score.wav) + ElevenLabs VO lines placed to picture, with sidechain ducking."""
import numpy as np, subprocess, wave
SR = 48000
def read_wav(p):
    w = wave.open(p); x = np.frombuffer(w.readframes(w.getnframes()), '<i2').reshape(-1, w.getnchannels()).astype(np.float32) / 32768; return x
def decode(p, tempo=1.0):
    af = ['-af', f'atempo={tempo}'] if tempo != 1.0 else []
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', p, *af, '-f', 'f32le', '-ac', '1', '-ar', str(SR), '-'], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).copy()

music = read_wav('score.wav'); N = len(music)
# (line, start seconds, tempo) — matches the caption timings in film2.js
PLACE = [(1, 1.3, 1), (2, 5.2, 1), (3, 9.6, 1), (4, 14.5, 1), (5, 20.8, 1), (6, 28.4, 1), (7, 32.7, 1), (8, 38.5, 1),
         (9, 44.1, 1), (10, 52.4, 1), (11, 60.6, 1), (12, 64.6, 1), (13, 69.9, 1.12), (14, 77.6, 1.06), (15, 83.4, 1), (16, 87.0, 1)]
vo = np.zeros(N, np.float32)
for n, t0, tempo in PLACE:
    x = decode(f'assets/vo/vo{n:02d}.mp3', tempo)
    x = x / (np.abs(x).max() + 1e-9) * .9
    a = int(t0 * SR); b = min(N, a + len(x)); vo[a:b] += x[:b - a]
# gentle VO polish: high-pass rumble, tiny room
k = 480; vo = vo - np.convolve(vo, np.ones(k) / k, mode='same')
ir = np.random.default_rng(3).standard_normal(int(.35 * SR)) * np.exp(-np.arange(int(.35 * SR)) / SR * 14); ir /= np.sqrt((ir ** 2).sum())
m = 1 << (N + len(ir)).bit_length(); room = np.fft.irfft(np.fft.rfft(vo, m) * np.fft.rfft(ir, m), m)[:N]
vo_mix = vo + room * .08
# sidechain duck: envelope of VO, attack 15 ms, release 350 ms
env = np.abs(vo); win = int(.02 * SR); env = np.convolve(env, np.ones(win) / win, mode='same')
duck = np.zeros(N, np.float32); g = 0.0; att = 1 - np.exp(-1 / (.015 * SR)); rel = 1 - np.exp(-1 / (.35 * SR))
target = np.clip(env / .08, 0, 1)
for i in range(0, N, 64):   # block-rate smoothing is plenty for a duck
    tg = target[i:i + 64].max(); g += (tg - g) * (1 - (1 - (att if tg > g else rel)) ** 64); duck[i:i + 64] = g
gain = 1 - .55 * duck
out = music * gain[:, None] + vo_mix[:, None] * np.array([[.92, .92]])
out /= np.abs(out).max() / .95
with wave.open('mix.wav', 'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((out * 32767).astype('<i2').tobytes())
print('mix.wav', round(N / SR, 2), 's')
