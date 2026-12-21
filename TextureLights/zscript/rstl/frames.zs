// RSQ Texture Lights -- FIELD: NEON FRAMES, DOOR NUMBERS, TIER COLORS, THE KILL STREAK (owner 2026-12-18 19:19: "this
// is your next work order", the five things the sixteenth build's note recommended).
//
// 1. KEY-COLORED DOOR FRAMES AND LIT SWITCHES. In Wireframe World a locked door and a switch are black until light lands
//    on them. Each gets a frame of neon bars standing a unit off its wall: a locked door (Door_LockedRaise,
//    ACS_LockedExecute, Generic_Door, a line's own lock) in its key's color, a switch (a use line with an SW1 / SW2
//    texture) in pale cyan, breathing. The bars are actors (RSTL_Bar: a white square drawn as a wall sprite in one flat
//    color), so they are not the world: nothing blacks them out and they need no shader. Neon Frames (rstl_frames).
// 3. DOOR NUMBERS (the owner is not sure he wants them: Door Numbers, rstl_doornums): over each door that opens by
//    itself, in red seven-segment digits, how many living monsters stand within 640 units on its far side. Nothing: no
//    number. Counted once a second.
// 2. MONSTER-TIER COLOR (Monster Tier Colors, rstl_tiercol): a room's neon and grid take the color of the strongest
//    living monster in it and breathe. The tier is RSQ Monsters' (RSQMN_RosterService "tier", 2 Green .. 13 White; 1
//    Common changes nothing); it spreads from the monster's sector to the open sectors round it (three steps). Each
//    sector's tier is the blue of its heights row in the palette (field.zs); the shader has the thirteen colors.
//    rstl_tiertest N: every monster counts as tier N (to look at it without RSQ Monsters).
// 4. THE KILL STREAK AND BEING HURT (RSTLHDR x7 green, blue): every kill adds a fifth to the streak, which drains in
//    about seven seconds: the grid burns brighter and hotter with it. A hit on you floods the color back into the black
//    world for a second, reddened.
class RSTL_Bar : Actor
{
	int lineIdx, kind;       // kind: 0 a key frame, 1 a switch frame, 2 a digit
	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +WALLSPRITE +BRIGHT +DONTSPLASH +NOTONAUTOMAP +NOTELEPORT
		// NOT "Stencil" (a white square filled with one color by SetShade), as it was until 2026-12-19. In QuestZDoom
		// 17.3 a Stencil sprite leaves its flat fill switched on for the MODELS drawn after it: with a bar in sight,
		// BD22 VR Reloaded's voxel models (barrels, columns, ammo) were drawn as solid pale gray blocks (owner, headset:
		// "my models / voxels in BD22 look solid grey"; found on the rig with his whole folder by leaving pieces of
		// this handler's tic out: FramesTick alone decides it). So a bar is an ordinary sprite that IS its color:
		// one little picture a color (RSTR red, RSTU blue, RSTY yellow, RSTM any other lock, RSTC a switch's pale
		// cyan; RSTN the red digits). No actor of this mod may use Stencil, Shaded, AddStencil or AddShaded.
		RenderStyle "Translucent";
		Radius 1; Height 1;
	}
	States
	{
	Spawn:
		RSTC A -1;
		Stop;
	Digits:
		RSTN BCDEFGHIJK -1;
		Stop;
	Colors:      // (never entered: a sprite must stand in a state to be loaded at all)
		RSTR A 0; RSTU A 0; RSTY A 0; RSTM A 0;
		Stop;
	}
}

