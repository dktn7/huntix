#!/usr/bin/env bash
# Builds the Phase 01 master reference sheet from the original Dabik atlas.
# Needs ffmpeg with libfreetype. Nothing here changes art/dabik.png.
set -e
cd "$(dirname "$0")/.."
FF=${FF:-ffmpeg}
OUT=docs/phase-01
WORK=.godot/ref
FONT="C\\:/Windows/Fonts/arialbd.ttf"
REG="C\\:/Windows/Fonts/arial.ttf"

mkdir -p "$OUT" "$WORK"
cd "$WORK"

# Cell size is 320x384. Frame 0 is the side run, frames 24-26 the idle trio.
"$FF" -y -loglevel error -i ../../art/dabik.png -vf "crop=320:384:0:1536"   -frames:v 1 -update 1 f34.png
"$FF" -y -loglevel error -i ../../art/dabik.png -vf "crop=320:384:320:1536" -frames:v 1 -update 1 front.png
"$FF" -y -loglevel error -i ../../art/dabik.png -vf "crop=320:384:0:0"      -frames:v 1 -update 1 side.png
"$FF" -y -loglevel error -i ../../art/dabik.png -vf "crop=320:384:640:1536" -frames:v 1 -update 1 back.png

"$FF" -y -loglevel error \
  -f lavfi -i "color=c=0x141018:s=1920x1200" \
  -i front.png -i f34.png -i side.png -i back.png \
  -filter_complex "\
[1]scale=-1:440[f];[2]scale=-1:440[q];[3]scale=-1:440[s];[4]scale=-1:440[b];\
[0]drawbox=x=100:y=236:w=300:h=460:color=0x1e1a2a:t=fill,\
drawbox=x=440:y=236:w=300:h=460:color=0x1e1a2a:t=fill,\
drawbox=x=780:y=236:w=300:h=460:color=0x1e1a2a:t=fill,\
drawbox=x=1460:y=236:w=300:h=460:color=0x1e1a2a:t=fill,\
drawbox=x=1120:y=236:w=300:h=460:color=0x3a3352:t=2[base];\
[base][f]overlay=100:236[m1];[m1][q]overlay=440:236[m2];[m2][s]overlay=780:236[m3];\
[m3][b]overlay=1460:236[m4];\
[m4]drawtext=fontfile='$FONT':text='REAR 3/4':fontcolor=0x6b6280:fontsize=34:x=1190:y=440,\
drawtext=fontfile='$REG':text='missing in original art':fontcolor=0x6b6280:fontsize=24:x=1156:y=490,\
drawtext=fontfile='$FONT':text='DABIK  -  MASTER REFERENCE  (Phase 01)':fontcolor=0xf2eef7:fontsize=52:x=100:y=70,\
drawtext=fontfile='$REG':text='Source art/dabik.png, frames 24-26 and 0. One pixel stays one pixel.':fontcolor=0xa79fb8:fontsize=26:x=102:y=140,\
drawtext=fontfile='$FONT':text='FRONT':fontcolor=0xf2eef7:fontsize=34:x=100:y=730,\
drawtext=fontfile='$REG':text='frame 25   h 360 px':fontcolor=0xa79fb8:fontsize=24:x=100:y=775,\
drawtext=fontfile='$FONT':text='FRONT 3/4':fontcolor=0xf2eef7:fontsize=34:x=440:y=730,\
drawtext=fontfile='$REG':text='frame 24   h 360 px':fontcolor=0xa79fb8:fontsize=24:x=440:y=775,\
drawtext=fontfile='$FONT':text='SIDE':fontcolor=0xf2eef7:fontsize=34:x=780:y=730,\
drawtext=fontfile='$REG':text='frame 0   h 340 px  -  run pose':fontcolor=0xa79fb8:fontsize=24:x=780:y=775,\
drawtext=fontfile='$FONT':text='BACK':fontcolor=0xf2eef7:fontsize=34:x=1460:y=730,\
drawtext=fontfile='$REG':text='frame 26   h 359 px':fontcolor=0xa79fb8:fontsize=24:x=1460:y=775,\
drawtext=fontfile='$FONT':text='PALETTE FROM THE ORIGINAL SHEET':fontcolor=0xf2eef7:fontsize=30:x=100:y=880,\
drawbox=x=100:y=930:w=120:h=60:color=0x000000:t=fill,\
drawbox=x=240:y=930:w=120:h=60:color=0x181818:t=fill,\
drawbox=x=380:y=930:w=120:h=60:color=0x242424:t=fill,\
drawbox=x=520:y=930:w=120:h=60:color=0x303030:t=fill,\
drawbox=x=660:y=930:w=120:h=60:color=0x3c3c3c:t=fill,\
drawbox=x=800:y=930:w=120:h=60:color=0x243030:t=fill,\
drawbox=x=940:y=930:w=120:h=60:color=0x181824:t=fill,\
drawbox=x=1080:y=930:w=120:h=60:color=0x6b6280:t=fill,\
drawtext=fontfile='$REG':text='000000   181818   242424   303030   3c3c3c    243030   181824   accent':fontcolor=0xa79fb8:fontsize=22:x=100:y=1010,\
drawtext=fontfile='$FONT':text='FIXED RULES':fontcolor=0xf2eef7:fontsize=30:x=100:y=1070,\
drawtext=fontfile='$REG':text='cell 320 x 384   boot line y 373   idle height 360 px   pixel size 0.00725 to 0.0078   rim light from upper left':fontcolor=0xa79fb8:fontsize=24:x=100:y=1116" \
  -frames:v 1 -update 1 "../../$OUT/master-reference.png"

cd ../..
echo "wrote $OUT/master-reference.png"
