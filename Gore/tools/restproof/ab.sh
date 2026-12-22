#!/bin/bash
# ab.sh <tag> <pack>: every game twice, plain and with the pack side by side, cores swapped
t=$1; O=$2
g() { n=$1; shift
 for r in 0 1; do
 (CORE=$r ./tm.sh $t.A$r.$n "$@" >/dev/null 2>&1) & (CORE=$((1-r)) ./tm.sh $t.B$r.$n "$@" $O >/dev/null 2>&1) & wait
 done; }
export IWAD=$PWD/games/cv.ipk3; g cv MAP01; unset IWAD
g vent MAP23 games/vent.pk3
g ward MAP15 games/ward.pk3
g gs1 MAP15 games/gs1.pk3
g gs2 MAP17 games/gs2.pk3
g ae MAP01 games/ae.pk3 games/aemap.wad games/aevr.pk3 games/ae2014.pk3
g ash1 MAP51 games/ash1.pk3 games/ash1fd.pk3 games/ashlight.pk3
g ash2 MAP25 games/ash2.pk3 games/ashlight.pk3
g ash3 MAP08 games/ash3.pk3 games/ashlight.pk3
g ld MAP15 games/ld.pk3
echo done > logs/$t.done
