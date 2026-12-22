# test build: after every painting the old way's answers are worked out and compared; both are timed
import subprocess,re
s=open('/home/claude/rsq_ubqseries/TextureLights/zscript/rstl/field.zs').read()
s=s.replace('	ui void FieldPaint(int budget)\n','''	ui transient int xNow[192]; ui transient int xHN, xHB, xMov, xN, xBadC, xBadP, xCells, xRooms, xSaid, xLists; ui transient double xNew, xOld;
	ui void OldLook(Actor cam)
	{
		int n = sKey.Size(), nt = rmBuilt ? rmTKey.Size() : 0, ngl = glKey.Size(), nsec = level.sectors.Size();
		double t0 = MSTimeF(); int sink = 0;
		for (int c = 0; c < 192; c++) xNow[c] = 1;
		for (int s = 0; s < n; s++)
		{
			if (sVer[s] <= 0 || (sKey[s] & WALLBIT) || !(sRunCount[s] || (s < sRun3Count.Size() && sRun3Count[s]))) continue;
			if (abs(sOx[s] + SHEET / 2 - cam.pos.x) > 1792 || abs(sOy[s] - SHEET / 2 - cam.pos.y) > 1792) continue;
			int cx = int(floor(sOx[s] / SHEET)) & 7, cy = (int(floor(sOy[s] / SHEET)) - 1) & 7;
			xNow[cy * 8 + cx] += (s + 1) * 7919 + sVer[s] * 104729;
		}
		for (int t = 0; t < nt; t++)
		{
			if (rmTVer[t] <= 0 || !rmTCount[t]) continue;
			if (abs((rmTCx[t] + 0.5) * SHEET - cam.pos.x) > 1792 || abs((rmTCy[t] + 0.5) * SHEET - cam.pos.y) > 1792) continue;
			xNow[64 + (rmTCy[t] & 7) * 8 + (rmTCx[t] & 7)] += (t + 1) * 15485863 + rmTVer[t] * 32452843;
		}
		for (int t = 0; t < ngl; t++)
		{
			if (glVer[t] <= 0) continue;
			if (abs((glCx[t] + 0.5) * SHEET - cam.pos.x) > 1792 || abs((glCy[t] + 0.5) * SHEET - cam.pos.y) > 1792) continue;
			xNow[128 + (glCy[t] & 7) * 8 + (glCx[t] & 7)] += (t + 1) * 49979687 + glVer[t] * 86028121;
			for (int k = 0; k < glSecCount[t]; k++)
			{
				int si = glSecs[glSecFirst[t] + k]; if (si >= 20992) continue;
				Sector sec = level.sectors[si];
				int c0 = int(sec.GetGlowColor(Sector.floor)) & 0xFFFFFF, c1 = int(sec.GetGlowColor(Sector.ceiling)) & 0xFFFFFF;
				int hh = (clamp(int(sec.GetGlowHeight(Sector.floor) / 2), 0, 255) << 16) | (clamp(int(sec.GetGlowHeight(Sector.ceiling) / 2), 0, 255) << 8) | (100 + (si < tSec.Size() ? tSec[si] : 0) + (si < useSec.Size() && useSec[si] ? 20 : 0) + (sec.GetTexture(Sector.ceiling) == skyflatnum ? 50 : 0));
				xRooms++;
				if (c0 != fPal0[si] || c1 != fPal1[si] || hh != fPalH[si]) { xBadP++; if (xSaid++ < 12) Console.Printf("PNX t%d room %d: painted %06x %06x %06x, is %06x %06x %06x", level.maptime, si, fPal0[si], fPal1[si], fPalH[si], c0, c1, hh); }
			}
		}
		xOld += MSTimeF() - t0;
		for (int c = 0; c < 192; c++) if (xNow[c] != 1) { xCells++; if (xNow[c] != fNow[c]) { xBadC++; if (xSaid++ < 12) Console.Printf("PNX t%d cell %d: list %d, should be %d", level.maptime, c, fNow[c], xNow[c]); } }
		for (int d = 0; d < min(dSec.Size(), 255); d++) { xHN++; if (int(DoorOpen(d) * 255) != fDoorLast[d + 1]) { xHB++; if (xSaid++ < 12) Console.Printf("PNX t%d door %d: painted %d is %d", level.maptime, d, fDoorLast[d + 1], int(DoorOpen(d) * 255)); } if (fDoorLast[d + 1] > 0 && fDoorLast[d + 1] < 255) xMov++; }
		double tk = clamp(rstl_roomtint, 0.0, 1.0);
		if (fGrpN == rmBuildN) for (int g = 0; g < (rmBuilt ? min(rmGL.Size(), 255) : 0); g++) { if (!rmGL[g]) continue; double f = clamp(level.sectors[rmGSec[g]].lightlevel / double(max(1, rmGL[g])), 0.0, 2.0) * 127.5; int col = rmGCol[g]; double cr = 1, cg = 1, cb = 1;
			if (col) { double m = max(1.0, max((col >> 16) & 255, max((col >> 8) & 255, col & 255))); cr = 1 + (((col >> 16) & 255) / m - 1) * tk; cg = 1 + (((col >> 8) & 255) / m - 1) * tk; cb = 1 + ((col & 255) / m - 1) * tk; double lum = max(0.2, 0.299 * cr + 0.587 * cg + 0.114 * cb); cr /= lum; cg /= lum; cb /= lum; }
			int v = (min(255, int(cr * f)) << 16) | (min(255, int(cg * f)) << 8) | min(255, int(cb * f)); xHN++; if (v != fGrpLast[g + 1]) { xHB++; if (xSaid++ < 12) Console.Printf("PNX t%d bright room %d: painted %06x is %06x", level.maptime, g, fGrpLast[g + 1], v); } }
		if (xN % 200 == 199) Console.Printf("PNX header: %d doors and bright rooms checked, %d wrong, %d doors half open", xHN, xHB, xMov);
		if (++xN % 200 == 0) Console.Printf("PNX t%d: %d paintings, %d cells checked %d wrong, %d rooms checked %d wrong; %d lists made; whole painter %.4f ms, of the old way the looking alone %.4f", level.maptime, xN, xCells, xBadC, xRooms, xBadP, xLists, xNew / xN, xOld / xN);
	}
	ui void FieldPaint(int budget) { double t0 = MSTimeF(); FieldPaint2(budget); xNew += MSTimeF() - t0; if (fCh && players[consoleplayer].camera) OldLook(players[consoleplayer].camera); }
	ui void FieldPaint2(int budget)
''',1)
s=s.replace('		fNearOk = true; fNearF = fldSerial;','		xLists++; fNearOk = true; fNearF = fldSerial;',1)
import os; os.makedirs('/tmp/pnx/zscript/rstl',exist_ok=True); open('/tmp/pnx/zscript/rstl/field.zs','w').write(s)
