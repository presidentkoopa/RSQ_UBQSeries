// ============================================================================
// RS_ComfortQuake.zs -- Colourful Hell's quakes, as rumble only (2026-12-12 code read; owner-approved comfort fix,
// design/COMFORT_DEFAULTS.md section 1: "nothing touches the camera").
//
// What was wrong: eleven vendored A_Quake calls (Green Demon / FireBlu Imp 2 / FireBlu Zombie 2 at 20 for 12 tics,
// Red Baron 3 at 10, the Gray Cybie 2's buff at 8 for 90 tics, the Black Chaingunner EX's 2s, and the White Arch-vile
// EX's End of Time count, 1-9 for up to 350 tics on its target). On QuestZDoom 17.3 a quake's view shake is scaled by
// r_quakeintensity, which the engine defaults to 0 for VR (r_utility.cpp:116) -- but it is the player's archived
// setting, and any player who raised it got an intensity-20 camera shake from a monster. Worse, the Gray Cybie 2's
// buff quake has a damage radius (256): the engine's quake then SHOVES every grounded player in it in a random
// direction every tic for 90 tics (DEarthquake::Tick, half the intensity as velocity) -- involuntary movement, the
// camera moving with no setting to stop it.
//
// The fix, one place: every one of those calls now comes here. Each player the original quake would have reached
// (within its tremor radius, measured flat as the engine does) gets the series' rumble route instead -- RSQ ShieldSaw's
// SSQ_Buzzer / RSQ Wheel's wr_Buzz: a silent spot that follows the player and re-issues a 2-tic QF_WAVE quake each tic,
// mult 17.5 (never negative), tremor radius 8, both hands, faded over its length. Its amplitude is the controller's at
// the default vr_quake_haptic_level (passed as amp / 3.2, RSQ DistanceGrab's feel.zs "THE NUMBERS"); a player who
// raised r_quakeintensity sees at most ~1 unit of offset, the same as every series rumble. The rumble lasts at most a
// second (a 350-tic quake would hold both controllers' channels and drop every weapon's fire buzz). No sound was lost
// (the calls passed "" / "none"). The damage radius keeps the engine's own rule, damage AND shove (RS_QuakeHurt).
//
// 2026-12-12 (owner: "bring the quake SHOVE back"): the shove is the engine's again, exactly as QZD 17.3 does it
// (a_quake.cpp DEarthquake::DoQuakeDamage, P_StartQuake's thrust multiplier 0.5, intensity clamped 0..9 by
// P_StartQuakeXYZ): every tic of the quake, each player in the game and not noclipping, within the damage radius
// (flat) and on the floor, takes 1-8 points one tic in about five, and is pushed by intensity x 0.5 at its own yaw +
// 0..255 degrees (the engine's own range), unless DONTTHRUST. The Gray Cybie 2's buff shoves again. The view still
// never shakes: the rumble above is unchanged.
//
// The same holds for Colourful Hell's 48 Radius_Quake specials (the audit listed only the A_Quakes): intensities up to
// 300 (the Arch-vile's and White Arch-vile EX's 180-300 within 900-3000 units), the stomps' damage radius 2 (128
// units: the shove again). They come through RadiusQuake below, which reads the special's arguments as the engine
// does (radii in 64-unit cells, tid 0 the caller, else every actor with that tid; its sound "world/quake" once).
// ============================================================================

class RS_ComfortQuake play
{
	const MAXTICS = 35;   // a rumble's longest life (1 s)

	// in place of the action special Radius_Quake(intensity, duration, damrad, tremrad, tid) on src
	static void RadiusQuake(Actor src, int intensity, int duration, int damrad, int tremrad, int tid)
	{
		if (!src) return;
		if (tid == 0) { Shake(src, intensity, duration, damrad * 64.0, tremrad * 64.0, true); return; }
		let it = level.CreateActorIterator(tid);
		Actor a;
		while (a = it.Next()) Shake(a, intensity, duration, damrad * 64.0, tremrad * 64.0, true);
	}

