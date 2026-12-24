// RSQ_ArcadeSystems -- THE HIDDEN PATH. (Continues are stone.zs.)
//
// Owner, 2026-12-23 06:48: "if we are pulling from many wads, we establish a hidden route that, if the player finds a hidden exit, then they are put on the hidden
// path where they are sent to up to X secret maps of however many wads. like, all secret maps." 06:51: "if we return with all secrets from previous map we see a
// question mark, or a recolored megasphere with a question mark texture, we smack it, and 'Found all Secrets!' appears, and a wall lowers to show a different color
// hallway, maybe a rainbow one? with corpses leading INTO it". 06:56: "sure secret exit found / found all secrets whatever. i dont want a pile of corpses in my room
// just in the hallway leading in and the secret one leading out".
//
// THE BALL floats left of where he starts, as the memory card does on the right, when the map just left was left with every secret found, or by its secret exit
// (handler.zs WorldUnloaded, run.found). Slapped: it races, it bursts, the words come, the wall between the two halls goes down, and the three boards with it.
// THE PATH: PATH secret maps out of everything loaded (handler.zs SecretMaps), drawn by the route's seed, from different packs while there are any. Walking into the
// rainbow hall's dark goes to the next one, and each comes back to this room with the hall still open; a hidden map's own secret exit adds one more. It is a way
// round, not a stage: the route waits where it was. The green or the red hall ends it. So does falling there, and that costs nothing (continue.zs).
// THE BALL'S PICTURE is the loaded game's own megasphere, colored by shaders/rsqas/ball.fp; the question mark on it is the mod's own letter.
class RSQAS_BallPic : RSQAS_CardGlyph { Default { -WALLSPRITE +FORCEXYBILLBOARD } }
// SOMETHING THAT FLOATS AND CAN BE SLAPPED: a slow hand pushes it, a quick one spins it (the memory card's own ways, memcard.zs)
class RSQAS_FloatToy : RSQAS_Toy
{
	const FAST = 1.25;          // a hand going this far in a tic slaps
	Actor body;
	Vector3 home, off, shove;
	double wide, spun, rate, yaw;
	int cool[2];

	RSQAS_Run Mine()             // the run, while the room is his to choose in
	{
		let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
		return h && h.inRoom && !h.building && !h.leaving && h.run && h.run.valid && h.run.state == RSQAS_Run.CHOOSING ? h.run : null;
	}
	virtual void Slapped(double go) {}

	void Feel(RSQAS_ToyHands h)
	{
		Vector3 c = home + off;
		for (int i = 0; i < 2; i++)
		{
			if (cool[i] > 0) { cool[i]--; continue; }
			if (!h.good[i]) continue;
			Vector3 v = h.going[i];
			double go = v.Length();
			if (!h.vr)
			{
				if (!h.press[i] || h.Off(i, c) > wide) continue;
				v = (-h.way[i].y, h.way[i].x, 0) * 2.4; go = 2.4;
			}
			else
			{
				Vector3 p = h.palm[i] - c;                              // the nearest it came on its way here
				double u = go > 0.01 ? clamp((p dot v) / (go * go), 0, 1.5) : 0;
				if ((p - v * u).Length() > wide) continue;
			}
			if (go < FAST) { shove += v * 0.35; continue; }
			Vector2 r = h.palm[i].xy - c.xy;
			double tq = r.x * v.y - r.y * v.x;
			rate = clamp(rate + (tq < 0 ? -1 : 1) * clamp(go * 13, 24, 46), -58.0, 58.0);
			shove += (clamp(v.x * 1.1, -4, 4), clamp(v.y * 1.1, -4, 4), clamp(v.z * 0.9, -3, 3));
			cool[i] = 12;
			Slapped(go);
		}
	}
	// it spins on slower and slower, comes round to the front, and swings back to its place
	void Drift(PlayerPawn mo)
	{
		double to = (mo.pos.xy - home.xy).Length() > 4 ? atan2(mo.pos.y - home.y, mo.pos.x - home.x) : yaw;
		yaw += Actor.DeltaAngle(yaw, to) * 0.09;
		spun += rate; rate *= 0.965;
		if (abs(rate) < 13)
		{
			double left = spun % 360; if (left > 180) left -= 360; if (left < -180) left += 360;
			if (rate * left < 0 || abs(left) < 60) { spun = left; rate = rate * 0.86 - left * 0.035; }
			else if (abs(rate) < 7) rate = rate < 0 ? -7 : 7;
			if (abs(spun) < 0.3 && abs(rate) < 0.3) spun = rate = 0;
		}
		off += shove; shove = shove * 0.80 - off * 0.09;
		double o = off.Length(); if (o > 11) off *= 11 / o;
	}
	Actor Extra(class<Actor> c, String tex)
	{
		let g = Put(c, home);
		if (g && tex != "") g.picnum = TexMan.CheckForTexture(tex, TexMan.Type_Any);
		return g;
	}
}

