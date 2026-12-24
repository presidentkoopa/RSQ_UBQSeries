// RSQ_ArcadeSystems -- RANDOM HALLWAYS, AND THE FIRST OF THEM: THE WAVE FIGHT (13:38: "why would it say ambushed when it's supposed to be the first example of a random
// hallway?": so it has no name of its own on show, only WARNING; the next ones go into HALLWAYS below). (owner 2026-12-23 12:50: "is there a way we could intrpduice random events when we think we're going to a level? like, AMBUSHED!
// or something, and this red hallway and this warning appears? there's a fight with some high tier CH monsters mixed with BD XMVE, maybe like a wave thing where we
// can use Gadgets lkikw turrets and temp shields to fight off waves! like the ant lion fight from Episode 2 in half life. a center circular chamber with waist high
// cover some elevation and grapple ledges and broadcasted drops in of gadets, health, while countdowns of enemies happen, we scale the attack based on the danger
// level of the map the player had chosen, so it's always a challenge").
//
// WHEN. He walks into a hall toward a map he chose (handler.zs Go) and now and then stands here instead (Due: one time in `rsqas_ambush`, 0 never; never before a route's
// first map, once a route at most, never on the hidden path). The card (run.zs) says he is playing the map he chose, and `amb`: 0 not yet, 1 he is here, 2 it is behind
// him. So he goes on to that map from here; a fall here is a fall on the route (continue.zs OnRoute), and the break room, whatever brought him back to it, makes a 1 a 2.
// THE MAP is maps/RSQAMB.wad (tools/arcade/mkambush.py: its numbers are here too, and the sector tags).
// THE HALL: it goes dark ahead of him, the way back shuts, WARNING, and its light comes back with the way into the chamber.
// THE FIGHT: 15 seconds, then four waves, 12 seconds between them. The number over the middle, and over every gate, is white for the seconds left, red for the enemies
// left. The gates a wave comes by glow for the last seconds before it.
// WHO COMES: the families of RSQ Monsters at a high tier (asked by name for "set.class"), and Brutal Doom XMVE's by class name; without XMVE the game's own.
// HOW MANY: WHOLE of the health of the map he chose (its bosses left out: they wait for him there) times what the World Tier makes of a monster, never less than LEAST or
// more than UTMOST, given out over the waves; never more than ALIVE of them at once.
// Nothing blinks, nothing shakes, the camera is not touched.
class RSQAS_AmbushDark : RSQAS_Dark { Default { +NOSAVEGAME } }

class RSQAS_Ambush : RSQAS_StageCard
{
	const MAP = "RSQAMB";
	// every random hallway there is: one of these comes when one is due. Each is a map whose script sends him on as Leave() does here
	static String Hallway() { static const String HALLWAYS[] = { "RSQAMB" }; return HALLWAYS[Random[rsqashall](0, HALLWAYS.Size() - 1)]; }
	const RIM = 700.0;                  // from the middle to a wall
	const HALLB = 32.0;                 // a hall's first rib, from the chamber's wall
	const BAYW = 96.0;
	const STARTY = -1500.0;
	const GOY = 1180.0;                 // so far down the way on, he is gone
	const BAYS = 8;
	const GATES = 6;
	const TAGIN = 100; const TAGWAY = 150; const TAGGATE = 121; const TAGBACK = 131; const TAGFRONT = 132; const TAGON = 133; const TAGROOM = 140;
	const SETUP = 15; const BETWEEN = 12; const GLOWS = 6;                 // seconds
	const WAVES = 4;
	const ALIVE = 24; const MOSTIN = 40;                                   // at once; in a wave
	const WHOLE = 0.60; const LEAST = 4000.0; const UTMOST = 22000.0;
	const DOORV = 1.6;                  // a slab's speed: its sound is that long
	enum EAct { ARRIVED, WALKING, COUNTDOWN, FIGHT, WON, GONEON };

	bool live;
	int act, since, wave, endAt;
	bool easier;                        // the map he chose is the left one, the green
	double budget, danger; int world, high;
	double lit[16];                     // each bay's light: 0..7 the hall, 8..15 the way on
	int doorWant[9];                    // the slabs: 0..5 the gates, 6 behind him, 7 before the chamber, 8 the way on; 1 open, 0 shut
	Sector doorSec[9]; int doorAt[9];
	bool gateOn[6]; double gateGlow[6];
	Actor gateRing[6], wayRing, backRing; RSQAS_CardLight gateLamp[6], wayLamp;
	double wayGlow;
	Array<Actor> hallRing;
	Array<Sector> glowSec; Array<int> glowBay;      // bay, or -1 the chamber
	bool gitd;
	Array<Actor> digits; int shownN; bool shownW;
	// who is still to come, and who is here
	Array<String> comeName; Array<int> comeOwn;
	Array<Actor> foes; Array<int> bornAt;
	int lastSent, gateTurn, misses, stirred, lastHere;
	// what comes down
	Array<String> dropName; Array<int> dropAt; int spotTurn;
	Array<Actor> beamA; Array<int> beamT, beamK;    // the columns of light, three pieces each
	Array<Actor> fall; Array<int> fallT;

	override void OnRegister() { SetOrder(30001); }        // after RSQ Glow In The Dark, whose glow the halls and the chamber write over (halls.zs)

