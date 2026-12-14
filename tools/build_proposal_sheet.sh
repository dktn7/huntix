#!/usr/bin/env bash
# Builds the Phase 01 rear three-quarter proposal sheet.
# Left panel is the original back view. The other two are generation proposals.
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
  -i orig_back.png -i ../../$OUT/proposals/pose-04-rear-3q-a.png -i ../../$OUT/proposals/pose-04-rear-3q-b.png \
  -filter_complex "\
[1]scale=300:360[a];[2]scale=300:360[b];[3]scale=300:360[c];\
[0]drawbox=x=100:y=190:w=320:h=400:color=0x1e1a2a:t=fill,\
drawbox=x=460:y=190:w=320:h=400:color=0x1e1a2a:t=fill,\
drawbox=x=820:y=190:w=320:h=400:color=0x1e1a2a:t=fill[bg];\
[bg][a]overlay=110:210[m1];[m1][b]overlay=470:210[m2];[m2][c]overlay=830:210[m3];\
[m3]drawtext=fontfile='$FONT':text='REAR THREE-QUARTER  -  PROPOSALS':fontcolor=0xf2eef7:fontsize=50:x=100:y=60,\
drawtext=fontfile='$REG':text='Generated with the real art as a reference. Keyed, scaled evenly, anchored on the game canvas.':fontcolor=0xa79fb8:fontsize=24:x=102:y=126,\
drawtext=fontfile='$FONT':text='ORIGINAL BACK':fontcolor=0xf2eef7:fontsize=32:x=100:y=620,\
drawtext=fontfile='$REG':text='atlas frame 26, the only rear view':fontcolor=0xa79fb8:fontsize=23:x=100:y=664,\
drawtext=fontfile='$FONT':text='PROPOSAL A':fontcolor=0xf2eef7:fontsize=32:x=460:y=620,\
drawtext=fontfile='$REG':text='short coat, hip rig, taller body':fontcolor=0xa79fb8:fontsize=23:x=460:y=664,\
drawtext=fontfile='$FONT':text='PROPOSAL B':fontcolor=0xf2eef7:fontsize=32:x=820:y=620,\
drawtext=fontfile='$REG':text='taller hair, long coat, slimmer body':fontcolor=0xa79fb8:fontsize=23:x=820:y=664,\
drawtext=fontfile='$FONT':text='DEVIATIONS FROM THE ORIGINAL':fontcolor=0xf2eef7:fontsize=30:x=1180:y=200,\
drawtext=fontfile='$REG':text='A  -  head a little small, coat hem above the knee,'\\:fontcolor=0xa79fb8:fontsize=23:x=1180:y=256,\
drawtext=fontfile='$REG':text='        a holster on the hip that Dabik does not own,'\\:fontcolor=0xa79fb8:fontsize=23:x=1180:y=290,\
drawtext=fontfile='$REG':text='        boots taller than the original laced boot.':fontcolor=0xa79fb8:fontsize=23:x=1180:y=324,\
drawtext=fontfile='$REG':text='B  -  hair matches the original spikes best,'\\:fontcolor=0xa79fb8:fontsize=23:x=1180:y=390,\
drawtext=fontfile='$REG':text='        but the coat reaches the knee and the body'\\:fontcolor=0xa79fb8:fontsize=23:x=1180:y=424,\
drawtext=fontfile='$REG':text='        is too slim, so he reads taller than he is.':fontcolor=0xa79fb8:fontsize=23:x=1180:y=458,\
drawtext=fontfile='$REG':text='Both keep the palette, the shoulder mark, the dark'\\:fontcolor=0xa79fb8:fontsize=23:x=1180:y=524,\
drawtext=fontfile='$REG':text='skin, the gloves and the hood-down collar.':fontcolor=0xa79fb8:fontsize=23:x=1180:y=558,\
drawtext=fontfile='$FONT':text='NEXT CHOICE':fontcolor=0xf2eef7:fontsize=30:x=1180:y=650,\
drawtext=fontfile='$REG':text='Approve A or B as the direction, or send the'\\:fontcolor=0xa79fb8:fontsize=23:x=1180:y=706,\
drawtext=fontfile='$REG':text='corrections and I regenerate from the same art.':fontcolor=0xa79fb8:fontsize=23:x=1180:y=740,\
drawtext=fontfile='$REG':text='Nothing is wired into the game until you approve.':fontcolor=0xa79fb8:fontsize=23:x=1180:y=774" \
  -frames:v 1 -update 1 "../../$OUT/rear-3q-proposal.png"

cd ../..
echo "wrote $OUT/rear-3q-proposal.png"
