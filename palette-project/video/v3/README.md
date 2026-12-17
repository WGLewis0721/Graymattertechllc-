# Palette v3: hybrid cut (Gemini footage + code motion graphics)

61 s, 1920x1080, 24 fps. HyperFrames project in `hf/`.

- **Footage:** the owner's Gemini-generated clip (`src/gemini.mp4`, not committed), upscaled to 1080p and cut into 6 shots.
- **Code inserts** (`hf/compositions/`): `scatter` (paints become 24 priced apps), `rewrite` (5 agents rewrite one skill, tokens drain),
  `onefolder` (~/Palette fills, one skill written once and read by 5 agents), `ledger` (bills + token budgets), `endcard`.
- **Sound:** ElevenLabs narration (13 lines, loudness-normalised) + two ElevenLabs music pieces edited to picture + code SFX, mixed by `mix3.py`.

Rebuild: put the clip at `src/gemini.mp4`, re-download the VO/music, then
`python3 mix3.py && cd hf && npx hyperframes check && npx hyperframes render --fps 24 --quality delivery -o ../out/palette-v3-hybrid-1080p.mp4`.
