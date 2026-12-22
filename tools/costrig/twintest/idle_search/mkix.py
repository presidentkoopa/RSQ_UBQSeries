# test build: whenever a search sleeps, the whole of the old search is run and must find nothing; the lamps' list must hold every lamp in range
import os
R='/home/claude/rsq_ubqseries/TextureLights/zscript/rstl/'; O='/tmp/inx/zscript/rstl/'; os.makedirs(O,exist_ok=True)
def ed(f,L):
    s=open(R+f).read()
    for a,b in L: assert s.count(a)==1,(f,s.count(a),a[:80]); s=s.replace(a,b)
    open(O+f,'w').write(s)
ed('field.zs',[("+ (rstl_pools ? 100000 : 0)) return;","+ (rstl_pools ? 100000 : 0)) { XSheets(); return; }"),("	void GiveField()\n	{","""	transient int xIdle, xFound, xAwake, xLampN, xMiss; transient double xMs;
	void XSay(String w) { xFound++; if (xFound < 9) Console.Printf("INX t%d MISSED %s", level.maptime, w); }
	void XSheets() { xIdle++; double r = rstl_range + 300; r *= r; for (int s = 0; s < sKey.Size(); s++) if (!sState[s] && !(sKey[s] & WALLBIT) && SheetNear2(s) < r && rstl_pools && !jOn) { XSay("sheet"); return; } }
	void XCells(Map<int,int> m, Array<int> st, String w)
	{
		xIdle++;
		for (int p = 0; p < MAXPLAYERS; p++) { if (!playeringame[p] || !players[p].mo) continue; int px = int(floor(players[p].mo.pos.x / SHEET)), py = int(floor(players[p].mo.pos.y / SHEET));
			for (int dy = -3; dy <= 3; dy++) for (int dx = -3; dx <= 3; dx++) { int key = ((px + dx + 128) & 255) | (((py + dy + 128) & 255) << 8); if (!m.CheckKey(key) || !st[m.Get(key)]) { XSay(w); return; } } }
	}
	void XLamps() { double on = rstl_range; on *= on; for (int i = 0; i < rX.Size(); i++) if (!(rFlags[i] & (F_DEAD | F_THING)) && Near2(i) <= on) { xLampN++; if (swNear.Find(i) == swNear.Size()) xMiss++; }
		if (level.maptime % 200 == 0) Console.Printf("INX t%d: slept %d times, %d missed; %d lamps in range checked, %d not in the list (%d of %d lamps in it)", level.maptime, xIdle, xFound, xLampN, xMiss, swNear.Size(), rX.Size()); }
	void GiveField()
	{""")])
ed('rooms.zs',[("rmIdleN == giveN + 1) return;","rmIdleN == giveN + 1) { XCells(rmTMap, rmTState, \"room\"); return; }")])
ed('glow.zs',[("glIdleN == giveN + 1) return;","glIdleN == giveN + 1) { XCells(glMap, glState, \"glow\"); return; }")])
ed('show.zs',[("		// each lamp as often as when all","		XLamps();\n		// each lamp as often as when all")])
