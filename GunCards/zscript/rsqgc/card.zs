// card.zs -- RSQ Gun Cards: THE CARDS ON THE GUNS (moved out of RSQ Wheel, where it was Project Wheel items 1-5).
//
// Two cards, in Ermac's Force Unleashed style and art (CREDITS.txt):
//   the small card   beside the wrist stub, right of it on the main hand, left of it on the off hand: his panel,
//                    his AMMO / MAGAZINE word, the rounds in the gun big and the reserve small (this file)
//   the watch card   check your watch, the back of the wrist to your face (Gun Cards' own reader, gestcopy.zs: the back
//                    of the wrist turned toward your eyes while you look toward it, 2026-11-27) and the full card lies flat on the back-of-the-hand side of that wrist: the gun's name, MAGAZINE / RESERVE,
//                    Gun Bonsai level, XP and upgrades (side.zs)
// A weapon with no ammo pile (a melee weapon, a tool) has no small card; on the watch it has the Weapon card with its name
// in the counts' place and the same lines (owner 2026-11-27: "Watch card with real lines"), or, for the five items
// items.zs names, their item card; an empty hand has the status card.
// Each gun has its own colour (by weapon slot), or one simple colour for every card (rsqgc_color).
//
// HOW THEY DRAW. Every piece (panel, word, each digit or letter) is a weapon layer drawn as a HUD model at the hand.
// The engine picks the hand by who owns the layer: the off hand when the owner is the off-hand gun (models.cpp:221).
// The SMALL CARD's pieces are MD3 models whose frames are their glyphs (owner 2026-11-15, option B; modelcard.zs,
// tools/gen_modelcard.py): MODELDEF is keyed by the owner's class, so the main hand's card, owned by RSQGC_CardItem, has
// its blocks here, and the off hand's, owned by the off-hand gun, has them in that gun's own pack (gen_modelcard.py). The WATCH
// card's pieces are VOXELDEF voxels (FindModelFrameRaw falls back to voxels for every class), built by tools/gen_side.py
// with their place on the hand baked in. The states live on Weapon classes (RSQGC_MCStates, RSQGC_SideStates,
// generated) so the gun's layer accepts them (p_pspr.cpp:544-551).
//
// NO LAG. The pieces are part of the hand's own draw: the same transform, the same frame, as the gun. Nothing here
// moves them per tic; the tic only decides which piece each layer shows. (rsqgc_world 1 draws the same cards as
// world quads instead, worldcard.zs: no gun can cover them, but they can trail a fast hand.)
//
// MIRRORING. The physical left hand is drawn mirrored (hw_vrmodes.cpp:467) unless its gun is NoAutoReverse, so
// every watch-card piece has a mirrored twin and the card picks per hand; the small card's models carry both in one frame. Left-handed (vr_control_scheme 10+) follows.
//
// NUDGE. A layer's x / y turn its model about the model origin, a quarter degree a unit (hw_weapon.cpp:108), about
// a millimetre at the card: rsqgc_side / rsqgc_up move the small card (or the gun's own spot, spots.zs), rsqgc_watch_up
// the watch card. Watch Card Side moves only the world watch card: the hand-drawn one has one turn, its rows (side.zs).
//
// SEE-THROUGH. A layer's alpha and render style can only be set from a state of the layer's own chain
// (A_OverlayFlags needs a calling layer, p_pspr.cpp:1011). RSQGC_CardItem keeps a hidden helper layer whose state
// sets them on every card piece made since it last ran.
//
// Needs nothing else. The watch check and the pulse check are read by Gun Cards itself (gestcopy.zs, since 2026-11-27)
// and answered by name, RSQGC_GCopyService "inspect", "pulse" and "pose.why"
// (RSQ Tactical Rig, RSQ LaserSight, RSQ Boss and RSQ PlayLog ask it); with Gun Bonsai and RSQ Gun
// Bonsai VR loaded the watch card shows levels and upgrades; with RSQ Wheel loaded the world cards follow its look.

class RSQGC_CardItem : CustomInventory
{
	int mStyle;          // render style for every card piece, 0 = leave alone
	int mStyleSet;       // the style the live layers were last given
	Array<int> mPending; // layers made since the helper last ran: give them the style

	Default
	{
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		+INVENTORY.UNCLEARABLE
		Inventory.MaxAmount 1;
	}
	States
	{
	Use:
		TNT1 A 0;
		Fail;
	Fx:
		TNT1 A 1
		{
			let it = RSQGC_CardItem(invoker);
			if (it)
			{
				for (int i = 0; i < it.mPending.Size(); i++)
				{
					int id = it.mPending[i];
					// every look takes the layer's alpha (GC10, 2026-11-16: Solid ignored it, so its fades popped); Solid keeps
					// its own render style and is drawn at 1 once faded in (CardAlpha)
					A_OverlayFlags(id, PSPF_ALPHA | PSPF_FORCEALPHA, true);
					A_OverlayFlags(id, PSPF_RENDERSTYLE | PSPF_FORCESTYLE, it.mStyle > 0);
					if (it.mStyle > 0) A_OverlayRenderStyle(id, it.mStyle);
				}
				it.mPending.Clear();
			}
		}
		Loop;
	}
}

class RSQGC_GunCard : EventHandler
{
	// layer ids: below PSP_TARGETCENTER, clear of the Wheel's and Ermac-style mods' own
	const L_FX = 1000299;
	const L_FIRST = 1000300;
	const L_LAST = 1000359;
	const PER_HAND = 20;       // main hand 1000300.., off hand 1000320..
	const P_PANEL = 0;
	const P_LABEL = 1;
	const P_BIG = 2;           // 5 slots (centred numbers, 2026-11-03)
	const P_SMALL = 7;         // 5 slots

	double mShow[2];           // 0..1 fade per hand
	int mInspectTill[2];
	int mReloadTill[2];        // "On Reload": shown until this tic (its own clock: a reload is not a watch check)
	bool mWasWatch[2];         // the card a hand showed last was the watch card: it fades out as itself
	bool mWasStatus[2];        // ...and it was the status card (GC5)
	double mTiltX[2], mTiltY[2];   // "Tilt to Your Eyes": the small card's turn this tic, psp units (TiltTo)
	transient Array<int> mTransKey;
	transient Array<int> mTransId;
	transient Array<int> mLum;
	transient RSQGC_LookState mLook;   // look.zs

	static RSQGC_GunCard Get() { return RSQGC_GunCard(RSQGC_CvKeep.Handler("RSQGC_GunCard")); }

	// SETTINGS GENERATIONS, each once (rsqgc_cfgver; FindCVar, the values the config saves), the way the series does it
	// (RSQ Wheel's CFG_VERSION / wr_cfgver, ShieldSaw's ssq_cfgver): a saved setting outlives a changed default, so a
	// changed default alone never reaches a config that has the old one.
	// 1 (2026-11-27, owner: "it stays 2 s after"): Stays After (rsqgc_linger) became 70 that day, but a saved 35 stayed 35,
	// the owner's own included. A saved value of exactly 35, the old default, is moved to 70; any other value was chosen
	// and is kept. After this step 35 can be chosen again on the menu and stays.
	const CFG_VERSION = 1;
	override void OnRegister() { Migrate(); }
	static void Migrate()
	{
		let ver = RSQGC_CvKeep.Find("rsqgc_cfgver");
		if (!ver || ver.GetInt() >= CFG_VERSION) return;
		int from = ver.GetInt();
		if (from < 1)
		{
			let lg = RSQGC_CvKeep.Find("rsqgc_linger");
			if (lg && lg.GetInt() == 35) lg.SetInt(70);
		}
		ver.SetInt(CFG_VERSION);
	}
	int mLvHide[2];     // the small card stands down until this map tic: RSQ VisualRewards' weapon level card is in its place (RSQGC_Service)

	// ---- THE QoL ROUND (owner, 2026-10-31 afternoon) -----------------------------------------------------------
	// GC2 "+N" on a pickup: per hand, the gun and its ammo pile last tic (Pile: the reserve, so BD22 VR's rounds lent back
	// into the pile from its real magazine are no pickup); a rise of that pile is ammo picked up (a reload moves rounds OUT
	// of it, into the magazine), shown in the reserve's place for rsqgc_plus_tics.
	Weapon mTrackW[2];
	int mTrackAmt[2], mTrackLoaded[2];
	int mPlusN[2], mPlusTill[2];
	// GC7 kills with this gun this level. This handler is a level one (MAPINFO AddEventHandlers), so a new map starts
	// at 0. A kill goes to the hand that fired last within KILL_WINDOW tics (its rounds went down), and to neither
	// when both fired the same tic or neither fired: the attribution RSQ Wheel's stat tracker uses (wr_stattracker.zs
	// "ATTRIBUTION IS A GUESS, AND IT FAILS CLOSED"). The Wheel's own counts are not reachable by name (no service
	// answers them), so the cards keep their own.
	const KILL_WINDOW = 35;
	int mFiredTic[2];
	Array<Weapon> mKillW;
	Array<int> mKillN;
	Array<Actor> mDeadSeen;

	// 2026-12-12 code read: (a) a gun with no magazine counts Ammo1 as loaded, so with the same pile in both hands
	// (pistol and chaingun on Clip, shotgun and SSG, plasma and BFG) one hand's shot lowered BOTH hands' count, both were
	// stamped the same tic, and the "both fired" rule gave the kill to neither (every plasma / BFG kill, and chaingun
	// kills in sustained fire). When both drop the same tic and share Ammo1, only the hand whose trigger was pulled last
	// is stamped (both still when both triggers are held: that is a real tie). (b) the kill went to the weapon in the hand
	// at kill time (a rocket, then a switch to the shotgun: the shotgun's kill); the stamp now keeps the weapon that fired
	// (mFiredW), and that weapon is credited.
	Weapon mFiredW[2];
	int mTrigTic[2];
	void Track(PlayerInfo p)
	{
		int bt = p.cmd.buttons;
		if (bt & (BT_ATTACK | BT_ALTATTACK)) mTrigTic[0] = level.maptime;
		if (bt & (BT_OFFHANDATTACK | BT_OFFHANDALTATTACK)) mTrigTic[1] = level.maptime;
		bool dropped[2];
		for (int hand = 0; hand < 2; hand++)
		{
			Weapon w = hand == 1 ? p.OffhandWeapon : p.ReadyWeapon;
			int amt = Pile(w);
			int ld = Loaded(w);
			dropped[hand] = false;
			if (w && w == mTrackW[hand])
			{
				if (amt > mTrackAmt[hand] && mTrackAmt[hand] >= 0)
				{
					int d = amt - mTrackAmt[hand];
					mPlusN[hand] = level.maptime < mPlusTill[hand] ? mPlusN[hand] + d : d;
					mPlusTill[hand] = level.maptime + max(1, ci("rsqgc_plus_tics", 52));
				}
				dropped[hand] = ld >= 0 && ld < mTrackLoaded[hand];
			}
			else mPlusTill[hand] = 0;
			mTrackW[hand] = w; mTrackAmt[hand] = amt; mTrackLoaded[hand] = ld;
		}
		if (dropped[0] && dropped[1] && mTrackW[0] && mTrackW[1] && mTrackW[0].Ammo1 && mTrackW[0].Ammo1 == mTrackW[1].Ammo1)
		{
			if (mTrigTic[0] > mTrigTic[1]) dropped[1] = false;
			else if (mTrigTic[1] > mTrigTic[0]) dropped[0] = false;
		}
		for (int hand = 0; hand < 2; hand++)
			if (dropped[hand]) { mFiredTic[hand] = level.maptime; mFiredW[hand] = mTrackW[hand]; }
	}
	// "+N" now for this hand, 0 none
	int PlusNow(int hand) { return level.maptime < mPlusTill[hand] ? mPlusN[hand] : 0; }

	// THE HAND THAT SHOT, FROM THE ENGINE (owner 2026-11-27: "GBOVR has a way to credit the correct gun with damage, can we
	// look into that?"). Gun Bonsai VR takes the hand from the engine's own off-hand flag on each traced shot
	// (ca.ancilla.bonsai/EventHandler.zsc: LAF_ISOFFHAND / RGF_ISOFFHAND), before the shot lands; the same is done here
	// (as cnd.zs does for condition), so the first shot after a pause is that hand's and its kill is counted. Track's
	// rounds-went-down stamp stays for what flies and lands later. Code only, not run.
	override bool WorldHitscanPreFired(WorldEvent e)
	{
		let mo = e.Thing;
		if (mo && mo.player && mo.player == players[consoleplayer]) Fired(mo.player, (e.AttackLineFlags & LAF_ISOFFHAND) ? 1 : 0);
		return false;
	}
	override bool WorldRailgunPreFired(WorldEvent e)
	{
		let mo = e.Thing;
		if (mo && mo.player && mo.player == players[consoleplayer]) Fired(mo.player, (e.RailParams.flags & RGF_ISOFFHAND) ? 1 : 0);
		return false;
	}
	// the stamp with the weapon that fired (2026-12-12 code read, see Track)
	void Fired(PlayerInfo p, int hand)
	{
		mFiredTic[hand] = max(1, level.maptime);
		mFiredW[hand] = hand == 1 ? p.OffhandWeapon : p.ReadyWeapon;
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		let t = e.Thing;
		if (!t || t.Health > 0 || !(t.bIsMonster || t.bCountKill)) return;
		let src = e.DamageSource;
		if (!src || !src.player || src.player != players[consoleplayer]) return;
		if (mDeadSeen.Find(t) != mDeadSeen.Size()) return;
		if (mDeadSeen.Size() >= 64) mDeadSeen.Delete(0);
		mDeadSeen.Push(t);
		let p = src.player;
		int now = level.maptime;
		bool m = now - mFiredTic[0] <= KILL_WINDOW && mFiredTic[0] > 0, o = now - mFiredTic[1] <= KILL_WINDOW && mFiredTic[1] > 0;
		int hand = -1;
		if (m && (!o || mFiredTic[0] > mFiredTic[1])) hand = 0;
		else if (o && (!m || mFiredTic[1] > mFiredTic[0])) hand = 1;
		// A BLOW, NOT A SHOT (below): it goes to the hand whose weapon with no ammo pile is in reach, before the rule above
		int blow = BlowHand(p, t, e.Inflictor, src, e.DamageFlags);
		if (blow >= 0) hand = blow;
		if (hand < 0) return;
		// a shot's kill goes to the weapon that fired it, if the player still has it (2026-12-12 code read, see Track); a
		// blow's to the weapon in reach now
		Weapon w = null;
		if (blow < 0 && mFiredW[hand] && mFiredW[hand].Owner == p.mo) w = mFiredW[hand];
		if (!w) w = hand == 1 ? p.OffhandWeapon : p.ReadyWeapon;
		if (!w) return;
		int k = mKillW.Find(w);
		if (k == mKillW.Size()) { mKillW.Push(w); mKillN.Push(0); }
		mKillN[k]++;
		if (ci("rsqgc_debug_log", 0)) Console.Printf("rsqgc: kill %s -> %s hand %s (%d this level)%s", t.GetClassName(), hand ? "off" : "main", w.GetClassName(), mKillN[k], blow >= 0 ? String.Format(", a blow by %s", e.Inflictor.GetClassName()) : "");
	}
	// KILLS FOR A WEAPON WITH NO AMMO PILE (owner 2026-11-27, the chainsaw and the sword: "Watch card with real lines";
	// their KILLS must count). A kill is credited by mFiredTic, and a melee weapon stamps it only when its blow is one of
	// the engine's traced attacks (Brutal Doom's A_Saw and A_CustomPunch out of VR: WorldHitscanPreFired above, as any
	// shot). BD22 VR's own blows are not: in VR its chainsaw and Dragonslayer cut by spawning Brutal Doom's attack actor
	// at the body with the player as its target (its zscript/rsvr/melee.zs Strike / Launch: SawDamageHorizontal, DSAttack,
	// DSAttack2), and out of VR the same actors are fired as missiles (Saw.dec, Dragonslayer.dec A_FireCustomMissile); no
	// event of the engine's says which hand, and no rounds go down. So, by what the damage itself says and for any weapon
	// set: damage the player dealt through an actor of its own (an inflictor that is not the player, not a traced shot's
	// puff, not an explosion) while a hand holds a weapon with no ammo pile (not an empty hand or fists) and the body is
	// within MELEE_REACH of that hand is that hand's blow; with such a weapon in each hand, the nearer hand's. A weapon
	// that has a pile but is flagged a melee weapon (+WEAPON.MELEEWEAPON: BD22 VR's axe, whose pile is its count of axes)
	// is taken the same way.
	// What this cannot tell: another attack actor of the player's that lands inside that reach (Brutal Doom's kick, a
	// rocket from the other hand's gun) counts for the blade too; a blade's own explosion (the Dragonslayer's 10 damage
	// burst where it stops) and a thrown weapon that kills beyond the reach do not count for it. Code only, not run.
	const MELEE_REACH = 128.0;   // map units from the hand to the body's edge (about 3.7 m at 34 units a metre: Brutal Doom's
	                             // sword attack flies 60 units before it lands, out of VR)
	static int BlowHand(PlayerInfo p, Actor t, Actor inf, Actor src, int dmgFlags)
	{
		if (!inf || inf == src || !t) return -1;
		if (dmgFlags & (DMG_INFLICTOR_IS_PUFF | DMG_EXPLOSION)) return -1;
		let pmo = PlayerPawn(p.mo);
		if (!pmo) return -1;
		int best = -1;
		double bd = MELEE_REACH;
		for (int h = 0; h < 2; h++)
		{
			Weapon w = h == 1 ? p.OffhandWeapon : p.ReadyWeapon;
			if (!w || EmptyHand(p, h) || (w.Ammo1 && !w.bMeleeWeapon)) continue;
			Vector3 d = t.pos + (0, 0, t.height * 0.5) - handPos(pmo, h);
			double dist = d.Length() - t.radius;
			if (dist <= bd) { bd = dist; best = h; }
		}
		return best;
	}
	int KillsWith(Weapon w)
	{
		int k = mKillW.Find(w);
		return k < mKillW.Size() ? mKillN[k] : 0;
	}

