// GUARD, the move (the owner's pick 55; Quest teardown surveys/01_MELEE.md 4.4, apply/02_MELEE_BUILD.md 2.2 and 5).
// Moved from RSQ Gun Bonsai VR on 2026-11-01: the pose was RSQ_MeleeHandler.Guard (up_melee.zs), the soak
// RSQ_Upgrade_Guard.ModifyDamageReceived (up_suite.zs). The upgrade (Gun Bonsai offering it when the player levels,
// its level, its numbers) stays in Gun Bonsai VR as RSQ_Upgrade_Guard; without Gun Bonsai VR the Guard row
// (rsqml_guard, off) plays it at level 1.
//
// Both hands up at your face for HOLD tics, no gun in either hand (empty hands, fists, the gloves, a melee weapon:
// RSQML.IsSlapperClass), and a blow from in front (within ARC degrees of where you face) is blocked outright (owner
// 2026-12-15; it was 60% at level 1) and pushes you back a step, with a knock in both hands.
// A blow too big for the guard (35 at level 1, +10 a level) breaks it: full damage, and no guard for STUN tics.
class RSQML_Guard : StaticEventHandler
{
	const HOLD = 4;          // tics both hands must be up (the teardown's GUARD_HOLD)
	const ARC = 55.0;        // degrees either side of your facing (GUARD_ARC)
	const STUN = 14;         // tics without a guard after a break (guardStun)
	const PUSH = 2.0;        // the step back (GUARD_PUSH)
	// THE BOX IS TIGHTER THAN THE TEARDOWN'S. Its numbers (20 map units across, 14 below to 9 above the eyes) took the
	// rig's resting pose -- hands 0.3 m below the eyes, 0.25 m out and 0.3 m forward, held at the chest -- for a guard
	// (measured 2026-11-01). So: each hand within 0.35 m of the head across, from 0.25 m below to 0.15 m above the eyes.
	const GUARD_XY_M = 0.35;
	const GUARD_BELOW_M = 0.25;
	const GUARD_ABOVE_M = 0.15;

	int guardTics[MAXPLAYERS], guardBrokenUntil[MAXPLAYERS];
	int poseTics[MAXPLAYERS];   // tics in the guard box without the gloves up (Slappers Only puts them on)

	// THE GUARD'S TREE (GBOVR_TREES.md 4.1 D; Gun Bonsai VR player nodes after Guard, owner 11-02):
	//   START WITH GUARD  row rsqml_guard_start: with Gun Bonsai VR, Guard at level 1 before it is learned

	static RSQML_Guard Get() { return RSQML_Guard(StaticEventHandler.Find("RSQML_Guard")); }

	// RSQ SCORE'S ROPE-A-DOPE (11-09): the monsters whose blow a player's Guard soaked, and when (RSQML_Service "guarded";
	// the Guard's own touch, "guard", is a tag that lands on no blow, so Score cannot keep it itself). The last 16.
	Array<Actor> gdV;
	Array<int> gdPn, gdTic;
	const GUARDED_KEEP = 105;   // 3 s, Score's chain gap
	void NoteGuarded(Actor m, int pn)
	{
		if (!m) return;
		for (int i = gdV.Size() - 1; i >= 0; i--)
			if (!gdV[i] || (gdV[i] == m && gdPn[i] == pn) || level.maptime - gdTic[i] > GUARDED_KEEP) { gdV.Delete(i); gdPn.Delete(i); gdTic.Delete(i); }
		if (gdV.Size() >= 16) { gdV.Delete(0); gdPn.Delete(0); gdTic.Delete(0); }
		gdV.Push(m); gdPn.Push(pn); gdTic.Push(level.maptime);
	}
	// tics since player pn's Guard soaked a blow of m's, -1 none (or older than GUARDED_KEEP)
	int GuardedAge(Actor m, int pn)
	{
		for (int i = gdV.Size() - 1; i >= 0; i--)
			if (gdV[i] == m && gdPn[i] == pn && level.maptime - gdTic[i] <= GUARDED_KEEP) return level.maptime - gdTic[i];
		return -1;
	}

