// RSQ_ArcadeSystems -- WHAT THE PLAYER DID, COUNTED (owner 2026-12-22 09:05: "the room can track player stats, stuff per weapon,
// damage taken, lots of fun stuff we can track"; 09:16: "the left side counts up total stats like time, kills, damamge, shots,
// jumps, crouches, all sorts of wacky shit").
//
// One count for the whole route, from its first map to its last, every try at a map included. It is kept on the maps of a
// route only. gameover.zs shows it; the names on screen are the owner's own (card, 2026-12-22 09:45; design/arcade_systems/
// WORDS.txt), and none is added without him.
//
// WHERE IT LIVES. `base` is the route's count when this map began, `now` this map's. Both are in a savegame with the
// handler. When the map is left (an exit, or a restart after a fall) they are added up into rsqas_stats, a nosave cvar
// beside the card. The room's Go() empties it at a route's first map.
// Nothing here changes the game: it only looks. In a net game it does nothing.
// HOW A MONSTER LOOKS: a state's frame from the front, in its tier's own painted picture where that color's pack is loaded
// (rsrecolour/<color>/<frame>.png, as RSQ Monsters itself draws it: Monsters/zscript/monsters/RS_BDArt.zs). The tier's
// shader is tied to that picture, so it comes with it. tier: 1 Common to 13 White, 0 not known.
class RSQAS_Look
{
	static play TextureID, bool Of(State st, int tier)
	{
		static const String COLOUR[] = { "", "", "green", "blue", "purple", "cyan", "brown", "yellow", "fireblu", "gray", "red", "abyss", "black", "white" };
		TextureID x; bool flip; Vector2 sc;
		if (!st) return x, false;
		[x, flip, sc] = st.GetSpriteTexture(1);
		if (!x.IsValid() || tier < 2) return x, flip;
		String nm = TexMan.GetName(x);
		nm.Replace(String.Format("%c", 92), "^");
		TextureID p = TexMan.CheckForTexture(String.Format("rsrecolour/%s/%s.png", COLOUR[clamp(tier, 0, 13)], nm), TexMan.Type_Any);
		if (!p.IsValid()) p = TexMan.CheckForTexture(String.Format("rsrecolour/%s/%s0.png", COLOUR[clamp(tier, 0, 13)], nm.Left(5)), TexMan.Type_Any);
		return p.IsValid() ? p : x, flip;
	}
}

class RSQAS_Stats : EventHandler
{
	enum EStat
	{
		TIME, KILLS, DAMAGE, SHOTS, JUMPS, CROUCHES,                    // the ones that matter
		HURT, MISSED, PUNCHED, LIQUID, DISTANCE, TURNED, IDLE, DROP,    // and the rest
		BARRELS, RIPPED, INFIGHT, CORPSES, DOORS, SWITCHED, QUICKER, RELOADS,
		STATS
	};
	const CORE = 6;             // how many matter
	const CARD = "rsqas_stats";
	const FOOT = 9.333;         // map units in a foot: Doom's marine, 56 units, taken as 6 feet

	double base[STATS], now[STATS];
	bool on;
	int who;
	// this tic's attack, by the gun in the hand; what it hit is known when the tic is over
	bool shotNow, fist, hitAlive, lobbed;
	Array<Actor> mis; Array<int> misGroup;                      // the player's shots in the air, and the pull of the trigger each belongs to
	Array<int> grpLeft; Array<int> grpHit;
	int doorLine;
	// how he was last tic
	Vector3 was; double wasAngle, peak;
	bool wasGround, wasDown, wasUp, low, reloading[2];
	int still;
	Weapon held[2];
	Array<Actor> underfoot;
	// THIS MAP ALONE, for the room's wall (statwall.zs), written to rsqas_wall when it is left
	const WALL = "rsqas_wall";
	const DIRS = 24;                                            // where a hit came from, round him from ahead, to his right
	Array<String> gunN; Array<int> gunK, gunD;                  // each gun: its kills, the damage it did
	Array<String> foeN; Array<int> foeT, foeK;                  // each kind of monster and its color: how many he killed
	Array<String> hurtN; Array<int> hurtT, hurtD;               // what hurt him
	int took[DIRS], tookAll;
	String foeLast; int foeLastTier;                            // the last enemy to hurt him
	Array<int> life; int lifeStep;
	int offNow;                                                 // the shot now being fired is the off hand's
	Array<int> misGun;

