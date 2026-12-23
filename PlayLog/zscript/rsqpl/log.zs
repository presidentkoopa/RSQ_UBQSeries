// RSQ PLAYLOG -- the series' plan, step 4 (owner 2026-11-24): real play from the headset, written down, so tuning comes
// from how you actually play and not from guesses on a test rig that has no hands. It changes nothing in the game.
//
// With Record Play Log on (rsqpl_on), every line it writes starts "RSQLOG" and goes to the console; the engine's own
// logfile command (the menu's Start Log File rows) copies the console into a text file you can send back.
//
//   MAP     a map started: its lump, title, monsters, the skill
//   END     a map ended: seconds, kills of total, deaths in it
//   SWING   a hand's swing: its peak m/s (hand against the body, the same reading every throw in the series uses),
//           how much of it went ahead / up, what that hand held, and whether a throw would read it (ONE THROW 1.5 m/s)
//   KILL    you killed: the monster, its health, with what (weapon or the thing that hit it), how far, the means
//   HURT    you were hurt: by what, how much, the health left
//   DIED    you died: by what
//   WRIST   (2026-11-24, the Start Fight Card's pulse check) while the off hand is up near your face, every 7 tics and on
//           every change: RSQ Gun Cards' watch check and pulse check for that hand (0 not, 2 checked), and for each, why
//           it is not met (the wrist not turned to your eyes, or you not looking at it), with the numbers. Asked by name
//           of Gun Cards' reader (RSQGC_GCopyService "inspect", "pulse", "pose.why"; RSQ Accessibility, which answered
//           these before, was removed 2026-11-27); without RSQ Gun Cards loaded no WRIST line is written.
//   FPS     each second: the draws (in VR the engine may draw once per eye, so read it as a count, not frames per
//           second) and the longest wait between two draws in ms (the renderer's real clock)
//   PUSH    (2026-12-14, owner 17:09: "something in this series is causing me to occasionally move backwards") you were
//           moved with the stick centred, or against where the stick points: how far in metres over how many tics, which
//           way against your facing (back, back-left...), on the floor or not, your speed when it began, both hands'
//           weapons, the nearest three monsters, the last thing that hurt you, the floor and the sector, keepmomentum
//           and vr_momentum. A teleport is not a push.
//   HITCH   one wait between draws of 50 ms or more: how long, and the map time
//   MOVE    (2026-12-15, owner 09:56: "does it not record my movement and input presses? i'm being forced backwards
//           constantly") once a second while you moved or touched anything: how far the body went and which way against
//           your facing, how much of it went backward and how much of that backward part came while the stick was NOT
//           pulled back (the part something else did), what the stick sent (average forward and side, 12800 = a full
//           run), how many tics the stick pulled back, how many tics the +back key was held, the buttons pressed
//           that second, your speed, on the floor or not. PUSH misses a slow creep (under 0.5 m/s); MOVE does not.
// Code only, not run in the headset.

class RSQPL_Log : EventHandler
{
	const SWING_START = 1.0;     // m/s: a hand faster than this has begun a swing
	const SWING_END = 0.6;       // m/s: and the swing is over once it drops below this
	const THROW_MPS = 2.2;       // ONE STANDARD THROW's MIN_MPS (tools/core/throw_template.zs): would a throw read this swing
	const HITCH_MS = 50;

	// the swing being watched, per hand (0 main, 1 off)
	Vector3 lastOff[2];
	bool haveLast[2];
	bool inSwing[2];
	double peak[2];
	Vector3 peakDir[2];
	int swingFrom[2];
	int slowTics[2];   // tics in a row under SWING_END: a swing ends after two (one still tic between two frames is not the end)

	// PUSH: the pawn's move from one WorldTick to the next (its own Tick moves it in between, by the stick it had)
	Vector2 pPos;
	bool pHave, pInput;
	Vector2 pWish;          // where the stick pointed, unit, world
	int pFrom, pQuiet, pTics;
	Vector2 pSum;
	double pPeak;
	string pAt;             // what was around when it began
	int hurtTic;
	string hurtBy;

	// MOVE: one second's movement and input (MoveTick, MoveWrite)
	Vector2 mPos, mSum;
	bool mHave;
	double mPath, mBack, mBackFree;
	int mTics, mStick, mStickBack, mKeyBack, mFwd, mSide, mPressed, mOldButtons;

