#!/bin/bash
# TEST ONLY. The training hall on the test rig. The owner's word first, for every launch (one check is one launch; he counts them).
#   WAD=<his doom2.wad> play.sh <name> "<console script>" [more packs, full paths]      SET=<weapon set pk3> in RSQ_Avatar's place; RES picture size; EVERY frames between pictures; SECS limit
#   out: /tmp/hall/<name>/run.log and p/*.jpg. Freedoom does not count. THE SCRIPT IS CUT OFF PAST SOME 4,000 LETTERS, without a word: keep it short.
#   start in a room:  wait 70; rsqct_goto <room number>; wait 40; ...     pass a step of RIP's wing:  netevent rsqct_class_step     open a room:  netevent rsqct_class_open <n>
[ -f "$WAD" ] || { echo "his doom2.wad is missing: ask him and stop"; exit 3; }
REPO=$(cd "$(dirname "$0")/../../.." && pwd); O=/tmp/hall/$1; S=$2; N=$1; shift 2; rm -rf "$O"; mkdir -p "$O/p"; cp -r "$REPO/tools/rig/bin" "$O/rig"; cp "$REPO/tools/rig/PINS" "$O/rig/"; cd "$O/rig"
F=(); for m in VisualRewards GlowInTheDark_FIELD_EXPERIMENTAL Monsters Score DistanceGrab Grenade Grapple SlowMo Avatar Saber Wheel FnF Miniboss Controls Companion Whip Gadgets ArcadeSystems GunBonsaiVR; do
  f="$REPO/pk3/RSQ_$m.pk3"; [ $m = Avatar ] && [ -n "$SET" ] && f=$SET; [ -f "$f" ] || { echo "$f is missing"; exit 3; }; F+=("$f"); done
env QZ_PCVR=1 QZ_HMD="0 1.6 0 0 0 0" QZ_RHAND="0.2 1.1 -0.35 30 0 0" QZ_LHAND="-0.2 1.1 -0.35 30 0 0" QZ_RES=${RES:-640} QZ_DUMP_EVERY=${EVERY:-25} QZ_DUMP_DIR="$O/p" EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 timeout ${SECS:-400} \
  ./qz -iwad "$WAD" -file "${F[@]}" "$@" -nosound -nostartup +set rsqco_debug 1 +set rsqct_layout_asked 490588885 +set rsqct_train_asked 1 +set rsqct_hud_asked 1 +set rsqct_offer_gen 2 +set rsqct_training_debug 1 +logfile "$O/run.log" -skill 3 +map RSQCLASS "+$S" > "$O/run.out" 2>&1; echo "exit $?"
python3 - "$O/p" <<'P'
import glob,os,sys
from PIL import Image
for f in sorted(glob.glob(sys.argv[1]+'/*.ppm')): Image.open(f).convert('RGB').save(f[:-3]+'jpg',quality=88); os.remove(f)
P
rm -rf "$O/rig"; tr '\r' '\n' < "$O/run.log" | grep -aE 'cript error|VM exec|Called from|Attempt to|RSQCT CLASS.*(enter|step|open|floor stands)' | grep -v 'gldefs.rstlmodworld' | cut -c1-170 | head -80        # (that lump is the glow pack's own list of lights: hundreds of lines, not the hall's)
