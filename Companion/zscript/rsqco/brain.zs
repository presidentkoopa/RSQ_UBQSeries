// RSQ Companion: HIS BRAIN (work order H10; the owner's two research reports of 2026-12-24, notes/PARTNER_REPORT.md and PARTNER_REPORT_2.md).
// Run on the rig: notes/TO_TEST.md.
//
// Until now he ran down one list and the first thing on it that wanted him got him. This file is what he KNOWS and what it lets him do. The
// things he does are still in their own files; they ask here first. Switch: He Thinks For Himself (rsqco_brain, on). Off, he is the marine
// he was, to the letter: every function here then answers what the code did before.
//
//   HOW BAD IT IS     one number, 0 to 100 (BnDanger): how long would you live if you stood still? What comes at you a second, over your health and
//                     what your armour would take; 100 times 5 over (5 and the seconds left). It rises at once and falls slowly. Four
//                     bands (BnBand): easy, working, hard, falling apart. The same for him (bnHisDanger).
//   WHOSE IS IT       every awake monster has a claim, 0 to 1 (BnClaim): how much it is YOURS, by where your guns point, where you look, what you
//                     hurt and what you walk at. He leaves yours alone, more so the easier the fight.
//   WHICH ONE         a score a monster (BnWorth): what must die first in Doom, what is about to hit you, what you cannot see. What has just hurt
//                     you is his for three seconds.
//   WHOSE KILLS       his share of the last twenty. In an easy fight, over a third of them his, he stops finishing. When it is hard all of that is off
//                     and he kills whatever he can.
//   COVERING YOU      while you reload, or are badly hurt, in a fight: his gun does not hold back and he starts nothing that takes him away (BnCover).
//   WHAT FIRST        his arm's moves by a score and not by the order they were written in (BnMoves).
//
// FROM THE REPORTS: the bands and their numbers, the danger formula, the claims, the scores (PARTNER_REPORT 2.2 to 2.7: that researcher's own
// reckoning, marked GUESS there); follow 0, attack 20 to 40, support 25 to 45, reaction 50 to 70 (Dragon Age: Inquisition's); a new target must be
// a quarter better or clearly nearer (0.7, a Counter-Strike bot's); what hurt you is avenged inside three seconds (PARTNER_REPORT_2 C1);
// never point at what you could not then see (Ellie).
// NOT TAKEN, and why: "what you threw into the air is yours" (the owner: "Let him finish it", tandem.zs); weaker bullets (both say no).
// THE OWNER'S RULE 3, your kills stay yours, stands while the fight is easy or working. In a hard one he finishes them: that is new.
extend class RSQCO_Marine
{
	const BN_SENSE = 9;             // tics between two looks round
	const BN_MOST = 64;             // monsters he keeps in mind
	const BN_FAR = 1024.0;
	// BN_SHARE (a setting now: tune.zs) was 0.35;          // of the last BN_LAST kills
	const BN_LAST = 20;
	const BN_SHOWN = 700;           // tics: he may always have one you see, this long after the last
	const BN_AVENGE = 105;
	const BN_KIND = 1050;           // tics between two kindnesses of any sort

	Array<Actor> bnWho;             // the awake monsters about you, and of each:
	Array<double> bnClaim;
	Array<double> bnPts;            // what it is worth in danger, before who it is after
	Array<int> bnSeeYou, bnSeeHim;  // is there a clear line from it to you, to him (asked in turn, two monsters a tic)
	int bnAsk;                      // whose turn it is
	double bnDanger, bnHisDanger;
	double bnBehind;                // the share of them behind you
	int bnNear;                     // how many are within 512 of you
	int bnHardTic, bnPeak;          // since when it has been this bad (0: it is not); the worst of this fight
	Actor bnHurtBy; int bnHurtTic;  // what hurt you last
	Array<int> bnKill;              // the last kills, 1 his
	int bnKills0, bnAll0, bnShownTic;
	bool bnKills0Set;
	int bnKindNext;
	int bnAct;                      // the move he is in (BnMoves), -1 none
	int bnCoverTic;
	int bnTookTic; Actor bnTook;    // since when he is on the monster he is on
	int bnSenseTic;                 // when he last looked round
	transient Weapon bnRlOf; transient State bnRlState;      // your gun's Reload state, looked up once a gun
	// what each kind of monster has really done to you, for packs whose monsters are not Doom's
	Array<String> bnKind; Array<double> bnDealt, bnAwake;
	transient CVar cvBrain;

	bool BrainOn()
	{
		if (cvBrain == null) cvBrain = CVar.FindCVar("rsqco_brain");
		return cvBrain == null || cvBrain.GetBool();
	}

	// 0 easy, 1 working, 2 hard, 3 falling apart
	int BnBand() { return bnDanger < 25.0 ? 0 : bnDanger < 50.0 ? 1 : bnDanger < 70.0 ? 2 : 3; }

	double BnClaimOf(Actor mo)
	{
		int i = bnWho.Find(mo);
		return i < bnWho.Size() ? bnClaim[i] : 0.0;
	}
	bool BnSeesYou(Actor mo)
	{
		int i = bnWho.Find(mo);
		return i < bnWho.Size() ? bnSeeYou[i] != 0 : leader.CheckSight(mo);
	}
	bool BnSeesHim(Actor mo)
	{
		int i = bnWho.Find(mo);
		return i < bnWho.Size() ? bnSeeHim[i] != 0 : CheckSight(mo);
	}
	// how far off the way you look, degrees
	double BnOff(Actor mo) { return abs(leader.DeltaAngle(leader.angle, leader.AngleTo(mo))); }

	// RULE 3, for every blow of his: is this one to be left on its last point of health?
	bool Spares(Actor v)
	{
		if (v == null) return false;
		if (!BrainOn()) return v.bBoss || HisLately(v);
		if (leader == null || v == leader || SdHostile(v)) return false;                        // (you, in a duel: his gun's butt and his saw ask this too, and would have left you on your last point)
		if (v.bBoss) return true;                                               // the big one is yours, whatever happens
		if (v == rvOwn) return false;                                           // its kind put you DOWN once: this one is his (rival.zs)
		if (BnBand() >= 2 || BnCover()) return false;
		if (HisLately(v) || BnClaimOf(v) >= 0.6) return v.target != leader || leader.health >= 50 || !BnClose(v);      // (yours; but not if it is on you and you are badly hurt)
		// he has had more than his share, and you have seen him kill lately: he only holds it for you
		return v != bnHurtBy && BnHisShare() > BN_SHARE && level.maptime < bnShownTic + BN_SHOWN && BnOff(v) < 60.0 && BnSeesYou(v);
	}
	bool BnClose(Actor v) { return v.Distance2D(leader) < 128.0; }

	double BnHisShare()
	{
		int n = bnKill.Size();
		if (n < 6) return 0;
		int his = 0;
		for (int i = 0; i < n; i++) his += bnKill[i];
		return double(his) / n;
	}

	// ---- WHAT A MONSTER IS WORTH IN DANGER: damage a second to a man who does not stand still, at 20 metres, reckoned from Doom's own attack code
	// (PARTNER_REPORT 2.3). near: closer than 384 units. For a monster that is none of Doom's: by its health.
	double BnPoints(Actor mo)
	{
		double far = mo.Distance2D(leader);
		bool close = far < 384.0;
		double p;
		if (mo is "ZombieMan") p = close ? 1.2 : 0.3;
		else if (mo is "ShotgunGuy") p = close ? 4.0 : 1.0;
		else if (mo is "ChaingunGuy") p = close ? 20.0 : 11.0;
		else if (mo is "DoomImp") p = 1.3;
		else if (mo is "Demon" || mo is "LostSoul") p = far < 128.0 ? 8.0 : 0.5;
		else if (mo is "PainElemental") p = 3.0;
		else if (mo is "Cacodemon") p = 2.1;
		else if (mo is "BaronOfHell") p = 3.3;                                  // (the hell knight too)
		else if (mo is "Revenant") p = 7.0;
		else if (mo is "Fatso") p = close ? 7.0 : 4.0;
		else if (mo is "Arachnotron") p = 20.0;
		else if (mo is "Archvile") p = close ? 25.0 : 17.0;
		else if (mo is "Cyberdemon" || mo is "SpiderMastermind") p = close ? 34.0 : 24.0;
		else
		{
			int hp = mo.SpawnHealth();
			p = hp <= 40 ? 1.0 : hp <= 90 ? 2.0 : hp <= 200 ? 3.0 : hp <= 450 ? 4.0 : hp <= 700 ? 7.0 : hp <= 1500 ? 6.0 : 24.0;
		}
		// and what this kind has really done to you, once it has been at it for twenty seconds
		int k = bnKind.Find(mo.GetClassName() .. "");
		if (k < bnKind.Size() && bnAwake[k] > 20.0) p = p * 0.5 + min(bnDealt[k] / bnAwake[k], 60.0) * 0.5;
		return p;
	}

	// (handler.zs WorldThingDamaged) a monster has hurt you
	void BnHurt(Actor by, int damage)
	{
		if (by == null || !by.bIsMonster || by.bFriendly) return;
		bnHurtBy = by; bnHurtTic = level.maptime;
		String c = by.GetClassName() .. "";
		int k = bnKind.Find(c);
		if (k == bnKind.Size()) { if (k >= 60) return; bnKind.Push(c); bnDealt.Push(0); bnAwake.Push(0); }
		bnDealt[k] += damage;
	}

	// ==== once a tic (Think), whatever else he is at
	void BnTick()
	{
		int now = level.maptime;
		if (leader == null || !BrainOn()) return;
		// whose line is clear: two monsters a tic, in turn
		for (int n = 0; n < 2 && bnWho.Size() > 0; n++)
		{
			bnAsk = (bnAsk + 1) % bnWho.Size();
			Actor mo = bnWho[bnAsk];
			if (mo == null) continue;
			bnSeeYou[bnAsk] = YouSee1(mo) ? 1 : 0;
			bnSeeHim[bnAsk] = CheckSight(mo) ? 1 : 0;
		}
		if (foe != bnTook) { bnTook = foe; bnTookTic = now; }
		if (bnHurtBy != null && (now > bnHurtTic + BN_AVENGE || !Hostile(bnHurtBy))) bnHurtBy = null;
		if (((now + born) % BN_SENSE) == 0) BnSenses();
	}

	// (whom you see is the same for all of them: Rip has looked)
	private bool YouSee1(Actor mo) { return mate > 0 && hand != null && hand.marine != null && hand.marine.leader == leader ? hand.marine.BnSeesYou(mo) : leader.CheckSight(mo); }
	private void BnSenses()
	{
		int now = level.maptime;
		// ---- who is about: the awake ones. What he knew of each is kept
		for (int i = bnWho.Size() - 1; i >= 0; i--)
		{
			Actor mo = bnWho[i];
			if (mo != null && Hostile(mo) && mo.target != null && mo.Distance2D(leader) < BN_FAR * 1.3) continue;
			bnWho.Delete(i); bnClaim.Delete(i); bnPts.Delete(i); bnSeeYou.Delete(i); bnSeeHim.Delete(i);
		}
		Array<Actor> about;
		if (hand != null) hand.MobsBy(leader, BN_FAR, about);                   // (one list for all of them: handler.zs. It was a walk past every thing in reach)
		for (int i = 0; i < about.Size() && bnWho.Size() < BN_MOST; i++)
		{
			Actor mo = about[i];
			if (mo == null || mo == leader || mo.target == null || !Hostile(mo) || mo.Distance2D(leader) > BN_FAR) continue;
			if (bnWho.Find(mo) != bnWho.Size()) continue;
			bnWho.Push(mo); bnClaim.Push(0); bnPts.Push(0);
			bnSeeYou.Push(YouSee1(mo) ? 1 : 0); bnSeeHim.Push(CheckSight(mo) ? 1 : 0);
		}
		// ---- where your guns point: the controllers in the headset (RSQ Saber's reading of the engine: the angle is 90 short, the pitch turned over)
		bool vr = RSQCO_Hands.InVR(leader);
		double gunA = vr ? leader.AttackAngle + 90.0 : leader.angle;
		double offA = vr && leader.player.OffhandWeapon != null ? leader.OffhandAngle + 90.0 : gunA;
		double pace = leader.vel.xy.Length();
		double going = pace > 2.0 ? atan2(leader.vel.y, leader.vel.x) : 0;
		// ---- each of them
		double yours = 0, his = 0;
		int behind = 0;
		bnNear = 0;
		for (int k = 0; k < 8; k++) { bnTopA[k] = 0; bnTopB[k] = 0; }
		// (whose a monster is, and how bad for you, is reckoned from where YOU stand: Rip has done it, a few tics ago at the most. The others take his word)
		RSQCO_Marine rip = null;
		if (mate > 0 && hand != null) rip = hand.marine;
		if (rip != null && (rip.leader != leader || rip.bnSenseTic == 0 || now > rip.bnSenseTic + BN_SENSE)) rip = null;
		for (int i = 0; i < bnWho.Size(); i++)
		{
			Actor mo = bnWho[i];
			double far = max(mo.Distance2D(leader), 1.0);
			double bear = leader.AngleTo(mo);
			double p = -1.0;
			if (rip != null)
			{
				int j = rip.bnWho.Find(mo);
				if (j < rip.bnWho.Size()) { bnClaim[i] = rip.bnClaim[j]; p = rip.bnPts[j]; }
			}
			if (p < 0)
			{
			double half = atan2(mo.radius, far);                                // (half its own width, as you see it)
			// whose is it
			double c = bnClaim[i];
			bool said = false;
			if (abs(leader.DeltaAngle(gunA, bear)) < 6.0 + half || abs(leader.DeltaAngle(offA, bear)) < 6.0 + half) { c += 0.25; said = true; }
			if (abs(leader.DeltaAngle(leader.angle, bear)) < 12.0 + half) { c += 0.10; said = true; }
			if (pace > 2.0 && abs(leader.DeltaAngle(going, bear)) < 25.0) { c += 0.10; said = true; }
			if (HisLately(mo)) { c = 1.0; said = true; }
			if (!said) c *= 0.85;
			if (bnSeeYou[i] == 0) c = min(c, 0.3);                              // (through a wall it is nobody's)
			bnClaim[i] = clamp(c, 0.0, 1.0);
			// how bad is it
			p = BnPoints(mo);
			int k = bnKind.Find(mo.GetClassName() .. "");
			if (k == bnKind.Size() && k < 60) { bnKind.Push(mo.GetClassName() .. ""); bnDealt.Push(0); bnAwake.Push(0); }
			if (k < bnKind.Size() && mo.target == leader && bnSeeYou[i] != 0) bnAwake[k] += BN_SENSE / 35.0;
			}
			bnPts[i] = p;
			bool atYou = mo.target == leader, atHim = mo.target == self;
			double w = (atYou || atHim) ? 1.0 : 0.1;                            // (at another monster)
			if (bnSeeYou[i] == 0 && bnSeeHim[i] == 0) w *= 0.4;
			double wh = (atHim ? 1.0 : atYou ? 0.3 : 0.1) * (bnSeeHim[i] != 0 ? 1.0 : 0.4);
			yours += p * w; his += p * wh;
			BnTop(p * w, p * wh);
			if (far < 512.0) bnNear++;
			if (abs(leader.DeltaAngle(leader.angle, bear)) > 100.0) behind++;
		}
		bnBehind = bnWho.Size() > 0 ? double(behind) / bnWho.Size() : 0;
		// (from the ninth worst on they stand in each other's way: a quarter)
		double t1 = 0, t2 = 0;
		for (int k = 0; k < 8; k++) { t1 += bnTopA[k]; t2 += bnTopB[k]; }
		yours = t1 + (yours - t1) * 0.25; his = t2 + (his - t2) * 0.25;
		// ---- how long would you live
		double life = max(leader.health, 1);
		let ar = BasicArmor(leader.FindInventory("BasicArmor"));
		if (ar != null && ar.Amount > 0 && ar.SavePercent > 0.01) life += min(ar.Amount, leader.health * ar.SavePercent / max(1.0 - ar.SavePercent, 0.1));
		double d = yours > 0.05 ? 500.0 / (5.0 + life / yours) : 0;
		if (yours > 0.05 && leader.player != null && leader.player.ReadyWeapon != null)
		{
			let w = leader.player.ReadyWeapon;
			if (YouReload() || (w.Ammo1 != null && w.Ammo1.Amount <= 0 && w.AmmoUse1 > 0)) d += 10.0;
		}
		d = min(d, 100.0);
		bnDanger = d > bnDanger ? d : max(d, bnDanger - 10.0 * BN_SENSE / 35.0);
		double dh = his > 0.05 ? min(500.0 / (5.0 + max(health, 1) / his), 100.0) : 0;
		bnHisDanger = dh > bnHisDanger ? dh : max(dh, bnHisDanger - 10.0 * BN_SENSE / 35.0);
		if (BnBand() >= 3) { if (bnHardTic == 0) bnHardTic = now; } else bnHardTic = 0;
		if (bnWho.Size() == 0 && bnDanger < 5.0) bnPeak = 0; else bnPeak = max(bnPeak, int(bnDanger));
		// ---- whose kills
		if (!bnKills0Set) { bnKills0Set = true; bnKills0 = nKills; bnAll0 = level.killed_monsters; bnShownTic = now; }
		int mine = nKills - bnKills0, all = level.killed_monsters - bnAll0;
		bnKills0 = nKills; bnAll0 = level.killed_monsters;
		for (int i = 0; i < all && i < BN_LAST; i++) bnKill.Push(i < mine ? 1 : 0);
		while (bnKill.Size() > BN_LAST) bnKill.Delete(0);
		if (mine > 0 && CheckSight(leader) && BnOff(self) < 60.0) bnShownTic = now;
		bnSenseTic = now;
		if ((now + born) % 315 < BN_SENSE && bnWho.Size() > 0 && hand != null && hand.Debug())
			Say(String.Format("BRAIN danger %d (his %d), %d awake, %d%% behind you, his share %d%%, cover %d", bnDanger, bnHisDanger, bnWho.Size(), bnBehind * 100, BnHisShare() * 100, BnCover()));
	}
	double bnTopA[8], bnTopB[8];    // the eight worst of this look: for you, for him
	private void BnTop(double a, double b)
	{
		int la = 0, lb = 0;
		for (int k = 1; k < 8; k++) { if (bnTopA[k] < bnTopA[la]) la = k; if (bnTopB[k] < bnTopB[lb]) lb = k; }
		if (a > bnTopA[la]) bnTopA[la] = a;
		if (b > bnTopB[lb]) bnTopB[lb] = b;
	}

	// ---- WHICH ONE (marine.zs Pick). More is better. Below BN_NOT he does not take it at all
	const BN_NOT = -1000.0;
	double BnFirst(Actor mo)
	{
		if (mo is "Archvile") return 40;
		if (mo is "ChaingunGuy" || mo is "Arachnotron") return 30;
		if (mo is "PainElemental") return 28;
		if (mo is "Revenant") return 25;
		if (mo is "Fatso") return 20;
		if (mo is "ShotgunGuy") return mo.Distance2D(leader) < 384.0 ? 20 : 10;
		if (mo.bBoss) return 15;
		if (mo is "BaronOfHell" || mo is "Cacodemon") return 10;
		if (mo is "DoomImp" || mo is "Demon" || mo is "ZombieMan" || mo is "LostSoul") return 5;
		return clamp(BnPoints(mo) * 1.5, 5.0, 30.0);                            // (another pack's: by what it does)
	}
	double BnWorth(Actor mo)
	{
		int now = level.maptime;
		int band = BnBand();
		double far = Distance3D(mo), fromYou = mo.Distance2D(leader);
		double c = BnClaimOf(mo);
		double s = BnFirst(mo);
		if (YouOwe(mo)) return 1000.0;                                          // (you are both DOWN and this is what must die: rescue.zs)
		s += SgRests(mo);                                                       // (he has just called it and his laser rests on it: signals.zs)
		if (mo == rvOwn) return RV_OWN;                                         // (rival.zs)
		s += TandemFirst(mo) > 0 ? 200.0 : 0.0;                                 // what you threw up: he finishes it (the owner)
		bool about = (fromYou < 192.0 && mo.target == leader) || (mo.target == leader && mo.MissileState != null && mo.InStateSequence(mo.CurState, mo.MissileState));
		if (about) s += 25.0;
		if (mo.target == leader) s += 20.0;
		else if (mo.target == self) s += 10.0;
		else if (mo.target != null && mo.target.bIsMonster && !mo.target.bFriendly && fromYou > 192.0 && !(mo is "PainElemental") && !(mo is "Archvile")) s -= 30.0;      // they are at each other: let them
		if (BnOff(mo) > 60.0) s += 15.0;
		s += 15.0 * clamp((1024.0 - far) / 768.0, 0.0, 1.0);
		if (mo == bnHurtBy && now <= bnHurtTic + BN_AVENGE) s += 30.0;
		s += PeWorth(mo) + LrWorth(mo) + DrWorth(mo) + MateWorth(mo) + KxWorth(mo);                                  // (who he is: people.zs; what hurts you most: learn.zs)
		// yours: he keeps off it, less so as it gets worse. A tough one you are on he helps with (his own share of it: Spares)
		double keepOff = band == 0 ? 60.0 : band == 1 ? 40.0 : band == 2 ? 10.0 : 0.0;
		if (mo.SpawnHealth() >= 300 && band >= 1) keepOff *= 0.4;
		if (mo.bBoss && c >= 0.3 && leader.health > 50 && band < 3) keepOff = 80.0;       // the big one is yours: he keeps the small ones off you
		if (SqBig(mo)) { s += 40.0; keepOff = 0; }                              // (everybody's: squad.zs)
		s -= keepOff * c;
		if (mo == foe) s = s > 0 ? s * 1.25 + 5.0 : s + 5.0;                    // he does not swap for a hair's difference
		return s;
	}
	// may he leave the one he is on for this one? (clearly nearer, clearly better, or an arch-vile; and not before half a second)
	bool BnSwap(Actor to, double good)
	{
		if (foe == null || to == foe || !Hostile(foe) || foeSeen < level.maptime - 35) return true;
		if (to is "Archvile" || good >= 200.0 || to == bnHurtBy || KxFirst(to)) return true;
		if (level.maptime < bnTookTic + 18) return false;
		return good > BnWorth(foe) || Distance3D(to) < Distance3D(foe) * 0.7;
	}

	// ---- COVERING YOU: you are reloading, or badly hurt, and there is a fight
	// Are you reloading? Any weapon with a Reload state that is in it. (signals.zs knows more kinds)
	bool YouReload()
	{
		if (SgLoading()) return true;                                           // by hand: signals.zs SgReloads
		if (leader == null || leader.player == null || leader.player.ReadyWeapon == null) return false;
		let w = leader.player.ReadyWeapon;
		let ps = leader.player.FindPSprite(PSP_WEAPON);
		if (ps == null || ps.CurState == null) return false;
		if (w != bnRlOf) { bnRlOf = w; bnRlState = w.FindState("Reload"); }     // (asked for every monster at every choice)
		return bnRlState != null && w.InStateSequence(ps.CurState, bnRlState);
	}
	bool BnCover()
	{
		if (!BrainOn() || leader == null || duelOn || against) return false;
		if (bnDanger < 25.0) return false;
		if (leader.health < 40 || YouReload()) bnCoverTic = level.maptime + 18;     // (and half a second after)
		return level.maptime < bnCoverTic;
	}

	// (marine.zs Shoot) how much slower than his gun he fires. As it was: 2.5 times while you have hurt nothing for five seconds
	double BnSlack()
	{
		if (duelOn) return 1.0;
		bool idle = level.maptime - lastHisHurt > HIS_FOR;
		if (!BrainOn()) return idle ? 2.5 : 1.0;
		int band = BnBand();
		if (band >= 2 || BnCover() || SqHot()) return 1.0;                      // (squad.zs: another moves while he shoots)
		if (band == 0) return idle ? 2.5 : 1.5;
		return idle ? 1.8 : 1.0;
	}

	// ---- MAY HE? Asked by a thing of his before it begins (never in the middle of one)
	const BNA_GIFT = 1;             // ammo, a stimpack, a grenade thrown to you (share.zs)
	const BNA_POINT = 2;            // a target called (call.zs)
	const BNA_NADE = 3;             // a grenade of his own accord (nades.zs)
	const BNA_AWAY = 4;             // what takes him from your side: his hook at a monster, his saw
	const BNA_IDLE = 5;             // looking about, his wrist, his gun
	bool BnMay(int what, Actor who = null)
	{
		if (!BrainOn() || lsCue != "") return true;
		int now = level.maptime;
		if (what == BNA_GIFT) return BnBand() < 2 && now >= bnKindNext;
		if (what == BNA_POINT) return who == null || leader.CheckSight(who);    // never at what you could not then see
		if (what == BNA_NADE) return who == null || BnClaimOf(who) < 0.6 || BnBand() >= 2;
		if (what == BNA_AWAY) return !BnCover() && BnBand() < 3 && !RetreatOn() && sqRole == 0;       // (nor in a retreat, whose danger may have come down to hard: nothing else moves him then)
		if (what == BNA_IDLE) return bnWho.Size() == 0 && bnDanger < 10.0 && !YouReload() && sqRole == 0;      // (his look at his gun is a reload to see: not while you are in one)
		return true;
	}
	void BnDid(int what) { if (what == BNA_GIFT) bnKindNext = level.maptime + BN_KIND; }

	// ---- HIS ARM'S MOVES, by what they are worth just now. The one he is in goes on first, always. True: this tic is one of theirs.
	// (Pose, Bump and Guard are yours to start or a claw's, and come before these in Think, as they did.)
	const BNM_COUNT = 9;
	double BnMoveWorth(int m)
	{
		int band = BnBand();
		bool near = foe != null && foe.Distance2D(leader) < 128.0;              // it is on you: throw it back
		switch (m)
		{
		case 0: return near ? 62.0 : 40.0;                                      // his shield's shove
		// (never nothing: each has things of its own to see to between two goes, and asks BnMay itself before it begins one)
		case 1: return 25.0 + 20.0 * (1.0 - clamp(leader.health / 100.0, 0.0, 1.0));      // something thrown to you
		case 2: return band < 2 ? 34.0 : 5.0;                                   // an uppercut leaves the kill to you: not when it is hard
		case 3: return 36.0;                                                    // his blade
		case 4: return near ? 52.0 : 32.0;                                      // a kick, a run of blows
		case 5: return near ? 51.0 : 31.0;                                      // his fist, his boot
		case 6: return 24.0;                                                    // his whip
		case 7: return 22.0;                                                    // his disc
		case 8: return band < 2 ? 60.0 : 1.0;                                   // one held for you (headlock.zs: seldom, and it asks a lot first)
		}
		return 0;
	}
	private bool BnMoveTick(int m)
	{
		if (mate > 0 && (m == 1 || m == 8)) return false;                       // (a gift and a headlock are Rip's: mates.zs)
		switch (m)
		{
		case 0: return BashTick();
		case 1: return ShareTick();
		case 2: return UpperTick();
		case 3: return BladeTick();
		case 4: return MoveTick();
		case 5: return MeleeTick();
		case 6: return WhipTick();
		case 7: return SawTick();
		case 8: return HoldTick();
		}
		return false;
	}
	bool BnMoves()
	{
		if (!BrainOn())
		{
			// as they were written (marine.zs Think, until 2026-12-24)
			for (int m = 0; m < BNM_COUNT; m++) if (BnMoveTick(m)) return true;
			return false;
		}
		int was = bnAct;
		bnAct = -1;
		if (was >= 0 && BnMoveTick(was)) { bnAct = was; return true; }
		int asked = was >= 0 ? 1 << was : 0;                                    // (a bit for each)
		double good[9];                                                         // (reckoned once: it was done over for each of the nine, 45 times on a tic with nothing to do)
		for (int m = 0; m < BNM_COUNT; m++) good[m] = BnMoveWorth(m);
		for (int n = 0; n < BNM_COUNT; n++)
		{
			int best = -1; double top = 0;
			for (int m = 0; m < BNM_COUNT; m++)
			{
				if ((asked & (1 << m)) != 0) continue;
				double w = good[m];
				if (w > top) { top = w; best = m; }
			}
			if (best < 0) break;
			asked |= 1 << best;
			if (BnMoveTick(best)) { bnAct = best; return true; }
		}
		return false;
	}
}