	int mapStart, deaths;
	int wristLast, wristAt;   // the last WRIST states (watch * 10 + pulse) and when it was written

	// frame rate (ui: the renderer's own clock)
	ui int fFrames, fSecondAt, fLastMs, fWorst, fSum, fHitches;

	// (owner's pick 2026-12-23, work order item 17; codereads/PlayLog.md step 1: the switch is the kind of setting the script
	// reads straight, so with the log off every one of these asks costs nothing. It was searched for by name each time.
	// CVARINFO: `nosave` where it was `user`; a choice saved under the old kind goes back to Off once.)
	static clearscope bool On() { return rsqpl_on; }

	static double Vu()
	{
		double v = vr_vunits_per_meter;
		return v > 0 ? v : 34;
	}

	override void WorldLoaded(WorldEvent e)
	{
		mapStart = level.maptime;
		deaths = 0;
		for (int h = 0; h < 2; h++) { haveLast[h] = false; inSwing[h] = false; }
		pHave = false; pTics = 0; hurtTic = 0;
		mHave = false; MoveClear();
		if (!On() || e.IsSaveGame) return;
		Console.Printf("RSQLOG t%d MAP %s \"%s\" monsters %d skill %d", level.maptime, level.MapName, level.LevelName, level.total_monsters, RSQPL_CvKeep.Find("skill") ? RSQPL_CvKeep.Find("skill").GetInt() : -1);
	}

	override void WorldUnloaded(WorldEvent e)
	{
		if (!On()) return;
		Console.Printf("RSQLOG t%d END %s %.1f s, kills %d of %d, deaths %d", level.maptime, level.MapName,
			(level.maptime - mapStart) / double(TICRATE), level.killed_monsters, level.total_monsters, deaths);
	}

	override void WorldTick()
	{
		if (!On()) return;
		let pmo = players[consoleplayer].mo;
		if (!pmo || !pmo.player || pmo.health <= 0) { pHave = false; mHave = false; return; }
		Push(pmo);
		MoveTick(pmo);
		if (!pmo.OverrideAttackPosDir || pmo.AttackPos == pmo.OffhandPos) return;   // no VR hands
		Wrist(pmo);
		double vu = Vu();
		Vector3 body = RSQPL_HandSync.Body(pmo);
		for (int h = 0; h < 2; h++)
		{
			Vector3 hp = RSQPL_HandSync.Fix(pmo, h == 0 ? pmo.AttackPos : pmo.OffhandPos, h);
			Vector3 off = hp - body;
			if (!haveLast[h]) { lastOff[h] = off; haveLast[h] = true; continue; }
			Vector3 d = off - lastOff[h];
			lastOff[h] = off;
			double mps = d.Length() * TICRATE / vu;
			if (mps > 30) continue;   // a teleport or a frame gap, not a hand
			if (!inSwing[h])
			{
				if (mps >= SWING_START) { inSwing[h] = true; peak[h] = mps; peakDir[h] = d; swingFrom[h] = level.maptime; slowTics[h] = 0; }
				continue;
			}
			if (mps > peak[h]) { peak[h] = mps; peakDir[h] = d; }
			slowTics[h] = mps < SWING_END ? slowTics[h] + 1 : 0;
			if (slowTics[h] >= 2)
			{
				inSwing[h] = false;
				Vector3 u = peakDir[h].Length() > 0 ? peakDir[h].Unit() : (0, 0, 0);
				double fwd = u.xy dot (cos(pmo.Angle), sin(pmo.Angle));
				Weapon w = h == 0 ? pmo.player.ReadyWeapon : pmo.player.OffhandWeapon;
				Console.Printf("RSQLOG t%d SWING %s %.2f m/s over %d tics, ahead %.2f up %.2f, holding %s%s", level.maptime,
					h == 0 ? "main" : "off", peak[h], level.maptime - swingFrom[h], fwd, u.z, w ? w.GetClassName() : 'nothing',
					peak[h] >= THROW_MPS ? ", throw-fast" : "");
			}
		}
	}

