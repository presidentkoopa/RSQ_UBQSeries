// HAND SIGNS (2026-12-24, the owner: "look into e:\doomwork for bd22testv6 for the middle finger gesture from BD22"). A controller knows a grip and a trigger and where it is,
// not a finger: each sign is one of those held the way a man holds it.
//
//   the finger   grip closed, hand up, its back to them: palm to your own face. Or Brutal Doom's own button (rsqav_taunt; RSQ Controls: a stick clicked twice)
//   thumbs up    grip and trigger closed, arm out, thumb up, and held still. Your Companion takes it as a nod
//   finger gun   grip alone points (gestures.zs); then the trigger: bang. What you aim at looks round. It hurts nobody
//
// THE FINGER IS BRUTAL DOOM 22'S (DEFAULTWEAPON.dec Taunt, its script BD_Taunter). THE SAME: its four lines, one at a time; it wakes everybody in earshot; the first living enemy
// in front of you, 12 degrees either way, 2048 units, gets angry: a flinch, its war cry, and from then on it is fast and shoots more (Pain.Taunt: FASTER, MISSILEMORE,
// MISSILEEVENMORE). NOT THE SAME: that monster loses no health (there it loses one and gets it back); your hand does it, so a gun in the other one goes on firing; and with a gun in
// both hands the button still says it, there is only no hand to show.
extend class RSQAV_Handler
{
	const SG_BIRD = 8; const SG_THUMB = 9; const SG_BANG = 10;       // 8 and 9: the hand's poses (tools/signs.py)
	transient int geSign[2], geSignT[2], sgWant[2], sgAsk[2], sgSaid, sgNext, sgPoint[2];
	transient bool sgTrig[2], sgThumbed; transient int sgShot[2];                  // sgShot: tics left in which this pull of the trigger is the finger gun's. Held on after that, with the thumb up, it is a thumbs up

	private void GeSigns(PlayerInfo p, PlayerPawn pmo)
	{
		bool on = GeOn(GE_SIGNS), rightMain = !(cvScheme != null && cvScheme.GetInt() >= 10);
		for (int r = 0; r < 2; r++)
		{
			int want = 0;
			bool asked = sgAsk[r] > level.maptime;
			if (geBare[r] && (on || asked))
			{
				Vector3 raw = HandNow(pmo, r), across = HandNow(pmo, 1 - r) - raw;
				double cy, cp, cr;
				[cy, cp, cr] = RSQAV_Ctl.Turn(pmo, r, (across.x, across.y, across.z * frPs));
				Vector3 x = RSQAV_M.AxX(cy, cp), y = RSQAV_M.AxY(cy, cp, cr), z = RSQAV_M.AxZ(cy, cp, cr);
				double m = (r == 0) == rightMain ? 1.0 : -1.0;
				// (the first body's hand: it is the one with fingers, and the one a set shows)
				Vector3 pm = RSQAV_Touch.Palm3(0, m), f = RSQAV_Touch.Along3(0, m);
				Vector3 palm = x * pm.x + y * pm.y + z * pm.z, along = x * f.x + y * f.y + z * f.z, h = GeFace(r);
				Vector3 thumbUp = (along cross palm) * m;
				double off = geAt[r].Length(), slack = geSign[r] ? 0.2 : 0.0;
				Vector3 home = off > 1 ? -geAt[r] / off : (0, 0, 1);
				// both hands up close to the face is a guard (RSQ Melee's): further out than that, both may say it
				bool guard = off < (geAt[1 - r].z > -22 && geGrip[1 - r] ? 40.0 : 26.0);
				if (geGrip[r] && !guard && h.x > 14 && h.z > -24 - slack * 30 && along.z > 0.6 - slack && (palm dot home) > 0.45 - slack) want = SG_BIRD;
				else if (geGrip[r] && geTrig[r] && off > 34 && h.x > 24 && thumbUp.z > 0.80 - slack && abs(along.z) < 0.5 && geFast[r] < 1.6) want = SG_THUMB;
				if (geFast[r] > 3.0) want = 0;                             // a punch on its way
				if (asked) want = SG_BIRD;
				// the finger gun: it has pointed a moment, and then the trigger
				bool pointing = on && geGrip[r] && !geTrig[r] && want == 0 && abs(along.z) < 0.8;
				// (a finger gun has its thumb up: the hand is held as for the other sign, and that one took it. It is what the trigger did first that counts)
				if (!geTrig[r] || !geGrip[r]) sgShot[r] = 0; else if (sgShot[r] > 0) sgShot[r]--;
				if (on && want != SG_BIRD && geTrig[r] && !sgTrig[r] && sgPoint[r] >= 6 && geGrip[r]) { sgShot[r] = 26; geSign[r] = SG_BANG; geSignT[r] = 0; Bang(pmo, r, along); }
				if (sgShot[r] > 0 && want == SG_THUMB) want = 0;
				sgPoint[r] = pointing ? sgPoint[r] + 1 : 0;
			}
			else sgPoint[r] = 0;
			sgTrig[r] = geTrig[r];
			if (geSign[r] == SG_BANG && geBare[r] && geGrip[r] && geSignT[r] < 9) { geSignT[r]++; continue; }
			// held a moment before it is one (a hand on its way past is nothing), and gone at once
			if (want != geSign[r])
			{
				sgWant[r] = want ? sgWant[r] + 1 : 0;
				if (!want || asked || sgWant[r] >= (want == SG_THUMB ? 14 : 5))
				{
					geSign[r] = want; geSignT[r] = 0; sgWant[r] = 0;
					if (want == SG_BIRD && !asked) Offend(pmo);
					else if (want == SG_THUMB) Fine(pmo, r);
				}
			}
			else { geSignT[r]++; sgWant[r] = 0; }
		}
	}
	// drawn tilted by its own kick: degrees up
	private double SgKick(int r) { return geSign[r] == SG_BANG ? 16.0 * max(0.0, 1.0 - geSignT[r] / 6.0) : 0; }

	// the button: with whichever hand is free, the other one first
	private void SgButton(PlayerPawn pmo)
	{
		if (level.maptime < sgNext || EngineBody(pmo)) return;      // (the hand on him is not this body's: it cannot make the sign)
		int r = geBare[1] ? 1 : geBare[0] ? 0 : -1;
		if (r >= 0) sgAsk[r] = level.maptime + 24;
		Offend(pmo);
	}
	private void Offend(PlayerPawn pmo)
	{
		if (level.maptime < sgNext || pmo.health <= 0) return;
		sgNext = level.maptime + 35;
		pmo.A_StartSound("rsqav/offend", CHAN_VOICE);
		if (multiplayer) return;
		pmo.SoundAlert(pmo);
		Actor m = InFront(pmo, frHy, 12.0, 2048.0);
		if (!m) return;
		m.target = pmo;
		if (m.FindStateByString("Pain.Taunt", true)) { m.DamageMobj(pmo, pmo, 1, 'Taunt'); return; }
		m.bAlwaysFast = true; m.MissileChanceMult = min(m.MissileChanceMult, 0.0625);      // (the two flags, as this engine has them)
		m.A_StartSound(m.SeeSound, CHAN_VOICE);
		m.A_FaceTarget();
		State s = m.FindState('Pain'); if (!s) s = m.FindState('See');
		if (s) m.SetState(s);
	}
	private void Fine(PlayerPawn pmo, int r)
	{
		GeBuzz(pmo, r, 0.3, 3);
		if (!geMate || geMate.health <= 0 || multiplayer || !GeOn(GE_NOD)) return;       // (gestures.zs GeNod keeps who he is)
		if (pmo.Distance2D(geMate) > 700 || abs(RSQAV_M.Wrap(pmo.AngleTo(geMate) - frHy)) > 40) return;
		EventHandler.SendNetworkEvent(/*keep*/"rsqco_come");
	}
	private void Bang(PlayerPawn pmo, int r, Vector3 along)
	{
		GeBuzz(pmo, r, 0.6, 3);
		pmo.A_StartSound("weapons/sshotc", CHAN_BODY, CHANF_OVERLAP, 0.35);
		if (multiplayer) return;
		Actor m = InFront(pmo, VectorAngle(along.x, along.y), 7.0, 1200.0);
		if (!m) return;
		if (!m.target) { m.target = pmo; m.A_StartSound(m.SeeSound, CHAN_VOICE); State s = m.FindState('See'); if (s) m.SetState(s); }
		else if (m.target == pmo) m.A_FaceTarget();
	}
	// the nearest living enemy within so many degrees of a way, in sight
	private Actor InFront(PlayerPawn pmo, double way, double cone, double far)
	{
		Actor best = null; double near = far;
		let it = ThinkerIterator.Create("Actor", Thinker.STAT_DEFAULT);
		Actor a;
		while ((a = Actor(it.Next())) != null)
		{
			if (!a.bIsMonster || a.health <= 0 || a.bFriendly || !a.bShootable || a.bDormant) continue;
			double d = pmo.Distance2D(a);
			if (d >= near || d < 1) continue;
			if (abs(RSQAV_M.Wrap(pmo.AngleTo(a) - way)) > cone + atan2(a.radius, d) || !pmo.CheckSight(a)) continue;
			best = a; near = d;
		}
		return best;
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Player != consoleplayer || !playeringame[consoleplayer] || !players[consoleplayer].mo) return;
		if (e.Name ~== "rsqav_taunt") SgButton(players[consoleplayer].mo);
		else if (e.Name ~== /*keep*/"rsqtr_recenter") StartOver();
		else if (e.Name ~== /*keep*/"bonsai-level-up") LkLevel(players[consoleplayer].mo, e.Args[0], e.Args[1]);
	}
}

