// ============================================================================
// RSQ Optimization: THE FIRE SKY OF DOOM 64: UNSEEN EVIL (2026-12-22, owner: "I'm not leaving it out"). Its D64UE_FireSkyThinker works a fire
// of 64 x 128 cells out in script, a call a cell, and draws each cell as a square of its own into the sky's picture, every second tic, on every
// map: 83% of all its game logic, and 8,192 squares to draw, also on the maps that never show it. And in QuestZDoom's VR nobody can see it:
// the engine marks what Dim draws as "outside the 2D plane" when VR is on (v_draw.cpp:1742) and leaves that out of every picture a script
// draws (hw_draw2d.cpp:127), so the sky stays black (the rig, with and without this pack; the source of tag qzd17.3).
// Light Fire Sky (rsqgo_lfx_sky): the thinker rests, and where the map shows the fire sky (its terraformer.zsc puts "textures/d64/skybox_fire"
// there) ours is hung in its place: the same rule, colors, speed and place in the sky, 128 ready frames that repeat without a seam
// (tools/gen_firesky.py), picked by a small shader (shaders/rsqgo/firesky.fp, GLDEFS.firesky). No script and no drawing at all.
// A picture only: it touches nothing of the game but the dice that thinker threw (one stream, alike on every machine).
// ============================================================================
extend class RSQGO_Manager
{
	transient bool fsLooked;
	transient Class<Thinker> fsCls;
	transient TextureID fsOurs, fsSky;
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
				fsOurs = TexMan.CheckForTexture("textures/rsqgo/fireskybox", TexMan.Type_Any);
				fsSky = TexMan.CheckForTexture("textures/d64/skybox_fire", TexMan.Type_Any);
			}
		}
		// (not in the first tics: put to sleep before its PostBeginPlay it would never get one, and break when the switch wakes it)
		if (!fsCls || level.maptime < 8 || now % 7 != 1 || !fsOurs.IsValid() || !fsSky.IsValid()) return;
		if (!rsqgo_lfx_sky)
		{
			if (fsT) { fsT.ChangeStatNum(Thinker.STAT_DEFAULT); fsT = null; }
			if (level.skytexture1 == fsOurs) level.ChangeSky(fsSky, level.skytexture2);
			return;
		}
		if (!fsT)
		{
			fsT = Thinker(ThinkerIterator.Create(fsCls, Thinker.STAT_DEFAULT).Next());
			if (fsT) fsT.ChangeStatNum(STAT_PARKED_ACTOR);
		}
		if (level.skytexture1 == fsSky) level.ChangeSky(fsOurs, level.skytexture2);
	}
}