	// PUSH. Measured between two WorldTicks: the pawn moved in its own Tick by the velocity MovePlayer left it and anything
	// that pushed it since. A move with the stick centred, or against the stick, is a push; one push is the run of such
	// tics until 3 quiet ones; written when it reached 0.25 m (head movement in the room stays under that).
	const PUSH_TIC = 0.5;      // map units in one tic that count
	const PUSH_MIN = 8.5;      // map units in all (0.25 m at 34 a metre) before it is written
	const PUSH_TELE = 64.0;    // one tic's move this big is a teleport
	void Push(PlayerPawn pmo)
	{
		Vector2 at = pmo.pos.xy;
		if (!pHave) { pPos = at; pHave = true; SaveInput(pmo); return; }
		Vector2 d = at - pPos;
		pPos = at;
		double len = d.Length();
		bool odd = false;
		if (len >= PUSH_TIC && len < PUSH_TELE)
		{
			if (!pInput) odd = true;
			else if ((d / len) dot pWish < -0.3) odd = true;   // going the other way from the stick
		}
		if (len >= PUSH_TELE) { PushEnd(pmo); pTics = 0; }
		else if (odd)
		{
			if (pTics == 0) { pFrom = level.maptime; pSum = (0, 0); pPeak = 0; pAt = Around(pmo); }
			pTics++; pQuiet = 0; pSum += d;
			if (len > pPeak) pPeak = len;
		}
		else if (pTics > 0 && ++pQuiet >= 3) PushEnd(pmo);
		SaveInput(pmo);
	}
	// MOVE (see the top). Counted every tic, written once a second.
	void MoveClear()
	{
		mSum = (0, 0); mPath = 0; mBack = 0; mBackFree = 0;
		mTics = 0; mStick = 0; mStickBack = 0; mKeyBack = 0; mFwd = 0; mSide = 0; mPressed = 0;
	}
	void MoveTick(PlayerPawn pmo)
	{
		let c = pmo.player.cmd;
		Vector2 at = pmo.pos.xy;
		if (!mHave) { mPos = at; mHave = true; mOldButtons = c.buttons; MoveClear(); return; }
		Vector2 d = at - mPos;
		mPos = at;
		double len = d.Length();
		bool stickBack = c.forwardmove < -1;
		if (len < PUSH_TELE)
		{
			mSum += d; mPath += len;
			if (len > 0.05 && (d / len) dot (cos(pmo.angle), sin(pmo.angle)) < -0.3)
			{
				mBack += len;
				if (!stickBack) mBackFree += len;
			}
		}
		mTics++;
		if (abs(c.forwardmove) > 1 || abs(c.sidemove) > 1) mStick++;
		if (stickBack) mStickBack++;
		if (c.buttons & BT_BACK) mKeyBack++;
		mFwd += c.forwardmove; mSide += c.sidemove;
		mPressed |= c.buttons & ~mOldButtons;
		mOldButtons = c.buttons;
		if (mTics >= TICRATE) { MoveWrite(pmo); MoveClear(); }
	}
	void MoveWrite(PlayerPawn pmo)
	{
		double vu = Vu();
		if (mPath < 0.02 * vu && mStick == 0 && mKeyBack == 0 && mPressed == 0) return;   // stood still, touched nothing
		static const string WAY[] = { "ahead", "ahead-left", "left", "back-left", "back", "back-right", "right", "ahead-right" };
		double rel = mSum.Length() > 0.01 ? Actor.deltaangle(pmo.angle, VectorAngle(mSum.x, mSum.y)) : 0;
		int k = int(floor(((rel + 360 + 22.5) % 360) / 45)) % 8;
		static const int BIT[] = { BT_ATTACK, BT_ALTATTACK, BT_OFFHANDATTACK, BT_OFFHANDALTATTACK, BT_USE, BT_JUMP, BT_CROUCH,
			BT_RELOAD, BT_MAINHANDRELOAD, BT_OFFHANDRELOAD, BT_ZOOM, BT_TURN180, BT_SPEED, BT_RUN, BT_FORWARD, BT_BACK,
			BT_MOVELEFT, BT_MOVERIGHT, BT_USER1, BT_USER2, BT_USER3, BT_USER4 };
		static const string BNAME[] = { "fire", "altfire", "offfire", "offaltfire", "use", "jump", "crouch",
			"reload", "mainreload", "offreload", "zoom", "turn180", "speed", "run", "+forward", "+back",
			"+moveleft", "+moveright", "user1", "user2", "user3", "user4" };
		string pr = "";
		for (int i = 0; i < BIT.Size(); i++) if (mPressed & BIT[i]) pr = pr .. (pr == "" ? "" : " ") .. BNAME[i];
		Console.Printf("RSQLOG t%d MOVE %.2f m %s (%.0f deg), walked %.2f m, backward %.2f m (%.2f m of it without the stick back) | stick %d/%d tics, avg fwd %d side %d, pulled back %d tics, +back key %d tics | pressed: %s | vel %.1f, %s",
			level.maptime, mSum.Length() / vu, WAY[k], rel, mPath / vu, mBack / vu, mBackFree / vu,
			mStick, mTics, mFwd / max(mTics, 1), mSide / max(mTics, 1), mStickBack, mKeyBack, pr == "" ? "nothing" : pr,
			pmo.vel.xy.Length(), pmo.pos.z <= pmo.floorz + 0.5 ? "on floor" : "in air");
	}

