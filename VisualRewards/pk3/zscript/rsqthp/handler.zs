// RSQ TOP HP BARS -- THE HANDLER
//
// Everything a bar reads once a tic lives here, read ONCE a tic (coldcite's bar looked up four
// cvars and formatted three strings per bar per tic). Bars hold a pointer to this handler.
//
// WHO GETS A BAR, AND WHEN. The same rule as coldcite's: monsters (+ISMONSTER, not NOINTERACTION,
// not NOTELESTOMP -- his LegenDoom fix) and players, and only once their health differs from their
// spawn health. His version gave every monster a ticking CustomInventory to watch for that. Here:
//   - a damage event spawns the bar at once (WorldThingDamaged);
//   - health that changes WITHOUT damage (LegenDoom Lite's legendaries are set to 300 % by ACS, a
//     healer's GiveBody) is caught by a poll that walks 1/16 of the tracked list each tic, so every
//     monster is looked at once every 16 tics, for one native call and one compare.
//
// LEGENDOOM'S CANDIDATES DO NOT GIVE THEMSELVES AWAY (owner 2026-11-02: "they show on legendary boosted
// champions before they turn"). LegenDoom (3.0 and Lite 4.2, LEGNDLIB.acs LDMonsterInit, read from the
// pk3s) picks a monster by giving it LDLegendaryMonsterToken and at once sets its health to 300 %
// (LD_legendaryhealth) with no damage; it TURNS at half of that, when LDLegendaryMonsterStatBoost gives
// LDLegendaryMonsterTransformed and fills it again. The poll above read that 300 % as an overheal: an
// unhurt candidate got a full bar with the overheal strip (rig, before: 180/60 at t20, a plain imp none).
// Now a candidate (the token, not yet transformed: both looked up BY NAME, so nothing links to LegenDoom)
// is drawn against the most health it has had since it was picked, as a plain monster against its spawn
// health: no bar until it is hurt, then a plain bar, no strip. The moment it turns, the usual rules.
//
// COLDCITE'S OWN PK3 LOADED TOO. All our names differ (RSQTHP_ classes, rsqthp_ cvars, RSY/RS##
// sprites), so both load without a clash. Two bars over every monster is what would clash, so this
// handler TAKES OVER: when his item class (Z_MyTopHP) exists, it is taken off every monster and player
// the tic after they appear (after every handler's WorldThingSpawned has run, before any thinker),
// and his bar removes itself the tic it finds the item gone (his own clean-up rule). His HUD Options
// entry, when his MENUDEF loads first, opens our menu (MENUDEF.txt). With our bars switched off
// (HP Bars Off) nothing more is taken from him, so his bars show on what appears from then on: ours
// stand down (items already taken stay taken).
//
// SERIES MARKERS. The series' mods are asked by name (ServiceIterator), so nothing links against
// them and an absent mod is no answer. Each answers in its own words (objectArg = the monster):
//   (RSQ Grapple's "hooked" / "yanked" / "stunned" were asked of RSQGR_Service until 2026-12-07: Grapple 2.0 answers none)
//   locked   UltraBadassShieldSaw (SSQ_ScoreService): "locked" == 1 (a lock-on ring is on it)
//   gripped  UltraBadassQuestSaber (UBQS_SaberService): "gripped" == 1 (a Force grip holds it)
//   whipped  RSQ Whip (RSQTHP_MarkerWhip, 11-05): "whipped" == 1 (its wrap, lasso or bola holds it). Asked of every
//            "RSQTHP_Marker" service; "hooked" is asked of them with stringArg "whipped" (we draw whipped ourselves), so
//            a Whip that knows "whipped" answers hooked 0 to us and still answers hooked 1 to an older VisualRewards
//            (stringArg ""); an older Whip answers "whipped" 0 and hooked 1 to us: its hook, as before.
// Any other mod may answer all five as 1/0 from a Service whose class name contains "RSQTHP_Marker".
//
// THE 11-05 ICONS (owner-approved): BURNING -- WorldThingDamaged stamps the bar when the damage type is fire (Fire,
// Flames, Flame, Burn, HumanBBQ: BD22's flamethrower stream and FlamethrowerBurningStuff "fire", its imp fireballs
// "Burn", RSQ Grenade's Incendiary and Gun Bonsai VR's burn "Fire"). Brutal Doom gives a LIVING monster no burning
// state at all (parsed 11-05 from brutal22test6 and BD22 VR: no Pain.Fire on any monster, no afterburn token or loop; a
// monster killed by fire is swapped for a Burning* body, a dying body that never gets a bar), so "burning" IS being in
// fire right now: the flame lights on the hit and stays exactly until the fire that hit it has had one of its own
// intervals to land again (bar.zs Burned). The intervals, parsed from the code that deals the fire:
//   FlamethrowerProjectile*   1 tic   the stream fires one a tic (BD22 VR Flamethrower.dec, Hold)
//   FlamethrowerBurningStuff 26 tics  burning ground: A_Explode(16, 64) after each 26 one-tic CFCF frames (BD Fire.dec)
//   RSQGN_FireField           7 tics  RSQ Grenade's Incendiary burns every 7th tic (Grenade kinds.zs)
//   anything else            the gap measured between its last two fire hits on this monster, up to BURN_MAXGAP
//                            (Gun Bonsai VR's burn, every 17; BD22 VR's Flames, every 2; burning bodies' particles)
// It goes out at the next 4th-tic marker read after that. RSQ FnF's flare hurts nothing and lights nothing. Class
// names compared as names only: works with none of those mods.
// LEGENDARY -- LegenDoom 3.0 and Lite 4.2 (LEGENDMON.acs / MonsterStats.dec): a picked monster carries
// LDLegendaryMonsterToken and turns (fills to full, stats boosted) when LDLegendaryMonsterStatBoost gives it
// LDLegendaryMonsterTransformed. The gem shows from that turn, never on a candidate (see LEGENDOOM'S CANDIDATES).
//
// FROZEN AND HELD (owner's picks 36 and 37, 2026-10-31), right of the bar, one at a time, every tic. Read off the
// monster itself, so no mod is asked and nothing links (bar.zs, StatusOf):
//   frozen   its freezetics is counting: a hit-stop (Saber, ShieldSaw, Whip, DistanceGrab, the rig's thrown gun all
//            set it; Quest teardown surveys/01_MELEE 3.6, 10_TIME 2.4)
//   held     a hold: the headlock or human shield (RSQ Melee's) (teardown apply/04 1; its near.zs): it re-asserts
//            freezetics every tic (so the count stands still instead of counting down) and borrows the monster's
//            NOGRAVITY and FORCEINFIGHTING for the hold. A hit-stop does neither.
//
// AIMED ONLY (owner's pick 35, an option, off by default): a bar is drawn only over the monster a hand's gun points
// at, either hand -- a hitscan trace from the hand along its aim (teardown surveys/00 1.2 and 3.1: AttackPos /
// OffhandPos, yaw AttackAngle + 90, pitch positive up; outside VR the view) -- and for AIM_LINGER tics after the
// aim leaves it, so a shaky hand does not blink it. A monster aimed at gets its bar even at full health.
//
// QoL ROUND (owner's picks, 2026-10-31). On: HP6 length by toughness, HP7 hit flash, HP8 raised marker, HP9 fade in
// (bar.zs). Options, off until turned on: HP1 damage chunk (rsqthp_chunk), HP2 ally colour (rsqthp_ally), HP3 nearest
// 24 (rsqthp_nearest), HP4 distance limit (rsqthp_limit + rsqthp_limitdist). What a player's hit is: the damage's
// source (a missile's shooter, as WorldThingDamaged hands it) is a player's own body.
class RSQTHP_Handler : EventHandler
{
	// ---- settings, refreshed every tic -------------------------------------------------------
	bool   on, overheal, markers, stealth, bright, aimedOnly;
	// ONLY WHAT I FIGHT (rsqthp_attention, 2026-12-22, the owner: "i like this idea as long as it is optional"): a bar is
	// drawn only over a monster a hand's gun points at (as Only Where I Aim), one a player hit in the last ATTN_TICS, one
	// that hurt a player in the last ATTN_TICS, a Boss, a champion or a marked monster (crown, chain link, gem), and a
	// DOWN target. Every other hurt monster keeps its bar hidden (it follows and updates every 4th tic, as any hidden
	// bar). The same art, icons and words; off by default.
	bool   attn;
	const ATTN_TICS = 175;           // 5 seconds
	bool   chunk, ally, nearest, limit;   // QoL options HP1..HP4
	double limitDist;
	int    scheme;          // the colour scheme (rsqthp_scheme)
	int    set;             // art set 0..4 (A Classic, B Red, C protan+deutan, D tritan, E high contrast)
	double scale, offset, far;
	int    ver;             // bumps when the look changes, so bars rebuild their frame
	transient CVar cOn, cScheme, cScale, cFar, cOffset, cBright, cStealth, cOver, cMark, cAim, cAttn;
	transient CVar cChunk, cAlly, cNear, cLimit, cLimitD;
	transient bool cvFound;

