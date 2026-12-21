// RSQ Ballistics: A MONSTER'S HITSCAN FLIES AS A REAL ROUND (owner 2026-12-19 04:41; the idea and the tracer model are
// his RS_Ballistics' "enemy fire").
//
// Plain Doom's zombies, shotgun guys, chaingunners and the spider shoot hitscans: the hit is decided the instant they
// fire, and nothing is seen. Here the hitscan is called off before it is traced (WorldHitscanPreFired may: returning
// true makes the attack return) and a fast round is fired in its place: the same line (the engine has already put the
// monster's spread into the angle and pitch), the same damage and damage type, the monster as its owner. So the shot
// can be SEEN, takes a moment to arrive, can be stepped out of, cracks past your head (flight.zs follows it like any
// monster bullet: near miss, hole, dust, rubble, the burst in your face), and hits whatever walks into it.
// THIS CHANGES THE GAME: a hitscan monster's fire can now be dodged. ROUND_SPEED is fast (about 100 m/s at Doom's
// scale): at ten meters it arrives in a tenth of a second.
// NOT TOUCHED: a player's shots; melee (a reach of 128 or less); a monster that already fires real bullets (Brutal
// Doom's, RSQ Monsters' with RSQ Optimization: those never raise this event); our own second shots.
// The start is worked out as the engine does (the shooter's middle + 8, the attack's own offsets): the PreFired event
// does not carry the start point (engine survey 15).

// ITS NAME MATTERS: "bullet" in it makes RSQ SlowMo treat it as one (its stretched tracer tail in slow motion), not as
// an unknown missile (an afterimage of a sprite it does not have: flat squares).
class RSQBL_BulletRound : FastProjectile
{
	int flatDmg;
	Default
	{
		Radius 2;
		Height 4;
		Speed 90;
		DamageFunction (flatDmg);
		RenderStyle "Add";
		Projectile;
		+BRIGHT;
		+BLOODSPLATTER;
		+NOEXTREMEDEATH;
		+DONTSPLASH;
	}
	States
	{
	Spawn:
		RBTR A 1;
		Loop;
	Death:
		TNT1 A 1;
		Stop;
	}
}

extend class RSQBL_Handler
{
	const ROUND_TIC = 24;           // rounds made in one tic, at most (a spider and four chaingunners); past it the hitscan stays
	int roundTic, roundN;

	// true: the hitscan was called off and a round flies in its place
	bool MonsterRound(WorldEvent e)
	{
		if (!rsqbl_on || !rsqbl_rounds) return false;
		// ONE HOME A MECHANIC: RSQ Optimization already turns a monster's hitscan into a round (its Hitscans Become
		// Rounds, and better: where its round lands the shooter fires the very same hitscan), and RSQ SlowMo does it
		// while the world is slowed. With either doing it, ours stands down. Ours is for a game with neither.
		Name on = 'RSQGO_Manager', sm = 'RSQSM_Service';
		class<Object> opt = on, slow = sm;
		if (opt && CvarOn('rsqgo_rounds_hitscans')) return false;
		if (slow && CvarOn('rsqsm_rounds')) return false;
		Actor sh = e.Thing;
		if (!sh || sh.player || !sh.bIsMonster || sh is 'RSQBL_Shooter') return false;
		if (e.AttackLineFlags & (LAF_NOINTERACT | LAF_ISMELEEATTACK)) return false;
		if (e.AttackDistance <= 128 || e.Damage <= 0) return false;
		if (roundTic != level.maptime) { roundTic = level.maptime; roundN = 0; }
		if (roundN >= ROUND_TIC) return false;
		double ang = e.AttackAngle, pit = e.AttackPitch;
		Vector3 dir = DirOf(ang, pit);
		Vector3 from = sh.pos + (0, 0, sh.height * 0.5 + 8 + e.AttackZ)
			+ (cos(ang), sin(ang), 0) * (e.AttackOffsetForward + sh.radius * 0.5) + (sin(ang), -cos(ang), 0) * e.AttackOffsetSide;
		let r = RSQBL_BulletRound(Actor.Spawn('RSQBL_BulletRound', from));
		if (!r) return false;
		roundN++;
		r.target = sh;
		r.flatDmg = e.Damage;
		r.DamageType = e.DamageType;
		r.angle = ang;
		r.pitch = pit;
		r.vel = dir * r.Speed;
		Say(String.Format("round: %s's hitscan (%d damage) flies as a round from %.0f %.0f %.0f", sh.GetClassName(), e.Damage, from.x, from.y, from.z));
		return true;
	}
}
