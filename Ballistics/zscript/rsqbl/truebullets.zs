// RSQ Ballistics: TRUE BULLETS, THE ONE HOME (owner 2026-12-23: "we have one home for TrueBullet and it lives in ballistics, it covers every shot
// fired by the player or their turret or companion or gadet or whaterver."; "the weapon sets are going in the trash, rebuilding them. do evertythign
// else"). Until tonight a player's flying round was each weapon set's own (their playerrounds.zs, RSQ_PlayerRound), and nothing of his that was not
// a gun in his hand had one. The round here is that round: the weapon sets' flying round grew out of the owner's RS_Ballistics, as this mod did.
//
// rsqbl_true_bullets, "True Bullets" (owner: "it should be TrueBullet: On, Simple, True and our tooltip can explain. simple should be your optimization
// of it"; the first of the three is read as Off, from "toggle them off, lite, or True"):
//   2 TRUE    The shot is called off before it is traced (WorldHitscanPreFired may: returning true makes the attack return) and a round flies in its
//             place along the shot's own line. Each tic it traces its next step, as its shooter. When something is within the step it DELIVERS: the
//             ORIGINAL hitscan (its damage, damage type, puff and flags) is fired from 2 units short of what it met, for the rest of the shot's
//             reach, with the owner as the source of the damage (LAF_TARGETISSOURCE). So the gun's own puff, blood, decal and damage type all
//             happen as they always did, the kill is the owner's, and core.zs sees the delivery land like any shot (IsRound): the hole, the dust,
//             the ricochet, the shot through cover. One trace a tic for each round in the air.
//   1 SIMPLE  The line is traced ONCE, when the shot is fired. The round flies to where that line ended with no trace a tic, and delivers there in
//             the same way. What walks INTO its way while it flies is not hit; what has walked OUT of its way is missed, because the delivery starts
//             2 units short of where the thing was. Everything a delivery does (the hole, the dust, the kill) is the same.
//   0 OFF     Nothing here runs: a hitscan is a hitscan, and whoever asks at the door is told no and makes his own hit.
//
// WHOSE SHOTS
//   A PLAYER'S OWN (RSQBL_TrueBullets.WorldHitscanPreFired): every hitscan of MISSILERANGE or more that has a puff. Left a hitscan, as the weapon
//     sets left them: melee and anything shorter (a point-blank blast); a shot fired from an exact point by somebody's re-fire is taken from that
//     point. In VR the line is the engine's own mapping of the shot through the controller (AttackDir, OffhandDir) and the start is the
//     controller; on a flat screen, where the engine would have started it.
//     ONE HOME A MECHANIC: a weapon set that still flies its own round (RSQ_PlayerRounds with sv_rsq_true_bullets on; BrutalWolf Reloaded's
//     RSQBW_Round) keeps doing it and this stands down, so no shot is ever two rounds. A rebuilt set has no flying round of its own.
//     This handler is ordered AFTER the weapon sets' (1001; theirs is 1000): a recoil or a muzzle flash that watches the same event has seen the
//     shot before it is called off here (a called-off shot is shown to nobody after: src/events.cpp:714-716).
//   ANYTHING OF HIS THAT ASKS (the door: RSQBL_Service "truebullet", service.zs): a sentry, a companion, a gadget. The asker hands over a card, any
//     actor of his own, standing where the shot starts and turned the way it goes (angle, pitch), whose `target` is the OWNER of the shot (the player)
//     and whose `master` is the thing that fires (or nothing). Answer 1: a round is on its way. Answer 0: the asker makes the hit himself.
//     WHAT IT HIT is told back with nothing linked: when the delivery strikes something, the firing thing's `tracer` is set to it.
//
// HOW IT LOOKS (rsqbl_bullet_look, "Bullet Look"): 0 DakkaDoom's trail, sparks and puff (dakka.zs), 1 the tracer model it wore until 2026-12-28.
//
// THE ROUND touches nothing itself (+NOINTERACTION): it is its own traces. Its name has "bullet" in it for RSQ SlowMo (rounds.zs says why).
class RSQBL_TrueBullet : Actor
{
	const MAX_LIFE = 350;		// 10 s, whatever else happens
	double shotAngle, shotPitch;	// the line, in the world
	double rangeLeft;			// of the shot's reach
	double goLeft;				// SIMPLE: how far to where the line ended when it was fired
	bool simple;
	int dmg;
	Name dmgType;
	class<Actor> puffType;
	int laf;					// the shot's own line-attack flags, less those that say where it starts and whose it is
	Vector3 dir;
	double flySpeed;
	int life;
	bool dakka, heavy;			// how it looks (dakka.zs): its trail, and whether that is the heavy one
	double dotNext, dotRun, dotEnd;		// how far from here the next dot lies; how far along Dakka's 256 units; where the trail ends
	double dotLead;						// the trail runs this far ahead of the round, as it began that far ahead

