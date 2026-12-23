// RSQ Gadgets -- THE SPRING MINE (Mor'ladim's). Put down or thrown; it lies still a second, then its light goes red and it waits. A monster within reach
// and it jumps up on its spring and goes off at the height of a chest. Use on it takes it back.
class RSQGA_MineOut : RSQGA_Out
{
	const ARM = 40;
	const NEAR = 84.0;
	int leap;
	Default
	{
		Radius 9; Height 6;
		+MISSILE +DROPOFF +BOUNCEONACTORS +ALLOWBOUNCEONACTORS +CANBOUNCEWATER;
		BounceType "Doom"; BounceFactor 0.35; WallBounceFactor 0.35; BounceSound "rsqga/clank";
		Obituary "%o stepped on %k's spring mine.";
	}
	override class<RSQGA_Tool> Tool() { return "RSQGA_Mine"; }
	override bool MayTake() { return leap == 0; }
	override void Landed() { A_StartSound("rsqga/arm", CHAN_BODY); }
	// FLAME SETS THINGS OFF BIGGER (owner 2026-12-23): caught in a sentry's flame it goes up at once, half as much again (130 over 185 is its own)
	void Cook(RSQGA_SentryOut by)
	{
		if (bDestroyed) return;
		RSQGA_Boom.Go(self, pos + (0, 0, 30), target, 195, 278, 1.9, by);
		Ring(0xFFB050, 32, 12, 30, 7);
		Destroy();
	}
	override void Work()
	{
		if (leap > 0)			// C-H: its dome is on the way up (one model; gadgets.py `mine`)
		{
			leap++;
			frame = min(2 + leap / 2, 7);
			if (leap < 13) return;
			RSQGA_Boom.Go(self, pos + (0, 0, 30), target, 130, 185, 1.3);
			Ring(0xFFB050, 24, 9, 30, 6);
			Destroy();
			return;
		}
		if (age == ARM) { A_StartSound("rsqga/ready", CHAN_BODY); frame = 1; }
		if (age <= ARM || ((age + int(pos.x)) & 7) != 0) return;
		frame = (age & 31) < 24 ? 1 : 0;		// it blinks
		if (!Nearest(NEAR)) return;
		leap = 1; frame = 2;
		A_StartSound("rsqga/leap", CHAN_BODY);
	}
	States { Spawn: QGAM A -1; Stop; Frames: QGAM ABCDEFGH 0; Stop; }
}
