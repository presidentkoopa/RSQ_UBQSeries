// RSQ Ballistics: A KILL SHOT THROWS THE BODY. The Hard Boiled shotgun: the shot that kills carries the body away from
// the shooter, further for a heavier hit and a lighter monster.
//
// The damage a player's bullets did to a monster in the last THROW_SPAN tics is added up (a shotgun's pellets are
// separate hits, and a flying round's arrive over two tics). The blow that kills throws the body along the line from
// the shooter's pawn to the monster: game state only, never a hand's pose, so every machine throws it the same way.
// Proved on the rig 2026-12-19: a Brutal Doom rifle zombie landed 184 units away, against 12 for an untouched kill.
// Not thrown: bosses, a kill by an explosion (it has the blast's own shove), a fist, a kick, a saw.
// Brutal Doom throws its own shotgun kills; ThrowTick keeps the two from adding up.

extend class RSQBL_Handler
{
	const THROW_SPAN = 3;
	Array<Actor> thAct;
	Array<int> thSum, thTic;

	const THROW_CAP = 16.0;         // units a tic: the fastest a thrown body goes, whoever threw it
	const THROW_WATCH = 12;         // tics a thrown body is watched for

	void ThrowTick()
	{
		for (int k = thAct.Size() - 1; k >= 0; k--)
		{
			Actor mo = thAct[k];
			int age = level.maptime - thTic[k];
			// BRUTAL DOOM THROWS SOME BODIES ITSELF (its shotgun deaths: 192 units on the rig with this feature off), a few
			// tics into the death. Ours on top of its own sent a zombie 373 units into the far wall. So a thrown body is
			// watched for a third of a second and never goes faster than THROW_CAP: the two throws do not add up.
			if (mo && thSum[k] < 0 && age <= THROW_WATCH)
			{
				double sp = mo.vel.xy.Length();
				if (sp > THROW_CAP) mo.vel.xy *= THROW_CAP / sp;
				continue;
			}
			if (!mo || age > THROW_SPAN) { thAct.Delete(k); thSum.Delete(k); thTic.Delete(k); }
		}
	}

	static bool MeleeBlow(WorldEvent e)
	{
		Name t = e.DamageType;
		if (t == 'Melee' || t == 'Kick' || t == 'Fist' || t == 'Saw' || t == 'Trample' || t == 'Cut' || t == 'Stomp') return true;
		return e.Inflictor && e.Inflictor.bMissile && MeleeName(e.Inflictor);
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		if (!rsqbl_on) return;
		Actor mo = e.Thing, src = e.DamageSource;
		if (!mo || !src || !src.player || !mo.bIsMonster || e.Damage <= 0) return;
		if ((e.DamageFlags & DMG_EXPLOSION) || MeleeBlow(e)) return;
		if (mo.health > 0) FlinchNote(mo, src, e.Damage);       // react.zs
		else KillNote(src, mo);
		if (rsqbl_throw <= 0) return;
		int k = thAct.Find(mo);
		if (k == thAct.Size()) { thAct.Push(mo); thSum.Push(0); thTic.Push(level.maptime); }
		if (thSum[k] < 0) return;           // thrown already
		thSum[k] += e.Damage; thTic[k] = level.maptime;
		if (mo.health > 0) return;
		int sum = thSum[k];
		thSum[k] = -1;
		if (mo.bBoss || mo.bDontThrust) return;
		// A monster with a death of its own for this kind of damage (Brutal Doom's shotgun deaths fly back by themselves,
		// 192 units on the rig; its pistol deaths drop where they stand) is shoved along the floor only, and less: the
		// full throw with its lift on top of Brutal Doom's own sent a zombie 373 units. A plain death gets the full throw.
		String own = "Death." .. e.DamageType;
		bool itsOwn = e.DamageType != 'None' && mo.FindStateByString(own, true) != null;
		Vector2 d = level.Vec2Diff(src.pos.xy, mo.pos.xy);
		double dl = d.Length();
		if (dl < 1) return;
		d /= dl;
		double heavy = clamp(300.0 / max(mo.Mass, 50), 0.3, 1.0);       // Brutal Doom's zombies weigh 300: they and lighter get it all
		double v = min(THROW_CAP, clamp(3.0 + sum * 0.30, 0, 26) * heavy * clamp(rsqbl_throw, 0, 2));
		if (itsOwn) v *= 0.5;
		mo.vel.xy += d * v;
		if (!itsOwn) mo.vel.z += min(9.0, v * 0.35);
		Say(String.Format("throw: %s killed by %d damage in %d tics, %s at %.1f units a tic", mo.GetClassName(), sum, THROW_SPAN, itsOwn ? "shoved (it has its own " .. own .. ")" : "thrown", v));
	}
}
