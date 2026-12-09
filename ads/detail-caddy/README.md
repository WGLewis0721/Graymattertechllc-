# Detail Caddy: 15-second ad animatics

Two ads from the Creative Director Mode slate, rendered for review.

| File | Route | Length |
|---|---|---|
| `crew-of-one/crew-of-one.mp4` | Crew of One (grounded) | 15 s, 1080×1920, 30 fps |
| `conservator/conservator.mp4` | Conservator (unexpected) | 15 s, 1080×1920, 30 fps |

## Fidelity

- These are **animatics**: timed motion graphics that follow the scripts beat by beat. They are not live footage.
- Phone screens are **concept mockups**. Detail Caddy is not a shipping app.
- The conservator's narration appears as **on-screen captions**. No voice was recorded.
- Sound is **synthesized placeholder** (polisher, tap, latch, pour, squeak). There is no music.
- The ratio figures (1 : 9, 400 mL, 40 mL / 360 mL) are **examples**, not a recommended mix.

## Source and rebuild

Each ad is one HTML file driven by `window.render(t)`, where `t` is seconds. The tools render it frame by frame.

```sh
node tools/render-frames.cjs crew-of-one/index.html "$TMP/frames-crew"
python3 tools/make-sfx.py crew "$TMP/crew.wav"
ffmpeg -y -framerate 30 -i "$TMP/frames-crew/f%04d.jpg" -i "$TMP/crew.wav" \
  -c:v libx264 -pix_fmt yuv420p -crf 20 -c:a aac -b:a 160k -t 15 crew-of-one/crew-of-one.mp4
```

Swap `crew` for `conservator` and the matching paths for the second ad.