class RSQAS_SecretToy : RSQAS_FloatToy
{
	const BX = -64.0; const BY = -92.0; const HIGH = 35.0;
	const PATH = 3;             // so many maps on the path
	const BURST = 24;           // tics from the slap to the burst
	const WORDS = 35 * 6;       // tics the words stand
	const WALL = 11; const TALL = 208.0;            // the wall's sector tag, and how high it stands (tools/arcade/mkroom.py)
	int phase, t0;              // 0 not here, 1 floating, 2 slapped, 3 burst: the words; 4 done
	bool sinking;
	Actor glow, light, sheet, mark;
	// IT ASKS TO BE SEEN (owner 2026-12-24 08:17: "the question ball needs to draw attention to itself when it does appear"): it comes right before him, where he looks as he arrives, with
	// the big power's own sound; hops there; then goes over to its place, a shaft of light on it all the while. Left alone it calls again every eight seconds, softly.
	const INX = 0.0; const INY = -52.0; const STAYS = 60; const GOES = 70;
	Actor ray, halo; int came;
	String pic; double turn;
	Array<Actor> ring, word;
	Array<String> pool, got; Array<String> from; int look;      // the maps being tried for the path, a few a tic

	override void Lay()
	{
		phase = 0; mark = null; body = null; glow = null; light = null; sheet = null; ray = halo = null; came = 0; ring.Clear(); word.Clear(); pool.Clear(); got.Clear(); from.Clear(); look = 0; sinking = false;
		home = (BX, BY, HIGH); off = shove = (0, 0, 0); spun = rate = 0; yaw = 270; wide = 13;
		cool[0] = cool[1] = 0;
	}

	// ---- THE MAPS OF THE PATH
	int rng;
	int Dice(int n) { rng = (rng * 1103515245 + 12345) & 0x7fffffff; return n > 0 ? (rng >> 8) % n : 0; }
	// the pack a map is from: its file, and the letters before its number (one file can hold many sets)
	static String Pack(String m)
	{
		int l = Wads.CheckNumForFullName(String.Format("maps/%s.wad", m));
		if (l < 0) l = Wads.CheckNumForName(m, Wads.ns_global);
		int k = 0;
		while (k < int(m.Length()) && (m.ByteAt(k) < 48 || m.ByteAt(k) > 57)) k++;
		return String.Format("%d %s", l < 0 ? -1 : Wads.GetLumpContainer(l), m.Left(k));
	}
	void Gather(RSQAS_Run run)
	{
		rng = run.seed * 31 + run.row * 7 + run.board * 1013 + 5;
		RSQAS_Handler.SecretMaps(pool);
		for (int i = 0; i < run.maps.Size(); i++) { int k = pool.Find(run.maps[i]); if (k < pool.Size()) pool.Delete(k); }
		if (pool.Size() == 0)
		{
			// nothing loaded has a secret map: any map that is not on the route
			RSQAS_Handler.MapList(pool);
			for (int i = 0; i < run.maps.Size(); i++) { int k = pool.Find(run.maps[i]); if (k < pool.Size()) pool.Delete(k); }
		}
		for (int i = 0; i < pool.Size(); i++) { int k = i + Dice(pool.Size() - i); String s = pool[i]; pool[i] = pool[k]; pool[k] = s; }
	}
	// one more map looked at; false when there is no more to do
	bool TryOne()
	{
		if (got.Size() >= PATH || pool.Size() == 0) return false;
		// first those from a pack that has none yet
		int k = 0;
		for (int i = 0; i < pool.Size(); i++) if (from.Find(Pack(pool[i])) == from.Size()) { k = i; break; }
		String m = pool[k]; pool.Delete(k);
		int c, hp; bool brain;
		[c, hp, brain] = RSQAS_Handler.Scan(m);
		if (c > 0 || brain) { got.Push(m); from.Push(Pack(m)); }
		return true;
	}

