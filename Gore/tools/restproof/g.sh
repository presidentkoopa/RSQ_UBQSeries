#!/bin/bash
# g.sh <script> <tag> <game,game|all> [extra files]: runs <script> <tag>.<game> <map> <files> <extra> for games of games.txt, JOBS at once
s=$1; t=$2; w=$3; shift 3; X="$*"
while read -r n m i f; do
  case ",$w," in *",$n,"*|,all,) ;; *) continue;; esac
  if [ "$i" = - ]; then e=""; else e="IWAD=$PWD/$i"; fi
  echo "$e $s $t.$n $m $f $X"
done < games.txt | xargs -P${JOBS:-2} -d'\n' -I{} bash -c '{}'
