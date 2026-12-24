// THE CHAIN (2026-12-23; the owner: "replace RSQ Whip mesh logic and sound with RSQ Castlevania whip, the chain form";
// of its numbers: "Castlevania's, all of them"; and his picture of it in the game, whip_in_game_stage3: the chain
// glowing, the handle's jewels lit). RSQ Castlevania's zscript/rcvw/level.zs of 2026-12-21 under this mod's names, at
// its third level, THE HOLY CHAIN: the chain awake with the morning star at its end, half as long again, 1.6 times as
// hard, its forward lash reaching 120; violet-white at rest and red as it strikes. Its leather whip (1), its dark chain
// (2) and the levels themselves stayed there. (The flame whip came on 2026-12-24: flame.zs.) The damage is still this mod's own kind, Whip
// (Castlevania's holy kind is its own game's; whip.zs DmgType has why Brutal Doom needs a kind of ours). What the thong itself runs into, the thong rolled out to where a blow lands, one crack is
// one hit, and the look: all here.
//
// THE LOOK (tools/gen_chainwhip.py, MODELDEF): Castlevania's forged pieces, not redrawn. Every link of the thong is its
// chain piece (4,032 triangles; 25 links), the morning star hangs from the last (75,136), and the handle is its handle
// (247,004): in the hand by the weapon's model (Hand on the Handle), or drawn here in the world as the old tube was.
// The wrist loop under the pommel is strap.zs.
extend class RSQWP_Whip
{
	const CHAIN_LEN = 1.5;        // the holy chain against the leather whip: the thong's length, the Wide Swing's reach, a crack's speed
	const CHAIN_DMG = 1.6;        // ... and every blow's damage
	const CHAIN_W = 0.36;         // the chain piece's thickness (Scale.X), x Thickness (rsqwp_rope_width): as worn in Castlevania

	RSQWP_WhipStar star[NW];
	Actor hitWho[NW * 8];         // the last things each whip struck, and when: one crack is one hit
	int   hitAt[NW * 8];
	int   hitDmg[NW * 8];         // and for how much (real.zs: a crack tops up what the thong's touch already took)
	int   hitN[NW];

	const TOUCH_MIN = 11.0;       // room units a tic (about 11 m/s): the thong this fast cuts whatever it crosses
	const TOUCH_FULL = 34.0;      // and this fast it hits as hard as a lash
	const TOUCH_GAP = 11;         // tics before the same whip can hurt the same thing again
	const TOUCH_R = 4.0;          // map units round the thong

	bool JustHit(int i, Actor v)
	{
		for (int k = 0; k < 8; k++) if (hitWho[i * 8 + k] == v && level.maptime - hitAt[i * 8 + k] < TOUCH_GAP) return true;
		return false;
	}
	void Note(int i, Actor v, int dmg = 0)
	{
		int k = i * 8 + (hitN[i]++ & 7);
		hitWho[k] = v; hitAt[k] = level.maptime; hitDmg[k] = dmg;
	}

	// THE THONG GOES WHERE THE BLOW LANDS (Real Whip off: the moves read off the hand). A lash lasts 3 tics and a ground
	// crack 5, but the coil pays out in 10: the damage landed three metres away while the whip was still wound up in the
	// hand. For the length of a move (and FLY_HOLD tics after it lands) the whole thong is out of the coil and rolls along
	// the line to the spot the way a real crack travels: a loop runs down it, the end folded back over the top, and the
	// tip comes round last and fastest. Then the simulation has it back, with that speed in every link.
	const FLY_HOLD = 1;
	int flyTic[NW], flyOf[NW];
	void Fly(int i)
	{
		if (flyTic[i] <= 0) return;
		int o = i * NP, age = flyOf[i] + FLY_HOLD - flyTic[i];
		flyTic[i]--;
		double f = min(1.0, double(age + 1) / flyOf[i]), j = 0.5 + 0.5 * f;       // j: how far along the thong the loop is
		Vector3 a = wp[o], d = ToRoom(reachPt[i]) - a;
		double l = d.Length();
		if (l < 6) { flyTic[i] = 0; return; }
		Vector3 u = d / l, up = (0, 0, 1) - u * u.z;
		up = up.Length() > 0.05 ? up.Unit() : (0, 0, 0);
		cp[i] = 0; cps[i] = 0; cgoal[i] = 0; quiet[i] = 0; stiff[i] = 0; swinging[i] = false;
		wlen[i] = l; segWas[i] = l / NN;
		double was = 0;
		for (int k = 1; k < NP; k++)
		{
			double s = double(k) / NN, back = max(0.0, s - j);
			Vector3 want = a + d * (back > 0 ? j - back : s) + up * (l * 0.16 * (1.0 - f) * min(1.0, back * 7.0));
			Vector3 mv = want - ToRoom(wt[o + k]);
			was = mv.Length();
			wp[o + k] = want;
			wq[o + k] = want - mv / SUB;
			wln[o + k] = null;
		}
		tipSpd[i] = max(tipSpd[i], was);
	}

	// WHATEVER THE THONG ITSELF RUNS INTO. Any link of its outer two thirds going fast enough cuts what it passes through,
	// harder the faster, so a crack that the moves do not recognize still lands. Every shootable thing, as Castlevania's
	// (2026-12-24); one that is no monster and no shot is struck after the walk (lash.zs Things: RSQ Melee's barrels first).
	void Touch(int i, PlayerPawn pmo, int hand)
	{
		if (wstate[i] != ST_OUT || tipSpd[i] < TOUCH_MIN || GrHeld(i)) return;     // (grapple.zs: a caught thong is the rope's)
		int o = i * NP, k0 = max(NN / 3, int(cp[i]) + 1);
		double far = 0;
		for (int k = k0; k < NP; k++) far = max(far, (wp[o + k].xy - pmo.pos.xy).Length());      // room and map share x and y
		Actor bar = null;
		double barS = 0;
		int cuts = 0;
		let it = BlockThingsIterator.Create(pmo, far + 40);
		while (it.Next())
		{
			let v = it.thing;
			if (!v || v == pmo || v.player || v.Health <= 0 || !v.bSHOOTABLE || v.bNONSHOOTABLE || v.bFRIENDLY || NotATarget(v) || JustHit(i, v) || GrSpares(i, v)) continue;     // (grapple.zs: what glints is caught by a crack, not cut)
			if (v.bMISSILE && v.target == pmo) continue;
			double best = 0; Vector3 at = (0, 0, 0), way = (0, 0, 0);
			for (int k = k0; k < NP; k++)
			{
				Vector3 a = wt[o + k], b = ToMap(wp[o + k]);
				Vector3 mv = ToRoom(b - a);
				double sp = mv.Length();
				if (sp < TOUCH_MIN || sp <= best || sp > VMAX) continue;
				for (double f = 0.25; f < 1.01; f += 0.25)
				{
					Vector3 p = a + (b - a) * f;
					if (abs(p.x - v.pos.x) > v.radius + TOUCH_R || abs(p.y - v.pos.y) > v.radius + TOUCH_R) continue;
					if (p.z < v.pos.z - TOUCH_R || p.z > v.pos.z + v.height + TOUCH_R) continue;
					best = sp; at = p; way = mv;
					break;
				}
			}
			if (best <= 0 || !pmo.CheckSight(v, SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY)) continue;
			int dmg = int(LASH_DMG * CHAIN_DMG * clamp(best / TOUCH_FULL, 0.25, 1.0));
			if (realOn && (twOn[i] || spOn[i])) dmg = max(1, int(dmg * TWIRL_DMG));     // spun, it is a shield (real.zs)
			cuts++;
			if (!v.bISMONSTER && !v.bMISSILE)
			{
				ThingAdd(v, dmg);
				if (best > barS) { bar = v; barS = best; }
				if (realOn) TouchSound(pmo, at, best);
				else Noise(pmo, 'crack', at);
				RSQWP_Looks.Spark(at, 'crack');
				Buzz(pmo, hand, 0.8, 4);
				if ((rsqwp_debug != 0)) Console.Printf("T_WPW %d TOUCH t%d: %s at %.0f for %d", i, level.maptime, v.GetClassName(), best, dmg);
				continue;
			}
			Note(i, v, dmg);
			// the real whip keeps the crack's sound for the crack: what the thong lands on has its own (real.zs TouchSound)
			if (realOn) TouchSound(pmo, at, best);
			else Noise(pmo, 'crack', at);
			RSQWP_Looks.Spark(at, v.bNOBLOOD ? 'crack' : 'flesh');
			Buzz(pmo, hand, 0.8, 4);
			RSQWP_Events.Whipped(v, pmo);
			if ((rsqwp_debug != 0)) Console.Printf("T_WPW %d TOUCH t%d: %s at %.0f for %d", i, level.maptime, v.GetClassName(), best, dmg);
			RSQWP_Perks.Hurt(v, pmo, pmo, dmg, DmgType(), DMG_THRUSTLESS);
			if (!v || v.bDestroyed || v.Health <= 0) continue;
			if (!v.bDONTTHRUST && v.Mass < HEAVY_MASS && way.xy.Length() > 0.01) v.vel.xy += way.xy.Unit() * LASH_PUSH * clamp(400.0 / max(v.Mass, 50), 0.3, 2.0);
			Stagger(v);
		}
		Things(i, pmo, hand, bar, "whip lash");
		if (cuts > 0) Count(pmo, TL_TOUCH);
	}

	// The handle and the chain, piece by piece, and the morning star. The handle's piece (0) is the world's copy of the
	// handle (rsqwp_chandle_w.md3: along the piece like the old tube, 32 long, so one scale for all three axes keeps its
	// shape); the chain's pieces do not taper. The holy chain shows violet-white at rest and red on the attack (the
	// original does; MODELDEF frames A and B), always full bright.
	void Draw(int i)
	{
		int o = i * NP;
		bool hot = swinging[i] || tipSpd[i] >= TOUCH_MIN || Aflame(wby[i]) > 0;     // (burning, it is red all the while: flame.zs)
		double w = CHAIN_W * rsqwp_rope_width;
		Vector3 base = ToMap(hb[i]);
		for (int k = 0; k < NP; k++)
		{
			Vector3 pa = k == 0 ? base : ToMap(wp[o + k - 1]);
			Vector3 pb = ToMap(wp[o + k]);
			RSQWP_Rope r = wl[o + k];
			bool fresh = false;
			if (!r)
			{
				r = RSQWP_Rope(Actor.Spawn(k == 0 ? "RSQWP_WhipHandle" : "RSQWP_WhipLink", pa, NO_REPLACE));
				wl[o + k] = r;
				fresh = true;
			}
			if (!r) continue;
			// HAND ON THE HANDLE: the weapon's own model draws the handle in the hand (no lag against the hand); this
			// world piece stays hidden, the thong starts at its tip all the same
			r.bINVISIBLE = k == 0 && byWeapon[i] && wby[i] && HandOnHandle(wby[i]) && !rsqwp_handtest;
			if (!fresh) r.SetOrigin(pa, !snapDraw[i]);     // a snap (Seat, a re-laid thong): no smear from where it was
			if (k > 0) { r.Frame = hot ? 1 : 0; r.bBRIGHT = true; }
			Lay(r, pa, pb, k == 0 ? -1.0 : w);
			if (fresh || snapDraw[i]) r.ClearInterpolation();
		}
		// THE MORNING STAR at the end of the chain. It hangs from the last link by its swivel ring (the ring is on the
		// model's -z): aimed as a link is laid.
		Vector3 at = ToMap(wp[o + NN]);
		bool freshStar = !star[i];
		if (freshStar) star[i] = RSQWP_WhipStar(Actor.Spawn("RSQWP_WhipStar", at, NO_REPLACE));
		let s = star[i];
		if (s)
		{
			if (!freshStar) s.SetOrigin(at, !snapDraw[i]);
			s.Frame = hot ? 1 : 0;
			s.bBRIGHT = true;
			// its light (Castlevania's own, through the Series' stand-in for lights) and, going fast and away from you, sparks
			RSQWP_FakeLights.Attach(s, 'holy', DynamicLight.PointLight, 0xBFD8FF, 56, 0, DynamicLight.LF_ATTENUATE);
			if (tipSpd[i] > 6 && wby[i] && s.Distance3D(wby[i]) > 60) s.A_SpawnParticle(0xDDEBFF, SPF_FULLBRIGHT, 10, 1.4, 0, frandom(-2, 2), frandom(-2, 2), frandom(-2, 2), 0, 0, 0.1, 0, 0, 0, 0.9, -1, -0.12);
			Vector3 room = ToRoom(at - ToMap(wp[o + NN - 1]));
			if (room.Length() > 0.01) { s.angle = atan2(room.y, room.x); s.pitch = -atan2(room.z, room.xy.Length()) + 90; }
			if (freshStar || snapDraw[i]) s.ClearInterpolation();
		}
		snapDraw[i] = false;
	}

	// a piece laid from pa to pb. w: its thickness; under 0, its own shape (the handle: thickness by its length)
	static void Lay(RSQWP_Rope r, Vector3 pa, Vector3 pb, double w)
	{
		Vector3 room = ToRoom(pb - pa);
		double l = room.Length();
		if (l < 0.01) { r.scale = (w < 0 ? 0.001 : w, 0.001); return; }
		r.angle = atan2(room.y, room.x);
		r.pitch = -atan2(room.z, room.xy.Length()) + 90;
		r.scale = (w < 0 ? l / RSQWP_Rope.ROPE_L : w, l / RSQWP_Rope.ROPE_L);
	}
}

// The morning star at the chain's end (MODELDEF). A rope's subclass, so every tracer that skips the rope skips it.
class RSQWP_WhipStar : RSQWP_Rope {}
