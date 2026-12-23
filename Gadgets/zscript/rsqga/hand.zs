// RSQ Gadgets -- THE HANDLING, for both hands at once.
//   PUT IT DOWN     hold the trigger: a faint ghost of it stands on the floor where the hand points, green where there is room, red where there is not.
//                   Let go and it is there.
//   THROW IT        any of them but the two remotes (owner 2026-12-23: "Point to place, swing to throw"; it was the mine, the decoy and the ball): swing and let go.
//                   The hand's own motion throws it (throw.zs, the series' ONE STANDARD THROW).
//   WORK IT         a decoy or a pad that is out: the trigger works it (decoy off and on, you to the pad), alt fire calls it back into your pockets.
//   THE SECOND PAD  one pad out and one in your pockets: a short pull (under TAP_TICS tics) takes you to the pad, a long pull or a swing puts the other out.
//   A SENTRY HEAD   touch it to a standing sentry, or pull the trigger near one.
//   THE BALL        put a hand to it as it comes back.
//
// NETPLAY, THE SERIES' WAY (Grenade's hand.zs): the hands are read on the console player's machine only, and what they decide travels as network events;
// everything that follows runs from those on every machine alike.
class RSQGA_Handler : EventHandler
{
	const REACH = 250.0;			// how far off you can put a thing down (some 7 m)
	const TOUCH = 26.0;				// a head this near the sentry's goes on (0.75 m, centre to centre)
	const NEARBY = 120.0;			// ... and this near with the trigger
	const START_EACH = 3;			// Start With Three of Each
	const TAP_TICS = 9;				// a pull shorter than this many tics is a tap (the teleporter with its second pad still in your pockets)

	// ---- the playsim's
	Vector3 evAt[MAXPLAYERS], evVel[MAXPLAYERS];
	bool rescue[MAXPLAYERS];		// the red remote goes off this tic
	Vector3 startAt[MAXPLAYERS];	// where each came into the map
	Array<Actor> gated;				// what the player's own shots go through (Watch)
	Array<RSQGA_Burn> burns;
	Array<RSQGA_SwarmOut> swarms;		// the balls that have opened (swarm.zs): whose mites a shock may charge
	Array<RSQGA_Casing> shells;		// the shells lying about, oldest first (sentry.zs RSQGA_Casing)
	RSQGA_Gate gateA, gateB;
	int serials;

	static RSQGA_Handler Get() { return RSQGA_Handler(RSQGA_CvKeep.Handler("RSQGA_Handler")); }
	static clearscope bool Friend(Actor a) { return a && (a.player || a.bFRIENDLY || a is "RSQGA_SentryOut"); }
	static bool Flag(Name n) { let c = RSQGA_CvKeep.Find(n); return c && c.GetBool(); }
	// FRIENDLY FIRE (owner 2026-12-23: "enable friendly fire, problem solved."; how far: "Sentry and marine only"). A player's own shot hits and hurts
	// his sentry and his marine; his shots still pass his shield's wall. A blow that one of our own things struck in his name (the sentry's bullet, the
	// mine's blast, a mite, the burning, the marine's round, the missile) is not "his own shot": those spare friends as before.
	static clearscope bool Ours(Actor a) { return a && (a is "RSQGA_Out" || a is "RSQGA_Boom" || a is "RSQGA_Mite" || a is "RSQGA_Burn" || a is "RSQGA_Companion" || a is "RSQGA_Rocket" || a is "RSQGA_ShieldPost"); }
	// A SHOT ASKED OF TRUE BULLETS' ONE HOME, RSQ Ballistics (its service "truebullet", by name, nothing linked): true, a round is on its way and
	// the hit is that mod's to make; false, there is no such mod or its True Bullets is Off, and the asker makes the hit himself.
	static bool TrueBullet(Actor by, Actor owner, Vector3 at, double yaw, double pit, int dmg)
	{
		if (!by || !owner) return false;
		let it = RSQGA_Lookup.Find("RSQBL_Service");
		Service sv = null;
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSQBL_Service') { sv = s; break; }
		if (!sv) return false;
		let card = Actor.Spawn("RSQGA_ShotCard", at, NO_REPLACE);
		if (!card) return false;
		card.angle = yaw; card.pitch = pit; card.target = owner; card.master = by;
		bool went = sv.GetInt("truebullet", "Bullet", dmg, 2400.0, card) > 0;
		card.Destroy();
		return went;
	}
	// MITES CARRY THE SHOCK: every mite within CHARGE_NEAR of the arc from a to b is charged for CHARGE_TICS (both Claude's numbers)
	const CHARGE_NEAR = 48.0;
	const CHARGE_TICS = 105;
	static void Charge(Vector3 a, Vector3 b)
	{
		let h = Get();
		if (!h || h.swarms.Size() == 0) return;
		Vector3 ab = level.Vec3Diff(a, b);
		double l2 = ab dot ab;
		for (int i = h.swarms.Size() - 1; i >= 0; i--)
		{
			let sw = h.swarms[i];
			if (!sw || sw.bDestroyed || sw.phase > RSQGA_SwarmOut.PH_HOME) { h.swarms.Delete(i); continue; }
			for (int j = 0; j < sw.brood.Size(); j++)
			{
				let m = sw.brood[j];
				if (!m || m.bDestroyed) continue;
				Vector3 am = level.Vec3Diff(a, m.pos);
				double t = 0;
				if (l2 > 0.01) t = clamp((am dot ab) / l2, 0.0, 1.0);
				if ((am - ab * t).Length() < CHARGE_NEAR) m.chargedTill = level.maptime + CHARGE_TICS;
			}
		}
	}
	static clearscope bool OwnShot(Actor inflictor, Actor source) { return source && source.player && !Ours(inflictor); }

