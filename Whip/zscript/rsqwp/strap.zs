// THE WRIST LOOP (2026-12-23; the owner's pictures of the whip show it, and of bringing it: "what the fuck kind of
// question is this"). The leather strap that hangs from the ring under the handle's pommel and swings. It is RSQ
// Castlevania's (zscript/rscv/dangle.zs, its "stiff piece": a string of one; the numbers are its danglefit.zs kind 0),
// under this mod's names and hung on this mod's own handle: the ring is on the handle's line, RING_CM below its butt,
// wherever whip.zs Handle() has the handle this tic (in BD22's hand, or on the controller's line with Hand on the
// Handle off).
//
// One point pinned to the ring and one free, pulled down by gravity, kept LEN_CM apart; the strap is a small model laid
// from the one to the other. It is not free to turn about itself: its own x keeps to the hand's left, so the loop stays
// square to the handle. And it KEEPS CLEAR of the hand: it comes no nearer the handle's own line than CLEAR_COS (55
// degrees), so held pommel uppermost the loop lies over to the side and does not hang down through the fist. Worked out
// in the game's own tics, in room space, so every machine gets the same swing.
extend class RSQWP_Whip
{
	const RING_CM = 5.26;         // the ring's middle below the handle's butt, along the handle (Castlevania's forge: whip_in.py RING)
	const LOOP_CM = 7.5;          // the strap's length (danglefit.zs Len, kind 0)
	const LOOP_GROW = 1.25;       // Castlevania draws what hangs a quarter bigger (dangle.zs: "as the weapons grew, 2026-12-22")
	const CLEAR_COS = 0.5736;     // danglefit.zs ClearCos, kind 0
	const LOOP_LEAD = 1.0;        // drawn this many tics ahead by the hand's own motion (Castlevania's rscv_dangle_lead)

	RSQWP_Strap strap[NW];
	Vector3 stP[NW], stWas[NW];   // the free end, room space
	Vector3 stRootWas[NW], stPawnWas[NW];
	Vector3 hside[NW];            // the hand's left, room space, unit (whip.zs Handle: Hand on the Handle)
	double  stAng[NW];
	int     stSeen[NW];

	// b, d: the handle's butt and line this tic (room space), as whip.zs Handle() gave them
	void StrapTick(int i, PlayerPawn pmo, Vector3 b, Vector3 d)
	{
		double ps = RSQWP_Util.PS();
		bool held = byWeapon[i] && HandOnHandle(pmo);
		// cm -> room units, at the size the handle is drawn: the engine's size for a held model, or the world handle's own
		double cmk = vr_vunits_per_meter * 0.01 * (held ? vr_weaponScale : 1.0);
		double cm = cmk * LOOP_GROW;
		Vector3 root = b - d * (RING_CM * cmk);
		bool fresh = !strap[i] || level.maptime - stSeen[i] > 2 || (root - stRootWas[i]).Length() > 64;
		stSeen[i] = level.maptime;
		if (fresh) { stP[i] = root - (0, 0, LOOP_CM * cm); stWas[i] = stP[i]; }
		// DRAWN ONE TIC AHEAD (Castlevania's): the engine draws a thing between where it was last tic and where it is now, so
		// a thing set to follow the hand is always drawn one tic behind the hand's own model. So the strap is set down
		// where the hand's own motion will have carried it a tic from now. Only the hand's motion against the body.
		Vector3 pawnNow = (pmo.pos.x, pmo.pos.y, pmo.pos.z * ps);
		Vector3 lead = fresh ? (0, 0, 0) : ((root - stRootWas[i]) - (pawnNow - stPawnWas[i])) * LOOP_LEAD;
		if (lead.Length() > 24) lead = (0, 0, 0);
		stRootWas[i] = root; stPawnWas[i] = pawnNow;
		// the pawn carries the air with it: walking does not blow the strap back, a swing of the arm does
		Vector3 carry = (pmo.vel.x, pmo.vel.y, pmo.vel.z * ps);
		double floorZ = pmo.floorz * ps + 0.2;
		Vector3 keep = d;                                           // the handle's own line: the strap keeps clear of it
		Vector3 square = held && hside[i].Length() > 0.5 ? hside[i] : (0, 0, 1) cross d;
		square = square.Length() > 0.01 ? square.Unit() : (0, 1, 0);
		Vector3 v = (stP[i] - stWas[i] - carry) * 0.97 + carry;
		stWas[i] = stP[i];
		stP[i] += v;
		stP[i].z -= 0.8 * cm;                                       // 9.8 m/s2 at 35 tics a second, in cm
		for (int pass = 0; pass < 3; pass++)
		{
			Vector3 w = stP[i] - root;
			double wl = w.Length();
			if (wl > 0.0001) { stP[i] = root + w * (LOOP_CM * cm / wl); w = stP[i] - root; wl = w.Length(); }
			if (wl > 0.0001 && (w dot keep) > CLEAR_COS * wl)
			{
				Vector3 lean = w / wl - keep * ((w dot keep) / wl);     // the way it leans away from what it keeps clear of
				if (lean.Length() < 0.02) lean = (0, 0, -1) + keep * keep.z;       // dead in line: it falls over downward
				if (lean.Length() < 0.02) lean = square;
				if (lean.Length() > 0.0001) stP[i] = root + (keep * CLEAR_COS + lean.Unit() * sqrt(1.0 - CLEAR_COS * CLEAR_COS)) * wl;
			}
			if (stP[i].z < floorZ) stP[i].z = floorZ;
		}
		Vector3 a = root + lead, dd = stP[i] - root;
		double l = dd.Length();
		bool born = !strap[i];
		if (born) strap[i] = RSQWP_Strap(Actor.Spawn("RSQWP_Strap", (a.x, a.y, a.z / ps), NO_REPLACE));
		let r = strap[i];
		if (!r) return;
		r.SetOrigin((a.x, a.y, a.z / ps), !(born || fresh));
		// turned whole: its z along the swing, and its x as near the hand's left as that leaves it. The engine turns a model
		// by its angle, then its pitch, then its roll about its own x: so the angle and pitch aim the piece's x, and the roll
		// swings its z round that to where the strap hangs.
		Vector3 dn = l > 0.0001 ? dd / l : (0, 0, -1);
		Vector3 x = square - dn * (square dot dn);
		if (x.Length() > 0.05)
		{
			x = x.Unit();
			double ya = atan2(x.y, x.x), pt = -asin(clamp(x.z, -1.0, 1.0));
			double zx = dn.x * cos(ya) + dn.y * sin(ya), zy = dn.y * cos(ya) - dn.x * sin(ya);
			r.angle = ya; stAng[i] = ya;
			r.pitch = pt;
			r.roll = atan2(-zy, zx * sin(pt) + dn.z * cos(pt));
		}
		r.scale = (cm, l / LOOP_CM);
		if (born || fresh) r.ClearInterpolation();
	}

	void StrapDrop(int i)
	{
		if (strap[i]) strap[i].Destroy();
		strap[i] = null;
	}
}

// The wrist loop's one piece (MODELDEF: rsqwp_loop.md3). A rope's subclass, so every tracer that skips the rope skips it.
class RSQWP_Strap : RSQWP_Rope {}