	void SaveInput(PlayerPawn pmo)
	{
		let c = pmo.player.cmd;
		Vector2 st = (c.forwardmove, -c.sidemove);
		pInput = st.Length() > 1;
		if (pInput)
		{
			Vector2 u = st.Unit();
			double a = pmo.angle;
			pWish = (cos(a) * u.x - sin(a) * u.y, sin(a) * u.x + cos(a) * u.y);
		}
	}
	void PushEnd(PlayerPawn pmo)
	{
		if (pTics > 0 && pSum.Length() >= PUSH_MIN)
		{
			double rel = Actor.deltaangle(pmo.angle, VectorAngle(pSum.x, pSum.y));
			static const string WAY[] = { "ahead", "ahead-left", "left", "back-left", "back", "back-right", "right", "ahead-right" };
			int k = int(floor(((rel + 360 + 22.5) % 360) / 45)) % 8;
			Console.Printf("RSQLOG t%d PUSH %.2f m %s (%.0f deg) over %d tics, peak %.2f m/s%s | %s", pFrom, pSum.Length() / Vu(), WAY[k], rel,
				pTics, pPeak * TICRATE / Vu(), pInput ? ", stick held" : "", pAt);
		}
		pTics = 0; pQuiet = 0;
	}
	string Around(PlayerPawn pmo)
	{
		let p = pmo.player;
		let mw = p.ReadyWeapon, ow = p.OffhandWeapon;
		string s = String.Format("%s, vel %.1f, keepmomentum %d, vr_momentum %d, main %s, off %s",
			pmo.pos.z <= pmo.floorz + 0.5 ? "on floor" : "in air", pmo.vel.xy.Length(), p.keepmomentum ? 1 : 0,
			RSQPL_CvKeep.Find("vr_momentum") ? RSQPL_CvKeep.Find("vr_momentum").GetInt() : -1,
			mw ? mw.GetClassName() : 'nothing', ow ? ow.GetClassName() : 'nothing');
		if (hurtTic > 0 && level.maptime - hurtTic <= 10) s = s .. String.Format(", hurt %d tics ago by %s", level.maptime - hurtTic, hurtBy);
		let sec = pmo.CurSector;
		if (sec) s = s .. String.Format(", sector %d special %d friction %.3f floor %s", sec.Index(), sec.special, sec.friction,
			TexMan.GetName(sec.GetTexture(Sector.floor)));
		// the nearest three monsters within 1024 units
		Array<Actor> near; Array<double> nd;
		let it = BlockThingsIterator.Create(pmo, 1024);
		while (it.Next())
		{
			let a = it.thing;
			if (!a || !a.bISMONSTER || a.health <= 0) continue;
			double dd = pmo.Distance3D(a);
			if (dd > 1024) continue;
			int i = 0;
			while (i < nd.Size() && nd[i] <= dd) i++;
			if (i >= 3) continue;
			near.Insert(i, a); nd.Insert(i, dd);
			if (near.Size() > 3) { near.Pop(); nd.Pop(); }
		}
		string ns = "";
		for (int i = 0; i < near.Size(); i++) if (near[i]) ns = ns .. String.Format("%s%s %.1f m", ns == "" ? "" : ", ", near[i].GetClassName(), nd[i] / Vu());
		return s .. ", near: " .. (ns == "" ? "none" : ns);
	}

