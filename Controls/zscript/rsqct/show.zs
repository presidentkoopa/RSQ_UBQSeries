// THE TRAINING HALL'S THINGS TO LOOK AT (2026-12-24). The owner, 17:35: "no invented art or sound, take from the repo": the models are the series' own, set up in the room that teaches them
// (tools/classroom/showroom.py: MODELDEF.txt, show_data.zs), the signs are the break room's letters.
class RSQCT_Show : Actor
{
	double spin, bob, bobAt; Vector3 home;
	Default { Radius 4; Height 8; +NOBLOCKMAP +NOGRAVITY +DONTSPLASH +NOTONAUTOMAP +INTERPOLATEANGLES +NOINTERACTION +BRIGHT }
	States { Spawn: BAL1 A -1; Stop; }
	override void Tick()
	{
		if (spin == 0 && bob == 0) return;                       // (it stands: nothing to do)
		if (isFrozen()) return;
		angle += spin;
		if (bob != 0) { Prev = pos; bobAt += 2.4; SetOrigin((home.xy, home.z + sin(bobAt) * bob), true); }
	}
}
// a sign: a picture that hangs flat, both sides
class RSQCT_Sign : RSQCT_Show { Default { +WALLSPRITE +BRIGHT RenderStyle "Translucent"; Alpha 1.0; } States { Spawn: RQGA A -1; Stop; Names: RQGA ABCDEFGHIJKLMNOPQRSTUVWXYZ 0; RQGB ABCDEFGHIJKLMNOPQRSTUVWXYZ 0; RQGC ABCDEFGHIJKLMNOPQRSTUVWXYZ 0; Stop; } }

class RSQCT_Showroom : EventHandler
{
	override void WorldLoaded(WorldEvent e)
	{
		if (!(level.MapName ~== "RSQCLASS") || e.IsSaveGame || e.IsReopen) return;
		for (int i = 0; i < RSQCT_ShowData.N; i++)
		{
			String cn = RSQCT_ShowData.CLS[i];
			class<Actor> c = cn;
			if (!c) continue;
			Vector2 at = (RSQCT_ShowData.X[i], RSQCT_ShowData.Y[i]);
			double fz = level.PointInSector(at).floorplane.ZatPoint(at);
			let a = RSQCT_Show(Actor.Spawn(c, (at, fz + RSQCT_ShowData.Z[i]), NO_REPLACE));
			if (!a) continue;
			a.angle = RSQCT_ShowData.A[i]; a.pitch = RSQCT_ShowData.P[i]; a.roll = RSQCT_ShowData.R[i];
			a.spin = RSQCT_ShowData.SPIN[i]; a.bob = RSQCT_ShowData.BOB[i]; a.home = a.pos; a.bobAt = i * 47;
		}
		for (int i = 0; i < RSQCT_SignData.N; i++)
		{
			Vector2 at = (RSQCT_SignData.X[i], RSQCT_SignData.Y[i]);
			let a = Actor.Spawn("RSQCT_Sign", (at, RSQCT_SignData.Z[i]), NO_REPLACE);
			if (!a) continue;
			a.angle = RSQCT_SignData.A[i];
			a.sprite = Actor.GetSpriteIndex(RSQCT_SignData.SPR[i]); a.frame = RSQCT_SignData.FR[i];
		}
	}
}

