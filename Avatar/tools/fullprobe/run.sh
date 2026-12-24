#!/bin/bash
# run.sh <pack.pk3> <rig folder> <doom2.wad> <out folder>     THE ONE LAUNCH. Writes <out>/list.txt and <out>/s<step>_<n>.png. Test only.
set -e; H=$(cd "$(dirname "$0")" && pwd); P=$(realpath "$1"); R=$(realpath "$2"); I=$(realpath "$3"); O=$4; mkdir -p "$O"; O=$(realpath "$O"); rm -rf "$O/f"; mkdir -p "$O/f"; rm -f "$O"/*.png "$O/run.log"
(cd "$H" && rm -f "$O/probe.pk3" && zip -q "$O/probe.pk3" CVARINFO.txt MAPINFO.txt zscript.txt); D=$(mktemp -d); mkdir -p "$D/models/rsqav/fit"; cp "$H/../../models/rsqav/fit/rqf_cow_m.jpg" "$D/models/rsqav/fit/rqf_probe_m.jpg"; (cd "$D" && zip -qr "$O/probe.pk3" models)
SCR=$(python3 - "$H/zscript.txt" <<'PY'
import re, sys
T = [int(x) for x in re.search(r'T_\[\] = \{([^}]*)\}', open(sys.argv[1]).read())[1].split(',')]; assert len(T) == 53, len(T)
at = lambda s: sum(T[:s]); H = lambda p: 'qz_hmd "0 1.6 0 %d 0 0"' % p; look = [(at(1), H(-18)), (at(2), H(0)), (at(22), H(-38)), (at(24) + 12, '+crouch'), (at(24) + 66, '-crouch'), (at(25), H(0)), (at(30), H(-22)), (at(35), H(0)), (at(50), H(-22))]; s = 'ssq_debug 0; rsqav_outfit 0; wait 60; gp_go 1; '; now = 0
for w, c in look: s += 'wait %d; %s; ' % (max(1, w - now), c); now = w
print(s + 'wait %d; save fullprobe; wait 40; load fullprobe; wait 70; gp_go 3; wait 200; quit' % (at(52) - now + 190)); print(sum(T), file=sys.stderr)
PY
)
echo "$SCR"; [ -n "$DRY" ] && exit 0
cd "$R"; sed -i "s/^vr_mode=.*/vr_mode=10/; s/^vr_control_scheme=.*/vr_control_scheme=0/" config/qzdoom.ini
env QZ_PCVR=1 QZ_HMD="0 1.6 0 0 0 0" QZ_RHAND="0.28 1.15 -0.42 30 0 0" QZ_LHAND="-0.28 1.15 -0.42 30 0 0" QZ_RES=${QZ_RES:-240} QZ_DUMP_EVERY=2 QZ_DUMP_DIR="$O/f" EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 \
  timeout ${T:-330} ./qz -iwad "$I" -file "$P" $SKINS "$O/probe.pk3" -nosound -nostartup -warp 1 -skill 3 +logfile "$O/run.log" "+$SCR" > "$O/run.out" 2>&1 & W=$!
python3 - "$O" $W <<'PY'
import sys, os, time, re, glob
from PIL import Image
O, pid = sys.argv[1], int(sys.argv[2]); at = {}; alive = lambda: os.path.exists('/proc/%d' % pid)
want = {1: (.7, .95), 4: (.5,), 6: (.9,), 8: (.2, .9), 22: (.52, .56, .6), 23: (.55, .6), 24: (.62, .75), 26: (.97,), 27: (.65,), 28: (.95,), 29: (.75,), 30: (.6, .95), 31: (.5, .9), 32: (.5, .9), 33: (.6, .95), 39: (.9,), 7: (.3, .5, .7), 43: (.28, .5, .66, .86), 47: (.8,), 50: (.12, .29, .45, .62, .79, .95), 51: (.42, .92), 52: (.8,)}
while alive():
    try:
        for m in re.finditer(rb'FP STEP (\d+)', open(O + '/run.log', 'rb').read()): at.setdefault(int(m[1]), time.time())
    except OSError: pass
    time.sleep(.1)
fs = sorted((os.path.getmtime(f), f) for f in glob.glob(O + '/f/*.ppm'))
for s, fr in want.items():
    if s not in at or not fs: continue
    at.setdefault(s + 1, at[s] + 2)
    for i, k in enumerate(fr):
        t = at[s] + (at[s + 1] - at[s]) * k; f = min(fs, key=lambda q: abs(q[0] - t))[1]; Image.open(f).convert('RGB').save('%s/s%02d_%d.png' % (O, s, i))
for _, f in fs: os.remove(f)
print('pictures drawn', len(fs), 'steps begun', len(at), 'seconds', round(max(at.values()) - min(at.values())) if at else 0)
PY
wait $W; echo rc=$?
tr '\r' '\n' < "$O/run.log" | grep -a '^FP' > "$O/list.txt" || true; tr '\r' '\n' < "$O/run.log" | grep -a -iE 'script error|VM exec|Attempt to|, line [0-9]+:|unknown class|exception' | sort | uniq -c | head -20