	// ---- sprites, looked up once -------------------------------------------------------------
	transient bool sprFound;
	transient int sprMain[5];
	transient int sprOver[25];       // [set * 5 + pips]
	transient int sprMark;
	transient int sprStat;           // RSYF: A frozen, B held, C raised, D frozen + raised, E held + raised
	transient int sprAlly;           // RSYG: the friendly bar (HP2)
	transient int sprChunk;          // RSYH: the damage chunk (HP1)
	transient int sprBoss;           // RSYI: crown / chain link / gem, tier pips (TEXTURES.rsqthp)
	transient int sprWhip;           // RSYW: whipped + the other four markers
	transient int sprTier, sprChamp; // RSYT: the tier gem A..M (tiers 1..13, RSQ Monsters' ladder: strength order since 11-11, the frames re-ordered with it); RSYK: a Champion's icon (ChampFrame)
	const BURN_STREAM = 1;           // BD22 VR's flamethrower stream: one FlamethrowerProjectileNew* a tic
	const BURN_GROUND = 26;          // BD's FlamethrowerBurningStuff: one A_Explode every 26 tics
	const BURN_FIELD = 7;            // RSQ Grenade's RSQGN_FireField: every 7th tic
	const BURN_MAXGAP = 26;          // an unknown fire source counts as one burn while its hits come this close (BD's longest)

	// ---- nearest 24 (HP3) ----------------------------------------------------------------------
	const NEAR_N = 24;
	bool anyCulled;

	// ---- aimed only ----------------------------------------------------------------------------
	const AIM_RANGE = 8192;
	const AIM_LINGER = 18;           // tics a bar stays after the aim leaves its monster (half a second)
	Actor aim[2];                    // what each hand's gun pointed at this tic (null: nothing)

	// ---- tracking ----------------------------------------------------------------------------
	Array<Actor> mons;               // everything that may get a bar, polled 1/16 a tic
	Array<RSQTHP_Bar> monBar;        // its bar, same index (so the poll never searches for it)
	Array<int> monPeak;              // a LegenDoom candidate's most health seen (its "full"), same index
	int pollAt;
	Array<RSQTHP_Bar> bars;          // the bars alive (few: only damaged / overhealed things)
	// each bar's monster, same index as bars (2026-12-12 code read: finding a monster's bar walked every bar in ZScript -- on
	// every hit (Ensure), every live total (damnums BarOf) and every word (words.zs BarTopOf), 15k loop steps a tic in a
	// Brutal Doom volley; now one native Find here, BarFor). A bar takes itself out of both in its OnDestroy (bar.zs), so a
	// dead monster or a destroyed bar leaves no entry behind; SyncBarWho rebuilds it if the sizes ever differ (an old save).
	Array<Actor> barWho;

	// ---- coldcite's pk3, if loaded -------------------------------------------------------------
	transient bool coldChecked;
	transient class<Inventory> coldItem;
	Array<Actor> coldPending;

	// ---- series services -----------------------------------------------------------------------
	static const String SVC_NAMES[] = { "SSQ_ScoreService", "UBQS_SaberService", "RSQTHP_Marker" };
	enum ESvc { SV_SHIELD, SV_SABER, SV_GENERIC }
	transient bool svcFound;
	transient Array<Service> svc;
	transient Array<int> svcKind;

	// ---- Champions (by name: nothing links to it) -----------------------------------------------
	// Its icon floats at the champion's Height x 1.1 -- exactly where the bar is -- 96 px tall at
	// 0.75 x champion_IconScale. A bar over a champion is lifted above the icon (bar.zs).
	transient bool champChecked;
	transient class<Inventory> champInfo;
	transient CVar cChIcons, cChScale, cChDormant, cChLD;
	transient bool ldLoaded;
	transient class<Inventory> ldToken, ldTransformed;
	bool champIcons;
	double champIconH;

