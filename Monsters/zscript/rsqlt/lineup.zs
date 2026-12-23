// RSQ Monsters: THE TIER LOOKS LINEUP (owner 2026-12-15 11:42: show the new effects off; screenshots on his own PC).
//
// One monster in all thirteen colours, in a row in front of you, all facing back the way you look, standing still (dormant, no pain frames),
// so you can walk round them and take your own screenshots. Then play the looks on the whole row on demand.
//
//   netevent rsqlt_lineup        the row: the monster in Test and Debug > Lineup Monster (rsqlt_lineup_mon), Common to
//                                White, left to right. Replaces a row already standing.
//   netevent rsqlt_lineup_hit    a 1-damage shot from you into each one's chest: the hit burst, then its ring
//   netevent rsqlt_lineup_wipe   each one steps down one colour and back up: the Tier-up Wipe (Common has no step)
//   netevent rsqlt_lineup_view N stands you square in front of colour N (0 Common .. 12 White), framed for a screenshot;
//                                rsqlt_lineup_view N 1 hides the others while you look
//   netevent rsqlt_lineup_hurt   each one to 40% health: State Looks that follow health (Red's rage, Gray's cracks)
//   netevent rsqlt_lineup_clear  removes the row
//   rsqlt_lineup_class <name>    (a cvar) any monster by its class name instead of the Lineup Monster row, unreplaced
//
// The monster is asked for by Doom's name, so Brutal Doom and XMVE replace it as they do on a map; the first one
// spawned shows what that replacement became, and the other twelve are that same class (one random XMVE pick, not
// thirteen). Each is then set to its colour at once (RS_Retier.RequestKit, instant), as One Tier Up does.
// The painted art and the looks need the twelve RSQ_BDXMTiers packs; without them the row shows the tier tints.
// Play code from network events, so every machine does the same.

// the lineup's shot: no spark, no smoke, no sound, so the picture is the hit flash alone
class RSQLT_LineupPuff : Actor
{
	Default { +NOBLOCKMAP +NOGRAVITY +PUFFONACTORS +NOINTERACTION; RenderStyle "None"; }
	States { Spawn: TNT1 A 1; Stop; }
}

class RSQLT_LineupMark : Inventory
{
	int slot;
	Vector3 spot;    // where it stands
	double face;     // the way it faces (held every tic: some monsters' idle frames turn them)
	Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE }
}

// the row being put up: waits for the first spawn's replacement to show itself, then spawns the rest
class RSQLT_LineupJob : Thinker
{
	PlayerPawn who;
	Vector3 at[13];
	double face[13];
	Actor first;
	Actor made;             // the first monster spawned after the first spawn (WorldThingSpawned)
	class<Actor> cls;
	int wait, phase;

	override void Tick()
	{
		if (!who) { Destroy(); return; }
		if (phase == 0)
		{
			// the first spawn may be a spawner (Brutal Doom's, XMVE's random picks): the monster it made is the first one
			// spawned after it (RSQLT_Lineup.WorldThingSpawned), never one already on the map
			Actor got = null;
			if (first && first.bIsMonster && first.health > 0 && !(first is 'RandomSpawner')) got = first;
			else got = made;
			if (!got && ++wait < 12) return;
			if (!got) { Console.Printf("RSQ Monsters lineup: nothing spawned there. Try an open floor."); Destroy(); return; }
			cls = got.GetClass();
			RSQLT_Lineup.Take(got, 0, face[0]);
			for (int i = 1; i < 13; i++)
			{
				let mo = Actor.Spawn(cls, at[i], NO_REPLACE);
				if (!mo) continue;
				if (!mo.TestMobjLocation()) { mo.Destroy(); Console.Printf("RSQ Monsters lineup: no room for %s", RSQLT_Lineup.TIERNAME[i]); continue; }
				RSQLT_Lineup.Take(mo, i, face[i]);
			}
			Console.Printf("RSQ Monsters lineup: %s, Common to White", cls.GetClassName());
			phase = 1; wait = 0;
			return;
		}
		// a tic later every kit is on: set each to its colour at once
		if (++wait < 2) return;
		let ti = ThinkerIterator.Create('Actor');
		Actor a;
		while (a = Actor(ti.Next()))
		{
			let m = RSQLT_LineupMark(a.FindInventory('RSQLT_LineupMark'));
			if (m) RSQLT_Lineup.SetTier(a, m.slot + 1, true);
		}
		Destroy();
	}
}

class RSQLT_Lineup : EventHandler
{
	static const String TIERNAME[] = { "Common", "Green", "Blue", "Purple", "Cyan", "Brown", "Yellow", "FireBlu", "Gray",
		"Red", "Abyss", "Black", "White" };
	static const Name MONS[] = { 'Zombieman', 'ShotgunGuy', 'ChaingunGuy', 'DoomImp', 'Demon', 'Cacodemon', 'LostSoul',
		'PainElemental', 'HellKnight', 'BaronOfHell', 'Revenant', 'Fatso', 'Arachnotron', 'Cyberdemon', 'SpiderMastermind' };

