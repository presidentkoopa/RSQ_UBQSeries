# test build: each finished sheet and room picture made again by the old code from the same numbers, run by run compared
import subprocess,os
R='/home/claude/rsq_ubqseries/TextureLights/zscript/rstl/'; O='/tmp/rx/zscript/rstl/'; os.makedirs(O,exist_ok=True)
old=lambda f: subprocess.check_output(['git','-C','/home/claude/rsq_ubqseries','show','66bbb31b2:TextureLights/zscript/rstl/'+f],text=True)
s=open(R+'sheets.zs').read(); o=old('sheets.zs')
i=o.index("		sRunFirst[s] = runPos.Size();\n"); j=o.index("		sVer[s] = abs(sVer[s]) + 1; fldSerial++;\n		sState[s] = 1;"); t=o[i:j]
for a,b in (('sRunFirst[s]','xF1'),('sRun2First[s]','xF2'),('sRun3First[s]','xF3'),('sRunCount[s]','xN1'),('sRun2Count[s]','xN2'),('sRun3Count[s]','xN3'),('runPos','xP1'),('runCol','xC1'),('run2Pos','xP2'),('run2Col','xC2'),('run3Pos','xP3'),('run3Col','xC3')): t=t.replace(a,b)
fn='''	transient Array<int> xP1, xC1, xP2, xC2, xP3, xC3; transient int xF1, xF2, xF3, xN1, xN2, xN3, rxN, rxBad, rxRuns; transient double rxOld;
	bool RxSame(Array<int> p, Array<int> c, int f, int n, Array<int> q, Array<int> d, int m) { if (n != m) return false; for (int k = 0; k < n; k++) if (p[f + k] != q[k] || c[f + k] != d[k]) return false; rxRuns += n; return true; }
	void RxSheet(int s, bool wall)
	{
		xP1.Clear(); xC1.Clear(); xP2.Clear(); xC2.Clear(); xP3.Clear(); xC3.Clear();
'''+t+'''		rxN++;
		if (!RxSame(runPos, runCol, sRunFirst[s], sRunCount[s], xP1, xC1, xN1) || !RxSame(run2Pos, run2Col, sRun2First[s], sRun2Count[s], xP2, xC2, xN2) || !RxSame(run3Pos, run3Col, sRun3First[s], sRun3Count[s], xP3, xC3, xN3)) { rxBad++; if (rxBad < 6) Console.Printf("RXX sheet %d differs", s); }
		// and every OTHER sheet still holds what it held (nothing written over it)
		while (rxH.Size() < sKey.Size()) rxH.Push(0);
		for (int k = 0; k < sKey.Size(); k++) { int h = 7; for (int q = 0; q < sRunCount[k]; q++) h = h * 31 + runPos[sRunFirst[k] + q] + runCol[sRunFirst[k] + q] * 7; for (int q = 0; q < sRun2Count[k]; q++) h = h * 31 + run2Pos[sRun2First[k] + q] + run2Col[sRun2First[k] + q] * 7; if (k < sRun3Count.Size()) for (int q = 0; q < sRun3Count[k]; q++) h = h * 31 + run3Pos[sRun3First[k] + q] + run3Col[sRun3First[k] + q] * 7; if (k != s && rxH[k] && h != rxH[k]) { rxBad++; Console.Printf("RXX sheet %d was written over by %d", k, s); } rxH[k] = h; }
		if (rxN % 25 == 0) Console.Printf("RXX t%d: %d pictures, %d runs, %d wrong", level.maptime, rxN, rxRuns, rxBad);
	}
	transient Array<int> rxH;
'''
a="		sVer[s] = abs(sVer[s]) + 1; fldSerial++;\n		sState[s] = 1;"; assert s.count(a)==1
s=s.replace(a,"		RxSheet(s, wall);\n"+a).replace("	void JobStep()\n",fn+"	void JobStep()\n",1); open(O+'sheets.zs','w').write(s)
s=open(R+'rooms.zs').read(); o=old('rooms.zs')
i=o.index("		rmTFirst[t] = rmPos.Size();\n"); j=o.index("		rmTCount[t] = n; rmTVer[t] = ++rmSerial;"); t=o[i:j].replace('rmTFirst[t]','xF1').replace('rmPos','xP1').replace('rmCol','xC1')
a="		// the sectors this cell's light was worked out through, for RoomSum\n"; assert s.count(a)==1
s=s.replace(a,"		{ xP1.Clear(); xC1.Clear();\n"+t+"		rxN++; if (!RxSame(rmPos, rmCol, rmTFirst[t], rmTCount[t], xP1, xC1, n)) { rxBad++; Console.Printf(\"RXX room picture %d differs\", t); } }\n"+a); open(O+'rooms.zs','w').write(s)
