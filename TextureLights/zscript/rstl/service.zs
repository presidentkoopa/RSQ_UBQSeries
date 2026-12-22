// RSQ Texture Lights and RSQ Glow In The Dark (owner 2026-12-17: "i'd like the two to work together").
//
// RSTL_Service, for other mods, found by name (nothing links):
//   let it = ServiceIterator.Find("RSTL_Service"); Service s; while (s = it.Next()) if (s.GetClassName() == 'RSTL_Service') break;
// READS (play scope, GetInt; -1 when Texture Lights is not running)
//   version        1
//   enabled        1 when Texture Lights is on (rstl_on)
//   built          1 once this map's lamps are all found
//   lamps.sig      a number that changes whenever the lamps change (found, shot out, a switch thrown)
//   sector.colour  intArg = sector index: 0xRRGGBB, the colour of the lamps that light that room (its own lamps, or
//                  failing those, a dimmer mix of its neighbours'), or -1 when no lamp lights it. Floors that glow
//                  (lava, nukage, gates) are not counted: they are not lamps of the room. GITD's Lamp Colours uses it.
//
// THE OTHER WAY: with GITD on and its Liquids Glow on, a lamp that is a liquid floor (lava, nukage, slime) leaves its
// light to GITD, whose liquids glow and breathe in their own colours; Texture Lights paints nothing for it then, and
// gives it no dynamic light. Asked once a second (YieldCheck), so switching either mod's setting is followed.

class RSTL_Service : Service
{
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let h = RSTL_Handler.Get();
		if (!h) return -1;
		if (request ~== "version") return 1;
		if (request ~== "enabled") return rstl_on ? 1 : 0;
		if (request ~== "built") return h.built ? 1 : 0;
		if (request ~== "lamps.sig") return h.lampSig;
		if (request ~== "sector.colour") return h.SectorColour(intArg);
		if (request.Left(6) ~== "torch.") return h.TorchAsk(request, stringArg, intArg, doubleArg, objectArg);
		// "light": A LIGHT AT A PLACE FOR A FEW TICS, with the map's shadows, no dynamic light (the ballistics lane's ask
		// 4: sparks, ricochets, scorch). stringArg "x y z tics" (tics 1 to 70; left out: 3), intArg the color RRGGBB,
		// doubleArg how far it reaches in map units (left at 0: 160). 1: taken. 0: the field is off.
		if (request ~== "light")
		{
			Array<String> q; stringArg.Split(q, " ", TOK_SKIPEMPTY);
			if (q.Size() < 3 || !h.FieldMode()) return 0;
			h.AddGlow(RSTL_Handler.GV_FLASH, (q[0].ToDouble(), q[1].ToDouble(), q[2].ToDouble()), doubleArg > 0 ? min(doubleArg, 1000.0) : 160.0,
				intArg & 0xFFFFFF, q.Size() > 3 ? clamp(q[3].ToInt(), 1, 70) : 3);
			return 1;
		}
		// "lamp.shot": a shot landed at "x y z": the lamp within 14 units of it goes out. 1: one did.
		if (request ~== "lamp.shot")
		{
			Array<String> q; stringArg.Split(q, " ", TOK_SKIPEMPTY);
			if (q.Size() < 3 || !rstl_on || !rstl_shoot || !h.built) return 0;
			return h.ShotAt((q[0].ToDouble(), q[1].ToDouble(), q[2].ToDouble())) ? 1 : 0;
		}
		// "smoke": smoke left in the air at "x y z" (air.zs): doubleArg how much (0 to 1), intArg its color (0: gun smoke gray)
		if (request ~== "smoke")
		{
			Array<String> q; stringArg.Split(q, " ", TOK_SKIPEMPTY);
			if (q.Size() < 3) return 0;
			h.SmokeAdd((q[0].ToDouble(), q[1].ToDouble(), q[2].ToDouble()), clamp(doubleArg, 0.0, 1.0), 70, intArg ? (intArg & 0xFFFFFF) : 0xA8A39C);
			return 1;
		}
		// "power.out": the lamps go out from "x y", the dark running outward (director.zs); "power.on": they come back
		if (request ~== "power.out")
		{
			Array<String> q; stringArg.Split(q, " ", TOK_SKIPEMPTY);
			if (q.Size() < 2) return 0;
			h.PowerOut((q[0].ToDouble(), q[1].ToDouble()), null); h.drByBoss = true; h.drBy = Actor(objectArg);
			return 1;
		}
		if (request ~== "power.on") { h.PowerOn(); return 1; }
		if (request ~== "wave")
		{
			// a wave of light starts at "x y" (stringArg) in the color intArg
			Array<String> xy; stringArg.Split(xy, " ");
			if (xy.Size() >= 2) h.Wave((xy[0].ToDouble(), xy[1].ToDouble()), intArg & 0xFFFFFF);
			return 1;
		}
		return -1;
	}
}

