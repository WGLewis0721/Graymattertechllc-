#!/bin/bash
set -euo pipefail
# Assembles the Higgsfield cinematic cuts from six 5-second shots. Expects $S/hf/{crew,cons}-s{1,2,3}.mp4 and $S/crew.wav, $S/conservator.wav.
S=${TMP:-/tmp/detail-caddy-build}
H=$S/hf   # downloaded Higgsfield job outputs, one per shot (see higgsfield/shots.md)
REPO=$(cd "$(dirname "$0")/.." && pwd)
SANS=/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf
SERIF=/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf

cap() { echo "drawtext=fontfile=$SERIF:text='$1':fontsize=60:fontcolor=white:x=(w-text_w)/2:y=1610:enable='between(t,$2,$3)'"; }
base() {
  echo "[0:v]fps=30,trim=duration=5,setpts=PTS-STARTPTS,format=yuv420p[v0];[1:v]fps=30,trim=duration=5,setpts=PTS-STARTPTS,format=yuv420p[v1];[2:v]fps=30,trim=duration=5,setpts=PTS-STARTPTS,format=yuv420p[v2];[v0][v1][v2]concat=n=3:v=1:a=0,drawbox=x=0:y=1480:w=1080:h=440:color=black@0.4:t=fill"
}

# ---- Crew of One ----
CREW="$(base)"
CREW+=",$(cap 'The last car of the day.' 0 5)"
CREW+=",$(cap 'Did I do the jambs?' 5 8)"
CREW+=",$(cap 'The last step, checked.' 8 10)"
CREW+=",$(cap 'Crew of one.' 10 13)"
# phone checklist, 12 of 13 then 13 of 13 (product reveal)
CREW+=",drawbox=x=80:y=160:w=920:h=520:color=white@0.94:t=fill:enable='between(t,5.5,8.5)'"
CREW+=",drawtext=fontfile=$SANS:text='Rear detail':fontsize=52:fontcolor=0x22211f:x=130:y=200:enable='between(t,5.5,8.5)'"
CREW+=",drawtext=fontfile=$SANS:text='12 of 13':fontsize=52:fontcolor=0x22211f:x=w-text_w-130:y=200:enable='between(t,5.5,8.5)'"
CREW+=",drawbox=x=120:y=530:w=840:h=80:color=0xf6e7b0@1:t=fill:enable='between(t,5.5,8.5)'"
CREW+=",drawtext=fontfile=$SANS:text='Wheels and tires':fontsize=40:fontcolor=0x3b4a40:x=130:y=300:enable='between(t,5.5,8.5)'"
CREW+=",drawtext=fontfile=$SANS:text='Glass, inside and out':fontsize=40:fontcolor=0x3b4a40:x=130:y=360:enable='between(t,5.5,8.5)'"
CREW+=",drawtext=fontfile=$SANS:text='Tire dressing':fontsize=40:fontcolor=0x3b4a40:x=130:y=420:enable='between(t,5.5,8.5)'"
CREW+=",drawtext=fontfile=$SANS:text='9 more done':fontsize=40:fontcolor=0x3b4a40:x=130:y=480:enable='between(t,5.5,8.5)'"
CREW+=",drawtext=fontfile=$SANS:text='Door jambs, front and rear':fontsize=40:fontcolor=0x22211f:x=150:y=553:enable='between(t,5.5,8.5)'"
CREW+=",drawbox=x=80:y=160:w=920:h=520:color=white@0.94:t=fill:enable='between(t,8.5,10)'"
CREW+=",drawtext=fontfile=$SANS:text='Rear detail':fontsize=52:fontcolor=0x22211f:x=130:y=200:enable='between(t,8.5,10)'"
CREW+=",drawtext=fontfile=$SANS:text='13 of 13':fontsize=52:fontcolor=0x22211f:x=w-text_w-130:y=200:enable='between(t,8.5,10)'"
CREW+=",drawtext=fontfile=$SANS:text='Job done':fontsize=96:fontcolor=0x1f7a4d:x=(w-text_w)/2:y=380:enable='between(t,8.5,10)'"
CREW+=",drawtext=fontfile=$SANS:text='All 13 steps checked':fontsize=40:fontcolor=0x3b4a40:x=(w-text_w)/2:y=520:enable='between(t,8.5,10)'"
# end card
CREW+=",drawbox=x=0:y=0:w=1080:h=1920:color=black@0.78:t=fill:enable='between(t,13,15)'"
CREW+=",drawtext=fontfile=$SANS:text='Detail Caddy':fontsize=120:fontcolor=white:x=(w-text_w)/2:y=860:enable='between(t,13,15)'"
CREW+=",drawtext=fontfile=$SERIF:text='Every step, checked.':fontsize=56:fontcolor=white:x=(w-text_w)/2:y=1020:enable='between(t,13,15)'[out]"