	int wipeAt;            // the tic the wipe's step back up is due (0 none)
	bool standing;         // a row is up: only then does WorldTick look for it (no cost in normal play)
	RSQLT_LineupJob job;   // the row being put up

	// a birth, from RS_RetierHandler's one hook (work order item 5; monsters/RS_Retier.zs ONE BIRTH LISTENER)
	void MnSpawned(WorldEvent e)
	{
		if (!job || job.phase != 0 || job.made) return;
		let a = e.Thing;
		if (a && a != job.first && a.bIsMonster && !a.player) job.made = a;
	}

	static void Take(Actor mo, int slot, double face)
	{
		mo.angle = face;
		mo.bDORMANT = true;      // stands still: no walking, no attacks (RS_Diagnostics does the same)
		mo.bNOPAIN = true;       // keeps its pose when the hit plays
		mo.target = null;
		let m = RSQLT_LineupMark(mo.GiveInventoryType('RSQLT_LineupMark'));
		if (m) { m.slot = slot; m.spot = mo.pos; m.face = face; }
	}

	static void SetTier(Actor mo, int rung, bool instant)
	{
		RS_Retier.RequestKit(mo, rung, instant);
	}

	static void Each(out Array<Actor> row)
	{
		let ti = ThinkerIterator.Create('Actor');
		Actor a;
		while (a = Actor(ti.Next())) if (a.FindInventory('RSQLT_LineupMark') && a.health > 0) row.Push(a);
	}