	// in place of A_Quake(intensity, duration, damrad, tremrad, sfx) called on (or by) src
	static void Shake(Actor src, double intensity, int duration, double damrad, double tremrad, bool quakeSound = false)
	{
		if (!src || intensity <= 0 || duration <= 0) return;
		double amp = clamp(0.15 + intensity * 0.045, 0.2, 1.0);   // 2 -> 0.24, 8 -> 0.51, 10 -> 0.6, 20 and up -> 1.0
		bool heard = false;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i]) continue;
			let mo = players[i].mo;
			if (!mo || mo.health <= 0) continue;
			if (src.Distance2D(mo) >= tremrad) continue;
			heard = true;
			let b = RS_QuakeRumble(Actor.Spawn("RS_QuakeRumble", mo.pos, NO_REPLACE));
			if (!b) continue;
			b.feels = mo;
			b.amp = amp;
			b.total = min(duration, MAXTICS);
			b.tleft = b.total;
		}
		if (heard && quakeSound) src.A_StartSound("world/quake", CHAN_AUTO);
		if (damrad > 0)
		{
			let h = RS_QuakeHurt(Actor.Spawn("RS_QuakeHurt", src.pos, NO_REPLACE));
			if (h) { h.spot = src; h.radius2 = damrad; h.tleft = duration; h.intensity = clamp(intensity, 0.0, 9.0); }
		}
	}
}

// the rumble at one player (wr_Buzz's pattern, both hands)
class RS_QuakeRumble : Actor
{
	Actor feels;
	double amp;
	int total, tleft;
	Default { +NOINTERACTION +NOBLOCKMAP +DONTSPLASH +NOTIMEFREEZE }
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		if (!feels || tleft <= 0) { Destroy(); return; }
		SetOrigin(feels.pos, true);
		double a = amp * tleft / double(max(1, total)) / 3.2;
		tleft--;
		A_QuakeEx(a, a, 0, 2, 0, 8, "", QF_WAVE, 17.5, 17.5, 1);
	}
	States { Spawn: TNT1 A 40; Stop; }
}

// the quake's damage radius, damage and shove (QZD 17.3 a_quake.cpp DEarthquake::Tick / DoQuakeDamage, read: every
// player in the game and not noclipping (dead too: the engine does not ask), within the radius of the quake's spot,
// flat, with its feet at or below its floor: pr_quake() < 50 deals HitDice(1) of type Quake, then the thrust).
// 2026-12-12 (owner: "bring the quake SHOVE back"): the thrust is back. random[Quake] is the engine's own pr_quake
// stream ("Quake"), so the rolls come from the same generator the engine's quake used.
class RS_QuakeHurt : Actor
{
	Actor spot;
	double radius2;
	double intensity;       // the quake's intensity, clamped 0..9 as P_StartQuakeXYZ does (X and Y alike for A_Quake)
	int tleft;
	Default { +NOINTERACTION +NOBLOCKMAP +DONTSPLASH }
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		if (!spot || tleft <= 0) { Destroy(); return; }
		tleft--;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || (players[i].cheats & CF_NOCLIP)) continue;
			let mo = players[i].mo;
			if (!mo) continue;
			if (spot.Distance2D(mo) >= radius2 || mo.pos.z > mo.floorz) continue;
			if (random[Quake](0, 255) < 50) mo.DamageMobj(null, null, random[Quake](1, 8), 'Quake');
			if (!mo || mo.bDontThrust) continue;
			// the shove: P_StartQuake's thrust multiplier 0.5, at the victim's yaw + pr_quake() degrees (0..255, as the engine)
			double an = mo.angle + random[Quake](0, 255);
			mo.vel.x += intensity * cos(an) * 0.5;
			mo.vel.y += intensity * sin(an) * 0.5;
		}
	}
	States { Spawn: TNT1 A -1; Stop; }
}