	// ---- THE WALL
	Sector Slab() { let it = level.CreateSectorTagIterator(WALL); int n = it.Next(); if (n < 0) return null; return level.Sectors[n]; }
	void Lower(bool atOnce)
	{
		let s = Slab();
		if (!s) return;
		if (s.floorplane.ZatPoint(s.centerspot) > 0.5) level.CreateFloor(s, Floor.floorLowerToLowest, null, atOnce ? 4096.0 : 1.7);
		sinking = true;
		let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
		if (h) { h.wallDown = true; h.Signs(false); }           // (ROUTE-2: a new route drawn in this visit finds it down)
	}
	bool opened;                // the wall was seen to in this visit
	bool Boards(double z) { let r = RSQAS_RoomArt(EventHandler.Find("RSQAS_RoomArt")); return r && r.Sink(int(TALL - z)); }

	void Open(RSQAS_Run run)
	{
		while (TryOne()) {}
		if (got.Size() == 0) return;
		run.hMaps.Clear();
		for (int i = 0; i < got.Size(); i++) run.hMaps.Push(got[i]);
		run.hNext = 0; run.hOn = false; run.open = true; run.found = 0;
		run.Save();
		opened = true;
		Lower(false);
		let f = RSQAS_Fallen(EventHandler.Find("RSQAS_Fallen"));
		if (f) f.Lead();
		String s = ""; for (int i = 0; i < got.Size(); i++) s = s .. " " .. got[i];
		Console.Printf("RSQAS hidden: the wall goes down, the path is%s", s);
	}

	override void Slapped(double go)
	{
		if (!body) return;
		body.A_StartSound("rsqas/ballslap", CHAN_AUTO, 0, clamp(0.55 + go * 0.12, 0.6, 1.0));
		if (phase == 1) { phase = 2; t0 = level.maptime; rate = rate < 0 ? -52 : 52; }
	}

	void Say2(int found)
	{
		Write((home.xy, 0), yaw);
		String a = found == 2 ? "SECRET EXIT" : "FOUND ALL", b = found == 2 ? "FOUND!" : "SECRETS!";
		sheet = Extra("RSQAS_CardBack", "graphics/rsqas/RQHBACK.png");
		if (sheet) { sheet.angle = yaw; sheet.scale = (92.0 / 64, 28.0 / 40); sheet.SetOrigin(page.At(-46, 77, -4), false); }
		page.Text(a, "G", 0.22, -int(a.Length()) * 32 * 0.22 * 0.5, 72, 2, word);
		page.Text(b, "G", 0.22, -int(b.Length()) * 32 * 0.22 * 0.5, 62, 2, word);
		for (int i = 0; i < word.Size(); i++) if (word[i]) word[i].bInvisible = true;
	}
	int what;

