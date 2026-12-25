// RSQ Companion: HIS OWN HOOK AND KICK (the rest of work order F1: "he hooks after you, and hooks a monster for a kick
// of his own"). Run on the rig: notes/TO_TEST.md.
//
// WITH RSQ GRAPPLE LOADED, now and then he throws his claw at the monster he is fighting, is pulled to it, and ARRIVING
// IS THE KICK, as your own hook does it (the owner's rule for RSQ Grapple, core.zs head, 2026-11-24: "if i grapple a
// monster i fly to it and kick off"; nothing is pulled to him). Then he kicks off it, back and up, and lands shooting.
//
// WHAT IS RSQ GRAPPLE'S, number for number (read 2026-12-23: Grapple/zscript/rsqgr/core.zs; nothing of it is changed):
//   the claw and the chain    his own claw actor with jpalomo's pictures and RSQ Grapple's link, as hook.zs has them
//   the claw's speed, reach   40 units a tic, 780 units
//   the pull                  a twelfth of the distance a tic, never under 20 (StartPull: max(PULL_MIN, dist / 12))
//   where he is pulled to     its edge on his side, his middle at its middle (FacePoint)
//   arriving                  touching it, or a tic's pull from it, or blocked by it (TickPull, Touching)
//   blocked                   no nearer for 6 tics, or 70 tics on the chain: it ends and he falls, slowed (PullLeft)
//   the kick                  30 damage of type Melee with no thrust of the engine's (KICK_DAMAGE, KickDamage)
//   the knock back            4 units a tic away and 3 up, times 100 over its Mass (0.1 to 1.5) (Kick, Heft)
//   the stagger               its Pain state held 15 tics (KICK_STAGGER, Stagger), and with RSQ Melee its chicks and
//                             stars round the head for as long (RSQML_Service "dizzy")
//   the yellow cross          RSQ Melee's RSQML_Burst4 in the kick's gold 0xFFC83C, half as big again; no RSQ Melee, none
//   the kick-off              8 units a tic away from it (KICK_OUT)
//   the sounds                rsqgr/fire, rsqgr/hit/flesh on the bite, rsqgr/loop on the pull, rsqgr/whoosh 4 tics
//                             from its face, rsqgr/kick
// WHAT HE DOES NOT GET, because they are yours: the word KICK!, slow motion, a kick-chain, a score. His kick is not
// written into RSQ Grapple's record of kicks either, so it does not set off a tandem of his own (tandem.zs).
//
// WHAT IS THIS LANE'S, and none of it tried:
//   WHICH MONSTER   his own foe, in sight, standing on a floor, HKK_NEAR to HKK_FAR from him, within HKK_YOU of you,
//                   no more than HKK_STEP above or below him. NOT a boss, NOT a guarded miniboss (RSQ Miniboss's ward,
//                   asked as RSQ Grapple asks), NOT a monster you have hurt lately (rule 3: yours is yours), NOT one in
//                   front of your gun (he never crosses your line of fire).
//   HOW OFTEN       HKK_EVERY tics apart at the least, and not when he is under HKK_HEALTH, down, told to stay, in the
//                   air, in another move, holding a saw (he walks in with that), or when you have just hooked away
//                   (then his hook follows you: hook.zs comes first).
//   HIS BOOT        the filmed kick (the table's "kick", CMU 143_24) is started as the claw bites, at the pace that
//                   puts the foot's fastest tic (melee.zs ML_KICK_AT) on the tic he arrives.
//   THE KICK-OFF'S RISE   his own jump (JUMP_Z), not your 1.5 metres: he has no chain of kicks to hang in the air for.
// Rule 3 holds at the kick too: a monster you hurt while he flew is left on one point of health. With Credit on the
// kill is yours. Menu: His Hook Kick. With RSQ Grapple not loaded none of this runs.

