// RSQ Texture Lights: THE FIELD's EVENTS (experimental, 2026-12-18): explosions, their rings, and a gun's flash, as
// light on every surface with the game's dynamic lights off (owner: "explosions, effects ... tackle this however you
// want").
//
// field.zs gives the shaders up to 4 moving lights through a canvas. This file adds things that HAPPEN to that list:
//   - A BLAST lights the room for 14 tics, white-hot then orange. Found the way RSQ GITD Neon finds them: RSQ Grenade's
//     blast director (RSQGN_Boom), a barrel dying, something hurt by explosion damage, an explosive missile going off.
//   - Its RING: a shell of light that runs out from the blast across the floor, the walls and whatever stands there,
//     640 units in 22 tics, fading as it goes. Two rings at once (columns 4 and 5 of the moving lights, rows 250 to 253 of RSTLHDR).
//   - A SHOT: 3 tics of warm light at the muzzle, the hand's own place in VR (AttackPos / OffhandPos).
// The first build of the moving lights made the whole view flash gold because it took things for lights that were not
// (field.zs). So everything here is counted and held back: a blast needs real damage (25) or a real cause, blasts
// nearer than 96 units and 3 tics are one, no more than a ring every 6 tics, a flash from one hand every 2.

// ONE WATCHER (rebuild 2026-12-22, blueprint step 8). Three handlers of this pack were called for every object the game spawned (casings,
// smoke, blood: hundreds a second in a fight), each to look at it and mostly to let it go. Now the engine calls one, and it
// tells the others, found by name: this pack still works without them.
class RSTL_Watcher : EventHandler
{
	virtual void Spawned(Actor t) {}
}

