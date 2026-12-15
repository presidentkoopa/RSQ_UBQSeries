# $1 slot (0..12)  $2 outdir  $3 extra commands after settle  $4 tics to capture
x=$(( ($1-6)*64 ))
bash /tmp/cap/run.sh $2 "wait 20; rsqlt_lineup; wait 40; warp $x -402; wait 15; i_timescale 0.15; $3 wait $4; quit"