	// ---- THE TIER GEM AND THE CHAMPION ICON BESIDE THE BAR (owner 11-10, design/icons style B) ----------------------------
	// "the icon and tier gem should be to the side of the hp bar, or the opposite side if there is an icon there already"
	// (bar.zs SyncParts). The gem: RSQ Monsters' tier of the monster (its RSQMN_RosterService "tier", 1..13, by name).
	// The icon: the Champion's type, read off Champions' own floating icon (champion_Icon: its frame is the type, 0 Dark
	// Red .. 16 Gold; two icons on one monster = Hybrid), which is then hidden, and its mutation tokens (Titan, Undying,
	// Ghost = Ethereal, Balloon), each with its own icon. Tier Gem and Champion Icons (rsqthp_tiericons), on; off: Champions
	// draws its own icon again.
	bool tierIcons;
	transient CVar cTierIcons;
	transient Service rosterSvc;
	transient bool rosterLooked;
	Array<Actor> champIconsSeen;     // Champions' floating icons: hidden while ours are on
	int TierOf(Actor a)
	{
		if (!rosterLooked) { rosterLooked = true; rosterSvc = RSQTHP_Lookup.Find("RSQMN_RosterService").Next(); }
		if (!rosterSvc || !a) return -1;
		int t = rosterSvc.GetInt("tier", "", 0, 0, a);
		return (t >= 1 && t <= 13) ? t : -1;
	}
	// the Champion icon frame (RSYK: 0..16 the types, 17 Hybrid) or -1; and the mutation's (18 Titan, 19 Undying,
	// 20 Ethereal, 21 Balloon) or -1
	int ChampFrame(Actor a)
	{
		let k = RSQTHP_ChampKind(a.FindInventory("RSQTHP_ChampKind"));
		if (!k) return -1;
		return k.second >= 0 ? 17 : k.first;
	}
	static int MutFrame(Actor a)
	{
		static const String TOK[] = { "champion_TitanToken", "champion_UndyingToken", "champion_GhostToken", "champion_BalloonToken" };
		for (int i = 0; i < 4; i++)
		{
			class<Inventory> c = TOK[i];
			if (c && a.FindInventory(c)) return 18 + i;
		}
		return -1;
	}
	// CHAMPIONS' OWN ICON IS HIDDEN ONLY WHERE OUR BAR SHOWS IT (C12, 2026-11-16): with Tier Gem and Champion Icons on, a
	// champion whose bar is drawn now (HP Bars on, the bar made and not faded out) wears our icon beside the bar, and
	// Champions' floating icon is hidden; an unhurt champion (no bar yet), or any champion with HP Bars off, keeps its own.
	// (2026-12-12 code read: this ran its whole bookkeeping for every Champions icon every tic -- on the owner's skill nearly
	// every monster is a champion, hurt or not: a list of every shown bar's monster rebuilt in ZScript, then per icon an
	// inventory walk and the type recorded again though it only changes once. Now the icon's monster's bar is found by the
	// handler's native Find (BarFor: the same "a bar, drawn now" test, so hide / show still follow on the tic), and the
	// type is recorded when an icon's frame is new to it (champIconFrm, same index), and again every 35 tics in case the
	// monster lost its RSQTHP_ChampKind.)
	Array<int> champIconFrm;         // the frame last recorded from each icon (-1 none), same index as champIconsSeen
	private void ChampIconsTick()
	{
		while (champIconFrm.Size() < champIconsSeen.Size()) champIconFrm.Push(-1);
		while (champIconFrm.Size() > champIconsSeen.Size()) champIconFrm.Pop();
		bool ours = tierIcons && on;
		for (int i = champIconsSeen.Size() - 1; i >= 0; i--)
		{
			let ic = champIconsSeen[i];
			if (!ic) { champIconsSeen.Delete(i); champIconFrm.Delete(i); continue; }
			bool hide = false;
			if (ours && ic.master)
			{
				let b = BarFor(ic.master);
				hide = b && !b.bInvisible && b.baseAlpha > 0.05;
			}
			if (ic.bINVISIBLE != hide) ic.bINVISIBLE = hide;
			let m = ic.master;
			if (!m || ic.frame > 16) continue;
			if (champIconFrm[i] == ic.frame && ((level.maptime + i) % 35) != 0) continue;
			champIconFrm[i] = ic.frame;
			let k = RSQTHP_ChampKind(m.FindInventory("RSQTHP_ChampKind"));
			if (!k) { m.GiveInventory("RSQTHP_ChampKind", 1); k = RSQTHP_ChampKind(m.FindInventory("RSQTHP_ChampKind")); }
			if (!k) continue;
			if (k.first < 0) k.first = ic.frame;
			else if (k.first != ic.frame && k.second < 0) k.second = ic.frame;
		}
	}

	// A LegenDoom candidate: picked (its token) and not turned yet. False without LegenDoom (no token class).
	bool LDCandidate(Actor a)
	{
		if (!champChecked) CheckChampions();
		return ldToken && a.FindInventory(ldToken) && !(ldTransformed && a.FindInventory(ldTransformed));
	}
	// What a bar is drawn against: the spawn health, or a candidate's most health since it was picked.
	int FullOf(Actor a, int peak)
	{
		int mx = max(1, a.SpawnHealth());
		return LDCandidate(a) ? max(mx, max(peak, a.health)) : mx;
	}

	// measuring (rsqthp_debug-free: the test harness reads these)
	int spawnedBars;

	static RSQTHP_Handler Get() { return RSQTHP_Handler(RSQTHP_CvKeep.Handler("RSQTHP_Handler")); }

	// The words' handler (rsqvr/words.zs), for every bar's ceiling check (bar.zs UNDER THE CEILING): found once and kept, not
	// looked up by every bar every tic. Both are this level's own handlers, made and dropped with it, so the one found is the
	// one EventHandler.Find would answer; transient, so a loaded save finds it again. Not found: asked again next time, as
	// before (performance, 2026-11-27).
	transient RSQVR_FxHandler fxH;
	RSQVR_FxHandler Fx()
	{
		if (!fxH) fxH = RSQVR_FxHandler(RSQTHP_CvKeep.Handler("RSQVR_FxHandler"));
		return fxH;
	}

