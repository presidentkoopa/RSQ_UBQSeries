// RSQ Texture Lights: what a lamp looks like, and only near a player.

extend class RSTL_Handler
{
	clearscope int HaloBudget() { return clamp(rstl_halos, 0, 400); }
	clearscope int LightBudget() { return clamp(rstl_lightcount, 0, 64); }

	// The nearest player's distance, squared (flat), to a lamp.
	double Near2(int i)
	{
		double best = 1e18;
		for (int p = 0; p < MAXPLAYERS; p++)
		{
			if (!playeringame[p] || !players[p].mo) continue;
			double dx = players[p].mo.pos.x - rX[i], dy = players[p].mo.pos.y - rY[i];
			double d = dx * dx + dy * dy;
			if (d < best) best = d;
		}
		return best;
	}

	// How lit the lamp is: its own sector's light. A lamp in a room whose lights are out is nearly out.
	double Lit(int i)
	{
		int ll = level.sectors[rSec[i]].lightlevel;
		return clamp((ll - 80) / 120.0, 0.12, 1.0);
	}

	// A wall lamp gets a halo on the wall. A ceiling lamp gets a pool of light on the floor under it (or, with pools
	// off, a halo on the ceiling). A lit floor gets nothing of its own: it only feeds the dynamic lights.
	bool Wants(int fl)
	{
		if (!(fl & F_FLAT)) return rstl_glow;
		if (fl & F_CEIL) return rstl_pools || rstl_glow;
		return false;
	}

	void Show(int i)
	{
		int fl = rFlags[i];
		if (rHalo[i] || !Wants(fl)) return;
		if (nHalo >= HaloBudget()) { denied++; return; }
		double bright = clamp(rstl_bright, 0.1, 2.0) * rStr[i] * Lit(i);
		Color col = rCol[i];
		Actor a;
		double size, alpha;
		if (!(fl & F_FLAT))
		{
			a = Actor.Spawn("RSTL_HaloWall", (rX[i], rY[i], rZ[i]), NO_REPLACE);
			a.angle = atan2(rNy[i], rNx[i]);
			size = min(rReach[i] * 0.9, rHalf[i] * 2);
			alpha = min(1.0, 1.15 * bright);
		}
		else
		{
			Sector s = level.sectors[rSec[i]];
			double fz = s.floorplane.ZatPoint((rX[i], rY[i]));
			double drop = rZ[i] - fz;
			if (rstl_pools && drop > 24 && drop < 400)
			{
				a = Actor.Spawn("RSTL_PoolSpot", (rX[i], rY[i], fz), NO_REPLACE);
				size = clamp(rReach[i] * 0.55 + drop * 0.3, 48, 170);
				alpha = min(0.45, 0.34 * bright * clamp(160.0 / drop, 0.35, 1.0));
			}
			else
			{
				a = Actor.Spawn("RSTL_HaloFlat", (rX[i], rY[i], rZ[i] - 0.6), NO_REPLACE);
				size = rReach[i] * 0.8;
				alpha = min(1.0, 1.15 * bright);
			}
		}
		a.SetShade(col);
		a.scale = (size / 64.0, size / 64.0);
		a.alpha = alpha;
		rHalo[i] = a; nHalo++;
	}

	void Hide(int i)
	{
		if (rHalo[i]) { rHalo[i].Destroy(); rHalo[i] = null; nHalo--; }
	}

	// A slice of the lamps a tic: near ones are shown, far ones put away, and what can change is checked (the
	// wall's texture, the room's light, a ceiling that moved).
	void Sweep()
	{
		int n = rX.Size();
		if (!n) return;
		// When more lamps are in range than may be shown, the range draws in until the nearest ones fit, and lets
		// out again when there is room: the glows you get are the ones nearest you, whatever order the map lists them.
		double on = rstl_range * rangeMul, off = on + 128;
		on *= on; off *= off;
		int todo = min(n, SWEEP_N);
		for (int c = 0; c < todo; c++)
		{
			int i = sweepAt;
			if (++sweepAt >= n)
			{
				sweepAt = 0;
				if (denied > 0) rangeMul = max(0.2, rangeMul * 0.85);
				else if (nHalo < HaloBudget() * 3 / 4) rangeMul = min(1.0, rangeMul * 1.1);
				denied = 0;
			}
			int fl = rFlags[i];
			if (fl & F_DEAD) continue;
			double d = Near2(i);
			if (d > off) { if (rHalo[i]) Hide(i); continue; }
			if (d > on) continue;
			// still the texture it was read from?
			if (fl & F_FLAT)
			{
				Sector s = level.sectors[rSec[i]];
				int which = (fl & F_CEIL) ? Sector.ceiling : Sector.floor;
				if (int(s.GetTexture(which)) != rTex[i]) { Kill(i); continue; }
				double z = which == Sector.ceiling ? s.ceilingplane.ZatPoint((rX[i], rY[i])) : s.floorplane.ZatPoint((rX[i], rY[i]));
				if (z != rZ[i]) { rZ[i] = z; Hide(i); }
			}
			else
			{
				int id = rLine[i];
				Line l = level.lines[id >> 3];
				if (int(l.sidedef[(id >> 2) & 1].GetTexture(id & 3)) != rTex[i])
				{
					// a switch was thrown, or a script changed the wall: this line's lamps are read again
					if (redo.Find(id >> 3) == redo.Size()) redo.Push(id >> 3);
					Kill(i); continue;
				}
			}
			if (!rHalo[i]) Show(i);
			else if (!Wants(fl)) Hide(i);
			else if (!(fl & F_FLAT)) rHalo[i].alpha = min(1.0, 1.15 * clamp(rstl_bright, 0.1, 2.0) * rStr[i] * Lit(i));
		}
	}

	void Kill(int i)
	{
		Hide(i);
		rFlags[i] |= F_DEAD;
		for (int k = 0; k < lightRec.Size(); k++) if (lightRec[k] == i) { lightRec[k] = -1; if (lights[k]) lights[k].args[3] = 0; }
	}

	// ---- the dynamic lights: a small pool, given to the lamps nearest a player ----
	void GiveLights()
	{
		// Real lights only when the game draws them (alone: this machine's gl_lights; in a net game every machine
		// must make the same actors, so only the mod's own switch decides).
		bool wantLights = rstl_lights && LightBudget() > 0;
		if (wantLights && !multiplayer)
		{
			let cv = CVar.FindCVar("gl_lights");
			if (cv && !cv.GetBool()) wantLights = false;
		}
		if (!wantLights)
		{
			if (lightsOn) { for (int k = 0; k < lights.Size(); k++) if (lights[k]) lights[k].Destroy(); lights.Clear(); lightRec.Clear(); lightsOn = false; }
			return;
		}
		lightsOn = true;
		int want = LightBudget();
		while (lights.Size() < want) { lights.Push(null); lightRec.Push(-1); }
		// the nearest 'want' live lamps within range: a pass that keeps the best so far (lamps in range are few)
		Array<int> pick; Array<double> pd;
		double range = rstl_range; range *= range;
		int n = rX.Size();
		for (int i = 0; i < n; i++)
		{
			if (rFlags[i] & F_DEAD) continue;
			double d = Near2(i);
			if (d > range) continue;
			int at = pick.Size();
			while (at > 0 && pd[at - 1] > d) at--;
			if (at >= want) continue;
			pick.Insert(at, i); pd.Insert(at, d);
			if (pick.Size() > want) { pick.Pop(); pd.Pop(); }
		}
		// keep the lights that are still wanted where they are; hand the rest to the newcomers
		for (int k = 0; k < want; k++)
		{
			if (lightRec[k] < 0) continue;
			int f = pick.Find(lightRec[k]);
			if (f == pick.Size()) lightRec[k] = -1; else pick[f] = -1;
		}
		int next = 0;
		for (int k = 0; k < want; k++)
		{
			if (lightRec[k] >= 0) { Tune(k); continue; }
			while (next < pick.Size() && pick[next] < 0) next++;
			if (next >= pick.Size()) { if (lights[k]) lights[k].args[3] = 0; continue; }
			lightRec[k] = pick[next++];
			int i = lightRec[k], fl = rFlags[i];
			if (!lights[k]) lights[k] = Actor.Spawn("PointLightAttenuated", (0, 0, 0), NO_REPLACE);
			Vector3 p = (rX[i] + rNx[i] * 7, rY[i] + rNy[i] * 7, rZ[i] + ((fl & F_FLAT) ? ((fl & F_CEIL) ? -8 : 8) : 0));
			lights[k].SetOrigin(p, false);
			lights[k].args[0] = (rCol[i] >> 16) & 255; lights[k].args[1] = (rCol[i] >> 8) & 255; lights[k].args[2] = rCol[i] & 255;
			Tune(k);
		}
	}

	void Tune(int k)
	{
		int i = lightRec[k];
		if (!lights[k] || i < 0) return;
		lights[k].args[3] = int(rReach[i] * clamp(rstl_bright, 0.1, 2.0) * (0.5 + 0.5 * rStr[i]) * Lit(i));
	}

	override void WorldTick()
	{
		if (!rstl_on)
		{
			if (nHalo > 0 || lightsOn) { for (int i = 0; i < rX.Size(); i++) Hide(i); bool l = lightsOn; if (l) { for (int k = 0; k < lights.Size(); k++) if (lights[k]) lights[k].Destroy(); lights.Clear(); lightRec.Clear(); lightsOn = false; } }
			return;
		}
		if (!built) { BuildSlice(); return; }
		if (redo.Size())
		{
			// a line whose texture changed: its dead lamps stay dead rows, the new texture's lamps are added
			int li = redo[redo.Size() - 1]; redo.Pop();
			DoLine(level.lines[li]);
		}
		Sweep();
		if (++lightsAt >= 12) { lightsAt = 0; GiveLights(); }
		if (rstl_debug && level.maptime % 350 == 349)
			Console.Printf("RSTL t%d: %d lamps, %d glows and pools shown, %d dynamic lights", level.maptime, nLamps, nHalo, lightsOn ? lights.Size() : 0);
	}

	// ---- shooting a lamp out ----
	override void WorldHitscanFired(WorldEvent e)
	{
		if (!rstl_on || !rstl_shoot || !built || !e.Thing || !e.Thing.player) return;
		ShotAt(e.DamagePosition);
	}

	// A shot landed at p: the showing lamp within 14 units of it, if any, goes out.
	bool ShotAt(Vector3 p)
	{
		int best = -1; double bd = 14 * 14;
		int n = rX.Size();
		for (int i = 0; i < n; i++)
		{
			if (!rHalo[i] || (rFlags[i] & F_DEAD)) continue;        // only a lamp that is showing can be shot
			double dx = rX[i] - p.x, dy = rY[i] - p.y, dz = rZ[i] - p.z;
			double d = dx * dx + dy * dy + dz * dz;
			if (d < bd) { bd = d; best = i; }
		}
		if (best < 0) return false;
		Shatter(best);
		return true;
	}

	void Shatter(int i)
	{
		Vector3 p = (rX[i], rY[i], rZ[i]);
		int fl = rFlags[i];
		Vector3 n = (rNx[i], rNy[i], 0);
		if (fl & F_FLAT) n = (0, 0, (fl & F_CEIL) ? -1 : 1);
		Kill(i);
		// the dead lamp: one dark, still mark over it
		let a = Actor.Spawn((fl & F_FLAT) ? "RSTL_DeadFlat" : "RSTL_DeadWall", p + n * 0.4, NO_REPLACE);
		if (a && !(fl & F_FLAT)) a.angle = atan2(n.y, n.x);
		S_StartSoundAt(p, "rstl/break", CHAN_AUTO, 0, 0.9, 1.2);
		// sparks: engine particles, in the lamp's own colour, thrown off the surface and falling
		FSpawnParticleParams pp;
		pp.style = STYLE_Add; pp.flags = SPF_FULLBRIGHT;
		pp.startalpha = 1; pp.fadestep = -1; pp.sizestep = -0.04;
		pp.accel = (0, 0, -0.45); pp.startroll = 0; pp.rollvel = 0; pp.rollacc = 0;
		for (int k = 0; k < 14; k++)
		{
			pp.color1 = (k & 1) ? Color(255, 255, 240, 200) : Color(255, (rCol[i] >> 16) & 255, (rCol[i] >> 8) & 255, rCol[i] & 255);
			pp.pos = p + n * 2;
			pp.vel = n * frandom[RSTL](1.5, 5) + (frandom[RSTL](-2.2, 2.2), frandom[RSTL](-2.2, 2.2), frandom[RSTL](-1, 3));
			pp.lifetime = random[RSTL](14, 30); pp.size = frandom[RSTL](1.5, 3.2);
			level.SpawnParticle(pp);
		}
	}
}

