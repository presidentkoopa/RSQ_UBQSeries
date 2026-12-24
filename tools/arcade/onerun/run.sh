#!/bin/bash
# run.sh <out folder> [load]: everything in one launch (zscript.txt). TEST ONLY. Needs his yes. "load": scripts only, no map. The packs are those in pk3/, the ones he downloads. ONLY=1: the start and the password, two minutes. ONLY=2: the start and the halls.
set -e
HERE=$(cd "$(dirname "$0")" && pwd); REPO=$(cd "$HERE/../../.." && pwd); OUT=$(realpath -m "$1"); mkdir -p "$OUT/frames" "$OUT/p"; B=${BUILT:-$REPO/pk3}; WAD=${WAD:-/home/claude/rigdata/doom2.wad}
[ -f "$WAD" ] || { echo "doom2.wad is missing"; exit 3; }
rm -rf "$OUT/rig" "$OUT/a"; cp -r "$REPO/tools/rig/bin" "$OUT/rig"; cp "$REPO/tools/rig/PINS" "$OUT/rig/"
# the test copy of Arcade Systems: a made up hand where the headset's is read (one place), the rest byte for byte
mkdir "$OUT/a"; cd "$OUT/a"; unzip -q "$B/RSQ_ArcadeSystems.pk3"
python3 - <<'P'
p='zscript/rsqas/toys.zs'; s=open(p).read()
a="			way[i] = (cos(ang[i]) * cos(pit[i])"; assert s.count(a)==1
s=s.replace(a,"			let xh = RSQASX_Hand(StaticEventHandler.Find(\"RSQASX_Hand\"));\n			if (xh && xh.on) { at = xh.at[i]; ang[i] = xh.a[i]; pit[i] = xh.p[i]; rol[i] = xh.r[i]; }\n"+a)
a="			press[i] = grip[i] && !wasGrip[i];"; assert s.count(a)==1
s=s.replace(a,"			if (xh && xh.on) { grip[i] = xh.g[i]; if (RSQAS_Grips(EventHandler.Find(\"RSQAS_Grips\"))) RSQAS_Grips(EventHandler.Find(\"RSQAS_Grips\")).shut[i] = xh.g[i]; }\n"+a)
s=s.rstrip()+"\nclass RSQASX_Hand : StaticEventHandler { bool on; Vector3 at[2]; double a[2], p[2], r[2]; bool g[2]; }\n"
open(p,'w').write(s)
P
rm -f "$OUT/p/"*; zip -q -r -X "$OUT/p/RSQ_ArcadeSystems_TEST.pk3" .; cd "$HERE"; zip -q -X "$OUT/p/onerun.pk3" zscript.txt MAPINFO.txt CVARINFO.txt
F=(); for m in Environment Score GunBonsaiVR Miniboss Monsters VisualRewards Gadgets Avatar GlowInTheDark; do [ -f "$B/RSQ_$m.pk3" ] || { echo "RSQ_$m.pk3 is missing"; exit 3; }; F+=("$B/RSQ_$m.pk3"); done
cd "$OUT/rig"; export EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 QZ_RES=${RES:-480}; rm -f "$OUT/run.log"
if [ "$2" = load ]; then timeout 400 ./qz -iwad "$WAD" -file "${F[@]}" "$OUT/p/RSQ_ArcadeSystems_TEST.pk3" "$OUT/p/onerun.pk3" -nosound -norun +logfile "$OUT/run.log" > "$OUT/run.out" 2>&1; echo "exit $?"; exit; fi
export QZ_SNDLOG=1 QZ_DUMP_EVERY=${EVERY:-6} QZ_DUMP_DIR="$OUT/frames"
python3 "$HERE/watch.py" "$OUT" & W=$!
LOOK=$(python3 -c "print('wait 15;qz_hmd \$x_hmd;' * 4000 if '${ONLY:-0}' == '0' else 'wait 15;qz_hmd \$x_hmd;rig_key \$x_key tap;' * 1200)")     # (one word of a command line holds 128 KB; a real press only in the short run)
timeout ${SECS:-3000} ./qz -iwad "$WAD" -file "${F[@]}" "$OUT/p/RSQ_ArcadeSystems_TEST.pk3" "$OUT/p/onerun.pk3" -nosound +set x_only ${ONLY:-0} +logfile "$OUT/run.log" "+$LOOK" > "$OUT/run.out" 2>&1 || true
touch "$OUT/over"; wait $W