	// THE BOSS KIOSK'S GOLD (design/KIOSK.md; owner 2026-11-16 06:30: "on the off-hand watch card"): RSQ Score's bank, asked by
	// name (RS_ScoreService "gold"); -1 on the main hand, or without RSQ Score
	static int Gold(PlayerPawn pmo, int hand)
	{
		if (hand != 1 || !pmo) return -1;
		let it = RSQGC_Lookup.Find("RS_ScoreService");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RS_ScoreService') return s.GetInt("gold", "", 0, 0, pmo);
		return -1;
	}

	// GC4 Brutal Doom's GRENADE count (GrenadeAmmo, brutal22test6 actors/MISC/Ammo.dec: the hand grenades; the mines
	// are another pile and are NOT shown, owner). Without Brutal Doom's, RSQ Grenade's own (RSQGN_Ammo, 11-01) when that
	// pk3 is loaded. -1 when neither exists.
	static int Grenades(PlayerPawn pmo)
	{
		// a String first: a quoted class name is resolved when the script compiles, and without Brutal
		// Doom that is a script error (found 11-01 on plain Doom 2); a String variable is looked up at run time
		// RSQ Grenade's own count first when its grenade is in your hand set (owner 2026-11-25: the grenade's card said 3,
		// the wrist G:1 -- that was Brutal Doom's GrenadeAmmo, which RSQ Grenade does not use while it runs)
		String rn = "RSQGN_Ammo", rw = "RSQGN_Grenade";
		class<Inventory> rg = rn, rwc = rw;
		if (rg && rwc && pmo.FindInventory(rwc)) { let ri = pmo.FindInventory(rg); return ri ? ri.Amount : 0; }
		String gn = "GrenadeAmmo";
		class<Inventory> g = gn;
		if (!g) { gn = "RSQGN_Ammo"; g = gn; }
		// 2026-11-16 (WoS review item 7): the weapon sets' own quick frag (the basics' RSQB_GN_Ammo; the basics stand down for
		// RSQ Grenade, so RSQ Grenade's own count comes first)
		// 2026-12-05: each weapon set's own grenade now (WoS_Reloaded 1.0.1 WOSB_GN_Ammo, GNRC_Reloaded 0.9.3 GNRCB_GN_Ammo);
		// RSQB_GN_Ammo for the sets' older builds
		if (!g) { gn = "WOSB_GN_Ammo"; g = gn; }
		if (!g) { gn = "GNRCB_GN_Ammo"; g = gn; }
		if (!g) { gn = "RSQB_GN_Ammo"; g = gn; }
		if (!g) return -1;
		let it = pmo.FindInventory(g);
		return it ? it.Amount : 0;
	}

	// THE GRENADE'S FUSE COUNT (Gun Bonsai VR's Cook Sense 3, asked of RSQ Grenade by name): while the grenade in this hand
	// cooks, its whole seconds left; -1 otherwise (or without RSQ Grenade). FuseAmber: the fuse's first half (amber, as the
	// grenade's own flash), else red.
	static int FuseCount(PlayerInfo p, int hand)
	{
		Weapon w = hand == 1 ? p.OffhandWeapon : p.ReadyWeapon;
		if (!w || w.GetClassName() != 'RSQGN_Grenade' || !p.mo) return -1;
		let s = RSQGC_Lookup.Find("RSQGN_Service").Next();
		return s ? s.GetInt("fuse.count", "", p.mo.PlayerNumber()) : -1;
	}
	static bool FuseAmber(PlayerInfo p)
	{
		let s = RSQGC_Lookup.Find("RSQGN_Service").Next();
		return s && p.mo && s.GetInt("fuse.amber", "", p.mo.PlayerNumber()) == 1;
	}

	// what the extra lines say, for the watch card's signature
	// NUMBERS FOR NUMBERS, WORDS STAY WORDS (owner's answer 2026-12-23 00:47 EST; codereads/GunCards.md step 3). While the
	// wrist card is up, everything it shows was written into one long text each tic and compared with the last one. Now
	// the same facts are put in a row of numbers (mFn) and a short row of words (mFw: the gun's mode, the upgrades' names,
	// an item card's text, the glow's) and compared with the rows kept on the card (FactsSame). Only when a number or a
	// word differs is the text written, and the text then decides exactly as before. The text is a plain writing-out of
	// these facts, so "same facts" is "same text".
	// KEEP IN STEP: SigNums with Signature, ExtraNums with ExtraSig, StatusNums with StatusSig. A fact added to one of
	// the texts and not to its numbers would no longer redraw the card.
	private transient Array<double> mFn;
	private transient Array<String> mFw;
	private void SigNums(PlayerPawn pmo, Weapon w, int kind, int style)
	{
		mFn.Push(kind); mFn.Push(style);
		Name cn = 'none';
		if (w) cn = w.GetClassName();
		mFn.Push(int(cn));
		mFn.Push(Loaded(w)); mFn.Push(Reserve(w));
		mFw.Push(ModeOf(w));
		let e = RSQGC_Bonsai.Entry(pmo, w);
		if (e && e.lvl >= 0)
		{
			mFn.Push(1); mFn.Push(e.lvl); mFn.Push(e.permille / 20); mFn.Push(e.names.Size());
			for (int i = 0; i < e.names.Size(); i++) { mFw.Push(e.names[i]); mFn.Push(int(e.levels[i])); mFn.Push(int(e.on[i])); }
		}
		else mFn.Push(0);
	}
	private void ExtraNums(PlayerPawn pmo, int hand, Weapon w)
	{
		mFn.Push(int(PlusNow(hand))); mFn.Push(int(KillsWith(w))); mFn.Push(int(Grenades(pmo))); mFn.Push(int(RSQGC_Cnd.CardValue(w)));
		mFn.Push(int(Gold(pmo, hand))); mFn.Push(int(Launcher(w, hand)));
	}
	private void StatusNums(PlayerPawn pmo)
	{
		int mask, others;
		[mask, others] = HeldKeys(pmo);
		bool c, k;
		[c, k] = MapKeys(pmo);
		mFn.Push(pmo.Health); mFn.Push(int(ArmorOf(pmo))); mFn.Push(mask); mFn.Push(others); mFn.Push(c ? 1 : 0); mFn.Push(k ? 1 : 0);
		mFn.Push(int(KeyArt())); mFn.Push(int(Grenades(pmo))); mFn.Push(ci("rsqgc_keys", 1)); mFn.Push(int(Gold(pmo, 1)));
	}
	// are the rows just filled the ones kept on this card, and is the card's text still the one they were written to
	private bool FactsSame(RSQGC_SideCard c)
	{
		if (!c.fGot || c.sig != c.fSig || c.fNum.Size() != mFn.Size() || c.fWrd.Size() != mFw.Size()) return false;
		for (int i = 0; i < mFn.Size(); i++) if (c.fNum[i] != mFn[i]) return false;
		for (int i = 0; i < mFw.Size(); i++) if (c.fWrd[i] != mFw[i]) return false;
		return true;
	}
	// the rows kept with the text they were written to
	private void FactsKeep(RSQGC_SideCard c, String sig)
	{
		c.fGot = true; c.fSig = sig;
		c.fNum.Copy(mFn); c.fWrd.Copy(mFw);
	}
	string ExtraSig(PlayerPawn pmo, int hand, Weapon w)
	{
		return String.Format(" +%d k%d g%d c%d au%d ub%d", PlusNow(hand), KillsWith(w), Grenades(pmo), RSQGC_Cnd.CardValue(w), Gold(pmo, hand), Launcher(w, hand));
	}

	// GC1 (Option): the gun up at your eye (sights or a scope): the hand within rsqgc_eye_reach metres of the eye and
	// pointing along where you look (within 25 degrees)
	static bool AtEye(PlayerPawn pmo, int hand)
	{
		if (!pmo.OverrideAttackPosDir || !pmo.player) return false;
		Vector3 hp = HandNow(pmo, hand);
		Vector3 to = hp - RSQGC_HandSync.Body(pmo);
		to.z *= level.pixelstretch;
		if (to.Length() > cv("rsqgc_eye_reach", 0.30) * vr_vunits_per_meter) return false;
		Vector3 look = (cos(pmo.angle) * cos(pmo.pitch), sin(pmo.angle) * cos(pmo.pitch), -sin(pmo.pitch));
		return handDir(pmo, hand) dot look >= cos(25);
	}

	// GC5: a hand with nothing to count: no weapon, or fists (Brutal Doom's Melee_Attacks, Brutal Doom VR's off-hand
	// RSQ_Hands, vanilla's Fist and any fists built on it, such as the weapon sets' Knuckles, 2026-11-16)
	static bool EmptyHand(PlayerInfo p, int hand)
	{
		Weapon w = hand == 1 ? p.OffhandWeapon : p.ReadyWeapon;
		if (!w) return true;
		Name cn = w.GetClassName();
		return cn == 'Melee_Attacks' || cn == 'RSQ_Hands' || w is 'Fist';
	}

	static double cv(Name n, double f) { let c = RSQGC_CvKeep.Find(n); return c ? c.GetFloat() : f; }
	// CARDS ALIVE (owner 2026-11-11 23:56: "IF we could give them life like our RSQ bars I would want that as a toggle,
	// default on"; 11-12 00:44, his pick: the animated look). Cards Alive (rsqgc_alive, on): every card breathes -- its
	// opacity eases between 82% and 100% of Card Opacity once every 2 s, the off hand's card half a beat behind the main
	// hand's, as the SlowMo bars' edge breathes. Every card takes its opacity from here (the hand-drawn cards, the watch
	// and status cards, the cards in the world), so they breathe together. A slow ease, never a flash. Off: steady.
	// Seen only where the Material shows opacity (Glass, Glow, No Background); a Solid card stays solid.
	static double CardAlpha(int hand)
	{
		if (ci("rsqgc_look", 1) == 0) return 1.0;     // Solid: solid once faded in (the fade alone moves its alpha, GC10)
		double a = cv("rsqgc_alpha", 0.85);
		let c = RSQGC_CvKeep.Find("rsqgc_alive");
		if (c && !c.GetBool()) return a;
		double ph = (level.maptime % 70) * (360.0 / 70.0) + (hand ? 180.0 : 0.0);
		return a * (0.91 + 0.09 * sin(ph));
	}
	static int ci(Name n, int f) { let c = RSQGC_CvKeep.Find(n); return c ? c.GetInt() : f; }