extend class RSTL_Handler
{
	transient bool earsAsked;
	transient Array<RSTL_Watcher> ears;
	void EarsAsk()
	{
		earsAsked = true;
		static const String N[] = { "RSQGD_Handler", "RSQNE_Handler" };
		for (int i = 0; i < N.Size(); i++)
		{
			class<StaticEventHandler> c = N[i];
			let w = c ? RSTL_Watcher(EventHandler.Find(c)) : null;
			if (w) ears.Push(w);
		}
	}

	const GV_MAX = 24;
	const GV_FLASH = 0;
	const GV_RING = 1;
	const GV_ECHO = 2;      // a ring with a wide band: SEE BY SOUND (director.zs)

	Array<double> gvX, gvY, gvZ, gvR;       // where; a flash: its reach; a ring: how far it runs
	Array<int> gvCol, gvT0, gvLife, gvKind;
	int gvRingAt, gvBlastAt;                // the tic of the last ring and the last blast
	Array<int> mzExtra, mzAmmo, mzAt;       // per player; per player * 2 + hand: ammo last tic, the tic of its last flash
	Array<Weapon> mzWeap;

	transient int engFlashAt;
	void AddGlow(int kind, Vector3 at, double reach, int col, int life)
	{
		// (enginelight.zs) a blast is white-hot for its first moment
		if (kind == GV_FLASH && rstl_dyn > 0 && EngineMoving())
		{
			engFlashAt = (engFlashAt + 2) & 63;
			EngFlash(400 + engFlashAt, at, reach, col, life >= 10 ? 2.9 : 1.8, life);
			if (life >= 10) EngFlash(401 + engFlashAt, at, reach * 0.8, 0xFFEBD7, 1.5, 3);
		}
		if (gvX.Size() >= GV_MAX) { gvX.Delete(0); gvY.Delete(0); gvZ.Delete(0); gvR.Delete(0); gvCol.Delete(0); gvT0.Delete(0); gvLife.Delete(0); gvKind.Delete(0); }
		gvX.Push(at.x); gvY.Push(at.y); gvZ.Push(at.z); gvR.Push(reach); gvCol.Push(col); gvT0.Push(level.maptime); gvLife.Push(life); gvKind.Push(kind);
	}

	// THE LEVEL-UP WAVE (the plan: "explosions and the Level Up Wave as one ring crossing floors, walls and monsters").
	// Glow In The Dark's wave recolors the rooms it passes, a sector at a time. This is the same wave as one ring of
	// light in every surface's shader, at the wave's own speed (30 units a tic) and in its color. The merged Glow In The
	// Dark tells us when it starts one (tools/field/build_field.py adds the call to its StartWave; service.zs "wave").
	void Wave(Vector2 at, int col)
	{
		if (!rstl_dynring || !FieldMode()) return;
		double z = 0, best = 1e18;
		for (int p = 0; p < MAXPLAYERS; p++)
		{
			if (!playeringame[p] || !players[p].mo) continue;
			double d = (players[p].mo.pos.xy - at).Length();
			if (d < best) { best = d; z = players[p].mo.pos.z + 32; }
		}
		AddGlow(GV_RING, (at.x, at.y, z), 4000, col, 133);
	}

	// big: 1 an ordinary blast, more for a barrel or a grenade. ring: it has a cause worth a ring.
	void Boom(Vector3 at, double big, bool ring)
	{
		if (!rstl_dynblast || !FieldMode()) return;
		for (int j = gvX.Size() - 1; j >= 0; j--)
		{
			if (gvKind[j] != GV_FLASH || gvLife[j] < 10 || level.maptime - gvT0[j] > 3) continue;
			double dx = at.x - gvX[j], dy = at.y - gvY[j];
			if (dx * dx + dy * dy < 96 * 96) return;        // the same blast, seen another way
		}
		if (level.maptime - gvBlastAt < 2) return;
		gvBlastAt = level.maptime;
		AddGlow(GV_FLASH, at + (0, 0, 24), 400 * big, 0xFFB868, 14);
		SmokeAdd(at + (0, 0, 40), 0.45 * big, 110 * big, 0x7A746C);      // air.zs: a blast's smoke is darker
		if (ring && rstl_dynring && level.maptime - gvRingAt >= 6)
		{
			gvRingAt = level.maptime;
			AddGlow(GV_RING, at + (0, 0, 16), 640 * big, 0xFFC890, 22);
		}
	}

	static bool GoesBoom(Actor mo)
	{
		String n = mo.GetClassName();
		n = n.MakeUpper();
		return n.IndexOf("ROCKET") >= 0 || n.IndexOf("GRENADE") >= 0 || n.IndexOf("MISSILE") >= 0 || n.IndexOf("BFG") >= 0
			|| n.IndexOf("EXPLO") >= 0 || n.IndexOf("BOMB") >= 0 || n.IndexOf("MORTAR") >= 0 || n.IndexOf("NUKE") >= 0;
	}

	static bool IsABarrel(Actor mo)
	{
		if (mo is "ExplosiveBarrel") return true;
		String n = mo.GetClassName();
		n = n.MakeUpper();
		return !mo.bIsMonster && !mo.player && n.IndexOf("BARREL") >= 0;
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		if (e.Thing && e.Thing.player && e.Thing.PlayerNumber() == consoleplayer && e.Damage > 0) wfHurt = 1.0;      // frames.zs: the color floods back
		if (!(e.DamageFlags & DMG_EXPLOSION) || e.Damage < 25) return;
		let src = e.Inflictor ? e.Inflictor : e.Thing;
		if (src) Boom(src.pos, 1.0, e.Damage >= 40);
	}

	override void WorldThingDied(WorldEvent e)
	{
		if (e.Thing && IsABarrel(e.Thing)) Boom(e.Thing.pos, 1.25, true);
		// KILL PING (owner 2026-12-18 19:02: "a fast paced, neon violent bloodsoaked kinda romp"; the old engine's "sonar
		// ping", DXR main.fp): every monster that dies sends out a ring of blood-red light, 30 units a tic for 600 units.
		// In Wireframe World the ring shows the real walls as it passes.
		if (e.Thing && e.Thing.bIsMonster) wfStreak = min(1.0, wfStreak + 0.2);      // frames.zs: the kill streak
		if (e.Thing && !IsABarrel(e.Thing) && e.Thing.bIsMonster && rstl_killping && rstl_dynring && FieldMode())
			AddGlow(GV_RING, e.Thing.pos + (0, 0, e.Thing.Height * 0.5), 600, 0xFF2418, 20);
	}

	// A shot: the gun's flash going up (A_Light1 / A_Light2), or the held weapon's ammo going down, either hand.
	void MuzzleTick()
	{
		if (!rstl_dynflash || !FieldMode()) return;
		while (mzExtra.Size() < MAXPLAYERS) mzExtra.Push(0);
		while (mzAmmo.Size() < MAXPLAYERS * 2) { mzAmmo.Push(-1); mzAt.Push(0); mzWeap.Push(null); }
		for (int p = 0; p < MAXPLAYERS; p++)
		{
			if (!playeringame[p] || !players[p].mo) continue;
			let pl = players[p];
			let mo = pl.mo;
			bool flash = pl.extralight > 0 && pl.extralight > mzExtra[p];
			mzExtra[p] = pl.extralight;
			for (int hand = 0; hand < 2; hand++)
			{
				let w = hand ? pl.OffhandWeapon : pl.ReadyWeapon;
				int a = (w && w.Ammo1) ? w.Ammo1.Amount : -1;
				int k = p * 2 + hand;
				bool fired = (hand == 0 && flash) || (a >= 0 && w == mzWeap[k] && a < mzAmmo[k]);
				mzAmmo[k] = a; mzWeap[k] = w;
				if (!fired || mo.health <= 0 || level.maptime - mzAt[k] < 2) continue;
				mzAt[k] = level.maptime;
				if (rstl_debug) Console.Printf("RSTL shot t%d: player %d hand %d (flash %d, ammo %d), echo %d", level.maptime, p, hand, flash, a, rstl_echo);
				// the muzzle: 22 units along the hand's aim from the hand; the eye's if the hand's place is not known
				Vector3 hp = hand ? mo.OffhandPos : mo.AttackPos;
				double ang = hand ? mo.OffhandAngle : mo.AttackAngle, pit = hand ? mo.OffhandPitch : mo.AttackPitch;
				Vector3 at;
				if ((hp.x == 0 && hp.y == 0) || (hp - mo.pos).Length() > 160)
					at = mo.pos + (cos(mo.angle) * 26, sin(mo.angle) * 26, mo.height * 0.7);
				else at = hp + (cos(ang) * cos(pit), sin(ang) * cos(pit), -sin(pit)) * 22;
				AddGlow(GV_FLASH, at, 250, 0xFFD898, 3);
				SmokeAdd(at + (cos(ang) * cos(pit), sin(ang) * cos(pit), -sin(pit)) * 34, 0.025, 60, 0xA8A39C, 0.35);      // air.zs: its smoke
				Echo(at);      // director.zs: see by sound
			}
		}
	}

	void GlowTick()
	{
		for (int j = gvX.Size() - 1; j >= 0; j--)
			if (level.maptime - gvT0[j] > gvLife[j]) { gvX.Delete(j); gvY.Delete(j); gvZ.Delete(j); gvR.Delete(j); gvCol.Delete(j); gvT0.Delete(j); gvLife.Delete(j); gvKind.Delete(j); }
		MuzzleTick();
		SmokeTick(); BlockersTick(); ShaftsTick();      // air.zs
		DirectorTick();      // director.zs
		if (rstl_debug && gvX.Size() && level.maptime % 35 == 9) Console.Printf("RSTL events t%d: %d (rings and flashes)", level.maptime, gvX.Size());
	}
}