	static clearscope bool Here() { return level.MapName ~== MAP; }

	// is he ambushed on his way to the map he has just chosen?
	static bool Due(RSQAS_Run r)
	{
		if (!r || !r.valid || r.row < 1 || r.amb || !LevelInfo.MapExists(MAP)) return false;
		let cv = CVar.FindCVar("rsqas_ambush");
		int one = cv ? cv.GetInt() : 0;
		return one > 0 && Random[rsqasambush](1, one) == 1;
	}

	RSQAS_Run Mine()
	{
		let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
		return h && h.run && h.run.valid ? h.run : null;
	}
	static Service Named(Name n)
	{
		let it = ServiceIterator.Find(n);
		Service s;
		while (s = it.Next()) if (s.GetClassName() == n) return s;
		return null;
	}
	static Vector2 Toward(double deg, double far) { return (cos(deg), sin(deg)) * far; }
	static double GateDeg(int g) { static const int D[] = { 0, 45, 135, 180, 225, 315 }; return D[clamp(g, 0, 5)]; }
	static TextureID Pic(String n) { return TexMan.CheckForTexture("graphics/rsqas/" .. n .. ".png", TexMan.Type_Any); }

	// ---- THE MAP BEGINS
	override void WorldLoaded(WorldEvent e)
	{
		want = false; placed = false;
		if (e.IsSaveGame) return;
		live = Here();
		if (!live) return;
		act = ARRIVED; since = 0; wave = 0; endAt = 0; shownN = -1; lastSent = 0; gateTurn = 0; misses = 0; stirred = 0; lastHere = 0; spotTurn = 0; wayGlow = 0;
		comeName.Clear(); comeOwn.Clear(); foes.Clear(); bornAt.Clear(); dropName.Clear(); dropAt.Clear(); fall.Clear(); fallT.Clear();
		for (int i = 0; i < 16; i++) lit[i] = i < BAYS ? 1 : 0;
		for (int i = 0; i < 9; i++) { doorWant[i] = i == 6 ? 1 : 0; doorAt[i] = 0; }
		for (int i = 0; i < GATES; i++) { gateOn[i] = false; gateGlow[i] = 0; }
	}
	// a saved game comes back (handler.zs RSQAS_Loaded): what is only drawn is never in a save
	void Again() { if (live && Here() && since) { TakeAway(); Lay(); } }

	Sector Tagged(int tag) { let it = level.CreateSectorTagIterator(tag); int n = it.Next(); if (n < 0) return null; return level.Sectors[n]; }