	// ---- what the card says ----------------------------------------------------------------------------
	// BD22 VR'S REAL MAGAZINES (its counters.zs RealTick and GunAmmo, read by name; owner 11-10: a card for every weapon of
	// the series, guns their rounds). Nine guns Brutal Doom never reloads (MG42, Flamethrower2, IncendiaryLauncher,
	// Machinegun, Unmaker, Devastator, NukeLauncher, HellishMissileLauncher, Minigun) keep the rounds in the gun in
	// RSQ_Mag_<gun> while BD22 VR's hand reloading is on for them (rsr_reload 1, rsq_reload_nonstd on, in VR), and lend up
	// to 10 of them to the reserve pile (RSQ_Lent_<gun>) so Brutal Doom's fire code finds them. Then the magazine is
	// RSQ_Mag_<gun> and the reserve the pile less the lent rounds, as BD22 VR's own HUD shows them. Off, the gun is Brutal
	// Doom's: one count, the pile (the Machinegun's Ammo2 is its launcher's rockets, not a magazine).
	// Answers: -1 any other gun, 0 off, 1 on; then the magazine, its size and the reserve.
	static int, int, int, int RealMag(Weapon w)
	{
		let pmo = w ? PlayerPawn(w.Owner) : null;
		if (!pmo || !pmo.player || !w.Ammo1) return -1, 0, 0, 0;
		class<Inventory> mag, lent;
		[mag, lent] = MagClasses(w);
		if (!mag || !lent) return -1, 0, 0, 0;
		let rr = RSQGC_CvKeep.Get("rsr_reload", pmo.player), ns = RSQGC_CvKeep.Get("rsq_reload_nonstd", pmo.player);
		bool on = rr && rr.GetInt() == 1 && (!ns || ns.GetInt() != 0) && pmo.player.PlayInVR && pmo.OverrideAttackPosDir;
		if (!on) return 0, 0, 0, 0;
		let d = GetDefaultByType(mag);
		return 1, pmo.CountInv(mag), d ? d.MaxAmount : 0, max(0, w.Ammo1.Amount - pmo.CountInv(lent));
	}
	// A WEAPON'S CLASS BY NAME, never by a class that may not be loaded: true when w, or a class it is built on, is named n,
	// or is BD22 VR's off-hand copy of it (RSQ_Off_<n>, a class of its own with its gun's states)
	static bool IsA(Weapon w, Name n)
	{
		if (!w) return false;
		String sn = n;
		String off = "RSQ_Off_" .. sn;
		for (class<Object> c = w.GetClass(); c; c = c.GetParentClass())
		{
			String cn = c.GetClassName();
			if (cn ~== sn || cn ~== off) return true;
		}
		return false;
	}
	// how many of an inventory class the weapon's owner holds, the class looked up by its name when asked (a quoted class
	// name is resolved when the script compiles: Grenades, above); 0 when no loaded pack has the class
	static int CountOf(Weapon w, Name cn)
	{
		class<Inventory> c = cn;
		return (c && w && w.Owner) ? w.Owner.CountInv(c) : 0;
	}
	// BRUTAL DOOM'S "NO RELOADING" PLAY (owner 2026-11-27: "Fix all three"; the Purist<gun> copies showed one pile while the
	// gun spent another). Brutal Doom's guns branch on two tokens of its own, whatever the gun's class is: with NoReloading
	// every gun's Fire goes to its NoReload label and takes the Ammo1 pile; with IsPlayingAsPurist (the Purist<gun> copies
	// are their guns with two flags changed, and inherit this) eleven of the thirteen guns that have a magazine do the same
	// (BD22 VR Reloaded src/actors/Weapons: BrutalPistol, BrutalSMG, MP40, Rifle, Plasma_Gun, Shot_Gun, AssaultShotgun,
	// RailGun, Revolver, Sniper, Rocket_Launcher: "IsPlayingAsPurist" -> "NoReload" in Fire) and their reload does nothing
	// (PuristWarning), so their card is AMMO and the Ammo1 pile, with no magazine and no reserve. Two keep their magazine
	// as Purist, and their card stays MAGAZINE / RESERVE: the SSG and the GrenadeLauncher fire from SSGAmmo / GLAmmo and
	// load it from the pile (SSG.dec Fire and RSB_Stock2, GrenadeLaunch.dec Fire and RSB_Stock2: only NoReloading sends
	// them to NoReload). No state can be read from here, so those two are told by name; any other gun follows the token.
	// Without Brutal Doom neither token exists and nothing changes.
	static bool NoMag(Weapon w)
	{
		if (CountOf(w, "NoReloading") > 0) return true;
		if (CountOf(w, "IsPlayingAsPurist") <= 0) return false;
		return !IsA(w, 'SSG') && !IsA(w, 'GrenadeLauncher');
	}
	// RSQ_Mag_<gun> and RSQ_Lent_<gun> for w's class, each null when no such Inventory class is loaded (performance,
	// 2026-11-27). RealMag runs ten or more times a hand a tic (Track, Loaded, Reserve, HasMagazine, LoadedCap, MagColour all
	// reach it), and each built both names and looked both classes up by name. A class's name never changes and the loaded
	// classes are fixed for the session, so the pair found for a class is the pair for good: kept per class (mMagW), looked
	// up by name only the first time a class is seen. Without the handler (cannot happen while it ticks): looked up as before.
	transient Array<class<Object> > mMagW;
	transient Array<class<Inventory> > mMagM, mMagL;
	static class<Inventory>, class<Inventory> MagClasses(Weapon w)
	{
		let gc = Get();
		class<Object> wc = w.GetClass();
		if (gc)
		{
			int i = gc.mMagW.Find(wc);
			if (i < gc.mMagW.Size()) return gc.mMagM[i], gc.mMagL[i];
		}
		String cn = w.GetClassName();
		class<Inventory> mag = "RSQ_Mag_" .. cn;
		class<Inventory> lent = "RSQ_Lent_" .. cn;
		if (gc) { gc.mMagW.Push(wc); gc.mMagM.Push(mag); gc.mMagL.Push(lent); }
		return mag, lent;
	}
	// the magazine: a second ammo pile (Brutal Doom's guns keep their magazine in Ammo2 and have alt fire too, so alt fire
	// does not rule it out), or BD22 VR's real magazine; none in Brutal Doom's "no reloading" play (NoMag)
	static bool HasMagazine(Weapon w)
	{
		if (!w || !w.Ammo1) return false;
		int real, m, cap, res; bool has;
		[real, m, cap, res, has] = MagAll(w);
		return has;
	}
	// RealMag and MagFrom together, kept per weapon for the rest of WorldTick (perf 12-14: a hand read them ten times a tic)
	transient bool mMemo;
	transient Array<Weapon> mmW;
	transient Array<int> mmV;
	static int, int, int, int, bool MagAll(Weapon w)
	{
		let gc = Get();
		if (gc && gc.mMemo)
		{
			int i = gc.mmW.Find(w);
			if (i < gc.mmW.Size()) { int b = i * 5; return gc.mmV[b], gc.mmV[b + 1], gc.mmV[b + 2], gc.mmV[b + 3], gc.mmV[b + 4] != 0; }
		}
		int real, m, cap, res;
		[real, m, cap, res] = RealMag(w);
		bool has = MagFrom(w, real);
		if (gc && gc.mMemo) { gc.mmW.Push(w); gc.mmV.Push(real); gc.mmV.Push(m); gc.mmV.Push(cap); gc.mmV.Push(res); gc.mmV.Push(has ? 1 : 0); }
		return real, m, cap, res, has;
	}
	// HasMagazine's answer for a w with an Ammo1, from RealMag's first answer already in hand (performance, 2026-11-27):
	// Loaded, LoadedCap and Reserve each asked RealMag and then HasMagazine, which asked RealMag again at once, with nothing
	// between the two calls to change what it reads; now they ask it once and decide from that answer the same way
	private static bool MagFrom(Weapon w, int real)
	{
		if (real >= 0) return real == 1;
		return w.Ammo2 && w.Ammo2 != w.Ammo1 && !NoMag(w);
	}
	// WHAT ONE LOADED ROUND COSTS THE RESERVE (owner 2026-11-27: "Fix all three"; the Brutal Revolver's reserve is the
	// pistol's Clip1 pile and one chamber costs 3 of it, so the card said 18 where 6 rounds could be loaded). The weapon's
	// own AmmoUse1 first, when it says more than 1; the Brutal Revolver says 0 there (its states take the 3 themselves:
	// BD22 VR Reloaded src/actors/Weapons/BrutalRevolver.dec Fill, RSB_Load; its hand reload's table has the same 3,
	// zscript/rsr/rsb_guns.zs ReservePer, which no service answers), so it and its off-hand copy are told by name.
	static int PerRound(Weapon w)
	{
		if (!w) return 1;
		if (w.AmmoUse1 > 1) return w.AmmoUse1;
		if (IsA(w, 'BrutalRevolver')) return 3;
		if (IsA(w, 'RailGun')) return 10;          // BD22 VR's RailGun loads a round from 10 cells (Railgun.dec InsertBullets) and
		                                           // declares no AmmoUse1, as the Revolver (2026-12-07; found 11-27, not changed then)
		return 1;
	}
	// THE RIFLE'S LAUNCHER ROUND (owner 2026-11-27: "Fix all three"; it was on no card). BD22 VR Reloaded's Rifle, its
	// off-hand copy and its Machinegun carry a launcher whose one round is a token, not an ammo pile: RFGLoaded for the
	// main hand's gun, RSM_LoadedOff for the off hand's (its src/actors/Weapons/Rifle.dec RSM_AltGrenade / RSM_FireOff,
	// Machinegun.dec RSM_AltGrenade). Its RSM_LauncherService was read first, to ask it by name instead: it answers one
	// request, "ubl.loading" (is the launcher open for loading), and nothing about the round, so the token is read, by its
	// name. These guns can only be told by name (exactly these classes: PuristRifle is a Rifle with no launcher, Rifle.dec).
	// The Machinegun outside BD22 VR's hand loading (no RSM_VR token) is Brutal Doom's own: it fires when it has a rocket
	// (its Ammo2) and the last round fired has been replaced (no FiredMGGrenade; Machinegun.dec AltFire).
	// WoS Reloaded's Machine Rifle (2026-12-05) carries BD22 VR's launcher module under the same two tokens (its
	// zscript/wos/smgs.zs AltFire takes RFGLoaded; rsr/rsr_m203.zs gives RFGLoaded / RSM_LoadedOff by hand), so it and its
	// off-hand copy count the same way; told by name, nothing of the set is linked.
	// Answers -1 for a weapon with no launcher (or in Purist play, where the Rifle's does nothing), else the rounds in it.
	static int Launcher(Weapon w, int hand)
	{
		if (!w || !w.Owner) return -1;
		Name cn = w.GetClassName();
		bool mg = cn == 'Machinegun';
		if (!mg && cn != 'Rifle' && cn != 'RSQ_Off_Rifle' && cn != 'RSQWS_MachineRifle' && cn != 'RSQ_Off_RSQWS_MachineRifle') return -1;
		String tn = hand == 1 ? "RSM_LoadedOff" : "RFGLoaded";
		class<Inventory> tok = tn;
		if (!tok) return -1;
		if (mg && CountOf(w, "RSM_VR") <= 0) return (w.Ammo2 && w.Ammo2.Amount > 0 && CountOf(w, "FiredMGGrenade") <= 0) ? 1 : 0;
		if (!mg && CountOf(w, "IsPlayingAsPurist") > 0) return -1;
		return w.Owner.CountInv(tok);
	}
	// rounds you can fire now; -1 for a weapon with nothing to count (an item: no small card, owner 11-15 16:09)
	static int Loaded(Weapon w)
	{
		if (!w || !w.Ammo1) return -1;
		int real, m, cap, res; bool has;
		[real, m, cap, res, has] = MagAll(w);
		if (real == 1) return m;
		if (has) return w.Ammo2.Amount;
		return w.Ammo1.Amount;
	}
	static int LoadedCap(Weapon w)
	{
		if (!w || !w.Ammo1) return 0;
		int real, m, cap, res; bool has;
		[real, m, cap, res, has] = MagAll(w);
		if (real == 1) return cap;
		if (has) return w.Ammo2.MaxAmount;
		return w.Ammo1.MaxAmount;
	}
	static int Reserve(Weapon w)
	{
		if (!w || !w.Ammo1) return -1;   // HasMagazine's own first test
		int real, m, cap, res; bool has;
		[real, m, cap, res, has] = MagAll(w);
		if (!has) return -1;
		// in rounds that can be loaded (PerRound: the Brutal Revolver's 3 a round), rounded down
		return real == 1 ? res : w.Ammo1.Amount / PerRound(w);
	}
	// the pile a pickup raises (GC2): the reserve of a gun with a magazine, else its one count
	static int Pile(Weapon w)
	{
		int r = Reserve(w);
		return r >= 0 ? r : Loaded(w);
	}

	// THE MAGAZINE'S COLOUR (owner 2026-11-03, under Low Ammo Colour): green above half a magazine, yellow from half down
	// to Low Below (rsqgc_lowammo_frac, a quarter), red at or below it; three clear steps. A gun with no magazine: red when
	// empty, else no colour (its "cap" is the backpack's). -1: no colour (the count's own white).
	const MAG_GREEN = 0x50E050;
	const MAG_YELLOW = 0xF0D030;
	const MAG_RED = 0xFF5040;
	const RESERVE_GOLD = 0xFFB820;
	const RELOAD_FLIP = 52;   // tics between RELOAD and "0" on an empty magazine (1.5 s, owner 09:42)
	int mEmptySince[2];       // 1 + the tic this hand's magazine emptied with rounds to load, 0 not empty
	int mFlipWas[2];          // 1 + the phase shown last (0 RELOAD, 1 "0"), 0 none: for the debug log
	static int MagColour(Weapon w, int loaded)
	{
		if (!w || loaded < 0 || !ci("rsqgc_lowwarn", 1)) return -1;
		if (loaded == 0) return MAG_RED;
		if (!HasMagazine(w)) return -1;
		int cap = LoadedCap(w);
		if (cap <= 0) return -1;
		if (loaded <= cap * cv("rsqgc_lowammo_frac", 0.25)) return MAG_RED;
		if (loaded * 2 <= cap) return MAG_YELLOW;
		return MAG_GREEN;
	}
	static int ArmorOf(PlayerPawn pmo)
	{
		let arm = pmo.FindInventory("BasicArmor");
		return arm ? arm.Amount : 0;
	}
	// Text Quality (owner 2026-11-03): 0 Quest (JFO at half resolution), 1 PCVR (full)
	static int Quality() { return clamp(ci("rsqgc_text_q", 0), 0, 1); }

