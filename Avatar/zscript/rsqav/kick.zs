// THE QUICK KICK (2026-12-24, the owner, of BD22: "and the quick kick"). With YOUR leg: this body has one.
//
// From Brutal Doom 22 (actors/Weapons/DEFAULTWEAPON.dec DoKick, AirKick, SlideAttack; Melee.dec KickAttack and its children) and his own BD22 VR Reloaded (kick.zs, the way
// the boot goes, cm from the eyes, tic by tic). THE SAME: the button (+zoom: the right stick down in RSQ Controls), a straight kick, an air kick, a slide when you are down; when
// each blow lands, its reach, its damage (14, 55, 4 or 5 a tic; berserk 62, 95), the step forward in the air, the shove of the slide, that you stand still for a straight one, its
// sounds, that it wakes what is near. NOT THE SAME, on purpose: his guns stay in your hands and go on firing (there the boot is the gun's own picture); it is one line from
// your hip and not a flying thing; friends are not hit; the screen does not shake, the controllers do.
// It stands down where Brutal Doom is loaded, and for a gun that has a use of its own for that button. Not in a netgame: the body is this machine's own.

// what the blow is dealt with: how hard it throws, and whether it tears what it kills apart
class RSQAV_Boot : Actor
{
	Default { +NOINTERACTION +NOBLOCKMAP +DONTSPLASH +NOTONAUTOMAP Height 1; Radius 1; }
	States { Spawn: TNT1 A 2; Stop; }
}