	void Lay()
	{
		for (int i = 0; i < GATES; i++) { if (gateRing[i]) gateRing[i].Destroy(); if (gateLamp[i]) gateLamp[i].Destroy(); }
		for (int i = 0; i < hallRing.Size(); i++) if (hallRing[i]) hallRing[i].Destroy();
		for (int i = 0; i < digits.Size(); i++) if (digits[i]) digits[i].Destroy();
		for (int i = 0; i < beamA.Size(); i++) if (beamA[i]) beamA[i].Destroy();
		if (wayRing) wayRing.Destroy();
		if (wayLamp) wayLamp.Destroy();
		hallRing.Clear(); digits.Clear(); beamA.Clear(); beamT.Clear(); beamK.Clear(); glowSec.Clear(); glowBay.Clear();
		shownN = -1;
		let gd = Named('RSQGD_Service');
		gitd = gd && gd.GetInt("enabled") == 1;
		// the sectors
		for (int i = 0; i < 9; i++) doorSec[i] = Tagged(i < GATES ? TAGGATE + i : i == 6 ? TAGBACK : i == 7 ? TAGFRONT : TAGON);
		for (int b = 0; b < 16; b++) Gather(b < BAYS ? TAGIN + b : TAGWAY + b - BAYS, b);
		Gather(TAGROOM, -1);
		for (int g = 0; g < GATES; g++) Gather(TAGGATE + g, -1);
		// the way on is painted red: green for the easier map
		if (easier) for (int b = BAYS; b < 16; b++) Repaint(TAGWAY + b - BAYS);
		// the halls' frames of light (halls.zs), one a rib
		TextureID picRed = Pic("hall/RQHRR"), picWay = Pic(easier ? "hall/RQHGR" : "hall/RQHRR");
		for (int b = 0; b < 16; b++)
		{
			double d = HALLB + BAYW * (b % BAYS), y = b < BAYS ? -RIM - d - 11 : RIM + d - 1;
			hallRing.Push(Frame(picRed, picWay, b >= BAYS, (0, y), 270, 1.0 / 3, 1.0 / 3));
		}
		// a frame round each gate, and round the way on: the picture's opening is 500 dots by 418
		for (int g = 0; g < GATES; g++)
		{
			double a = GateDeg(g);
			gateRing[g] = Frame(picRed, picWay, false, Toward(a, RIM - 1.5), a + 180, 192.0 / 500, 124.0 / 418);
			gateLamp[g] = Lamp(Toward(a, RIM - 46), Color(255, 44, 24));
		}
		wayRing = Frame(picRed, picWay, true, (0, RIM - 1.5), 270, 192.0 / 500, 144.0 / 418);
		wayLamp = Lamp((0, RIM - 46), easier ? Color(40, 255, 90) : Color(255, 60, 24));
		// the way on ends in the dark, as the break room's halls do (handler.zs Darken)
		TextureID black = TexMan.CheckForTexture("RQAC10", TexMan.Type_Any);
		if (black.IsValid()) for (double y = GOY - 60; y < RIM + 790; y += 40)
		{
			let s = Actor.Spawn("RSQAS_AmbushDark", (-96, y, 174), NO_REPLACE);
			if (s) { s.angle = 270; s.picnum = black; s.scale = (3.0, 11.0); hallRing.Push(s); }
		}
		// THE NUMBER: two figures on each side of the box over the middle, and over each opening
		for (int f = 0; f < 4; f++) Figures2(Toward(f * 90, 64.6), f * 90, 345, 1.15);
		for (int f = 0; f < 8; f++) Figures2(Toward(f * 45, RIM - 1.2), f * 45 + 180, 216, 0.6);
		// where things come down
		for (int i = 0; i < SPOTS; i++)
		{
			let s = Actor.Spawn("RSQAS_HoloFlat", (SpotAt(i), 0.8), NO_REPLACE);
			if (s) { s.picnum = Pic("RQMR0"); s.scale = (0.22, 0.22); s.alpha = 0.5; hallRing.Push(s); }
		}
		Light(true);
	}
	void Gather(int tag, int bay)
	{
		let it = level.CreateSectorTagIterator(tag);
		for (int n = it.Next(); n >= 0; n = it.Next()) { glowSec.Push(level.Sectors[n]); glowBay.Push(bay); }
	}
	Actor Frame(TextureID picRed, TextureID picWay, bool ofWay, Vector2 p, double facing, double sx, double sy)
	{
		let a = Actor.Spawn("RSQAS_HallRing", (p, 0), NO_REPLACE);
		if (a) { a.angle = facing; a.picnum = ofWay ? picWay : picRed; a.scale = (sx, sy); a.alpha = 0; a.bInvisible = true; }
		return a;
	}
	RSQAS_CardLight Lamp(Vector2 p, Color c)
	{
		let l = RSQAS_CardLight(Actor.Spawn("RSQAS_CardLight", (p, 74), NO_REPLACE));
		if (l) { l.args[0] = c.r; l.args[1] = c.g; l.args[2] = c.b; l.args[3] = 0; }
		return l;
	}
	// every RQXHR.. of the red hall in this part of the map becomes the green hall's
	static TextureID Greener(TextureID t)
	{
		if (!t.IsValid()) return t;
		String n = TexMan.GetName(t); n = n.MakeUpper();
		if (n.Left(5) != "RQXHR") return t;
		TextureID g = TexMan.CheckForTexture("RQXHG" .. n.Mid(5), TexMan.Type_Any);
		return g.IsValid() ? g : t;
	}
	void Repaint(int tag)
	{
		let it = level.CreateSectorTagIterator(tag);
		for (int n = it.Next(); n >= 0; n = it.Next())
		{
			Sector s = level.Sectors[n];
			for (int k = 0; k < 2; k++) { TextureID o = s.GetTexture(k), g = Greener(o); if (g != o) s.SetTexture(k, g); }
			for (int i = 0; i < s.lines.Size(); i++)
				for (int k = 0; k < 2; k++)
				{
					Side sd = s.lines[i].sidedef[k];
					if (!sd) continue;
					for (int w = 0; w < 3; w++) { TextureID o = sd.GetTexture(w), g = Greener(o); if (g != o) sd.SetTexture(w, g); }
				}
		}
	}

	// ---- THE NUMBER
	void Figures2(Vector2 p, double facing, double top, double k)
	{
		Vector2 along = (cos(facing + 90), sin(facing + 90));          // to the reader's right
		double w = 40 * k, gap = 5 * k;
		for (int i = 0; i < 2; i++)
		{
			let g = Actor.Spawn("RSQAS_CardGlyph", (p + along * (i ? gap * 0.5 : -w - gap * 0.5), top), NO_REPLACE);
			if (g) { g.angle = facing; g.scale = (k, k); g.bInvisible = true; }
			digits.Push(g);
		}
	}
	// n under 0: none
	void Say(int n, bool white)
	{
		n = min(n, 99);
		if (n == shownN && white == shownW) return;
		shownN = n; shownW = white;
		String font = white ? "ambush/RQAM7" : "RQC7";
		TextureID tens, ones;
		if (n >= 0) { tens = Pic(font .. (n / 10)); ones = Pic(font .. (n % 10)); }
		for (int i = 0; i < digits.Size(); i++)
		{
			if (!digits[i]) continue;
			digits[i].bInvisible = n < 0;
			if (n >= 0) digits[i].picnum = (i & 1) ? ones : tens;
		}
	}

