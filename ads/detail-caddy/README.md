# Detail Caddy: 15-second ad animatics

Two ads from the Creative Director Mode slate, rebuilt as storyboard-style animatics so the story reads without explanation.

| File | Route | Length |
|---|---|---|
| `crew-of-one/crew-of-one.mp4` | Crew of One (grounded) | 15 s, 1080×1920, 30 fps |
| `crew-of-one/storyboard.png` | Crew of One, six beats with timecodes and on-screen text | 1200 px wide |
| `conservator/conservator.mp4` | Conservator (unexpected) | 15 s, 1080×1920, 30 fps |
| `conservator/storyboard.png` | Conservator, six beats with timecodes and on-screen text | 1200 px wide |

## Story and fidelity

- Each beat has a recognizable person, object, or action, and an on-screen caption that states it. Nothing depends on a voiceover.
- These are **animatics**: flat SVG figures and timed motion that follow the script beat by beat. They are not live footage.
- Phone screens are **concept mockups**. Detail Caddy is not a shipping app.
- The conservator's narration appears as **on-screen captions**. No voice was recorded.
- Sound is **synthesized placeholder** (polisher, tap, latch, pour, squeak). There is no music.
- The ratio figures (1 : 9, 400 mL, 40 mL / 360 mL) are **examples**, not a recommended mix.

## Cinematic cuts (Higgsfield)

Two AI-generated versions were made with Higgsfield Cinema Studio Video v2, built to the cinematography notes in `higgsfield/shots.md`:

| File | Length |
|---|---|
| `crew-of-one/crew-of-one-cinematic.mp4` | 15 s, 1080×1920, 30 fps, captions and checklist card |
| `conservator/conservator-cinematic.mp4` | 15 s, 1080×1920, 30 fps, captions and BEFORE/AFTER plaques |

The shots are generated footage, not live footage. Captions, overlays, and end cards are added in the edit. The animatic versions above stay as the storyboard reference.

## Creative slate (Higgsfield)

Three concepts, two variants each. Each concept has a timed script, the product reveal, and a closing line. The scripts and the recommendation (run Concept A first) are in `higgsfield/slate.md`.

| File | Concept |
|---|---|
| `higgsfield/slate/concept-a-one-step-left.mp4` | A: One step left (safe) |
| `higgsfield/slate/concept-a2-cold-open.mp4` | A2: cold open on the open line |
| `higgsfield/slate/concept-b-same-angle.mp4` | B: Same angle (unexpected) |
| `higgsfield/slate/concept-b2-photos-first.mp4` | B2: photos first |
| `higgsfield/slate/concept-c-start-with-result.mp4` | C: Start with the result (too strange at first) |
| `higgsfield/slate/concept-c2-chronological.mp4` | C2: chronological |

All six are 15 s, 1080×1920, 30 fps. The generated source shots are not committed. `higgsfield/build_slate.py` assembles the cuts from them with ffmpeg and writes overlays (captions, the checklist and calculator cards, the photo card, end cards). It expects `crew.wav` and `conservator.wav` in `TMP`, from `tools/make-sfx.py` (see Rebuild above).

```sh
TMP=/tmp/detail-caddy-build
SHOTS="$TMP/hf"   # crew-s1..3, a-kneel, b-owner, b-react, c-result, c-hands, c-pour (.mp4); photo-before/after.png
TMP="$TMP" SHOTS="$SHOTS" python3 higgsfield/build_slate.py higgsfield/slate
```

## Layout

| Path | What it is |
|---|---|
| `shared/figures.js` | Shared SVG helpers: `person()`, `car()`, `bucket()`, `doorPanel()`, `backdrop()`, swirl marks. Both ads draw their figures from here. |
| `crew-of-one/index.html` | Crew of One animatic. Exposes `window.render(t)`, where `t` is seconds. |
| `conservator/index.html` | Conservator animatic. Same `window.render(t)` contract. |
| `tools/render-frames.cjs` | Renders an animatic to JPEG frames with Playwright (Chromium). |
| `tools/make-sfx.py` | Writes the placeholder sound bed as a WAV: `crew` or `conservator`. |
| `tools/shoot-page.cjs` | Screenshots a full HTML page, used for the storyboard sheets. |

## Rebuild

Set a scratch directory first, then run from the repository root.

```sh
TMP=/tmp/detail-caddy-build   # any scratch directory

# Crew of One
node tools/render-frames.cjs crew-of-one/index.html "$TMP/frames-crew" 30 15
python3 tools/make-sfx.py crew "$TMP/crew.wav"
ffmpeg -y -framerate 30 -i "$TMP/frames-crew/f%04d.jpg" -i "$TMP/crew.wav" \
  -c:v libx264 -pix_fmt yuv420p -crf 18 -preset medium -c:a aac -b:a 128k \
  -shortest -movflags +faststart crew-of-one/crew-of-one.mp4

# Conservator
node tools/render-frames.cjs conservator/index.html "$TMP/frames-conservator" 30 15
python3 tools/make-sfx.py conservator "$TMP/conservator.wav"
ffmpeg -y -framerate 30 -i "$TMP/frames-conservator/f%04d.jpg" -i "$TMP/conservator.wav" \
  -c:v libx264 -pix_fmt yuv420p -crf 18 -preset medium -c:a aac -b:a 128k \
  -shortest -movflags +faststart conservator/conservator.mp4
```

Check each MP4 with `ffprobe` (expect 1080×1920, 30 fps, 15.000 s).

The storyboard PNGs are screenshots of a sheet built from the rendered frames. Each panel shows one frame at the beat's midpoint, with its timecode, a plain description of the action, and the on-screen caption. The sheet source is not committed. To regenerate a sheet, rebuild the HTML from the frames and run `node tools/shoot-page.cjs <sheet.html> <out.png> 1200 1`.