	static bool Toast(Actor who, String text)
	{
		if (!who) return false;
		let it = RSQGA_Lookup.Find("RSQVR_Service");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSQVR_Service') return s.GetInt("toast", "info|" .. text, 0, 0, who) > 0;
		return false;
	}

	// ---- THE GATE ----------------------------------------------------------------------------------------------------------------------------------
	// 2026-12-23, FRIENDLY FIRE: the gate is the SHIELD'S POSTS' alone now. The sentry and the marine are in the list still (it is also the list of
	// sentries a head can go on: SentryNo, HeadOn), but they are SHOOTABLE all the time: a player's bullet meets them like anybody's.
	// The shield's posts must stop a monster's bullet and let yours by, and a hitscan asks no script what it may hit: only SHOOTABLE.
	// But the engine moves in turns: the players think and fire first, then every thinker. So these are SHOOTABLE only while the thinkers run: one thinker
	// at the head of the list switches it on, one at the end switches it off, and a player's trigger never meets it on. (Missiles do ask: CanCollideWith.)
	static void Watch(Actor a)
	{
		let h = Get();
		if (!h || !a) return;
		h.gated.Push(a);
		let s = RSQGA_SentryOut(a);
		if (s) s.serial = ++h.serials;
		if (!h.gateA) { h.gateA = new("RSQGA_Gate"); h.gateA.opens = true; h.gateA.ChangeStatNum(Thinker.STAT_USER); }
		if (!h.gateB) { h.gateB = new("RSQGA_Gate"); h.gateB.ChangeStatNum(126); }
	}
	void SetGate(bool on)
	{
		gateNow = on; gateHeld = false;
		for (int i = gated.Size() - 1; i >= 0; i--)
		{
			let a = gated[i];
			if (!a || a.bDestroyed || a.health <= 0) { gated.Delete(i); continue; }
			if (a is "RSQGA_ShieldPost") a.bShootable = on;
			else a.bShootable = true;		// (a sentry or a marine out of an older save, left switched off by the gate as it was)
		}
		// nothing of anyone's stands any more: the two keepers go, and Watch makes them again with the next thing (2026-12-23: they ran to the map's end)
		if (gated.Size() == 0)
		{
			if (gateA) gateA.Destroy();
			if (gateB) gateB.Destroy();
			gateA = null; gateB = null;
		}
	}
	// A HITSCAN FIRED WHILE THE THINKERS RUN THAT IS THE PLAYER'S ALL THE SAME (2026-12-23): a True Bullets round delivers its hit from where it has
	// flown to, a ricochet is fired for him by a helper, a friend shoots. The engine says who is about to fire before every hitscan and again after
	// (src/playsim/p_map.cpp:4718, :5106): for a player, a friend, or a helper that touches nothing and whose owner is one, the posts are off for
	// that one trace. (Without this a flying round of his stopped at his own shield's wall: it lands in the thinkers' turn, when the posts are on.)
	bool gateNow, gateHeld;
	override bool WorldHitscanPreFired(WorldEvent e)
	{
		if (gated.Size() == 0 || !gateNow) return false;
		Actor t = e.Thing;
		if (!t) return false;
		bool his = t.player || t.bFRIENDLY || t is "RSQGA_SentryOut";
		if (!his && t.bNoInteraction && !t.bIsMonster && t.target && (t.target.player || t.target.bFRIENDLY)) his = true;
		if (!his) return false;
		Posts(false);
		gateHeld = true;
		return false;
	}
	override void WorldHitscanFired(WorldEvent e) { if (gateHeld) { gateHeld = false; if (gateNow) Posts(true); } }
	void Posts(bool on) { for (int i = 0; i < gated.Size(); i++) { let a = gated[i]; if (a && a is "RSQGA_ShieldPost") a.bShootable = on; } }
	// the sentry's own shot, fired while the thinkers run
	static void Open(bool on) { let h = Get(); if (h) h.SetGate(on); }