	// ---- THE LIGHT, every tic: each bay goes toward what it should be, slowly; the glow at the walls' feet and tops goes with it
	double LitWant(int b)
	{
		if (b >= BAYS) return act >= WON && level.maptime > since + 20 + (b - BAYS) * 7 ? max(0.0, 1.0 - (b - BAYS) / 6.5) ** 1.25 : 0;
		if (act != ARRIVED) return act == WALKING ? 0.9 : 0.35;
		if (level.maptime < 30 + b * 9) return 1;                       // out from the far end, toward him
		return b < 6 ? 0 : b == 6 ? 0.12 : 0.35;
	}
	void Light(bool all = false)
	{
		bool moved[16];
		for (int b = 0; b < 16; b++)
		{
			double go = LitWant(b);
			moved[b] = all || abs(go - lit[b]) > 0.001;
			lit[b] += clamp(go - lit[b], -0.05, 0.035);
			let a = b < hallRing.Size() ? hallRing[b] : null;
			if (a) { a.alpha = lit[b] * (0.80 + 0.20 * sin(level.maptime * (360.0 / 105) - (b % BAYS) * 52)); a.bInvisible = lit[b] < 0.01; }
		}
		for (int i = 0; i < glowSec.Size(); i++)
		{
			Sector s = glowSec[i];
			int b = glowBay[i];
			if (b >= 0 && moved[b]) s.SetLightLevel(int(224 * lit[b]));
			if (!gitd && !all && (b < 0 || !moved[b])) continue;
			double w = b < 0 ? 0.45 : lit[b];
			bool green = b >= BAYS && easier;
			s.SetGlowColor(Sector.floor, RSQAS_Halls.Shade(green ? 0x90FF18 : b < 0 ? 0xFF2008 : 0xFF7010, w * 0.55)); s.SetGlowHeight(Sector.floor, 44);
			s.SetGlowColor(Sector.ceiling, RSQAS_Halls.Shade(green ? 0x10FF60 : 0xFF2008, b < 0 ? 0 : w * 0.6)); s.SetGlowHeight(Sector.ceiling, 40);
		}
		// the gates: faint, glowing as the wave they are for comes near, alight while it comes; dark when all is over
		for (int g = 0; g < GATES; g++)
		{
			double go = act >= WON ? 0 : act == FIGHT && gateOn[g] ? 0.9 : act == COUNTDOWN && gateOn[g] && endAt - level.maptime < GLOWS * 35 ? 0.66 + 0.30 * sin(level.maptime * (360.0 / 52)) : 0.10;
			gateGlow[g] += clamp(go - gateGlow[g], -0.03, 0.04);
			if (gateRing[g]) { gateRing[g].alpha = gateGlow[g]; gateRing[g].bInvisible = gateGlow[g] < 0.01; }
			if (gateLamp[g]) gateLamp[g].args[3] = gateGlow[g] > 0.15 ? int(150 * gateGlow[g]) : 0;
		}
		wayGlow += clamp((act >= WON ? 0.95 : 0) - wayGlow, -0.03, 0.02);
		if (wayRing) { wayRing.alpha = wayGlow; wayRing.bInvisible = wayGlow < 0.01; }
		if (wayLamp) wayLamp.args[3] = int(190 * wayGlow);
	}

