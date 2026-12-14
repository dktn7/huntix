#!/usr/bin/env bash
# Builds the Phase 01 five-pose comparison sheet from docs/phase-01/poses/.
# Needs ffmpeg with libfreetype. Reads only; writes the sheet and nothing else.
set -e
cd "$(dirname "$0")/.."
FF=${FF:-ffmpeg}
P=docs/phase-01/poses
OUT=docs/phase-01
WORK=.godot/ref
FONT="C\\:/Windows/Fonts/arialbd.ttf"
REG="C\\:/Windows/Fonts/arial.ttf"

mkdir -p "$WORK"
cd "$WORK"

"$FF" -y -loglevel error -f lavfi -i "color=c=0x141018:s=1920x1000" \
  -i ../../$P/pose-01-front.png -i ../../$P/pose-02-front-3q.png -i ../../$P/pose-03-side.png \
  -i ../../$P/pose-04-rear-3q.png -i ../../$P/pose-05-back.png \
  -filter_complex "\
[1]scale=300:360[a];[2]scale=300:360[b];[3]scale=300:360[c];[4]scale=300:360[d];[5]scale=300:360[e];\
[0]drawbox=x=80:y=200:w=320:h=400:color=0x1e1a2a:t=fill,\
drawbox=x=440:y=200:w=320:h=400:color=0x1e1a2a:t=fill,\
drawbox=x=800:y=200:w=320:h=400:color=0x1e1a2a:t=fill,\
drawbox=x=1160:y=200:w=320:h=400:color=0x1e1a2a:t=fill,\
drawbox=x=1520:y=200:w=320:h=400:color=0x1e1a2a:t=fill,\
drawbox=x=1160:y=200:w=320:h=400:color=0x6b6280:t=2[bg];\
[bg][a]overlay=90:220[m1];[m1][b]overlay=450:220[m2];[m2][c]overlay=810:220[m3];\
[m3][d]overlay=1170:220[m4];[m4][e]overlay=1530:220[m5];\
[m5]drawtext=fontfile='$FONT':text='DABIK  -  DIRECTIONAL POSES  (Phase 01 checkpoint)':fontcolor=0xf2eef7:fontsize=50:x=80:y=70,\
drawtext=fontfile='$REG':text='Prepared from original art at one canvas of 320 x 384, boots on y 373, height 360 px. Uniform scale only, no stretch or skew.':fontcolor=0xa79fb8:fontsize=25:x=82:y=136,\
drawtext=fontfile='$FONT':text='01  FRONT':fontcolor=0xf2eef7:fontsize=32:x=80:y=630,\
drawtext=fontfile='$REG':text='atlas frame 25':fontcolor=0xa79fb8:fontsize=23:x=80:y=674,\
drawtext=fontfile='$FONT':text='02  FRONT 3/4':fontcolor=0xf2eef7:fontsize=32:x=440:y=630,\
drawtext=fontfile='$REG':text='atlas frame 24':fontcolor=0xa79fb8:fontsize=23:x=440:y=674,\
drawtext=fontfile='$FONT':text='03  SIDE':fontcolor=0xf2eef7:fontsize=32:x=800:y=630,\
drawtext=fontfile='$REG':text='legacy profile, keyed':fontcolor=0xa79fb8:fontsize=23:x=800:y=674,\
drawtext=fontfile='$FONT':text='04  REAR 3/4':fontcolor=0xd07aa8:fontsize=32:x=1160:y=630,\
drawtext=fontfile='$REG':text='missing in original art':fontcolor=0xa79fb8:fontsize=23:x=1160:y=674,\
drawtext=fontfile='$FONT':text='05  BACK':fontcolor=0xf2eef7:fontsize=32:x=1520:y=630,\
drawtext=fontfile='$REG':text='atlas frame 26':fontcolor=0xa79fb8:fontsize=23:x=1520:y=674,\
drawtext=fontfile='$FONT':text='STATE AT THIS CHECKPOINT':fontcolor=0xf2eef7:fontsize=30:x=80:y=760,\
drawtext=fontfile='$REG':text='Four of five views exist as original art and are now on one canvas. Rear three-quarter and an unarmed pose are not in any original file.':fontcolor=0xa79fb8:fontsize=24:x=80:y=808,\
drawtext=fontfile='$REG':text='All five are armed, because every original pose holds the daggers. New art is needed for the rear three-quarter and for unarmed idle.':fontcolor=0xa79fb8:fontsize=24:x=80:y=846,\
drawtext=fontfile='$REG':text='Proposed assets live in docs only. art/ is untouched, so the game still uses the approved sheet.':fontcolor=0xa79fb8:fontsize=24:x=80:y=884" \
  -frames:v 1 -update 1 "../../$OUT/directional-poses.png"

cd ../..
echo "wrote $OUT/directional-poses.png"
