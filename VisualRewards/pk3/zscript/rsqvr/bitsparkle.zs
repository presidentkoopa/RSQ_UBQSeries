// BIT SPARKLE (owner-approved look 2026-12-14; Bit Sparkle, rsqvr_kr_sparkle, default on): the Kill Rewards bits' pixel
// effects, in the series' one pixel style (lab/fx_lab/STYLE.md). Art: tools/gen_bit_sparkle.py (our own, drawn in code).
//   - the halo: baked into the bit's own frames (KXB?: A dim, B bright, C / D gold for a big bit); the bit picks them in
//     PostBeginPlay (RSQ_KRBit, killrewards.zs). No extra actor, no light: a sleeping bit pays nothing for it.
//   - the trail: RSQ_KRSparkle, a 5x5 additive sparkle (KXS1-KXS3), one every 3 tics while a bit flies to you (or to a
//     DOWN plate), 8 tics each: peak, small, dot.
//   - the pop: RSQ_KRSparkle as a 15x15 pixel burst (KXP1-KXP4) where a bit is picked up: 1 tic flash, 2 peak, 3, 3.
// THE CAP: at most MAX_LIVE of these at once in the level (the pops may use POP_EXTRA more: a pickup's pop is worth more
// than a trail's sparkle); counted on RSQ_KRHandler (fxLive). Frame letter = color: A health, B armor, C ammo, D ammo for
// other guns, E gold (and every big bit), F steel, G battery.
class RSQ_KRSparkle : Actor
{
	const MAX_LIVE = 48;
	const POP_EXTRA = 24;
	int age;
	bool isPop;
	RSQ_KRHandler h;
	SpriteID s0, s1, s2, s3;

	Default
	{
		+NOINTERACTION; +NOBLOCKMAP; +NOGRAVITY; +BRIGHT; +NOTONAUTOMAP; +DONTSPLASH;
		RenderStyle "Add";
		Radius 1; Height 1;
	}
	// the sprites are named here so the engine knows them (Tick picks them by stage)
	States { Spawn: KXS1 A -1; KXS2 A -1; KXS3 A -1; KXP1 A -1; KXP2 A -1; KXP3 A -1; KXP4 A -1; Stop; }

	static void Make(Actor bit, int col, bool pop)
	{
		if (!bit) return;
		let kr = RSQ_KRHandler(RSQTHP_CvKeep.Handler("RSQ_KRHandler"));
		if (!kr || kr.fxLive >= MAX_LIVE + (pop ? POP_EXTRA : 0)) return;
		Vector3 at = bit.pos + (frandom[RSQKRfx](-2, 2), frandom[RSQKRfx](-2, 2), 5.0 * bit.scale.y);
		let s = RSQ_KRSparkle(Spawn("RSQ_KRSparkle", at, NO_REPLACE));
		if (!s) return;
		kr.fxLive++;
		s.h = kr;
		s.isPop = pop;
		s.frame = clamp(col, 0, 6);
		if (pop)
		{
			s.s0 = GetSpriteIndex('KXP1'); s.s1 = GetSpriteIndex('KXP2'); s.s2 = GetSpriteIndex('KXP3'); s.s3 = GetSpriteIndex('KXP4');
			s.scale = bit.scale;
		}
		else
		{
			s.s0 = GetSpriteIndex('KXS1'); s.s1 = GetSpriteIndex('KXS2'); s.s2 = GetSpriteIndex('KXS3'); s.s3 = s.s2;
			s.vel = (0, 0, 0.35);      // drifts up a little where the bit was: a trail, not a follower
		}
		s.sprite = s.s0;
	}

	override void Tick()
	{
		if (isFrozen()) return;
		age++;
		int st;
		if (isPop)
		{
			if (age > 9) { Destroy(); return; }
			st = age <= 1 ? 0 : (age <= 3 ? 1 : (age <= 6 ? 2 : 3));
		}
		else
		{
			if (age > 8) { Destroy(); return; }
			st = age <= 2 ? 0 : (age <= 5 ? 1 : 2);
		}
		sprite = st == 0 ? s0 : (st == 1 ? s1 : (st == 2 ? s2 : s3));
		if (vel.z != 0) { Prev = pos; SetXYZ(pos + vel); }
	}

	override void OnDestroy()
	{
		if (h && h.fxLive > 0) h.fxLive--;
		Super.OnDestroy();
	}
}