	Default
	{
		+NOINTERACTION;
		+NOBLOCKMAP;
		+NOGRAVITY;
		+DONTSPLASH;
		+NOTELEPORT;
		Radius 1;
		Height 1;
		RenderStyle "Add";
	}
	States
	{
	Spawn:
		RBTR A -1 Bright;	// the tracer a monster's round wears (MODELDEF.rsqbl.tail)
		Stop;
	}

	// who the traces and the delivery are fired as: the thing that shot (a sentry must not stop its own round in its own box), else the owner
	Actor Shooter() { if (master) return master; return target; }

	static Vector3 Heading(double ang, double pit) { double cp = cos(pit); return (cp * cos(ang), cp * sin(ang), -sin(pit)); }

	void Setup(Actor owner, Actor shooter, double ang, double pit, double dist, int damage, Name dtype, class<Actor> puff, int flags, double spd, bool lite)
	{
		target = owner;
		master = shooter;
		if (owner) Species = owner.GetSpecies();	// a puff that spares its own species asks the CALLER's: the round fires the delivery
		shotAngle = ang; shotPitch = pit;
		angle = ang; pitch = pit;
		dir = Heading(ang, pit);
		rangeLeft = dist;
		dmg = damage; dmgType = dtype; puffType = puff;
		laf = flags & ~(LAF_ABSPOSITION | LAF_ABSOFFSET | LAF_ISOFFHAND | LAF_OVERRIDEZ | LAF_TARGETISSOURCE);
		flySpeed = max(spd, 1.0);
		dakka = RSQBL_Dakka.On();
		heavy = damage >= RSQBL_Dakka.HEAVY;
		simple = lite;
		if (dakka) A_SetRenderStyle(0, STYLE_None);		// Dakka's bullet is its trail: nothing flies in front
		if (lite)
		{
			// the one trace: how far to whatever the line meets (nothing: the whole reach, and the delivery there meets nothing either)
			goLeft = dist;
			FLineTraceData t;
			let src = Shooter();
			bool hit;
			if (src) hit = src.LineTrace(ang, dist, pit, TRF_ABSPOSITION, pos.z, pos.x, pos.y, t);
			else hit = LineTrace(ang, dist, pit, TRF_ABSPOSITION, pos.z, pos.x, pos.y, t);
			if (hit && t.HitType != TRACE_HitNone) goLeft = t.Distance;
		}
	}

	// where its trail begins, `lead` in front of it. Dakka sets the row of dots in by the whole flight's length, so that is looked up once, here
	void Trail(double lead)
	{
		if (!dakka) return;
		double far = max(0, goLeft - 4);
		if (!simple)
		{
			far = rangeLeft;
			FLineTraceData t;
			let src = Shooter();
			if (src) src.LineTrace(shotAngle, far, shotPitch, TRF_ABSPOSITION, pos.z, pos.x, pos.y, t);
			else LineTrace(shotAngle, far, shotPitch, TRF_ABSPOSITION, pos.z, pos.x, pos.y, t);
			if (t.HitType != TRACE_HitNone) far = t.Distance - (t.HitType == TRACE_HitActor ? 10 : 4);	// to the puff
		}
		dotEnd = far;
		dotLead = lead;
		dotNext = RSQBL_Dakka.First(far, lead);
		dotRun = dotNext - min(lead, dotNext);
	}