	override void WorldLoaded(WorldEvent e) { gdV.Clear(); gdPn.Clear(); gdTic.Clear(); for (int i = 0; i < MAXPLAYERS; i++) { guardTics[i] = 0; poseTics[i] = 0; guardBrokenUntil[i] = 0; } }

	// THE GUARD'S LEVEL: Gun Bonsai VR's (the player's), or the Guard row's level 1 without it; with Gun Bonsai VR and
	// Start With Guard on, level 1 until it is learned
	static int GuardLevel(PlayerPawn pmo)
	{
		int lv = RSQML.MoveLevel(pmo, null, "Guard", "rsqml_guard");
		if (lv <= 0 && RSQML.GB() && RSQML.MV((rsqml_guard_start ? 1 : 0)) != 0 && RSQML.SVI("rsqml_guard", 1) != 0) lv = 1;   // the Guard row still decides
		return lv;
	}
	override void WorldTick()
	{
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (!playeringame[pn] || !players[pn].mo || players[pn].mo.health <= 0) { guardTics[pn] = 0; continue; }
			let pmo = players[pn].mo;
			RSQML_Body.Ensure(pmo);
			if (GuardLevel(pmo) <= 0) { guardTics[pn] = 0; continue; }
			Pose(pn, pmo);
		}
	}

	// THE GUARD POSE. The pawn's position IS the head across: both hand poses are the pawn's position minus the hand's
	// offset from the headset (01_MELEE 3.3), and viewz follows the headset's height.
	void Pose(int pn, PlayerPawn pmo)
	{
		bool gloves = GuardHands(pmo);
		bool up = level.maptime >= guardBrokenUntil[pn];
		if (up)
		{
			double upm = RSQML.UnitsPerMetre();
			double zpm = upm / RSQML.Stretch();   // map units a metre, upward
			double eye = pmo.player.viewz;
			for (int h = 0; h < 2 && up; h++)
			{
				Vector3 hp; bool ok;
				[hp, ok] = RSQML_Hands.Pos(pmo, h);
				if (!ok) { up = false; break; }
				double dz = hp.z - eye;
				if ((hp.xy - pmo.pos.xy).Length() > GUARD_XY_M * upm || dz < -GUARD_BELOW_M * zpm || dz > GUARD_ABOVE_M * zpm) up = false;
			}
		}
		// GLOVES UP (owner 2026-12-15: "when we go to guard position ... the gloves are put on while we are in that
		// gesture"): with Slappers Only on, hands held in the guard box with something else up (Doom's
		// bare fist) put the gloves on both hands, then the Guard counts from there
		if (up && !gloves)
		{
			poseTics[pn]++;
			if (poseTics[pn] == HOLD && RSQML_HandLook.Gloved())
			{
				let sl = RSQML_Slappers(StaticEventHandler.Find("RSQML_Slappers"));
				if (sl && sl.equipStage[pn] == 0)
				{
					RSQML_Slappers.GiveGloves(pmo);
					sl.StartEquip(pn);
					if (RSQML.Debug() > 0) Console.Printf("RSQML guard: gloves on from the guard pose at t%d", level.maptime);
				}
			}
			up = false;
		}
		else poseTics[pn] = 0;
		int was = guardTics[pn];
		guardTics[pn] = up ? min(was + 1, 1000) : 0;
		if (RSQML.Debug() > 0 && (guardTics[pn] == HOLD || (was >= HOLD && !up)))
			Console.Printf("RSQML guard: %s at t%d", up ? "UP" : "down", level.maptime);
	}

	// GUARD IS THE BOXING GLOVES' (owner 2026-11-10): both hands must be Melee's hands wearing the boxing gloves (Boxing
	// Gloves or Slappers Only); bare hands, Brutal Doom's fists or a saber no longer guard
	static bool GuardHands(PlayerPawn pmo)
	{
		let p = pmo.player;
		// (2026-12-15 16:40, owner: the boxing gloves are out of the game. The Guard is bare fists' now: Melee's hands or
		// another fist in the main hand, and in the off hand nothing, a fist or BD22 VR's free hand)
		if (!p || !p.ReadyWeapon) return false;
		String mn = p.ReadyWeapon.GetClassName();
		if (!RSQML.IsGloveName(mn) && !(p.ReadyWeapon is "Fist") && !RSQML_Gloves.IsBDFistClass(p.ReadyWeapon.GetClass()) && RSQML.BodyHand(p.ReadyWeapon) <= 0) return false;
		let o = p.OffhandWeapon;
		if (!o) return true;
		String on = o.GetClassName();
		return RSQML.IsGloveName(on) || o is "Fist" || on ~== "RSQ_Hands" || RSQML_Gloves.IsBDFistClass(o.GetClass()) || RSQML.BodyHand(o) > 0;
	}

	// THE GUARD FLASH (the owner's pick, 2026-11-02): where the blow is stopped -- between it and your face, 12 map
	// units (35 cm) from your eyes toward whatever struck (a missile from where it is) -- the Guard spark (sparks.zs
	// MZBM, the blue-white hit) and stock Doom 2's tick (DSTINK, as rsqml/guard).
	static void Flash(PlayerPawn pawn, Actor from)
	{
		Vector3 eye = RSQML_Hands.EyePos(pawn);
		Vector3 to = from ? from.pos + (0, 0, from.bMissile ? 0.0 : from.height * 0.5) : eye + (cos(pawn.angle), sin(pawn.angle), 0);
		Vector3 d = level.Vec3Diff(eye, to);
		if (d.Length() < 0.01) d = (cos(pawn.angle), sin(pawn.angle), 0);
		d = d.Unit();
		RSQML_Spark.Guard(eye + d * 12.0);
		pawn.A_StartSound("rsqml/guard", CHAN_AUTO, CHANF_OVERLAP, 1.0);
		if (RSQML.Debug() > 0) Console.Printf("RSQML guard flash: %.1f %.1f %.1f from the eyes", d.x * 12, d.y * 12, d.z * 12);
	}

	// a blow on its way in: what is left of it (called from RSQML_Body's ModifyDamage, the player's own side)
	int Soak(PlayerPawn pawn, int damage, Actor inflictor, Actor source, Name dtype = 'None')
	{
		int pn = pawn.PlayerNumber();
		if (pn < 0 || pn >= MAXPLAYERS || damage <= 0) return damage;
		if (guardTics[pn] < HOLD) return damage;
		int lv = GuardLevel(pawn);
		if (lv <= 0) return damage;
		// where the blow came from: a missile from where it is, anything else from who struck (a hazard with no
		// attacker -- slime, a crusher -- is not guarded)
		Actor from = (inflictor && inflictor != source && inflictor.bMissile) ? inflictor : source;
		if (!from || from == pawn) return damage;
		if (Actor.absangle(pawn.AngleTo(from), pawn.angle) > ARC) return damage;
		bool dbg = RSQML.Debug() > 0;
		// the upgrade's numbers (Gun Bonsai VR's RSQ_Upgrade_Guard.BreakAt / Soak); level 1's without it
		double brk = RSQML.Num("Guard.break", lv, 0, 35);
		if (damage >= brk)
		{
			guardTics[pn] = 0;
			guardBrokenUntil[pn] = level.maptime + STUN;
			pawn.A_StartSound("rsqml/smash", CHAN_AUTO, 0, 1.0);
			RSQ_Buzz.Start(pawn, 0, 1.0, 10);
			RSQ_Buzz.Start(pawn, 1, 1.0, 10);
			if (dbg) Console.Printf("RSQML guard: BROKEN by %d from %s", damage, from.GetClassName());
			return damage;
		}
		double away = pawn.AngleTo(from) + 180;
		pawn.vel.xy += (cos(away), sin(away)) * PUSH;
		if (pawn.player) pawn.player.keepmomentum = true;   // a bare Vel write is erased next tic (player.zs)
		Flash(pawn, from);
		pawn.A_StartSound("rsqml/punch", CHAN_AUTO, 0, 0.5);
		RSQ_Buzz.Start(pawn, 0, 0.6, 6);
		RSQ_Buzz.Start(pawn, 1, 0.6, 6);
		// A FULL BLOCK (owner 2026-12-15, tooltip sheet: "blocks incoming forward damage"): nothing gets through. It was
		// 60% at level 1 (Gun Bonsai VR's Guard.soak, 10% less a level); a blow over Guard.break still breaks it, above.
		int left = 0;
		if (dbg) Console.Printf("RSQML guard: soaked %d -> %d from %s", damage, left, from.GetClassName());
		RSQML.Touch("guard", pawn, source);
		if (source && source != pawn && !source.player) NoteGuarded(source, pn);   // RSQ Score's Rope-a-Dope (11-09)
		return left;
	}

}

