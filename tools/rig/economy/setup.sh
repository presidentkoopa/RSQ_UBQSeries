#!/bin/bash
# setup.sh: build the economy rig in $RIG (default /home/claude/rig).
#   ROT   the owner's rotation folder, staged read-only (default /mnt/user-data/uploads/__CurrentRotationDONOTDELETE)
#   IWAD  doom2.wad (default /mnt/user-data/uploads/DOOMWork/doom2.wad; on his computer: E:\DOOMWork\doom2.wad)
#   UBQ   rsq_ubqseries checkout (default /home/claude/rsq_ubqseries); BD22 rsq_brutaldoom_reloaded (default /home/claude/rsq_brutaldoom_reloaded)
# Series pk3s are taken from the repos' pk3/ folders (build them first); BD22 VR Reloaded is the newest 1.2_BD22_VR-Reloaded_*.pk3 there.
set -e
RIG=${RIG:-/home/claude/rig}; ROT=${ROT:-/mnt/user-data/uploads/__CurrentRotationDONOTDELETE}
UBQ=${UBQ:-/home/claude/rsq_ubqseries}; BD22=${BD22:-/home/claude/rsq_brutaldoom_reloaded}
HERE=$(cd "$(dirname "$0")" && pwd)
mkdir -p $RIG/logs $RIG/probes
[ -d $RIG/r ] || { cp -r $UBQ/tools/rig/bin $RIG/r; cp $UBQ/tools/rig/PINS $RIG/r/ 2>/dev/null || true; }
cp $HERE/run.sh $HERE/baseline_bad.txt $RIG/; chmod +x $RIG/run.sh
BDPK=$(ls -1 $BD22/pk3/1.2_BD22_VR-Reloaded_*.pk3 | sort -V | tail -1)
: > $RIG/base.txt
while read -r f; do
  [ -z "$f" ] && continue
  case "$f" in
    1.2_BD22_VR-Reloaded_CURRENT.pk3) echo "$BDPK" >> $RIG/base.txt ;;
    RSQ_*.pk3) echo "$UBQ/pk3/$f" >> $RIG/base.txt ;;
    *) [ -e "$ROT/$f" ] && echo "$ROT/$f" >> $RIG/base.txt || echo "MISSING from the rotation folder: $f" >&2 ;;
  esac
done < $HERE/loadorder.txt
for p in fin fm kq run; do rm -f $RIG/probes/$p.pk3; (cd $HERE/probes/$p && zip -q -r $RIG/probes/$p.pk3 .); done
echo "rig ready in $RIG: $(grep -c . $RIG/base.txt) files in the load order, BD22 VR = $(basename $BDPK)"
