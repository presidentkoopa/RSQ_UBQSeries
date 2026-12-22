import os
s=open('/home/claude/rsq_ubqseries/TextureLights/zscript/rstl/glow.zs').read()
s=s.replace("	void GlowStep()\n	{\n","""	transient bool gxIn; transient int gxN, gxBad, gxTn, gxTo, gxT, gxRuns; transient double gxNew, gxOld;
	int GxHash(int t)
	{
		int h = 17;
		for (int l = 0; l < 8; l++) { h = h * 31 + glCount[t * 8 + l]; for (int k = 0; k < glCount[t * 8 + l]; k++) { h = h * 31 + glPos[glFirst[t * 8 + l] + k]; h = h * 31 + glCol[glFirst[t * 8 + l] + k]; } gxRuns += glCount[t * 8 + l]; }
		h = h * 31 + glSecCount[t]; for (int k = 0; k < glSecCount[t]; k++) h = h * 31 + glSecs[glSecFirst[t] + k];
		if (t < glOpCount.Size()) { h = h * 31 + glOpCount[t]; for (int k = 0; k < glOpCount[t]; k++) { h = h * 31 + glOpKey[glOpFirst[t] + k]; h = h * 31 + glOpVal[glOpFirst[t] + k]; } }
		return h;
	}
	void GlowStep()
	{
		int t = glJob - 1; double a = MSTimeF(); GlowStep2(); gxNew += MSTimeF() - a; gxTn++;
		if (glJob || glBinAll) return;
		int h1 = GxHash(t); a = MSTimeF(); glBinAll = true; glJob = t + 1; glStage = 0; glAt = 0; while (glJob) { GlowStep2(); gxTo++; } glBinAll = false; gxOld += MSTimeF() - a;
		gxN++; if (GxHash(t) != h1) { gxBad++; if (gxBad < 6) Console.Printf("GLX cell %d %d differs", glCx[t], glCy[t]); }
		if (gxN % 10 == 0) Console.Printf("GLX t%d: %d cells, %d runs, %d differ; new %d tics %.2f ms a cell, old %d tics %.2f ms a cell (%d lines)", level.maptime, gxN, gxRuns, gxBad, gxTn, gxNew / gxN, gxTo, gxOld / gxN, level.lines.Size());
	}
	void GlowStep2()
	{
""",1); os.makedirs('/tmp/glx/zscript/rstl',exist_ok=True); open('/tmp/glx/zscript/rstl/glow.zs','w').write(s)
