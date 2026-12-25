// RSQ Companion: HE PLAYS (the owner, 2026-12-24: "play pool, hang out"; his yes to the Break Room's games 2026-12-25). THE HOCKEY IS RUN AND SEEN (play5, 2026-12-25), THE POOL TOO (play6) (notes/TO_TEST.md).
//
// In RSQ Arcade Systems' Break Room. YOU TAKE A PADDLE OR A CUE: he comes over and takes the other end, or the other cue. You put it down for good: he plays on a while
// against the room's own monster and goes. With nobody asking, in the lounge, he goes and plays one of them himself now and then (lounge.zs).
// The game's own head plays for him, as it does for its monsters (ArcadeSystems/zscript/rsqas/seats.zs, RSQAS_SeatService). Here is only his body: he stands where he is
// told, bends as far as he must, and his hands are on the paddle or the cue (body.zs ReachArm).
// A point is a nod, a point lost a shake of the head, a game won his flex (the filmed one). No words.
// Use on him, an order to come, or a monster: he puts it down and comes. Told to stay in the room he plays all the same.
// Switch: Plays Games (rsqco_games, on). NUMBERS: this lane's.

extend class RSQCO_Marine
{
	const LGW_SEAT = 40;            // (lounge.zs: what he is about, past the end of its list)
	const SE_ALONE = 2800;          // tics he plays with you not at it
	const SE_AFTER = 350;           // ...and once you have put yours down
	String seToy; int seSeat;       // the game and his seat in it; seSit: he has it
	bool seSit;
	int seNext, seUntil, seLost, seNews;
	transient Service seSvc; transient bool seAsked;
	Actor seStand, seHand0, seHand1, seLook;
	transient CVar cvGames;
	int nPlayed, nPlayWon;

	private Service SeatSvc()
	{
		if (!seAsked) { seAsked = true; seSvc = RSQCO_Series.Ask("RSQAS_SeatService"); }
		return seSvc;
	}
	private bool SeatOn()
	{
		if (cvGames == null) cvGames = CVar.FindCVar("rsqco_games");
		return mate == 0 && (cvGames == null || cvGames.GetBool()) && SeatSvc() != null;
	}

	// (marine.zs Think, before the lounge) once a tic. True: he is at a game
	bool SeatTick()
	{
		int now = level.maptime;
		if (seSit) return SeatPlay();
		if (!InRoom() || !SeatOn() || leader == null || hand == null || duelOn || against || hunting || foe != null || heDown || body == null || !body.captured) return false;
		if (lgNow == LG_DO && lgWhat == LGW_SEAT) return SeatSit();
		if (now < seNext) return false;
		seNext = now + 18;
		if (lgWhat == LGW_SEAT && lgNow == LG_WALK) return false;           // (on his way)
		// are you at one of them, with the other place free?
		for (int i = 0; i < 2; i++)
		{
			String t = i == 0 ? "hockey" : "pool";
			int his = seSvc.GetInt("his", t);
			if (his < 0 || seSvc.GetInt("free", t, 1 - his) != 1) continue;
			if (OnRest()) { LgOver("you are at a game"); RestWake(1.6); seNext = now + 35; return false; }
			if (body.shotOn || !OnFloor() || !SeatGo(t, 1 - his)) seNext = now + 70;
			return false;
		}
		return false;
	}

	// off to that seat. The walk is the lounge's own (lounge.zs LoungeTick)
	bool SeatGo(String t, int s)
	{
		let f = hand.FloorPlan(self);
		if (!f.done) return false;
		Actor table = LgFind(t == "hockey" ? "RSQAS_PropHockey" : "RSQAS_PropPool");
		if (table == null) return false;
		LgOver("a game");
		// the hockey's ends are south (0) and north (1) of its middle; at the pool table any side will do
		Vector2 at2 = t == "hockey" ? table.pos.xy + (0, s == 1 ? 48.0 : -48.0) : table.pos.xy;
		if (!(t == "hockey" ? LgStand(f, at2, 0.0, 64.0) : LgEdge(f, table)) || !f.Way(pos.xy, lgTo, lgWay)) { nLgNoWay++; return false; }
		lgSee = table.pos + (0, 0, 24.0);
		seToy = t; seSeat = s;
		lgWhat = LGW_SEAT; lgNow = LG_WALK; lgTic = level.maptime; lgAt = 0; lgStuck = 0; lgFilms = 0;
		Say(String.Format("GAMES off to the %s, place %d, %d squares", t, s, lgWay.Size()));
		return true;
	}

	// (lounge.zs LgBegin) he had come to lean on a table: would he rather play?
	bool SeatInstead(String t)
	{
		if (!SeatOn() || random[RSQCO_Idle](0, 99) >= 60) return false;
		int s = random[RSQCO_Idle](0, 1);
		for (int k = 0; k < 2; k++)
		{
			if (k == 1) s = 1 - s;
			if (seSvc.GetInt("free", t, s) != 1) continue;
			if (t == "hockey") return SeatGo(t, s);
			seToy = t; seSeat = s; lgWhat = LGW_SEAT; lgNow = LG_DO;
			return true;
		}
		return false;
	}

	// he is beside it
	private bool SeatSit()
	{
		int now = level.maptime;
		if (seSvc.GetInt("sit", seToy, seSeat, 0, self) != 1)
		{
			// (its shot is being played, or somebody was quicker: he waits a moment, then lets it be)
			if (now > lgTic + 700) { LgOver("no place at the table"); return false; }
			vel.xy = (0, 0);
			return false;
		}
		seStand = Actor(seSvc.GetObject("stand", seToy, seSeat));
		seHand0 = Actor(seSvc.GetObject("hand0", seToy, seSeat));
		seHand1 = Actor(seSvc.GetObject("hand1", seToy, seSeat));
		seLook = Actor(seSvc.GetObject("look", seToy, seSeat));
		seSit = true; seLost = 0; seNews = 0;
		seUntil = now + (seSvc.GetInt("his", seToy) >= 0 ? SE_AFTER : SE_ALONE);      // (he came for you: he goes soon after you do)
		body.RestOver();
		nPlayed++;
		Say(String.Format("GAMES he plays: %s, place %d", seToy, seSeat));
		return SeatPlay();
	}

	private bool SeatPlay()
	{
		int now = level.maptime;
		bool there = seSvc != null && seStand != null && seSvc.GetInt("mine", seToy, seSeat, 0, self) == 1;
		if (!there || !InRoom() || !SeatOn() || leader == null || hand == null || body == null || duelOn || against || foe != null || now < hurtTic + 5 || heDown || lgNow != LG_DO || lgWhat != LGW_SEAT)
		{
			SeatUp(there ? "something is up" : "his place is gone");
			LgOver("the game is over");
			return false;
		}
		if (seSvc.GetInt("his", seToy) >= 0) seUntil = max(seUntil, now + SE_AFTER);
		int hands = seSvc.GetInt("hands", seToy, seSeat);
		if (now > seUntil && (hands & 8) == 0 && !body.shotOn) { SeatUp("he has had enough"); LgOver("he has played"); return false; }

		// ---- his feet
		Vector2 d = seStand.pos.xy - pos.xy;
		double far = d.Length(), pace = far < 0.4 ? 0.0 : min(far, 3.4);
		vel.xy = pace > 0 ? d / far * pace : (0, 0);
		if (far > 40.0 && (pos.xy - lastPos.xy).Length() < 0.4) { if (++seLost > 105) { SeatUp("he can not get round"); LgOver("he can not get round"); return false; } }
		else seLost = max(seLost - 1, 0);

		// ---- his chest: at the pool table a man stands turned from his cue, the bridge hand's shoulder to it
		bool shot = (hands & 8) != 0;
		wantYaw = seStand.angle - (shot ? 42.0 : 0.0);
		if (pace > 1.5 && !shot) wantYaw = atan2(d.y, d.x);
		angle += clamp(DeltaAngle(angle, wantYaw), -14.0, 14.0);
		wantLook = seLook != null && !seLook.bInvisible ? seLook.pos : seStand.pos + (cos(seStand.angle) * 60.0, sin(seStand.angle) * 60.0, 26.0);
		if (seToy == "pool" && !shot && now % 330 < 60) wantLook = leader.pos + (0, 0, leader.height * 0.9);

		// ---- his hands
		body.reOn[0] = (hands & 1) != 0 && seHand0 != null && !body.shotOn;
		body.reOn[1] = (hands & 2) != 0 && seHand1 != null && !body.shotOn;
		body.reStick = (hands & 4) != 0;
		if (seHand0 != null)
		{
			body.reAt[0] = seHand0.pos;
			body.reWay = (cos(seHand0.angle) * cos(seHand0.pitch), sin(seHand0.angle) * cos(seHand0.pitch), -sin(seHand0.pitch));
		}
		if (seHand1 != null) body.reAt[1] = seHand1.pos;
		body.ReachBend(self, shot ? 1 : 0, pace < 1.5 || seToy == "hockey");

		// ---- how it goes
		int news = seSvc.GetInt("news", seToy, seSeat);
		if (news != 0) { seNews = news; ackTics = 0; seLost = 0; SeatNews(news); }
		wantGesture = pace > 0.5 ? 1 : 0;
		if (ackTics > 0) { ackTics--; wantGesture = refused ? 4 : 3; }
		bool walkingNow = InStateSequence(CurState, FindState("See"));
		if (pace > 0.5 && !walkingNow) SetStateLabel("See");
		else if (pace <= 0.5 && walkingNow) SetStateLabel("Spawn");
		holding = false; stalls = 0; bump = 0;
		markTic = now; markDist = 1000000.0; markPos = pos; markAt = at;
		return true;
	}

	private void SeatNews(int news)
	{
		refused = news == 2 || news == 4;
		ackTics = news > 2 ? 30 : 20;
		if (news == 3)
		{
			nPlayWon++;
			body.reOn[0] = false; body.reOn[1] = false;
			body.DoMove("flex", wantYaw, 1.0);
			if (body.shotOn) seSvc.GetInt("busy", seToy, seSeat, 90);
		}
		if (news > 2) Say(String.Format("GAMES %s: %s", seToy, news == 3 ? "he has won" : "he has lost"));
	}

	// (lounge.zs LgOver too) he puts it down
	void SeatUp(String why)
	{
		if (body != null) { body.reOn[0] = false; body.reOn[1] = false; body.reStick = false; body.reWant = 0; }
		if (!seSit) return;
		seSit = false;
		if (seSvc != null && seSvc.GetInt("mine", seToy, seSeat, 0, self) == 1) seSvc.GetInt("up", seToy, seSeat);
		seStand = null; seHand0 = null; seHand1 = null; seLook = null;
		seNext = level.maptime + 105;
		Say("GAMES over: " .. why);
	}

	// ---- WHAT HE CARRIES, for the gun bench (series.zs): his three, one after another
	RSQCO_Gun KitNth(int n)
	{
		if (!Kitted() || n < 0 || n > 3) return null;
		LoadoutRead();
		Array<String> had;
		for (int k = 0; k < 3; k++)
		{
			RSQCO_Gun g = null;
			if (k == 0) g = MainGun(); else if (k == 2) g = Sidearm(); else if (loHeavy != "") g = hand.guns.Find(loHeavy);
			if (g == null || g.weapon == "" || had.Find(g.weapon) != had.Size()) continue;
			if (had.Size() == n) return g;
			had.Push(g.weapon);
		}
		return null;
	}
	// a gun held at his chest off the bench. True: he has one like it from now on
	bool Offered(Actor g, Name cls)
	{
		if (g == null || isDown || mate > 0 || !Kitted() || Distance2D(g) > 40.0 || g.pos.z < pos.z + 16.0 || g.pos.z > pos.z + height + 8.0) return false;
		class<Weapon> wc = cls;
		if (wc == null) return false;
		let e = TableGunOf(wc);
		if (e == null) { refused = true; ackTics = 30; return false; }
		LoadoutSet(e);
		return true;
	}
}