	static clearscope String NameOf(int s)
	{
		static const String NAMES[] = {
			"TIME", "KILLS", "DAMAGE", "SHOTS", "JUMPS", "CROUCHES",
			"HURT YOURSELF", "MISSED", "WALLS PUNCHED", "LIQUID TENSION EXPERIMENT", "DISTANCE COVERED", "DEGREES TURNED", "IDLIN'", "VERTICAL DROP",
			"BLOWN BARRELS", "RIP'D AND TORN", "INFIGHTING", "CORPSES DISRESPECTED", "DOORS OPENED", "WEAPONS SWITCHED", "TIMES QUICKER THAN DEAD", "RELOADS" };
		return s >= 0 && s < STATS ? NAMES[s] : "";
	}
	// how it is written: times as m:ss, the way walked in miles, a fall in feet
	static clearscope String Say(int s, double v)
	{
		if (s == TIME || s == LIQUID || s == IDLE) { int t = int(v / 35); return t >= 3600 ? String.Format("%d:%02d:%02d", t / 3600, t / 60 % 60, t % 60) : String.Format("%d:%02d", t / 60, t % 60); }
		if (s == DISTANCE) return v < FOOT * 528 ? Commas(int(v / FOOT)) .. " FT" : String.Format("%.1f MI", v / (FOOT * 5280));
		if (s == DROP) return Commas(int(v / FOOT)) .. " FT";
		return Commas(int(v));
	}
	static clearscope String Commas(int n)
	{
		if (n < 1000) return String.Format("%d", n);
		if (n < 1000000) return String.Format("%d,%03d", n / 1000, n % 1000);
		return String.Format("%d,%03d,%03d", n / 1000000, n / 1000 % 1000, n % 1000);
	}

	double Total(int s) { return s == DROP ? max(base[s], now[s]) : base[s] + now[s]; }

	// THE GOOFY ONES THAT STAND OUT: each is set against what is usual in the time played, and the `n` furthest over it come,
	// the furthest last. One never done is not shown.
	void Pick(int n, out Array<int> list)
	{
		static const double USUAL[] = { 0, 0, 0, 0, 0, 0,  12, 12, 0.6, 60, 5600, 1300, 300, 180,  0.7, 0.8, 0.5, 5, 1.2, 1.6, 0.12, 2 };   // a minute (the fall: at all)
		list.Clear();
		Array<double> w;
		double mins = max(0.5, Total(TIME) / 2100.0);
		for (int s = CORE; s < STATS; s++)
		{
			double v = Total(s);
			if (v < 1 || (s == DROP && v < 24)) continue;
			double k = v / (s == DROP ? USUAL[s] : USUAL[s] * mins + USUAL[s] * 0.5);
			int at = 0;
			while (at < w.Size() && w[at] >= k) at++;
			w.Insert(at, k); list.Insert(at, s);
		}
		while (list.Size() > n) { list.Pop(); }
		for (int i = 0, j = list.Size() - 1; i < j; i++, j--) { int t = list[i]; list[i] = list[j]; list[j] = t; }
	}

	// ---- the route's count, kept beside the card
	void Fetch()
	{
		for (int i = 0; i < STATS; i++) { base[i] = 0; now[i] = 0; }
		let cv = CVar.FindCVar(CARD);
		if (!cv) return;
		Array<String> f;
		cv.GetString().Split(f, ",");
		for (int i = 0; i < f.Size() && i < STATS; i++) base[i] = f[i].ToDouble();
	}
	void Keep()
	{
		let cv = CVar.FindCVar(CARD);
		if (!cv) return;
		String s = "";
		for (int i = 0; i < STATS; i++) s = s .. (i ? "," : "") .. String.Format("%.0f", Total(i));
		cv.SetString(s);
	}
	static void Empty() { let cv = CVar.FindCVar(CARD); if (cv) cv.SetString(""); cv = CVar.FindCVar(WALL); if (cv) cv.SetString(""); }

	override void WorldLoaded(WorldEvent e)
	{
		if (e.IsSaveGame) return;
		on = false;
		if (multiplayer) return;
		let c = RSQAS_Continue(EventHandler.Find("RSQAS_Continue"));
		on = c && c.OnRoute();
		mis.Clear(); misGroup.Clear(); grpLeft.Clear(); grpHit.Clear(); underfoot.Clear();
		who = consoleplayer;
		misGun.Clear(); gunN.Clear(); gunK.Clear(); gunD.Clear(); foeN.Clear(); foeT.Clear(); foeK.Clear(); hurtN.Clear(); hurtT.Clear(); hurtD.Clear();
		for (int i = 0; i < DIRS; i++) took[i] = 0;
		foeLast = ""; foeLastTier = 0;
		tookAll = 0; life.Clear(); lifeStep = 35;
		Fetch();
	}
	override void WorldUnloaded(WorldEvent e) { if (on) { Pulled(true); Keep(); Record(); } }

