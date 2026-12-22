// ============================================================================
// RSQ Optimization: THE FIRE SKY OF DOOM 64: UNSEEN EVIL (2026-12-22, owner: "I'm not leaving it out"). Its D64UE_FireSkyThinker works a fire
// of 64 x 128 cells out in script, a call a cell, and draws each cell as a square of its own into the sky's picture, every second tic, on every
// map: 83% of all its game logic, and 8,192 squares to draw, also on the maps that never show it.
// Light Fire Sky (rsqgo_lfx_sky): the thinker rests. On a map whose sky is the fire one (its terraformer.zsc puts "textures/d64/skybox_fire"
// there) the same picture gets one ready-made frame every second tic: the same rule, colors and speed, worked out beforehand
// (tools/gen_firesky.py, 128 frames that repeat without a seam). On other maps nothing is drawn, for nothing is seen.
// A picture only: it touches nothing of the game but the dice that thinker threw (one stream, alike on every machine).
// ============================================================================
extend class RSQGO_Manager
{
	const FS_W = 64;
	const FS_H = 128;
	const FS_COLS = 16;
	const FS_N = 128;
	transient bool fsLooked;
	transient Class<Thinker> fsCls;
	transient TextureID fsPic, fsSky;
	transient Canvas fsCv;
	Thinker fsT;                    // saved: it rests in the save, too

	private void FsTick(int now)
	{
		if (!fsLooked)
		{
			fsLooked = true;
			String n = "D64UE_FireSkyThinker";     // a String: found at run time, or not at all
			fsCls = n;
			if (fsCls)
			{
				fsPic = TexMan.CheckForTexture("graphics/rsqgo/firesky.png", TexMan.Type_Any);
				fsSky = TexMan.CheckForTexture("textures/d64/skybox_fire", TexMan.Type_Any);
				fsCv = TexMan.GetCanvas("textures/d64/skyfire");
			}
		}
		if (!fsCls) return;
		if (!rsqgo_lfx_sky || !fsPic.IsValid() || !fsCv)
		{
			if (fsT) { fsT.ChangeStatNum(Thinker.STAT_DEFAULT); fsT = null; }
			return;
		}
		if (!fsT)
		{
			if (now % 35 != 1) return;
			fsT = Thinker(ThinkerIterator.Create(fsCls, Thinker.STAT_DEFAULT).Next());
			if (!fsT) return;
			fsT.ChangeStatNum(STAT_PARKED_ACTOR);
		}
		if ((now & 1) || !fsSky.IsValid() || (level.skytexture1 != fsSky && level.skytexture2 != fsSky)) return;
		int f = (now >> 1) % FS_N;
		Vector2 sz = TexMan.GetScaledSize(fsPic);
		int h = int(sz.y) / (FS_N / FS_COLS);
		fsCv.Dim(0, 1.0, 0, 0, FS_W, FS_H - h);
		fsCv.DrawTexture(fsPic, false, 0, FS_H - h, DTA_SrcX, (f % FS_COLS) * FS_W, DTA_SrcY, (f / FS_COLS) * h, DTA_SrcWidth, FS_W,
			DTA_SrcHeight, h, DTA_DestWidth, FS_W, DTA_DestHeight, h, DTA_TopLeft, true);
	}
}
