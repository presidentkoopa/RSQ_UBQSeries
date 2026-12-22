R='/tmp/pb/zscript/rstl/'
def rd(f): return open(R+f).read()
def wr(f,s): open(R+f,'w').write(s)
s=rd('sheets.zs')
s=s.replace("	int RunPut(Array<int> pos, Array<int> cols, int first, int x0, int x1, int y, int c)\n	{\n","""	Map<int,int> tkH;
	static clearscope int TkOne(int x, int y, int c) { int h = (x * 7919 + y * 104729 + 13) ^ (c & 0xFFFFFF) * 40503; h ^= h >> 13; h *= 0x5bd1e995; return h ^ (h >> 15); }
	int RunPut(Array<int> pos, Array<int> cols, int first, int x0, int x1, int y, int c, int kind)
	{
		{ int h = 0; if (c & 0xFFFFFF) for (int x = x0; x < x1; x++) h += TkOne(x, y, c); int kk = first * 5 + kind; tkH.Insert(kk, (pos.Size() == first ? 0 : tkH.GetIfExists(kk)) + h); }
""")
for a,k in (("sRunFirst[s], x0, x, y, last",0),("sRun2First[s], x0, x, y, last",1),("sRun3First[s], x0, x, y, last",2)): assert a in s; s=s.replace(a,a+", %d"%k)
wr('sheets.zs',s)
for f,a,k in (('rooms.zs',"rmTFirst[t], xs, x, y, last",3),('glow.zs',"glFirst[t * 8 + layer], xs, x, y, last",4)):
    s=rd(f); assert a in s; wr(f,s.replace(a,a+", %d"%k))
s=rd('paint.zs')
s=s.replace("	ui void Fill(Canvas c, int x0, int y0, int x1, int y1, Color col)\n	{\n","""	ui transient Array<int> tkR; ui transient int tkOk; ui transient int tkBad; ui transient int tkMulti; ui transient int tkFill;
	ui int TkId(Canvas c) { if (c == fCv) return 0; if (c == fCh) return 1; if (c == fCr) return 2; for (int k = 0; k < 4; k++) if (c == fCg[k]) return 3 + k; return -1; }
	ui int TkSum(int id, int x0, int y0) { int h = 0; for (int y = 0; y < 32; y++) for (int x = 0; x < 32; x++) { int c = tkR[(id * 256 + y0 + 31 - y) * 512 + x0 + x]; if (c) h += TkOne(x, y, c); } return h; }
	ui void TkSay(bool ok, int kind, int at) { if (ok) tkOk++; else { tkBad++; if (tkBad < 6) Console.Printf("TK WRONG kind %d cell %d", kind, at); } }
	ui void TkCheck(int part, int at)
	{
		int x0 = (at & 7) * 32, y0 = (at >> 3) * 32;
		if (part == 2) for (int k = 0; k < 8; k++)
		{
			int want = (fGT >= 0 && glCount[fGT * 8 + k]) ? tkH.GetIfExists(glFirst[fGT * 8 + k] * 5 + 4) : 0;
			TkSay(TkSum(3 + (k < 6 ? k % 3 : 3), x0 + ((k < 3 || k == 6) ? 0 : 256), y0) == want, 4, at);
		}
		else if (part == 1) TkSay(TkSum(2, x0, y0) == (fTile >= 0 ? tkH.GetIfExists(rmTFirst[fTile] * 5 + 3) : 0), 3, at);
		else if (fList.Size() > 1) tkMulti++;
		else
		{
			int s = fList.Size() ? fList[0] : -1;
			TkSay(TkSum(0, x0, y0) == (s >= 0 && sRunCount[s] ? tkH.GetIfExists(sRunFirst[s] * 5) : 0), 0, at);
			TkSay(TkSum(0, 256 + x0, y0) == (s >= 0 && sRun2Count[s] ? tkH.GetIfExists(sRun2First[s] * 5 + 1) : 0), 1, at);
			TkSay(TkSum(1, 256 + x0, y0) == (s >= 0 && sRun3Count[s] ? tkH.GetIfExists(sRun3First[s] * 5 + 2) : 0), 2, at);
		}
	}
	ui void Fill(Canvas c, int x0, int y0, int x1, int y1, Color col)
	{
		if (tkR.Size() != 7 * 512 * 256) { tkR.Resize(7 * 512 * 256); for (int i = 0; i < tkR.Size(); i++) tkR[i] = 0; }
		int id = TkId(c); if (id >= 0 && !(id == 1 && x1 <= 256)) for (int y = max(y0, 0); y < min(y1, 256); y++) for (int x = max(x0, 0); x < min(x1, 512); x++) tkR[(id * 256 + y) * 512 + x] = int(col) & 0xFFFFFF;
""")
s=s.replace("FieldPaint(clamp(rstl_fills, 40, 4000) * 3); return;","{ int f0 = uFills, cn = fCellN; FieldPaint(clamp(rstl_fills, 40, 4000) * 3); tkFill = max(tkFill, uFills - f0); if (level.maptime % 70 == 0) { int w = 0; for (int c = 0; c < 192; c++) if (fNow[c] != fSig[c] && !(fSig[c] == 0 && fNow[c] == 1)) w++; Console.Printf(\"TK t%d pictures right %d wrong %d, several sheets %d; waiting %d; fills %d, most a tic %d\", level.maptime, tkOk, tkBad, tkMulti, w, uFills, tkFill); tkFill = 0; } } return;")
wr('paint.zs',s)
s=rd('field.zs'); a="				if (part == 2 && opNow && opNow != opT[at])"; assert a in s
wr('field.zs',s.replace(a,"				TkCheck(part, at);\n"+a))
