// RSQ Companion: HIS ROUNDS, ON HIS GUN (the owner's list; notes/LEVELLING_PLAN.md: "ammo on his gun facing the player"). Run on the rig: notes/TO_TEST.md.
//
// Two figures over the back of the gun in his hands, turned to you: what is left in it. The colors are the ones the owner chose for his own
// guns' display (Forge 2, forge2/ammo.py, 2026-12-23 05:08: "it breathes green, yellow, orange, red"): green, yellow under half, orange under a quarter, red
// for the last three; it breathes. While he loads it is not there. A gun with no magazine shows what he has for it, up to 99.
// THE FIGURES are Doom's own small ones, from the game itself (STYSNUM0 to 9): no art was made, and none is in this pack.
// Only within RN_NEAR of you: further off nobody could read it. Menu: Rounds On His Gun (rsqco_rounds). NUMBERS: this lane's.

class RSQCO_Digit : RSQCO_Part
{
	Default
	{
		+WALLSPRITE
		+BRIGHT
		RenderStyle "AddStencil";
		Alpha 0.9;
	}
	States
	{
	Spawn:
		RQCM A -1 Bright;           // (never seen: its picture is the figure, picnum)
		Stop;
	}
}

extend class RSQCO_Marine
{
	const RN_NEAR = 220.0;
	const RN_TALL = 2.6;            // map units, a figure: 10 cm
	const RN_UP = 4.2;              // over the bore
	RSQCO_Digit rnD[2];
	int rnShown;
	transient CVar cvRounds;
	transient bool rnArt;
	transient TextureID rnTex[10];

	void RoundsEnd() { for (int i = 0; i < 2; i++) { if (rnD[i] != null) rnD[i].Destroy(); rnD[i] = null; } }

	// what is left in the gun he holds; -1 nothing to show
	int RoundsLeft()
	{
		RSQCO_Gun g = Gun();
		if (g == null || g.shot == RSQCO_Gun.S_MELEE || level.maptime < loadUntil) return -1;
		if (g.mag > 0) return clamp(roundsOf == g ? rounds : g.mag + fitMore, 0, 99);       // (two figures: 200 in a Vulcanette, or 100 in the Vanilla set's chaingun, ended the game's script)
		class<Ammo> at = AmmoOf(g);
		return (at == null || g == own || g == Sidearm()) ? -1 : min(CountInv(at), 99);
	}

	// after the body is posed (marine.zs Wear)
	void RoundsPose()
	{
		if (cvRounds == null) cvRounds = CVar.FindCVar("rsqco_rounds");
		int n = -1;
		if ((cvRounds == null || cvRounds.GetBool()) && body != null && body.armed && body.gpc.Size() > 0 && body.gpc[0] != null && leader != null && Distance2D(leader) < RN_NEAR && !duelOn && !against)
			n = RoundsLeft();
		if (n < 0) { RoundsEnd(); return; }
		if (!rnArt)
		{
			rnArt = true;
			for (int i = 0; i < 10; i++) rnTex[i] = TexMan.CheckForTexture(String.Format("STYSNUM%d", i), TexMan.Type_Any);
		}
		if (!rnTex[0].IsValid()) return;
		RSQCO_Gun g = body.gun;
		int full = g.mag > 0 ? g.mag + fitMore : 50;
		Color c = n <= 3 ? Color(255, 40, 24) : n * 4 <= full ? Color(255, 140, 20) : n * 2 <= full ? Color(255, 230, 40) : Color(40, 255, 90);
		// over the middle of it, toward the muzzle: (the pieces' own place is the trigger)
		Vector3 at0 = body.gpc[0].pos, way = body.muzzle - at0;
		Vector3 spot = at0 + way * 0.18 + (0, 0, RN_UP);
		double face = atan2(leader.pos.y - spot.y, leader.pos.x - spot.x);
		Vector2 right = (sin(face), -cos(face)) * -1.0;             // your right, as you read it
		int figs = n >= 10 ? 2 : 1;
		double breath = 0.72 + 0.2 * sin(level.maptime * (n * 4 <= full ? 14.0 : 5.0));
		for (int i = 0; i < 2; i++)
		{
			if (i >= figs) { if (rnD[i] != null) { rnD[i].Destroy(); rnD[i] = null; } continue; }
			int d = figs == 1 ? n : i == 0 ? n / 10 : n % 10;
			TextureID t = rnTex[d];
			Vector2 sz = TexMan.GetScaledSize(t);
			double k = RN_TALL / max(sz.y, 1.0);
			Vector3 p = spot + (right * ((i - (figs - 1) * 0.5) * (sz.x + 1.0) * k), 0);
			if (rnD[i] == null)
			{
				rnD[i] = RSQCO_Digit(Spawn("RSQCO_Digit", p, NO_REPLACE));
				if (rnD[i] == null) return;
				rnD[i].boss = self;
			}
			rnD[i].picnum = t;
			rnD[i].Scale = (k, k);
			rnD[i].SetShade(c);
			rnD[i].Alpha = breath;
			rnD[i].angle = face;
			rnD[i].SetOrigin(p, true);
		}
		rnShown = n;
	}
}
