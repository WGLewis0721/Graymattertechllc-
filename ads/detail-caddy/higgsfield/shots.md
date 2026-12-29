# Higgsfield cinematic cuts: shot list

Two 15-second vertical ads, each built from three 5-second Higgsfield shots, then assembled and captioned locally by `build-cinematic.sh`.

## Settings

- Model: **Cinema Studio Video v2** (`cinematic_studio_video_v2`)
- Mode: `pro`, aspect ratio `9:16`, duration `5`, sound `off`
- Cost: 7.5 credits per shot. Six shots used 45 of 129.3 credits (84.3 left).
- Clips come back at 24 fps, 1080x1920. The build converts them to 30 fps.

## Composition and camera notes

Applied from the cinematography research:

- Subjects sit on a third line or in the middle third, not dead centre, except the conservator shots, which are deliberately centred and symmetrical.
- Movement is a push-in or a slow dolly, not sideways tracking. Vertical frames make lateral moves feel cramped.
- Shallow depth of field with a 35 mm or 85 mm look, so the subject separates from a dark or blurred background.
- Golden-hour backlight rim-lights the subject; the gallery uses one motivated spotlight from above.
- No handheld shake. Nothing legible on screen; captions and overlays are added in the edit.

## Crew of One

| Shot | Time | Prompt |
|---|---|---|
| 1 | 0:00 to 0:05 | Vertical 9:16 cinematic shot, golden hour. Low-angle medium-wide, 35mm lens look, shallow depth of field. A solo car detailer in a navy cap and blue work shirt stands beside a dark blue sedan, rag in hand, bucket at their feet. Subject on the left third, car filling the right two-thirds. Warm orange sun behind them rim-lights the car roofline and the detailer's shoulders. Slow steady push-in on a dolly, no shake, no handheld. Calm, premium car-commercial realism. No text, no logos. |
| 2 | 0:05 to 0:10 | Vertical 9:16 cinematic close-up, golden hour dusk, 85mm lens look, shallow depth of field. The same solo car detailer in a navy cap and blue coveralls stands by the open door of a dark blue sedan, holds a phone in one hand, its cool white screen lighting the side of their face. Thumb taps the screen, then a small satisfied nod. Subject in the middle third, warm backlight rim-lights the cap and shoulders, background softly blurred into dusk trees. Slow steady push-in, no shake. Clean, no lens flare, no text, no logos. |
| 3 | 0:10 to 0:15 | Vertical 9:16 cinematic wide shot, golden hour sunset, deep focus, 35mm lens look. The detailer in a navy cap and blue coveralls walks away from the camera across an empty lot toward the sunset, a folded cloth over one shoulder and a bucket in hand. Behind them the dark blue sedan gleams in the low sun, reflecting the orange sky. Subject on the right third, open negative space above for a title. Camera holds steady, then dollies forward slowly at walking pace. Warm, calm, premium car-commercial realism. No lens flare, no text, no logos. |

Edit overlays: captions per beat ("The last car of the day.", "Did I do the jambs?", "The last step, checked.", "Crew of one."), a checklist card showing 12 of 13 then 13 of 13 "Job done" (product reveal), and a "Detail Caddy" end card at 13 s.

## Conservator

| Shot | Time | Prompt |
|---|---|---|
| 1 | 0:00 to 0:05 | Vertical 9:16 cinematic shot, dark museum gallery, a single warm spotlight falling from above onto a car door hung upright on a white wall like a painting. A conservator in a white lab coat stands beside it with hands folded. Centered, symmetrical composition, shallow depth of field, very dark surroundings, faint haze in the spotlight. Slow push-in toward the door. Quiet, reverent mood, premium gallery realism. No lens flare, no text, no logos. |
| 2 | 0:05 to 0:10 | Vertical 9:16 cinematic macro close-up, a car door panel under raking warm light from the side. A soft white cloth wipes slowly across the glossy paint from left to right, revealing fine swirl marks that catch the light. Shallow depth of field, slow pull focus from the cloth to the surface. Dark background. No lens flare, no text, no logos. |
| 3 | 0:10 to 0:15 | Vertical 9:16 cinematic locked-off shot, dark gallery, the same warm spotlight. The car door panel is now mirror-clean and glossy, reflecting the light. A conservator in a white coat steps back and gives one slow nod, then the camera dollies in gently on the reflection of the spotlight in the paint. Symmetrical, centered composition, shallow depth of field, calm and reverent. No lens flare, no text, no logos. |

Edit overlays: captions ("A conservator treats a car door like a masterpiece.", "Surface first.", "Record it as found.", "Same angle. After."), BEFORE and AFTER plaques on the wall, and a "Detail Caddy" end card at 12.5 s.

## Known artifacts

- Crew shot 1 has a small green lens flare on the car door. Its prompt did not include the "no lens flare" note (shots 2 and 3 do), so adding it and re-generating shot 1 would likely remove the flare.
- Conservator shot 3 shows a faint, ghosted figure on the door as the conservator steps back. Not a problem in the cut, but a regenerate would be needed for a clean nod.

## Rebuild

Download each shot's result URL into `$TMP/hf/` as `crew-s1.mp4` through `crew-s3.mp4` and `cons-s1.mp4` through `cons-s3.mp4`, then run:

```sh
TMP=/tmp/detail-caddy-build ./higgsfield/build-cinematic.sh
```

The script generates the placeholder sound beds with `tools/make-sfx.py`, assembles the six shots, and writes both final MP4s into the ad folders.
