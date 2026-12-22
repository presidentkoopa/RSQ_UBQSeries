#!/bin/bash
# one.sh <pack> <game,game|all>: ONE run a game, everything in it, two games at a time, one line a game at the end. The owner's rule (2026-12-22):
# one check per game, batched, at the very end of the work; god mode, spawn what is needed. Nothing else is to be run unless a line here says FAIL.
# In each run: god mode, take every item on the map, kill every monster, save, load, every switch off and on, the next map.
P=$(realpath $1); W=${2:-all}; export P
declare -A N=([P1M4]=P1M5 [TANK]=SHRINE [64UE_SIN]=64UE_DIS [TT01]=TEST01 [C1M1]=C1M2 [MAP05]=MAP06 [MAP15]=MAP16 [MAP01]=MAP02 [MAP17]=MAP13 [MAP51]=MAP52 [MAP25]=MAP26 [MAP08]=MAP12)
SW="rsqgo_up_still rsqgo_up_rests rsqgo_up_heads rsqgo_up_carried rsqgo_lfx_unseen rsqgo_lfx_blood rsqgo_lfx_idle rsqgo_lfx_sky"
OFF=$(for s in $SW; do printf "$s 0; "; done); ON=$(for s in $SW; do printf "$s 1; "; done)
export S1="wait 60; netevent gp_godonly; wait 60; netevent gp_touchall; wait 20; netevent gp_killat:160:60:300; wait 250; save one x; wait 5; load one; wait 40; $OFF wait 15; $ON wait 60; map "
rm -f logs/one.*.res
while read -r n m i f; do
  case ",$W," in *",$n,"*|,all,) ;; *) continue;; esac
  if [ "$i" = - ]; then e=""; else e="IWAD=$PWD/$i"; fi
  echo "$e XARGS='+rsqgo_debug 1' ./run.sh one.$n 200 \"\${S1}${N[$m]}; wait 120; echo ONEEND; quit\" $m $f \$P gp/out/gpprobe.pk3 > /dev/null; L=logs/one.$n.log; e=\$(grep -c '^ONEEND' \$L); a=\$(grep -cE 'VM execution aborted' \$L); k=\$(grep -cE 'GP [0-9]+ killed' \$L); s=\$(grep -c 'Game saved' \$L); x=\$(grep -cE '^${N[$m]} - ' \$L); [ \$e\$s\$x = 111 ] && [ \$k -gt 0 ] && [ \$a = 0 ] && r=ok || r=FAIL; echo \"$n \$r (end \$e, killed \$k, saved \$s, next map \$x, script errors \$a)\" > logs/one.$n.res"
done < games.txt | xargs -P2 -d'\n' -I{} bash -c '{}'
cat logs/one.*.res | sort -k2