// ==== HIS HANDS ON A THING, AND HIS BACK BENT TO IT
extend class RSQCO_Body
{
	bool reOn[2];                   // this hand is on something (map units, where the closed fingers go round it)
	Vector3 reAt[2];
	bool reStick;                   // a stick: through his right fist, reWay toward its point; his left lies under it
	Vector3 reWay;
	double reWant;                  // how far he should bend
	bool rePrev[2]; double reA[2], reP[2], reR[2];
	// the answer (ReachArm)
	Vector3 reHand, reWrist, reX, reY, reZ, reHint;
	double reYa, rePi, reRo;
	int reFing;

	// his right arm with his saber in it: moved here from body.zs Pose as it was, 2026-12-25
	void SaberArm(Vector3 sh, double hs, double sc)
	{
		Vector3 up = (0, 0, 1), fw = (cos(chestYaw), sin(chestYaw), 0), lf = (-fw.y, fw.x, 0), wrOff = RSQCO_C.Wrist(0);
		// HIS SABER. A hilt goes through this fist 50 degrees up from the hand's own front, the tilt RSQ Saber holds yours at (zscript.txt Up:
		// 50); seen down that line its four fingers lie one behind another (hand_r.md3, its grip, drawn and looked at, 2026-12-24). What is
		// left free, the turn about the hilt, brings the hand's back as near as it can to his forearm's way.
		double armLen = (RSQCO_B.ArmL1(kind, 0) + RSQCO_B.ArmL2(kind, 0)) * sc;
		Vector3 way = RSQCO_M.Norm(svFw * svDir.x + svLf * svDir.y + up * svDir.z, up);
		Vector3 hilt = sh + svFw * svRel.x + svLf * svRel.y + up * svRel.z;
		Vector3 fa = RSQCO_M.Norm(hilt - sh, svFw);
		Vector3 pr = RSQCO_M.Norm(fa - way * (fa dot way), RSQCO_M.Norm(svFw - way * (svFw dot way), svLf));
		Vector3 ax = way * 0.6428 + pr * 0.7660;
		Vector3 az = way * 0.7660 - pr * 0.6428;
		Vector3 ay = az cross ax;
		reX = ax; reY = ay; reZ = az;
		Vector3 fist = (ax * -1.86 + ay * -1.13 + az * -1.05) * hs;      // from the hand's own middle to the hole in it
		reHand = hilt - fist;
		[reYa, rePi, reRo] = RSQCO_M.AxesToEuler(ax, ay, svPrev, svA, svP, svR);
		svPrev = true; svA = reYa; svP = rePi; svR = reRo;
		reWrist = reHand + (ax * wrOff.x + ay * wrOff.y + az * wrOff.z) * hs;
		double far = (reWrist - sh).Length();
		if (far > armLen * 0.98)
		{
			Vector3 pull = (reWrist - sh) * (armLen * 0.98 / far - 1.0);
			reWrist += pull; reHand += pull;
		}
		reFing = H_GRIP;
		reHint = lf * (-0.75) - up * 0.9 - fw * 0.2;       // the elbow down and out to the right
		svSh = sh; svArm = armLen; svAt = reHand + fist; svWay = way; svHas = true;
	}

	// how far must he bend at the hips so that the hand gets there. One number, eased; the turn is worked out by his feet and chest already
	void ReachBend(Actor m, int farHand, bool may)
	{
		double ps = level.pixelstretch;
		if (ps < 0.1) ps = 1.2;
		double sc = EYE * ps / RSQCO_B.EyeHeight(kind);
		double arm1 = (RSQCO_B.ArmL1(kind, 0) + RSQCO_B.ArmL2(kind, 0)) * sc * 0.93;
		Vector3 e = RSQCO_B.Eye(kind), h = (RSQCO_B.Hip(kind, 0) + RSQCO_B.Hip(kind, 1)) * 0.5;
		double hipZ = (RSQCO_B.EyeHeight(kind) - e.z + h.z) * sc;
		reWant = 0;
		if (may && reOn[farHand])
		{
			Vector3 fw = (cos(chestYaw), sin(chestYaw), 0), lf = (-fw.y, fw.x, 0);
			Vector3 shc = RSQCO_B.Shoulder(kind, farHand), t = (reAt[farHand].x - m.pos.x, reAt[farHand].y - m.pos.y, (reAt[farHand].z - m.pos.z) * ps);
			for (int b = 0; b <= 80; b += 5)
			{
				reWant = b;
				double up = (shc.z - h.z) * sc;
				Vector3 s = fw * (sin(double(b)) * up) + lf * (shc.y * sc) + (0, 0, hipZ + cos(double(b)) * up);
				if ((t - s).Length() <= arm1) break;
			}
		}
		svBend += clamp(reWant - svBend, -5.0, 5.0);
		svTwist = 0;
	}

	// one arm to its thing. sh: the shoulder. In visual units, as the rest of the pose
	void ReachArm(int sd, Vector3 sh, Vector3 fw, Vector3 lf, double sc, double hs, double ps)
	{
		Vector3 up = (0, 0, 1), t = (reAt[sd].x, reAt[sd].y, reAt[sd].z * ps), way = RSQCO_M.Norm((reWay.x, reWay.y, reWay.z * ps), up);
		double armLen = (RSQCO_B.ArmL1(kind, sd) + RSQCO_B.ArmL2(kind, sd)) * sc * 0.98, sign = sd == 0 ? -1.0 : 1.0;
		if (reStick && sd == 1)
		{
			// the bridge: as far up the stick as his arm goes, back along it from where it should be
			for (int i = 0; i < 9 && (t - sh).Length() > armLen; i++) t -= way * 3.0;
		}
		Vector3 fa = RSQCO_M.Norm(t - sh, fw);
		if (reStick && sd == 0)
		{
			// (as his saber's hilt, body.zs: 50 degrees up from the hand's own front)
			Vector3 pr = RSQCO_M.Norm(fa - way * (fa dot way), RSQCO_M.Norm(fw - way * (fw dot way), lf));
			reX = way * 0.6428 + pr * 0.7660;
			reZ = way * 0.7660 - pr * 0.6428;
		}
		else
		{
			// the palm down on it, the fingers the way the arm goes (on the stick: along it)
			Vector3 a = reStick ? way : (fa.x, fa.y, 0);
			reX = RSQCO_M.Norm(RSQCO_M.Norm(a, fw) - up * 0.17, fw);
			reZ = RSQCO_M.Norm(up - reX * (up dot reX), up);
		}
		reY = reZ cross reX;
		bool flat = reStick && sd == 1;
		reFing = flat ? H_OPEN : H_GRIP;
		// from the hand's own middle to the hollow of the closed fingers (body.zs, measured off its grip); flat, the stick lies on its back
		Vector3 hollow = flat ? reZ * (1.3 * hs) : (reX * -1.86 + reY * (sign * 1.13) + reZ * -1.05) * hs;
		reHand = t - hollow;
		[reYa, rePi, reRo] = RSQCO_M.AxesToEuler(reX, reY, rePrev[sd], reA[sd], reP[sd], reR[sd]);
		rePrev[sd] = true; reA[sd] = reYa; reP[sd] = rePi; reR[sd] = reRo;
		Vector3 wo = RSQCO_C.Wrist(sd);
		reWrist = reHand + (reX * wo.x + reY * wo.y + reZ * wo.z) * hs;
		double far = (reWrist - sh).Length();
		if (far > armLen)
		{
			Vector3 pull = (reWrist - sh) * (armLen / far - 1.0);
			reWrist += pull; reHand += pull;
		}
		reHint = lf * (sign * 0.8) - up * 0.5 - fw * 0.3;                   // the elbow out
	}
}
