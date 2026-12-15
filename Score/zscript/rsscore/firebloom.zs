// THE REVIVAL FIRE'S FLAMETHROWER BURSTS (owner 2026-12-15 15:41: "spice up ... the revive fire"; 15:47: "i didn't say go
// get sgt 4s art over MINE"). Brutal Doom 22's flamethrower TECHNIQUE -- flames drawn Add, growing as they go, adding toward
// white-hot where they overlap -- on the revival fire's OWN PSX tongues (RVF1-RVF6, tools/revivefire; soul fire RVB1-RVB6),
// thrown in three beats of the revival (revive.zs): the blast (a white-hot burst at the feet and flames racing out along
// every arm of the shape), the second wave (one flame down each arm), the finale (flames shooting up round the column).
// Works with or without Brutal Doom. A look: no damage, nothing that thinks past ~12 tics.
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

	static bool On() { return true; }   // our own art: always

	static RS_ScoreFireBloom Flame(Vector3 p, Vector3 v, double s, double g, bool soul)
	{
		let f = RS_ScoreFireBloom(Actor.Spawn("RS_ScoreFireBloom", p));
		if (!f) return null;
		f.vel = v;
		f.A_SetScale(s, s);
		f.grow = g;
		f.life = 12;
		// one of the six tongue builds (thin, fat, short, medium, forked, tall), blue for soul fire, from a random frame
		Name nm = String.Format("%s%d", soul ? "RVB" : "RVF", random[RS_ScoreBloom](1, 6));
		f.sprite = GetSpriteIndex(nm);
		f.frame = random[RS_ScoreBloom](0, 15);
		if (random[RS_ScoreBloom](0, 1)) f.scale.x = -f.scale.x;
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
				Flame(feet + (cos(a) * 20, sin(a) * 20, 6), (cos(a) * 1.5, sin(a) * 1.5, frandom[RS_ScoreBloom](0.3, 1.0)), 0.5, 0.05, soul);
			}
			// two flames racing out along each arm, low over the floor, curling the arms' way
			for (int k = 0; k < arms; k++)
				for (int j = 0; j < 2; j++)
				{
					double a = base + k * 360.0 / arms + dir * (10 + 25 * j);
					double sp = 7.0 + 3.0 * j + frandom[RS_ScoreBloom](0, 2);
					Flame(feet + (cos(a) * 16, sin(a) * 16, 4), (cos(a) * sp, sin(a) * sp, frandom[RS_ScoreBloom](0.3, 1.5)), 0.3, 0.05, soul);
				}
		}
		else if (beat == 1)
		{
			for (int k = 0; k < arms; k++)
			{
				double a = base + k * 360.0 / arms + dir * 40;
				double sp = 8.0 + frandom[RS_ScoreBloom](0, 2);
				Flame(feet + (cos(a) * 16, sin(a) * 16, 4), (cos(a) * sp, sin(a) * sp, 0.8), 0.28, 0.045, soul);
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
				Flame(p, side + (0, 0, frandom[RS_ScoreBloom](4.0, 6.0)), 0.35, 0.05, soul);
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
		frame = (frame + 1) % 16;   // the tongue's 16 frames, a frame a tic
	}

	States
	{
	Spawn:
		RVF1 A -1 Bright;   // the sprite and frame are set in Flame and stepped in Tick
		Stop;
	}
}
