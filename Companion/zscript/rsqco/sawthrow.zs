// RSQ Companion: THE SAW HE THROWS (the rest of work order F2: "a saw he throws that comes back").
// NOT TESTED, NOT COMPILED (his rule: code only until he says).
//
// WITH RSQ SHIELDSAW LOADED, now and then he throws its disc at the monster he is fighting, with his filmed throw; it
// does to the monster what your own thrown disc does, and comes back to his hand.
//
// WHY THE DISC IS AN ACTOR OF HIS OWN. RSQ ShieldSaw's SSQ_Disc belongs to a player: its thrower is a PlayerPawn, it is
// launched from a player's hand history, steered by a player's rings and paid to a player's weapon (disc.zs). So, as
// with his shield and his claw, his disc is his own actor that takes SSQ_Disc's LOOK whole (A_ChangeModel('SSQ_Disc'),
// on RSQ ShieldSaw's own sprite name SSQF, whose sixteen frames are the spin) and does by its own code what disc.zs
// does. Nothing of RSQ ShieldSaw is changed or copied in; without it there is no such look and no throw.
//
// WHAT IS RSQ SHIELDSAW'S, number for number (read 2026-12-23: ShieldSaw/zscript/ssq/disc.zs, its CVARINFO, its README).
// Its settings are read by name, so what you set for your disc holds for his:
//   the blow          24 to 44, times Throw Damage (ssq_cut_damage). His is the slowest throw's: no swing bonus
//   by its health     (the larger of its spawn health and its health; Hit Tiers, ssq_tiers)
//     SMALL           70 or under (250 with Brutal Doom Monsters on, ssq_bd22, which is the default): CUT IN TWO
//                     (damage past its gib health, forced). Not a boss, not a BUDDHA, INVULNERABLE or NODAMAGE one
//     MIDDLE          to 600 (1200): the blow, then it STICKS IN IT for 21 tics (ssq_embed_tics) and grinds, 3 a tic
//                     (ssq_embed_dps), dealt as 9 every third tic
//     BIG, or a boss  a glance at 40% (ssq_glance_scale), and it turns away
//   its speed         from 20 units a tic, 5% more a tic to 34 (ssq_cruise_gain, ssq_cruise_max); home at 22
//                     (ssq_return_speed); in his hand inside 24 (ssq_catch_radius)
//   the sounds        ssq/throw, ssq/hit, ssq/grind, ssq/bounce, ssq/catch
// WHAT HIS DOES NOT DO: rings and several monsters in one throw, bounces off walls, the Gun Bonsai upgrades, sparks
// (RSQ ShieldSaw's own effect code), the walk back along breadcrumbs: it flies straight home through whatever is between
// (yours does the same once its Return Patience is out). On the way back it cuts nothing. A legendary monster of
// LegenDoom that has not transformed yet is never cut in two (RSQ ShieldSaw counts its second life; his simply grinds).
//
// THIS LANE'S OWN, none of it tried:
//   AT WHICH MONSTER   his foe, in sight, SAW_NEAR to SAW_FAR off. NOT a monster you have hurt lately (rule 3), and
//                      never when the throw's line crosses the front of your gun. A boss gets the glance, and never
//                      loses its last point to it; nor does a monster you hurt while the disc was in the air.
//   HOW OFTEN          SAW_EVERY tics from one throw to the next, and never while one is out.
//   THE THROW          his filmed throw (the table's "throw", as his grenade's), let go on the clip's tic 31.
//   WHILE IT IS OUT    his shield cannot turn a shot back: it is the same disc (shield.zs asks SawAway).
//   HOW IT LIES IN THE AIR   flat to its flight (pitch and roll 0). Not looked at: a picture has to say.
// Menu: His Saw Throw.

class RSQCO_Saw : Actor
{
	RSQCO_Marine boss;
	Actor quarry;
	int phase;                      // 0 out, 1 in it, 2 home
	int age, blind, inTics;
	double cruise;
	Vector3 inOfs;
	// RSQ ShieldSaw's settings, as they stood when it was thrown
	double cutScale, glance, gain, top, homeSpeed, catchIn;
	int fodder, mid, inFor, inDps;
	bool tiers;

	Default
	{
		Radius 10;
		Height 6;
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+DONTSPLASH
		+NOTONAUTOMAP
		+NOTELEPORT
		RenderStyle "Normal";
	}
	States
	{
	Spawn:
		SSQF ABCDEFGHIJKLMNOP 1;    // RSQ ShieldSaw's own sprite name for its disc: its MODELDEF's sixteen frames are on it
		Loop;
	}

	static double Num(Name which, double otherwise)
	{
		CVar cv = CVar.FindCVar(which);
		return cv != null ? cv.GetFloat() : otherwise;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_ChangeModel('SSQ_Disc');
		cutScale = Num("ssq_cut_damage", 1.0);
		glance = Num("ssq_glance_scale", 0.4);
		gain = Num("ssq_cruise_gain", 0.05);
		top = Num("ssq_cruise_max", 34.0);
		homeSpeed = Num("ssq_return_speed", 22.0);
		catchIn = Num("ssq_catch_radius", 24.0);
		tiers = Num("ssq_tiers", 1) != 0;
		bool brutal = Num("ssq_bd22", 1) != 0;
		fodder = brutal ? 250 : int(Num("ssq_tier_fodder", 70));
		mid = brutal ? 1200 : int(Num("ssq_tier_mid", 600));
		inFor = int(Num("ssq_embed_tics", 21));
		inDps = int(Num("ssq_embed_dps", 3));
		cruise = 20.0;
	}

