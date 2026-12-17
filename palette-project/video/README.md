# Palette — "The Bridge" (procedural film)

A 90-second, 1080p/24 commercial generated entirely by code. No stock footage, no AI frames.

- `film.js` — Three.js scene: PBR materials, RoomEnvironment IBL, bloom, halation, chromatic aberration, film grain, letterbox. Every frame is a pure function of time: `setFrame(f)`.
- `render.mjs` — static server + parallel headless Chromium (software WebGL) → JPEG frames.
- `score.py` — numpy additive-synthesis score and sound design; every cue from the cue sheet.
- Voiceover is shown as burned-in captions (no TTS in this pipeline yet).

```bash
npm install
node render.mjs --w 1920 --from 0 --to 2160 --workers 4 --out frames   # ~13 min on 4 cores
python3 score.py score.wav
ffmpeg -framerate 24 -i frames/%05d.jpg -i score.wav \
  -af loudnorm=I=-14:TP=-1.5:LRA=11,afade=t=out:st=89.2:d=0.8 \
  -c:v libx264 -preset slow -crf 21 -pix_fmt yuv420p -c:a aac -b:a 192k -shortest out/palette-the-bridge-1080p.mp4
```
Preview a few frames fast: `node render.mjs --w 640 --times 2,12,35,62,88 --out preview`
