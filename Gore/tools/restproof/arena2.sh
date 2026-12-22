# arena.sh <tag> <game> <class> <files>: 40 monsters fought in one room, all in sight; plain and with the pack, side by side
t=$1; n=$2; c=$3; shift 3; O=$PWD/fl.pk3
a() { XARGS="-rngseed 4711" taskset -c $1 ./run.sh $2 300 "wait 70; netevent gp_god; netevent gp_fight:$c:40:200:560; wait 640; quit" GPARENA "${@:3}" >/dev/null 2>&1; }
for r in 0 1; do a $r $t.A$r.$n "$@" gp/out/gparena.wad gp/out/gpprobe.pk3 & a $((1-r)) $t.B$r.$n "$@" gp/out/gparena.wad $O gp/out/gpprobe.pk3 & wait; done