	// ---- pockets -----------------------------------------------------------------------------------------------------------------------------------
	// one of these into a player's pockets; false when they are full. from: the thing in the world it was
	static bool Give(PlayerPawn pmo, class<RSQGA_Tool> c, int had = 0, Actor from = null)
	{
		if (!pmo || !c) return false;
		let w = RSQGA_Tool(pmo.FindInventory(c));
		if (w)
		{
			if (from) w.Back(from);
			if (!w.Gain()) return false;
		}
		else
		{
			pmo.GiveInventory(c, 1);
			w = RSQGA_Tool(pmo.FindInventory(c));
			if (!w) return false;
		}
		if (had > 0) w.keep = had;
		return true;
	}

	static RSQGA_Tool InHand(PlayerInfo p, int h)
	{
		if (!p) return null;
		if (h == 1) return RSQGA_Tool(p.OffhandWeapon);
		return (p.PendingWeapon == WP_NOCHANGE || p.PendingWeapon == p.ReadyWeapon) ? RSQGA_Tool(p.ReadyWeapon) : null;
	}

	// the last one gone and nothing of it out: the tool leaves your pockets and the hand gets something else (Grenade's Empty)
	void Tidy(PlayerPawn pmo, RSQGA_Tool w)
	{
		if (!w || w.Count() > 0 || w.StillOut()) return;
		let p = pmo.player;
		if (p && p.OffhandWeapon == w) { p.SetPsprite(PSP_OFFHANDWEAPON, null); p.OffhandWeapon = null; w.bOffhandWeapon = false; }
		w.Destroy();
	}

	// ---- the world --------------------------------------------------------------------------------------------------------------------------------
	override void PlayerEntered(PlayerEvent e)
	{
		int n = e.PlayerNumber;
		if (n < 0 || n >= MAXPLAYERS || !players[n].mo) return;
		startAt[n] = players[n].mo.pos;
		Equip(n);
	}
	override void PlayerRespawned(PlayerEvent e) { Equip(e.PlayerNumber); }

	static const String STARTERS[] = { "RSQGA_SentryGun", "RSQGA_HeadMissile", "RSQGA_HeadFlame", "RSQGA_HeadShock", "RSQGA_Decoy", "RSQGA_Shield", "RSQGA_Teleporter", "RSQGA_Emergency", "RSQGA_Mine", "RSQGA_Swarmers", "RSQGA_Beacon" };
	// an arcade route (RSQ Arcade Systems, asked by name): its break room sells the gadgets, so nothing is given there (2026-12-23)
	static bool OnRoute()
	{
		let it = RSQGA_Lookup.Find("RSQAS_RouteService");
		Service s = it ? it.Next() : null;
		return s && s.GetInt("route") == 1;
	}
	void Equip(int n)
	{
		if (n < 0 || n >= MAXPLAYERS || !playeringame[n] || !players[n].mo || !Flag("rsqga_start") || OnRoute()) return;
		for (int i = 0; i < STARTERS.Size(); i++)
		{
			// up to START_EACH of it (owner 2026-12-23: "just start us with 3 of them each"); a tool that is carried singly gives one and says no more
			class<RSQGA_Tool> c = STARTERS[i];
			if (!c) continue;
			for (int k = 0; k < START_EACH; k++)
			{
				let w = RSQGA_Tool(players[n].mo.FindInventory(c));
				if (w && w.Count() >= START_EACH) break;
				if (!Give(players[n].mo, c)) break;
			}
		}
	}