// WHAT THE PLAYER CARRIES FOR MELEE'S DAMAGE: the Guard's soak (a blow on its way in) and Hadouken's harder hit (a
// missile a glove sent back, on its way out). An item, because an item's ModifyDamage is the engine's own place to
// change a blow on either side (Actor.GetModifiedDamage: passive = received). Given to every player while Melee is
// loaded; it does nothing on its own.
class RSQML_Body : Inventory
{
	const SHIELD_ARC = 60.0;   // Human Shield: degrees either side of the held monster that it covers
	Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE +INVENTORY.UNCLEARABLE +INVENTORY.QUIET }

	static void Ensure(PlayerPawn pmo)
	{
		if (!pmo) return;
		int n = pmo.PlayerNumber();
		let k = n >= 0 && n < MAXPLAYERS ? RSQML_Sim.Get() : null;
		if (k && k.body[n] && k.body[n].owner == pmo) return;
		Inventory b = pmo.FindInventory("RSQML_Body");
		if (!b) b = pmo.GiveInventoryType("RSQML_Body");
		if (k) k.body[n] = b;
	}

	override void ModifyDamage(int damage, Name damageType, out int newdamage, bool passive, Actor inflictor, Actor source, int flags)
	{
		let pawn = PlayerPawn(owner);
		if (!pawn || damage <= 0) return;
		if (passive)
		{
			// HUMAN SHIELD 2-3 (Gun Bonsai VR, the off glove): the monster you hold takes the blows meant for you from its
			// side (within SHIELD_ARC of it), x1.5 at level 3
			let hl = RSQML_Headlock.Get();
			int pn = pawn.PlayerNumber();
			Actor held = (hl && pn >= 0 && pn < MAXPLAYERS) ? hl.collar[pn] : null;
			if (held && held.health > 0 && inflictor != held && source != held)
			{
				int hsLv = RSQML.GrappleLevel(pawn, "HumanShield");
				Actor from = (inflictor && inflictor != source) ? inflictor : source;
				if (hsLv >= 2 && from && Actor.absangle(pawn.AngleTo(from), pawn.AngleTo(held)) <= SHIELD_ARC)
				{
					int onIt = int(round(damage * RSQML.Num("HumanShield.mult", hsLv, 0, 1.0)));
					if (RSQML.Debug() > 0) Console.Printf("RSQML human shield: %s took %d meant for you", held.GetClassName(), onIt);
					RSQML.Touch("shield.human", pawn, held);
					held.DamageMobj(inflictor, source, onIt, damageType, DMG_THRUSTLESS);
					newdamage = 0;
					return;
				}
			}
			let g = RSQML_Guard.Get();
			if (g) newdamage = g.Soak(pawn, damage, inflictor, source, damageType);
			return;
		}
		// THROW INTO: a monster you threw out of the Headlock hits for its multiplier (headlock.zs RSQML_ThrownInto)
		double ti = RSQML_ThrownInto.MultFor(inflictor, pawn);
		if (ti > 0)
		{
			newdamage = int(round(damage * ti));
			if (RSQML.Debug() > 0) Console.Printf("RSQML throw into: %d -> %d", damage, newdamage);
			return;
		}
		// A MISSILE SENT BACK (the Hadouken) hits for its multiplier (gloves.zs SendBack)
		let gl = RSQML_Gloves.Get();
		double mult = gl ? gl.MultOfReturned(inflictor) : 0;
		if (mult <= 0) return;
		newdamage = int(round(damage * mult));
		if (RSQML.Debug() > 0) Console.Printf("RSQML returned missile hit: %d -> %d (x%.2f)", damage, newdamage, mult);
	}
}