	private void FindCVars()
	{
		cvFound = true;
		cOn = RSQTHP_CvKeep.Find('rsqthp_on');
		cScheme = RSQTHP_CvKeep.Find('rsqthp_scheme');
		cScale = RSQTHP_CvKeep.Find('rsqthp_scale');
		cFar = RSQTHP_CvKeep.Find('rsqthp_far');
		cOffset = RSQTHP_CvKeep.Find('rsqthp_offset');
		cBright = RSQTHP_CvKeep.Find('rsqthp_bright');
		cStealth = RSQTHP_CvKeep.Find('rsqthp_stealth');
		cOver = RSQTHP_CvKeep.Find('rsqthp_overheal');
		cMark = RSQTHP_CvKeep.Find('rsqthp_markers');
		cTierIcons = RSQTHP_CvKeep.Find('rsqthp_tiericons');
		cAim = RSQTHP_CvKeep.Find('rsqthp_aimed');
		cAttn = RSQTHP_CvKeep.Find('rsqthp_attention');
		cChunk = RSQTHP_CvKeep.Find('rsqthp_chunk');
		cAlly = RSQTHP_CvKeep.Find('rsqthp_ally');
		cNear = RSQTHP_CvKeep.Find('rsqthp_nearest');
		cLimit = RSQTHP_CvKeep.Find('rsqthp_limit');
		cLimitD = RSQTHP_CvKeep.Find('rsqthp_limitdist');
	}

	private void FindSprites()
	{
		sprFound = true;
		static const Name mains[] = { 'RSYA', 'RSYB', 'RSYC', 'RSYD', 'RSYE' };
		for (int s = 0; s < 5; s++)
		{
			sprMain[s] = Actor.GetSpriteIndex(mains[s]);
			for (int p = 0; p < 5; p++)
				sprOver[s * 5 + p] = Actor.GetSpriteIndex(String.Format("RS%d%d", s + 1, p));
		}
		sprMark = Actor.GetSpriteIndex('RSYZ');
		sprStat = Actor.GetSpriteIndex('RSYF');
		sprAlly = Actor.GetSpriteIndex('RSYG');
		sprChunk = Actor.GetSpriteIndex('RSYH');
		sprBoss = Actor.GetSpriteIndex('RSYI');
		sprWhip = Actor.GetSpriteIndex('RSYW');
		sprTier = Actor.GetSpriteIndex('RSYT');
		sprChamp = Actor.GetSpriteIndex('RSYK');
		static const Name parts[] = { 'RSYA', 'RSYB', 'RSYC', 'RSYD', 'RSYE', 'RSYZ', 'RSYF', 'RSYG', 'RSYH', 'RSYI', 'RSYW', 'RSYT', 'RSYK' };
		for (int i = 0; i < parts.Size(); i++) sprName.Insert(Actor.GetSpriteIndex(parts[i]), parts[i]);
		for (int i = 0; i < 25; i++) sprName.Insert(sprOver[i], String.Format("RS%d%d", i / 5 + 1, i % 5));
	}

	// ---- PARTS IN THE BAR'S PLANE (2026-12-14, bar.zs SyncParts) -------------------------------------------------------------
	// Where a part's art is centred: its texture's middle, right of the sprite's origin, in art pixels (TEXTURES.rsqthp and the
	// PNGs' grAb lay the icons beside the bar from one origin). Looked up once per sprite frame.
	transient Map<int, String> sprName;
	transient Map<int, double> artMids;
	double ArtMid(int spr, int frm)
	{
		int key = spr * 32 + frm;
		bool ok;
		double m;
		[m, ok] = artMids.CheckValue(key);
		if (ok) return m;
		m = 0;
		String nm;
		[nm, ok] = sprName.CheckValue(spr);
		if (ok)
		{
			let tex = TexMan.CheckForTexture(String.Format("%s%c0", nm, 65 + frm), TexMan.Type_Sprite);
			if (tex.IsValid())
			{
				Vector2 siz = TexMan.GetScaledSize(tex), ofs = TexMan.GetScaledOffset(tex);
				m = siz.X * 0.5 - ofs.X;
			}
		}
		artMids.Insert(key, m);
		return m;
	}
	// How the renderer turns sprites (hw_sprites.cpp CalculateVertices, qzd17.3): with gl_billboard_faces_camera (QuestZDoom's
	// VR setting, on in the owner's ini) each sprite turns about its own centre to face the eye's position; off, every sprite
	// lies along the view's side. Read every tic (ReadSettings).
	transient CVar cFaceCam;
	bool facesCam;
	// A monster's standing top, by class (bar.zs StandTop): its Spawn and See frames' tallest top, unscaled; key: the class
	// name, "|f" standing on the floor, "|a" off it.
	transient Map<String, double> standTops;

	private void FindServices()
	{
		svcFound = true;
		svc.Clear();
		svcKind.Clear();
		for (int n = 0; n < SVC_NAMES.Size(); n++)
		{
			let it = ServiceIterator.Find(SVC_NAMES[n]);
			Service s;
			while (s = it.Next())
				if (svc.Find(s) == svc.Size()) { svc.Push(s); svcKind.Push(n); }
		}
	}

	private void CheckChampions()
	{
		champChecked = true;
		String cn = "champion_PersistentInfo";
		champInfo = cn;
		cChIcons = RSQTHP_CvKeep.Find('champion_Icons');
		cChScale = RSQTHP_CvKeep.Find('champion_IconScale');
		cChDormant = RSQTHP_CvKeep.Find('champion_Dormant');
		cChLD = RSQTHP_CvKeep.Find('champion_Legendoom');
		let ldl = RSQTHP_CvKeep.Find("rsqmb_ldl");   // RSQ 2026-12-08: RSQ Miniboss's built-in LegenDoom Lite counts
		ldLoaded = Wads.FindLump("LEGNDLIB") != -1 || Wads.CheckNumForFullName("acs/LEGNDLIB.o") != -1 || (ldl && ldl.GetBool());
		String t1 = "LDLegendaryMonsterToken", t2 = "LDLegendaryMonsterTransformed";
		ldToken = t1; ldTransformed = t2;
	}

