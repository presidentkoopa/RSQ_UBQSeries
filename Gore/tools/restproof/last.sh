O=$PWD/pk.pk3; rm -f logs/last.done logs/z1.*
./ab.sh z1 $O
sed "s#^O=.*#O=$O#; s#+rsqgo_fx_combat 0\"#+rsqgo_fx_combat 0 +rsqgo_lfx_unseen 0 +rsqgo_lfx_smoke 0 +rsqgo_lfx_blood 0 +rsqgo_lfx_idle 0\"#g; s#fin.done#fin2.done#g" fin.sh > fin2.sh; bash fin2.sh
SCR="wait 60; netevent gp_godonly; wait 60; save sl1 x; wait 10; netevent gp_killat:140:60:400; wait 60; load sl1; wait 40; netevent gp_godonly; netevent gp_killat:200:60:300; wait 120; rsqgo_lfx_unseen 0; rsqgo_lfx_blood 0; rsqgo_lfx_idle 0; wait 20; rsqgo_lfx_unseen 1; rsqgo_lfx_blood 1; rsqgo_lfx_idle 1; wait 100; save sl2 y; wait 10; load sl2; wait 80;"
t() { n=$1; m=$2; m2=$3; shift 3; XARGS="+rsqgo_debug 1" ./run.sh sf.$n 300 "$SCR map $m2; wait 420; quit" $m "$@" $O gp/out/gpprobe.pk3 >/dev/null; echo "$n $(grep -c 'RSQ Effects' logs/sf.$n.log) aborts $(grep -cE 'VM exec|abort' logs/sf.$n.log)" >> logs/last.txt; }
rm -f logs/last.txt
t ward MAP15 MAP20 games/ward.pk3 & t ae MAP01 MAP02 games/ae.pk3 games/aemap.wad games/aevr.pk3 games/ae2014.pk3 & wait
t gs2 MAP17 MAP13 games/gs2.pk3 & t vent MAP23 MAP05 games/vent.pk3 & wait
t ash3 MAP08 MAP12 games/ash3.pk3 games/ashlight.pk3 & t bd MAP15 MAP20 games/rot1.pk3 games/rot2.pk3 games/rot3.pk3 games/rot4.pk3 games/rot5.pk3 games/rot6.pk3 & wait
t ld MAP15 MAP20 games/ld.pk3
touch logs/last.done
