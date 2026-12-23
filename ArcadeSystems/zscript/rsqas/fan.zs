// RSQ_ArcadeSystems -- THE WALL FANS (owner 2026-12-23 12:06: "maybe a ventilation fan. check with Forge2"). Forge 2 had one (its saturn1 kit: town_fan, fan_blades,
// fan_hub), cut down to 2442 triangles by tools/arcade/forge/dressing.py. Rusted iron, a dim light behind the blades, the blades slow, and what gets through them going round on
// the floor below: one flat picture. A low hum, for who stands near.
class RSQAS_PropFan : RSQAS_Prop {}
class RSQAS_PropFanBlades : RSQAS_Prop { Default { +INTERPOLATEANGLES } }
class RSQAS_FanPool : RSQAS_HoloFlat { Default { Alpha 0.13; +INTERPOLATEANGLES } }

class RSQAS_FanToy : RSQAS_Toy
{
	const FANS = 3; const TURNS = 3.1; const LOUD = 0.34; const HEARD = 330.0;
	// the lounge's north wall; the bowling room's east wall; the bar room's north wall (its east one has gone: the lounge begins there)
	static const double FX[] = { 1386.0, 1106.0, 1098.0 };
	static const double FY[] = { 425.0, 350.0, 244.0 };
	static const double FZ[] = { 104.0, 110.0, 120.0 };
	static const double FA[] = { 270.0, 180.0, 270.0 };           // the way it looks
	static const double FW[] = { 60.0, 52.0, 44.0 };               // how wide
	Actor blade[FANS], pool[FANS];
	bool hums[FANS];

	// there is air before it, and a wall behind it
	bool Hangs(int i)
	{
		Vector2 d = (cos(FA[i]), sin(FA[i]));
		return level.IsPointInLevel(((FX[i], FY[i]) + d * 6, FZ[i])) && !level.IsPointInLevel(((FX[i], FY[i]) - d * 14, FZ[i]));
	}
	override void Lay()
	{
		for (int i = 0; i < FANS; i++)
		{
			blade[i] = pool[i] = null; hums[i] = false;
			if (!Hangs(i)) continue;
			Vector3 p = (FX[i], FY[i], FZ[i]);
			double s = FW[i] / 60.0;
			let a = Put("RSQAS_PropFan", p, FA[i]); if (a) a.scale = (s, s);
			blade[i] = Put("RSQAS_PropFanBlades", p, FA[i]); if (blade[i]) blade[i].scale = (s, s);
			Vector2 q = p.xy + (cos(FA[i]), sin(FA[i])) * 58;
			if (!level.IsPointInLevel((q, 20))) continue;
			let f = Actor.Spawn("RSQAS_FanPool", (q, level.PointInSector(q).floorplane.ZatPoint(q) + 0.7), NO_REPLACE);
			if (!f) continue;
			f.picnum = TexMan.CheckForTexture("graphics/rsqas/dress/RQDRPOOL.png", TexMan.Type_Any);
			f.scale = (s * 0.42, s * 0.42); all.Push(f); pool[i] = f;
		}
	}
	override void Wipe() { for (int i = 0; i < FANS; i++) if (blade[i]) blade[i].A_StopSound(CHAN_BODY); Super.Wipe(); }
	override void Step(RSQAS_ToyHands h)
	{
		for (int i = 0; i < FANS; i++)
		{
			let b = blade[i];
			if (!b) continue;
			double go = TURNS + 0.35 * sin(level.maptime * 0.7 + i * 90);                             // (an old motor)
			b.roll = Actor.Normalize180(b.roll + go);
			if (pool[i]) pool[i].angle = Actor.Normalize180(pool[i].angle - go);
			if ((level.maptime + i) % 12) continue;
			double d = (h.mo.pos.xy - b.pos.xy).Length();
			bool on = RSQAS_AmbienceToy.Wanted() && d < (hums[i] ? HEARD + 30 : HEARD);
			if (on && (!hums[i] || !b.IsActorPlayingSound(CHAN_BODY))) b.A_StartSound("rsqas/fan_hum", CHAN_BODY, CHANF_LOOP | CHANF_TRANSIENT, LOUD, ATTN_NORM, 1.0 - 0.03 * i);
			else if (!on && hums[i]) b.A_StopSound(CHAN_BODY);
			hums[i] = on;
		}
	}
}
