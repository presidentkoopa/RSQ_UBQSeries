O=/home/claude/rsq_ubqseries/Gore/RSQ_Optimization.pk3
OFF="+rsqgo_up_still 0 +rsqgo_up_rests 0 +rsqgo_up_heads 0 +rsqgo_fx_combat 0"; ON="+rsqgo_up_still 1 +rsqgo_up_rests 1 +rsqgo_up_heads 0 +rsqgo_fx_combat 0"
export EX=""; rm -f logs/fa.* logs/fb.* logs/sa.* logs/sb.* logs/fin.done
sv() { XARGS="-rngseed 4711 $CV" ./run.sh $1 300 "wait 100; save sl1 x; wait 30; load sl1; wait 30; netevent gp_godonly; netevent gp_sum:20; netevent gp_killat:300:80:300; wait 60; freeze; wait 47; freeze; wait 420; quit" $2 $3 $4 $5 $6 $O gp/out/gpprobe.pk3; }
b() { P=./hash.sh ./allp.sh $1 $O; ./hash.sh $1.zbh E1B2 games/zb0a.wad games/zb0b.pk3 games/zb0c.pk3 games/zb0d.pk3 $O; ./hash.sh $1.bloom BLM01 games/bloom.pk3 games/bloom_rigshaders.pk3 $O; sv $1.sgs1 MAP15 games/gs1.pk3; sv $1.sash2 MAP25 games/ash2.pk3 games/ashlight.pk3; }
(CV="$OFF" b fa > logs/fa.txt 2>&1) & (CV="$ON" b fb > logs/fb.txt 2>&1) & wait
touch logs/fin.done