python3 "$REPO/tools/make-sfx.py" crew "$S/crew.wav"
ffmpeg -y -loglevel error -i $H/crew-s1.mp4 -i $H/crew-s2.mp4 -i $H/crew-s3.mp4 -i $S/crew.wav \
  -filter_complex "$CREW" -map "[out]" -map 3:a -t 15 \
  -c:v libx264 -preset medium -crf 18 -pix_fmt yuv420p -c:a aac -b:a 160k -movflags +faststart \
  "$REPO/crew-of-one/crew-of-one-cinematic.mp4"

# ---- Conservator ----
CONS="$(base)"
CONS+=",drawtext=fontfile=$SERIF:text='A conservator treats a car door':fontsize=56:fontcolor=white:x=(w-text_w)/2:y=1580:enable='between(t,0,5)'"
CONS+=",drawtext=fontfile=$SERIF:text='like a masterpiece.':fontsize=56:fontcolor=white:x=(w-text_w)/2:y=1670:enable='between(t,0,5)'"
CONS+=",$(cap 'Surface first.' 5 7.5)"
CONS+=",$(cap 'Record it as found.' 7.5 10)"
CONS+=",$(cap 'Same angle. After.' 10 12.5)"
# BEFORE / AFTER plaques (record on the wall)
CONS+=",drawbox=x=150:y=200:w=780:h=330:color=0xf2eee6@0.97:t=fill:enable='between(t,7.5,10)'"
CONS+=",drawtext=fontfile=$SANS:text='BEFORE':fontsize=30:fontcolor=0x666666:x=200:y=240:enable='between(t,7.5,10)'"
CONS+=",drawtext=fontfile=$SERIF:text='Door panel':fontsize=76:fontcolor=0x22211f:x=200:y=290:enable='between(t,7.5,10)'"
CONS+=",drawtext=fontfile=$SANS:text='Sedan, as found':fontsize=40:fontcolor=0x555555:x=200:y=400:enable='between(t,7.5,10)'"
CONS+=",drawbox=x=150:y=200:w=780:h=330:color=0xf2eee6@0.97:t=fill:enable='between(t,10,12.5)'"
CONS+=",drawtext=fontfile=$SANS:text='AFTER':fontsize=30:fontcolor=0x666666:x=200:y=240:enable='between(t,10,12.5)'"
CONS+=",drawtext=fontfile=$SERIF:text='Door panel':fontsize=76:fontcolor=0x22211f:x=200:y=290:enable='between(t,10,12.5)'"
CONS+=",drawtext=fontfile=$SANS:text='Sedan, after treatment':fontsize=40:fontcolor=0x555555:x=200:y=400:enable='between(t,10,12.5)'"
# end card
CONS+=",drawbox=x=0:y=0:w=1080:h=1920:color=black@0.78:t=fill:enable='between(t,12.5,15)'"
CONS+=",drawtext=fontfile=$SANS:text='Detail Caddy':fontsize=120:fontcolor=white:x=(w-text_w)/2:y=860:enable='between(t,12.5,15)'"
CONS+=",drawtext=fontfile=$SERIF:text='Every restoration needs a record.':fontsize=52:fontcolor=white:x=(w-text_w)/2:y=1020:enable='between(t,12.5,15)'[out]"

python3 "$REPO/tools/make-sfx.py" conservator "$S/conservator.wav"
ffmpeg -y -loglevel error -i $H/cons-s1.mp4 -i $H/cons-s2.mp4 -i $H/cons-s3.mp4 -i $S/conservator.wav \
  -filter_complex "$CONS" -map "[out]" -map 3:a -t 15 \
  -c:v libx264 -preset medium -crf 18 -pix_fmt yuv420p -c:a aac -b:a 160k -movflags +faststart \
  "$REPO/conservator/conservator-cinematic.mp4"
echo built
