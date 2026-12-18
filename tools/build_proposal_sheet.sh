#!/usr/bin/env bash
# Builds the Phase 01 rear three-quarter proposal sheet.
# Left panel is the original back view, then the three generation proposals.
set -e
cd "$(dirname "$0")/.."
FF=${FF:-ffmpeg}
OUT=docs/phase-01
WORK=.godot/ref
FONT="C\\:/Windows/Fonts/arialbd.ttf"
REG="C\\:/Windows/Fonts/arial.ttf"

mkdir -p "$WORK"
cd "$WORK"

# The original back view for comparison, on the same canvas rules.
"$FF" -y -loglevel error -i ../../art/dabik.png -vf "crop=320:384:640:1536" -frames:v 1 -update 1 orig_back.png

"$FF" -y -loglevel error -f lavfi -i "color=c=0x141018:s=1920x1000" \
  -i orig_back.png -i ../../$OUT/proposals/pose-04-rear-3q-a.png \
  -i ../../$OUT/proposals/pose-04-rear-3q-b.png -i ../../$OUT/proposals/pose-04-rear-3q-c.png \
  -filter_complex "\
[1]scale=280:336[a];[2]scale=280:336[b];[3]scale=280:336[c];[4]scale=280:336[d];\
[0]drawbox=x=70:y=180:w=300:h=380:color=0x1e1a2a:t=fill,\
drawbox=x=410:y=180:w=300:h=380:color=0x1e1a2a:t=fill,\
drawbox=x=750:y=180:w=300:h=380:color=0x1e1a2a:t=fill,\
drawbox=x=1090:y=180:w=300:h=380:color=0x1e1a2a:t=fill,\
drawbox=x=1090:y=180:w=300:h=380:color=0x6b6280:t=2[bg];\
[bg][a]overlay=80:202[m1];[m1][b]overlay=420:202[m2];[m2][c]overlay=760:202[m3];\
[m3][d]overlay=1100:202[m4];\
[m4]drawtext=fontfile='$FONT':text='REAR THREE-QUARTER  -  PROPOSALS':fontcolor=0xf2eef7:fontsize=48:x=70:y=50,\
drawtext=fontfile='$REG':text='Reference is now the full-size four-view sheet. Keyed, scaled evenly, boots on y 373. Nothing is in art/.':fontcolor=0xa79fb8:fontsize=23:x=72:y=116,\
drawtext=fontfile='$FONT':text='ORIGINAL BACK':fontcolor=0xf2eef7:fontsize=30:x=70:y=590,\
drawtext=fontfile='$REG':text='atlas frame 26, armed':fontcolor=0xa79fb8:fontsize=22:x=70:y=630,\
drawtext=fontfile='$FONT':text='A':fontcolor=0xf2eef7:fontsize=30:x=410:y=590,\
drawtext=fontfile='$REG':text='long coat, holster, big head':fontcolor=0xa79fb8:fontsize=22:x=410:y=630,\
drawtext=fontfile='$FONT':text='B':fontcolor=0xf2eef7:fontsize=30:x=750:y=590,\
drawtext=fontfile='$REG':text='long coat, slim, tall boots':fontcolor=0xa79fb8:fontsize=22:x=750:y=630,\
drawtext=fontfile='$FONT':text='C  -  CLOSEST':fontcolor=0x9be49b:fontsize=30:x=1090:y=590,\
drawtext=fontfile='$REG':text='fitted suit, ankle boots, purple trim':fontcolor=0xa79fb8:fontsize=22:x=1090:y=630,\
drawtext=fontfile='$FONT':text='C, AFTER THE FULL-SIZE REFERENCE':fontcolor=0xf2eef7:fontsize=30:x=70:y=720,\
drawtext=fontfile='$REG':text='Matches  -  fitted armour with no coat, hood resting on the shoulders, shoulder rune mark, purple gauntlets and gloves,':fontcolor=0xa79fb8:fontsize=23:x=70:y=770,\
drawtext=fontfile='$REG':text='belt with square buckle and a pouch on the left, thigh straps, knee guards, short lace-up ankle boots with purple soles.':fontcolor=0xa79fb8:fontsize=23:x=70:y=804,\
drawtext=fontfile='$REG':text='Still off  -  body and arms a little slim, head slightly small, fewer plate seams on the back than the original.':fontcolor=0xd07aa8:fontsize=23:x=70:y=850,\
drawtext=fontfile='$REG':text='Unarmed on purpose, as the brief asks for the exploration idle. The original holds two daggers in every pose.':fontcolor=0xa79fb8:fontsize=23:x=70:y=896,\
drawtext=fontfile='$REG':text='Say which of the three notes above to correct and I regenerate from the same sheet.':fontcolor=0xa79fb8:fontsize=23:x=70:y=942" \
  -frames:v 1 -update 1 "../../$OUT/rear-3q-proposal.png"

cd ../..
echo "wrote $OUT/rear-3q-proposal.png"