// GLASS TO BREAK (his list, 2026-12-24 17:34). Breaking a line is Jekyll Grim Payne's ZSGlassBreak (github.com/jekyllgrim/ZSGlassBreak, MIT licence, CREDITS.txt), cut to what this needs;
// what breaks it here is a shot or a fist. The pane is the claw machine's glass, the pieces and the sound are RSQ Ballistics'.
class RSQCT_GlassBit : Actor
{
	double turn;
	Default { Radius 2; Height 2; Gravity 0.5; BounceType "Doom"; BounceFactor 0.3; BounceCount 3; +NOBLOCKMAP +DROPOFF +THRUACTORS +NOTELEPORT +ROLLSPRITE Scale 1.0; }
	States { Spawn: BAL1 A 105; BAL1 A 1 A_FadeOut(0.05); Wait; }
	override void Tick() { Super.Tick(); if (!isFrozen() && vel.Length() > 0.5) { angle += turn; pitch += turn * 0.7; } }
}
class RSQCT_GlassBit0 : RSQCT_GlassBit {} class RSQCT_GlassBit1 : RSQCT_GlassBit {} class RSQCT_GlassBit2 : RSQCT_GlassBit {}
class RSQCT_Glass : EventHandler
{
	const FIRST = 3000;
	const MAXN = 24;
	Array<int> panes;
	Vector3 was[2]; bool had;
	override void WorldLoaded(WorldEvent e)
	{
		if (!(level.MapName ~== "RSQCLASS") || e.IsSaveGame) return;
		panes.Clear();
		for (int n = 0; n < MAXN; n++) { let it = level.CreateLineIdIterator(FIRST + n); int i; while ((i = it.Next()) >= 0) panes.Push(i); }
	}
	static void Smash(Line l)
	{
		let s1 = l.sidedef[0]; let s2 = l.sidedef[1];
		if (!s1 || !s2 || !l.frontsector) return;
		l.flags &= ~(Line.ML_BLOCKING | Line.ML_BLOCKMONSTERS | Line.ML_BLOCK_PLAYERS | Line.ML_BLOCKEVERYTHING | Line.ML_BLOCKPROJECTILE | Line.ML_BLOCKUSE | Line.ML_BLOCKSIGHT | Line.ML_BLOCKHITSCAN);
		Vector2 d = l.delta, mid = (l.v1.p + l.v2.p) * 0.5;
		double z = l.frontsector.floorplane.ZatPoint(mid), a = atan2(d.y, d.x) + 90;
		TextureID none; none.SetNull();
		s1.SetTexture(Side.mid, none); s2.SetTexture(Side.mid, none);
		static const class<Actor> BIT[] = { "RSQCT_GlassBit0", "RSQCT_GlassBit1", "RSQCT_GlassBit2" };
		for (int i = 0; i < 26; i++)
		{
			let b = RSQCT_GlassBit(Actor.Spawn(BIT[i % 3], (l.v1.p + d * frandom[rsqct](0.08, 0.92), z + frandom[rsqct](8, 104)), NO_REPLACE));
			if (!b) continue;
			double sp = frandom[rsqct](1, 5), w = a + (random[rsqct](0, 1) ? 180 : 0) + frandom[rsqct](-25, 25);
			b.vel = (cos(w) * sp, sin(w) * sp, frandom[rsqct](0, 4)); b.angle = frandom[rsqct](0, 360); b.pitch = frandom[rsqct](0, 360); b.turn = frandom[rsqct](-18, 18);
			if (i == 0) b.A_StartSound("rsqct/glass", CHAN_AUTO, 0, 1.0, 0.8);
		}
	}
	// where a segment from p to q meets the pane, or not
	static bool Meets(Line l, Vector2 p, Vector2 q)
	{
		Vector2 d = l.delta, a = p - l.v1.p, b = q - l.v1.p;
		double sa = d.x * a.y - d.y * a.x, sb = d.x * b.y - d.y * b.x, len = d.Length();
		if (len < 1) return false;
		double t = (b.x * d.x + b.y * d.y) / (len * len);
		return t > 0 && t < 1 && (sa * sb <= 0 || abs(sb) / len < 7);
	}
	override void WorldLineActivated(WorldEvent e) {}
	override void WorldThingDestroyed(WorldEvent e)
	{
		// a shot's puff or a missile that ended at the pane (the pane stops both)
		if (panes.Size() == 0 || !e.Thing || !(e.Thing.bMISSILE || e.Thing is "BulletPuff" || e.Thing.bPUFFGETSOWNER)) return;
		Near(e.Thing.pos);
	}
	override void WorldThingSpawned(WorldEvent e)
	{
		if (panes.Size() == 0 || !e.Thing || e.Thing.bMISSILE) return;
		String n = e.Thing.GetClassName(); n = n.MakeLower();
		if (e.Thing is "BulletPuff" || n.IndexOf("puff") >= 0) Near(e.Thing.pos);
	}
	void Near(Vector3 p)
	{
		for (int i = panes.Size() - 1; i >= 0; i--)
		{
			Line l = level.lines[panes[i]];
			Vector2 d = l.delta, a = p.xy - l.v1.p; double len = d.Length();
			double t = (a.x * d.x + a.y * d.y) / (len * len);
			if (t < 0 || t > 1 || abs(d.x * a.y - d.y * a.x) / len > 14) continue;
			panes.Delete(i); Smash(l); return;
		}
	}
	override void WorldTick()
	{
		if (panes.Size() == 0) return;
		for (int k = 0; k < MAXPLAYERS; k++)
		{
			if (!playeringame[k] || !players[k].mo) continue;
			let mo = players[k].mo;
			if (!mo.OverrideAttackPosDir) return;
			Vector3 at[2]; at[0] = mo.AttackPos; at[1] = mo.OffhandPos;
			for (int h = 0; had && h < 2; h++)
			{
				if ((at[h] - was[h] - mo.vel).Length() < 3.0) continue;          // a blow, not a hand laid on it
				for (int i = panes.Size() - 1; i >= 0; i--)
				{
					Line l = level.lines[panes[i]];
					if (!Meets(l, was[h].xy, at[h].xy)) continue;
					panes.Delete(i); Smash(l);
				}
			}
			was[0] = at[0]; was[1] = at[1]; had = true;
			return;
		}
	}
}
