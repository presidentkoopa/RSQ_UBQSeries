// RSQ Companion: THE MARK ON THE MONSTER HE OWES, AND HIS REVIVE BLAST (the owner, 2026-12-24 09:32: "if we are both down, i see both
// targets? ... does he have the save revive area blast as i do?"; 09:34, to adding both: "yes"). Run on the rig: notes/TO_TEST.md.
//
// THE MARK. While he is DOWN by a monster, that monster wears the THAT ONE diamond (commands.zs RSQCO_Mark: RSQ ShieldSaw's lock
// diamond in his own green). Kill it and he is up. YOURS, when you are DOWN too, is RSQ SlowMo's red crosshair. If it is one
// and the same monster it wears both.
//   WHEN YOU ARE DOWN THE WORLD IS GREY (RSQ SlowMo, downlook.zs), and a sprite's colour goes with it. The engine never greys a
//   full-bright particle: that is how RSQ SlowMo keeps its own crosshairs red (down.zs, THE LOOK). So for as long as you are
//   DOWN the same two pictures are drawn as particles and the sprite is put away.
//
// THE BLAST. When he gets up because his target died or because you reached him, RSQ Score's own revival goes off round him: its sound,
// its blast (384 over 256 units) and the fire your Revival Fire rows choose ("revivefire.friend", Score/zscript/rsscore/awards.zs).
// It is dealt in your name, so it cannot hurt you and what it kills is yours. Not when he drags himself up late, and not
// after a 1 v 1. Without RSQ Score there is none: you have none then either.
// OM_WIDE is the sprite's own width: 48 pixels at its scale of 0.35.

extend class RSQCO_Marine
{
	const OM_WIDE = 16.8;
	Actor owedMark;
	bool youDown;                   // you are DOWN (rescue.zs HelpLook), whether or not he means to get you up
	int nBlast;

	Actor Owed() { return isDown && !downDuel && downedBy != null && downedBy.health > 0 ? downedBy : null; }

	// once a tic (marine.zs Tick)
	void MarkOwed()
	{
		Actor v = Owed();
		if (v == null) { if (owedMark != null) { owedMark.Destroy(); owedMark = null; } return; }
		Vector3 mid = v.pos + (0, 0, v.height * 0.6);
		if (youDown)
		{
			if (owedMark != null) { owedMark.Destroy(); owedMark = null; }
			OwedDots(v, mid);
			return;
		}
		if (owedMark == null) owedMark = Spawn("RSQCO_Mark", mid);
		else owedMark.SetOrigin(mid, true);
	}

	// the same two pictures the sprite is made of, as two particles just this side of the monster (as SlowMo/zscript/rsqsm/plate.zs
	// Part draws its crosshair: a particle carries a texture, and its size is its width times 7 / 5)
	private void OwedDots(Actor v, Vector3 mid)
	{
		if (leader == null) return;
		Vector2 d = leader.pos.xy - mid.xy;
		double far = d.Length();
		if (far < 1.0) return;
		mid.xy += (d / far) * min(v.radius + 2.0, far * 0.5);
		static const String RING[] = { "RQCMA0", "RQCMB0", "RQCMC0", "RQCMD0" };
		static const String CORE[] = { "RQCNA0", "RQCNB0", "RQCNC0", "RQCND0" };
		int f = (level.maptime / 3) & 3;
		OwedPart(RING[f], mid, STYLE_AddShaded);
		OwedPart(CORE[f], mid, STYLE_Add);
	}
	private void OwedPart(String tex, Vector3 where, int how)
	{
		TextureID t = TexMan.CheckForTexture(tex, TexMan.Type_Any);
		if (!t.IsValid()) return;
		FSpawnParticleParams pp;
		pp.color1 = how == STYLE_AddShaded ? Color(255, (LASER_COLOUR >> 16) & 255, (LASER_COLOUR >> 8) & 255, LASER_COLOUR & 255) : Color(255, 255, 255, 255);
		pp.texture = t;
		pp.style = how;
		pp.flags = SPF_FULLBRIGHT | SPF_NOTIMEFREEZE;
		pp.lifetime = 1;
		pp.size = OM_WIDE * 7.0 / 5.0;
		pp.pos = where;
		pp.vel = (0, 0, 0);
		pp.accel = (0, 0, 0);
		pp.startalpha = 0.95;
		pp.fadestep = 0;
		Level.SpawnParticle(pp);
	}

	void UpBlast()
	{
		if (leader == null || hand == null || hand.series == null || !hand.series.has[RSQCO_Series.M_SCORE]) return;
		let sv = RSQCO_Series.Ask("RS_ScoreService");
		if (sv == null) return;
		int did = sv.GetInt("revivefire.friend", "", leader.PlayerNumber(), 0, self);
		if (did == 1) nBlast++;
		Say(did == 1 ? "REVIVE his blast" : "REVIVE no blast: this RSQ Score has not got it");
	}
}
