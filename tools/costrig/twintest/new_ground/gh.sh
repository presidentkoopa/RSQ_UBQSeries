# gh.sh <pack dir> <tag> <map>: every cell's content as one number, and the time by stage
rm -rf /tmp/ghz; mkdir -p /tmp/ghz; cd /tmp/ghz; unzip -q $1/*.pk3 zscript/rstl/glow.zs; python3 - <<'P'
s=open('zscript/rstl/glow.zs').read(); i=open('/tmp/mkgx.py').read(); a=i.index('	int GxHash'); b=i.index('	void GlowStep()\n	{\n		int t = glJob - 1; double a')
h=i[a:b]
s=s.replace("	void GlowStep()\n	{\n","	transient int gxRuns, gxN; transient double gxNew, gxS[8], gxM[8];\n"+h+"""	void GlowStep()
	{
		int t = glJob - 1, st = glStage; double a = MSTimeF(); GlowStep2(); a = MSTimeF() - a; gxNew += a; gxS[st] += a; gxM[st] = max(gxM[st], a);
		if (glJob) return;
		gxN++; Console.Printf("GLH %d %d v%d %d", glCx[t], glCy[t], gxN, GxHash(t));
		if (gxN % 20 == 0) { String q; for (int k = 0; k < 6; k++) q = q .. String.Format("  %d: %.2f (most %.1f)", k, gxS[k] / gxN, gxM[k]); Console.Printf("GLT %d cells, %.2f ms a cell:%s", gxN, gxNew / gxN, q); }
	}
	void GlowStep2()
	{
""",1); open('zscript/rstl/glow.zs','w').write(s)
P
mkdir -p /home/claude/swt; cp $1/*.pk3 /home/claude/swt/; zip -q /home/claude/swt/RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3 zscript/rstl/glow.zs; cd /home/claude/rig; sed 's#/home/claude/swx/#/home/claude/swt/#' oshx.txt > optm.txt
MAP=$3 ORDER=$PWD/optm.txt INI=$PWD/data/qzdoom.ini timeout 280 bash /home/claude/rsq_ubqseries/tools/costrig/run.sh gh_$2 270 "+god; notarget; noclip; wait 260; +forward; +speed; wait 60; +left; wait 20; -left; wait 60; -forward; wait 300; quit" 2>&1 | head -1; grep -a "^GLT\|aborted\|zscript.*error" logs/gh_$2.log | tail -1; grep -a "^GLH" logs/gh_$2.log | sort > /tmp/gh_$2.txt