	// ---- the map's own record
	int Gun(String c) { for (int i = 0; i < gunN.Size(); i++) if (gunN[i] ~== c) return i; gunN.Push(c); gunK.Push(0); gunD.Push(0); return gunN.Size() - 1; }
	int Kind(out Array<String> n, out Array<int> t, out Array<int> v, String c, int tier)
	{
		for (int i = 0; i < n.Size(); i++) if (n[i] ~== c && t[i] == tier) return i;
		n.Push(c); t.Push(tier); v.Push(0);
		return n.Size() - 1;
	}
	// a monster's color, 1 Common to 13 White, asked of RSQ Monsters by name; 0 without it
	transient Service rosterSvc; transient bool rosterAsked;
	int TierOf(Actor a)
	{
		if (!rosterAsked)
		{
			rosterAsked = true;
			let it = ServiceIterator.Find("RSQMN_RosterService");
			Service v;
			while (v = it.Next()) if (v.GetClassName() == 'RSQMN_RosterService') { rosterSvc = v; break; }
		}
		return rosterSvc ? max(0, rosterSvc.GetInt("tier", "", 0, 0, a)) : 0;
	}
	// the gun a blow came from: the shot's own, else the one in the hand that is firing
	int GunOf(Actor inflictor)
	{
		int m = inflictor ? mis.Find(inflictor) : mis.Size();
		if (m < mis.Size()) return misGun[m];
		let p = players[who];
		Weapon w = offNow > 0 ? p.OffhandWeapon : p.ReadyWeapon;
		if (!w) w = p.OffhandWeapon;
		return w ? Gun(w.GetClassName()) : -1;
	}
	override bool WorldHitscanPreFired(WorldEvent e) { if (on && Him(e.Thing)) offNow = (e.AttackLineFlags & LAF_ISOFFHAND) ? 1 : 0; return false; }