	// ---- THE KEYS (owner 2026-11-03: "I'd like to be able to know if a map uses skull keys or not so we don't confuse
	// the player") -------------------------------------------------------------------------------------------------------
	// A key by its class name, as the status card always read them: red / yellow / blue in the name, "skull" in it for a
	// skull. 0-2 the red / yellow / blue keycard, 3-5 the skulls, -1 another key.
	static int KeyType(string cn)
	{
		cn = cn.MakeLower();
		int c = -1;
		if (cn.IndexOf("red") >= 0) c = 0;
		else if (cn.IndexOf("yellow") >= 0 || cn.IndexOf("gold") >= 0) c = 1;
		else if (cn.IndexOf("blue") >= 0) c = 2;
		if (c < 0) return -1;
		return cn.IndexOf("skull") >= 0 ? c + 3 : c;
	}
	// the keys held: a bit per KeyType, and how many other keys
	static int, int HeldKeys(PlayerPawn pmo)
	{
		int mask = 0, others = 0;
		for (let i = pmo.Inv; i; i = i.Inv)
		{
			if (!(i is "Key")) continue;
			int t = KeyType(i.GetClassName());
			if (t < 0) others++; else mask |= 1 << t;
		}
		return mask, others;
	}
	// which key art: 0 the voxel pack's own keys (BD22_VoxelPack's Voxels/Keys loaded), 1 Freedoom's (shipped with us)
	transient int mKeyArt;
	transient bool mKeyArtSet;
	static int KeyArt()
	{
		let gc = Get();
		if (gc && gc.mKeyArtSet) return gc.mKeyArt;
		int a = (Wads.CheckNumForFullName("voxels/keys/rkeya.kvx") >= 0 || Wads.CheckNumForFullName("Voxels/Keys/RKEYA.kvx") >= 0) ? 0 : 1;
		if (gc) { gc.mKeyArt = a; gc.mKeyArtSet = true; }
		return a;
	}
	// THE MAP'S KEYS: which kinds (keycards, skulls) this map has, scanned when the map starts (WorldLoaded): keys lying in
	// the level, keys any monster or spawner can drop (its DropItem list), locks on lines that name a keycard (1-3) or a
	// skull (4-6); and kept up to date: a key spawned later (WorldThingSpawned: dropped, or spawned by a script), a monster
	// spawned later with a key to drop, and the keys in the player's inventory. Doom-format doors take either kind (locks
	// 129-131), so they only say "a key of that colour": with nothing else found they show the keycards.
	bool mMapCards, mMapSkulls, mMapEither, mScanned;
	int mScanThings, mScanDrops, mScanLocks;
	// a key lying in the level: a Key, or a pickup that gives one by its name (Brutal Doom places its keys with
	// GLRedCard etc., CustomInventory spawners: brutal22test6 actors/KeyPLacement.dec)
	static bool KeyLike(Actor a)
	{
		let inv = Inventory(a);
		if (!inv || inv.Owner) return false;
		if (a is "Key") return true;
		string cn = a.GetClassName();
		cn = cn.MakeLower();
		return cn.IndexOf("card") >= 0 || cn.IndexOf("skull") >= 0 || cn.IndexOf("key") >= 0;
	}
	private void NoteKey(string cn, int how)
	{
		int t = KeyType(cn);
		if (t < 0) return;
		bool was = t >= 3 ? mMapSkulls : mMapCards;
		if (t >= 3) mMapSkulls = true; else mMapCards = true;
		if (how == 0) mScanThings++; else if (how == 1) mScanDrops++;
		if (ci("rsqgc_debug_log", 0)) Console.Printf("rsqgc: key found %s (%s)", cn, how == 0 ? "in the level" : "a drop");
		if (!was && mScanned && ci("rsqgc_debug_log", 0)) Console.Printf("rsqgc: keys: %s on this map from now (%s)", t >= 3 ? "skulls" : "keycards", cn);
	}
	private void NoteDrops(Actor a)
	{
		for (let di = a.GetDropItems(); di; di = di.Next)
		{
			if (di.Name == 'None') continue;
			class<Actor> c = di.Name;
			if (!c || !(c is "Inventory")) continue;
			string cn = di.Name;
			cn = cn.MakeLower();
			if ((c is "Key") || cn.IndexOf("card") >= 0 || cn.IndexOf("skull") >= 0) NoteKey(di.Name, 1);
		}
	}
	void ScanMap()
	{
		mScanned = false;
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (a is "Inventory") { if (KeyLike(a)) NoteKey(a.GetClassName(), 0); continue; }
			if (a.bIsMonster || a is "RandomSpawner") NoteDrops(a);
		}
		for (int i = 0; i < level.lines.Size(); i++)
		{
			let l = level.lines[i];
			int lk = l.locknumber;
			int sp = l.special;
			if (!lk)
			{
				if (sp == 13) lk = l.args[3];                       // Door_LockedRaise
				else if (sp == 83 || sp == 85 || sp == 202) lk = l.args[4];   // ACS_LockedExecute(Door), Generic_Door
			}
			if (lk >= 1 && lk <= 3) { mMapCards = true; mScanLocks++; }
			else if (lk >= 4 && lk <= 6) { mMapSkulls = true; mScanLocks++; }
			else if (lk >= 129 && lk <= 134) mMapEither = true;
		}
		mScanned = true;
		if (ci("rsqgc_debug_log", 0))
			Console.Printf("rsqgc: keys on %s: keycards %d skulls %d either %d (things %d, drops %d, locks %d)", level.MapName,
				mMapCards, mMapSkulls, mMapEither, mScanThings, mScanDrops, mScanLocks);
	}
	override void WorldLoaded(WorldEvent e) { ScanMap(); }
	override void WorldThingSpawned(WorldEvent e)
	{
		let a = e.Thing;
		if (!a || !mScanned) return;
		if (a is "Inventory") { if (!Inventory(a).Owner && KeyLikeClass(a)) NoteKey(a.GetClassName(), 0); }
		else if (a.bIsMonster) NoteDrops(a);
	}
	// KeyLike's verdict past its owner test, per class (performance, 2026-11-27). Every item spawned comes through
	// WorldThingSpawned before it has an owner -- each GiveInventory / A_GiveInventory spawns one, many a second in a fight --
	// and each ran KeyLike's lower-casing and three name searches. That part reads only the class (Key or not) and its
	// name, which never change, so its answer for a class is its answer for good: worked out by KeyLike the first time a
	// class is seen (its owner test passes then: only called for an item with no owner), kept for the rest.
	transient Array<class<Actor> > mKeyCls;
	transient Array<bool> mKeyIs;
	private bool KeyLikeClass(Actor a)
	{
		class<Actor> c = a.GetClass();
		int i = mKeyCls.Find(c);
		if (i < mKeyCls.Size()) return mKeyIs[i];
		bool k = KeyLike(a);
		mKeyCls.Push(c); mKeyIs.Push(k);
		return k;
	}
	// what the key row shows: (keycards, skulls). Only This Map's Keys off: both.
	bool, bool MapKeys(PlayerPawn pmo)
	{
		if (!ci("rsqgc_keys_map", 1)) return true, true;
		if (!mScanned) ScanMap();
		int mask, others;
		[mask, others] = HeldKeys(pmo);
		bool cards = mMapCards || (mask & 7), skulls = mMapSkulls || (mask & 56);
		if (!cards && !skulls && mMapEither) cards = true;
		return cards, skulls;
	}
	// everything the key row and the health / armour rows say, for the cards' signatures
	string StatusSig(PlayerPawn pmo)
	{
		int mask, others;
		[mask, others] = HeldKeys(pmo);
		bool c, k;
		[c, k] = MapKeys(pmo);
		return String.Format(" st%d %d k%d %d %d%d a%d g%d s%d au%d", pmo.Health, ArmorOf(pmo), mask, others, c, k, KeyArt(), Grenades(pmo), ci("rsqgc_keys", 1), Gold(pmo, 1));
	}

	// Gun Bonsai's colour codes (the colour it gives an upgrade's name), to RGB
	static int ColourOf(string code)
	{
		code = code.MakeUpper();
		if (code == "ORANGE") return 0xFF9030;
		if (code == "RED" || code == "DARKRED") return 0xFF5040;
		if (code == "GREEN" || code == "DARKGREEN" || code == "OLIVE") return 0x80E040;
		if (code == "BLUE" || code == "LIGHTBLUE" || code == "CYAN") return 0x60C8FF;
		if (code == "PURPLE") return 0xC080FF;
		if (code == "YELLOW" || code == "GOLD") return 0xFFD060;
		if (code == "BRICK" || code == "BROWN") return 0xD07040;
		return 0xE8E8E8;
	}

	// "R" / "L" as the player knows the hands (physical: a left-handed player's main hand is "L")
	static string HandTag(int hand)
	{
		bool rightHanded = vr_control_scheme < 10;
		return (hand == 0) == rightHanded ? "R" : "L";
	}

	static string NameOf(Weapon w)
	{
		// an off-hand copy (Brutal Doom VR's RSQ_Off_<gun>) goes by the gun it copies
		string cn = w.GetClassName();
		if (cn.Left(8) ~== "RSQ_Off_")
		{
			class<Actor> real = cn.Mid(8);
			if (real) { let d = GetDefaultByType(real); if (d) return d.GetTag(); }
		}
		string n = w.GetTag();
		if (n.Length() == 0) n = w.GetClassName();
		return n;
	}

	// A GUN'S FIRE MODE, by name (owner 2026-11-16, GNRC Reloaded's rifle): any service whose class name has
	// "GunModeService" in it answers GetString("firemode", objectArg = the gun) with a short word ("AUTO", "BURST"), or ""
	// for a gun it does not know. "" when nobody answers: the card shows no mode row.
	static string ModeOf(Weapon w)
	{
		if (!w) return "";
		let it = RSQGC_Lookup.Find("GunModeService");
		Service s;
		while (s = it.Next())
		{
			string m = s.GetString("firemode", "", 0, 0, w);
			if (m != "") return m.MakeUpper();
		}
		return "";
	}

	// the facts as one string: when it changes the card is laid out again
	static string Signature(PlayerPawn pmo, Weapon w, int kind, int style)
	{
		string s = String.Format("%d %d %s %d %d %s", kind, style, w ? w.GetClassName() : 'none', Loaded(w), Reserve(w), ModeOf(w));
		let e = RSQGC_Bonsai.Entry(pmo, w);
		if (e && e.lvl >= 0)
		{
			s = s .. String.Format(" b%d %d", e.lvl, e.permille / 20);
			for (int i = 0; i < e.names.Size(); i++) s = s .. String.Format(" %s%d%d", e.names[i], e.levels[i], e.on[i]);
		}
		return s;
	}

	// ---- where a hand is (the Wheel's wr_Rig.handPos / handDir) -----------------------------------------
	static Vector3 handPos(PlayerPawn pmo, int hand)
	{
		if (pmo.OverrideAttackPosDir) return HandNow(pmo, hand);
		double yaw = pmo.angle;
		double side = (hand == 1) ? -1.0 : 1.0;
		Vector3 head = pmo.Pos + (0, 0, pmo.player.viewheight);
		Vector3 fwd = (cos(yaw), sin(yaw), 0);
		Vector3 rt = (cos(yaw - 90), sin(yaw - 90), 0);
		return head + fwd * 22.0 + rt * (side * 11.0) - (0, 0, 8.0);
	}
	// THE HAND THIS TIC (2026-12-12 code read): AttackPos / OffhandPos are written at the last rendered frame, against
	// that frame's body and interpolated eye, while the tests here measured them against this tic's pos and viewz; on a
	// tic with no frame (a hitch, walking, a stair, a lift) the hand jumped by a step and the face / gaze cull and the
	// On Look / Hide at Eye tests chattered at their edges. Carried to the body now by RSQGC_HandSync, as gestcopy.zs
	// does; measured against RSQGC_HandSync.Body. Play code only (Fix).
	static Vector3 HandNow(PlayerPawn pmo, int hand)
	{
		return RSQGC_HandSync.Fix(pmo, (hand == 1) ? pmo.OffhandPos : pmo.AttackPos, hand == 1 ? 1 : 0);
	}
	// the engine's own convention: a hand's facing is its angle plus ninety degrees
	static Vector3 handDir(PlayerPawn pmo, int hand)
	{
		double y, p;
		if (pmo.OverrideAttackPosDir)
		{
			y = ((hand == 1) ? pmo.OffhandAngle : pmo.AttackAngle) + 90;
			p = (hand == 1) ? pmo.OffhandPitch : pmo.AttackPitch;
		}
		else
		{
			y = pmo.angle;
			p = -pmo.pitch;
		}
		double cp = cos(p);
		return (cp * cos(y), cp * sin(y), sin(p));
	}

	// ---- THE WATCH CARD FACES YOU OR IT IS NOT DRAWN (owner 11-11 23:56 "rogue voxels"; 11-12 04:45 "watch check with
	// lightsaber and tell me you don't see voxels firing off in a line"; his screenshot 04:56) -------------------------
	// A watch card is one voxel thick. Seen from its edge every row of it is a line of bright dashes running off across
	// the view: the other hand's card while you check this one (the saber's Force hand has an item card), a card that
	// lingers as the wrist turns away, any card with Watch Card: Always On. So a watch / status / item card is drawn only
	// while the back of that wrist is turned toward your eyes: FaceDot is the cosine between the card's face and the line
	// to your eyes (1 square on, 0 edge on, negative from behind), and under FACE_MIN the card fades out.
	// And only while you are looking its way: the wrist within GAZE_MAX of where your head points (a hand resting at
	// your side with its card half turned to you is not being read).
	const FACE_MIN = 0.50;      // 60 degrees off square
	static bool FightCardUp()
	{
		let it = RSQGC_Lookup.Find("RSQMB_Service");
		Service sv;
		while (sv = it.Next()) if (sv.GetInt("fightcard.up", "", 1) == 1) return true;
		return false;
	}
	const TWOHAND_NEAR = 16.0;  // map units between the hands (about 45 cm) under which the off hand is taken to be on the gun
	bool wchk[2];               // this hand's watch pose is held this tic (Watching), not just lingering or Always On
	// THE OFF HAND ON THE GUN, not just near it (owner 11-13: "offhand watch check does not show card, why?"): the 11-12 test
	// took any off hand within TWOHAND_NEAR (45 cm) of a gun hand as two-handing, and a watch check made with the gun hand
	// lowered beside the body is often that close, so the off hand's watch card never came up. Now the off hand must lie on
	// the gun's own line, within TWOHAND_NEAR of the grip and within TWOHAND_OFF of the line: a hand on a foregrip or under
	// the barrel in the "freeze, police!" pose, which is what the 11-12 rule was for. Reading the gun's line as InnerDot does
	// (miniboss), the hand's forward from AttackAngle + 90 and AttackPitch. (The old "at most 26 units along" test was cut
	// 2026-11-16, GC14: inside TWOHAND_NEAR it could never fail.)
	const TWOHAND_OFF = 8.0;    // map units off the gun's line (about 23 cm)
	static bool TwoHanding(PlayerInfo p, PlayerPawn pmo)
	{
		if (!p.ReadyWeapon) return false;
		if ((p.WeaponState & WF_TWOHANDSTABILIZED) != 0) return true;
		if (!pmo.OverrideAttackPosDir) return false;
		Vector3 d = pmo.OffhandPos - pmo.AttackPos;
		d.z *= level.pixelstretch;
		if (d.Length() >= TWOHAND_NEAR) return false;
		double y = pmo.AttackAngle + 90, pt = pmo.AttackPitch;
		Vector3 f = (cos(pt) * cos(y), cos(pt) * sin(y), sin(pt));
		double along = d dot f;
		return (d - f * along).Length() < TWOHAND_OFF;
	}
	const GAZE_MAX = 45.0;
	static double GazeOff(PlayerPawn pmo, int hand)
	{
		if (!pmo.OverrideAttackPosDir || !pmo.player) return 0;
		Vector3 to = HandNow(pmo, hand) - RSQGC_HandSync.Body(pmo);
		to.z *= level.pixelstretch;
		double d = to.Length();
		if (d < 0.01) return 0;
		Vector3 look = (cos(pmo.angle) * cos(pmo.pitch), sin(pmo.angle) * cos(pmo.pitch), -sin(pmo.pitch));
		return acos(clamp((to / d) dot look, -1.0, 1.0));
	}
	static double FaceDot(PlayerPawn pmo, int hand)
	{
		if (!pmo.OverrideAttackPosDir || !pmo.player) return 1.0;
		double y = ((hand == 1) ? pmo.OffhandAngle : pmo.AttackAngle) + 90;
		double p = (hand == 1) ? pmo.OffhandPitch : pmo.AttackPitch;
		Vector3 f = (cos(p) * cos(y), cos(p) * sin(y), sin(p));
		Vector3 r0 = (sin(y), -cos(y), 0);
		Vector3 u0 = r0 cross f;
		// the back of the wrist, as the wrist check works it out (gestcopy.zs FaceOff): the controller's right side for a
		// right hand, its left side for a left hand. (2026-11-27: until now the left hand's sideways part had the wrong
		// sign, r0 * cos(roll) for both hands, right only at a full 90 degree turn: with the left hand's gun upright it
		// took the inside of that wrist for the back.)
		bool left = (hand == 0) == (vr_control_scheme >= 10);
		double rl = Actor.Normalize180(hand == 1 ? pmo.OffhandRoll : pmo.AttackRoll);
		Vector3 n = r0 * cos(rl) - u0 * sin(rl);
		if (left) n = -n;
		Vector3 to = RSQGC_HandSync.Body(pmo) - HandNow(pmo, hand);
		to.z *= level.pixelstretch;
		double d = to.Length();
		// (owner 2026-12-07: "VM execution aborted: division by zero" here, PCVR. `d > 0.01` let a NaN hand pose through
		// to the divide, and the PC JIT takes a NaN divisor for zero: RealAbove)
		return RealAbove(d, 0.01) ? (n dot to) / d : 1.0;
	}
	// ---- A DIVISOR THAT IS A REAL NUMBER (owner 2026-12-07: "VM execution aborted: division by zero. Called from
	// RSQGC_GunCard.FaceDot", QuestZDoom 17.3 PCVR) -------------------------------------------------------------------
	// A hand pose can reach ZScript as NaN: the engine copies the controller's pose into AttackPos / OffhandPos every frame
	// with no check (gl_openvr.cpp, hw_openxrdevice.cpp), and the rig puts a NaN pose straight through to FaceDot. NaN slips
	// past the usual guards, because the compiler builds `d > eps` as !(d <= eps) and `d >= eps` as !(d < eps) (codegen.cpp
	// FxCompareRel), both TRUE for NaN, while `if (d < eps) return` is false for NaN and falls through. The interpreter
	// (Quest) then divides by NaN quietly; the x86-64 JIT (PC, vm_jit on by default) checks a divisor with ucomisd + je
	// (jit_math.cpp EmitDIVF_RR), and an unordered compare sets ZF, so a NaN divisor aborts as "division by zero".
	// `eps < v` and `eps <= v` are compiled as they read and are false for NaN in both. Keep them this way round.
	static bool RealAbove(double v, double eps) { return eps < v; }      // v > eps, and never for NaN
	static bool RealAtLeast(double v, double eps) { return eps <= v; }   // v >= eps, and never for NaN

	// ---- which way the hand is drawn ---------------------------------------------------------------------
	// hand 0 main, 1 off. The physical left hand is mirrored unless its gun says NoAutoReverse.
	static bool Mirrored(PlayerInfo p, int hand)
	{
		bool rightHanded = vr_control_scheme < 10;
		bool physLeft = hand == 1 ? rightHanded : !rightHanded;
		if (!physLeft) return false;
		Weapon w = hand == 1 ? p.OffhandWeapon : p.ReadyWeapon;
		return !(w && w.bNoAutoReverse);
	}

	// ---- seen or not -------------------------------------------------------------------------------------
	// rsqgc_card: 0 off, 1 always, 2 when you look at the gun, 3 the inspect gesture (the watch check, Gun Cards' own
	// reader, gestcopy.zs), 4 on reload
	private bool Wanted(PlayerPawn pmo, int hand)
	{
		int mode = sCard;
		if (mode <= 0) return false;
		if (mode == 1) return true;
		if (mode == 4)
		{
			// ON RELOAD (owner's pick 41): while that hand's reload is held, and rsqgc_linger tics after. QZD 17.3 has a
			// reload per hand (BT_MAINHANDRELOAD 1<<20, BT_OFFHANDRELOAD 1<<28) and the shared one (BT_RELOAD), which
			// reloads both hands (p_pspr.cpp:103-115); teardown 00_CAPABILITIES 1.5.
			int bits = BT_RELOAD | (hand == 1 ? BT_OFFHANDRELOAD : BT_MAINHANDRELOAD);
			if (pmo.player.cmd.buttons & bits) mReloadTill[hand] = level.maptime + sLinger;
			return level.maptime < mReloadTill[hand];
		}
		if (mode == 3)
		{
			// the watch check, as Watching reads it (2026-11-27: Gun Cards' own reader; it always answers)
			if (Inspect(pmo, hand) >= 2) mInspectTill[hand] = level.maptime + sLinger;
			return level.maptime < mInspectTill[hand];
		}
		return Glance(pmo, hand);
	}

	// THE WATCH CHECK'S ANSWER for this hand: 0 not, 2 checked. Gun Cards' own reader (gestcopy.zs RSQGC_GCopy, the wrist
	// checks' home since 2026-11-27). If the reader is not there to ask, the same face-and-gaze rule is used directly (RSQGC_GCopy.WatchRule,
	// the looser angles while this hand's check was met last tic).
	bool mRuleHeld[2];
	int Inspect(PlayerPawn pmo, int hand)
	{
		let h = RSQGC_GCopy.Get();
		if (h) return h.Inspect(pmo.PlayerNumber(), hand);
		mRuleHeld[hand] = RSQGC_GCopy.WatchRule(pmo, hand, mRuleHeld[hand]);
		return mRuleHeld[hand] ? 2 : 0;
	}

	// The gun is in front of the eyes and the eyes are on it.
	private static bool Glance(PlayerPawn pmo, int hand)
	{
		if (!pmo.OverrideAttackPosDir || !pmo.player) return false;
		Vector3 hp = HandNow(pmo, hand);
		Vector3 eye = RSQGC_HandSync.Body(pmo);
		Vector3 to = hp - eye;
		to.z *= level.pixelstretch;        // true proportions
		double d = to.Length();
		if (d < 4 || d > cv("rsqgc_glance_reach", 0.7) * vr_vunits_per_meter) return false;
		Vector3 look = (cos(pmo.angle) * cos(pmo.pitch), sin(pmo.angle) * cos(pmo.pitch), -sin(pmo.pitch));
		return (to / d) dot look >= cos(cv("rsqgc_glance_cone", 30));
	}

	// CHECKING YOUR WATCH with this hand (owner 2026-11-27: "Look at it, it shows"; "both watch cards and the pulse start
	// fight card are WILDILY unreliable in when and how they showup, and it makes me LIVID"; "i want them to be fuckin
	// reliable"): the back of this wrist turned toward your eyes while you look toward it (gestcopy.zs, THE WRIST CHECK:
	// the rule and its angles). No box, no stillness, no hold: it counts the tic the rule is met, and the card stays
	// rsqgc_linger tics after (70: "It stays 2 s after").
	// GONE 2026-11-27: asking another mod's "inspect" first; Watch Check Shows (rsqgc_inspect_level: there is no
	// "as the twist starts" any more); and the third, looser pose that ran when no reader answered (the forearm across
	// the chest, the wrist 15-50 cm before the eyes, 45 degrees of roll).
	private bool Watching(PlayerPawn pmo, int hand)
	{
		if (Inspect(pmo, hand) >= 2) mInspectTill[hand] = level.maptime + sLinger;
		return level.maptime < mInspectTill[hand];
	}

	// ---- colour --------------------------------------------------------------------------------------------
	// A translation that recolours a piece by brightness into one colour (dark stays dark).
	bool mTransM;   // the translation is for the model card (modelcard.zs): colour 0 stays see-through
	int TransFor(color c)
	{
		int key = (c.r << 16) | (c.g << 8) | c.b | (mTransM ? 0x1000000 : 0);
		for (int i = 0; i < mTransKey.Size(); i++) if (mTransKey[i] == key) return mTransId[i];
		if (mLum.Size() == 0) ReadPalette();
		Translation t;
		for (int i = 0; i < 256; i++)
		{
			double l = mLum.Size() == 256 ? mLum[i] / 255.0 : i / 255.0;
			l = min(1.0, l * 1.35);
			t.colors[i] = color(255, int(c.r * l), int(c.g * l), int(c.b * l));
		}
		// a model's skin: its see-through pixels come through the palette as colour 0, which must stay see-through (a voxel
		// has no see-through pixels, so the voxel cards' translations are left as they were)
		if (mTransM) t.colors[0] = color(0, 0, 0, 0);
		int id = int(t.AddTranslation());
		mTransKey.Push(key); mTransId.Push(id);
		return id;
	}
	private void ReadPalette()
	{
		mLum.Clear();
		int lump = Wads.FindLump("PLAYPAL");
		if (lump < 0) return;
		string pal = Wads.ReadLump(lump);
		if (pal.Length() < 768) return;
		for (int i = 0; i < 256; i++)
		{
			int r = pal.ByteAt(i * 3), g = pal.ByteAt(i * 3 + 1), b = pal.ByteAt(i * 3 + 2);
			mLum.Push(int(0.299 * r + 0.587 * g + 0.114 * b));
		}
	}

	// THE CARD COLOUR (owner 03:32: "select the colours from some simple selections"). rsqgc_color 0: each gun its
	// own (by its weapon slot, Ermac's panel colour for that slot); 1.. one colour for every card.
	static const int STYLE_COL[] = { 0xB0B0B0, 0x808080, 0x60C060, 0xC0B060, 0xB06060, 0x6080C0, 0x90A0B0, 0x7070D0, 0xA0A060, 0x9070B0, 0xD0A040, 0x60A0D0, 0xD060A0, 0x60D0C0, 0xC08040, 0x5070E0, 0xA0A0A0, 0xE0E0E0 };
	static const int PICK_COL[] = { 0, 0xE8E8E8, 0x8A8A8A, 0xE04040, 0xE0B040, 0x50D050, 0x5080F0, 0x50D0D0, 0xB060E0, 0xF08030, 0xF070B0 };
	static int CardColour(PlayerInfo p, Weapon w)
	{
		int pick = ci("rsqgc_color", 0);
		if (pick == COLOR_AMMO) { int c = AmmoColour(w); if (c >= 0) return c; }
		if (pick > 0 && pick < RSQGC_GunCard.PICK_COL.Size()) return RSQGC_GunCard.PICK_COL[pick];
		return RSQGC_GunCard.STYLE_COL[clamp(StyleFor(p, w), 0, 17)];
	}

	// GC6 BY AMMO TYPE (rsqgc_color 11): the colour of what the gun eats, by its ammo pile's name (and the Doom pile it
	// counts as): bullets gold, shells red, rockets and grenades orange, cells and plasma cyan, fuel green, souls
	// purple; any other pile a fixed colour of its own from the simple list (by its name). -1: a gun with no ammo.
	const COLOR_AMMO = 11;
	static int AmmoColour(Weapon w)
	{
		if (!w || !w.Ammo1) return -1;
		let a = w.Ammo1;
		string n = a.GetClassName();
		class<Ammo> par = a.GetParentAmmo();
		if (par) n = n .. " " .. par.GetClassName();
		n = n.MakeLower();
		if (n.IndexOf("shell") >= 0) return 0xE04040;
		if (n.IndexOf("rocket") >= 0 || n.IndexOf("grenade") >= 0 || n.IndexOf("glammo") >= 0 || n.IndexOf("missile") >= 0 || n.IndexOf("nuke") >= 0 || n.IndexOf("mortar") >= 0) return 0xF08030;
		if (n.IndexOf("cell") >= 0 || n.IndexOf("plasma") >= 0 || n.IndexOf("rail") >= 0 || n.IndexOf("laser") >= 0) return 0x50D0D0;
		if (n.IndexOf("gas") >= 0 || n.IndexOf("fuel") >= 0 || n.IndexOf("flame") >= 0) return 0x50D050;
		if (n.IndexOf("soul") >= 0 || n.IndexOf("hell") >= 0) return 0xB060E0;
		if (n.IndexOf("clip") >= 0 || n.IndexOf("pistol") >= 0 || n.IndexOf("smg") >= 0 || n.IndexOf("mp40") >= 0 || n.IndexOf("mauser") >= 0
			|| n.IndexOf("sniper") >= 0 || n.IndexOf("bullet") >= 0 || n.IndexOf("rifle") >= 0 || n.IndexOf("machinegun") >= 0 || n.IndexOf("9mm") >= 0) return 0xE0B040;
		int h = 0;
		for (int i = 0; i < int(n.Length()); i++) h = (h * 31 + n.ByteAt(i)) & 0xFFFF;
		return RSQGC_GunCard.PICK_COL[1 + h % 10];
	}

	// The panel for a gun: rsqgc_style 1..18 is one of Ermac's for every gun; 0 gives each gun its own by its weapon
	// slot, as in the mock-ups (slot 2 gold, 3 red, 4 grey, 5 green, 6 blue ...)
	static const int SLOT_STYLE[] = { 2, 2, 4, 3, 1, 5, 16, 17, 12, 19 };   // Ermac's ammo_bg number per slot 0..9
	static int StyleFor(PlayerInfo p, Weapon w)
	{
		int st = ci("rsqgc_style", 0);
		if (st > 0) return clamp(st, 1, RSQGC_MC.STYLES) - 1;
		int slot = 0;
		if (w)
		{
			bool found; int sl, idx;
			[found, sl, idx] = p.weapons.LocateWeapon(w.GetClass());
			if (found) slot = sl;
		}
		// Ermac's numbers skip 10: map the number to its place in the generated list
		int num = RSQGC_GunCard.SLOT_STYLE[clamp(slot, 0, 9)];
		return num >= 10 ? num - 2 : num - 1;
	}

	// ---- this tic's settings, read once at the top of WorldTick (perf 12-14) ----------------------------------
	int sShowHands, sWatch, sCard, sLook, sHands, sHideEye, sWorld, sDebug, sFade, sWatchShows, sTint, sColor, sStyle;
	int sSmallFont, sLabel, sTextQ, sTilt, sScheme, sLinger, sLowWarn;
	bool sAliveOff;
	double sAlpha, sTiltMax, sVUnits, sLowFrac;
	int mFuse[2];
	// (2026-12-22, design/codereads/GunCards.md step 4: each of these 24 settings was found by its name every tic. A setting's
	// object is the same for the whole session, so each is found once and only read after that: the same values.)
	private transient CVar rc[24];
	private transient bool rcHave;
	void ReadTic()
	{
		if (!rcHave)
		{
			rcHave = true;
			rc[0] = RSQGC_CvKeep.Find("rsqgc_show_hands");
			rc[1] = RSQGC_CvKeep.Find("rsqgc_watch");
			rc[2] = RSQGC_CvKeep.Find("rsqgc_card");
			rc[3] = RSQGC_CvKeep.Find("rsqgc_look");
			rc[4] = RSQGC_CvKeep.Find("rsqgc_hands");
			rc[5] = RSQGC_CvKeep.Find("rsqgc_hide_eye");
			rc[6] = RSQGC_CvKeep.Find("rsqgc_world");
			rc[7] = RSQGC_CvKeep.Find("rsqgc_debug_log");
			rc[8] = RSQGC_CvKeep.Find("rsqgc_fade");
			rc[9] = RSQGC_CvKeep.Find("rsqgc_watch_shows");
			rc[10] = RSQGC_CvKeep.Find("rsqgc_tint");
			rc[11] = RSQGC_CvKeep.Find("rsqgc_color");
			rc[12] = RSQGC_CvKeep.Find("rsqgc_style");
			rc[13] = RSQGC_CvKeep.Find("rsqgc_small_font");
			rc[14] = RSQGC_CvKeep.Find("rsqgc_label");
			rc[15] = RSQGC_CvKeep.Find("rsqgc_text_q");
			rc[16] = RSQGC_CvKeep.Find("rsqgc_tilt");
			rc[17] = RSQGC_CvKeep.Find("rsqgc_linger");
			rc[18] = RSQGC_CvKeep.Find("rsqgc_lowwarn");
			rc[19] = RSQGC_CvKeep.Find("rsqgc_alpha");
			rc[20] = RSQGC_CvKeep.Find("rsqgc_tilt_max");
			rc[21] = RSQGC_CvKeep.Find("rsqgc_lowammo_frac");
			rc[22] = RSQGC_CvKeep.Find("rsqgc_fx");
			rc[23] = RSQGC_CvKeep.Find("rsqgc_alive");
		}
		sShowHands = rc[0] ? rc[0].GetInt() : 0;
		sWatch = rc[1] ? rc[1].GetInt() : 1;
		sCard = rc[2] ? rc[2].GetInt() : 1;
		sLook = rc[3] ? rc[3].GetInt() : 1;
		sHands = rc[4] ? rc[4].GetInt() : 0;
		sHideEye = rc[5] ? rc[5].GetInt() : 0;
		sWorld = rc[6] ? rc[6].GetInt() : 0;
		sDebug = rc[7] ? rc[7].GetInt() : 0;
		sFade = rc[8] ? rc[8].GetInt() : 4;
		sWatchShows = rc[9] ? rc[9].GetInt() : 0;
		sTint = rc[10] ? rc[10].GetInt() : 0;
		sColor = rc[11] ? rc[11].GetInt() : 0;
		sStyle = rc[12] ? rc[12].GetInt() : 0;
		sSmallFont = rc[13] ? rc[13].GetInt() : 0;
		sLabel = rc[14] ? rc[14].GetInt() : 1;
		sTextQ = rc[15] ? rc[15].GetInt() : 0;
		sTilt = rc[16] ? rc[16].GetInt() : 0;
		sLinger = rc[17] ? rc[17].GetInt() : 70;
		sLowWarn = rc[18] ? rc[18].GetInt() : 1;
		sAlpha = rc[19] ? rc[19].GetFloat() : 0.85;
		sTiltMax = rc[20] ? rc[20].GetFloat() : 20;
		sLowFrac = rc[21] ? rc[21].GetFloat() : 0.25;
		sFx = rc[22] ? rc[22].GetInt() : 1;
		sScheme = vr_control_scheme;
		sVUnits = vr_vunits_per_meter;
		sAliveOff = rc[23] && !rc[23].GetBool();
	}
	// the statics above, from this tic's settings
	double AlphaT(int hand)
	{
		if (sLook == 0) return 1.0;
		if (sAliveOff) return sAlpha;
		double ph = (level.maptime % 70) * (360.0 / 70.0) + (hand ? 180.0 : 0.0);
		return sAlpha * (0.91 + 0.09 * sin(ph));
	}
	int QualityT() { return clamp(sTextQ, 0, 1); }
	bool MirroredT(PlayerInfo p, int hand)
	{
		bool rightHanded = sScheme < 10;
		bool physLeft = hand == 1 ? rightHanded : !rightHanded;
		if (!physLeft) return false;
		Weapon w = hand == 1 ? p.OffhandWeapon : p.ReadyWeapon;
		return !(w && w.bNoAutoReverse);
	}
	int StyleForT(PlayerInfo p, Weapon w)
	{
		int st = sStyle;
		if (st > 0) return clamp(st, 1, RSQGC_MC.STYLES) - 1;
		int slot = 0;
		if (w)
		{
			bool found; int sl, idx;
			[found, sl, idx] = p.weapons.LocateWeapon(w.GetClass());
			if (found) slot = sl;
		}
		int num = RSQGC_GunCard.SLOT_STYLE[clamp(slot, 0, 9)];
		return num >= 10 ? num - 2 : num - 1;
	}
	int CardColourT(PlayerInfo p, Weapon w)
	{
		int pick = sColor;
		if (pick == COLOR_AMMO) { int c = AmmoColour(w); if (c >= 0) return c; }
		if (pick > 0 && pick < RSQGC_GunCard.PICK_COL.Size()) return RSQGC_GunCard.PICK_COL[pick];
		return RSQGC_GunCard.STYLE_COL[clamp(StyleForT(p, w), 0, 17)];
	}
	int MagColourT(Weapon w, int loaded)
	{
		if (!w || loaded < 0 || !sLowWarn) return -1;
		if (loaded == 0) return MAG_RED;
		if (!HasMagazine(w)) return -1;
		int cap = LoadedCap(w);
		if (cap <= 0) return -1;
		if (loaded <= cap * sLowFrac) return MAG_RED;
		if (loaded * 2 <= cap) return MAG_YELLOW;
		return MAG_GREEN;
	}

	// ---- the tic ----------------------------------------------------------------------------------------------
	// HAND NUMBERS ON SCREEN (rsqgc_show_hands): what the engine tells the mods about the hands, for a screenshot
	// when something sits wrong in a headset. No console needed.
	private void ShowHands(PlayerPawn pmo)
	{
		if (level.maptime % 5 != 0) return;
		let p = pmo.player;
		Vector3 m = pmo.AttackPos - pmo.pos, o = pmo.OffhandPos - pmo.pos;
		string s = String.Format("RSQ hands  vr_mode %d  scheme %d  override %d\n", vr_mode, vr_control_scheme, pmo.OverrideAttackPosDir);
		s = s .. String.Format("body angle %.0f pitch %.0f  eye %.1f\n", pmo.angle, pmo.pitch, p.viewz - pmo.pos.z);
		s = s .. String.Format("MAIN  %.1f %.1f %.1f  yaw %.0f pitch %.0f roll %.0f\n", m.x, m.y, m.z, pmo.AttackAngle, pmo.AttackPitch, pmo.AttackRoll);
		s = s .. String.Format("OFF   %.1f %.1f %.1f  yaw %.0f pitch %.0f roll %.0f\n", o.x, o.y, o.z, pmo.OffhandAngle, pmo.OffhandPitch, pmo.OffhandRoll);
		// the watch check as the cards read it (Gun Cards' own reader), and each wrist's two angles: the back of the wrist
		// off square to your eyes, the wrist off your gaze (2026-11-27)
		int i0 = Inspect(pmo, 0), i1 = Inspect(pmo, 1);
		s = s .. String.Format("guns  %s / %s  inspect %d %d\n", p.ReadyWeapon ? p.ReadyWeapon.GetClassName() : 'none', p.OffhandWeapon ? p.OffhandWeapon.GetClassName() : 'none', i0, i1);
		s = s .. String.Format("wrist MAIN face %.0f gaze %.0f  OFF face %.0f gaze %.0f", RSQGC_GCopy.FaceOff(pmo, 0, RSQGC_GCopy.SIDE_BACK), RSQGC_GCopy.GazeOff(pmo, 0), RSQGC_GCopy.FaceOff(pmo, 1, RSQGC_GCopy.SIDE_BACK), RSQGC_GCopy.GazeOff(pmo, 1));
		Console.MidPrint(null, s, true);
	}

	override void WorldTick()
	{
		ReadTic();
		mmW.Clear(); mmV.Clear();
		mMemo = true;
		TickCards();
		mMemo = false;
		mmW.Clear(); mmV.Clear();
	}
	private void TickCards()
	{
		let p = players[consoleplayer];
		let pmo = PlayerPawn(p.mo);
		if (!pmo) return;
		if (sShowHands) ShowHands(pmo);
		int watchMode = sWatch;     // 0 off, 1 when you check your watch, 2 always (owner 2026-10-31)
		bool watchOn = watchMode > 0;
		bool always = watchMode == 2;
		if (p.playerstate != PST_LIVE || (sCard <= 0 && !watchOn)) { ClearAll(p); GlowLights(pmo); return; }

		let item = RSQGC_CardItem(pmo.FindInventory("RSQGC_CardItem"));
		if (!item) item = RSQGC_CardItem(pmo.GiveInventoryType("RSQGC_CardItem"));
		if (!item) return;

		// see-through: rsqgc_look 0 solid, 1 glass, 2 glow
		int look = sLook;
		item.mStyle = look == 2 ? STYLE_Add : (look == 1 || look == 3) ? STYLE_Translucent : 0;   // 3: No Background, the text as glass
		// the helper that gives new layers their flags runs for every look (GC10 / GC14, 2026-11-16: with Solid from the start
		// it never ran, so the pending list only grew and was saved with the item)
		if (!p.FindPSprite(L_FX)) p.SetPSprite(L_FX, item.FindState("Fx"), false, item);
		if (item.mStyle != item.mStyleSet)
		{
			// the look changed: every live layer gets it again
			item.mStyleSet = item.mStyle;
			for (int id = L_FIRST; id <= L_LAST; id++) if (p.FindPSprite(id)) item.mPending.Push(id);
			for (int id = RSQGC_SideCard.BASE0; id < RSQGC_SideCard.BASE0 + 2 * RSQGC_SideCard.PER_HAND; id++) if (p.FindPSprite(id)) item.mPending.Push(id);
		}

		// WHICH CARD. Checking your watch with a gun shows that gun's watch card (rsqgc_watch); otherwise the small
		// card shows when rsqgc_card says.
		Track(p);
		mFuse[0] = FuseCount(p, 0); mFuse[1] = FuseCount(p, 1);
		bool both = sHands == 1;
		bool watching[2], status[2];
		for (int hand = 0; hand < 2; hand++)
		{
			bool checking = watchOn && Watching(pmo, hand);
			// THE SUPPORT HAND IS NOT A WATCH CHECK (owner 11-12 14:11: "I'm still seeing voxels parallel to the laser when
			// holding ballistic weapons, gun posed in a 'freeze, police!' pose"): two-handing a gun puts the off hand across
			// the body with the back of its wrist up, which IS the watch pose, so its card came up edge on beside the gun.
			// While the engine steadies the gun with the off hand (WF_TWOHANDSTABILIZED), or the off hand is within
			// TWOHAND_NEAR of the hand holding a gun, the off hand's check does not count.
			if (checking && hand == 1 && TwoHanding(p, pmo)) checking = false;
			wchk[hand] = checking;
			watching[hand] = always || checking;
			// GC5: checking your watch with an EMPTY hand shows health, armour and keys (the status card). Drawn with
			// the hand, the off hand needs its own weapon slot filled to own the layers (Brutal Doom VR's off-hand
			// fist, RSQ_Hands, is that); Draw in the World (owner 2026-11-04: "must also show") needs no layers.
			// With Watch Card: Always On (owner 11-06: "an option to always draw wrist cards") it shows always.
			// A BARE OFF HAND (owner 2026-11-27: "show the status card"): with nothing in the off-hand slot there is no
			// weapon to own the layers, so that one card is drawn in the world (below), whatever Draw in World says.
			status[hand] = watching[hand] && EmptyHand(p, hand);
		}
		// EVERY WEAPON (owner 11-06, BUGS_1.0 #24: "guncards need to show on every weapon, at least the wrist card when toggled
		// on"; 11-10: "a card for every weapon in the RSQ series"): a weapon with no ammo pile (RSQ Saber, Whip, ShieldSaw,
		// Melee's gloves, the flare, any pack's melee weapon) has a card on the wrist: the five items items.zs names their
		// item card, any other the Weapon card with its name and the gun's lines (owner 2026-11-27: "Watch card with real
		// lines"; side.zs Build). None has a small card.
		bool show[2], itemCard[2];
		Weapon gun[2], other[2], itm[2];
		for (int hand = 0; hand < 2; hand++)
		{
			Weapon w = hand == 1 ? p.OffhandWeapon : p.ReadyWeapon;
			itm[hand] = (!EmptyHand(p, hand) && RSQGC_Items.IsItem(w)) ? w : null;
			itemCard[hand] = watching[hand] && itm[hand] != null;
			if (w && Loaded(w) < 0) w = null;
			gun[hand] = w;
			other[hand] = null;
			// GC1 (Option): the small card hides while the gun is up at your eye
			bool eyeHide = sHideEye && AtEye(pmo, hand);
			show[hand] = status[hand] || itemCard[hand] || (watching[hand] ? w != null : (w && !eyeHide && Wanted(pmo, hand)));
			// (edge on or from behind, a watch card is a line of dashes: not drawn, FaceDot)
			if (show[hand] && (watching[hand] || status[hand] || itemCard[hand]) && !sWorld)
			{
				double fd = FaceDot(pmo, hand), go = GazeOff(pmo, hand);
				// (11-12 14:11, "the watch card does not show up anymore": a real check tilts the wrist only 45-80 degrees, which
				// measures under FACE_MIN, so the test hid every checked card. A card whose own hand is being checked now, by
				// Watching's pose, is always drawn; the face and gaze test is for the rest: Always On, a lingering card.)
				bool cull = !wchk[hand] && (fd < FACE_MIN || go > GAZE_MAX);
				if (sDebug && (level.maptime % 10) == 0) Console.Printf("rsqgc: hand %d watch card face %.2f, %.0f degrees off your gaze%s", hand, fd, go, cull ? " (not drawn)" : "");
				// WATCH CARD ALWAYS ON (GC1, 2026-11-16): a watch card turned away falls back to the small card (as Show Cards
				// says), never to nothing; a hand being checked is never culled (above)
				if (cull)
				{
					show[hand] = false;
					if (always && !wchk[hand])
					{
						watching[hand] = false; status[hand] = false; itemCard[hand] = false;
						show[hand] = w && !eyeHide && Wanted(pmo, hand);
					}
				}
			}
			// RSQ Miniboss's START FIGHT? card takes its turn on the off-hand watch (owner 11-13: the two cards switch every
			// 2 s while a fight waits to be called): this hand's watch card fades out for it, and back in after (by name)
			if (hand == 1 && watching[1] && FightCardUp()) show[1] = false;
			// a cooking grenade's count shows whatever Show Cards says, unless it says Off
			if (!show[hand] && w && sCard > 0 && mFuse[hand] >= 0) show[hand] = true;
			// THE LEVEL CARD IN ITS PLACE (owner 11-12; Level-Up Card Replaces Small Card, rsqgc_lvlcard): the small card fades
			// out while RSQ VisualRewards' weapon level card shows at this hand, and fades back in after. A watch check, the
			// status card and a cooking grenade's count still show.
			if (show[hand] && level.maptime < mLvHide[hand] && !watching[hand] && !status[hand] && !itemCard[hand] && mFuse[hand] < 0) show[hand] = false;
		}
		// both guns on the main-hand small card (rsqgc_hands): the off hand's stands down. A host hand with nothing
		// to count carries the other gun alone. A hand you are checking shows its watch card instead.
		for (int hand = 0; hand < 2; hand++)
		{
			if (!both || watching[hand] || status[hand]) continue;
			if (hand == 1 && !watching[1] && !watching[0] && gun[0] != null) { show[1] = false; continue; }
			other[hand] = gun[1 - hand];
			if (!gun[hand]) { gun[hand] = other[hand]; other[hand] = null; show[hand] = gun[hand] != null && (watching[hand] || Wanted(pmo, 0) || Wanted(pmo, 1)); }
		}
		for (int hand = 0; hand < 2; hand++)
		{
			double step = 1.0 / max(1, sFade);
			mShow[hand] = clamp(mShow[hand] + (show[hand] ? step : -step), 0.0, 1.0);
			// FADING OUT, a card stays the card it was (fixed 2026-10-31: when a watch check ended, the watch card
			// vanished at once and the small card flashed in for the fade's tics, even with Show Cards off)
			if (show[hand]) { mWasWatch[hand] = watching[hand] || status[hand]; mWasStatus[hand] = status[hand]; }
			bool full = watching[hand] || status[hand] || (!show[hand] && mWasWatch[hand]);
			bool stat = status[hand] || (!show[hand] && mWasStatus[hand]);
			Weapon w = gun[hand];
			Weapon fw = w ? w : itm[hand];      // the watch card's weapon: a gun, or an item with nothing to count
			Actor owner = hand == 1 ? Actor(p.OffhandWeapon) : Actor(item);
			// GC5 in the world: the status card on the back of the wrist, where the watch card goes; an item's watch card
			// there too (Draw in the World is left as it is, owner 11-10: "drawn in the world doesn't need to do anything
			// right now")
			bool bareOff = hand == 1 && !p.OffhandWeapon;
			// (2026-11-27, owner "Watch card with real lines": only the items with a card of their own, items.zs OwnCard, show
			// the Status card in the world now; any other weapon with no ammo pile has the Weapon card there, below)
			if (mShow[hand] > 0 && ((sWorld && (stat || (full && itm[hand] && RSQGC_Items.OwnCard(itm[hand])))) || (bareOff && stat)))
			{
				WorldStatus(p, pmo, hand);
				continue;
			}
			if (stat && mShow[hand] > 0 && owner && !sWorld)
			{
				// GC5: the status card, flat on the wrist like the watch card
				World(hand).Hide(); ClearHand(p, hand);
				DrawStatus(p, pmo, hand, owner);
				continue;
			}
			if (mShow[hand] <= 0 || !(full ? fw : w) || !owner) { World(hand).Hide(); ClearHand(p, hand); Side(hand).Remove(p); continue; }
			if (sWorld)
			{
				// in the world: no layers on the gun at all
				ClearHand(p, hand); Side(hand).Remove(p);
				let wc = World(hand);
				bool wantFull = full;
				// Watch Card Shows in the world too (fixed 2026-11-10: the world watch card was always the Weapon card)
				int shows = wantFull ? sWatchShows : 0;
				if (shows == 1) { WorldStatus(p, pmo, hand); continue; }
				if (!wc.Shown() || wc.full != wantFull || wc.status) wc.Show(pmo.pos, wantFull);
				// the card's weapon: on a watch check also a weapon with no ammo pile (fw; 2026-11-27)
				Weapon cw = wantFull ? fw : w;
				// Both Guns on One Card: the other gun's rounds in the small number, as on the hand-drawn card (fixed
				// 2026-11-10: in the world they showed nowhere)
				wc.Fill(pmo, cw, CardColourT(p, cw), self, other[hand], shows);
				double sSide, sUp, sIn;
				[sSide, sUp, sIn] = SpotKept(hand, cw);   // this gun's spot (spots.zs), kept while nothing it hangs on changes
				wc.Place(pmo, cv("rsqgc_world_scale", 1.4), wantFull ? WatchNudge(true) : sUp, wantFull ? WatchNudge(false) : sSide, mShow[hand] * AlphaT(hand), wantFull ? 0 : sIn);
				continue;
			}
			World(hand).Hide();
			if (full)
			{
				// the watch card: the full card flat on the back-of-the-hand side of the wrist (side.zs). Always on: the small card
				// still shows as rsqgc_card says, beside it
				// Watch Card Shows (owner 2026-11-03): 0 the Weapon card, 1 the Status card, 2 both on one card; an item has
				// its item card for 0 and 2 (items.zs)
				int shows = sWatchShows;
				if (shows == 1) DrawStatus(p, pmo, hand, owner);
				else DrawSide(p, pmo, hand, owner, fw, shows);
				if (always && w && Wanted(pmo, hand)) Draw(p, pmo, hand, owner, w, other[hand], other[hand] != null);
				else ClearHand(p, hand);
				continue;
			}
			Side(hand).Remove(p);
			Draw(p, pmo, hand, owner, w, other[hand], other[hand] != null);
		}
		// CARD GLOW: PCVR's small light at each hand whose card shows (glow.zs)
		for (int hand = 0; hand < 2; hand++)
		{
			Weapon w = gun[hand];
			mLightCol[hand] = (status[hand] || mWasStatus[hand] || !w) ? 0x8A8A8A : CardColourT(p, w);
		}
		GlowLights(pmo);
	}
	int mLightCol[2];

	// ---- the cards in the world -----------------------------------------------------------------------------
	RSQGC_WorldCard mWorld[2];
	RSQGC_WorldCard World(int hand)
	{
		if (!mWorld[hand]) { mWorld[hand] = new("RSQGC_WorldCard"); mWorld[hand].hand = hand; }
		return mWorld[hand];
	}
	override void WorldUnloaded(WorldEvent e) { for (int h = 0; h < 2; h++) if (mWorld[h]) mWorld[h].live = false; }
	// the status card in the world, on the back of the wrist where the watch card goes (an empty or melee hand, or Watch
	// Card Shows: Status Card)
	private void WorldStatus(PlayerInfo p, PlayerPawn pmo, int hand)
	{
		ClearHand(p, hand); Side(hand).Remove(p);
		let wc = World(hand);
		if (!wc.Shown() || !wc.full || !wc.status) { wc.Show(pmo.pos, true); wc.status = true; }
		wc.FillStatus(pmo, 0x8A8A8A, self);
		wc.Place(pmo, cv("rsqgc_world_scale", 1.4), WatchNudge(true), WatchNudge(false), mShow[hand] * AlphaT(hand), 0);
	}

	// ---- the watch card ---------------------------------------------------------------------------------------
	transient RSQGC_SideCard mSide[2];
	RSQGC_SideCard Side(int hand)
	{
		// 2026-12-12 code read: mSide is transient but its pieces are player PSprites with -1 frames, which ARE saved. After
		// a load the new card had laid 0 and sig "", so Remove() returned early and Sync() cleared nothing: a watch card up
		// at save time stayed frozen on the wrist. A new card now starts as if it had laid every piece, so its first
		// Remove or Sync clears the whole of the hand's range.
		if (!mSide[hand]) { mSide[hand] = new("RSQGC_SideCard"); mSide[hand].hand = hand; mSide[hand].laid = RSQGC_SideCard.MAXL; }
		return mSide[hand];
	}
	private void DrawSide(PlayerInfo p, PlayerPawn pmo, int hand, Actor owner, Weapon w, int shows)
	{
		// one card, on the back-of-the-hand side (the palm side faces away in a watch check, 2026-11-02)
		let c = Side(hand);
		bool mir = MirroredT(p, hand);
		int rot = SideRot(pmo, hand);
		int style = StyleForT(p, w);
		int q = QualityT();
		// the item card is for the five items with a card of their own (items.zs OwnCard); any other weapon with no ammo
		// pile has the Weapon card, its name in the counts' place (owner 2026-11-27: "Watch card with real lines")
		bool isItem = RSQGC_Items.OwnCard(w);
		// the facts as numbers and words first (NUMBERS FOR NUMBERS, above): the text is written only if one differs
		mFn.Clear(); mFw.Clear();
		mFn.Push(1);
		SigNums(pmo, w, 9, style);
		mFn.Push(mir ? 1 : 0); mFn.Push(int(sColor)); mFn.Push(q); mFn.Push(int(shows)); mFn.Push(ci("rsqgc_watch_bonsai", 0)); mFn.Push(int(sLowWarn)); mFn.Push(sLowFrac);
		ExtraNums(pmo, hand, w);
		if (shows == 2 || isItem) { mFn.Push(1); StatusNums(pmo); } else mFn.Push(0);
		if (isItem) { mFn.Push(1); mFw.Push(RSQGC_Items.Sig(w)); mFn.Push(int(sScheme)); } else mFn.Push(0);
		mFw.Push(RSQGC_Glow.Sig());
		mFn.Push(ci("rsqgc_watch_words", 1));
		string sig;
		if (FactsSame(c)) sig = c.fSig;
		else
		{
			sig = String.Format("ww%d ", ci("rsqgc_watch_words", 1)) .. Signature(pmo, w, 9, style) .. (mir ? " m" : "") .. String.Format(" c%d q%d v%d b%d w%d %.2f", sColor, q, shows, ci("rsqgc_watch_bonsai", 0), sLowWarn, sLowFrac)
				.. ExtraSig(pmo, hand, w) .. (shows == 2 || isItem ? StatusSig(pmo) : "") .. (isItem ? RSQGC_Items.Sig(w) .. String.Format(" s%d", sScheme) : "") .. RSQGC_Glow.Sig();
			FactsKeep(c, sig);
		}
		if (sig != c.sig || c.mir != mir || c.rot != rot)
		{
			c.sig = sig; c.mir = mir; c.rot = rot; c.quality = q;
			// the item card's words go in the half of the card nearer the elbow (side.zs BuildItem): which half, from
			// which wrist this is physically (as Mirrored)
			bool physLeft = hand == 1 ? sScheme < 10 : sScheme >= 10;
			if (isItem) c.BuildItem(pmo, w, CardColourT(p, w), self, physLeft);
			else c.Build(pmo, hand, w, CardColourT(p, w), self, shows);
			if (sDebug) Console.Printf("rsqgc: watch card hand %d built: %s loaded %d reserve %d (Ammo1 %s %d, Ammo2 %s %d) shows %d, pieces %d (cap %d), missing %d", hand, w ? w.GetClassName() : 'none', Loaded(w), Reserve(w), w && w.Ammo1 ? w.Ammo1.GetClassName() : 'none', w && w.Ammo1 ? w.Ammo1.Amount : -1, w && w.Ammo2 ? w.Ammo2.GetClassName() : 'none', w && w.Ammo2 ? w.Ammo2.Amount : -1, shows, c.ops.Size(), RSQGC_SideCard.MAXL, c.missing);
		}
		c.Sync(p, owner, mShow[hand] * AlphaT(hand), WatchNudge(true), self);
	}

	// WHICH WAY UP (2026-11-02, owner in the headset: "I look at the back of my wrist, not my pulse ... the card is upside
	// down"). The watch card lies in the plane of the gun's side, its text along the gun; tools/gen_side.py bakes it twice:
	// rot 0 reads upright when the gun's top points DOWN the screen (rig: the right hand across the chest, back of the
	// wrist up, seen from the eyes above it; the same for the mirrored left hand), rot 1 is turned half round for when the
	// top points UP the screen. So the turn comes from the pose: the gun's top (the hand's up axis, GetHandTransform's yaw,
	// pitch, then roll, as TiltTo builds it) against the screen's up where the card is seen (world up with its part along
	// the line of sight taken out; the head is not rolled). A margin keeps it from flickering when the top lies across
	// the view (the forearm pointing away from you: the text then runs away from you either way).
	int mRot[2];
	int SideRot(PlayerPawn pmo, int hand)
	{
		if (!pmo.OverrideAttackPosDir || !pmo.player) return mRot[hand];
		double hYaw = hand == 1 ? pmo.OffhandAngle : pmo.AttackAngle;
		double hPitch = hand == 1 ? pmo.OffhandPitch : pmo.AttackPitch;
		double rl = hand == 1 ? pmo.OffhandRoll : pmo.AttackRoll;
		Vector3 rt0 = (cos(hYaw), sin(hYaw), 0);
		Vector3 up0 = (sin(hPitch) * sin(hYaw), -sin(hPitch) * cos(hYaw), cos(hPitch));
		Vector3 up = rt0 * sin(rl) + up0 * cos(rl);
		Vector3 hp = hand == 1 ? pmo.OffhandPos : pmo.AttackPos;
		Vector3 v = hp - (pmo.pos.xy, pmo.player.viewz);
		v.z *= level.pixelstretch;
		double d = v.Length();
		if (d < 1) return mRot[hand];
		v /= d;
		Vector3 sUp = (0, 0, 1) - v * v.z;
		double l = sUp.Length();
		// looking straight down the line: keep what it was. (2026-12-07: `l < 0.05` let a NaN pose through to the divide
		// below, the same JIT abort as FaceDot's; RealAtLeast)
		if (!RealAtLeast(l, 0.05)) return mRot[hand];
		double k = (up dot sUp) / l;
		if (k > 0.15) mRot[hand] = 1;
		else if (k < -0.15) mRot[hand] = 0;
		if (sShowHands && level.maptime % 35 == 0)
			Console.Printf("rsqgc: watch card hand %d: top on screen %.2f -> turn %d", hand, k, mRot[hand]);
		return mRot[hand];
	}

	// ---- the status card (GC5) ----------------------------------------------------------------------------------
	private void DrawStatus(PlayerInfo p, PlayerPawn pmo, int hand, Actor owner)
	{
		bool mir = MirroredT(p, hand);
		int rot = SideRot(pmo, hand);
		int q = QualityT();
		let c = Side(hand);
		// the facts as numbers and words first (NUMBERS FOR NUMBERS, above)
		mFn.Clear(); mFw.Clear();
		mFn.Push(2);
		StatusNums(pmo);
		mFn.Push(q); mFn.Push(mir ? 1 : 0);
		mFw.Push(RSQGC_Glow.Sig());
		mFn.Push(ci("rsqgc_watch_words", 1));
		string sig;
		if (FactsSame(c)) sig = c.fSig;
		else
		{
			sig = String.Format("ww%d ", ci("rsqgc_watch_words", 1)) .. "status" .. StatusSig(pmo) .. String.Format(" q%d", q) .. (mir ? " m" : "") .. RSQGC_Glow.Sig();
			FactsKeep(c, sig);
		}
		if (sig != c.sig || c.mir != mir || c.rot != rot)
		{
			c.sig = sig; c.mir = mir; c.rot = rot; c.quality = q;
			c.BuildStatus(pmo, hand, 0x8A8A8A, self);
		}
		c.Sync(p, owner, mShow[hand] * AlphaT(hand), WatchNudge(true), self);
	}

	// ---- the small card ---------------------------------------------------------------------------------------
	private void Draw(PlayerInfo p, PlayerPawn pmo, int hand, Actor owner, Weapon w, Weapon other, bool both)
	{
		bool mir = MirroredT(p, hand);
		int base = L_FIRST + hand * PER_HAND;
		double alpha = mShow[hand] * AlphaT(hand);
		// THE CARD IS DRAWN BY MODELS (owner 2026-11-15, option B, and 07:32 "do all that in this style"; modelcard.zs): each
		// piece a model whose frames are its glyphs; one set serves both hands. The off hand's card needs its gun's blocks (in
		// the gun's own pack): a gun without them has no small card in the off hand.
		if (!McUse(hand, owner, w)) { ClearHand(p, hand); return; }
		mTransM = true;   // the translations keep colour 0 see-through (TransFor): a model's skin has see-through pixels

		int loaded = Loaded(w);
		// the magazine big, the reserve small under it (owner 02:47); on a both-guns card the small row is the other gun
		int reserve = both ? (other ? Loaded(other) : -1) : Reserve(w);

		int tinted = sTint;
		int tPanel = -1, tDigits = -1;
		int pick = sColor;
		if (pick > 0) tPanel = TransFor(CardColourT(p, w));
		if (tinted)
		{
			tPanel = TransFor(RSQGC_Look.Role(RSQGC_Look.R_SHEET_ACCENT));
			tDigits = TransFor(RSQGC_Look.Role(RSQGC_Look.R_AMMO));
		}
		// JFO (2026-11-03): the digits and the word are drawn white / light grey unless the Wheel palette tints them; the
		// magazine's count green / yellow / red (MagColour, under Low Ammo Colour)
		// SMALL CARD FONT (owner 07:58, rsqgc_small_font): 0 JFO, 1 Ermac's lettering and digits in their own colours
		bool ermac = sSmallFont == 1;
		if (tDigits < 0 && !ermac) tDigits = TransFor(0xF0F0F0);
		int tLabel = tPanel >= 0 || ermac ? tPanel : TransFor(0xC8C8C8);
		int mc = MagColourT(w, loaded);
		int tLow = mc >= 0 ? TransFor(mc) : -1;
		int q = QualityT();
		// COOK SENSE 3: the cooking grenade's seconds left take the big number, amber then red
		int fc = mFuse[hand];
		if (fc >= 0)
		{
			loaded = fc;
			tLow = TransFor(FuseAmber(p) ? 0xFFB428 : 0xFF3020);
			if (sDebug) Console.Printf("rsqgc: fuse count %d (%s)", fc, FuseAmber(p) ? "amber" : "red");
		}
		// CARD EFFECTS (owner 2026-12-15, cardfx.zs): this tic's look, and the count shown (it counts up after a reload); a
		// legendary's panel in its rarity's colour (the frame takes it: the word keeps its own colour, set above)
		int shown = FxTick(hand, w, loaded, fc < 0);
		int rarCol = FxPanelColour(hand);
		if (rarCol >= 0) tPanel = TransFor(rarCol);
		// THIS GUN'S SPOT (owner 11-06, spots.zs): its saved Up / Side / In, else the Placement sliders
		double spS, spU, spI;
		[spS, spU, spI] = SpotKept(hand, w);
		mSpotSide[hand] = spS; mSpotUp[hand] = spU; mSpotIn[hand] = spI;
		TiltTo(pmo, hand, mir);
		mCurTilt = hand;
		McIn(Depth());
		bool word = sLabel != 0;
		int font = ermac ? 2 : q;   // the model card's fonts: 0 JFO Quest, 1 JFO PCVR, 2 Ermac

		// the panel
		int style = StyleForT(p, w);
		// with the AMMO / MAGAZINE word off the panel is the short one (owner 08:40): no empty strip, the numbers stay put
		// NO BACKGROUND (Material: No Background, owner 11-06): the panel is left out, only the words and numbers show
		if (RSQGC_Glow.NoPanel()) Kill(p, base + P_PANEL);
		else Put(p, base + P_PANEL, McGlyph(base + P_PANEL, word ? 0 : 1, 0, style), owner, alpha, tPanel);
		// the word: MAGAZINE on a gun with one, AMMO otherwise
		int lab = HasMagazine(w) ? 1 : 0;
		if (word) Put(p, base + P_LABEL, McGlyph(base + P_LABEL, 2, 0, font * 2 + lab), owner, alpha, tLabel);
		else Kill(p, base + P_LABEL);
		// the big number, centred in the five slots (Digits); GC3: RELOAD in its place on an empty magazine with rounds to
		// load, in the empty colour
		// RELOAD AND 0 IN TURN (owner 2026-11-03 09:42): an empty magazine with rounds to load shows RELOAD, then a red "0"
		// (centred like any count), switching every RELOAD_FLIP tics from the tic it emptied; empty with nothing to load
		// shows the count as before
		bool reloadNow = HasMagazine(w) && loaded == 0 && Reserve(w) > 0 && fc < 0;
		if (!reloadNow) mEmptySince[hand] = 0;
		else if (mEmptySince[hand] <= 0) mEmptySince[hand] = level.maptime + 1;
		int flip = reloadNow ? ((level.maptime + 1 - mEmptySince[hand]) / RELOAD_FLIP) % 2 : 0;
		if (reloadNow && flip + 1 != mFlipWas[hand] && sDebug)
			Console.Printf("rsqgc: hand %d empty magazine: %s at tic %d (emptied at %d)", hand, flip ? "0" : "RELOAD", level.maptime, mEmptySince[hand] - 1);
		mFlipWas[hand] = reloadNow ? flip + 1 : 0;
		if (reloadNow && flip == 0)
		{
			for (int k = 1; k < RSQGC_MC.SLOTS; k++) Kill(p, base + P_BIG + k);
			// on the card with the word RELOAD is centred between the word and the reserve, as the count is (owner 11-15); on
			// the short card (word off) its top is on the big count's top, so RELOAD and the reserve sit centred as the count
			// and the reserve do (owner 11-05 03:26)
			Put(p, base + P_BIG, McGlyph(base + P_BIG, 3, 0, font * 2 + (word ? 0 : 1)), owner, alpha, TransFor(MAG_RED));
		}
		else if (reloadNow) Digits(p, 2, base + P_BIG, owner, "0", alpha, TransFor(MAG_RED), font, word);
		else Digits(p, 2, base + P_BIG, owner, clamp(shown, 0, 999).."", alpha, FxFilling(hand) ? TransFor(FILL_DIGITS) : (tLow >= 0 ? tLow : tDigits), font, word);
		// the small number: the reserve (or the other gun's rounds on a both-guns card); GC2: "+N" for a moment after
		// ammo for this gun is picked up
		int plus = both ? 0 : PlusNow(hand);
		if (plus > 0) Digits(p, 3, base + P_SMALL, owner, "+" .. clamp(plus, 1, 99), alpha, tDigits, font, word);
		// THE RESERVE IN GOLD (owner 2026-11-03 08:31), both fonts; the Wheel palette (Small Card Colours) keeps its own
		else if (reserve >= 0) Digits(p, 3, base + P_SMALL, owner, clamp(reserve, 0, 999).."", alpha, tinted ? tDigits : TransFor(RESERVE_GOLD), font, word);
		else for (int k = 0; k < RSQGC_MC.SLOTS; k++) Kill(p, base + P_SMALL + k);
		// CARD EFFECTS: this tic's look on the card's skins (cardfx.zs)
		FxApply(hand, owner, word, font, !RSQGC_Glow.NoPanel());
		mTransM = false;
		mMcTics = 0;
	}

	// kind 2 the big count, 3 the small row; font 0 JFO Quest, 1 JFO PCVR, 2 Ermac; word: the card with the word (its big
	// count centred between the word and the reserve, owner 11-15) or the short card
	private void Digits(PlayerInfo p, int kind, int base, Actor owner, string s, double alpha, int trans, int font, bool word)
	{
		int slots = RSQGC_MC.SLOTS;
		int len = min(s.Length(), (slots + 1) / 2);
		int first = (slots - 1) / 2 - (len - 1);   // CENTRED (owner 08:20): the slots are half a digit apart
		for (int k = 0; k < slots; k++)
		{
			// slot 0 is the leftmost; digit i of the number stands in slot first + 2 i
			int ci0 = (k - first) % 2 == 0 && k >= first ? (k - first) / 2 : -1;
			if (ci0 < 0 || ci0 >= len) { Kill(p, base + k); continue; }
			int ch = s.ByteAt(ci0);
			int g = ch == 43 ? RSQGC_MC.GLYPH_PLUS : ch - 48;   // '+' (GC2)
			// pieces (mcard_states.zs): JFO big 4 (card with the word) / 5 (short card), small 6, letter quality * GLYPHS + glyph;
			// Ermac 7 / 8 / 9, letter glyph
			int pk = kind == 3 ? 6 : word ? 4 : 5;
			if (font == 2) Put(p, base + k, McGlyph(base + k, pk + 3, k, g), owner, alpha, trans);
			else Put(p, base + k, McGlyph(base + k, pk, k, font * RSQGC_MC.GLYPHS + g), owner, alpha, trans);
		}
	}

	private void Put(PlayerInfo p, int id, State s, Actor owner, double alpha, int trans)
	{
		if (!s) { Kill(p, id); return; }
		let ps = p.FindPSprite(id);
		if (!ps || ps.Caller != owner || ps.CurState != s)
		{
			bool fresh = !ps || ps.Caller != owner;
			p.SetPSprite(id, s, false, owner);
			ps = p.FindPSprite(id);
			if (fresh) Fresh(id);
		}
		if (!ps) return;
		ps.bAddBob = false;
		ps.bAddWeapon = false;
		ps.x = mSpotSide[mCurTilt] * 4 + mTiltX[mCurTilt];        // degrees about the model origin (this gun's spot, spots.zs)
		ps.y = 32 + mSpotUp[mCurTilt] * 4 + mTiltY[mCurTilt];
		ps.alpha = alpha;
		ps.Translation = trans >= 0 ? TranslationID(trans) : TranslationID(0);
		// the In blend (modelcard.zs McIn): the tics left in the piece's state set where between its two baked places it is drawn
		if (mMcTics > 0) ps.Tics = mMcTics;
	}

	// ---- TILT TO YOUR EYES (owner's pick 43, rsqgc_tilt) --------------------------------------------------
	// The small card faces back along the forearm, so at many wrist angles it is seen edge-on. A layer's only per-tic
	// freedom is two turns of its model about the model origin, psp.x (yaw about the hand's up, x/4 degrees) and
	// psp.y (pitch about the hand's right, (y-32)/-4 degrees): hw_weapon.cpp:108, models.cpp:259-260; teardown
	// 11_HUD_MODELS 5.3. Turning the card about that origin also carries it round it (the origin is 30 cm back and
	// 5 cm up from the controller, models.cpp:227, so the card swings a few cm), hence the cap, rsqgc_tilt_max.
	// The hand frame is the engine's (hw_openxrdevice.cpp GetHandTransform:440-458): x right, y up, -z the gun's
	// facing, in true proportions (z times pixelstretch); the physical left hand is drawn mirrored in x
	// (hw_vrmodes.cpp:468), which turns a yaw round. Card centre (tools/gen_cards.py CARD, model cm about the
	// origin): 6.6 right, 11.3 down, 16.9 forward, moved back by rsqgc_in.
	int mCurTilt;
	double mSpotSide[2], mSpotUp[2], mSpotIn[2];   // the small card's spot this tic per hand (spots.zs)

	// FACTS ON CHANGE (work order item 7; codereads/GunCards.md step 3): THE GUN'S SPOT. Each tic, for each hand with a card,
	// the saved spots' text was read, the gun's class name made small letters and searched for in it (twice for an
	// off-hand twin), its three numbers cut out and read, and three settings asked. The answer hangs on four things: the
	// gun's class, that text, and the three settings. It is kept a hand and worked out again when one of them differs.
	private transient bool mSpGot[2];
	private transient Name mSpCls0, mSpCls1;
	private transient String mSpStore0, mSpStore1;
	private transient double mSpDef[6], mSpOut[6];
	private double, double, double SpotKept(int hand, Weapon w)
	{
		if (hand < 0 || hand > 1 || !w)
		{
			double a0, b0, c0;
			String wn = "";
			if (w) wn = w.GetClassName();
			[a0, b0, c0] = RSQGC_Spots.SpotFor(wn);
			return a0, b0, c0;
		}
		Name cn = w.GetClassName();
		String st = RSQGC_Spots.Store();
		double d0 = RSQGC_Spots.Num("rsqgc_side"), d1 = RSQGC_Spots.Num("rsqgc_up"), d2 = RSQGC_Spots.Num("rsqgc_in");
		int o = hand * 3;
		bool same = mSpGot[hand] && mSpDef[o] == d0 && mSpDef[o + 1] == d1 && mSpDef[o + 2] == d2;
		if (same) same = hand == 0 ? (mSpCls0 == cn && mSpStore0 == st) : (mSpCls1 == cn && mSpStore1 == st);
		if (!same)
		{
			mSpGot[hand] = true;
			mSpDef[o] = d0; mSpDef[o + 1] = d1; mSpDef[o + 2] = d2;
			if (hand == 0) { mSpCls0 = cn; mSpStore0 = st; } else { mSpCls1 = cn; mSpStore1 = st; }
			double a, b, c;
			String wn = cn;
			[a, b, c] = RSQGC_Spots.SpotFor(wn);
			mSpOut[o] = a; mSpOut[o + 1] = b; mSpOut[o + 2] = c;
		}
		return mSpOut[o], mSpOut[o + 1], mSpOut[o + 2];
	}
	void TiltTo(PlayerPawn pmo, int hand, bool mir)
	{
		mTiltX[hand] = 0; mTiltY[hand] = 0;
		if (!sTilt || !pmo.OverrideAttackPosDir || !pmo.player) return;
		double ps = level.pixelstretch;
		double hYaw = hand == 1 ? pmo.OffhandAngle : pmo.AttackAngle;
		double hPitch = hand == 1 ? pmo.OffhandPitch : pmo.AttackPitch;
		double rl = hand == 1 ? pmo.OffhandRoll : pmo.AttackRoll;
		Vector3 hp = hand == 1 ? pmo.OffhandPos : pmo.AttackPos;
		// the hand's axes (world, true proportions): GetHandTransform's yaw hYaw, pitch hPitch, then roll -rl about the facing
		Vector3 rt0 = (cos(hYaw), sin(hYaw), 0);
		Vector3 up0 = (sin(hPitch) * sin(hYaw), -sin(hPitch) * cos(hYaw), cos(hPitch));
		Vector3 rt = rt0 * cos(rl) - up0 * sin(rl);
		Vector3 up = rt0 * sin(rl) + up0 * cos(rl);
		Vector3 bk = -(cos(hPitch) * cos(hYaw + 90), cos(hPitch) * sin(hYaw + 90), sin(hPitch));     // toward the player along the hand
		double cm = sVUnits / 100.0;
		double sx = mir ? -1 : 1;                                                // where the card sits: right of a main hand
		Vector3 eye = (pmo.pos.xy, pmo.player.viewz);
		Vector3 ox = (0, 5, 30);                                                 // the model origin, hand-local cm
		Vector3 c0 = (6.6 * sx, -11.3, -16.9 + mSpotIn[hand]);                   // the card about it (this gun's In)
		double lim = clamp(sTiltMax, 0, 60);
		double a = 0, b = 0;
		for (int it = 0; it < 3; it++)
		{
			// the card's centre with this turn (Ry(a) Rx(b), as the engine applies them), in the world
			double y1 = c0.y * cos(b) - c0.z * sin(b), z1 = c0.y * sin(b) + c0.z * cos(b);
			double x2 = c0.x * cos(a) + z1 * sin(a), z2 = -c0.x * sin(a) + z1 * cos(a);
			Vector3 loc = ox + (x2, y1, z2);
			Vector3 at = hp + (rt * loc.x + up * loc.y + bk * loc.z) * cm;     // true proportions about the hand
			Vector3 to = eye - hp;
			to.z *= ps;
			to -= (at - hp);
			double d = to.Length();
			if (d < 1) return;
			to /= d;
			double ex = to dot rt, ey = to dot up, ez = to dot bk;
			// the card's face (local +z) turned by Ry(a) Rx(b) is (cos b sin a, -sin b, cos b cos a)
			b = clamp(-asin(clamp(ey, -1, 1)), -lim, lim);
			a = clamp(atan2(ex, ez), -lim, lim);
		}
		mTiltX[hand] = (mir ? -a : a) * 4;   // a mirrored hand turns the other way
		// THE PITCH'S SIGN (2026-11-27, rig check round 2 GunCards #25): -b turned the card away from the eyes and out of
		// view at every wrist roll; +b keeps it by the hand, turned toward the eyes (rigcheck_round2/logs/VERIFY1.log, frames
		// f363/f372/f378 vs f327/f333/f339; all four sign pairs were tried in one run)
		mTiltY[hand] = b * 4;
	}

	// a layer just made: the helper gives it the card's look next tic
	void Fresh(int id)
	{
		let p = players[consoleplayer];
		let item = p.mo ? RSQGC_CardItem(p.mo.FindInventory("RSQGC_CardItem")) : null;
		if (item) item.mPending.Push(id);
	}
	// the watch card's sliders: degrees about the hand (drawn with it), cm (drawn in the world)
	double WatchNudge(bool up) { return cv(up ? 'rsqgc_watch_up' : 'rsqgc_watch_side', 0); }
	// IN AND OUT (owner 2026-10-31): rsqgc_in cm along the forearm, + toward you, in RSQGC_MC.DEPTHS places DEPTH_STEP
	// apart (-12..12, as the voxel card had them); this picks the nearest (drawn by modelcard.zs McIn)
	int Depth()
	{
		int mid = RSQGC_MC.DEPTHS / 2;
		int k = int(floor(mSpotIn[mCurTilt] / RSQGC_MC.DEPTH_STEP + 0.5)) + mid;   // this gun's In (spots.zs)
		return clamp(k, 0, RSQGC_MC.DEPTHS - 1);
	}

	private static void Kill(PlayerInfo p, int id)
	{
		if (p.FindPSprite(id)) p.SetPSprite(id, null);
	}
	private void ClearHand(PlayerInfo p, int hand)
	{
		int base = L_FIRST + hand * PER_HAND;
		for (int i = 0; i < PER_HAND; i++) Kill(p, base + i);
		FxClear(hand);   // Card Effects: the card's own skins back (cardfx.zs)
	}
	private void ClearAll(PlayerInfo p)
	{
		ClearHand(p, 0); ClearHand(p, 1);
		World(0).Hide(); World(1).Hide();
		Side(0).Remove(p); Side(1).Remove(p);
		Kill(p, L_FX);
		mShow[0] = mShow[1] = 0;
	}
}

// RSQ VisualRewards asks by name (its damnums/events.zs Tag): "levelcard", intArg the hand (0 main, 1 off), doubleArg
// how many tics its weapon level card shows, objectArg the player's pawn. The small card of that hand stands down that
// long (the console player's own: the cards are drawn for him only). Answers 1 when it does.
class RSQGC_Service : Service
{
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request.Left(4) == "cnd.") return RSQGC_Cnd.SvcInt(request, stringArg, intArg, objectArg);   // Weapon Condition (cnd.zs)
		if (!(request ~== "levelcard")) return 0;
		let pmo = PlayerPawn(objectArg);
		let gc = RSQGC_GunCard.Get();
		if (!gc || !pmo || pmo.player != players[consoleplayer] || intArg < 0 || intArg > 1) return 0;
		if (RSQGC_GunCard.ci("rsqgc_lvlcard", 1) == 0) return 0;
		gc.mLvHide[intArg] = level.maptime + int(clamp(doubleArg, 0, 175));
		return 1;
	}
	override double GetDouble(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		return request.Left(4) == "cnd." ? RSQGC_Cnd.SvcDouble(request, objectArg) : 0;   // Weapon Condition (cnd.zs)
	}
}