extend class RSQAV_Handler
{
	enum EKick { KI_NONE, KI_STRAIGHT, KI_AIR, KI_SLIDE, KI_UP }
	transient int kiKind, kiTic; transient double kiYaw; transient bool kiHeld, kiRead, kiTheirs;
	transient CVar kiCv;
	const KI_LONG = 16;

	private void Kick(PlayerInfo p, PlayerPawn pmo)
	{
		bool key = (p.cmd.buttons & BT_ZOOM) != 0, press = key && !kiHeld;
		kiHeld = key;
		if (!kiRead) { kiRead = true; kiCv = CVar.FindCVar('rsqav_kick'); String a = /*keep*/"KickAttack"; class<Actor> c = a; kiTheirs = c != null; }
		bool low = pmo.height < pmo.Default.height * 0.85;
		if (kiKind == KI_NONE)
		{
			if (!press || multiplayer || kiTheirs || pmo.health <= 0 || (kiCv && !kiCv.GetBool())) return;
			if ((p.ReadyWeapon && p.ReadyWeapon.FindState('Zoom')) || (p.OffhandWeapon && p.OffhandWeapon.FindState('Zoom'))) return;
			bool air = pmo.pos.z > pmo.floorz + 1.0 && !pmo.bOnMobj;
			kiKind = air ? KI_AIR : low ? KI_SLIDE : KI_STRAIGHT;
			kiTic = 0;
			kiYaw = bodyYaw + clamp(RSQAV_M.Wrap(frHy - bodyYaw), -40.0, 40.0);        // where you look, as far as a hip turns
			pmo.A_StartSound(kiKind == KI_SLIDE ? "rsqav/slide" : "rsqav/kick", CHAN_BODY, CHANF_OVERLAP);
			if (kiKind == KI_AIR) pmo.Thrust(4.0, kiYaw);
			else if (kiKind == KI_SLIDE) pmo.Thrust(12.0, kiYaw);
		}
		else kiTic++;
		bool zerk = pmo.FindInventory("PowerStrength", true) != null;
		if (kiKind == KI_STRAIGHT)
		{
			if (kiTic < 13) pmo.reactiontime = 2;                              // you stand on one leg. (The engine counts this down by itself: nothing can leave you stuck)
			if (kiTic == 3) KickBlow(pmo, 72, 12, zerk ? 62 : 14, zerk, 'Kick');
		}
		else if (kiKind == KI_AIR) { if (kiTic == 4) KickBlow(pmo, 72, 20, zerk ? 95 : 55, zerk, 'Kick'); }
		else if (kiKind == KI_SLIDE)
		{
			KickBlow(pmo, 90, 12, random[RSQAVKick](4, 5), false, 'Slide');
			if (kiTic >= 13 || !low || (kiTic > 3 && pmo.vel.xy.Length() < 1.0)) { kiKind = KI_UP; kiTic = 0; pmo.A_StartSound("rsqav/slideend", CHAN_BODY, CHANF_OVERLAP); }
		}
		if (kiTic >= (kiKind == KI_UP ? 5 : KI_LONG) || pmo.health <= 0) kiKind = KI_NONE;
	}

	// the first thing in the way: a body, or a wall
	private void KickBlow(PlayerPawn pmo, double reach, double wide, int dmg, bool tears, Name kind)
	{
		Vector2 d = (cos(kiYaw), sin(kiYaw));
		Actor v = null; double near = reach;
		let it = BlockThingsIterator.Create(pmo, reach + 128);
		while (it.Next())
		{
			let a = it.thing;
			if (!a || a == pmo || !a.bShootable || a.bNonShootable || a.health <= 0 || a.bFriendly || a.player) continue;
			Vector2 to = pmo.Vec2To(a);
			double ahead = to dot d - a.radius;
			if (to dot d < 0 || ahead > near || abs(to.x * d.y - to.y * d.x) > a.radius + wide) continue;
			if (a.pos.z > pmo.pos.z + pmo.height + wide || a.pos.z + a.height < pmo.pos.z - 8) continue;
			if (!pmo.CheckSight(a, SF_IGNOREVISIBILITY)) continue;
			v = a; near = ahead;
		}
		if (!v)
		{
			if (kind == 'Slide') return;
			FLineTraceData f;
			if (pmo.LineTrace(kiYaw, reach, 0, TRF_THRUACTORS, pmo.height * 0.45, data: f) && f.HitType == TRACE_HitWall)
			{
				pmo.A_StartSound("rsqav/kickwall", CHAN_BODY, CHANF_OVERLAP);
				GeBuzz(pmo, 0, 0.5, 4); GeBuzz(pmo, 1, 0.5, 4);
			}
			return;
		}
		Vector3 at = v.Vec3Offset(-d.x * v.radius, -d.y * v.radius, clamp(pmo.pos.z + pmo.height * 0.5 - v.pos.z, 4.0, max(5.0, v.height - 4.0)));
		let boot = Actor.Spawn("RSQAV_Boot", at - (d * 8.0, 0));
		if (boot) { boot.target = pmo; boot.bExtremeDeath = tears; boot.bNoExtremeDeath = !tears; }
		if (!v.bNoBlood && !v.bInvulnerable && !v.bDormant) v.SpawnBlood(at, kiYaw + 180, dmg);
		v.A_StartSound("rsqav/kickhit", CHAN_BODY, CHANF_OVERLAP);
		// off its feet, the lighter it is (Brutal Doom's monsters throw themselves back: these do not know a kick)
		if (!v.bDontThrust && !v.bBoss && kind != 'Slide')
		{
			double k = clamp(180.0 / max(50, v.mass), 0.12, 1.4);
			v.vel += (d * (7.0 * k), 3.0 * k);
		}
		v.DamageMobj(boot ? boot : Actor(pmo), pmo, dmg, kind);
		pmo.SoundAlert(pmo, false, 200);
		GeBuzz(pmo, 0, 0.9, 6); GeBuzz(pmo, 1, 0.9, 6);
		geKick += (-3.0, 0);
	}

	// WHERE THE FOOT IS (called for the right leg as the legs are placed): from where it stands, along the boot's way, and back. How much of that, and how far the toes are up
	private Vector3, double KickFoot(Vector3 stood, Vector3 hip, double reach)
	{
		static const double SF[] = { 28, 38, 46, 82, 100, 93, 91, 89, 82, 70, 58, 49, 42, 37, 34, 32 };
		static const double SU[] = { -128, -102, -82, -63, -58, -61, -61, -63, -68, -78, -92, -108, -126, -146, -166, -186 };
		static const double AF[] = { 28, 38, 46, 52, 90, 106, 100, 98, 96, 86, 72, 60, 50, 42, 36, 32 };
		static const double AU[] = { -128, -112, -100, -94, -86, -82, -85, -86, -88, -95, -106, -120, -136, -154, -172, -190 };
		int t = clamp(kiTic, 0, KI_LONG - 1);
		double f, u, k;
		if (kiKind == KI_STRAIGHT) { f = SF[t]; u = SU[t]; k = min((t + 1) / 3.0, (KI_LONG - t) / 5.0); }
		else if (kiKind == KI_AIR) { f = AF[t]; u = AU[t]; k = min((t + 1) / 3.0, (KI_LONG - t) / 5.0); }
		else { f = 76 + (t & 1); u = -98; k = kiKind == KI_UP ? 1.0 - (t + 1) / 6.0 : (t + 1) / 3.0; }
		k = clamp(k, 0.0, 1.0); k = k * k * (3.0 - 2.0 * k);
		Vector3 d = (cos(kiYaw), sin(kiYaw), 0), to = frEye + (d * f - (-d.y, d.x, 0) * 7.0 + (0, 0, 1) * u) * frCm;
		to.z = max(to.z, stood.z);                                              // (sitting or ducked, the eyes are low: never into the floor)
		Vector3 o = to - hip; double l = o.Length();
		if (l > reach && l > 0.1) to = hip + o * (reach / l);
		return stood + (to - stood) * k, k;
	}
}