	Vector3 MidOf(Actor v) { return v.pos + (0, 0, v.height * 0.5); }

	void GoHome() { phase = 2; quarry = null; }

	// what it does to what it meets (disc.zs SpecialMissileHit, without rings and upgrades)
	void Meet(Actor v)
	{
		int base = int((24 + random[RSQCO_Shot](0, 20)) * cutScale);
		int size = max(v.SpawnHealth(), v.health);
		bool spared = v.bBoss || boss.HisLately(v);                                     // rule 3: never its last point
		String legendName = "LDLegendaryMonsterToken", changedName = "LDLegendaryMonsterTransformed";
		class<Inventory> legend = legendName, changed = changedName;
		bool twice = legend != null && v.FindInventory(legend) != null && !(changed != null && v.FindInventory(changed) != null);
		if (!v.bNoBlood) v.SpawnBlood(MidOf(v), angle, base);
		if (tiers && !spared && !twice && !v.bBuddha && !v.bInvulnerable && !v.bNoDamage && size <= fodder)
		{
			// cut in two
			int gib = max(v.health - v.GetGibHealth() + 1, base);
			bool keep = v.bNoExtremeDeath;
			v.bNoExtremeDeath = false;
			boss.SawHurt(self, v, gib, DMG_FORCED);
			if (v != null && v.health > 0) v.bNoExtremeDeath = keep;
			A_StartSound("ssq/hit", CHAN_5);
			boss.Say("SAW cut it in two");
			GoHome();
			return;
		}
		if (tiers && !v.bBoss && size <= mid)
		{
			// the blow, then it sticks and grinds
			int dmg = spared ? min(base, v.health - 1) : base;
			if (dmg > 0) boss.SawHurt(self, v, dmg, 0);
			A_StartSound("ssq/hit", CHAN_5);
			if (v != null && v.health > 0)
			{
				phase = 1;
				inOfs = pos - v.pos;
				inTics = inFor;
				boss.Say(String.Format("SAW in it: damage %d, grinding %d tics", dmg, inFor));
				return;
			}
			boss.Say(String.Format("SAW killed it with the blow: damage %d", dmg));
			GoHome();
			return;
		}
		// big, or a boss, or Hit Tiers off: a glance
		int graze = max(1, tiers ? int(base * glance) : base);
		if (spared) graze = min(graze, v.health - 1);
		if (graze > 0) boss.SawHurt(self, v, graze, 0);
		A_StartSound("ssq/bounce", CHAN_5);
		boss.Say(String.Format("SAW glanced off: damage %d", graze));
		GoHome();
	}

	override void Tick()
	{
		if (boss == null || ++age > 350) { Destroy(); return; }                         // (10 s: it never hangs in a map)
		if (isFrozen()) return;
		if (phase == 0)
		{
			if (quarry == null || quarry.health <= 0) GoHome();
			else
			{
				cruise = min(top, cruise * (1.0 + gain));
				Vector3 to = MidOf(quarry) - pos;
				double left = to.Length();
				if (left <= cruise + quarry.radius)
				{
					Vector3 from = left > 0.01 ? to / left : (cos(angle), sin(angle), 0);
					SetOrigin(MidOf(quarry) - from * min(quarry.radius, left), true);
					Meet(quarry);
				}
				else if (!CheckSight(quarry) && ++blind > 3) GoHome();                  // a wall has come between
				else
				{
					angle = atan2(to.y, to.x);
					SetOrigin(pos + to / left * cruise, true);
				}
			}
		}
		else if (phase == 1)
		{
			if (quarry == null || quarry.health <= 0 || inTics <= 0) GoHome();
			else
			{
				SetOrigin(quarry.pos + inOfs, true);
				inTics--;
				if (inTics % 3 == 0)
				{
					int grind = inDps * 3;
					if (quarry.bBoss || boss.HisLately(quarry)) grind = min(grind, quarry.health - 1);
					if (grind > 0) boss.SawHurt(self, quarry, grind, 0);
					A_StartSound("ssq/grind", CHAN_5, 0, 0.8);
				}
			}
		}
		if (phase == 2)
		{
			Vector3 to = boss.HookHand() - pos;
			double left = to.Length();
			if (left <= max(homeSpeed, catchIn)) { boss.SawCaught(); Destroy(); return; }
			angle = atan2(to.y, to.x);
			SetOrigin(pos + to / left * homeSpeed, true);
		}
		Super.Tick();                   // (its spin: the states' sixteen frames, a tic each. It has no speed of its own: it is put where it goes)
	}
}

