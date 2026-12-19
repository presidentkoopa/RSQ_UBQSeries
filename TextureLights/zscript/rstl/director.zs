// RSQ Texture Lights FIELD: THE LIGHTS AS A DIRECTOR, and SEE BY SOUND (owner 2026-12-19 03:51: "2 sounds cool ... 4
// sounds cool. and 1. i guess all of them").
//
// THE LIGHTS REACT. Every lamp's light is the field's, so the field can play it:
//   - (The lamps turning emergency red at 25 health or less: built, then taken out at the owner's word, 04:54.)
//   - THE POWER CAN BE PUT OUT, but only when asked: service.zs "power.out" at "x y" and "power.on" (a map's or a
//     mod's own set piece), or the test rstl_powertest. The dark runs outward 22 units a tic from the place; behind
//     its front the lamps' light, their lit pixels and halos, most of the room's own light, the walls' color bands
//     and the floor and ceiling glow are gone and the neon is at a quarter (field.glsl RF_Out, RF_Cut, RF_Power;
//     RSTLHDR column 40 of rows 250 to 252). Your own light and the sky's stay.
//   NO MONSTER DOES THIS. The first build put the power out when a boss saw a player; the owner (2026-12-19 04:50):
//   "no no no no darkness bossfights the big bosses are impossible as it is".
//
// SEE BY SOUND (rstl_echo; the style Echo): every shot sends a wide ring of pale light out through the room, 1000
// units in a second and a half, through walls as sound goes. In a black world it shows the room, and the monsters in
// it, for a moment (a ring is light: Wireframe World shows what light lands on).
extend class RSTL_Handler
{
	Array<Actor> drBoss;
	Actor drBy;
	bool drByBoss;
	double drX, drY, drFront, drAmt, drSurge;
	int drState;            // 0 on, 1 the dark is running out, 2 out, 3 coming back
	int gvEchoAt;

	void DirectorSpawn(Actor t) {}      // (bosses are no longer remembered: see DirectorTick)

	void PowerOut(Vector2 at, Actor by)
	{
		if (drState == 1 || drState == 2) return;
		drX = at.x; drY = at.y; drFront = 0; drState = 1; drBy = by; drByBoss = by != null;
	}

	void PowerOn()
	{
		if (drState != 1 && drState != 2) return;
		drState = 3; drSurge = 1.0;
		if (rstl_dynring) AddGlow(GV_RING, (drX, drY, players[consoleplayer].mo ? players[consoleplayer].mo.pos.z + 32 : 0.0), 2200, 0xFFF4D8, 70);
	}

	void DirectorTick()
	{
		drSurge = max(0.0, drSurge - 0.03);
		if (rstl_echotest == 1 && level.maptime % 50 == 0 && playeringame[0] && players[0].mo) { gvEchoAt = 0; Echo(players[0].mo.pos + (0, 0, 40)); }
		if (rstl_debug && level.maptime % 20 == 0) Console.Printf("RSTL director t%d: state %d front %d amt %.2f test %d on %d field %d", level.maptime, drState, drFront, drAmt, rstl_powertest, rstl_director, FieldMode());
		if (rstl_debug && level.maptime % 20 == 0)
		{
			let ev = Env();
			Console.Printf("RSTL air t%d: smoke %d test %d at %.0f %.0f d %.2f; sun str %d yaw %d pitch %d time %d; player %.0f %.0f ang %.0f", level.maptime, smX.Size(), rstl_smoketest, smX.Size() ? smX[0] : 0.0, smX.Size() ? smY[0] : 0.0, smX.Size() ? smD[0] : 0.0, ev ? ev.GetInt("sun.strength") : -1, ev ? ev.GetInt("sun.yaw") : -1, ev ? ev.GetInt("sun.pitch") : -1, ev ? ev.GetInt("day.time") : -1, players[0].mo ? players[0].mo.pos.x : 0.0, players[0].mo ? players[0].mo.pos.y : 0.0, players[0].mo ? players[0].mo.angle : 0.0);
		}
		if (!rstl_director || !FieldMode()) { drAmt = 0; drState = 0; return; }
		// TEST: rstl_powertest 1 puts the power out where player 1 stands; 0 brings it back
		if (rstl_powertest >= 1 && drState == 0 && playeringame[0] && players[0].mo)
		{
			let mo = players[0].mo;      // 2: from 1200 units ahead, so the dark is seen coming
			PowerOut(rstl_powertest == 2 ? mo.pos.xy + (cos(mo.angle), sin(mo.angle)) * 1200 : mo.pos.xy, null);
		}
		if (rstl_powertest < 1 && !drByBoss && (drState == 1 || drState == 2)) PowerOn();
		// NO BOSS PUTS THE POWER OUT (owner 2026-12-19 04:50: "no no no no darkness bossfights the big bosses are
		// impossible as it is ... plus they already do theor own thing during fights"). The first build did it for every
		// +BOSS monster and every monster of 1000 health (a Baron). The dark is only ever asked for: the service's
		// "power.out" (a map's or a mod's own set piece), or the test.
		if (drState == 1 || drState == 2)
		{
			drAmt = min(1.0, drAmt + 0.08);
			if (drState == 1) { drFront += 22; if (drFront >= 2400) drState = 2; }
			if (drByBoss && (!drBy || drBy.health <= 0)) { if (drBy) { drX = drBy.pos.x; drY = drBy.pos.y; } PowerOn(); }
		}
		else if (drState == 3)
		{
			drAmt -= 0.05;
			if (drAmt <= 0) { drAmt = 0; drState = 0; drFront = 0; }
		}
	}

	void Echo(Vector3 at)
	{
		if (!rstl_echo || !rstl_dynring || level.maptime - gvEchoAt < 5) return;
		gvEchoAt = level.maptime;
		AddGlow(GV_ECHO, at, 1000, 0xBFD8FF, 50);
	}
}