	override void Tick()
	{
		if (IsFrozen()) return;
		if (life++ > MAX_LIFE || rangeLeft <= 0) { Destroy(); return; }
		double step = min(flySpeed, rangeLeft);
		if (simple)
		{
			if (goLeft <= step) { Arrive(goLeft); return; }
			goLeft -= step;
		}
		else
		{
			let src = Shooter();
			FLineTraceData t;
			if (src) src.LineTrace(shotAngle, step, shotPitch, TRF_ABSPOSITION, pos.z, pos.x, pos.y, t);
			else LineTrace(shotAngle, step, shotPitch, TRF_ABSPOSITION, pos.z, pos.x, pos.y, t);
			if (t.HitType != TRACE_HitNone) { Arrive(t.Distance); return; }
		}
		rangeLeft -= step;
		if (dakka)
		{
			double ahead = max(step, min(step + dotLead, dotEnd));
			[dotNext, dotRun] = RSQBL_Dakka.Lay(pos, dir, ahead, dotNext, dotRun, heavy);
			dotNext += ahead - step;
			dotEnd -= step;
		}
		SetOrigin(pos + dir * step, true);
	}

	// something is `dist` ahead: the shot itself, from just short of it, for the rest of its reach. Neither the owner nor the thing that fired can
	// be hit by it: a delivery that starts in a man's own box (a gun pointed down) shot him.
	void Arrive(double dist)
	{
		let own = target;
		if (dakka) [dotNext, dotRun] = RSQBL_Dakka.Lay(pos, dir, dist, dotNext, dotRun, heavy);
		if (own && puffType)
		{
			double back = max(0.0, dist - 2.0);
			SetOrigin(pos + dir * back, false);
			rangeLeft -= back;
			let by = master;
			bool ownWas = own.bShootable, byWas = false;
			own.bShootable = false;
			if (by && by != own) { byWas = by.bShootable; by.bShootable = false; }
			FTranslatedLineTarget lt;
			Vector3 end = pos + dir * (dist - back);
			let puff = LineAttack(shotAngle, max(rangeLeft, 4.0), shotPitch, dmg, dmgType, puffType, laf | LAF_ABSPOSITION | LAF_TARGETISSOURCE, lt, pos.z, pos.x, pos.y);
			if (dakka)
			{
				// Dakka's puff stands where the shot's own does: the engine puts that 4 units short of a wall and 10 short of a monster
				RSQBL_Dakka.Hit(puff ? puff.pos : end - dir * (lt.linetarget ? 10 : 4), shotAngle);
				// One hit, one puff: the shot's own is not drawn, Doom's or a mod's. It lives on, so its sounds, its smoke and all it does stay
				if (puff) puff.A_SetRenderStyle(puff.alpha, STYLE_None);
			}
			if (own) own.bShootable = ownWas;
			if (by && by != own)
			{
				by.bShootable = byWas;
				if (lt.linetarget && lt.linetarget != by) by.tracer = lt.linetarget;		// told back: what its round hit
			}
		}
		Destroy();
	}
}

class RSQBL_TrueBullets : EventHandler
{
	const ROUND_SPEED = 256.0;		// map units a tic: DakkaDoom's tracer (dakka_cl_tracerspeed), so round and trail go together (80 until 2026-12-28)

	override void OnRegister() { SetOrder(1001); }		// after the weapon sets' recoil, flash, muzzle and their own round (see the head)

	// 0 Off, 1 Simple, 2 True; Off too with the mod's master switch off
	static int Way()
	{
		if (!rsqbl_on) return 0;
		// (the setting is rsqbl_true_bullets, with the second underscore: a setting named as this class is named is hidden
		// by the class, and the engine then calls it an invalid global identifier: rig, 2026-12-23)
		return clamp(rsqbl_true_bullets, 0, 2);
	}

	// a weapon set that still flies its own round is doing it
	static bool SetDoesIt()
	{
		Name pr = 'RSQ_PlayerRounds', bw = 'RSQBW_Round';
		class<Object> a = pr, b = bw;
		if (a && RSQBL_Handler.CvarOn('sv_rsq_true_bullets')) return true;
		if (b) return true;
		return false;
	}