	// Does this thing wear a Champions icon now? A champion has its PersistentInfo. In Champions'
	// dormant LegenDoom mode (champion_Legendoom AND champion_Dormant, LegenDoom loaded: its handler's
	// own test) EVERY champion is dormant -- its controller does nothing, icon included, until
	// LegenDoom transforms it -- not only the legendary ones: a champion LegenDoom never picked
	// carries PersistentInfo and never shows an icon (handler.txt: the plain roll hands its controller
	// the same ld_dormant). Before, those bars were lifted over an icon that was not there.
	bool WearsChampIcon(Actor a)
	{
		// ours on: theirs is hidden while our bar shows (ChampIconsTick, C12), so the bar needs no lift
		if (!champIcons || tierIcons || !a.FindInventory(champInfo)) return false;
		bool dormantMode = cChDormant && cChDormant.GetInt() && cChLD && cChLD.GetInt() && ldLoaded;
		if (dormantMode && !(ldTransformed && a.FindInventory(ldTransformed))) return false;
		return true;
	}

	private void CheckCold()
	{
		coldChecked = true;
		String cn = "Z_MyTopHP";
		coldItem = cn;
	}

	// colour scheme -> art set
	// 6 Cyan / Lavender / Orange and 7 Random (the owner, 11-03) draw coldcite's Classic frames through a palette translation
	// per band (bar.zs BuildFrame): no new sprite frames
	static int SetOf(int scheme)
	{
		static const int sets[] = { 0, 1, 2, 2, 3, 4, 0, 0 };
		return sets[clamp(scheme, 0, 7)];
	}

	void ReadSettings()
	{
		if (!cvFound) FindCVars();
		if (!sprFound) FindSprites();
		bool o = cOn ? cOn.GetBool() : true;
		int sc = cScheme ? clamp(cScheme.GetInt(), 0, 7) : 0;
		bool ov = cOver ? cOver.GetBool() : true;
		bool br = cBright ? cBright.GetBool() : false;
		if (o != on || sc != scheme || ov != overheal || br != bright) ver++;
		on = o; scheme = sc; set = SetOf(sc); overheal = ov; bright = br;
		markers = cMark ? cMark.GetBool() : true;
		tierIcons = cTierIcons ? cTierIcons.GetBool() : true;
		aimedOnly = cAim ? cAim.GetBool() : false;
		attn = cAttn ? cAttn.GetBool() : false;
		chunk = cChunk ? cChunk.GetBool() : false;
		bool al = cAlly ? cAlly.GetBool() : false;
		if (al != ally) ver++;
		ally = al;
		nearest = cNear ? cNear.GetBool() : false;
		limit = cLimit ? cLimit.GetBool() : false;
		limitDist = cLimitD ? max(64.0, cLimitD.GetFloat()) : 1536;
		stealth = cStealth ? cStealth.GetBool() : true;
		scale = cScale ? cScale.GetFloat() : 0.3;
		far = cFar ? max(1.0, cFar.GetFloat()) : 2.0;
		offset = cOffset ? cOffset.GetFloat() : 0.1;
		if (!cFaceCam) cFaceCam = RSQTHP_CvKeep.Find('gl_billboard_faces_camera');
		facesCam = cFaceCam && cFaceCam.GetBool();
		if (!champChecked) CheckChampions();
		champIcons = champInfo && cChIcons && cChIcons.GetInt() > 0;
		champIconH = champIcons ? 96.0 * 0.75 * (cChScale ? cChScale.GetFloat() : 0.2) : 0;
	}

	static bool Eligible(Actor a)
	{
		if (!a) return false;
		// a player's own body only: a voodoo doll is a player-class actor whose player's mo is another
		// actor (it takes damage, and passes it on to the player, but is not the player)
		if (a.player) return a.player.mo == a;
		// Brutal Doom's helpers (head hitboxes, boot smearers ...) never get a bar: the shared list (rsqvr/helpers.zs)
		// AN ACTOR ANOTHER MOD ASKED A BAR FOR (RSQVR_Service "bar", AskBar below; 2026-12-24, RSQ Companion's marine, who is a
		// friend and no monster): it carries RSQTHP_BarAsked. Looked for only on what is no monster and carries something:
		// for a barrel or a lamp this is one test more than before.
		if (!a.bIsMonster) return a.Inv != null && a.FindInventory('RSQTHP_BarAsked') != null;
		return !a.bNoInteraction && !a.bNoTeleStomp && !RSQVR_Helpers.IsHelper(a);
	}

	// RSQVR_Service "bar": a bar for an actor that is no monster and no player (want false: no more). The bar is the one
	// every monster gets, by the player's own settings: a friend's has the heart (Markers) and is blue with Ally Colour on.
	int AskBar(Actor a, bool want)
	{
		if (!a || a.player) return 0;
		let m = a.FindInventory('RSQTHP_BarAsked');
		if (!want)
		{
			if (m) { a.RemoveInventory(m); m.Destroy(); }
			return 1;
		}
		if (!m && !a.GiveInventoryType('RSQTHP_BarAsked')) return 0;
		if (mons.Find(a) == mons.Size()) Track(a);
		return 1;
	}

	override void WorldLoaded(WorldEvent e)
	{
		FindCVars();
		FindServices();
		CheckCold();
		CheckChampions();
		ReadSettings();
		// A HUB MAP COME BACK TO: its monsters come back from the hub snapshot, not through
		// WorldThingSpawned, and WorldUnloaded cleared the list when it was left. Walk them once, so
		// the poll sees health that changed without damage (a legendary's overheal) there too.
		// (A saved game keeps the list itself: it is serialised with this handler.)
		if (e.IsReopen) Retrack();
	}