	void Clear()
	{
		let ti = ThinkerIterator.Create('Actor');
		Actor a;
		while (a = Actor(ti.Next())) if (a.FindInventory('RSQLT_LineupMark')) a.Destroy();
		let tj = ThinkerIterator.Create('RSQLT_LineupJob', Thinker.STAT_DEFAULT);
		Thinker t;
		while (t = tj.Next()) t.Destroy();
		wipeAt = 0;
		standing = false;
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Player < 0 || e.Player >= MAXPLAYERS || !playeringame[e.Player]) return;
		let pmo = players[e.Player].mo;
		if (!pmo) return;
		if (e.Name ~== "rsqlt_lineup_clear") { Clear(); return; }
		if (e.Name ~== "rsqlt_lineup")
		{
			Clear();
			let cv = RSQMN_CvKeep.Find('rsqlt_lineup_mon');
			int k = cv ? clamp(cv.GetInt(), 0, MONS.Size() - 1) : 9;
			class<Actor> want = MONS[k];
			// rsqlt_lineup_class: any monster by its own class name (an XMVE kind, Brutal Doom's own Baron...), spawned as it
			// is, so every row of it is the same monster (for screenshots taken over several sittings)
			bool exact = false;
			let cc = RSQMN_CvKeep.Get('rsqlt_lineup_class', players[e.Player]);
			String cn = cc ? cc.GetString() : "";
			if (cn != "")
			{
				class<Actor> c = cn;
				if (c && GetDefaultByType(c).bIsMonster) { want = c; exact = true; }
				else Console.Printf("RSQ Monsters lineup: no monster class \"%s\"; using the Lineup Monster row", cn);
			}
			if (!want) return;
			let def = GetDefaultByType(want);
			double r = def ? def.radius : 24;
			double sp = max(r * 2 + 16, 48);
			double dist = max(224, 6 * sp + 64);
			Vector2 fwd = (cos(pmo.angle), sin(pmo.angle));
			Vector2 side = (fwd.y, -fwd.x);   // to the right of where you face
			job = new('RSQLT_LineupJob');
			standing = true;
			job.who = pmo;
			for (int i = 0; i < 13; i++)
			{
				Vector2 p = pmo.pos.xy + fwd * dist + side * ((i - 6) * sp);
				job.at[i] = (p, 0);
				job.at[i].z = level.PointInSector(p).floorplane.ZatPoint(p);
				job.face[i] = pmo.angle + 180;   // all facing back the way you look: a straight lineup, not a fan
			}
			job.first = Actor.Spawn(want, job.at[0], exact ? NO_REPLACE : ALLOW_REPLACE);
			if (job.first && !(job.first is 'RandomSpawner')) job.first.angle = job.face[0];
			return;
		}
		// performance (2026-12-15, TestRig/proftool on Concern E1M2's arena: 72 us an event, ~7 events a tic, 0.6 ms/tic): every
		// mod's network event comes here, and Each walks every actor in the map. Everything below acts only on an
		// "rsqlt_lineup..." name (the message too), so any other event leaves before the walk: the same behaviour.
		if (!(e.Name.Left(12) ~== "rsqlt_lineup")) return;
		Array<Actor> row;
		Each(row);
		if (!row.Size()) { Console.Printf("RSQ Monsters lineup: no row standing (netevent rsqlt_lineup)"); return; }
		if (e.Name ~== "rsqlt_lineup_hit")
		{
			for (int i = 0; i < row.Size(); i++)
			{
				let mo = row[i];
				// a dormant monster takes no damage: awake for the one shot, dormant again at once
				mo.bDORMANT = false;
				bool nb = mo.bNOBLOOD;
				mo.bNOBLOOD = true;       // no blood spray over the picture
				double h = mo.pos.z + mo.height * 0.6;
				double ang = pmo.AngleTo(mo);
				double pit = -atan2(h - (pmo.pos.z + pmo.player.viewheight), pmo.Distance2D(mo));
				pmo.LineAttack(ang, pmo.Distance3D(mo) + 64, pit, 1, 'None', 'RSQLT_LineupPuff', LAF_NORANDOMPUFFZ);
				mo.bNOBLOOD = nb;
				mo.bDORMANT = true;
				mo.target = null;
			}
		}
		else if (e.Name ~== "rsqlt_lineup_wipe")
		{
			for (int i = 0; i < row.Size(); i++)
			{
				let m = RSQLT_LineupMark(row[i].FindInventory('RSQLT_LineupMark'));
				if (m && m.slot > 0) SetTier(row[i], m.slot, true);   // one colour down, at once
			}
			wipeAt = level.maptime + 2;                                     // and back up, the way a tier-up plays
		}
		else if (e.Name ~== "rsqlt_lineup_view")
		{
			// stand you square in front of colour N (0 Common .. 12 White), far enough back that it fills the view
			// a second number 1: the others step out of the picture (hidden) until the next view or Remove Lineup
			for (int i = 0; i < row.Size(); i++)
			{
				let o = row[i];
				let om = RSQLT_LineupMark(o.FindInventory('RSQLT_LineupMark'));
				o.bINVISIBLE = e.Args[1] == 1 && om && om.slot != e.Args[0];
			}
			for (int i = 0; i < row.Size(); i++)
			{
				let mo = row[i];
				let m = RSQLT_LineupMark(mo.FindInventory('RSQLT_LineupMark'));
				if (!m || m.slot != e.Args[0]) continue;
				// its size: the largest of its class and the classes it comes from (Brutal Doom gives some, its Cyberdemon and
				// Mancubus, a small box; Doom's own Cyberdemon and Mancubus behind them have the real one)
				double r = mo.radius, h = mo.height;
				for (class<Actor> c = mo.GetClass(); c && c != 'Actor'; c = (class<Actor>)(c.GetParentClass()))
				{
					let d = GetDefaultByType(c);
					r = max(r, d.radius); h = max(h, d.height);
				}
				double back = max(h, r * 2.2) * 2.9 + r;
				mo.angle = m.face;
				Vector2 at = m.spot.xy + (cos(m.face), sin(m.face)) * back;
				pmo.SetOrigin((at, level.PointInSector(at).floorplane.ZatPoint(at)), false);
				pmo.angle = m.face + 180;
				pmo.pitch = 0;
				pmo.vel = (0, 0, 0);
				Console.Printf("RSQ Monsters lineup: in front of %s", TIERNAME[m.slot]);
				break;
			}
		}
		else if (e.Name ~== "rsqlt_lineup_hurt")
		{
			for (int i = 0; i < row.Size(); i++) row[i].health = max(1, int(row[i].GetSpawnHealth() * 0.4));
		}
	}

	override void WorldTick()
	{
		// hold each one's facing (and its spot): some monsters' idle frames turn or nudge them, and a lineup is for pictures
		if (standing && level.maptime % 4 == 0)
		{
			let ti = ThinkerIterator.Create('RSQLT_LineupMark', Thinker.STAT_INVENTORY);
			RSQLT_LineupMark m;
			while (m = RSQLT_LineupMark(ti.Next()))
			{
				let o = m.owner;
				if (!o || o.health <= 0) continue;
				o.angle = m.face;
				if ((o.pos.xy - m.spot.xy).Length() > 1) o.SetOrigin(m.spot, true);
			}
		}
		if (!wipeAt || level.maptime < wipeAt) return;
		wipeAt = 0;
		Array<Actor> row;
		Each(row);
		for (int i = 0; i < row.Size(); i++)
		{
			let m = RSQLT_LineupMark(row[i].FindInventory('RSQLT_LineupMark'));
			if (m && m.slot > 0) SetTier(row[i], m.slot + 1, false);
		}
	}

	override void WorldUnloaded(WorldEvent e) { wipeAt = 0; standing = false; }
}
