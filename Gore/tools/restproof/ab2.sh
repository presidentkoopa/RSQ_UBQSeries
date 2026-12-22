#!/bin/bash
# ab2.sh <tag> <pack> <game,game|all> [repeats]: plain and with the pack side by side on two cores, cores swapped each repeat
t=$1; O=$2; w=$3; R=${4:-2}
while read -r n m i f <&3; do
  case ",$w," in *",$n,"*|,all,) ;; *) continue;; esac
  if [ "$i" = - ]; then unset IWAD; else export IWAD=$PWD/$i; fi
  for r in $(seq 0 $((R-1))); do
    (CORE=$((r%2)) ./tm.sh $t.A$r.$n $m $f >/dev/null 2>&1) & (CORE=$((1-r%2)) ./tm.sh $t.B$r.$n $m $f $O >/dev/null 2>&1) & wait
  done
done 3< games.txt
echo done > logs/$t.done