// ---- the glows: one shaded sprite each, coloured by SetShade; they sit still and run no script ----
class RSTL_HaloBase : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+NOINTERACTION
		+NOTELEPORT
		+DONTSPLASH
		+NOTONAUTOMAP
		+BRIGHT
		RenderStyle "AddShaded";
		Radius 1;
		Height 1;
	}
	States
	{
	Spawn:
		RSTH A -1;
		Stop;
	}
}
class RSTL_HaloWall : RSTL_HaloBase { Default { +WALLSPRITE } }
class RSTL_HaloFlat : RSTL_HaloBase { Default { +FLATSPRITE } }
class RSTL_PoolSpot : RSTL_HaloBase
{
	Default { +FLATSPRITE +MOVEWITHSECTOR -NOINTERACTION }
	States
	{
	Spawn:
		RSTP A -1;
		Stop;
	}
}
class RSTL_Dead : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+NOINTERACTION
		+NOTELEPORT
		+NOTONAUTOMAP
		RenderStyle "Translucent";
		Alpha 0.92;
		Scale 0.5;
		Radius 1;
		Height 1;
	}
	States
	{
	Spawn:
		RSTD A -1;
		Stop;
	}
}
class RSTL_DeadWall : RSTL_Dead { Default { +WALLSPRITE } }
class RSTL_DeadFlat : RSTL_Dead { Default { +FLATSPRITE } }