// IS THIS WEAPON ONLY A HAND? For RSQ Melee (its core.zs BodyHand), which punches with whatever hand is empty and cannot know a weapon set's own. Found by "RSQ_BareHands" in its name.
//     GetInt("hand", "", 0, 0, <weapon>)   0 it is not one (or nobody knows); 1 a fist, a weapon of its own; 2 an empty hand; -1 a hand with something to do
class RSQAV_RSQ_BareHands : Service
{
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let h = RSQAV_Handler(EventHandler.Find("RSQAV_Handler"));
		return request == "hand" && h ? h.HandKind(Weapon(objectArg)) : 0;
	}
}

// WHAT THE BODY IS DOING, for a room that teaches it (RSQ Controls' YOUR BODY; owner 2026-12-24 16:51: "you need a room of your own"). This machine's own player only.
//     GetInt("hand", "", <role>)     bits: 1 it is bare, 2 its grip is down, 4 its trigger. role 0 the main hand, 1 the off hand
//     GetInt("sign", "", <role>)     8 the finger, 9 thumbs up, 10 a finger gun, 0 none
//     GetInt("touch", "", <role>)    1 it lies on something, or has come up against it: a wall, a door, your own chest
//     GetInt("kick")                 1 the leg is out
//     GetInt("look")                 degrees the head is down (minus: up)
class RSQAV_BodyService : Service
{
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let h = RSQAV_Handler(EventHandler.Find("RSQAV_Handler"));
		return h ? h.Doing(request, clamp(intArg, 0, 1)) : 0;
	}
}
extend class RSQAV_Handler
{
	int Doing(String what, int r)
	{
		// (RS Engine's body is worn: it answers, asked for the first of several by the same name)
		let me = players[consoleplayer].mo;
		if (EhService(me)) return ehBody ? ehBody.GetInt(what, "", r) : 0;
		if (what == "hand") return geBare[r] | geGrip[r] << 1 | geTrig[r] << 2;
		if (what == "sign") return geSign[r];
		if (what == "touch") return geFlat[r] > 0.4 || geFeel[r];
		if (what == "kick") return kiKind != KI_NONE;
		if (what == "look") return int(frHp);
		return 0;
	}
}