	void Record()
	{
		let cv = CVar.FindCVar(WALL);
		if (!cv) return;
		// every kind that was there, killed or not
		Array<String> kn; Array<int> kt, kv;
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next())) if (a.bCountKill && a.health > 0 && Foe(a)) { int i = Kind(kn, kt, kv, a.GetClassName(), TierOf(a)); kv[i]++; }
		String nm = level.LevelName; nm.Replace("|", " ");
		String s = String.Format("%s|%s|%d|%d|%d|", level.MapName, nm, level.maptime, level.killed_monsters, level.total_monsters);
		for (int i = 0; i < gunN.Size(); i++) s = s .. (i ? "," : "") .. String.Format("%s:%d:%d", gunN[i], gunK[i], gunD[i]);
		s = s .. "|" .. tookAll .. "|";
		for (int i = 0; i < DIRS; i++) s = s .. (i ? "," : "") .. took[i];
		s = s .. "|";
		for (int i = 0; i < hurtN.Size(); i++) s = s .. (i ? "," : "") .. String.Format("%s:%d:%d", hurtN[i], hurtT[i], hurtD[i]);
		s = s .. "|";
		for (int i = 0; i < life.Size(); i++) s = s .. (i ? "," : "") .. life[i];
		s = s .. "|";
		for (int i = 0; i < foeN.Size(); i++)
		{
			int left = 0;
			for (int j = 0; j < kn.Size(); j++) if (kn[j] ~== foeN[i] && kt[j] == foeT[i]) { left = kv[j]; kv[j] = 0; }
			s = s .. (i ? "," : "") .. String.Format("%s:%d:%d:%d", foeN[i], foeT[i], foeK[i], foeK[i] + left);
		}
		for (int j = 0, n = foeN.Size(); j < kn.Size(); j++) if (kv[j] > 0) { s = s .. (n ? "," : "") .. String.Format("%s:%d:0:%d", kn[j], kt[j], kv[j]); n++; }
		cv.SetString(s);
	}

	bool Him(Actor a) { return a && a.player && a.player.mo == a; }
	static bool Foe(Actor a) { return a && a.bIsMonster && !a.bFriendly; }

	// ---- shots
	override void WorldHitscanFired(WorldEvent e)
	{
		if (!on || !Him(e.Thing)) return;
		if (e.AttackLineFlags & LAF_ISMELEEATTACK) fist = true; else shotNow = true;
	}
	override void WorldRailgunFired(WorldEvent e) { if (on && Him(e.Thing)) shotNow = true; }
	override void WorldThingSpawned(WorldEvent e)
	{
		let t = e.Thing;
		if (!on || !t || !t.bMissile || !Him(t.target)) return;
		if (!lobbed) { lobbed = true; grpLeft.Push(0); grpHit.Push(0); }
		int g = grpLeft.Size() - 1;
		mis.Push(t); misGroup.Push(g); grpLeft[g] = grpLeft[g] + 1;
		// the hand it left is the nearer one
		let mo = t.target;
		bool off = mo.OverrideAttackPosDir && mo.AttackPos != mo.OffhandPos && (t.pos - mo.OffhandPos).Length() < (t.pos - mo.AttackPos).Length();
		Weapon w = off ? mo.player.OffhandWeapon : mo.player.ReadyWeapon;
		if (!w) w = off ? mo.player.ReadyWeapon : mo.player.OffhandWeapon;
		misGun.Push(w ? Gun(w.GetClassName()) : -1);
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		if (!on || !e.Thing) return;
		double real = e.Damage + min(0, e.Thing.health);            // (what was left of him, not the whole blow)
		if (Him(e.Thing))
		{
			if (Him(e.DamageSource)) now[HURT] += max(0, real);
			tookAll += int(max(0, real));
			Actor src = e.DamageSource ? e.DamageSource : e.Inflictor, near = e.Inflictor && !e.Inflictor.bMissile ? e.Inflictor : src;
			if (e.Inflictor && Him(src)) near = e.Inflictor;
			if (near && near != e.Thing)
			{
				double a = Actor.deltaangle(e.Thing.AngleTo(near), e.Thing.angle);      // to his right is more
				int b = int((a + 360 + 180.0 / DIRS) / (360.0 / DIRS)) % DIRS;
				took[b] = took[b] + int(max(0, real));
			}
			if (Foe(src)) { foeLast = src.GetClassName(); foeLastTier = TierOf(src); int i = Kind(hurtN, hurtT, hurtD, src.GetClassName(), TierOf(src)); hurtD[i] = hurtD[i] + int(max(0, real)); }
			return;
		}
		if (!Foe(e.Thing) || !Him(e.DamageSource)) return;
		now[DAMAGE] += max(0, real);
		int gn = GunOf(e.Inflictor);
		if (gn >= 0) gunD[gn] = gunD[gn] + int(max(0, real));
		hitAlive = true;
		int m = e.Inflictor ? mis.Find(e.Inflictor) : mis.Size();
		if (m < mis.Size()) grpHit[misGroup[m]] = 1;
	}
	override void WorldThingDied(WorldEvent e)
	{
		let t = e.Thing;
		if (!on || !t) return;
		String c = t.GetClassName();
		if (t is "ExplosiveBarrel" || c.MakeLower().IndexOf("barrel") >= 0) { now[BARRELS]++; return; }
		if (!t.bCountKill && !t.bIsMonster) return;
		if (Him(t.target))
		{
			now[KILLS]++;
			int gn = GunOf(e.Inflictor);
			if (gn >= 0) gunK[gn] = gunK[gn] + 1;
			int kd = Kind(foeN, foeT, foeK, t.GetClassName(), TierOf(t));
			foeK[kd] = foeK[kd] + 1;
			hitAlive = true;
			if (t.DamageTypeReceived == 'Melee' || t.DamageTypeReceived == 'Fist') now[RIPPED]++;
		}
		else if (Foe(t.target) && t.target != t) now[INFIGHT]++;
	}

	override void WorldLinePreActivated(WorldEvent e) { doorLine = e.ActivatedLine ? e.ActivatedLine.special : 0; }
	override void WorldLineActivated(WorldEvent e)
	{
		if (!on || !Him(e.Thing)) return;
		int s = doorLine;
		if ((s >= 10 && s <= 14) || s == 249 || s == 202) now[DOORS]++;
	}

	// the shots whose flight is over; at the map's end, all of them
	void Pulled(bool all)
	{
		if (shotNow || lobbed) now[SHOTS]++;
		if (shotNow && !hitAlive) now[MISSED]++;
		if (fist && !hitAlive) now[PUNCHED]++;
		shotNow = false; fist = false; hitAlive = false; lobbed = false;
		for (int i = mis.Size() - 1; i >= 0; i--)
		{
			if (mis[i] && mis[i].bMissile && !all) continue;
			if (mis[i] && !all && !mis[i].InStateSequence(mis[i].CurState, mis[i].FindState("Death"))) continue;
			int g = misGroup[i];
			if (mis[i] && !all && mis[i].tics != -1 && grpHit[g] == 0 && mis[i].Alpha > 0 && mis[i].special2 != 7717) { mis[i].special2 = 7717; continue; }     // (a blast has a tic to reach someone)
			grpLeft[g] = grpLeft[g] - 1;
			if (grpLeft[g] == 0 && !grpHit[g]) now[MISSED]++;
			mis.Delete(i); misGroup.Delete(i); misGun.Delete(i);
		}
		if (mis.Size() == 0) { grpLeft.Clear(); grpHit.Clear(); }
	}

	override void WorldTick()
	{
		if (!on || !playeringame[who]) return;
		let p = players[who]; let mo = p.mo;
		if (!mo) return;
		Pulled(false);
		if (mo.health <= 0) { low = false; return; }
		if (level.maptime < 3) { was = mo.pos; wasAngle = mo.angle; peak = mo.pos.z; wasGround = true; held[0] = p.ReadyWeapon; held[1] = p.OffhandWeapon; return; }
		now[TIME]++;
		if (level.maptime % lifeStep == 0)
		{
			life.Push(clamp(mo.health, 0, 200));
			if (life.Size() > 90) { for (int i = life.Size() - 2; i > 0; i -= 2) life.Delete(i); lifeStep *= 2; }
		}
		// the way, the turning, the standing about
		double step = (mo.pos.xy - was.xy).Length();
		if (step < 200) now[DISTANCE] += step;                      // (a teleport is not walking)
		double da = abs(Actor.deltaangle(wasAngle, mo.angle));
		if (da > 0.4 && da < 90) now[TURNED] += da;
		if (step < 0.15 && !(p.cmd.buttons & BT_ATTACK)) { still++; if (still == 70) now[IDLE] += 70; else if (still > 70) now[IDLE]++; } else still = 0;
		// up and down
		bool ground = mo.pos.z <= mo.floorz + 0.5 || mo.bOnMobj;
		bool up = (p.cmd.buttons & BT_JUMP) != 0;
		if (up && !wasUp && wasGround) now[JUMPS]++;
		bool down = p.crouchfactor < 0.75;
		if (down && !wasDown) now[CROUCHES]++;
		if (step >= 200 || (wasGround && ground)) peak = mo.pos.z;
		else if (!ground) peak = max(peak, mo.pos.z);
		else { now[DROP] = max(now[DROP], peak - mo.pos.z); peak = mo.pos.z; }
		if (ground)
		{
			let td = mo.GetFloorTerrain();
			if (mo.floorsector && (mo.floorsector.damageamount > 0 || (td && td.IsLiquid))) now[LIQUID]++;
		}
		wasGround = ground; wasUp = up; wasDown = down; was = mo.pos; wasAngle = mo.angle;
		// close to it
		if (mo.health < 10) low = true;
		else if (low) { low = false; now[QUICKER]++; }
		// the two hands
		for (int h = 0; h < 2; h++)
		{
			Weapon w = h ? p.OffhandWeapon : p.ReadyWeapon;
			if (w && held[h] && w != held[h]) now[SWITCHED]++;
			if (w) held[h] = w;
			let ps = p.FindPSprite(h ? PSP_OFFHANDWEAPON : PSP_WEAPON);
			let st = w ? w.FindState("Reload") : null;
			bool r = ps && st && ps.CurState && ps.CurState.InStateSequence(st);
			if (r && !reloading[h]) now[RELOADS]++;
			reloading[h] = r;
		}
		if (level.maptime % 5 == 0) Bodies(mo, ground);
	}

	// a body is counted each time he steps onto it
	void Bodies(Actor mo, bool ground)
	{
		Array<Actor> under;
		if (ground)
		{
			let it = BlockThingsIterator.Create(mo, 48);
			while (it.Next())
			{
				let t = it.thing;
				if (!t || !t.bCorpse || t.player || abs(t.pos.z - mo.pos.z) > 24) continue;
				if ((t.pos.xy - mo.pos.xy).Length() > t.radius * 0.7 + 8) continue;
				if (under.Find(t) < under.Size()) continue;
				under.Push(t);
				if (underfoot.Find(t) == underfoot.Size()) now[CORPSES]++;
			}
		}
		underfoot.Move(under);
	}
}
