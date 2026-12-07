// ============================================================================
// RSQ_Miniboss -- RANK YOU CAN SEE (2026-12-07; owner: "how do we rank up? i don't see it a lot in game and the option for
// it doesn't work"). Rank itself is rank.zs; this file only shows it.
//
//   THE NUMBER MOVES   "RANK nn" under the Boss meter (hud.zs RankLine) flashes for RS_FLASH tics whenever the whole number
//                      changes: white fading back to its colour, a "+" or "-" after it while it fades.
//   THE MAP'S TOP      at the map's ceiling (rank.zs RankCeil, Rank Ceiling on) the line reads "RANK nn MAX", and the first
//                      time a map's play is held there a toast says so ("RANK nn: TOP FOR THIS MAP"), so a good player
//                      sitting at the ceiling knows why it stopped rising (the next map raises it).
//   A NEW COLOUR       when Rank's own play moves the World Tier (rank.zs RankTick, not a Boss's step, which has its BOSS
//                      DEFEATED! / ENEMIES TIER UP! words already): RANK UP! (gold) or RANK DOWN (magenta) in the world, in
//                      front of the player, low (RSQ VisualRewards' "worldword", by name, its label key: drawn whatever
//                      Reward Words says), and a toast "RANK UP: CYAN" / "RANK DOWN: PURPLE" (its "toast"). Without
//                      VisualRewards: the HUD line's flash only.
// Rig only (l5_after), not headset-confirmed.
// ============================================================================

extend class RSQMB_Handler
{
	const RS_FLASH = 35;            // tics the HUD line flashes after the whole number moves

	transient int rsLastInt;        // the whole Rank last seen (0 before the first look: rsSeen)
	transient bool rsSeen;
	transient int rsFlashAt;        // the tic it last moved (0: never this map)
	transient int rsFlashDir;       // +1 up, -1 down
	transient bool rsAtTop;         // at (or over) this map's ceiling: play cannot raise it here
	transient bool rsTopTold;       // this map's "TOP FOR THIS MAP" toast is given
	transient double rsCeil;        // this map's ceiling (rank.zs RankCeil), worked out once a map; 0: not yet, -1: none
	transient int rsLastColourAt;   // the tic of the last RANK UP! / RANK DOWN (no two in RS_FLASH tics)

	// rank.zs RankTick, every tic with Rank on and started: one cvar read and an int compare; the ceiling once every 7 tics
	void RankShowTick(double r)
	{
		int ri = int(r);
		if (!rsSeen) { rsSeen = true; rsLastInt = ri; }
		else if (ri != rsLastInt)
		{
			rsFlashDir = ri > rsLastInt ? 1 : -1;
			rsFlashAt = max(1, level.maptime);
			rsLastInt = ri;
		}
		if (level.maptime % 7 != 3) return;
		// MapStep reads the map's name and, for ExMy and hub sets, asks which maps exist: once a map, not every look
		if (rsCeil == 0) rsCeil = MapStep() >= 0 ? RankCeil() : -1;
		let cc = RSQMB_CvKeep.Find('rsqmb_rank_ceiling');
		bool ceilOn = (!cc || cc.GetBool()) && rsCeil > 0;
		rsAtTop = ceilOn && r >= rsCeil - 0.05;
	}

	// rank.zs RankSet: a rise from play was held by the map's ceiling
	void RankAtTop(double r)
	{
		rsAtTop = true;
		if (rsTopTold) return;
		rsTopTold = true;
		RankToastAll(String.Format("info|RANK %d: TOP FOR THIS MAP", int(r)));
		if (debug) Console.Printf("RSQMB rank t%d: %.2f is this map's top (Rank Ceiling): told once", level.maptime, r);
	}

	// rank.zs RankTick: Rank's play moved the World Tier from one colour to another
	void RankShowColour(int from, int to)
	{
		if (to == from || level.maptime - rsLastColourAt < RS_FLASH) return;
		rsLastColourAt = level.maptime;
		bool up = to > from;
		String col = ColourName(to).MakeUpper();
		let s = VrService();
		int said = 0;
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (!playeringame[pn] || !players[pn].mo) continue;
			let pmo = players[pn].mo;
			if (s)
			{
				said += s.GetInt("worldword", up ? "RANK UP!|ahead|low|label|id:rsqmb.rank" : "RANK DOWN|ahead|low|label|id:rsqmb.rank", pn, 0, pmo, up ? 'gold' : 'magenta');
				s.GetInt("toast", String.Format("%s|RANK %s: %s", up ? "up" : "down", up ? "UP" : "DOWN", col), 0, 0, pmo);
			}
		}
		if (debug) Console.Printf("RSQMB rank t%d: RANK %s (%s -> %s), world word %s", level.maptime, up ? "UP!" : "DOWN", TierText(from), TierText(to),
			s ? String.Format("%d", said) : "none (no RSQ VisualRewards)");
	}

	void RankToastAll(String spec)
	{
		let s = VrService();
		if (!s) return;
		for (int pn = 0; pn < MAXPLAYERS; pn++)
			if (playeringame[pn] && players[pn].mo) s.GetInt("toast", spec, 0, 0, players[pn].mo);
	}

	// hud.zs: the line's text and colour (ui reads the handler's fields; the play side writes them)
	static ui String RankLineText(double r)
	{
		let hd = RSQMB_Handler(RSQMB_CvKeep.Handler("RSQMB_Handler"));
		String t = String.Format("RANK %d", int(r));
		if (!hd) return t;
		if (hd.rsAtTop) t = t .. " MAX";
		if (hd.rsFlashAt > 0 && level.maptime - hd.rsFlashAt < RS_FLASH) t = t .. (hd.rsFlashDir > 0 ? " +" : " -");
		return t;
	}
	static ui int RankLineRgb(double r)
	{
		int rgb = RankRGB(TierOfRank(r));
		let hd = RSQMB_Handler(RSQMB_CvKeep.Handler("RSQMB_Handler"));
		if (!hd || hd.rsFlashAt <= 0) return rgb;
		double k = 1.0 - clamp((level.maptime - hd.rsFlashAt) / double(RS_FLASH), 0.0, 1.0);   // 1 at the move, 0 after
		if (k <= 0) return rgb;
		int cr = (rgb >> 16) & 255, cg = (rgb >> 8) & 255, cb = rgb & 255;
		cr += int((255 - cr) * k); cg += int((255 - cg) * k); cb += int((255 - cb) * k);
		return (cr << 16) | (cg << 8) | cb;
	}
}