	// ARENA-1, ARENA-X1 (code read 2026-12-24): the two slabs behind him shut when everybody is well past them, and open again for whoever is on the
	// wrong side (the red remote, a pad, a step back, a respawn): the one before the chamber shut once and never opened again. From the chamber the
	// shut one lets him to y -684 only, so leaning on it opens nothing
	void Behind(int d, double past, double back)
	{
		int n = 0, through = 0;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo || players[i].mo.health <= 0) continue;
			double y = players[i].mo.pos.y;
			if (y < back) { doorWant[d] = 1; return; }
			n++;
			if (y > past) through++;
		}
		if (n && through == n) doorWant[d] = 0;
	}

	// ---- THE SLABS: they sink into the floor to open. One that could not start (a mover still on it) is asked again
	void Doors()
	{
		bool heard = false;
		for (int i = 0; i < 9; i++)
		{
			Sector s = doorSec[i];
			if (!s || level.maptime < doorAt[i]) continue;
			double z = s.floorplane.ZatPoint(s.centerspot);
			bool open = z < 0.5;
			if (open == (doorWant[i] == 1) && (open || z > 120)) continue;
			doorAt[i] = level.maptime + 100;
			// ARENA-1, ARENA-X5 (code read 2026-12-24): one that something solid holds up half way keeps its mover for ever, and would never open: Floor_Stop first
			if (doorWant[i]) level.ExecuteSpecial(275, null, null, false, i < GATES ? TAGGATE + i : i == 6 ? TAGBACK : i == 7 ? TAGFRONT : TAGON);
			if (level.CreateFloor(s, doorWant[i] ? Floor.floorLowerToLowest : Floor.floorRaiseToLowestCeiling, null, DOORV)) heard = true;
		}
		if (heard) S_StartSound("rsqas/arena_gate", CHAN_AUTO, 0, 0.9);         // (one sound, however many of them move)
	}

	// ---- HOW HARD, AND WHO
	static int HealthOf(String nm)
	{
		class<Actor> c = nm;
		if (!c) return 0;
		class<Actor> q = Actor.GetReplacement(c);
		class<RandomSpawner> lots = (class<RandomSpawner>)(q);
		if (q && !lots && GetDefaultByType(q).bIsMonster) c = q;
		return GetDefaultByType(c).health;
	}
	void Reckon()
	{
		let run = Mine();
		String m = run ? run.Current() : "";
		easier = run && run.row > 0 && run.col == run.path[run.row - 1];
		double hp = 0;
		if (m != "")
		{
			let d = RSQAS_MapData.Read(m, RSQAS_RoomArt.SkillBit(), true);
			hp = d.monsters ? d.health : d.tnum.Size() * 30;            // (another game's monsters: a guess by its size, as the route's own order)
			for (int i = 0; i < d.tnum.Size(); i++)
				if (d.tnum[i] == 16 || d.tnum[i] == 7) hp -= HealthOf(RSQAS_MapData.MonsterOf(d.tnum[i]));
			hp = max(0, hp);
			let li = LevelInfo.FindLevelInfo(m);                         // the song of the map he chose; his radio, if it is on, is put over it (radio.zs)
			if (li && li.Music != "") S_ChangeMusic(li.Music, li.musicorder, true);
		}
		let on = CVar.FindCVar("rsq_mon_bdtier"), wt = CVar.FindCVar("rsq_mon_worldtier");
		world = wt && !(on && !on.GetBool()) ? clamp(wt.GetInt(), 1, 13) : 1;
		danger = clamp(hp / 20000, 0, 1);
		double tough = 1 + 1.5 * (min(world, 10) - 1) / 9.0;             // RSQ Monsters' own rise of health up the tiers (RS_BDTier.zs HPCurve)
		budget = clamp(hp * WHOLE * tough, LEAST * tough, UTMOST);
		high = clamp(max(5, world + 3) + int(danger * 2.99), 5, 11);     // Black and White are bosses' colors
		Console.Printf("RSQAS ambush: on the way to %s: %d health in it without its bosses, World Tier %d: %d health to fight, tiers to %d", m, int(hp), world, int(budget), high);
	}

	// one wave's enemies, drawn until its part of the health is spent
	void Muster(int w)
	{
		static const double PART[] = { 0.20, 0.25, 0.25, 0.30 };
		static const String OWN[] = { "ZombieMan", "ShotgunGuy", "ChaingunGuy", "DoomImp", "Demon", "Spectre", "HellKnight", "Cacodemon", "Revenant", "BaronOfHell", "Fatso", "Arachnotron", "PainElemental", "Archvile" };
		static const int OWNFROM[] = { 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 3, 3 };
		// XMVE's, by class name (design/tiering/data/bd_xmve_ladders.csv): none that is a boss of its own
		static const String XM[] = { "PlasmaZombie", "MinigunGuy", "RocketGuy", "SuperShotgunZombie", "Major", "ZSpecOps", "NetherDarkImp", "VoidDarkImp", "NamiDarkImp",
			"HellTrooper", "BloodDemon", "VoidSpectre", "Incarnate", "ImpureElemental", "Draugr", "CyberKnight", "CGSpider", "SufferingElemental", "Daedabus", "BruiserDemon", "Cyberbaron", "TerminatorDemon" };
		static const int XMFROM[] = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3 };
		double tough = 1 + 1.5 * (min(world, 10) - 1) / 9.0;
		Array<String> nm; Array<double> cost; Array<int> kind;           // kind 0 a tier of RSQ Monsters, 1 XMVE's, 2 the game's own
		let ros = Named('RSQMN_RosterService');
		for (int i = 0; i < OWN.Size(); i++)
		{
			if (OWNFROM[i] > w || !ros) continue;
			int tier = clamp(high - Random[rsqasambush](0, 2) - (w == 0 ? 1 : 0), 4, 11);
			String c = ros.GetString("set.class", OWN[i], 3, tier);
			class<Actor> k = c;
			if (!k) continue;
			nm.Push(c); cost.Push(max(20, GetDefaultByType(k).health)); kind.Push(0);
		}
		int before = nm.Size();
		for (int i = 0; i < XM.Size(); i++)
		{
			class<Actor> k = XM[i];
			if (XMFROM[i] > w || !k || !GetDefaultByType(k).bIsMonster) continue;
			nm.Push(XM[i]); cost.Push(max(20, GetDefaultByType(k).health * tough)); kind.Push(1);
		}
		if (nm.Size() == before) for (int i = 0; i < OWN.Size(); i++)
		{
			if (OWNFROM[i] > w) continue;
			nm.Push(OWN[i]); cost.Push(max(20, HealthOf(OWN[i]) * tough)); kind.Push(2);
		}
		if (nm.Size() == 0) return;
		double left = budget * PART[clamp(w, 0, 3)], each = left / (7 + 3 * w + int(6 * danger));
		int viles = 0;
		while (left > 0 && comeName.Size() < MOSTIN)
		{
			// ten draws: one of the right side of the mix whose health is about what is wanted; else the nearest of the ten
			bool tiers = before > 0 && Random[rsqasambush](0, 99) < 55;
			int best = -1; double off = 1e9;
			for (int n = 0; n < 10; n++)
			{
				int i = tiers || before == nm.Size() ? Random[rsqasambush](0, before - 1) : Random[rsqasambush](before, nm.Size() - 1);
				if (viles > 0 && IsVile(nm[i])) continue;
				double o = cost[i] > each * 2.6 ? cost[i] / each : cost[i] < each * 0.35 ? each / max(1, cost[i]) : 1;
				if (cost[i] > left * 1.5 && comeName.Size() > 3) o += 5;
				if (o < off) { off = o; best = i; }
			}
			if (best < 0) best = 0;
			if (IsVile(nm[best])) viles++;
			comeName.Push(nm[best]); comeOwn.Push(kind[best] == 2 ? 1 : 0);
			left -= cost[best];
		}
		// the small ones first, the rest as they were drawn
		for (int i = comeName.Size() - 1; i > 0; i--)
		{
			int j = Random[rsqasambush](max(0, i - 6), i);
			String t = comeName[i]; comeName[i] = comeName[j]; comeName[j] = t;
			int o = comeOwn[i]; comeOwn[i] = comeOwn[j]; comeOwn[j] = o;
		}
		Console.Printf("RSQAS ambush: wave %d: %d come, for %d health", w + 1, comeName.Size(), int(budget * PART[clamp(w, 0, 3)]));
	}
	static bool IsVile(String n) { n = n.MakeLower(); return n.IndexOf("vile") >= 0 || n.IndexOf("arch") >= 0; }

	// ---- THE COUNTDOWN TO A WAVE
	void Count(int secs)
	{
		act = COUNTDOWN; since = level.maptime; endAt = level.maptime + secs * 35;
		static const int HOW[] = { 2, 3, 4, 6 };
		for (int g = 0; g < GATES; g++) gateOn[g] = false;
		for (int n = 0; n < HOW[clamp(wave, 0, 3)]; n++)
		{
			int g = Random[rsqasambush](0, GATES - 1);
			for (int k = 0; k < GATES && gateOn[g]; k++) g = (g + 1) % GATES;
			gateOn[g] = true;
		}
		comeName.Clear(); comeOwn.Clear();
		Muster(wave);
		Supply();
	}

	// ---- WHAT COMES DOWN
	const SPOTS = 11;
	static Vector2 SpotAt(int i)
	{
		static const int DEG[] = { 90, 240, 306, 120, 18, 300, 234, 60, 162, 270, 90 };
		static const int FAR[] = { 180, 400, 180, 400, 180, 400, 180, 400, 180, 400, 400 };
		i = i % SPOTS;
		return Toward(DEG[i], FAR[i]);
	}
	void Order(String c) { class<Actor> k = c; if (!k) return; dropName.Push(c); dropAt.Push(level.maptime + 20 + dropName.Size() * 14); }
	void Supply()
	{
		if (wave == 0)      { Order("RSQGA_SentryGun"); Order("RSQGA_Shield"); Order("RSQGA_HeadMissile"); Order("RSQGA_Mine"); Order("RSQGA_Mine"); }
		else if (wave == 1) { Order("RSQGA_HeadFlame"); Order("RSQGA_Shield"); Order("RSQGA_Mine"); }
		else if (wave == 2)                                              // half time
		{
			Order("RSQGA_SentryGun"); Order("RSQGA_HeadShock");
			for (int i = 0; i < 3; i++) Order("Medikit");
			Order("ClipBox"); Order("ShellBox"); Order("RocketBox"); Order("CellPack");
		}
		else                { Order("RSQGA_SentryGun"); Order("RSQGA_HeadGun"); Order("RSQGA_Shield"); Order("RSQGA_Mine"); Order("RSQGA_Mine"); }
	}
	void Drops()
	{
		while (dropAt.Size() && level.maptime >= dropAt[0])
		{
			class<Actor> k = dropName[0];
			dropName.Delete(0); dropAt.Delete(0);
			Vector2 p = SpotAt(spotTurn++);
			let a = Actor.Spawn(k, (p, 430), ALLOW_REPLACE);
			if (a) { a.vel = (0, 0, -4); fall.Push(a); fallT.Push(level.maptime); }
			for (int i = 0; i < 3; i++) { beamA.Push(Actor.Spawn("RSQAS_Light", (p, i == 2 ? 0.9 : 0), NO_REPLACE)); beamT.Push(level.maptime); beamK.Push(i); }
		}
		// down: RSQ Visual Rewards' arrival beam, where it is loaded
		for (int i = fall.Size() - 1; i >= 0; i--)
		{
			let a = fall[i];
			if (a && a.pos.z > a.floorz + 1 && level.maptime - fallT[i] < 140) continue;
			let inv = Inventory(a);
			if (a && !(inv && inv.Owner))
			{
				a.A_StartSound("rsqas/claw_drop", CHAN_AUTO);
				let v = Named('RSQVR_Service');
				if (v) v.GetInt("beam", "v1", 0xFFF4E8, 1.0, a);
			}
			fall.Delete(i); fallT.Delete(i);
		}
		// the column of light it comes down in (stone.zs Column)
		for (int i = beamA.Size() - 1; i >= 0; i--)
		{
			let b = beamA[i];
			int t = level.maptime - beamT[i];
			if (!b || t > 110) { if (b) b.Destroy(); beamA.Delete(i); beamT.Delete(i); beamK.Delete(i); continue; }
			double much = min(clamp(t / 8.0, 0, 1), clamp((110 - t) / 40.0, 0, 1)), p = sin(t * 360.0 / 70), tall = 512;
			if (beamK[i] == 0) { b.sprite = Actor.GetSpriteIndex(String.Format("qlb%c", 65 + t % 16)); b.frame = 7; b.scale = (1.0 + 0.06 * p, 1); b.alpha = (0.75 + 0.15 * p) * much; }
			else if (beamK[i] == 1) { b.scale = (1.0 + 0.12 * p, tall / 64); b.alpha = (0.45 + 0.2 * p) * much; }
			else
			{
				double f = (t % 36) / 36.0;
				b.sprite = Actor.GetSpriteIndex('QLRG');
				b.scale = (0.15 + 1.1 * (1.0 - (1.0 - f) * (1.0 - f)), 1.0);
				b.alpha = 0.9 * (1.0 - f) ** 1.5 * min(1.0, f * 6.0) * much;
			}
		}
	}

	// ---- WHO IS HERE. Everything born here that counts as a kill, whoever made it: a draw of lots' pick, a tier's helpers, one raised again
	void Join(Actor a)
	{
		if (!live || !a || !a.bIsMonster || a.bFriendly || !a.bCountKill || a.health <= 0 || foes.Find(a) < foes.Size()) return;
		foes.Push(a); bornAt.Push(level.maptime);
		let sv = Named('RS_ScoreService');
		if (sv) sv.GetInt("census.add", "", 0, 0, a);                    // each pays in full, once (Score/zscript/rsscore/awards.zs)
	}
	override void WorldThingSpawned(WorldEvent e) { if (live) Join(e.Thing); }
	override void WorldThingRevived(WorldEvent e) { if (live) Join(e.Thing); }
	int Standing()
	{
		for (int i = foes.Size() - 1; i >= 0; i--) if (!foes[i] || foes[i].health <= 0 || foes[i].bFriendly) { foes.Delete(i); bornAt.Delete(i); }
		return foes.Size();
	}
	Actor Prey(Actor a)
	{
		Actor best = null; double near = 1e9;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo || players[i].mo.health <= 0) continue;
			double d = players[i].mo.Distance2D(a);
			if (d < near) { near = d; best = players[i].mo; }
		}
		return best;
	}

	void Send()
	{
		if (comeName.Size() == 0 || level.maptime % 6) return;
		if (Standing() >= ALIVE) return;
		for (int k = 0; k < GATES; k++)
		{
			gateTurn = (gateTurn + 1) % GATES;
			if (!gateOn[gateTurn] || !doorSec[gateTurn] || doorSec[gateTurn].floorplane.ZatPoint(doorSec[gateTurn].centerspot) > 1) continue;
			double deg = GateDeg(gateTurn);
			Vector2 p = Toward(deg, RIM + 126);
			bool taken = false;
			for (int i = 0; i < foes.Size() && !taken; i++) taken = foes[i] && (foes[i].pos.xy - p).Length() < 66 + foes[i].radius;
			if (taken) continue;
			class<Actor> c = comeName[0];
			let a = c ? Actor.Spawn(c, (p, 0), comeOwn[0] ? ALLOW_REPLACE : NO_REPLACE) : null;
			if (a && a.bIsMonster && !a.TestMobjLocation())
			{
				a.ClearCounters(); a.Destroy(); a = null;
				if (++misses < 12) return;                              // (something stands there; one that fits nowhere is let go)
			}
			misses = 0;
			comeName.Delete(0); comeOwn.Delete(0);
			lastSent = level.maptime;
			if (a) a.angle = deg + 180;                                     // (its birth is heard a tic later: Join)
			return;
		}
	}

	// once a second: nobody sleeps, nobody stays behind in a gate, and nobody is left where he cannot be got at
	void Stir()
	{
		if (level.maptime % 35) return;
		int now = level.maptime, n = Standing();
		if (n != lastHere) { lastHere = n; stirred = now; }
		if (n == 0) return;
		for (int i = 0; i < MAXPLAYERS; i++) if (playeringame[i] && players[i].mo && players[i].mo.health > 0) players[i].mo.SoundAlert(players[i].mo);
		int still = now - max(stirred, lastSent);
		for (int i = foes.Size() - 1; i >= 0; i--)
		{
			let a = foes[i];
			if (!a) continue;
			int age = now - bornAt[i];
			if (!a.target && age > 70)
			{
				a.target = Prey(a);
				if (a.target && a.SeeState && a.SpawnState && a.InStateSequence(a.CurState, a.SpawnState)) a.SetState(a.SeeState);
			}
			double far = a.pos.xy.Length();
			if (still > 35 * 240) { a.ClearCounters(); a.Destroy(); }                        // four minutes and nobody has fallen: this one cannot
			// ARENA-1 (code read 2026-12-24): one that has followed him into the hall while its slab is open is left there
			else if ((far > RIM + 4 && age > 35 * 12 && !(doorWant[7] && a.pos.y < -RIM)) || (still > 35 * 75 && still % (35 * 20) < 35)) Out2(a);
		}
	}
	// to the mouth of a gate, if there is room
	void Out2(Actor a)
	{
		Vector3 was = a.pos;
		for (int k = 0; k < GATES; k++)
		{
			a.SetOrigin((Toward(GateDeg((k + foes.Find(a) + level.maptime / 35) % GATES), RIM - 24 - a.radius), 0), false);
			if (a.TestMobjLocation()) { a.vel = (0, 0, 0); return; }
		}
		a.SetOrigin(was, false);
	}

	// ---- IT IS OVER
	void Finish()
	{
		act = WON; since = level.maptime;
		for (int g = 0; g < GATES; g++) { gateOn[g] = false; doorWant[g] = 1; }
		doorWant[7] = 1; doorWant[8] = 1;                               // ARENA-1 (code read 2026-12-24): the way back into the hall too, for whoever is still in it
		Say(-1, true);
		S_StartSound("rsqas/arena_bell", CHAN_AUTO, 0, 0.8);
		let sv = Named('RS_ScoreService');
		if (sv) for (int i = 0; i < MAXPLAYERS; i++) if (playeringame[i] && players[i].mo) sv.GetInt("gold.add", "ambush", 150 + 10 * world, 0, players[i].mo);
		Console.Printf("RSQAS ambush: over, %d killed in %d s, %d gold", level.killed_monsters, level.maptime / 35, 150 + 10 * world);
	}
	// on to the map he had chosen. The gadgets still lying here go with him; what was killed here counts on the route, the map itself does not
	void Onward()
	{
		if (act == GONEON) return;
		act = GONEON;
		let gs = Named('RSQGA_Service');
		if (gs)
		{
			let it = ThinkerIterator.Create("Weapon");
			Weapon w;
			while (w = Weapon(it.Next()))
			{
				String c = w.GetClassName();
				if (w.Owner || !w.bSpecial || !(c.Left(6) ~== "RSQGA_")) continue;
				Actor who = Prey(w);
				if (who) gs.GetInt("give", c, 1, 0, who);
			}
		}
		let run = Mine();
		if (!run) { level.ExitLevel(0, false); return; }
		run.amb = 2;
		run.tKills += level.killed_monsters; run.tTics += level.maptime;
		run.Save();
		String m = run.Current();
		// ROUTE-X7 (code read 2026-12-24): a save made here and loaded without the pack of the map he chose. The engine drops to the console on a map that is
		// not there, so: back to the room. The card keeps that map as the one being played and the hallway as behind him, and the room offers it again
		if (!LevelInfo.MapExists(m))
		{
			Console.Printf("RSQAS ambush: %s is not loaded: back to the room", m);
			m = RSQAS_Handler.RoomFor(level.cluster);
			if (!LevelInfo.MapExists(m)) return;
		}
		Console.Printf("RSQAS ambush: on to %s", m);
		// (nothing he carries is taken from him here, Pistol Start or not: that was done on the way in, and the gadgets are his)
		level.ChangeLevel(m, 0, CHANGELEVEL_NOINTERMISSION);
	}

	// ---- WARNING: the stage card's pieces, across the hall ahead of him
	void Words(String s, int hold)
	{
		TakeAway();
		double y = STARTY + 72;
		for (int i = 0; i < MAXPLAYERS; i++) if (playeringame[i] && players[i].mo) { y = players[i].mo.pos.y; break; }
		fit = 0.8; faceAngle = 270; right = (1, 0); origin = (0, clamp(y + 170, STARTY + 120, -RIM - 40)); eyeZ = 50;
		block = Pic("RQAW127"); tapeSpan = 0;
		Tape(52, "WARNING   ", -1);
		Line(s, "G", 0.72, 30);
		Tape(-6, "WARNING   ", 1);
		RunTapes();
		placed = true; holdLeft = hold;
	}

	override void WorldTick()
	{
		if (!live || act == GONEON) return;
		int t = level.maptime;
		if (act == ARRIVED && !since) { since = 1; Reckon(); Lay(); }
		Super.WorldTick();                                              // the words type themselves in, stand, and are taken away
		// ARENA-1 (code read 2026-12-24): both slabs behind him are judged every tic, not once (never on top of someone who has turned back)
		if (t >= 84) Behind(6, STARTY + 20, STARTY - 8);
		if (act == COUNTDOWN || act == FIGHT) Behind(7, -RIM + 44, -RIM - 8);
		else if (act == WON) doorWant[7] = 1;                           // (a save made before this, won with somebody shut in the hall)
		if (act == ARRIVED)
		{
			if (t == 104) Words("WARNING", 98);
			if (t >= 226) { act = WALKING; since = t; doorWant[7] = 1; }
		}
		else if (act == WALKING)
		{
			// all of them in the chamber: it shuts behind them
			int n = 0, inside = 0;
			for (int i = 0; i < MAXPLAYERS; i++)
			{
				if (!playeringame[i] || !players[i].mo || players[i].mo.health <= 0) continue;
				n++;
				if (players[i].mo.pos.y > -RIM + 44) inside++;
			}
			if (n && inside == n) { doorWant[7] = 0; Count(SETUP); }
		}
		else if (act == COUNTDOWN)
		{
			Say(max(0, (endAt - t + 34) / 35), true);
			if (t >= endAt)
			{
				act = FIGHT; since = t; lastSent = t; stirred = t; lastHere = 0;
				for (int g = 0; g < GATES; g++) if (gateOn[g]) doorWant[g] = 1;
				S_StartSound("rsqas/bell", CHAN_AUTO, 0, 0.8);
			}
		}
		else if (act == FIGHT)
		{
			Send(); Stir();
			int n = Standing();
			Say(comeName.Size() + n, false);
			if (n == 0 && comeName.Size() == 0 && t > lastSent + 35)
			{
				wave++;
				if (wave >= WAVES) Finish();
				else { for (int g = 0; g < GATES; g++) doorWant[g] = 0; Count(BETWEEN); }
			}
		}
		else if (act == WON)
		{
			for (int i = 0; i < MAXPLAYERS; i++)
				if (playeringame[i] && players[i].mo && players[i].mo.health > 0 && players[i].mo.pos.y > GOY) { Onward(); return; }
		}
		Doors(); Drops(); Light();
	}
}