	private void Retrack()
	{
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (a.player || a.health <= 0 || !Eligible(a)) continue;
			Track(a);
		}
		for (int n = 0; n < MAXPLAYERS; n++) if (playeringame[n]) AddPlayer(n);
	}

	override void WorldThingSpawned(WorldEvent e)
	{
		let a = e.Thing;
		if (a && a.GetClassName() == 'champion_Icon') { champIconsSeen.Push(a); return; }   // shown or hidden by ChampIconsTick (C12)
		if (!a || a.player || !Eligible(a)) return;
		Track(a);
		if (!coldChecked) CheckCold();
		if (coldItem) coldPending.Push(a);
	}

	// RAISED (HP8): a monster brought back gets its bar at once, with the raised marker for the rest of its life. In
	// stock Doom only the Arch-Vile revives a monster (A_VileChase -> RaiseActor -> WorldThingRevived; the rig log shows
	// it, HANDOFF.md); a player's resurrect is not a monster's and gets no marker.
	override void WorldThingRevived(WorldEvent e)
	{
		let a = e.Thing;
		if (!Eligible(a)) return;
		if (!a.player && on) { let b = Ensure(a); if (b) b.raised = true; }
		Track(a);
		if (!coldChecked) CheckCold();
		if (coldItem) coldPending.Push(a);
	}

	override void PlayerEntered(PlayerEvent e) { AddPlayer(e.PlayerNumber); }
	override void PlayerRespawned(PlayerEvent e) { AddPlayer(e.PlayerNumber); }
	private void AddPlayer(int n)
	{
		let p = players[n].mo;
		if (!p) return;
		if (mons.Find(p) == mons.Size()) Track(p);
		if (!coldChecked) CheckCold();
		if (coldItem) coldPending.Push(p);
	}

	private void Track(Actor a)
	{
		mons.Push(a);
		monBar.Push(null);
		monPeak.Push(0);
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		let a = e.Thing;
		if (!a || a.health <= 0 || !Eligible(a)) return;
		let b = Ensure(a, false, a.health + max(0, e.Damage));
		if (b && IsFire(e.DamageType)) b.Burned(e.Inflictor);
		// Only What I Fight: a player's hit on it, and its hit on a player (its bar, if it has one)
		if (b && e.DamageSource && e.DamageSource.player) b.hitTic = level.maptime;
		if (attn && a.player && e.DamageSource && !e.DamageSource.player) { let sb = BarFor(e.DamageSource); if (sb) sb.hurtTic = level.maptime; }
		// a player's hit: the flash (HP7) and the chunk it took off (HP1)
		Actor src = e.DamageSource;
		if (!src && e.Inflictor) src = e.Inflictor.target;
		if (b && src && src != a && src.player && src.player.mo == src) b.PlayerHit(a.health + max(0, e.Damage));
	}

	static bool IsFire(Name dt)
	{
		return dt == 'Fire' || dt == 'Flames' || dt == 'Flame' || dt == 'Burn' || dt == 'HumanBBQ';
	}

	// the interval at which this fire source lands again, parsed from its code; 0: not known (bar.zs measures it)
	static int FireEvery(Actor inflictor)
	{
		if (!inflictor) return 0;
		Name n = inflictor.GetClassName();
		if (n == 'FlamethrowerBurningStuff') return BURN_GROUND;
		if (n == 'RSQGN_FireField') return BURN_FIELD;
		String cn = n;
		if (cn.Left(22) ~== "FlamethrowerProjectile") return BURN_STREAM;
		return 0;
	}

	// BAR PARTS REUSED (owner's answer 2026-12-23 00:49 EST; codereads/VisualRewards.md step 4; switch rsqthp_part_pool, on).
	// A hurt monster's bar is up to nine small parts, each born when wanted and removed when not. With the switch on a
	// part no longer wanted is hidden and kept here, and the next bar that wants one takes it and sets it as a new one
	// stands: every field a bar ever sets on a part (bar.zs: picture, frame, brightness, style and alpha, size, offset,
	// place, hidden). The parts are the same objects drawn the same way, so nothing looks different. A part's own tick
	// does nothing, so parts are also taken off the engine's list (stat 23), here in the handler's tick, never in a bar's.
	// The kept parts are in the map and so in the save, and so is this list.
	const STAT_PART = 23;        // below STAT_FIRST_THINKING (32): never ticked by the engine
	const PART_KEEP = 256;       // more spare parts than this are removed as before
	Array<RSQTHP_Part> partPool;
	transient Array<RSQTHP_Part> partNew;
	transient CVar cvPartPool;
	bool PartPoolOn() { if (!cvPartPool) cvPartPool = RSQTHP_CvKeep.Find('rsqthp_part_pool'); return cvPartPool && cvPartPool.GetBool(); }
	RSQTHP_Part PartGet(Vector3 at)
	{
		bool reuse = PartPoolOn();
		RSQTHP_Part p = null;
		while (reuse && partPool.Size() && !p) { p = partPool[partPool.Size() - 1]; partPool.Pop(); }
		if (p)
		{
			p.bInvisible = false; p.bBright = false; p.Scale = (1, 1); p.SpriteOffset = (0, 0);
			p.A_SetRenderStyle(1.0, STYLE_Normal);
			p.SetOrigin(at, false); p.Prev = at;
			p.sprite = p.SpawnState.sprite; p.frame = p.SpawnState.Frame;
			return p;
		}
		p = RSQTHP_Part(Actor.Spawn("RSQTHP_Part", at, NO_REPLACE));
		if (p && reuse) partNew.Push(p);
		return p;
	}
	void PartFree(RSQTHP_Part p)
	{
		if (!p) return;
		if (!PartPoolOn() || partPool.Size() >= PART_KEEP) { p.Destroy(); return; }
		p.bInvisible = true;
		partPool.Push(p);
	}
	private void PartTick()
	{
		for (int i = 0; i < partNew.Size(); i++) if (partNew[i] && !partNew[i].bDestroyed) partNew[i].ChangeStatNum(STAT_PART);
		partNew.Clear();
	}

	override void WorldTick()
	{
		if (partNew.Size()) PartTick();
		ReadSettings();
		if (champIconsSeen.Size()) ChampIconsTick();
		if (!svcFound) FindServices();
		if (!coldChecked) CheckCold();

		// coldcite's items, the tic after they were given (only while ours are on: with ours off, his show)
		if (coldItem && on)
		{
			for (int i = 0; i < coldPending.Size(); i++)
				if (coldPending[i]) coldPending[i].TakeInventory(coldItem, 0x7FFFFFFF);
		}
		coldPending.Clear();

		if (!on) return;

		aim[0] = null; aim[1] = null;
		if (aimedOnly || attn) TraceAims();
		if (nearest) { if ((level.maptime & 3) == 0) CullFar(); }
		else if (anyCulled) { anyCulled = false; for (int i = 0; i < bars.Size(); i++) if (bars[i]) bars[i].culled = false; }

		// the poll: 1/16 of the list a tic
		while (monBar.Size() < mons.Size()) monBar.Push(null);
		while (monPeak.Size() < mons.Size()) monPeak.Push(0);
		int n = mons.Size();
		if (n == 0) return;
		int k = (n + 15) / 16;
		for (int i = 0; i < k && mons.Size() > 0; i++)
		{
			if (pollAt >= mons.Size()) pollAt = 0;
			let a = mons[pollAt];
			if (!a || a.health <= 0)
			{
				mons.Delete(pollAt);   // dead: a revive puts it back (WorldThingRevived)
				monBar.Delete(pollAt);
				monPeak.Delete(pollAt);
				continue;
			}
			let b = monBar[pollAt];
			if (!b || b.who != a)
			{
				int full = a.SpawnHealth();
				if (ldToken && LDCandidate(a)) { monPeak[pollAt] = max(monPeak[pollAt], a.health); full = max(full, monPeak[pollAt]); }
				if (a.health != full) monBar[pollAt] = Ensure(a, false, monPeak[pollAt]);
			}
			pollAt++;
		}
	}

	// NEAREST 24 (HP3): every 4th tic, the bars beyond the 24 nearest the viewer are marked culled (the bar hides
	// itself, and fades in again when it is back among the 24).
	private void CullFar()
	{
		let cam = players[consoleplayer].camera;
		if (!cam) return;
		Array<double> d;
		for (int i = 0; i < bars.Size(); i++)
			d.Push(bars[i] ? (bars[i].Pos - cam.Pos).Length() : 1e12);
		double cut = 1e12;
		if (bars.Size() > NEAR_N)
		{
			Array<double> s;
			s.Copy(d);
			for (int i = 1; i < s.Size(); i++)    // insertion sort: a few dozen bars
			{
				double v = s[i]; int j = i - 1;
				while (j >= 0 && s[j] > v) { s[j + 1] = s[j]; j--; }
				s[j + 1] = v;
			}
			cut = s[NEAR_N - 1];
		}
		int kept = 0;
		for (int i = 0; i < bars.Size(); i++)
		{
			if (!bars[i]) continue;
			bool c = d[i] > cut || (d[i] == cut && kept >= NEAR_N);
			if (!c) kept++;
			bars[i].culled = c;
		}
		anyCulled = true;
	}

	// AIMED ONLY: what each hand's gun points at. A hitscan from the hand along its aim, as a VR shot goes
	// (OverrideAttackPosDir), absolute coordinates; outside VR, the view, main hand only.
	private void TraceAims()
	{
		let p = players[consoleplayer];
		let pmo = p.mo;
		if (!pmo || pmo.health <= 0) return;
		for (int hd = 0; hd < 2; hd++)
		{
			Weapon w = hd == 0 ? p.ReadyWeapon : p.OffhandWeapon;
			if (!w) continue;
			FLineTraceData t;
			bool hit;
			if (pmo.OverrideAttackPosDir)
			{
				Vector3 at = RSQVR_HandSync.Fix(pmo, hd == 0 ? pmo.AttackPos : pmo.OffhandPos, hd);	// 2026-12-12 code read: HandSync
				double yaw = (hd == 0 ? pmo.AttackAngle : pmo.OffhandAngle) + 90;
				double pit = hd == 0 ? pmo.AttackPitch : pmo.OffhandPitch;     // positive up
				hit = pmo.LineTrace(yaw, AIM_RANGE, -pit, TRF_ABSPOSITION, at.z, at.x, at.y, t);
			}
			else
			{
				if (hd == 1) continue;
				hit = pmo.LineTrace(pmo.angle, AIM_RANGE, pmo.pitch, 0, p.viewz - pmo.Pos.z, 0, 0, t);
			}
			if (!hit || t.HitType != FLineTraceData.TRACE_HitActor) continue;
			let a = t.HitActor;
			if (!a || a == pmo || a.health <= 0 || !Eligible(a)) continue;
			aim[hd] = a;
			Ensure(a, true);
		}
	}

	// barWho in step with bars (its note): rebuilt, nulls dropped, only when the sizes differ
	void SyncBarWho()
	{
		if (barWho.Size() == bars.Size()) return;
		for (int i = bars.Size() - 1; i >= 0; i--) if (!bars[i]) bars.Delete(i);
		barWho.Clear();
		for (int i = 0; i < bars.Size(); i++) barWho.Push(bars[i].who);
	}
	// this monster's bar, or null (barWho's note)
	RSQTHP_Bar BarFor(Actor a)
	{
		if (!a) return null;
		SyncBarWho();
		int i = barWho.Find(a);
		if (i >= barWho.Size()) return null;
		let b = bars[i];
		return (b && b.who == a) ? b : null;
	}
	// a bar going away (bar.zs OnDestroy): out of bars and barWho
	void BarGone(RSQTHP_Bar b)
	{
		int i = bars.Find(b);
		if (i >= bars.Size()) return;
		bars.Delete(i);
		if (i < barWho.Size()) barWho.Delete(i);
	}

	// a bar for this thing, if it has none (aimed: the aim is on it this tic; peak: the most health it is known
	// to have had, which a LegenDoom candidate's bar is drawn against)
	RSQTHP_Bar Ensure(Actor a, bool aimed = false, int peak = 0)
	{
		if (!on) return null;
		let have = BarFor(a);
		if (have) { if (aimed) have.aimTic = level.maptime; have.peak = max(have.peak, peak); return have; }
		let b = RSQTHP_Bar(Actor.Spawn("RSQTHP_Bar", a.Pos, NO_REPLACE));
		if (!b) return null;
		b.who = a;
		b.h = self;
		b.aimTic = aimed ? level.maptime : -AIM_LINGER - 1;
		b.hitTic = -ATTN_TICS - 1; b.hurtTic = -ATTN_TICS - 1;
		b.peak = max(peak, a.health);
		b.aimMade = aimed && a.health >= FullOf(a, b.peak);
		b.markPhase = spawnedBars & 3;
		b.champ = WearsChampIcon(a);
		b.Update();
		SyncBarWho();
		bars.Push(b);
		barWho.Push(a);
		spawnedBars++;
		return b;
	}

	// MARKS TOLD, NOT ASKED (owner's answer 2026-12-23 00:50 EST; codereads/VisualRewards.md step 5). Every bar asked every
	// marker service its questions every fourth tic, though hardly any monster is ever locked, gripped or stunned. A mod
	// can now TELL instead (RSQVR_Service "told.mark": its own service's class name, the mark bits, the monster): every
	// tic the mark holds, and a bare hello (no monster) at least every 35 tics. A service that has been heard from in the
	// last 70 tics is not asked; its marks are what it told this tic or the last. One that never tells (an older pack)
	// is asked as before, and so is every one for the first moments after a load (nothing here is saved).
	transient Array<Actor> tmV;
	transient Array<int> tmBits, tmTic;      // tmTic: the tic the mark ends
	transient Array<Name> tlName;
	transient Array<int> tlTic;
	// until: the tic the mark ends (it shows while the map's clock is under it); 0: this tic and the next
	int MarkTold(Name teller, int bits, Actor mo, int endTic = 0)
	{
		int now = level.maptime;
		if (endTic <= 0) endTic = now + 2;
		int k = tlName.Find(teller);
		if (k == tlName.Size()) { tlName.Push(teller); tlTic.Push(now); } else tlTic[k] = now;
		if (!mo || bits == 0) return 1;
		for (int i = 0; i < tmV.Size(); i++) if (tmV[i] == mo && tmBits[i] == bits) { tmTic[i] = endTic; return 1; }
		for (int i = tmV.Size() - 1; i >= 0; i--) if (!tmV[i] || now >= tmTic[i]) { tmV.Delete(i); tmBits.Delete(i); tmTic.Delete(i); }
		tmV.Push(mo); tmBits.Push(bits); tmTic.Push(endTic);
		return 1;
	}
	private bool MarkTells(Service s)
	{
		if (tlName.Size() == 0) return false;
		int k = tlName.Find(s.GetClassName());
		return k < tlName.Size() && level.maptime - tlTic[k] <= 70;
	}

	// what the series' mods say about this monster (bit mask: 1 hooked, 2 stunned, 4 locked, 8 gripped, 16 whipped)
	int MarkersOf(Actor a)
	{
		if (!svcFound) FindServices();
		int bits = 0;
		int now = level.maptime;
		for (int i = 0; i < tmV.Size(); i++) if (tmV[i] == a && now < tmTic[i]) bits |= tmBits[i];
		for (int i = 0; i < svc.Size(); i++)
		{
			let s = svc[i];
			if (!s) continue;
			if (MarkTells(s)) continue;
			switch (svcKind[i])
			{
			case SV_SHIELD:
				if (s.GetInt("locked", "", 0, 0, a) == 1) bits |= 4;
				break;
			case SV_SABER:
				if (s.GetInt("gripped", "", 0, 0, a) == 1) bits |= 8;
				break;
			default:
				if (s.GetInt("whipped", "", 0, 0, a) == 1) bits |= 16;
				if (s.GetInt("hooked", "whipped", 0, 0, a) == 1) bits |= 1;
				if (s.GetInt("stunned", "", 0, 0, a) == 1) bits |= 2;
				if (s.GetInt("locked", "", 0, 0, a) == 1) bits |= 4;
				if (s.GetInt("gripped", "", 0, 0, a) == 1) bits |= 8;
				break;
			}
		}
		return bits;
	}

	bool HasServices() { if (!svcFound) FindServices(); return svc.Size() > 0; }

	// RSQ_MINIBOSS (#16, 2026-11-01): is this the set piece's miniboss (1) or one of its thralls (2)? Asked through
	// RSQ_Miniboss's own service by name (RSQMB_Service "miniboss" / "thrall", objectArg the monster: 1 for a living
	// miniboss / a thrall bound to a living one), so nothing links and without RSQ_Miniboss there is no answer.
	// 11-05: with LegenDoom's legendary gem and the Bossfight's tier pips. Answers the RSYI frame + 1 (0 nothing):
	//   1 crown, 2 link, 3 gem, 4 crown + gem, 5 link + gem, 6..9 crown + 1..4 pips, 10..13 crown + 1..4 pips + gem.
	// Tier (RSQMB_Service "tier", 0..4, -1 when not a Bossfight's or an older RSQ_Miniboss) = pips, one per tier (owner
	// 11-05): tier 0 the bare crown, tier 4 four pips; -1 the crown alone.
	// RSQ SlowMo's DOWN v2 (11-06): this monster carries a DOWN mark (RSQSM_Service "down.mark", by name; false without SlowMo)
	transient bool smFound;
	transient Service smSvc;
	bool DownMarked(Actor a)
	{
		if (!a) return false;
		if (!smFound)
		{
			smFound = true;
			let it = RSQTHP_Lookup.Find("RSQSM_Service");
			Service s;
			while (s = it.Next()) if (s.GetClassName() == 'RSQSM_Service') { smSvc = s; break; }
		}
		return smSvc && smSvc.GetInt("down.mark", "", 0, 0, a) == 1;
	}

	transient bool mbFound;
	transient Service mbSvc;
	int BossMarkOf(Actor a)
	{
		if (!a) return 0;
		if (!mbFound) { mbFound = true; let it = RSQTHP_Lookup.Find("RSQMB_Service"); mbSvc = it.Next(); }
		if (!champChecked) CheckChampions();
		bool gem = ldTransformed && a.FindInventory(ldTransformed);
		int mid = 0;
		if (mbSvc)
		{
			if (mbSvc.GetInt("miniboss", "", 0, 0, a) == 1) mid = 1;
			else if (mbSvc.GetInt("thrall", "", 0, 0, a) == 1) mid = 2;
		}
		if (mid == 1)
		{
			int t = mbSvc.GetInt("tier", "", 0, 0, a);
			int pips = clamp(t, 0, 4);
			if (pips) return (gem ? 9 : 5) + pips;
			return gem ? 4 : 1;
		}
		if (mid == 2) return gem ? 5 : 2;
		return gem ? 3 : 0;
	}

	override void WorldUnloaded(WorldEvent e)
	{
		// bars of players travel with them otherwise; a fresh level starts clean
		// (backwards: each bar takes itself out of bars as it goes, OnDestroy)
		for (int i = bars.Size() - 1; i >= 0; i--) if (i < bars.Size() && bars[i]) bars[i].Destroy();
		bars.Clear();
		barWho.Clear();
		mons.Clear();
		monBar.Clear();
		monPeak.Clear();
		coldPending.Clear();
	}
}

// the Champion type a monster carries, read off Champions' own icons (handler.zs ChampIconsTick): -1 none
// carried by an actor another mod asked a bar for (RSQTHP_Handler.Eligible, AskBar)
class RSQTHP_BarAsked : Inventory
{
	Default { +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE +INVENTORY.QUIET Inventory.MaxAmount 1; }
}

class RSQTHP_ChampKind : Inventory
{
	int first, second;
	Default { +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE +INVENTORY.QUIET Inventory.MaxAmount 1; }
	override void BeginPlay() { Super.BeginPlay(); first = -1; second = -1; }
}
