// RSQ Wheel -- wr_Rig, continued (zscript.zs holds the class's head; work order item 11, 2026-12-23: the one
// 11,534-line file split by job, moved and not rewritten).
// THE RING, PLACED: following the wrist, its size, keeping out of walls, the layout.
extend class wr_Rig
{
	//==========================================================================
	// Following the wrist
	//==========================================================================

	// 0 the instant the rig opens, 1 once it has arrived.
	//
	// Ease-out cubic. A linear grow stops dead at the ring and reads as a jump
	// cut; this decelerates into place, which is what makes it look like the
	// cards have weight rather than like a value being animated.
	private double growFactor() const
	{
		double dur = cv("wr_growtics", 6.0);
		if (dur <= 0.0) return 1.0;

		double t = clamp(mOpenTics / dur, 0.0, 1.0);
		double u = 1.0 - t;
		return 1.0 - u * u * u;
	}

	// Panels are moved by hand every tic rather than attached, because
	// AttachBillboard follows an ACTOR and the thing they need to follow is a
	// tracked hand, which is not one.
	// Geometry is read fresh every tic rather than baked at spawn, so every cvar
	// below is live: change one with the rig open and the next tic has it.
	// THE RING'S RADIUS for n cards at Size sc: the same sum layout() makes every tic (count, then the sheet's floor), so
	// the wall fit can know how big the ring will be before its cards exist.
	private double ringRadiusFor(int n, double sc) const
	{
		if (mDisc) return discR(sc);   // RSQ DISC
		double radius = cv("wr_radius", 5.0); if (radius < 0.5) radius = 5.0;
		double panelW = cardW();
		radius *= sc; panelW *= sc;
		double r = radius;
		double minR = (panelW * cellOf() * 0.5) / max(sin(180.0 / max(n, 2)), 0.05);
		if (minR > r) r = minR;
		if (cv("wr_sheet", 1.0) > 0.0)
		{
			double sheetR = panelW * sheetBy() * (SHEET_W_CARDS * sheetScale() * 0.5 + 0.5 + SHEET_GAP_CARDS);
			if (sheetR > r) r = sheetR;
		}
		return r;
	}

	// RSQ KEEP OUT OF WALLS (owner 2026-11-15: "it's huge and clips into shit since it draws from our wrist"; his pick 3).
	// The approach of RSQ VisualRewards' words (OutOfWalls, VisualRewards/pk3/zscript/rsqvr/words.zs), copied, not linked:
	// rays from the ring's centre along its own plane find the walls round it; walls, floors and ceilings stop them,
	// actors do not (wr_WallTracer). The ring is measured at its biggest: its radius plus half the picked card at
	// PICK_BIG. A wall on one side: the ring slides sideways off it. Walls on both sides (a gap narrower than the ring):
	// it steps toward your eye, never past halfway to you; still too narrow there, it shrinks to the gap (mWallK, never
	// below WALL_K_MIN) and stands in the gap's middle. The same up and down against floor and ceiling (no step: a step
	// toward the eye changes nothing about a floor). Starts from mBaseAnchor every time; shrink false keeps the size (a
	// ring whose cards are already made can only move).
	private void fitToWalls(PlayerPawn pmo, bool shrink)
	{
		mAnchor = mBaseAnchor;
		if (shrink) mWallK = 1.0;
		if (!pmo || !pmo.player || !cvBool("wr_walls", true)) return;
		double sc = cv("wr_scale", 1.0); if (sc < 0.05) sc = 1.0;
		double pw = cardW();
		double ph = cardH();
		double k = (mWallK > 0.0) ? mWallK : 1.0;
		double r = ringRadiusFor(mTypes.Size(), sc);
		// at k 1: from the centre to the ring's outer edge, across and up (the picked card is the biggest a card gets)
		double halfW = r + pw * sc * PICK_BIG * 0.5 + WALL_GAP;
		double halfH = r + ph * sc * CARD_STRETCH * PICK_BIG * 0.5 + WALL_GAP;
		double rise = cv("wr_rise", 2.0) * sc;
		Vector3 side = (cos(mAnchorYaw - 90), sin(mAnchorYaw - 90), 0);
		Vector3 eye = pmo.Pos + (0, 0, pmo.player.viewheight);
		Vector3 c = mAnchor + (0, 0, rise * k);
		bool dbg = cvBool("wr_debug", false);
		string what = "";

		// ACROSS
		double hw = halfW * k;
		double fl = wallRoom(c, -side, hw * 2.0), fr = wallRoom(c, side, hw * 2.0);
		if (fl + fr < hw * 2.0)
		{
			// both sides: toward the eye, at most halfway (OutOfWalls: twice the deeper overlap)
			Vector3 toEye = eye - c;
			double dl = toEye.Length();
			if (dl > 0.01)
			{
				double over = max(hw - fl, hw - fr);
				c += toEye / dl * min(over * 2.0, dl * 0.5);
				fl = wallRoom(c, -side, hw * 2.0); fr = wallRoom(c, side, hw * 2.0);
				what = what .. String.Format("stepped %.1f toward the eye; ", min(over * 2.0, dl * 0.5));
			}
		}
		if (fl + fr < hw * 2.0)
		{
			if (shrink)
			{
				k = max(WALL_K_MIN, min(k, (fl + fr) * 0.5 / halfW));
				hw = halfW * k;
				what = what .. String.Format("gap %.1f across: shrunk to %.2f; ", fl + fr, k);
			}
			c += side * ((fr - fl) * 0.5);   // the middle of the gap
		}
		else if (fl < hw) { c += side * (hw - fl); what = what .. String.Format("slid %.1f off the left wall; ", hw - fl); }
		else if (fr < hw) { c -= side * (hw - fr); what = what .. String.Format("slid %.1f off the right wall; ", hw - fr); }

		// UP AND DOWN
		double hh = halfH * k;
		double fd = wallRoom(c, (0, 0, -1), hh * 2.0), fu = wallRoom(c, (0, 0, 1), hh * 2.0);
		if (fd + fu < hh * 2.0)
		{
			if (shrink)
			{
				double kv = max(WALL_K_MIN, (fd + fu) * 0.5 / halfH);
				if (kv < k)
				{
					k = kv;
					what = what .. String.Format("gap %.1f floor to ceiling: shrunk to %.2f; ", fd + fu, k);
				}
				hh = halfH * k;
			}
			c.z += (fu - fd) * 0.5;
		}
		else if (fd < hh) { c.z += hh - fd; what = what .. String.Format("rose %.1f off the floor; ", hh - fd); }
		else if (fu < hh) { c.z -= hh - fu; what = what .. String.Format("dropped %.1f off the ceiling; ", hh - fu); }

		if (shrink) mWallK = k;
		mAnchor = c - (0, 0, rise * mWallK);
		// the fingertip still stops just short of the ring where it now stands (solveAnchor's reach)
		Vector3 hp = handPos(pmo, mRigHand);
		mTouchReach = max(0.0, (mAnchor - hp).Length() - cv("wr_touch", 7.0) * sc * mWallK * 1.2);
		if (dbg && (shrink || what != ""))
			Console.Printf("RSQ Wheel walls: %d cards, ring %.1f across x %.1f up at size %.2f; room left %.1f right %.1f down %.1f up %.1f; %s(moved %.1f)",
				mTypes.Size(), halfW * 2.0 * mWallK, halfH * 2.0 * mWallK, mWallK, fl, fr, fd, fu,
				what == "" ? "clear; " : what, (mAnchor - mBaseAnchor).Length());
	}

	// How far from p along dir the first wall, floor or ceiling is (actors do not count), up to len; len when none.
	private double wallRoom(Vector3 p, Vector3 dir, double len)
	{
		let sec = level.PointInSector(p.xy);
		if (!sec || len <= 0.0) return len;
		let t = new("wr_WallTracer");
		if (t.Trace(p, sec, dir, len, TRACE_NoSky | TRACE_PortalRestrict, Line.ML_BLOCKING | Line.ML_BLOCKEVERYTHING)
			&& t.Results.HitType != TRACE_HitNone && t.Results.HitType != TRACE_HitActor)
			return t.Results.Distance;
		return len;
	}

	// WHERE THE RING STANDS, worked out once per opening (openRig, before the cards are made, so the fit to the walls
	// below can size them). Lifted out of layout() unchanged but for its last lines (2026-11-15).
	private void solveAnchor(PlayerPawn pmo)
	{
		// THE RING GOES IN FRONT OF THE HAND, not around it.
		//
		// A ring of radius 5 centred on your hand is 15cm away and wrapped
		// around you: it subtends nearly 180 degrees, so reaching a card
		// meant rotating almost ninety or physically walking your arm over
		// there. That is the thing that made it feel like miles, and no
		// amount of cursor gain could fix it -- gain multiplies a rotation
		// that was always going to be enormous.
		//
		// Pushed a metre out along the aim, the whole ring subtends about
		// twenty degrees. A flick of the wrist crosses it.
		double aimY, aimP;
		[aimY, aimP] = handAim(pmo, mRigHand);
		// (asked for with the gun at his face, wr_q_parts.zs: the hand points aside then, and he looks ahead)
		if (mWantParts) { aimY = pmo.angle; aimP = clamp(-pmo.pitch, -25.0, 10.0); }

		double cp = cos(aimP);
		Vector3 ahead = (cp * cos(aimY), cp * sin(aimY), sin(aimP));

		// DON'T OPEN THE RING INSIDE A WALL. wr_forward is a distance
		// tuned in the open -- point your hand at a wall closer than
		// that (a corner, a low corridor, a locker room) and the ring
		// used to plant its centre past the wall's own face, so half
		// of it rendered on the far side of geometry the player can
		// never see through. Checked ONCE here, at the same moment
		// the anchor itself freezes (mHaveAnchor), not every tic --
		// the facing-lock fix on the token card tonight is the same
		// lesson: a live geometry re-check every tic would fight the
		// player's hand for the ring's position exactly the way live
		// re-facing fought their head.
		double wantForward = cv("wr_forward", 34.0);
		// Same guard idiom as radius/panelW/panelH below: an unset or
		// fat-fingered cvar resets to the shipped default rather than
		// doing something with 0 or a negative number. Unguarded, 0
		// collapsed the ring into the fist -- the exact failure this
		// whole block exists to prevent, just uncovered here -- and a
		// negative value put the anchor behind the player, inside
		// their own body, for the rest of the session.
		if (wantForward < 0.5) wantForward = 34.0;
		Vector3 handP = handPos(pmo, mRigHand);
		if (mWantParts) handP = (pmo.pos.xy, pmo.player.viewz);

		double clearForward = wantForward;
		// The SECTOR AT THE TRACE'S OWN START, not the player's. handP
		// can sit well away from pmo.Pos -- 20+ units even outside real
		// VR tracking -- and Trace() uses whatever sector it's handed
		// for the initial floor/ceiling/3D-floor plane tests before any
		// line is crossed. Near a doorway or a 3D-floor edge with a
		// different floor/ceiling height, pmo's own sector could answer
		// a question the trace never actually asked.
		Sector handSector = level.PointInSector((handP.X, handP.Y));
		let tracer = new("LineTracer");
		// ignoreAllActors: true -- this is a WALL check. Left at its
		// default false, the trace's actor mask is 0xFFFFFFFF (match
		// anything) with no SOLID filter underneath, so a monster, a
		// corpse, or a dropped pickup within wr_forward reported a hit
		// exactly like a wall. Because the anchor freezes once per
		// ring-open and is never rechecked, that pull-in used to
		// outlive the actor that caused it -- the ring stayed clamped
		// close for the rest of the session even after the monster
		// walked off, died, or the item was picked up.
		//
		// TRACE_PortalRestrict -- without it the trace silently crosses
		// a sector/line portal (a mirror, a window, a linked hallway)
		// and keeps going in the DESTINATION room's frame, which can be
		// rotated and offset from this one. clearForward below is a
		// plain scalar walked forward from handP in THIS room -- it has
		// no idea the trace ever left it -- so a portal within
		// wr_forward used to report a "wall" that was really on the far
		// side of the portal, and the ring still got planted straight
		// ahead in the near room, unrelated to whatever the trace
		// actually hit. Restricted, the trace simply stops AT the
		// portal instead, which the existing pull-in below already
		// treats correctly -- a portal boundary is exactly the kind of
		// thing the ring should not be planted through.
		if (tracer.Trace(handP, handSector, ahead, wantForward,
			TRACE_NoSky | TRACE_PortalRestrict, Line.ML_BLOCKING | Line.ML_BLOCKEVERYTHING, true))
		{
			// Pulled in short of the hit, not onto it, so the ring's
			// own plates (which have real thickness once drawn) don't
			// immediately re-clip the same wall they were pulled back
			// from. Floored well above zero -- a wall right in the
			// player's face still gets a ring, just a close one,
			// rather than one collapsed into their hand.
			clearForward = max(wantForward * 0.35, tracer.Results.Distance - 6.0);

			// WALL-CLAMP TELL. wr_debug only -- this fires every time
			// the anchor is pulled in, which is ordinary, not an
			// error, so it does not belong on by default the way an
			// actual fault would. Marks exactly where the trace
			// actually hit, so it is obvious at a glance whether a
			// pullback landed on real geometry, on an actor this
			// trace should be ignoring (see ignoreAllActors above --
			// if this marker keeps appearing over a monster, that is
			// the bug, not the marker), or somewhere that makes no
			// sense at all. Non-persistent, self-expiring -- purely a
			// diagnostic, never a permanent fixture.
			if (cv("wr_debug", 0.0) > 0.0)
			{
				wr_BB.AddBillboard(tracer.Results.HitPos, 6.0, 6.0,
					pmo.angle + 180, 0, wr_BB.BBF_FIXED,
					wr_BB.BB_SEAM, 0, color(255, 255, 200, 60),
					wr_BB.BBFL_NOHIT, 2.0);
			}
		}

		mAnchor     = handP + ahead * clearForward;

		// THE REACH, frozen with the anchor and for the same reason: it
		// has to be a fixed extension of the hand, not a distance
		// recomputed against the ring. Recomputed, pushing your hand
		// forward would move the fingertip and the ring's remaining gap
		// by the same amount and you could never close it.
		//
		// Set so the fingertip rests just SHORT of the card plane -- a
		// touch radius and a bit. Standing still with your arm where it
		// was therefore touches nothing; a real push forward of a few
		// centimetres is what carries it in. Derived from clearForward
		// rather than from wr_forward so a ring the wall pulled in close
		// gets a correspondingly short reach instead of a fingertip
		// parked permanently past its own cards.
		double treach = cv("wr_touch", 7.0) * ringSc();
		mTouchReach = clearForward - treach * 1.2;
		if (mTouchReach < 0.0) mTouchReach = 0.0;
		mAnchorYaw  = pmo.angle;
		mHaveAnchor = true;
		mCentrePending = false;

		// RSQ WH6 (Open on Your Gun), moved here from layout() (2026-11-15) so the wall fit below sees the ring where it
		// will really stand: the card of the gun this hand holds where the hand points. Same sum as before.
		if (cvBool("wr_centre_held", false))
		{
			int hc = heldCardIndex(pmo);
			if (hc >= 0)
			{
				double sc0 = cv("wr_scale", 1.0); if (sc0 < 0.05) sc0 = 1.0;
				double r0 = ringRadiusFor(mTypes.Size(), sc0);
				double hb = bearingForIndex(hc, mTypes.Size()) + handRollOf(pmo, mRigHand) * cv("wr_roll", 0.0);
				Vector3 vr = (cos(pmo.angle - 90), sin(pmo.angle - 90), 0);
				mAnchor -= vr * (cos(hb) * r0) + (0, 0, sin(hb) * r0 + cv("wr_rise", 2.0) * sc0);
				if (cvBool("wr_debug", false)) Console.Printf("RSQ Wheel: opened centered on card %d (bearing %.0f, radius %.1f)", hc, hb, r0);
			}
		}

		// RSQ KEEP OUT OF WALLS (owner 2026-11-15): the two side rays that only capped the ring's radius (never below what
		// its cards need, so a crowded ring still went through the wall) are replaced by fitToWalls, below: the whole
		// ring, at its biggest (the picked card at PICK_BIG), slides off a wall, steps toward the eye between two, and
		// shrinks to the gap when even that is not enough. Up and down too.
		mMaxRingR = -1.0;
		mBaseAnchor = mAnchor;
		fitToWalls(pmo, true);
	}

	private void layout(PlayerPawn pmo)
	{
		// THE TRAIL, and it is the whole mechanic rather than a side effect.
		//
		// A card welded to your hand can never be caught BY that hand -- it
		// moves exactly as fast as you do, so there is nothing to reach into.
		// Letting the formation lag means moving your hand pulls it ahead of the
		// cards, and sweeping back through them is the grab.
		//
		// The CENTRE lags, not the cards individually. Lag them separately and
		// they pile into one clump behind your hand and you catch whichever is
		// nearest, which is never twice the same. Lagging the centre keeps the
		// arc rigid, so every card holds its own direction -- pistol always
		// up-left, shotgun always up-right -- and the direction you sweep is the
		// choice you make.
		//
		// It also makes the tic rate stop mattering. Cards that are meant to
		// trail cannot be caught out for trailing.
		// THE GRID IS FROZEN, and that is the mechanic.
		//
		// It used to trail your hand, and the idea was that you could sweep back
		// into a lagging card. In practice that asks you to chase a moving target
		// fast enough to open a gap, which nobody does under fire.
		//
		// Nailing it to where your hand WAS when you opened it inverts that: the
		// targets hold still and your hand is the only thing moving. Eight fixed
		// cells around where you started, so the same weapon is always in the
		// same direction and your arm learns it. The centre is where your hand
		// already is, which is why the centre means "what I am holding" and
		// staying put means "no change".
		if (!mHaveAnchor) solveAnchor(pmo);

		// RSQ: THE RING STAYS IN VIEW (wr_follow). REMA leaves it where it opened; turned well away
		// from it (more than wr_follow degrees), it swings round the head to sit ahead again,
		// easing, so turning your body to face a threat does not leave your guns behind you.
		double follow = cv("wr_follow", 0.0);
		if (follow > 0.0 && mHaveAnchor)
		{
			Vector3 eye = (pmo.pos.xy, pmo.player.viewz);
			Vector2 rel = mAnchor.xy - eye.xy;
			double ringYaw = atan2(rel.y, rel.x);
			double off = Actor.deltaangle(ringYaw, pmo.angle);
			if (abs(off) > follow)
			{
				double turn = (off - (off > 0 ? follow : -follow)) * 0.2;
				double c = cos(turn), s2 = sin(turn);
				mAnchor = (eye.x + rel.x * c - rel.y * s2, eye.y + rel.x * s2 + rel.y * c, mAnchor.z);
				mAnchorYaw += turn;
				// RSQ KEEP OUT OF WALLS: the unfitted spot swings the same way, and the ring is fitted again there (where it
				// stands only; its size was set when its cards were made)
				Vector2 brel = mBaseAnchor.xy - eye.xy;
				mBaseAnchor = (eye.x + brel.x * c - brel.y * s2, eye.y + brel.x * s2 + brel.y * c, mBaseAnchor.z);
				fitToWalls(pmo, false);
			}
		}

		Vector3 wrist = mAnchor;

		// Every one of these is guarded. GetCVar returns null for a cvar the
		// config has never seen, and calling GetFloat on that aborts the VM --
		// which kills layout() every tic and looks precisely like the rig not
		// existing. A zero radius is the same class of failure without the
		// abort: every panel stacks inside your hand.
		// One dial that grows the whole rig -- distance, card size and reach
		// together. Scaling them independently just breaks the proportions you
		// already tuned, and "make it bigger" is one thought, not four.
		double sc = ringSc();
		if (sc < 0.05) sc = 1.0;
		if (mDisc) { discLayout(pmo, wrist, sc); return; }   // RSQ DISC

		double radius = cv("wr_radius",   5.0);
		double rise   = cv("wr_rise",     2.0);
		double tilt   = cv("wr_tilt",    12.0);
		double panelW = cardW();
		double panelH = cardH();

		if (radius < 0.5) radius = 5.0;
		if (panelW < 0.5) panelW = 4.2;
		if (panelH < 0.5) panelH = 3.0;

		radius *= sc;
		rise   *= sc;
		panelW *= sc;
		panelH *= sc;

		// The arc lies FLAT around the hand, at rise above it -- a fan you look
		// down at, not a bracelet standing across the forearm. The bracelet is
		// geometrically the more honest reading of "worn on the wrist" and it is
		// unusable: it centres the arc straight up from your hand, which puts
		// half the panels over your head and the rest behind your arm.
		//
		// Wrist ROLL survives from that attempt, as a rotation of the ring within
		// its own plane. Twisting your wrist spins the cards past your hand,
		// which is the one part of arm tracking that helps rather than hinders.
		//
		// It had been dead for a while: it fed the old arc's start angle, and
		// when the layout moved to fixed bearings the arc maths was left behind
		// computing values nothing read. It is added to the BEARING now, which
		// is where it always belonged -- one term, and the whole ring turns.
		//
		// OFF by default, and that is not timidity. A tracked controller reports
		// roll of ninety degrees or more just from how you hold it, so feeding
		// it in raw swings the ring somewhere behind you and looks exactly like
		// the rig failing to open.
		double handRoll = handRollOf(pmo, mRigHand) * cv("wr_roll", 0.0);

		int n = mIds.Size();

		// A GRID, not an arc.
		//
		// An arc cannot hold nine cards without pushing the radius to arm's
		// length: the arc length available is radius * span * pi/180, and nine
		// cards need nine card-widths of it. At any radius you would actually
		// want, they stack on top of each other -- which is what they were doing.
		//
		// A grid has no such ceiling. It packs, it never overlaps, and it scales
		// to a weapon set with fifty entries instead of nine.
		double viewYaw = pmo.angle;
		Vector3 viewRight = (cos(viewYaw - 90), sin(viewYaw - 90), 0);

		double cellW = panelW * cellOf();


		// Ring radius grows with the count so the cards never crowd: eight fit at
		// the tuned distance, twelve push out to keep the same gap between them.
		// The chord between neighbours is 2 * R * sin(180/N), and that wants to
		// stay above one card width.
		int ringCount = n;
		double ringR = radius;
		double minR = (cellW * 0.5) / max(sin(180.0 / max(ringCount, 2)), 0.05);
		if (minR > ringR) ringR = minR;

		// THE SHEET SETS A FLOOR ON THE RING.
		//
		// It stands at the centre now, so a ring tuned smaller than the sheet
		// is wide would orbit its cards straight through the panel. Half the
		// sheet, plus half a card, plus the same gap the sheet already used
		// when it sat beside the ring.
		//
		// This only ever pushes the ring OUT. wr_radius and the count-driven
		// minR above both still win when they are larger, so nothing about a
		// crowded ring changes.
		// Only while the sheet is actually there. Switched off, the ring goes
		// back to being sized by wr_radius and the card count alone.
		if (cv("wr_sheet", 1.0) > 0.0)
		{
			double sheetR = panelW * sheetBy() * (SHEET_W_CARDS * sheetScale() * 0.5 + 0.5 + SHEET_GAP_CARDS);

			// RSQ (2026-11-02): WIDTH ONLY. The ring's floor used to follow the sheet's height too, and the sheet's
			// height follows the hovered gun's row count -- so every hover resized the whole ring (rig: 11.01 with an
			// eight-row sheet, 9.87 on a two-row one; owner's headset: "the whole thing changes size when i hover
			// over a weapon"). The ring now never changes on a hover; a sheet too tall for the hole in the middle
			// shrinks itself to fit (layoutSheet), so it still never reaches into the cards above and below it.
			if (sheetR > ringR) ringR = sheetR;
		}

		// The side-trace ceiling from anchor-freeze, above. Applied LAST,
		// after the count-driven growth and the sheet's own floor, so it
		// is a genuine ceiling on the final answer rather than one more
		// input those can grow past. mMaxRingR of 0 means no wall was
		// found in either direction, so nothing is capped.
		//
		// NEVER BELOW minR, though -- that floor exists so neighbouring
		// cards don't overlap, which is worse than the wall-clip this
		// whole mechanism exists to prevent (an unreadable, physically
		// intersecting ring vs. one whose edge sits inside a wall).
		// sheetR is still allowed to lose: a ring smaller than it would
		// like beats one whose cards clip through the wall, and losing
		// against the SHEET specifically doesn't produce overlapping
		// cards, just a ring standing closer to the panel than usual --
		// the original tradeoff this comment already defended, now
		// scoped to the one floor it was actually safe for.
		if (mMaxRingR >= 0.0 && ringR > mMaxRingR) ringR = max(mMaxRingR, minR);

		// Published for RingClearance() -- anything parking beside the
		// ring needs the count-grown extent, not the tuned base value.
		mLastRingR = ringR;

		// RSQ WH6 (Open on Your Gun) is applied once, in solveAnchor, before the wall fit (2026-11-15).

		Vector3 eye = pmo.Pos + (0, 0, pmo.player.viewheight);

		// Beside the ring, off the SOLVED radius rather than the tuned one --
		// ringR above has already grown to whatever the card count needed. The
		// ring has a hole at its middle for the sheet to stand in, so it needs
		// no lateral push of its own; the parameter stays because layoutSheet
		// is shared.
		double sheetLateral = 0.0;

		layoutSheet(wrist, viewYaw, viewRight, tilt, rise, ringR, panelW * sheetBy(), ripUp() ? cv("wr_panel_h", 3.0) * sc : panelH, sheetLateral);

		// The field goes down BEFORE the cards, so anything the cards paint
		// this tic lands in front of it rather than behind. Faded in by the
		// same grow the cards use -- a sky that snaps to full brightness while
		// the cards are still travelling arrives before the thing it is the
		// background for. growFactor() called directly rather than reusing the
		// loop's own `grow` local, which is not declared until below this.
		layoutStars(wrist, viewRight, viewYaw + 180, tilt, panelW, ringR, growFactor());

		// THE CENTRE CELL IS GONE. The data sheet stands there instead.
		//
		// It was a card showing what the hand already held, unselectable, so
		// that "open the rig and do nothing" had something to point at. In
		// practice it stated the one thing you could already feel -- what is
		// in your hand -- and nothing else, and the sheet answers that same
		// question far better while also answering it about whatever you are
		// pointing at.
		//
		// The centre is also the only placement that survives the ring
		// growing. Beside the ring the sheet rides ringR, which reaches 20.9
		// units at 25 cards and puts the panel 40 degrees off axis -- a head
		// turn away from the card you are choosing. At the centre it is at
		// zero degrees whatever the ring does, and fans expand OUTWARD so
		// they can never reach it.

		// THE CARDS GROW OUT OF YOUR WRIST.
		//
		// They used to exist all at once, which gave you no idea where they had
		// come from -- eight rectangles simply were, and the first tic of the rig
		// was spent working out what you were looking at. Sliding them out of the
		// centre in six tics says "these belong to that hand" without a word, and
		// it costs one multiply per card.
		//
		// Ease-out cubic: quick away from the wrist, settling into the ring
		// rather than stopping dead at it. Position AND size, because a card that
		// travels at full size reads as sliding rather than unfolding.
		// The SCALE of the grow-in is the group's job now, resolved per frame by
		// the engine with its own eased overshoot. What is left here is the
		// TRAVEL -- cards sliding out of the wrist to their bearings -- and the
		// tumble, neither of which a group carries.
		double grow = growFactor();

		// THE RING BREATHES.
		//
		// A ring that is perfectly still while you stand still reads as a decal
		// stuck to the air. A few millimetres of rise and fall, slow enough that
		// you never catch it moving, is the difference between an image and an
		// object -- the same reason the hovered card pulses rather than just
		// changing colour.
		//
		// Off the level clock, not the open clock, so it does not restart from
		// the same phase every summon.
		double breathe = sin(level.maptime * cv("wr_idle_speed", 1.7))
		               * cv("wr_idle", 0.35) * sc;

		Vector3 origin = wrist + (0, 0, rise + breathe);

		// Hoisted out of the per-card loop below. None of these vary by
		// card within a single tic -- sc/radius/rise/tilt/panelW/panelH
		// above already got this treatment; these did not, so a full ring
		// re-read every one of them, by string, once per card, every tic.
		// wr_glow specifically was read TWICE per card on top of that (once
		// for the plate's halo, once for the label's) at the identical
		// value both times.
		double hDim         = cv("wr_dim", 0.55);
		double hShadowOff   = cv("wr_shadow_offset", 0.35) * sc;
		double hShadow      = clamp(cv("wr_shadow", 0.5), 0.0, 1.0);
		double hModelScale  = cv("wr_model_scale", 0.16);
		double hModelLift   = cv("wr_model_lift", 3.0);
		double hGlow        = cv("wr_glow", 1.0);
		double hShimmer     = cv("wr_shimmer", 0.0);
		double hParallax    = cv("wr_parallax", 0.06);

		// The visual half of the idle-close warning -- WorldTick's own
		// haptic tick (fired once, at the same threshold) is the felt
		// half. 1.0 outside the warning window; inside it, a floor of
		// 0.15 rather than fading to nothing, so the ring stays legible
		// enough to read while it is telling you it is about to leave.
		double warnFrac = 1.0;
		int warnTics = int(cv("wr_warn_tics", 25.0));
		if (warnTics > 0 && mLockTics < warnTics)
			warnFrac = clamp(double(mLockTics) / warnTics, 0.15, 1.0);

		// RSQ (owner 2026-11-12 14:11: "we will need to make the selected card quite large and the cards adjacent to it less
		// laege, and less large ... so the player can easily see what is next to the se;ected card"): the picked card is
		// PICK_BIG, the one either side PICK_NEXT, the next PICK_NEXT2, the rest as they were. Size only: no card leaves its
		// bearing, so the ring is still learned by feel.
		int pickAt = -1;
		if (mHovered != 0) for (int i = 0; i < n; ++i) if (mIds[i] == mHovered) { pickAt = i; break; }
		if (mCardMul.Size() != n) { mCardMul.Resize(n); for (int i = 0; i < n; ++i) mCardMul[i] = 1.0; }

		for (int i = 0; i < n; ++i)
		{
			double wantMul = 1.0;
			if (pickAt >= 0)
			{
				int away = abs(i - pickAt);
				if (n - away < away) away = n - away;
				// (owner 11-13: "the card i hover over has to be quite large, with the next three cards in either direction
				// descending in size until the wheel normalizes. bd has a lot of guns"): three steps down each side now
				if (away == 0) wantMul = PICK_BIG; else if (away == 1) wantMul = PICK_NEXT; else if (away == 2) wantMul = PICK_NEXT2;
				else if (away == 3) wantMul = PICK_NEXT3;
			}
			mCardMul[i] += (wantMul - mCardMul[i]) * 0.4;
			if (abs(wantMul - mCardMul[i]) < 0.004) mCardMul[i] = wantMul;
			if (i < mGroups.Size()) wr_BB.SetBillboardGroupMul(mGroups[i], mCardMul[i]);

			// Position is the slot's bearing on the ring, clockwise from north
			// west. Cards you do not own still consume their place, so a slot's
			// direction never changes as you pick things up -- which is the whole
			// reason this can be learned by feel.
			double bearing = bearingForIndex(i, ringCount) + handRoll;

			Vector3 pos;
			double cardGrow = grow;

			pos = wrist
			    + viewRight * (cos(bearing) * ringR)
			    + (0, 0, sin(bearing) * ringR + rise + breathe);

			if (cardGrow < 1.0) pos = origin + (pos - origin) * cardGrow;

			// The hovered card steps toward your eye and lights up. Colour alone
			// is a weak signal on a grid this dense -- depth reads instantly, and
			// it also makes the target physically easier to reach.
			if (mIds[i] == mHovered)
			{
				Vector3 toEye = eye - pos;
				if (toEye.Length() > 0.01) pos += toEye.Unit() * cv("wr_pop", 1.5);
				if (ripUp()) pos += (viewRight * cos(bearing) + (0, 0, sin(bearing))) * (abs(cos(bearing)) * panelW * 0.75 + abs(sin(bearing)) * panelH * 0.45);      // (outward, off the data sheet: its text is about this card)
			}
			// RSQ HOLSTER WEB (11-07): a holster-assigned gun's card sits back on the ring (wr_web.zs)
			int wst = (mPage == PAGE_WEAPONS && roleOf(i) == ROLE_GUN) ? webState(mTypes[i]) : -1;   // RSQ: a slot card has no holster
			if (wst == WST_HOLSTER) pos = webSitBack(pos, eye, sc);

			// EVERY CARD LOOKS AT YOU INDIVIDUALLY.
			//
			// One shared yaw made the ring a flat sheet: every card pointed the
			// same way, so the ones out at the edges were turned slightly away
			// from your eye and the whole thing read as a poster. Solving the
			// yaw per card from ITS position to YOUR eye turns the ring into a
			// shallow bowl wrapped around you, which is what it has always been
			// geometrically and never looked like.
			//
			// Still BBF_FIXED and still solved here rather than by BBF_CAMERA:
			// camera-facing billboards are tested against the wrong orientation
			// by the hit queries, which is the bug this mod was built to avoid.
			// The yaw is the direction the FACE POINTS, and it points AT the eye
			// -- so it is atan2 of the card-to-eye vector, not of its negation.
			//
			// Getting that backwards did not merely turn the cards around. Every
			// label, icon, bar and painted face is offset along `lift`, which is
			// built from this yaw, so flipping it pushed all of them BEHIND the
			// plate where the plate hid them. Seven cards rendered as seven
			// blank rectangles and the debug line still read faces 7/7, because
			// they were painted perfectly and put in the wrong place.
			double faceYaw = viewYaw + 180;
			if (cv("wr_facing", 1.0) > 0.0)
			{
				Vector3 toMe = eye - pos;
				if (toMe.Length() > 0.01) faceYaw = atan2(toMe.Y, toMe.X);
			}

			// THE CARD TUMBLES IN.
			//
			// Rolled off true on the way out of the wrist and settling to level
			// as it arrives. Roll is a real billboard axis now, and because it
			// lives in the SHARED basis the hit quad rolls with the picture --
			// so a card caught mid-tumble is pointable exactly where it looks.
			double roll = (1.0 - cardGrow) * ARRIVE_ROLL * ((i % 2 == 0) ? 1.0 : -1.0);

			// The take-confirmation flip is applied in WorldTick, not here
			// -- this function stops running the instant mOpen goes
			// false, which commit() itself causes synchronously right
			// after arming the flip, so a branch here could never fire.

			if (i < mCardX.Size()) { mCardX[i] = pos.X; mCardY[i] = pos.Y; mCardZ[i] = pos.Z; }




			// The group carries the whole card's origin, so scale happens about
			// the card's own centre rather than about the world origin.
			if (i < mGroups.Size()) wr_BB.SetBillboardGroupOrigin(mGroups[i], pos);

			// Hit quad first, sized past the picture: 1.2 to cover the vertical
			// stretch the renderer adds, and a little more so the edges of the
			// card you can see are edges you can actually point at.
			//
			// No grow factor in the size any more -- the group scales it, and
			// scaling it here as well would square the animation.
			wr_BB.MoveBillboard(mIds[i], pos);
			wr_BB.ResizeBillboard(mIds[i], panelW * HIT_PAD,
			                               panelH * CARD_STRETCH * HIT_PAD);
			wr_BB.OrientBillboard(mIds[i], faceYaw, tilt, wr_BB.BBF_FIXED);
			wr_BB.RollBillboard(mIds[i], roll);

			// The hovered card BREATHES.
			//
			// A colour change is a state you have to notice; a card that is
			// moving is one you cannot miss, and motion survives being in the
			// corner of your eye where colour does not. Sine, not a ramp, so it
			// never stops or snaps -- the old SNES menu pulse.
			//
			// Everything on the card is scaled by the same factor, or the icon
			// and the name slide off a plate that grew underneath them.
			// Everything printed on the card rides a shade in front of its face.
			// The face points along (faceYaw), so stepping that way steps toward
			// the player -- any less and the two z-fight, any more and the text
			// visibly floats free of the card when seen from the side.
			Vector3 lift = (cos(faceYaw), sin(faceYaw), 0) * LABEL_LIFT;

			bool lit = (mIds[i] == mHovered);
			double pulse = 1.0;
			if (lit)
			{
				// RSQ (2026-11-02, owner's headset: "the whole thing changes size when i hover over a weapon it's
				// very jarring"): the hovered card grows a little and HOLDS, eased in over HOVER_EASE tics. It no
				// longer breathes (it swung 1.0x-1.2x before).
				double amp = cv("wr_pulse", 0.06);
				pulse = 1.0 + amp * min(1.0, (mHoverTics + 1) / double(HOVER_EASE));
			}

			// FOCUS. Cards you are not pointing at step back.
			//
			// Only once something IS hovered -- dimming the whole ring the
			// moment it opens would make it look like it failed to load. Eight
			// cards competing equally for your eye is the problem; seven quiet
			// ones and a lit one is the fix, and it costs one alpha per card.
			//
			// HAS to be below lit and pulse, which is where it went wrong the
			// first time: it was written next to the position bookkeeping at the
			// top of the loop, forty lines before either of them exists.
			double cardAlpha = 1.0;
			if (mHovered != 0 && !lit) cardAlpha = clamp(hDim, 0.05, 1.0);
			cardAlpha *= warnFrac;
			if (wst == WST_HOLSTER) { pulse *= WEB_SHRINK; cardAlpha *= WEB_FADE; }   // RSQ HOLSTER WEB: smaller, a little faded

			// The shadow sits BEHIND the plate -- pushed away from the viewer
			// rather than toward them -- and offset down and to the side so it
			// reads as cast rather than as an outline. Larger than the card by
			// the same amount it is offset, so it shows on every edge.
			if (i < mShadows.Size() && mShadows[i] != 0)
			{
				double so = hShadowOff;

				wr_BB.MoveBillboard(mShadows[i],
					pos - lift * 0.6 + viewRight * so - (0, 0, so));
				wr_BB.ResizeBillboard(mShadows[i], panelW * pulse * 1.06,
				                                   panelH * pulse * 1.06);
				wr_BB.OrientBillboard(mShadows[i], faceYaw, tilt, wr_BB.BBF_FIXED);
				wr_BB.RollBillboard(mShadows[i], roll);
				wr_BB.SetBillboardAlpha(mShadows[i], hShadow * cardAlpha);
			}

			// Bottom-left, opposite the held marker, so the two never collide.
			if (i < mSlotNums.Size() && mSlotNums[i] != 0)
			{
				wr_BB.MoveBillboard(mSlotNums[i],
					pos + lift * 1.5
					    - viewRight * (panelW * 0.40 * pulse)
					    + (0, 0, panelH * 0.34 * pulse));
				wr_BB.ResizeBillboard(mSlotNums[i], panelW * 0.11 * pulse,
				                                    panelH * 0.15 * pulse);
				wr_BB.OrientBillboard(mSlotNums[i], faceYaw, tilt, wr_BB.BBF_FIXED);
				wr_BB.RollBillboard(mSlotNums[i], roll);
			}

			// Bottom-right -- the one corner slot number (bottom-left) and
			// held marker (top-right) leave free. Sized a shade smaller than
			// the slot number: this is confirming something the fan itself
			// will show in a moment, not a fact you need at the same weight
			// as the digit that IS the card's bearing.
			if (i < mStackBadges.Size() && mStackBadges[i] != 0)
			{
				wr_BB.MoveBillboard(mStackBadges[i],
					pos + lift * 1.5
					    + viewRight * (panelW * 0.40 * pulse)
					    - (0, 0, panelH * 0.34 * pulse));
				wr_BB.ResizeBillboard(mStackBadges[i], panelW * 0.24 * pulse,
				                                       panelH * 0.13 * pulse);
				wr_BB.OrientBillboard(mStackBadges[i], faceYaw, tilt, wr_BB.BBF_FIXED);
				wr_BB.RollBillboard(mStackBadges[i], roll);
			}

			if (i < mSlotNums.Size()) fade(mSlotNums[i], cardAlpha);
			if (i < mPlates.Size())  fade(mPlates[i], cardAlpha);
			if (i < mFaces.Size())   fade(mFaces[i], cardAlpha);
			if (i < mAccents.Size()) fade(mAccents[i], cardAlpha);
			if (i < mIcons.Size())   fade(mIcons[i], cardAlpha);
			if (i < mGauges.Size())  fade(mGauges[i], cardAlpha);
			if (i < mLabels.Size())  fade(mLabels[i], cardAlpha);
			if (i < mAmmos.Size())   fade(mAmmos[i], cardAlpha);
			if (i < mMarks.Size())   fade(mMarks[i], cardAlpha);
			if (i < mLockMarks.Size()) fade(mLockMarks[i], cardAlpha);
			if (i < mStackBadges.Size()) fade(mStackBadges[i], cardAlpha);

			// The model floats a little in FRONT of its plate, so the card backs
			// it rather than intersecting it, and it takes the same pulse and
			// the same fade as everything else on the card.
			if (i < mModels.Size() && mModels[i] != null)
			{
				// fitted to the card at build (mModelFit); wr_model_scale 0.16 is "as fitted"
				double ms = (hModelScale / 0.16) * pulse * (i < mModelFit.Size() ? mModelFit[i] : 1.0) * mCardMul[i];

				// Through a local: SetOrigin wants a modifiable value and an
				// expression is not one.
				Vector3 mp = pos + lift * hModelLift;
				if (i < mModelDrop.Size()) mp.z -= mModelDrop[i] * ms;   // RSQ: centred on the card
				// RSQ: a pickup turns slowly on its card, as pickups do in a showcase
				double ma = pmo.angle + 180 + level.maptime * cv("wr_model_spin", 1.5) + i * 40;
				// RSQ: a mesh prop's middle is off its origin (a hand's model sits where the hand is, 22 units aside):
				// it turns about its middle, which stays on the card (spawnOwnProp)
				if (i < mModelCX.Size())
				{
					double mcx = mModelCX[i], mcy = mModelCY[i];
					mp.x -= (mcx * cos(ma) - mcy * sin(ma)) * ms;
					mp.y -= (mcx * sin(ma) + mcy * cos(ma)) * ms;
				}
				mModels[i].SetOrigin(mp, true);
				mModels[i].Scale = (ms, ms);
				mModels[i].A_SetRenderStyle(cardAlpha, STYLE_Translucent);
				mModels[i].angle = ma;
				// the picture replaces the flat icon rather than sitting on top of it
				if (i < mIcons.Size()) fade(mIcons[i], 0);
			}

			// The held-weapon mark, pinned to the card's top-right corner.
			if (i < mMarks.Size() && mMarks[i] != 0)
			{
				wr_BB.MoveBillboard(mMarks[i],
					pos + lift * 1.5
					    + viewRight * (panelW * 0.40 * pulse)
					    + (0, 0, panelH * 0.34 * pulse));
				wr_BB.ResizeBillboard(mMarks[i], panelW * 0.10 * pulse,
				                                 panelH * 0.13 * pulse);
				wr_BB.OrientBillboard(mMarks[i], faceYaw, tilt, wr_BB.BBF_FIXED);
				wr_BB.RollBillboard(mMarks[i], roll);
			}
			// RSQ: the holster padlock, the card's bottom-right corner
			if (i < mLockMarks.Size() && mLockMarks[i] != 0)
			{
				wr_BB.MoveBillboard(mLockMarks[i],
					pos + lift * 1.5
					    + viewRight * (panelW * 0.33 * pulse)
					    - (0, 0, panelH * 0.22 * pulse));
				wr_BB.ResizeBillboard(mLockMarks[i], panelW * 0.26 * pulse, panelW * 0.26 * pulse);
				wr_BB.OrientBillboard(mLockMarks[i], faceYaw, tilt, wr_BB.BBF_FIXED);
				wr_BB.RollBillboard(mLockMarks[i], roll);
			}

			if (i < mPlates.Size())
			{
				wr_BB.MoveBillboard(mPlates[i], pos);
				wr_BB.ResizeBillboard(mPlates[i], panelW * pulse, panelH * pulse);
				wr_BB.OrientBillboard(mPlates[i], faceYaw, tilt, wr_BB.BBF_FIXED);
				wr_BB.RollBillboard(mPlates[i], roll);

				// THE CARD ITSELF GLOWS NOW, not just the name on it.
				//
				// This was impossible until the plate became a distance field:
				// the halo is placed by reading the field OUTSIDE the shape,
				// and a sampled texture has nothing out there to read. On
				// BB_PANEL the call is simply ignored, so the switch needs no
				// branch here.
				double g = hGlow;

				// AMBIENT SHIMMER, off the same halo -- a slow, low breathe on
				// every UNHOVERED card, using the card's own colour (the plate
				// is already tinted to it; this just intensifies the field
				// already there, same as the hover halo does). Off by default
				// (wr_shimmer 0), and even on, it is deliberately far weaker and
				// slower than the hover halo -- this fills in what used to be a
				// hard 0.0 rather than competing with it, so hovering still
				// reads as unmistakably "this one". Plate only, not the label:
				// the label's own halo is reserved for hover so the name stays
				// the clean, unambiguous "which one" signal it always was.
				double shimmerAmt = hShimmer;
				double shimmerFrac = 0.5 + 0.5 * sin(level.maptime * SHIMMER_SPEED + i * SHIMMER_PHASE);
				double sr = shimmerAmt * shimmerFrac;

				wr_BB.SetBillboardGlow(mPlates[i],
					lit ? clamp(GLOW_R * g, 0.0, 1.0) : clamp(GLOW_R * sr, 0.0, 1.0),
					lit ? GLOW_S * g : GLOW_S * sr);
			}

			// The slot bar, pinned to the card's top edge.
			if (i < mAccents.Size())
			{
				wr_BB.MoveBillboard(mAccents[i],
					pos + lift + (0, 0, panelH * (0.5 - ACCENT_H_FRAC * 0.5) * pulse));
				wr_BB.ResizeBillboard(mAccents[i], panelW * pulse,
				                                   panelH * (ripUp() ? 0.0 : ACCENT_H_FRAC) * pulse);
				wr_BB.OrientBillboard(mAccents[i], faceYaw, tilt, wr_BB.BBF_FIXED);
				wr_BB.RollBillboard(mAccents[i], roll);
			}

			// PARALLAX. The artwork shifts inside its frame as you move.
			//
			// A card is a flat quad and in stereo your eyes know it. But the
			// face already sits a shade IN FRONT of the plate, and anything
			// standing off a surface should slide against it as your head moves
			// -- so nudging the face along the card's own right and up axes by
			// how far off-centre you are gives real depth for one dot product.
			//
			// It is a lenticular trick and it is the cheapest three dimensions
			// in the mod: no extra billboard, no shader, no per-eye anything.
			// Small on purpose -- past a few percent of the card it stops
			// reading as depth and starts reading as the artwork being loose.
			Vector3 par = (0, 0, 0);
			double px = hParallax;
			if (px > 0.0)
			{
				Vector3 toEye = eye - pos;
				if (toEye.Length() > 0.01)
				{
					Vector3 v = toEye.Unit();
					Vector3 cardUp = (0, 0, 1);
					Vector3 cardRight = (cos(faceYaw - 90), sin(faceYaw - 90), 0);

					par = cardRight * (v dot cardRight) * panelW * px
					    + cardUp    * (v dot cardUp)    * panelH * px;
				}
			}

			// The painted face, filling the card and riding a shade in front of
			// the plate. Slightly inset so the SDF plate still shows as a rim
			// around it -- which is what keeps the plate's glow visible.
			if (i < mFaces.Size() && mFaces[i] != 0)
			{
				wr_BB.MoveBillboard(mFaces[i], pos + lift * 0.5 + par);
				wr_BB.ResizeBillboard(mFaces[i], panelW * 0.92 * pulse,
				                                 panelH * 0.92 * pulse);
				wr_BB.OrientBillboard(mFaces[i], faceYaw, tilt, wr_BB.BBF_FIXED);
				wr_BB.RollBillboard(mFaces[i], roll);
			}

			// Sized to the icon's OWN shape rather than stamped into a fixed
			// rectangle, so a wide pickup stays wide. Centred in its box by
			// keeping the same anchor -- billboards are centre-origin.
			if (i < mIcons.Size() && mIcons[i] != 0)
			{
				wr_BB.MoveBillboard(mIcons[i], pos + lift + par + (0, 0, panelH * (ripUp() ? RIP_ICON_AT : 0.17) * pulse));
				wr_BB.ResizeBillboard(mIcons[i], panelW * mIconW[i] * pulse,
				                                 panelH * mIconH[i] * pulse);
				wr_BB.OrientBillboard(mIcons[i], faceYaw, tilt, wr_BB.BBF_FIXED);
				wr_BB.RollBillboard(mIcons[i], roll);
			}

			if (i < mLabels.Size())
			{
				wr_BB.MoveBillboard(mLabels[i], pos + lift - (0, 0, panelH * (ripUp() ? RIP_LABEL_AT : 0.07) * pulse));
				// Height measured at spawn against this card's width, so a long
				// name is drawn smaller instead of running off both edges.
				wr_BB.ResizeBillboard(mLabels[i], panelW * pulse,
				                                  panelH * mLabelH[i] * pulse);
				wr_BB.OrientBillboard(mLabels[i], faceYaw, tilt, wr_BB.BBF_FIXED);
				wr_BB.RollBillboard(mLabels[i], roll);

				// Neon, and only on the one you are pointing at. A halo on every
				// card is a blur; a halo on one is the answer to "which".
				double lg = hGlow;
				wr_BB.SetBillboardGlow(mLabels[i], lit ? clamp(GLOW_R * lg, 0.0, 1.0) : 0.0,
				                                   lit ? GLOW_S * lg : 0.0);
			}

			// The proportion, as a bar. Read before the number is.
			if (i < mGauges.Size() && mGauges[i] != 0)
			{
				wr_BB.MoveBillboard(mGauges[i], pos + lift - (0, 0, panelH * 0.26 * pulse));
				wr_BB.ResizeBillboard(mGauges[i], panelW * 0.76 * pulse,
				                                  panelH * GAUGE_H_FRAC * pulse);
				wr_BB.OrientBillboard(mGauges[i], faceYaw, tilt, wr_BB.BBF_FIXED);
				wr_BB.RollBillboard(mGauges[i], roll);
			}

			// The count, in its own lit bezel at the bottom of the card.
			if (i < mAmmos.Size() && mAmmos[i] != 0)
			{
				wr_BB.MoveBillboard(mAmmos[i], pos + lift - (0, 0, panelH * 0.41 * pulse));
				wr_BB.ResizeBillboard(mAmmos[i], panelW * mAmmoW[i] * pulse,
				                                 panelH * AMMO_H_FRAC * pulse);
				wr_BB.OrientBillboard(mAmmos[i], faceYaw, tilt, wr_BB.BBF_FIXED);
				wr_BB.RollBillboard(mAmmos[i], roll);

				// THE READOUTS BOOT UP.
				//
				// Progress is a reveal on the segment payload, not a value: the
				// bezel is a hairline slit at 0 that opens vertically, and the
				// characters do not appear at all until 0.55. Driving it with
				// the same curve the cards arrive on means each one powers on as
				// it lands rather than arriving already lit.
				wr_BB.SetBillboardProgress(mAmmos[i], grow);
			}

			// The fan hangs off whichever card opened it, so it is placed here
			// where that card's position has just been worked out.
			glCard(i, pos, viewRight, faceYaw, tilt, roll, lift, panelW, panelH, pulse, lit, cardAlpha);   // RSQ GL
			if (i < mPlates.Size()) webDecorCard(false, i, mPlates[i], pos, faceYaw, tilt, roll, panelW * pulse, panelH * pulse, cardAlpha, wst);   // RSQ HOLSTER WEB

			if (i == mExpanded)
			{
				layoutExpansion(bearing, fanSpread(ringCount),
				                pos, viewRight, faceYaw, tilt, panelW, panelH, cellW);
			}
		}
		glRing(origin, viewRight, viewYaw, ringR, ringCount, handRoll, panelW, panelH, grow, eye);   // RSQ GL
		webLayout(pmo, wrist, viewYaw, tilt, rise, ringR, panelW, panelH, eye);   // RSQ HOLSTER WEB (wr_web.zs)
	}

	// AttackPos/OffhandPos are only written while OverrideAttackPosDir is set.
	// Without it they hold the actor's ORIGIN -- its feet -- so panels anchored
	// to them sit on the floor at ankle height and read as broken rather than
	// absent. The engine's own wheel hits this and synthesises a hand in front
	// of the camera instead; this does the same, so the rig is usable with no
	// tracked hands at all.
}
