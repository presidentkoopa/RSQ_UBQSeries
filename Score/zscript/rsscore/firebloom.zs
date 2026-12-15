// THE REVIVAL FIRE'S FLAMETHROWER BURSTS (owner 2026-12-15 15:41: "spice up the grenades please and the revive fire", after
// RSQ Grenade took Brutal Doom 22's flamethrower glow into its blasts). Brutal Doom 22's own flame -- the FLXB animation
// drawn Add, growing as it goes, where overlapping flames add toward white -- thrown in three beats of the revival
// (revive.zs): the blast (a white-hot burst at the feet and flames racing out along every arm of the shape), the second
// wave (one flame down each arm), the finale (flames shooting up round the column). Soul fire burns them pale blue
// (AddShaded). Only the hot frames (A-L): BD's flame ends in crimson smoke (owner 15:39, the grenade's "crimson plumes").
// Brutal Doom 22 only (its art); without it the revival is as before. A look: no damage, nothing that thinks past ~12 tics.
class RS_ScoreFireBloom : Actor
{
	double grow;
	int life;

	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+DONTSPLASH
		+NOTONAUTOMAP
		+FORCEXYBILLBOARD
		RenderStyle "Add";
		Alpha 0.9;
		Scale 0.2;
	}

	static bool On()
	{
		Name n = 'FlamethrowerProjectileNew';   // by name at run time: a literal would not compile without Brutal Doom
		class<Actor> bd = n;
		return bd != null;
	}

	static RS_ScoreFireBloom Flame(Vector3 p, Vector3 v, double s, double g, bool soul)
	{
		let f = RS_ScoreFireBloom(Actor.Spawn("RS_ScoreFireBloom", p));
		if (!f) return null;
		f.vel = v;
		f.A_SetScale(s, s);
		f.grow = g;
		int skip = random[RS_ScoreBloom](0, 2);
		f.life = 12 - skip;
		for (int i = 0; i < skip && f.CurState; i++) f.SetState(f.CurState.NextState);
		if (random[RS_ScoreBloom](0, 1)) f.scale.x = -f.scale.x;
		if (soul) { f.A_SetRenderStyle(0.9, STYLE_AddShaded); f.SetShade(0x60A0FF); }
		return f;
	}

	// feet: the player's feet; beat 0 the blast, 1 the second wave, 2 the finale; base/arms/dir: the shape's arms
	static void Beat(Vector3 feet, int beat, bool soul, double base, int arms, double dir)
	{
		if (!On()) return;
		arms = max(arms, 1);
		if (beat == 0)
		{
			// the white-hot burst: a ring of big flames just off the feet (never on the player's head: low, 20 units out)
			for (int i = 0; i < 6; i++)
			{
				double a = i * 60.0 + frandom[RS_ScoreBloom](-15, 15);
				Flame(feet + (cos(a) * 20, sin(a) * 20, 6), (cos(a) * 1.5, sin(a) * 1.5, frandom[RS_ScoreBloom](0.3, 1.0)), 0.3, 0.04, soul);
			}
			// two flames racing out along each arm, low over the floor, curling the arms' way
			for (int k = 0; k < arms; k++)
				for (int j = 0; j < 2; j++)
				{
					double a = base + k * 360.0 / arms + dir * (10 + 25 * j);
					double sp = 7.0 + 3.0 * j + frandom[RS_ScoreBloom](0, 2);
					Flame(feet + (cos(a) * 16, sin(a) * 16, 4), (cos(a) * sp, sin(a) * sp, frandom[RS_ScoreBloom](0.3, 1.5)), 0.14, 0.03, soul);
				}
		}
		else if (beat == 1)
		{
			for (int k = 0; k < arms; k++)
			{
				double a = base + k * 360.0 / arms + dir * 40;
				double sp = 8.0 + frandom[RS_ScoreBloom](0, 2);
				Flame(feet + (cos(a) * 16, sin(a) * 16, 4), (cos(a) * sp, sin(a) * sp, 0.8), 0.12, 0.028, soul);
			}
		}
		else
		{
			// the finale: flames shooting up round the column (36 units out), turning the arms' way
			for (int i = 0; i < 8; i++)
			{
				double a = i * 45.0 + frandom[RS_ScoreBloom](-10, 10);
				Vector3 p = feet + (cos(a) * 36, sin(a) * 36, 8);
				Vector3 side = (-sin(a), cos(a), 0) * dir * 1.2;
				Flame(p, side + (0, 0, frandom[RS_ScoreBloom](4.0, 6.0)), 0.16, 0.032, soul);
			}
		}
	}

	override void Tick()
	{
		if (isFrozen()) return;
		SetOrigin(pos + vel, true);
		vel.xy *= 0.86;
		vel.z = vel.z * 0.92 + 0.06;   // heat rises
		double sx = abs(scale.x) + grow;
		scale.x = scale.x < 0 ? -sx : sx;
		scale.y += grow;
		life--;
		if (life < 5) alpha = max(0.0, 0.9 * life / 5.0);
		if (life <= 0) { Destroy(); return; }
		if (tics != -1 && --tics <= 0) { if (!SetState(CurState.NextState)) return; }
	}

	States
	{
	Spawn:
		FLXB ABCDEFGHIJKL 1 Bright;
		Stop;
	}
}
