# ptime.sh <pack dir> <tag> <map> : FieldPaint and HeaderPaint timed, settled and in a fight
rm -rf /tmp/pt; mkdir /tmp/pt; cd /tmp/pt; unzip -q $1/*.pk3 zscript/rstl/field.zs; python3 - <<'P'
s=open('zscript/rstl/field.zs').read()
s=s.replace('	ui void FieldPaint(int budget)\n','	ui transient double xT, xH; ui transient int xN, xF;\n	ui void HeaderPaint() { double t0 = MSTimeF(); HeaderPaint2(); xH += MSTimeF() - t0; }\n	ui void FieldPaint(int budget) { int f0 = uFills; double t0 = MSTimeF(); FieldPaint2(budget); xT += MSTimeF() - t0; xF += uFills - f0; if (++xN % 100 == 0) { Console.Printf("PTM t%d painter %.4f ms, header %.4f of it, %.1f fills", level.maptime, xT / 100, xH / 100, xF / 100.0); xT = 0; xH = 0; xF = 0; } }\n	ui void FieldPaint2(int budget)\n',1).replace('	ui void HeaderPaint()\n','	ui void HeaderPaint2()\n',1)
open('zscript/rstl/field.zs','w').write(s)
P
mkdir -p /home/claude/swt; cp $1/*.pk3 /home/claude/swt/; zip -q /home/claude/swt/RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3 zscript/rstl/field.zs; cd /home/claude/rig; sed 's#/home/claude/swx/#/home/claude/swt/#' oshx.txt > optm.txt
MAP=$3 ORDER=$PWD/optm.txt INI=$PWD/data/qzdoom.ini timeout 280 bash /home/claude/rsq_ubqseries/tools/costrig/run.sh ptm_$2 270 "+wait 100; god; give all; notarget; wait 1000; echo FIGHT; notarget; summon ZombieMan; wait 5; summon DoomImp; wait 5; summon Demon; +attack; wait 200; -attack; quit" >/dev/null 2>&1; echo "== $2 $3"; grep -a "^PTM\|^FIGHT\|aborted" logs/ptm_$2.log | tail -${N:-7}