extend class RSTL_Handler
{
	Array<RSTL_Bar> fbBars;
	Array<int> dnLine;
	Array<RSTL_Bar> dnTens, dnOnes;
	bool fbBuilt;
	Array<int> tSec;             // each sector's monster tier (0: none)
	transient Service tSvc;
	transient bool tLooked;
	// THE MONSTER LIST (optimization B2): Door Numbers and Tier Colors used to walk every thing in the map once a second
	// each (thousands in a Maps of Chaos fight, a 0.3-1.5 ms hitch). Both now walk this list: seeded once from a full
	// walk (again every 30 s), then every monster spawned is added (field.zs WorldThingSpawned); gone ones drop out.
	// The same monsters, with the same tests, so the same numbers and colors.
	Array<Actor> mMon;
	bool mMonSeeded;
	int mMonAt;
	void MonSeed()
	{
		// once more every 30 seconds, for a thing a mod turns into a monster after it was spawned
		if (mMonSeeded && level.maptime - mMonAt < 1050 && level.maptime >= mMonAt) return;
		mMonSeeded = true; mMonAt = level.maptime;
		mMon.Clear();
		let ti = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(ti.Next())) if (a.bIsMonster) mMon.Push(a);
	}
	double wfStreak, wfHurt;

	static int KeyColor(int lock)
	{
		if (lock == 1 || lock == 4 || lock == 129 || lock == 132) return 0xFF2020;
		if (lock == 2 || lock == 5 || lock == 130 || lock == 133) return 0x3060FF;
		if (lock == 3 || lock == 6 || lock == 131 || lock == 134) return 0xFFE020;
		return 0xE040FF;
	}

	RSTL_Bar Bar(int li, Vector3 at, double ang, double w, double h, int col, int kind)
	{
		let b = RSTL_Bar(Actor.Spawn("RSTL_Bar", at, NO_REPLACE));
		if (!b) return null;
		b.angle = ang; b.scale = (w / 8.0, h / 8.0); b.lineIdx = li; b.kind = kind;
		// its color is its picture (see the class): the frame letter stays what the state gave it
		Name sp = 'RSTC';
		if (kind == 2) sp = 'RSTN';
		else if (col == 0xFF2020) sp = 'RSTR';
		else if (col == 0x3060FF) sp = 'RSTU';
		else if (col == 0xFFE020) sp = 'RSTY';
		else if (col == 0xE040FF) sp = 'RSTM';
		b.sprite = Actor.GetSpriteIndex(sp);
		fbBars.Push(b);
		return b;
	}

	void Frame(int li, Vector2 mid, Vector2 dir, Vector2 nrm, double ang, double len, double z0, double z1, int col, double th, int kind)
	{
		if (z1 - z0 < 12 || len < 12) return;
		Vector2 at = mid + nrm * 1.2;
		Bar(li, (at.x, at.y, z1 - th), ang, len, th, col, kind);
		if (kind == 1) Bar(li, (at.x, at.y, z0), ang, len, th, col, kind);
		Vector2 a = at - dir * (len * 0.5 - th * 0.5), b = at + dir * (len * 0.5 - th * 0.5);
		Bar(li, (a.x, a.y, z0), ang, th, z1 - z0, col, kind);
		Bar(li, (b.x, b.y, z0), ang, th, z1 - z0, col, kind);
	}

	static bool IsSwitchTex(TextureID t)
	{
		if (!t.IsValid()) return false;
		String n = TexMan.GetName(t);
		return n.Length() >= 4 && n.Left(2) ~== "SW" && (n.Mid(2, 1) == "1" || n.Mid(2, 1) == "2");
	}

	void FramesBuild()
	{
		fbBuilt = true;
		for (int i = 0; i < level.lines.Size(); i++)
		{
			Line l = level.lines[i];
			double len = l.delta.Length();
			if (!l.frontsector || len < 12) continue;
			int sp = l.special, lock = l.locknumber;
			if (sp == 13) lock = l.args[3];
			else if (sp == 83 || sp == 85 || sp == 202) lock = l.args[4];
			bool selfDoor = (sp == 11 || sp == 12 || sp == 13 || sp == 202) && l.args[0] == 0 && l.backsector;
			Vector2 mid = l.v1.p + l.delta * 0.5, dir = l.delta / len, nrm = (l.delta.y, -l.delta.x) / len;
			double ang = atan2(nrm.y, nrm.x);
			double fz = l.frontsector.floorplane.ZatPoint(mid), fc = l.frontsector.ceilingplane.ZatPoint(mid);
			double top = min(fc, fz + 128);
			if (selfDoor)
			{
				fz = max(fz, l.backsector.floorplane.ZatPoint(mid));
				top = min(fc, l.backsector.FindLowestCeilingSurrounding() - 4);
			}
			if (lock > 0 && sp != 0) Frame(i, mid, dir, nrm, ang, len, fz, top, KeyColor(lock), 3.0, 0);
			else if (sp != 0 && !selfDoor && len <= 160 && (l.activation & (SPAC_Use | SPAC_UseThrough)))
			{
				Side sd = l.sidedef[0];
				if (sd)
				{
					if (!l.backsector) { if (IsSwitchTex(sd.GetTexture(Side.mid))) Frame(i, mid, dir, nrm, ang, len, fz, min(fc, fz + 128), 0xC8FFFF, 2.0, 1); }
					else
					{
						double bf = l.backsector.floorplane.ZatPoint(mid), bc = l.backsector.ceilingplane.ZatPoint(mid);
						if (bf > fz && IsSwitchTex(sd.GetTexture(Side.bottom))) Frame(i, mid, dir, nrm, ang, len, fz, bf, 0xC8FFFF, 2.0, 1);
						else if (bc < fc && IsSwitchTex(sd.GetTexture(Side.top))) Frame(i, mid, dir, nrm, ang, len, bc, fc, 0xC8FFFF, 2.0, 1);
					}
				}
			}
			if (selfDoor && top - fz >= 40 && len >= 32)
			{
				Vector2 at = mid + nrm * 1.6;
				let t = Bar(i, (at.x - dir.x * 7, at.y - dir.y * 7, top - 27), ang, 12 * 0.5, 20 * (8.0 / 24.0), 0xFF3020, 2);
				let o = Bar(i, (at.x + dir.x * 7, at.y + dir.y * 7, top - 27), ang, 12 * 0.5, 20 * (8.0 / 24.0), 0xFF3020, 2);
				if (t && o) { t.bInvisible = true; o.bInvisible = true; dnLine.Push(i); dnTens.Push(t); dnOnes.Push(o); }
			}
		}
		if (rstl_debug) Console.Printf("RSTL frames: %d bars, %d door numbers", fbBars.Size(), dnLine.Size());
		if (rstl_debug) for (int i = 0; i < fbBars.Size() && i < 40; i += 4) if (fbBars[i]) Console.Printf("RSTL bar %d kind %d at %d %d %d angle %d", i, fbBars[i].kind, fbBars[i].pos.x, fbBars[i].pos.y, fbBars[i].pos.z, fbBars[i].angle);
	}

	void FramesTick()
	{
		// the streak drains, the hurt fades
		wfStreak = max(0.0, wfStreak - 0.004);
		wfHurt = max(0.0, wfHurt - 0.035);
		if (level.maptime < 8) return;
		if (!fbBuilt) FramesBuild();
		int ph = level.maptime % 35;
		if (ph == 5)
		{
			bool on = rstl_frames && FieldMode();
			for (int i = fbBars.Size() - 1; i >= 0; i--)
			{
				let b = fbBars[i];
				if (!b) { fbBars.Delete(i); continue; }
				if (b.kind == 2) continue;
				if (b.kind == 0 && level.lines[b.lineIdx].special == 0) { b.Destroy(); fbBars.Delete(i); continue; }      // unlocked for good
				b.bInvisible = !on;
			}
		}
		// a switch's frame breathes
		if ((level.maptime & 3) == 0)
		{
			double a = 0.55 + 0.45 * sin(level.maptime * 5.0);
			for (int i = 0; i < fbBars.Size(); i++) if (fbBars[i] && fbBars[i].kind == 1) fbBars[i].alpha = a;
		}
		if (ph == 17) DoorNumbers();
		if (ph == 9) TierTick();
	}

	void DoorNumbers()
	{
		bool on = rstl_doornums && FieldMode();
		Array<double> mx, my;
		if (on)
		{
			MonSeed();
			for (int i = mMon.Size() - 1; i >= 0; i--)
			{
				Actor a = mMon[i];
				if (!a) { mMon.Delete(i); continue; }
				if (a.bIsMonster && a.health > 0 && !a.bFriendly) { mx.Push(a.pos.x); my.Push(a.pos.y); }
			}
		}
		for (int d = 0; d < dnLine.Size(); d++)
		{
			if (!dnTens[d] || !dnOnes[d]) continue;
			int n = 0;
			if (on)
			{
				Line l = level.lines[dnLine[d]];
				Vector2 mid = l.v1.p + l.delta * 0.5;
				double len = l.delta.Length();
				Vector2 nrm = (l.delta.y, -l.delta.x) / len;
				for (int k = 0; k < mx.Size(); k++)
				{
					double dx = mx[k] - mid.x, dy = my[k] - mid.y;
					if (dx * nrm.x + dy * nrm.y < -8 && dx * dx + dy * dy < 640 * 640) n++;
				}
			}
			n = min(n, 99);
			dnTens[d].bInvisible = n < 10;
			dnOnes[d].bInvisible = n < 1;
			if (n >= 1) { dnOnes[d].SetStateLabel("Digits"); dnOnes[d].frame = 1 + n % 10; }
			if (n >= 10) { dnTens[d].SetStateLabel("Digits"); dnTens[d].frame = 1 + n / 10; }
		}
	}

	void TierTick()
	{
		int ns = level.sectors.Size();
		if (tSec.Size() != ns) tSec.Resize(ns);
		for (int i = 0; i < ns; i++) tSec[i] = 0;
		if (!rstl_tiercol || !FieldMode()) return;
		if (!tLooked) { tLooked = true; let it = ServiceIterator.Find("RSQMN_RosterService"); tSvc = it ? it.Next() : null; }
		if (!tSvc && rstl_tiertest <= 0) return;
		MonSeed();
		Array<int> q;
		for (int mi = 0; mi < mMon.Size(); mi++)
		{
			Actor a = mMon[mi];
			if (!a || !a.bIsMonster || a.health <= 0 || !a.CurSector) continue;
			int t = rstl_tiertest > 0 ? rstl_tiertest : tSvc.GetInt("tier", "", 0, 0, a);
			if (t < 2 || t > 13) continue;
			int s0 = a.CurSector.Index();
			if (tSec[s0] >= t) continue;
			// from its sector out through the open sectors round it, three steps
			q.Clear(); q.Push(s0); tSec[s0] = t;
			int head = 0;
			for (int step = 0; step < 3 && q.Size() < 64; step++)
			{
				int end = q.Size();
				for (; head < end; head++)
				{
					Sector s = level.sectors[q[head]];
					for (int k = 0; k < s.lines.Size(); k++)
					{
						Line l = s.lines[k];
						if (!l.backsector) continue;
						Sector o = l.frontsector == s ? l.backsector : l.frontsector;
						int oi = o.Index();
						if (tSec[oi] >= t || o.ceilingplane.ZatPoint(o.centerspot) - o.floorplane.ZatPoint(o.centerspot) < 8) continue;
						tSec[oi] = t; q.Push(oi);
					}
				}
			}
		}
	}

	// WHAT A PLAYER MUST NOT MISS (owner 2026-12-18 22:32: "all doors need their textures drawn, not just the keyed doors.
	// lifts too. we can't have the player miss doors n shit. maybe other things too? for all the texture packs we know").
	// Not by texture name (every pack names and paints its doors its own way) but by what the MAP says a thing is: a
	// sector a door special or a lift special moves is a door or a lift, whatever is painted on it, in any IWAD and any
	// texture pack. useSec: those sectors. useLine: the lines round them, the lines that end the map (the exit), and
	// the switches (a use line with an SW1 / SW2 picture). A secret line or sector is left out: it stays secret.
	// glow.zs marks the texels those lines pass through (RSTLGLS red + 128) and field.zs puts the sectors in the palette
	// (blue + 20); Wireframe World draws their real texture (field.glsl RF_Use), except in Pure Black.
	Array<int> useSec, useLine;
	static bool IsDoorSp(int sp) { return (sp >= 10 && sp <= 14) || sp == 105 || sp == 106 || sp == 202 || sp == 249; }
	static bool IsLiftSp(int sp) { return (sp >= 60 && sp <= 65) || sp == 172 || sp == 203 || sp == 206 || sp == 207 || sp == 228 || sp == 230 || sp == 231; }
	void UseBuild()
	{
		int ns = level.sectors.Size(), nl = level.lines.Size();
		useSec.Resize(ns); useLine.Resize(nl);
		for (int i = 0; i < ns; i++) useSec[i] = 0;
		glPoly = false;
		for (int i = 0; i < nl; i++) { useLine[i] = 0; let sd = level.lines[i].sidedef[0]; if (sd && (sd.Flags & Side.WALLF_POLYOBJ)) glPoly = true; }
		for (int i = 0; i < nl; i++)
		{
			Line l = level.lines[i];
			int sp = l.special;
			if (!sp || (l.flags & Line.ML_SECRET)) continue;
			if (IsDoorSp(sp) || IsLiftSp(sp))
			{
				if (l.args[0] == 0) { if (l.backsector) useSec[l.backsector.Index()] = 1; }
				else
				{
					let it = level.CreateSectorTagIterator(l.args[0]);
					int si;
					while ((si = it.Next()) >= 0) useSec[si] = 1;
				}
			}
			else if (sp == 243 || sp == 244 || sp == 74 || sp == 75) useLine[i] = 1;
			else if ((l.activation & (SPAC_Use | SPAC_UseThrough)) && l.sidedef[0]
				&& (IsSwitchTex(l.sidedef[0].GetTexture(Side.mid)) || IsSwitchTex(l.sidedef[0].GetTexture(Side.top)) || IsSwitchTex(l.sidedef[0].GetTexture(Side.bottom)))) useLine[i] = 1;
		}
		int n = 0;
		for (int i = 0; i < ns; i++) { if (useSec[i] && level.sectors[i].IsSecret()) useSec[i] = 0; n += useSec[i]; }
		for (int i = 0; i < nl; i++)
		{
			Line l = level.lines[i];
			if (l.flags & Line.ML_SECRET) continue;
			if ((l.frontsector && useSec[l.frontsector.Index()]) || (l.backsector && useSec[l.backsector.Index()])) useLine[i] = 1;
		}
		if (rstl_debug) Console.Printf("RSTL use: %d door and lift sectors of %d", n, ns);
	}
}