extend class RSTL_Handler
{
	int lampSig;                        // bumped whenever the lamps change (found, killed, a line read again)
	transient Array<int> secCol;        // per sector: the room's lamp colour, -1 none (built from lampSig)
	transient int secColSig;
	transient bool secColOk;

	// GITD, found once
	transient Service gitdSvc;
	transient bool gitdLooked;
	int yieldKey;                       // what GITD said when the yields were last set: -2 never
	bool yieldDirty;

	Service GitdService()
	{
		if (!gitdLooked)
		{
			gitdLooked = true;
			let it = ServiceIterator.Find("RSQGD_Service");
			Service s;
			while (s = it.Next()) if (s.GetClassName() == 'RSQGD_Service') { gitdSvc = s; break; }
		}
		return gitdSvc;
	}

	// ---- a room's lamp colour ----
	int SectorColour(int i)
	{
		int n = level.sectors.Size();
		if (i < 0 || i >= n) return -1;
		if (!secColOk || secColSig != lampSig || secCol.Size() != n) BuildSecCol();
		return secCol[i];
	}

	void BuildSecCol()
	{
		int n = level.sectors.Size();
		secColOk = true; secColSig = lampSig;
		Array<double> sr, sg, sb, sw;
		sr.Resize(n); sg.Resize(n); sb.Resize(n); sw.Resize(n);
		for (int k = 0; k < n; k++) { sr[k] = 0; sg[k] = 0; sb[k] = 0; sw[k] = 0; }
		for (int i = 0; i < rX.Size(); i++)
		{
			int fl = rFlags[i];
			if (fl & F_DEAD) continue;
			if ((fl & F_FLAT) && !(fl & F_CEIL)) continue;      // a glowing floor is not a lamp of the room
			double w = rStr[i] * rReach[i];
			int s = rSec[i], c = rCol[i];
			sr[s] += w * ((c >> 16) & 255); sg[s] += w * ((c >> 8) & 255); sb[s] += w * (c & 255); sw[s] += w;
		}
		// rooms with no lamp of their own take a dimmer mix of their neighbours' (one step: a step, an alcove, a door)
		Array<double> nr, ng, nb, nw;
		nr.Resize(n); ng.Resize(n); nb.Resize(n); nw.Resize(n);
		for (int k = 0; k < n; k++) { nr[k] = 0; ng[k] = 0; nb[k] = 0; nw[k] = 0; }
		for (int l = 0; l < level.lines.Size(); l++)
		{
			Line ln = level.lines[l];
			if (!ln.frontsector || !ln.backsector) continue;
			int a = ln.frontsector.Index(), b = ln.backsector.Index();
			if (a == b) continue;
			if (sw[b] > 0 && sw[a] == 0) { nr[a] += sr[b]; ng[a] += sg[b]; nb[a] += sb[b]; nw[a] += sw[b]; }
			if (sw[a] > 0 && sw[b] == 0) { nr[b] += sr[a]; ng[b] += sg[a]; nb[b] += sb[a]; nw[b] += sw[a]; }
		}
		secCol.Resize(n);
		for (int k = 0; k < n; k++)
		{
			if (sw[k] > 0) secCol[k] = Vivid(sr[k] / sw[k], sg[k] / sw[k], sb[k] / sw[k], 1.0);
			else if (nw[k] > 0) secCol[k] = Vivid(nr[k] / nw[k], ng[k] / nw[k], nb[k] / nw[k], 0.6);
			else secCol[k] = -1;
		}
	}

	// A lamp's colour as a room's glow: a lamp's pixels are pale (they are bright), so its colour is pushed away from grey
	// and brought up to full; 'level' dims it (a neighbour's light).
	static int Vivid(double r, double g, double b, double level)
	{
		double m = (r + g + b) / 3;
		r = m + (r - m) * 1.6; g = m + (g - m) * 1.6; b = m + (b - m) * 1.6;
		double top = max(r, max(g, b));
		if (top < 1) return -1;
		double k = 235.0 / top * level;
		return (clamp(int(r * k), 0, 255) << 16) | (clamp(int(g * k), 0, 255) << 8) | clamp(int(b * k), 0, 255);
	}

	// ---- liquids left to GITD ----
	void YieldCheck()
	{
		let g = GitdService();
		int key = -1;
		if (g && g.GetInt("enabled") == 1 && g.GetInt("liquids") == 1) key = 1;
		if (key == yieldKey && !yieldDirty) return;
		yieldKey = key; yieldDirty = false;
		int changed = 0;
		for (int i = 0; i < rX.Size(); i++)
		{
			int fl = rFlags[i];
			if (!(fl & F_FLAT) || (fl & F_CEIL)) continue;
			bool y = key == 1 && g.GetInt("liquid", "", rSec[i]) == 1;
			if (y == !!(fl & F_YIELD)) continue;
			if (y) rFlags[i] |= F_YIELD; else rFlags[i] &= ~F_YIELD;
			StaleLamp(i);
			for (int k = 0; k < lightRec.Size(); k++) if (lightRec[k] == i) { lightRec[k] = -1; if (lights[k]) lights[k].args[3] = 0; }
			changed++;
		}
		if (changed && rstl_debug) Console.Printf("RSTL: %d liquid floors %s GITD", changed, key == 1 ? "left to" : "taken back from");
	}
}