	override void Step(RSQAS_ToyHands h)
	{
		let run = Mine();
		int t = level.maptime;
		if (run && run.open && !opened) { opened = true; Lower(true); }              // he comes back from a hidden map, or the room was loaded: it is down
		if (sinking)
		{
			let s = Slab();
			double z = s ? s.floorplane.ZatPoint(s.centerspot) : 0;
			if (Boards(z) && z <= 0.5) sinking = false;
		}
		if (phase == 0)
		{
			if (!run || !run.found || run.open || t < 14) return;
			what = run.found;
			Gather(run);
			pic = TexMan.CheckForTexture("megaa0", TexMan.Type_Any).IsValid() ? "RQMEGA" : "RQSOUL";
			body = Extra("RSQAS_BallPic", pic .. "A");
			mark = Extra("RSQAS_CardGlyph", "graphics/rsqas/RQCG063.png");
			glow = Extra("RSQAS_CardGlow", "graphics/rsqas/RQMGLOW.png");
			for (int i = 0; i < 3; i++) ring.Push(Extra("RSQAS_HoloFlat", String.Format("graphics/rsqas/RQMR%d.png", i)));
			light = Put("RSQAS_CardLight", home);
			ray = Put("RSQAS_Light", (BX, BY, 0)); halo = Put("RSQAS_Light", (BX, BY, 0.8));
			if (halo) halo.sprite = Actor.GetSpriteIndex('QLRG');
			came = t; phase = 1;
			home = (INX, INY, HIGH);
			body.SetOrigin(home, false);
			body.A_StartSound("rsqas/stonebuy", CHAN_AUTO, 0, 0.8, ATTN_NORM, 1.25);
		}
		if (phase == 4) return;
		if (phase == 1 && !run) return;
		if (phase < 3 && t % 3 == 0) TryOne();
		int s = t - t0;
		Color c = Color(RSQAS_Halls.Hue(t * 0.16 / 35));
		if (light) { light.args[0] = 60 + c.r * 3 / 4; light.args[1] = 60 + c.g * 3 / 4; light.args[2] = 60 + c.b * 3 / 4; light.args[3] = phase == 3 ? max(0, 130 - s * 2) : 72 + int(28 * sin(t * 5.0)); }
		if (phase < 3)
		{
			int ca = t - came;
			double way = clamp(double(ca - STAYS) / GOES, 0.0, 1.0); way = way * way * (3 - 2 * way);
			double hop = ca < STAYS ? 16 * abs(sin(ca * 9.0)) * (1 - double(ca) / STAYS) : 0;
			home = (INX + (BX - INX) * way, INY + (BY - INY) * way, HIGH + hop);
			double pull = clamp(((h.mo.pos.xy - home.xy).Length() - 60) / 60, 0.25, 1.0);          // (near it, it need not shout)
			if (ca > 140 && ca % 280 == 0 && pull > 0.6) body.A_StartSound("rsqas/stonebuy", CHAN_AUTO, 0, 0.32, ATTN_NORM, 1.5);
			if (ray) { ray.SetOrigin((home.xy, 0), true); ray.scale = (1.0 + 0.10 * sin(t * 5.0), clamp(ray.ceilingz, 64.0, 1024.0) / 64.0); ray.alpha = min(1.0, ca / 12.0) * pull * (0.42 + 0.20 * sin(t * 5.0)); }
			if (halo) { double f = (t % 40) / 40.0; halo.SetOrigin((home.xy, 0.8), true); halo.scale = (0.2 + 1.5 * f, 1.0); halo.alpha = pull * 0.9 * (1 - f) * min(1.0, f * 6); }
			if (light) light.SetOrigin(home, true);
			Feel(h); Drift(h.mo);
			if (phase == 2) { rate = rate < 0 ? min(rate, -30.0) : max(rate, 30.0); }
			double swell = phase == 2 ? 1 + 0.35 * (double(s) / BURST) ** 2 : 1 + 0.03 * sin(t * 4.0);
			Vector3 at = home + off + (0, 0, 1.6 * sin(t * 3.1 + 60));
			// a flat picture turns as a coin does: narrow, then the other side
			turn = 12 * sin(t * 1.9) + spun;
			double side = cos(turn), broad = max(0.08, abs(side));
			body.picnum = TexMan.CheckForTexture(String.Format("%s%c", pic, 65 + (phase == 2 ? 3 : (t / 9) % 4)), TexMan.Type_Any);       // slapped, it screams
			body.scale = (0.86 * swell * broad, 0.86 * swell); body.bXFlip = side < 0;
			body.SetOrigin(at, true);
			if (mark)
			{
				// the letter stands before it, square to him, and turns with it
				double k = 0.27 * swell;
				Vector2 sz = TexMan.GetScaledSize(mark.picnum);
				mark.angle = yaw; mark.scale = (k * broad, k);
				mark.SetOrigin((at.xy + (cos(yaw), sin(yaw)) * 6 - (-sin(yaw), cos(yaw)) * (sz.x * k * broad * 0.5), at.z + sz.y * k * 0.5), true);
			}
			for (int i = 0; i < 3; i++)
			{
				if (!ring[i]) continue;
				double w = 11 + i * 4.2;
				ring[i].alpha = 0.55 + 0.25 * sin(t * 3.1 - i * 60);
				ring[i].scale = (w / (0.86 * 128), w / (0.86 * 128));
				ring[i].SetOrigin((home.xy, 1.0 + i * 0.3), true);
			}
			if (glow)
			{
				double hot = phase == 2 ? double(s) / BURST : 0;
				glow.alpha = hot; glow.bInvisible = hot <= 0; glow.scale = (1.1 * hot, 1.1 * hot);
				glow.SetOrigin(at + (cos(yaw) * 11, sin(yaw) * 11, 0), true);
			}
			if (phase == 2 && s >= BURST)
			{
				phase = 3; t0 = t; if (ray) ray.Destroy(); if (halo) halo.Destroy();
				if (glow) glow.A_StartSound("rsqas/ballburst", CHAN_AUTO, 0, 0.6);
				body.bInvisible = true; if (mark) mark.bInvisible = true;
				Say2(what);
				if (run) Open(run);
			}
			return;
		}
		// THE BURST: the light goes out and up, three rings run out over the floor, the words type themselves in; then they leave
		if (glow)
		{
			double u = s / 16.0;
			glow.alpha = clamp(1 - u, 0, 1); glow.bInvisible = u >= 1; glow.scale = (1.1 + 1.6 * u, 1.1 + 1.6 * u);
		}
		for (int i = 0; i < 3; i++)
		{
			if (!ring[i]) continue;
			double u = clamp((s - i * 5) / 30.0, 0, 1), w = 12 + 130 * (1 - (1 - u) ** 2);
			ring[i].alpha = (1 - u) * 0.95; ring[i].bInvisible = u >= 1;
			ring[i].scale = (w / (0.86 * 128), w / (0.86 * 128));
		}
		if (s == 6 && word.Size() && word[0]) word[0].A_StartSound("rsqas/ballfound", CHAN_AUTO);
		for (int i = 0; i < word.Size(); i++) if (word[i]) word[i].bInvisible = s < 6 + i * 2 || s >= WORDS - 20 + i;
		if (sheet) sheet.alpha = 0.8 * clamp(s / 8.0, 0, 1) * clamp((WORDS + 8 - s) / 14.0, 0, 1);
		if (s >= WORDS + 10) { phase = 4; opened = true; for (int i = 0; i < word.Size(); i++) if (word[i]) word[i].Destroy(); word.Clear(); Super.Wipe(); body = null; }
	}
	override void Wipe() { for (int i = 0; i < word.Size(); i++) if (word[i]) word[i].Destroy(); word.Clear(); opened = false; Super.Wipe(); }
}