	override void WorldTick()
	{
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n] || !players[n].mo) continue;
			if (rescue[n]) { rescue[n] = false; Fetch(players[n].mo, n); }
			if (level.maptime % 35 == n) Sweep(players[n].mo);
		}
		if (playeringame[consoleplayer] && players[consoleplayer].mo) Local(players[consoleplayer].mo);
	}
	// once a second: a tool with nothing left (a decoy that ran out) goes
	void Sweep(PlayerPawn pmo)
	{
		Inventory next = null;
		for (Inventory i = pmo.Inv; i; i = next) { next = i.Inv; let w = RSQGA_Tool(i); if (w) Tidy(pmo, w); }
	}

	// THE RED REMOTE. To the pad if one stands and is clear, else to where you came in; a quarter of your health, and the remote is spent
	void Fetch(PlayerPawn pmo, int n)
	{
		let w = RSQGA_Emergency(pmo.FindInventory("RSQGA_Emergency"));
		if (!w || w.Count() <= 0 || pmo.health <= 0) return;
		bool gone = false;
		let t = RSQGA_Tool(pmo.FindInventory("RSQGA_Teleporter"));
		RSQGA_PadOut pd = null;
		if (t && t.StillOut()) pd = RSQGA_PadOut(t.outThing);
		if (pd && !pd.flying && RSQGA_PadOut.Clear(pd.pos, pmo, pmo.height, pd.ceilingz)) { gone = RSQGA_PadOut.Move(pmo, pd.pos); if (gone) pd.Arrived(pmo); }
		// a friend standing at the start: a step to the side of it
		for (int i = 0; i < 5 && !gone; i++)
		{
			Vector3 at = startAt[n];
			if (i > 0) at += (cos(i * 90) * 48, sin(i * 90) * 48, 0);
			if (i > 0 && !level.IsPointInLevel(at)) continue;
			if (RSQGA_PadOut.Clear(at, pmo, pmo.height, at.z + pmo.height)) gone = RSQGA_PadOut.Move(pmo, at);
		}
		if (pmo.health < 25) pmo.GiveBody(25 - pmo.health, 100);
		Toast(pmo, "SAVED");
		w.Spend();
		w.LetGo();
		Tidy(pmo, w);
	}

	// ---- the events -------------------------------------------------------------------------------------------------------------------------------
	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.IsManual || e.Name.IndexOf("rsqga_") != 0) return;		// (asked of every mod's every event: no piece of the name is cut out for it)
		int n = e.Player;
		if (n < 0 || n >= MAXPLAYERS || !playeringame[n]) return;
		let pmo = players[n].mo;
		if (!pmo || pmo.health <= 0) return;
		if (e.Name == "rsqga_at") { evAt[n] = (e.Args[0], e.Args[1], e.Args[2]) / 8.0; return; }
		if (e.Name == "rsqga_v") { evVel[n] = (e.Args[0], e.Args[1], e.Args[2]) / 100.0; return; }
		let w = InHand(players[n], e.Args[0]);
		if (!w) return;
		if (e.Name == "rsqga_set") Put(pmo, w, n, e.Args[0], e.Args[1] / 100.0, false);
		else if (e.Name == "rsqga_throw") Put(pmo, w, n, e.Args[0], 0, true);
		else if (e.Name == "rsqga_act") { if (w.Acts()) w.Act(pmo); }
		else if (e.Name == "rsqga_back") { let o = w.StillOut() ? RSQGA_Out(w.outThing) : null; let ball = RSQGA_SwarmOut(o); if (ball && ball.phase == RSQGA_SwarmOut.PH_OPEN) ball.Go(RSQGA_SwarmOut.PH_HOME); else if (o && o.Take(pmo)) RSQGA_Buzzer.Start(pmo, e.Args[0], 0.4, 4); }
		else if (e.Name == "rsqga_head") Snap(pmo, w, e.Args[0], e.Args[1]);
	}

	// down on the floor, or out of the hand
	void Put(PlayerPawn pmo, RSQGA_Tool w, int n, int h, double yaw, bool thrown)
	{
		let c = w.OutClass();
		let ball = RSQGA_Swarmers(w);
		if (!c || w.Count() <= 0 || !w.MayPut() || (ball && !ball.Charged())) return;
		Vector3 at = evAt[n];
		Vector3 mid = pmo.pos + (0, 0, pmo.height * 0.6);
		if (thrown)
		{
			// a hand is never further than an arm, and a hand through a wall lets go this side of it (Grenade's Throw)
			if ((at - mid).Length() > 96) at = mid;
			Vector3 dv = at - mid;
			double dl = dv.Length();
			FLineTraceData tr;
			if (dl > 0.5 && RSQGA_Geo.Trace(pmo, mid, VectorAngle(dv.x, dv.y), -atan2(dv.z, dv.xy.Length()), dl, TRF_THRUACTORS, tr) && tr.Distance < dl) at = mid + dv / dl * max(0, tr.Distance - 5);
		}
		else if ((at - pmo.pos).Length() > REACH + 120) return;
		let a = RSQGA_Out(Actor.Spawn(c, at, ALLOW_REPLACE));
		if (!a) return;
		if (!thrown && !a.TestMobjLocation())
		{
			a.Destroy();
			pmo.A_StartSound("rsqga/no", CHAN_AUTO, CHANF_OVERLAP, 0.8);
			return;
		}
		int had = w.keep;
		// A HEAD ON A BARE FLOOR: on the tripod of a sentry you carry (its gun head comes to your pockets), or on one of its own
		let s = RSQGA_SentryOut(a);
		if (s && w.HeadKind() >= 0)
		{
			s.kind = w.HeadKind();
			let g = RSQGA_Tool(pmo.FindInventory("RSQGA_SentryGun"));
			if (g && g.Count() > 0)
			{
				// the tripod is the carried sentry's: it keeps the health that sentry had (it came back whole), and the head it wore comes to your
				// pockets, or lies at your feet when they are full of that head (it was lost)
				int kept = g.keep % RSQGA_SentryOut.KILL_UNIT;
				class<RSQGA_Tool> hc = RSQGA_Head.Of(clamp(kept / RSQGA_SentryOut.HEALTHY, 0, 3));
				had = kept % RSQGA_SentryOut.HEALTHY + (g.keep / RSQGA_SentryOut.KILL_UNIT) * RSQGA_SentryOut.KILL_UNIT;		// its health and its kills
				g.Spend();
				if (!Give(pmo, hc)) Actor.Spawn(hc, pmo.pos, ALLOW_REPLACE);
				g.keep = 0;
			}
			else s.loaner = true;
		}
		if (thrown) { a.Fling(pmo, had, evVel[n]); pmo.A_StartSound("rsqga/toss", CHAN_WEAPON, CHANF_OVERLAP, 0.7); }
		else { a.angle = yaw; a.Set(pmo, had); }
		w.keep = 0;
		w.Spend();
		if (w is "RSQGA_Decoy" || w is "RSQGA_Teleporter" || ball) w.PutOut(a);
		RSQGA_Buzzer.Start(pmo, h, 0.5, 5);
		Tidy(pmo, w);
		if (s) { let g = RSQGA_Tool(pmo.FindInventory("RSQGA_SentryGun")); if (g) Tidy(pmo, g); }
	}

	RSQGA_SentryOut SentryNo(int serial)
	{
		for (int i = 0; i < gated.Size(); i++) { let s = RSQGA_SentryOut(gated[i]); if (s && s.serial == serial) return s; }
		return null;
	}
	// a head onto a standing sentry; what was on it comes back, into the same hand when it is the gun hand
	void Snap(PlayerPawn pmo, RSQGA_Tool w, int h, int serial)
	{
		let s = SentryNo(serial);
		int k = w.HeadKind();
		if (!s || k < 0 || k == s.kind || w.Count() <= 0 || !s.Standing() || pmo.Distance2D(s) > NEARBY + 100) return;
		class<RSQGA_Tool> back = RSQGA_Head.Of(s.kind);
		if (!Give(pmo, back)) { pmo.A_StartSound("rsqga/no", CHAN_AUTO, CHANF_OVERLAP, 0.8); return; }
		s.Swap(k);
		w.Spend();
		RSQGA_Buzzer.Start(pmo, h, 0.9, 7);
		bool spent = w.Count() <= 0;
		Tidy(pmo, w);
		let b = RSQGA_Tool(pmo.FindInventory(back));
		if (spent && h == 0 && b && pmo.player.OffhandWeapon != b) pmo.player.PendingWeapon = b;
	}

	// ---- the console player's hands (local) -----------------------------------------------------------------------------------------------------------
	private transient RSQGA_Ghost ghost[2];
	private transient RSQGA_ThrowRelease rel[2];
	private transient RSQGA_Tool last[2];
	private transient bool trigPrev[2], altPrev[2], aiming[2], spotOk[2], touched[2];
	private transient int held[2], waitTill[2], downAt[2];
	private transient bool tapUp[2];			// the trigger just let go was a tap: it works the tool, it puts nothing down
	private transient Vector3 spot[2];
	private transient double spotYaw[2];

	private void Send(String what, int a = 0, int b = 0, int c = 0) { EventHandler.SendNetworkEvent(what, a, b, c); }

	// ---- LOADED EARLY (owner 2026-12-23: "Yes"; rsqga_load_early, on) ------------------------------------------------------------------------------
	// The big pictures of what this machine's player carries are each drawn once, one a frame, as a dot in the screen's corner: the video card has them
	// then, and not at the first sight of the thing in a fight (the engine loads a picture when it is first drawn, and before a map only with its own
	// Precache setting on and only for what stands in the map: src/rendering/hwrenderer/hw_precache.cpp:151-177, :269). Looked for once a second, so a
	// tool just picked up follows. A new map and a loaded game start again (the engine drops what the map before did not use).
	static const String SKINS[] = { "case", "sentry", "sentry_missile", "sentry_flame", "sentry_shock", "disc", "remote", "shield", "mine", "pad", "swarmer", "mite", "beacon", "companion_rifle", "companion_slayer", "companion_doomguy" };
	private transient ui int skinsDone, skinsWant, skinsLookAt;
	private ui int SkinBits(Name n)
	{
		if (n == 'RSQGA_SentryGun' || n == 'RSQGA_HeadGun') return 0x3;
		if (n == 'RSQGA_HeadMissile') return 0x7;
		if (n == 'RSQGA_HeadFlame') return 0xB;
		if (n == 'RSQGA_HeadShock') return 0x13;
		if (n == 'RSQGA_Decoy') return 0x60;
		if (n == 'RSQGA_Shield') return 0x80;
		if (n == 'RSQGA_Mine') return 0x100;
		if (n == 'RSQGA_Teleporter') return 0x240;
		if (n == 'RSQGA_Emergency') return 0x40;
		if (n == 'RSQGA_Swarmers') return 0xC00;
		if (n == 'RSQGA_Beacon') return 0xF000;
		return 0;
	}
	override void RenderOverlay(RenderEvent e)
	{
		int now = level.maptime;
		if (skinsWant == skinsDone && now < skinsLookAt && now + 70 > skinsLookAt) return;
		if (now >= skinsLookAt || now + 70 <= skinsLookAt)
		{
			skinsLookAt = now + 35;
			if (consoleplayer < 0 || consoleplayer >= MAXPLAYERS || !playeringame[consoleplayer] || !players[consoleplayer].mo) return;
			let cv = RSQGA_CvKeep.Get('rsqga_load_early', players[consoleplayer]);
			if (cv && !cv.GetBool()) { skinsWant = skinsDone; return; }
			int w = 0;
			for (Inventory i = players[consoleplayer].mo.Inv; i; i = i.Inv) if (i is "RSQGA_Tool") w |= SkinBits(i.GetClassName());
			skinsWant = skinsDone | w;
		}
		int todo = skinsWant & ~skinsDone;
		if (todo == 0) return;
		for (int k = 0; k < SKINS.Size(); k++)
		{
			if (!(todo & (1 << k))) continue;
			skinsDone |= 1 << k;
			TextureID t = TexMan.CheckForTexture("models/rsqga/" .. SKINS[k] .. ".png", TexMan.Type_Any);
			if (t.IsValid()) Screen.DrawTexture(t, false, 0, 0, DTA_DestWidth, 1, DTA_DestHeight, 1, DTA_Alpha, 0.02);
			break;		// one a frame
		}
	}
	private void Hide(int h) { if (ghost[h]) ghost[h].Destroy(); aiming[h] = false; }

	private void Local(PlayerPawn pmo)
	{
		let p = pmo.player;
		if (!p) return;
		int btn = p.cmd.buttons;
		for (int h = 0; h < 2; h++)
		{
			let w = pmo.health > 0 ? InHand(p, h) : null;
			bool trig = (btn & (h == 0 ? BT_ATTACK : BT_OFFHANDATTACK)) != 0, alt = (btn & (h == 0 ? BT_ALTATTACK : BT_OFFHANDALTATTACK)) != 0;
			if (w != last[h])
			{
				// a new thing in this hand: the trigger that was already down is not for it, and a head just taken off does not go straight back on
				last[h] = w; Hide(h); held[h] = 0; touched[h] = true; trigPrev[h] = trig; altPrev[h] = alt; tapUp[h] = false; downAt[h] = level.maptime - TAP_TICS;
				if (rel[h]) rel[h].Cancel();
				if (w) RSQGA_Throw.Forget(pmo, h);
			}
			bool press = trig && !trigPrev[h], up = !trig && trigPrev[h], altPress = alt && !altPrev[h];
			trigPrev[h] = trig; altPrev[h] = alt;
			if (!w) continue;

			if (rel[h] && rel[h].pending) { if (rel[h].Due(pmo)) Released(pmo, w, h); continue; }
			if (level.maptime < waitTill[h] && waitTill[h] < level.maptime + 20) continue;

			// THE BALL COMING BACK: this hand to it
			let ball = RSQGA_SwarmOut(w.outThing);
			if (ball && w.StillOut())
			{
				if (altPress || (ball.Coming() && RSQGA_Geo.InVR(pmo) && level.Vec3Diff(RSQGA_Geo.Pos(pmo, h), ball.pos).Length() < 16)) { Send("rsqga_back", h); Wait(h); }
				continue;
			}
			if (altPress && w.StillOut()) { Send("rsqga_back", h); Wait(h); continue; }

			// THE SECOND PAD: the trigger is both "take me there" and "put the other one out": told apart by how long it is held, and by a swing
			bool tap = w.TapActs();
			if (press) downAt[h] = level.maptime;
			if (w.Acts() && !tap)
			{
				int need = w.HoldTics();
				if (need == 0) { if (press) { Send("rsqga_act", h); Wait(h); } continue; }
				if (press) held[h] = 1;
				else if (!trig) held[h] = 0;
				else if (held[h] > 0)
				{
					held[h]++;
					if (held[h] % 4 == 0) RSQGA_Buzzer.Start(pmo, h, 0.15 + 0.5 * held[h] / need, 3);
					if (held[h] > need) { held[h] = 0; Send("rsqga_act", h); Wait(h); }
				}
				continue;
			}
			if (w.HeadKind() >= 0 && HeadOn(pmo, w, h, press)) continue;
			if (w.Count() <= 0) { Hide(h); continue; }
			let sw = RSQGA_Swarmers(w);
			if (sw && !sw.Charged()) { if (press) pmo.A_StartSound("rsqga/no", CHAN_AUTO, CHANF_OVERLAP, 0.6); continue; }
			if (press) aiming[h] = true;
			if (!aiming[h]) continue;
			bool quick = tap && level.maptime - downAt[h] < TAP_TICS;
			if (trig) { if (!quick) Aim(pmo, w, h); continue; }
			if (!up) { Hide(h); continue; }
			tapUp[h] = quick;
			if (w.Throws() && RSQGA_Geo.InVR(pmo))
			{
				if (!rel[h]) rel[h] = new("RSQGA_ThrowRelease");
				rel[h].Begin(pmo, h);
				if (rel[h].Due(pmo)) Released(pmo, w, h);
			}
			else SetIt(pmo, w, h);
		}
	}
	private void Wait(int h) { waitTill[h] = level.maptime + 6; }

	// a head near a sentry; true: the trigger was for that
	private bool HeadOn(PlayerPawn pmo, RSQGA_Tool w, int h, bool press)
	{
		Vector3 at = RSQGA_Geo.Pos(pmo, h);
		RSQGA_SentryOut who = null;
		double best = NEARBY;
		for (int i = 0; i < gated.Size(); i++)
		{
			let s = RSQGA_SentryOut(gated[i]);
			if (!s || !s.Standing()) continue;
			double d = level.Vec3Diff(at, s.pos + (0, 0, RSQGA_SentryOut.PIVOT)).Length();
			if (d < best) { best = d; who = s; }
		}
		if (!who || best > TOUCH * 1.8) touched[h] = false;
		if (!who || who.kind == w.HeadKind()) return false;
		if (!(press || (best < TOUCH && !touched[h] && RSQGA_Geo.InVR(pmo)))) return false;
		touched[h] = true;
		Hide(h);
		Send("rsqga_head", h, who.serial);
		Wait(h);
		return true;
	}

	// where the hand points: the floor there, or the floor under where the line met a wall
	private void Aim(PlayerPawn pmo, RSQGA_Tool w, int h)
	{
		if (w.GhostNo() < 0) return;
		Vector3 at = RSQGA_Geo.Pos(pmo, h);
		double yaw, pit, r, tall;
		[yaw, pit] = RSQGA_Geo.Aim(pmo, h);
		[r, tall] = w.Room();
		FLineTraceData tr;
		Vector3 to; bool ok = true;
		if (RSQGA_Geo.Trace(pmo, at, yaw, pit, REACH, TRF_THRUACTORS, tr) && tr.HitType == TRACE_HitFloor) to = tr.HitLocation;
		else
		{
			double far = max(0, (tr.HitType == TRACE_HitNone ? REACH : tr.Distance) - r - 4);
			to = at + (cos(pit) * cos(yaw), cos(pit) * sin(yaw), -sin(pit)) * far;
			[ok, to] = RSQGA_Geo.Floor(pmo, to);
		}
		Vector2 off = level.Vec2Diff(pmo.pos.xy, to.xy);
		spotYaw[h] = off.Length() > 20 ? VectorAngle(off.x, off.y) : pmo.angle;
		spot[h] = to;
		if (!ghost[h])
		{
			ghost[h] = RSQGA_Ghost(Actor.Spawn("RSQGA_Ghost", to, NO_REPLACE));
			RSQGA_Buzzer.Start(pmo, h, 0.2, 2);
			if (!ghost[h]) return;
		}
		let g = ghost[h];
		g.SetOrigin(to, true);
		g.angle = spotYaw[h];
		spotOk[h] = ok && g.Fits(r, tall);
		g.frame = w.GhostNo() + (spotOk[h] ? 0 : 5);
		g.alpha = 0.26 + 0.07 * sin(level.maptime * 13);
	}

	private void SetIt(PlayerPawn pmo, RSQGA_Tool w, int h)
	{
		bool any = ghost[h] != null;
		Hide(h);
		if (tapUp[h]) { tapUp[h] = false; Send("rsqga_act", h); Wait(h); return; }		// a tap with a still hand: to the pad
		if (w.GhostNo() < 0) { SendThrow(pmo, w, h, 0, (0, 0, 0)); return; }
		if (!any) return;
		if (!spotOk[h]) { pmo.A_StartSound("rsqga/no", CHAN_AUTO, CHANF_OVERLAP, 0.7); return; }
		Send("rsqga_at", int(spot[h].x * 8), int(spot[h].y * 8), int(ceil(spot[h].z * 8)));
		Send("rsqga_set", h, int(spotYaw[h] * 100));
		Wait(h);
	}

	// let go: a swing throws it, a still hand sets it down (Grenade's Released, a tic after the let-go)
	private void Released(PlayerPawn pmo, RSQGA_Tool w, int h)
	{
		double ms; Vector3 v; bool ahead, fresh;
		[ms, v, ahead, fresh] = RSQGA_Throw.Read(pmo, h);
		if (ms < RSQGA_Throw.LOB_MPS) { SetIt(pmo, w, h); return; }
		Hide(h);
		tapUp[h] = false;
		SendThrow(pmo, w, h, ms, v);
	}
	private void SendThrow(PlayerPawn pmo, RSQGA_Tool w, int h, double ms, Vector3 v)
	{
		Vector3 at = RSQGA_Geo.Pos(pmo, h), tv;
		if (ms > 0)
		{
			// THE BALL RULE, a little over a real throw
			double lm = min(RSQGA_Throw.BALL_CAP, RSQGA_Throw.BallMps(pmo, ms, 0.7, RSQGA_Throw.FALL_GRAVITY) * 1.3);
			tv = RSQGA_Throw.LaunchVel(pmo, RSQGA_Throw.Line(pmo, h, v), lm, true, RSQGA_Throw.BALL_MAX_UP);
			tv = RSQGA_Throw.Assist(pmo, tv, at, RSQGA_Throw.FALL_GRAVITY);
		}
		else
		{
			// the ball let go with a still hand (or on a flat screen): a toss the way you point
			double yaw, pit;
			[yaw, pit] = RSQGA_Geo.Aim(pmo, h);
			tv = (cos(pit) * cos(yaw) * 13, cos(pit) * sin(yaw) * 13, -sin(pit) * 13 + 3) + pmo.vel;
		}
		Send("rsqga_at", int(at.x * 8), int(at.y * 8), int(at.z * 8));
		Send("rsqga_v", int(tv.x * 100), int(tv.y * 100), int(tv.z * 100));
		Send("rsqga_throw", h);
		Wait(h);
	}
}

class RSQGA_Gate : Thinker
{
	bool opens;
	override void Tick() { RSQGA_Handler.Open(opens); }
}