extend class RSQCO_Marine
{
	const SAW_NEAR = 160.0;         // nearer than this his gun, his blade or his fist has it
	const SAW_FAR = 640.0;
	const SAW_EVERY = 280;          // tics: 8 s
	const SAW_RATE = 1.5;           // as his grenade's throw (NADE_RATE)
	const SAW_LETGO = 31.0;         // the clip's tic on which the hand lets go (NADE_LETGO)
	const SAW_WIND = 12;            // tics from deciding to letting go, with no filmed throw to time it by
	const SAW_LONGEST = 45;

	RSQCO_Saw sawOut;               // his disc, while it is out of his hand
	Actor sawAt;                    // at what
	int sawWind;                    // tics left of his arm going back and through
	bool sawSwing;
	int sawNext, nSaw, nSawBack;
	transient CVar cvSawThrow;

	bool SawOn()
	{
		if (hand == null || hand.series == null || !hand.series.has[RSQCO_Series.M_SAW] || leader == null) return false;
		if (!ToysOn()) return false;
		if (cvSawThrow == null) cvSawThrow = CVar.FindCVar("rsqco_sawthrow");
		return cvSawThrow == null || cvSawThrow.GetBool();
	}

	// (shield.zs asks: the disc that is in the air is not on his arm)
	bool SawAway() { return sawOut != null || sawWind > 0; }

	// does the straight line from him to this spot pass in front of your gun?
	bool SawCrossesYou(Vector2 spot)
	{
		for (int k = 1; k <= 6; k++) if (InYourFire(pos.xy + (spot - pos.xy) * (k / 6.0))) return true;
		return false;
	}

	bool SawWanted()
	{
		int now = level.maptime;
		if (now < sawNext || sawOut != null || !SawOn() || isDown || !OnFloor() || nadeWind > 0) return false;
		if (body == null || body.shotOn || now < shieldUntil) return false;
		if (foe == null || foeSeen != now || !Hostile(foe) || HisLately(foe)) return false;
		if (Gun().shot == RSQCO_Gun.S_MELEE) return false;
		double gap = Distance2D(foe);
		if (gap < SAW_NEAR || gap > SAW_FAR || SawCrossesYou(foe.pos.xy)) return false;
		return CheckSight(foe);
	}

	// the disc's damage, his way: with Credit on the kill is yours
	void SawHurt(Actor disc, Actor v, int dmg, int flags)
	{
		if (v == null || dmg <= 0) return;
		if (cvCredit == null) cvCredit = CVar.FindCVar("rsqco_credit");
		Actor by = (cvCredit == null || cvCredit.GetBool()) ? Actor(leader) : Actor(self);
		v.DamageMobj(disc, by, dmg, 'Saw', flags);
		if (v == null || v.health <= 0) nKills++;
	}

	void SawThrow()
	{
		int now = level.maptime;
		sawNext = now + SAW_EVERY;
		Actor v = sawAt;
		sawAt = null;
		if (v == null || !Hostile(v) || SawCrossesYou(v.pos.xy)) { Say("SAW not thrown: it had gone, or you stepped in"); return; }
		sawOut = RSQCO_Saw(Spawn("RSQCO_Saw", HookHand(), NO_REPLACE));
		if (sawOut == null) return;
		LevelShot(sawOut, Gun());       // what it cuts pays the gun in his hands, as his blows do (it paid yours: seen 2026-12-24)
		sawOut.boss = self;
		sawOut.quarry = v;
		sawOut.angle = AngleTo(v);
		nSaw++;
		A_StartSound("ssq/throw", CHAN_AUTO);
		Say(String.Format("SAW thrown at %s, %d off", v.GetClassName(), Distance2D(v)));
	}

	void SawCaught()
	{
		sawOut = null;
		sawNext = max(sawNext, level.maptime + 35);
		nSawBack++;
		A_StartSound("ssq/catch", CHAN_AUTO);
		Say("SAW back in his hand");
	}

	void SawEnd()
	{
		if (sawOut != null) sawOut.Destroy();
		sawOut = null;
		sawWind = 0;
	}

	// Called once a tic after Fight(). True while his arm is going back and through: the caller leaves him where he stands.
	bool SawTick()
	{
		int now = level.maptime;
		if (sawWind > 0)
		{
			sawWind--;
			vel.xy = (0, 0);
			if (sawAt != null) { wantYaw = AngleTo(sawAt); angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0); }
			nextShot = max(nextShot, now + 2);
			bool letGo = sawWind == 0;
			if (sawSwing && body != null && body.ArmIn("throw") && body.ShotAt() >= SAW_LETGO) letGo = true;
			if (sawSwing && (body == null || !body.ArmIn("throw"))) { sawWind = 0; sawSwing = false; sawAt = null; sawNext = now + 35; return false; }      // the move was cut (a dive): nothing thrown
			if (letGo) { sawWind = 0; sawSwing = false; SawThrow(); return false; }
			return true;
		}
		if (!SawWanted()) return false;
		sawAt = foe;
		sawWind = SAW_WIND;
		sawSwing = body.DoArm("throw", AngleTo(foe), SAW_RATE);
		if (sawSwing) sawWind = SAW_LONGEST;
		vel.xy = (0, 0);
		return true;
	}
}