extend class RSQCO_Marine
{
	const HKK_NEAR = 200.0;         // nearer than this he shoots it or walks in
	const HKK_FAR = 600.0;          // (the claw reaches 780)
	const HKK_YOU = 400.0;          // the monster is no further than this from you
	const HKK_STEP = 96.0;          // ...and no more than this above or below him
	// HKK_EVERY (a setting now: tune.zs) was 350;          // tics: 10 s
	const HKK_HEALTH = 50;
	const HKK_DAMAGE = 30;          // RSQ Grapple's KICK_DAMAGE
	const HKK_STAGGER = 15;         // its KICK_STAGGER
	const HKK_OUT = 8.0;            // its KICK_OUT
	const HKK_PULL_MIN = 20.0;      // its PULL_MIN
	const HKK_LONGEST = 70;         // its 70 tics
	const HKK_KEEP = 16.0;          // its PULL_KEEP, PULL_KEEP_UP, PULL_KEEP_DOWN
	const HKK_KEEP_UP = 4.0;
	const HKK_KEEP_DOWN = 8.0;
	const HKK_GOLD = 0xFFC83C;      // its RGB_KICK

	int hkkPhase;                   // 0 none, 1 his claw is flying at it, 2 he is on the chain
	int hkkTic, hkkNext, hkkStuck, nHookKick;
	Actor hkkAt;                    // the monster
	Vector3 hkkClaw;                // where the claw is
	double hkkSpeed, hkkBest;
	bool hkkWhoosh;
	transient CVar cvHookKick;

	Vector3 HkkMid(Actor v) { return v.pos + (0, 0, v.height * 0.5); }

	// RSQ Grapple's FacePoint: its edge on his side, his middle at its middle
	Vector3 HkkFace(Actor v)
	{
		Vector2 d = pos.xy - v.pos.xy;
		if (d.Length() < 1.0) d = (-cos(angle), -sin(angle));
		Vector2 spot = v.pos.xy + d.Unit() * (v.radius + radius + 2.0);
		return (spot, max(v.pos.z + v.height * 0.5 - height * 0.5, v.floorz));
	}

	// RSQ Grapple's MinibossGuarded, asked the same way, by name
	bool HkkGuarded(Actor v)
	{
		String wardName = "RSQMB_Ward";
		class<Inventory> ward = wardName;
		if (ward == null || v.FindInventory(ward) == null) return false;
		Service mb = RSQCO_Series.Ask("RSQMB_Service");
		return mb != null && mb.GetInt("invulnerable", "", 0, 0, v) == 1;
	}

	// DOWN AGAIN, THE WAY HE CAME (launch squad2, 2026-12-25, MAP13: he kicked an imp in a window niche 96 up, then stood in it for five seconds, walls between him and
	// you, till he was put beside you). He was in the air from there to here, so back is open: he walks off its edge, and your trail is his again.
	Vector3 hkkFrom; bool hkkUp, hkkTop; int hkkUpTic, nHkkDown;
	bool HkkDown()
	{
		if (!hkkUp || hkkPhase != 0) return false;
		if (!OnFloor()) return false;
		if (pos.z > hkkFrom.z + MaxStepHeight) hkkTop = true;
		Vector2 d = hkkFrom.xy - pos.xy;
		double left = d.Length();
		int now = level.maptime;
		if (pos.z <= hkkFrom.z + MaxStepHeight || left < 16.0 || isDown || staying || now > hkkUpTic + 245)
		{
			if (hkkTop && pos.z <= hkkFrom.z + MaxStepHeight) { nHkkDown++; Say("HOOKKICK he is down again"); }
			hkkUp = false;
			HallTrail();
			return false;
		}
		// (the kick, and what he hits it with after, first)
		if ((body != null && body.shotOn) || (foe != null && foeSeen >= now - 9 && Distance2D(foe) < 96.0 && abs(foe.pos.z - pos.z) < 48.0)) return false;
		vel.xy = d / left * 8.0;
		wantYaw = atan2(d.y, d.x);
		angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		wantLook = LookNow(); wantGesture = 1;
		SqDone(true);
		return true;
	}

	bool HkkWanted()
	{
		if (hand == null || hand.series == null || !hand.series.has[RSQCO_Series.M_GRAPPLE] || leader == null) return false;
		if (cvHookKick == null) cvHookKick = CVar.FindCVar("rsqco_hookkick");
		if (cvHookKick != null && !cvHookKick.GetBool()) return false;
		int now = level.maptime;
		if (now < hkkNext || now < hookNext || hookPhase != 0 || isDown || staying || !OnFloor() || health < HKK_HEALTH) return false;
		if (body == null || body.shotOn || leader.health <= 0) return false;
		if (heDown || duelOn || foe == null || foeSeen < now - 1 || !Hostile(foe) || foe.bBoss || HisLately(foe) || !BnMay(BNA_AWAY)) return false;
		// (foeSeen is last tic's: this runs before he thinks. He saw it then.)
		if (Gun().shot == RSQCO_Gun.S_MELEE) return false;
		if (foe.pos.z > foe.floorz + 8.0 || abs(foe.pos.z - pos.z) > HKK_STEP) return false;
		double gap = Distance2D(foe);
		if (gap < HKK_NEAR || gap > HKK_FAR || (lsCue == "" && foe.Distance2D(leader) > HKK_YOU)) return false;      // (a lesson is shown wherever you stand: lessons.zs)
		if (InYourFire(foe.pos.xy) || InYourFire((pos.xy + foe.pos.xy) * 0.5)) return false;
		if (HkkGuarded(foe) || HookWanted()) return false;
		return CheckSight(foe);
	}

	// it ends with no kick: he keeps a little of his speed and falls (RSQ Grapple's PullLeft)
	void HkkDrop(String why)
	{
		bool flown = hkkPhase == 2;
		hkkPhase = 0;
		hkkAt = null;
		hkkNext = level.maptime + HKK_EVERY;
		HookEnd(why);
		if (flown)
		{
			double fast = vel.Length();
			if (fast > HKK_KEEP) vel = vel / fast * HKK_KEEP;
			vel.z = clamp(vel.z, -HKK_KEEP_DOWN, HKK_KEEP_UP);
			if (body != null && body.ArmIn("kick")) body.shotOn = false;
			heftS = 0; heftV = 0;
			Settle();                                                                       // (he is somewhere else now: as his hook after you ends)
		}
		Say("HOOKKICK over, no kick: " .. why);
	}

	void HkkKick(Actor v)
	{
		int now = level.maptime;
		String what = v.GetClassName() .. "";
		Vector2 away = pos.xy - v.pos.xy;
		if (away.Length() < 0.5) away = (-cos(angle), -sin(angle));
		away = away.Unit();
		Vector3 hitAt = HkkMid(v) + (away * v.radius, 0);
		Actor by = HitBy();         // (you or him: hall.zs)
		int dmg = HKK_DAMAGE;
		if (Spares(v) && dmg >= v.health) dmg = max(v.health - 1, 0);      // rule 3
		int before = v.health;
		LevelBare();                                            // (levels.zs)
		if (dmg > 0) v.DamageMobj(self, by, dmg, 'Melee', DMG_THRUSTLESS);
		bool killed = v == null || v.health <= 0;
		if (!killed)
		{
			if (!v.bDontThrust)
			{
				double heavy = clamp(100.0 / max(v.Mass, 1.0), 0.1, 1.5);
				v.vel.xy -= away * 4.0 * heavy;
				v.vel.z += 3.0 * heavy;
			}
			State pain = v.FindState("Pain");                                               // RSQ Grapple's Stagger
			if (pain != null) v.SetState(pain);
			if (v != null && v.tics >= 0 && v.tics < HKK_STAGGER) v.tics = HKK_STAGGER;
			Service ml = RSQCO_Series.Ask("RSQML_Service");
			if (ml != null && v != null) ml.GetInt("dizzy", "", HKK_STAGGER, 0, v);
		}
		else nKills++;
		String burstName = "RSQML_Burst4";                                                  // (by name: RSQ Melee's)
		class<Actor> bc = burstName;
		if (bc != null)
		{
			Actor burst = Spawn(bc, hitAt, NO_REPLACE);
			if (burst != null)
			{
				burst.A_SetRenderStyle(1.0, STYLE_AddShaded);
				burst.SetShade(HKK_GOLD);
				burst.scale *= 1.5;
			}
		}
		A_StartSound("rsqgr/kick", CHAN_AUTO, CHANF_OVERLAP);
		hkkPhase = 0;
		hkkAt = null;
		hkkNext = now + HKK_EVERY;
		HookEnd("he kicked it");
		heftS = 0; heftV = 0;
		Settle();
		vel = (away * HKK_OUT, JUMP_Z);                                                     // the kick-off
		dashTic = now;                  // (his thinking lets a dodge's air carry him for 12 tics, marine.zs Think: the same here. It also means no dodge for 60 tics)
		nHookKick++;
		Say(String.Format("HOOKKICK %s health %d -> %d%s", what, before, killed ? 0 : v.health, killed ? ", a kill" : ""));
	}

	// every tic, before his hook after you and before he thinks. True: the hook has him this tic.
	bool HookKickTick()
	{
		int now = level.maptime;
		if (hkkPhase == 0)
		{
			if (!HkkWanted()) return false;
			hkkAt = foe;
			hkkClaw = HookHand();
			hookClaw = Spawn("RSQCO_Claw", hkkClaw, NO_REPLACE);
			if (hookClaw == null) { hkkAt = null; return false; }
			hookClaw.SetStateLabel("Open");
			hkkPhase = 1;
			hkkFrom = pos; hkkTop = false; hkkUp = foe.floorz > pos.z + MaxStepHeight; hkkUpTic = now;      // (HkkDown)
			hkkTic = now;
			vel.xy = (0, 0);
			A_StartSound("rsqgr/fire", CHAN_AUTO, CHANF_OVERLAP);
			Say(String.Format("HOOKKICK thrown at %s, %d off", foe.GetClassName(), Distance2D(foe)));
			return true;
		}
		Actor v = hkkAt;
		if (isDown || hookClaw == null || v == null || v.health <= 0) { HkkDrop(isDown ? "he is down" : "it is gone"); return false; }
		wantYaw = AngleTo(v);
		angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		wantLook = HkkMid(v);
		if (hkkPhase == 1)
		{
			// ---- the claw flies at it, 40 units a tic
			vel.xy = (0, 0);
			wantGesture = 2;                                                                // his left hand up: the chain runs from it
			Vector3 to = HkkMid(v) - hkkClaw;
			double left = to.Length();
			if (now > hkkTic + 20) { HkkDrop("the claw did not reach it"); return false; }  // (780 units at 40 a tic is 20 tics)
			if (left > HOOK_SPEED)
			{
				hkkClaw += to / left * HOOK_SPEED;
				hookClaw.SetOrigin(hkkClaw, true);
				HookChain(HookHand(), hkkClaw);
				lastPos = pos;
				return true;
			}
			// ---- it bites
			hkkClaw = HkkMid(v);
			hookClaw.SetOrigin(hkkClaw, true);
			hookClaw.SetStateLabel("Spawn");
			A_StartSound("rsqgr/hit/flesh", CHAN_AUTO, CHANF_OVERLAP);
			A_StartSound("rsqgr/loop", CHAN_AUTO, CHANF_OVERLAP);
			double far = (HkkFace(v) - pos).Length();
			hkkSpeed = max(HKK_PULL_MIN, far / 12.0);
			hkkBest = far;
			hkkStuck = 0;
			hkkWhoosh = false;
			hkkPhase = 2;
			hkkTic = now;
			bNoGravity = true;
			// his boot: the foot's fastest tic on the tic he arrives
			double flight = clamp(far / hkkSpeed, 4.0, 30.0);
			body.DoArm("kick", AngleTo(v), ML_KICK_AT / flight);
			Say(String.Format("HOOKKICK bit: %d units at %.1f a tic", far, hkkSpeed));
			lastPos = pos;
			return true;
		}
		// ---- on the chain
		hookClaw.SetOrigin(HkkMid(v), true);
		HookChain(HookHand(), HkkMid(v));
		Vector3 d = HkkFace(v) - pos;
		double l = d.Length();
		if (!hkkWhoosh && l <= hkkSpeed * 4.5)
		{
			hkkWhoosh = true;
			A_StartSound("rsqgr/whoosh", CHAN_AUTO, CHANF_OVERLAP);
		}
		bool touching = Distance2D(v) <= radius + v.radius + 6.0 && pos.z < v.pos.z + v.height + 8.0 && pos.z + height > v.pos.z - 8.0;
		if (touching || l <= hkkSpeed || BlockingMobj == v)
		{
			HkkKick(v);
			lastPos = pos;
			return true;                                                                    // (this tic is the kick-off's: he thinks again from the next)
		}
		if (l < hkkBest - 0.5) { hkkBest = l; hkkStuck = 0; }
		else if (++hkkStuck >= 6 || now > hkkTic + HKK_LONGEST) { HkkDrop("something is in the way"); return false; }
		vel = d / l * hkkSpeed;
		lastPos = pos;
		return true;
	}
}
