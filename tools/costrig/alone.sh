#!/bin/bash
# alone.sh <dir>: each changed mod boots by itself on Doom (Gun Bonsai VR with Gun Bonsai; Glow etc. need nothing)
cd /home/claude/rig
for p in $1/*.pk3; do b=$(basename $p .pk3); L=$p; [ $b = RSQ_GunBonsaiVR ] && printf '%s\n%s\n' $PWD/data/4.01-GunBonsai-0.10.6.pk3 $(realpath $p) > ord_$b.txt || realpath $p > ord_$b.txt
  ORDER=$PWD/ord_$b.txt ./run.sh al_$b 90 "+wait 80; god; summon DoomImp; wait 40; quit" > /tmp/al_$b.txt 2>&1; rm ord_$b.txt; r=$(head -1 /tmp/al_$b.txt); e=$(grep -aE 'Script error, "RSQ|VM execution aborted|errors? (while|,)|Unknown identifier|Invalid global' logs/al_$b.out logs/al_$b.log | sed 's/^[^:]*://' | sort -u | head -3); [ -n "$e" ] && echo "BAD $b: $r | $e" || echo "ok  $r"; done