	// FROM A CAR (owner 2026-12-28, asked if bullets should carry the car's speed: "i think so yea"). On RS_Engine a player can sit in a vehicle
	// (RSVehicleService says so; his vel is then the vehicle's). His round is as much faster as the car goes THE WAY HE SHOOTS: ahead it leaves the
	// car as fast as from a man who stands. The line stays the one the gun points along, and a shot to the side or behind is never slower.
	// On an engine without vehicles nobody answers, and this is 0.
	static double CarSpeed(Actor owner, Vector3 way)
	{
		if (!owner || owner.vel == (0, 0, 0)) return 0;
		let it = ServiceIterator.Find("RSVehicleService");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSVehicleService') return s.GetInt("driving", objectArg: owner) ? max(0, owner.vel dot way) : 0;
		return 0;
	}

	static RSQBL_TrueBullet Fly(Actor owner, Actor shooter, Vector3 at, double ang, double pit, double dist, int damage, Name dtype, class<Actor> puff, int flags, int way)
	{
		let r = RSQBL_TrueBullet(Actor.Spawn('RSQBL_TrueBullet', at));
		if (!r) return null;
		r.Setup(owner, shooter, ang, pit, dist, damage, dtype, puff, flags, ROUND_SPEED + CarSpeed(owner, r.Heading(ang, pit)), way == 1);
		return r;
	}

	// THE DOOR (service.zs "truebullet"): 1 a round is on its way, 0 the asker makes the hit himself
	static int Door(Actor card, int damage, double reach, String dtype)
	{
		int way = Way();
		if (way == 0 || !card || !card.target || damage <= 0) return 0;
		Name dt = 'Bullet';
		if (dtype != "") dt = dtype;
		if (reach <= 0) reach = 2400;
		let r = Fly(card.target, card.master, card.pos, card.angle, card.pitch, reach, damage, dt, "BulletPuff", 0, way);
		if (!r) return 0;
		r.Trail(0);		// the card stands at the muzzle
		return 1;
	}

	override bool WorldHitscanPreFired(WorldEvent e)
	{
		int way = Way();
		if (way == 0) return false;
		let mo = PlayerPawn(e.Thing);
		if (!mo || !mo.player) return false;		// (a round's own delivery, a ricochet's shooter and every monster are not players)
		if (e.AttackLineFlags & (LAF_NOINTERACT | LAF_ISMELEEATTACK)) return false;
		if (e.AttackDistance < MISSILERANGE || !e.AttackPuffType || e.Damage <= 0) return false;
		if (SetDoesIt()) return false;
		if (RSQBL_Dakka.On() && RSQBL_Dakka.Theirs(e.AttackPuffType)) return false;		// DakkaDoom's own guns bring the look themselves
		bool off = (e.AttackLineFlags & LAF_ISOFFHAND) != 0;
		Vector3 at;
		if (e.AttackLineFlags & LAF_ABSPOSITION) at = (e.AttackOffsetForward, e.AttackOffsetSide, e.AttackZ);
		else if (mo.OverrideAttackPosDir)
		{
			if (off) at = mo.OffhandPos;
			else at = mo.AttackPos;
		}
		else at = mo.pos + (0, 0, mo.Height * 0.5 - mo.Floorclip + mo.AttackZOffset * mo.player.crouchFactor + e.AttackZ);
		double ang = e.AttackAngle, pit = e.AttackPitch;
		if (mo.OverrideAttackPosDir)
		{
			Vector3 ap;
			if (off) ap = mo.OffhandDir(mo, ang, pit);
			else ap = mo.AttackDir(mo, ang, pit);
			ang = ap.x; pit = ap.y;
		}
		let r = Fly(mo, null, at, ang, pit, e.AttackDistance, e.Damage, e.DamageType, e.AttackPuffType, e.AttackLineFlags, way);
		if (!r) return false;
		r.Trail(e.AttackLineFlags & LAF_ABSPOSITION ? 0 : RSQBL_Dakka.LEAD);		// (a shot that says where it starts starts at a drawn muzzle)
		return true;		// the hitscan is not run now: the round carries it
	}
}