	void Wrist(PlayerPawn pmo)
	{
		Vector3 eye = (pmo.pos.xy, pmo.player.viewz);
		Vector3 hp = RSQPL_HandSync.Fix(pmo, pmo.OffhandPos, 1) - eye;
		hp.z *= level.pixelstretch;
		if (hp.Length() > 0.8 * Vu()) { wristLast = -1; return; }
		let it = RSQPL_Lookup.Find("RSQGC_GCopyService");
		Service sv;
		while (sv = it.Next())
		{
			if (sv.GetClassName() != 'RSQGC_GCopyService') continue;
			int w = sv.GetInt("inspect", "", 1, 0, pmo), p = sv.GetInt("pulse", "", 1, 0, pmo);
			int st = w * 10 + p;
			if (st == wristLast && level.maptime - wristAt < 7) return;
			wristLast = st; wristAt = level.maptime;
			Console.Printf("RSQLOG t%d WRIST watch %d pulse %d | pulse: %s | watch: %s", level.maptime, w, p,
				sv.GetString("pose.why", "pulse", 1, 0, pmo), sv.GetString("pose.why", "watch", 1, 0, pmo));
			return;
		}
	}

	override void WorldThingDied(WorldEvent e)
	{
		if (!On() || !e.Thing) return;
		let t = e.Thing;
		if (t.player && t.player == players[consoleplayer])
		{
			deaths++;
			Console.Printf("RSQLOG t%d DIED by %s (%s)", level.maptime, e.Inflictor ? e.Inflictor.GetClassName() : 'nothing',
				t.target ? t.target.GetClassName() : 'nothing');
			return;
		}
		if (!t.bISMONSTER) return;
		let pmo = players[consoleplayer].mo;
		if (!pmo || t.target != pmo) return;   // a monster's killer is its target when the kill was yours
		// the pawn itself as the inflictor names no hand (a shot whose puff is not the inflictor, a melee blow): both
		// hands' weapons are written, so an off-hand kill is not put on the main hand's gun (FINDINGS 2026-11-27 PlayLog F6)
		string with;
		if (e.Inflictor && e.Inflictor != pmo) with = e.Inflictor.GetClassName();
		else
		{
			let mw = pmo.player.ReadyWeapon, ow = pmo.player.OffhandWeapon;
			with = mw ? mw.GetClassName() : 'nothing';
			if (ow && ow != mw) with = String.Format("main %s / off %s", with, ow.GetClassName());
		}
		string means = t.DamageTypeReceived;
		if (means == "" || means ~== "None") means = "normal";
		Console.Printf("RSQLOG t%d KILL %s (%d health) with %s at %.1f m, %s", level.maptime, t.GetClassName(), t.SpawnHealth(),
			with, pmo.Distance3D(t) / Vu(), means);
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		if (!On() || !e.Thing || !e.Thing.player || e.Thing.player != players[consoleplayer]) return;
		hurtTic = level.maptime;
		hurtBy = String.Format("%s (%s)", e.Inflictor ? e.Inflictor.GetClassName() : (e.DamageSource ? e.DamageSource.GetClassName() : 'nothing'), e.DamageType);
		if (e.Damage <= 0) return;
		Console.Printf("RSQLOG t%d HURT %d by %s (%s), health %d", level.maptime, e.Damage,
			e.DamageSource ? e.DamageSource.GetClassName() : 'nothing', e.DamageType, e.Thing.health);
	}

	override void RenderOverlay(RenderEvent e)
	{
		if (!On()) return;
		int now = MSTime();
		if (fSecondAt == 0) { fSecondAt = now; fLastMs = now; return; }
		int ms = now - fLastMs;
		fLastMs = now;
		fFrames++;
		fSum += ms;
		if (ms > fWorst) fWorst = ms;
		if (ms >= HITCH_MS && ++fHitches <= 3) Console.Printf("RSQLOG t%d HITCH %d ms", level.maptime, ms);   // at most 3 a second; FPS says the worst
		if (now - fSecondAt >= 1000)
		{
			Console.Printf("RSQLOG t%d FPS %d draws, longest wait %d ms", level.maptime, fFrames, fWorst);
			fFrames = 0; fSum = 0; fWorst = 0; fHitches = 0; fSecondAt = now;
		}
	}
}
