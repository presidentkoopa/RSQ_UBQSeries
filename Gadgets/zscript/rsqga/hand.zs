// RSQ Gadgets -- THE HANDLING, for both hands at once. 2026-12-24, THE REBUILD: one rule for every one of them.
//   SET IT DOWN     hold the trigger and let go with a still hand. The hand near a floor or a ledge: it stands right there under the hand. Pointing
//                   further off: a ghost of it stands where the hand points, green where there is room, red where there is not. A mine goes on a wall or a
//                   ceiling as well: press it there, or point there.
//   THROW IT        any of them but the red remote: swing and let go (throw.zs, the series' ONE STANDARD THROW).
//   SET IT OFF      alt fire: every mine blows, the decoy blows, the car blows, you jump to the pad, your sentries go into overdrive, your shield flies. With none left in the
//                   hand and one still out, the trigger does it too. The pads: a short pull (under TAP_TICS tics) with a still hand jumps as well.
//   TAKE IT BACK    a grip closed on one that stands: it is in THAT hand, with what is left in it, to throw or put down again (owner: "into the hand for re
//                   throw or reuse if it has charge or ammo left, sure, but bringing it to the body / ammo pouch puts it back into the wheel"). At the
//                   pouch it goes back on the wheel: bring it there with the grip still closed, or close the grip there on any gadget you hold.
//   HIT IT          a fist (or whatever is in it) at SMACK_MPS or more: a sentry goes into overdrive, a shield's wall flies off the way it faces.
//   THE OTHER HAND  brought to what you hold: it pulls the wall charge's ring or a second pad off the pair (its grip shut, and drawn away), lifts the
//                   emergency button's cage and comes down on the button, and on the car's remote it drives (OTHER HAND, below).
//   A SENTRY HEAD   touch it to a standing sentry, or pull the trigger near one.
//   THE BALL        while it is open, the hand that holds the swarmers points and the mites go there.
//
// NETPLAY, THE SERIES' WAY (Grenade's hand.zs): the hands are read on the console player's machine only, and what they decide travels as network events;
// everything that follows runs from those on every machine alike.
class RSQGA_Handler : EventHandler
{
	const REACH = 250.0;			// how far off you can put a thing down (some 7 m)
	const TOUCH = 26.0;				// a head this near the sentry's goes on (0.75 m, centre to centre)
	const NEARBY = 120.0;			// ... and this near with the trigger
	const START_EACH = 3;			// Start With Three of Each
	const TAP_TICS = 9;				// a pull shorter than this many tics is a tap (the pads)
	const HOLD_FAR = 17.0;			// a grip this near a thing's hold takes it (half a metre)
	const LOW = 20.0;				// a floor this near under the hand: set down right there
	const PRESS = 15.0;				// a wall or a ceiling this near a mine in the hand: pressed onto it
	const SMACK_MPS = 2.8;			// a hit, not a touch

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
	Array<RSQGA_Out> outs;			// everything that stands or flies, everybody's
	Weapon wasGun[MAXPLAYERS];		// the gun the main hand had before a gadget
	void Known(RSQGA_Out o) { if (o.id == 0) o.id = ++serials; if (outs.Find(o) >= outs.Size()) outs.Push(o); }
	RSQGA_Out OutNo(int id) { for (int i = 0; i < outs.Size(); i++) { let o = outs[i]; if (o && !o.bDestroyed && !o.spent && o.id == id) return o; } return null; }

	// ---- the turrets' cards (turret.zs): every class of RSQGA_Turret there is, by its number, found once
	private transient Array<RSQGA_Turret> cards;
	RSQGA_Turret TurretCard(int n)
	{
		if (cards.Size() == 0) for (int i = 0; i < AllClasses.Size(); i++)
		{
			class<RSQGA_Turret> c = (class<RSQGA_Turret>)(AllClasses[i]);
			if (c && c != "RSQGA_Turret") cards.Push(RSQGA_Turret(new(c)));
		}
		for (int i = 0; i < cards.Size(); i++) if (cards[i] && cards[i].No() == n) return cards[i];
		return n == 0 ? null : TurretCard(0);
	}
	// the first sentry he carries, for a head put on a bare floor
	static RSQGA_SentryTool Carried(PlayerPawn pmo)
	{
		for (Inventory i = pmo.Inv; i; i = i.Inv) { let t = RSQGA_SentryTool(i); if (t && t.Count() > 0) return t; }
		return null;
	}

	static RSQGA_Handler Get() { return RSQGA_Handler(RSQGA_CvKeep.Handler("RSQGA_Handler")); }
	static clearscope bool Friend(Actor a) { return a && (a.player || a.bFRIENDLY || a is "RSQGA_SentryOut"); }
	static bool Flag(Name n) { let c = RSQGA_CvKeep.Find(n); return c && c.GetBool(); }
	// FRIENDLY FIRE (owner 2026-12-23: "enable friendly fire, problem solved."; how far: "Sentry and marine only"; the marine went on 2026-12-24). A player's own shot hits and hurts
	// his sentry; his shots still pass his shield's wall. A blow that one of our own things struck in his name (the sentry's bullet, the
	// mine's blast, a mite, the burning, the missile) is not "his own shot": those spare friends as before.
	static clearscope bool Ours(Actor a) { return a && (a is "RSQGA_Out" || a is "RSQGA_Boom" || a is "RSQGA_Mite" || a is "RSQGA_Burn" || a is "RSQGA_Rocket" || a is "RSQGA_RingFlame" || a is "RSQGA_ShieldPost"); }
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
	// The gate is the SHIELD'S POSTS' alone (friendly fire, 2026-12-23); the sentry is SHOOTABLE all the time.
	// The shield's posts must stop a monster's bullet and let yours by, and a hitscan asks no script what it may hit: only SHOOTABLE.
	// But the engine moves in turns: the players think and fire first, then every thinker. So these are SHOOTABLE only while the thinkers run: one thinker
	// at the head of the list switches it on, one at the end switches it off, and a player's trigger never meets it on. (Missiles do ask: CanCollideWith.)
	static void Watch(Actor a)
	{
		let h = Get();
		if (!h || !(a is "RSQGA_ShieldPost")) return;
		h.gated.Push(a);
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
			a.bShootable = on;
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

	// ---- his gadgets -------------------------------------------------------------------------------------------------------------------------------
	// one of these to a player; false when he can carry no more. had: what is left in it (RSQGA_Out.Kept); from: the thing in the world it was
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
		if (had > 0) w.kept.Push(had);
		return true;
	}

	static RSQGA_Tool InHand(PlayerInfo p, int h)
	{
		if (!p) return null;
		if (h == 1) return RSQGA_Tool(p.OffhandWeapon);
		return (p.PendingWeapon == WP_NOCHANGE || p.PendingWeapon == p.ReadyWeapon) ? RSQGA_Tool(p.ReadyWeapon) : null;
	}

	// the last one gone and nothing of it out: the tool leaves you and the hand gets something else (Grenade's Empty)
	void Tidy(PlayerPawn pmo, RSQGA_Tool w)
	{
		if (!w || w.Count() > 0 || (w.Stays() && w.StillOut())) return;
		let p = pmo.player;
		if (p && p.OffhandWeapon == w) EmptyOff(p);
		else if (p && p.ReadyWeapon == w) { let g = Before(pmo); if (g) p.PendingWeapon = g; }
		w.Destroy();
	}
	static void EmptyOff(PlayerInfo p)
	{
		let w = p.OffhandWeapon;
		p.SetPsprite(PSP_OFFHANDWEAPON, null); p.OffhandWeapon = null;
		if (w) w.bOffhandWeapon = false;
	}
	// the gun the main hand goes back to
	Weapon Before(PlayerPawn pmo)
	{
		let g = wasGun[pmo.PlayerNumber()];
		if (g && !g.bDestroyed && g.owner == pmo && pmo.player.OffhandWeapon != g) return g;
		return null;
	}
	// a tool into that hand at once, as RSQ Wheel puts a card there (wr_ring_reach.zs equipInstantly)
	static bool ToHand(PlayerPawn pmo, RSQGA_Tool w, int h)
	{
		let p = pmo.player;
		if (!p || !w) return false;
		bool off = h == 1;
		if (off && (p.WeaponState & WF_TWOHANDSTABILIZED)) return false;		// the off hand braces the gun: it shows and fires nothing
		if ((off ? p.OffhandWeapon : p.ReadyWeapon) == w) return true;
		if (off && p.ReadyWeapon == w) p.ReadyWeapon = null;
		if (!off && p.OffhandWeapon == w) EmptyOff(p);
		w.bOffhandWeapon = off;
		if (off) p.OffhandWeapon = w; else p.ReadyWeapon = w;
		p.PendingWeapon = WP_NOCHANGE;
		p.SetPsprite(off ? PSP_OFFHANDWEAPON : PSP_WEAPON, w.GetReadyState());
		if (off && !p.ReadyWeapon) pmo.PickNewWeapon(null);
		return true;
	}
	// a grip on one that stands
	void Grab(PlayerPawn pmo, int h, int id)
	{
		let o = OutNo(id);
		if (!o || o.flying || !o.MayTake() || pmo.Distance2D(o) > 200) return;
		class<RSQGA_Tool> c = o.Tool();
		if (!c || !o.Take(pmo)) return;
		ToHand(pmo, RSQGA_Tool(pmo.FindInventory(c)), h);
		RSQGA_Buzzer.Start(pmo, h, 0.7, 6);
	}
	// out of the hand, onto the wheel
	void Stow(PlayerPawn pmo, RSQGA_Tool w, int h)
	{
		let p = pmo.player;
		if (h == 1) EmptyOff(p);
		else { let g = Before(pmo); if (g) p.PendingWeapon = g; else pmo.PickNewWeapon(null); }
		pmo.A_StartSound("rsqga/get", CHAN_AUTO, CHANF_OVERLAP, 0.6);
		RSQGA_Buzzer.Start(pmo, h, 0.45, 4);
	}
	// a fist on one of them
	void Smack(PlayerPawn pmo, int h, int id)
	{
		let o = OutNo(id);
		if (!o || pmo.Distance2D(o) > 200) return;
		let s = RSQGA_SentryOut(o); let sh = RSQGA_ShieldOut(o);
		if (s) s.Overdrive(); else if (sh) sh.Shove(pmo);
		RSQGA_Buzzer.Start(pmo, h, 1.0, 8);
	}

	// ---- the world --------------------------------------------------------------------------------------------------------------------------------
	override void PlayerEntered(PlayerEvent e)
	{
		int n = e.PlayerNumber;
		if (n < 0 || n >= MAXPLAYERS || !players[n].mo) return;
		startAt[n] = players[n].mo.pos;
		// ONE TIME, AT A NEW GAME (owner 2026-12-24): no time has gone by in this game but this map's
		if (level.totaltime <= level.maptime + 1) Equip(n);
	}

	static const String STARTERS[] = { "RSQGA_SentryGun", "RSQGA_SentryHeavy", "RSQGA_SentryLight", "RSQGA_HeadMissile", "RSQGA_HeadFlame", "RSQGA_HeadShock", "RSQGA_Decoy", "RSQGA_Shield", "RSQGA_Burner", "RSQGA_Teleporter", "RSQGA_Emergency", "RSQGA_Mine", "RSQGA_MineArms", "RSQGA_MineTrip", "RSQGA_MineBall", "RSQGA_Swarmers", "RSQGA_Car", "RSQGA_Scanner" };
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
			let rw = players[n].ReadyWeapon;
			if (rw && !(rw is "RSQGA_Tool")) wasGun[n] = rw;
			if (rescue[n]) { rescue[n] = false; Fetch(players[n].mo, n); }
			if (level.maptime % 35 == n) Sweep(players[n].mo);
		}
		if (level.maptime % 35 == 9) for (int i = outs.Size() - 1; i >= 0; i--) if (!outs[i] || outs[i].bDestroyed || outs[i].spent) outs.Delete(i);
		if (playeringame[consoleplayer] && players[consoleplayer].mo) Local(players[consoleplayer].mo);
	}
	// once a second: a tool with nothing left (a decoy that ran out) goes
	void Sweep(PlayerPawn pmo)
	{
		Inventory next = null;
		for (Inventory i = pmo.Inv; i; i = next) { next = i.Inv; let w = RSQGA_Tool(i); if (w) Tidy(pmo, w); }
	}

	// THE RED REMOTE. To the pad if one stands and is clear, else to where you came in; a quarter of your health, the remote is spent, and
	// where you stood blows up (your own blast: it is behind you)
	void Fetch(PlayerPawn pmo, int n)
	{
		let w = RSQGA_Emergency(pmo.FindInventory("RSQGA_Emergency"));
		if (!w || w.Count() <= 0 || pmo.health <= 0) return;
		bool gone = false;
		Vector3 left = pmo.pos;
		let t = RSQGA_Tool(pmo.FindInventory("RSQGA_Teleporter"));
		RSQGA_PadOut pd = null;
		if (t && t.StillOut()) pd = RSQGA_PadOut(t.outThing);
		if (pd && !pd.flying && RSQGA_PadOut.Clear(pd.pos, pmo, pmo.height, pd.ceilingz)) { gone = RSQGA_PadOut.Move(pmo, pd.pos); if (gone) pd.UsedUp(); }
		// a friend standing at the start: a step to the side of it
		for (int i = 0; i < 5 && !gone; i++)
		{
			Vector3 at = startAt[n];
			if (i > 0) at += (cos(i * 90) * 48, sin(i * 90) * 48, 0);
			if (i > 0 && !level.IsPointInLevel(at)) continue;
			if (RSQGA_PadOut.Clear(at, pmo, pmo.height, at.z + pmo.height)) gone = RSQGA_PadOut.Move(pmo, at);
		}
		if (pmo.health < 25) pmo.GiveBody(25 - pmo.health, 100);
		if (gone && level.Vec3Diff(left, pmo.pos).Length() > 260) RSQGA_Boom.Go(pmo, left + (0, 0, 30), pmo, 110, 200, 1.5);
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
		int h = e.Args[0];
		if (h < 0 || h > 1) return;
		if (e.Name == "rsqga_grip") { if (n == consoleplayer) shut[h] = e.Args[1] != 0; return; }
		if (e.Name == "rsqga_grab") { Grab(pmo, h, e.Args[1]); return; }
		if (e.Name == "rsqga_smack") { Smack(pmo, h, e.Args[1]); return; }
		let w = InHand(players[n], h);
		if (!w) return;
		// OTHER HAND: what the hand that does not hold it did to it
		if (e.Name == "rsqga_pull") { if (w.PullsApart()) { w.Pulled(pmo, h); if (n == consoleplayer && w is "RSQGA_Teleporter") Loose(pmo, 1 - h); } return; }
		if (e.Name == "rsqga_push") { if (w.Presses()) w.PressedIn(pmo, h); return; }
		if (e.Name == "rsqga_twist") { if (w.Twists()) w.TwistedBy(pmo, h); return; }
		if (e.Name == "rsqga_open") { w.Opened(pmo, e.Args[1] != 0); RSQGA_Buzzer.Start(pmo, 1 - h, 0.4, 3); return; }
		if (e.Name == "rsqga_both") { w.Both(pmo, e.Args[1] != 0); return; }
		if (e.Name == "rsqga_up") { w.Up(pmo, e.Args[1] != 0); return; }
		if (e.Name == "rsqga_set") Put(pmo, w, n, h, e.Args[1] / 100.0, false, e.Args[2]);
		else if (e.Name == "rsqga_throw") Put(pmo, w, n, h, 0, true);
		else if (e.Name == "rsqga_act") { w.StillOut(); w.Act(pmo); }
		else if (e.Name == "rsqga_stow") Stow(pmo, w, h);
		else if (e.Name == "rsqga_lead") { w.StillOut(); let ball = RSQGA_SwarmOut(w.outThing); if (ball) ball.Lead(evAt[n]); }
		else if (e.Name == "rsqga_head") Snap(pmo, w, h, e.Args[1]);
	}

	// down on the floor, or out of the hand
	// on: 0 a floor, 1 a wall (yaw: the way off it), 2 a ceiling
	void Put(PlayerPawn pmo, RSQGA_Tool w, int n, int h, double yaw, bool thrown, int on = 0)
	{
		let c = w.OutClass();
		w.StillOut();
		if (!c || w.Count() <= 0 || !w.MayPut()) return;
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
		let mine = RSQGA_MineOut(a);
		bool was = pmo.bSolid;
		pmo.bSolid = false;							// (it may stand at his feet)
		bool room = thrown || (mine && on > 0) || a.TestMobjLocation();
		pmo.bSolid = was;
		if (!room)
		{
			a.Destroy();
			pmo.A_StartSound("rsqga/no", CHAN_AUTO, CHANF_OVERLAP, 0.8);
			return;
		}
		int had = w.Pull();
		// A HEAD ON A BARE FLOOR: on the tripod of a sentry you carry (its own head comes to you), or on one of its own
		let s = RSQGA_SentryOut(a);
		int k = w.HeadKind();
		let st = RSQGA_SentryTool(w);
		if (s && st) s.turretNo = st.TurretNo();
		RSQGA_SentryTool g = null;
		if (s && k >= 0)
		{
			s.kind = k;
			g = Carried(pmo);
			if (g)
			{
				// the legs are the carried sentry's: it keeps the health and the kills that sentry had; the head it wore comes to you with the rounds left in
				// it, or lies at your feet when you can carry no more of that head
				s.turretNo = g.TurretNo();
				int gh = g.Pull();
				int hp = gh > 0 ? gh & 255 : 255, gk = RSQGA_SentryOut.KeptHead(gh), gs = gh > 0 ? RSQGA_SentryOut.KeptShots(gh) : s.Mag(0);
				class<RSQGA_Tool> hc = RSQGA_Head.Of(gk);
				had = RSQGA_SentryOut.Pack(hp, k, had > 0 ? min(RSQGA_SentryOut.KeptShots(had), s.Mag(k)) : s.Mag(k), RSQGA_SentryOut.KeptKills(gh));
				g.Spend();
				if (!Give(pmo, hc, RSQGA_SentryOut.Pack(255, gk, gs, 0))) Actor.Spawn(hc, pmo.pos, ALLOW_REPLACE);
			}
			else s.loaner = true;
		}
		if (thrown) { a.Fling(pmo, had, evVel[n]); pmo.A_StartSound("rsqga/toss", CHAN_WEAPON, CHANF_OVERLAP, 0.7); }
		else if (mine && on > 0) { mine.target = pmo; mine.Begin(had); mine.Mount(at, on, on == 1 ? (cos(yaw), sin(yaw), 0) : (0, 0, -1)); }
		else { a.angle = yaw; a.Set(pmo, had); }
		w.Spend();
		w.PutOut(a);
		RSQGA_Buzzer.Start(pmo, h, 0.5, 5);
		Tidy(pmo, w);
		if (g && g != w) Tidy(pmo, g);
		// set down on the car's roof: it stays there
		if (!thrown && !(a is "RSQGA_CarOut")) for (int i = 0; i < outs.Size(); i++)
		{
			let c2 = RSQGA_CarOut(outs[i]);
			if (c2 && !c2.spent && a.Distance2D(c2) < 20 && abs(a.pos.z - c2.pos.z) < 24) { c2.Load(a); break; }
		}
	}

	// a head onto a standing sentry; what was on it comes back, into the same hand when it is the gun hand
	void Snap(PlayerPawn pmo, RSQGA_Tool w, int h, int serial)
	{
		let s = RSQGA_SentryOut(OutNo(serial));
		int k = w.HeadKind();
		if (!s || k < 0 || w.Count() <= 0 || !s.Standing() || pmo.Distance2D(s) > NEARBY + 100) return;
		if (k == s.kind && s.shots * 2 > s.Mag(k)) return;		// (the same head again is a fresh magazine: once half of it is gone)
		class<RSQGA_Tool> back = RSQGA_Head.Of(s.kind);
		bool good = s.shots > 0 && k != s.kind && !s.driven;
		if (good && !Give(pmo, back, RSQGA_SentryOut.Pack(255, s.kind, s.shots, 0))) { pmo.A_StartSound("rsqga/no", CHAN_AUTO, CHANF_OVERLAP, 0.8); return; }
		int had = w.Pull();
		s.Swap(k, had > 0 ? min(RSQGA_SentryOut.KeptShots(had), s.Mag(k)) : s.Mag(k));
		w.Spend();
		RSQGA_Buzzer.Start(pmo, h, 0.9, 7);
		bool spent = w.Count() <= 0;
		Tidy(pmo, w);
		let b = RSQGA_Tool(pmo.FindInventory(back));
		if (good && spent && h == 0 && b && pmo.player.OffhandWeapon != b) pmo.player.PendingWeapon = b;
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
	private transient int spotOn[2];			// what it goes on: 0 a floor, 1 a wall, 2 a ceiling
	bool shut[2];								// the grips, this machine's player
	private transient bool shutPrev[2], fromGrab[2];
	private transient int hitTill[2];
	ui bool sentDown[2];

	// THE GRIPS are the keys RSQ Distance Grab calls grips (rsqdg_keys_main, rsqdg_keys_off), heard and never eaten; told only while there is something of
	// ours for a grip to do
	private ui bool GripKey(Name cv, String plain, int code)
	{
		let c = CVar.FindCVar(cv);
		String s = c ? c.GetString() : plain;
		Array<String> f; s.Split(f, " ");
		for (int i = 0; i < f.Size(); i++) if (f[i] != "" && f[i].ToInt(10) == code) return true;
		return false;
	}
	override bool InputProcess(InputEvent e)
	{
		if (e.Type != InputEvent.Type_KeyDown && e.Type != InputEvent.Type_KeyUp) return false;
		bool d = e.Type == InputEvent.Type_KeyDown;
		let p = players[consoleplayer];
		for (int h = 0; h < 2; h++)
		{
			if (!GripKey(h ? 'rsqdg_keys_off' : 'rsqdg_keys_main', h ? "443 436" : "446", e.KeyScan)) continue;
			bool use = outs.Size() > 0 || p.OffhandWeapon is "RSQGA_Tool" || p.ReadyWeapon is "RSQGA_Tool";		// (the free hand works on what the other holds)
			if (d ? use : sentDown[h]) { sentDown[h] = d; EventHandler.SendNetworkEvent("rsqga_grip", h, d); }
		}
		return false;
	}
	override void WorldLoaded(WorldEvent e) { shut[0] = shut[1] = false; }

	private void Send(String what, int a = 0, int b = 0, int c = 0) { EventHandler.SendNetworkEvent(what, a, b, c); }

	// ---- LOADED EARLY (owner 2026-12-23: "Yes"; rsqga_load_early, on) ------------------------------------------------------------------------------
	// The big pictures of what this machine's player carries are each drawn once, one a frame, as a dot in the screen's corner: the video card has them
	// then, and not at the first sight of the thing in a fight (the engine loads a picture when it is first drawn, and before a map only with its own
	// Precache setting on and only for what stands in the map: src/rendering/hwrenderer/hw_precache.cpp:151-177, :269). Looked for once a second, so a
	// tool just picked up follows. A new map and a loaded game start again (the engine drops what the map before did not use).
	static const String SKINS[] = { "fg_sentry_cannon", "fg_sentry_gatling", "fg_sentry_light", "sentry", "sentry_missile", "sentry_flame", "sentry_shock", "fg_decoy", "fg_stick", "fg_shield", "fg_mine_charge", "fg_mine_arms", "fg_mine_trip", "fg_mine_ball", "fg_pad", "fg_alarm", "fg_stinger", "fg_burner", "fg_car", "fg_handset", "fg_scanner" };
	private transient ui int skinsDone, skinsWant, skinsLookAt;
	private ui int SkinBits(Name n)
	{
		if (n == 'RSQGA_SentryGun') return 0x1;
		if (n == 'RSQGA_SentryHeavy') return 0x2;
		if (n == 'RSQGA_SentryLight') return 0x4;
		if (n == 'RSQGA_HeadGun') return 0x8;
		if (n == 'RSQGA_HeadMissile') return 0x18;
		if (n == 'RSQGA_HeadFlame') return 0x28;
		if (n == 'RSQGA_HeadShock') return 0x48;
		if (n == 'RSQGA_Decoy') return 0x180;
		if (n == 'RSQGA_Mine') return 0x500;
		if (n == 'RSQGA_MineArms') return 0x900;
		if (n == 'RSQGA_MineTrip') return 0x1100;
		if (n == 'RSQGA_MineBall') return 0x2100;
		if (n == 'RSQGA_Teleporter') return 0x4100;
		if (n == 'RSQGA_Shield') return 0x200;
		if (n == 'RSQGA_Emergency') return 0x8000;
		if (n == 'RSQGA_Swarmers') return 0x10000;
		if (n == 'RSQGA_Burner') return 0x20000;
		if (n == 'RSQGA_Car') return 0xC0000;
		if (n == 'RSQGA_Scanner') return 0x100000;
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
	// what this hand's grip has closed on: the nearest of what stands and may be taken
	private RSQGA_Out AtHand(PlayerPawn pmo, int h)
	{
		Vector3 at = RSQGA_Geo.Pos(pmo, h);
		RSQGA_Out who = null;
		double best = HOLD_FAR;
		for (int i = 0; i < outs.Size(); i++)
		{
			let o = outs[i];
			if (!o || o.bDestroyed || o.spent || o.flying || !o.MayTake()) continue;
			double d = level.Vec3Diff(at, o.HoldAt()).Length();
			if (d < best) { best = d; who = o; }
		}
		return who;
	}
	// a fist through one of them: a sentry anywhere about its gun; a shield's wall from behind, outward
	private void Smacks(PlayerPawn pmo, int h)
	{
		if (outs.Size() == 0 || (level.maptime < hitTill[h] && hitTill[h] < level.maptime + 60)) return;
		Vector3 at = RSQGA_Geo.Pos(pmo, h);
		RSQGA_Out who = null;
		bool wall = false;
		for (int i = 0; i < outs.Size() && !who; i++)
		{
			let o = outs[i];
			if (!o || o.bDestroyed || o.spent || o.flying || pmo.Distance2D(o) > 130) continue;
			let s = RSQGA_SentryOut(o); let sh = RSQGA_ShieldOut(o);
			if (s && s.Standing() && !s.driven && s.shots > 0 && s.target == pmo && level.Vec3Diff(at, s.HoldAt()).Length() < 15) who = o;
			if (sh && sh.Standing())
			{
				Vector2 d = level.Vec2Diff(sh.pos.xy, at.xy);
				double l = d.Length();
				if (l > 32 && l < 78 && at.z > sh.pos.z && at.z < sh.pos.z + 84 && abs(Actor.DeltaAngle(sh.angle, VectorAngle(d.x, d.y))) < 62) { who = o; wall = true; }
			}
		}
		if (!who) return;
		double ms; Vector3 v;
		[ms, v] = RSQGA_Throw.Fastest(pmo, h);
		if (ms < SMACK_MPS) return;
		if (wall && v.x * cos(who.angle) + v.y * sin(who.angle) < 0.6 * v.Length()) return;
		hitTill[h] = level.maptime + 25;
		Send("rsqga_smack", h, who.id);
	}
	private void Hide(int h) { if (ghost[h]) ghost[h].Destroy(); aiming[h] = false; }

	private void Local(PlayerPawn pmo)
	{
		let p = pmo.player;
		if (!p) return;
		int btn = p.cmd.buttons;
		for (int h = 0; h < 2; h++) OtherHand(pmo, h);
		for (int h = 0; h < 2; h++)
		{
			let w = pmo.health > 0 ? InHand(p, h) : null;
			bool grip = shut[h] && !shutPrev[h];
			shutPrev[h] = shut[h];
			if (!shut[h]) fromGrab[h] = false;
			bool vr = RSQGA_Geo.InVR(pmo) && pmo.health > 0;
			if (vr)
			{
				Smacks(pmo, h);
				if (looseAt[h]) grip = false;		// (this hand has a pad of the other's: Loose)
				if (grip) { let o = AtHand(pmo, h); if (o) { fromGrab[h] = true; Send("rsqga_grab", h, o.id); Wait(h); continue; } }
			}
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

			// at the ammo pouch: back on the wheel
			if (vr && (grip || (fromGrab[h] && shut[h])) && RSQGA_Geo.AtPouch(pmo, h)) { fromGrab[h] = false; Hide(h); Send("rsqga_stow", h); Wait(h); continue; }

			if (rel[h] && rel[h].pending) { if (rel[h].Due(pmo)) Released(pmo, w, h); continue; }
			if (level.maptime < waitTill[h] && waitTill[h] < level.maptime + 20) continue;

			w.StillOut();
			// THE BALL IS OPEN: the mites go where this hand points
			let ball = RSQGA_SwarmOut(w.outThing);
			if (ball && ball.phase == RSQGA_SwarmOut.PH_OPEN && level.maptime % 5 == h) Point(pmo, h);
			// (a grip can BE alt fire: the Quest's own bindings give the gun hand's grip to it. A grip that has one of them in reach, or is at the pouch,
			// takes it back and sets nothing off)
			if (altPress && !(vr && shut[h] && w.BothHands()) && !(vr && (AtHand(pmo, h) || RSQGA_Geo.AtPouch(pmo, h)))) { Hide(h); Send("rsqga_act", h); Wait(h); continue; }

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

	// ---- OTHER HAND (owner 2026-12-24: "reforge them with posed hands ... and make them interactable more") -------------------------------------------------
	// h holds a gadget; what does the hand that does not hold it do about it? Told by where the two are, and by that hand's grip:
	//   PULL   its grip closed within NEAR_IT of the thing, then drawn PULLED_OFF further: the wall charge's ring is out; or a pad comes off the pair and that hand has
	//          it till its grip opens (Loose); or the clamp mine's arms are open
	//   PUSH   its grip closed on the thing, then brought PUSHED_IN nearer: the laser mine's battery is home
	//   TWIST  its grip closed on the thing, then one wrist turned TWISTED degrees against the other: the burner's ring is turned
	//   OPEN   brought within NEAR_IT, no grip needed: the emergency button's cage goes up. Drawn off and brought down on it again: the button
	//   BOTH   there, and staying there: the car's remote is in both hands, and drives
	//   UP     the holding hand itself, brought up before the eyes: the scanner looks
	const NEAR_IT = 8.5;			// a quarter of a metre, hand to hand
	const NEAR_REMOTE = 13.0;		// ... the remote is a wide one
	const PULLED_OFF = 5.0;
	const PUSHED_IN = 2.2;			// six and a half centimetres
	const TWISTED = 35.0;
	private transient bool gripWas[2], pulling[2], pushing[2], twisting[2], bothOn[2], upOn[2], offIt[2];
	private transient double pullFrom[2], pushFrom[2], twistFrom[2];
	private static double RollOf(PlayerPawn pmo, int h) { return h == 0 ? pmo.AttackRoll : pmo.OffhandRoll; }
	private transient RSQGA_Tool otherOf[2];
	private transient Actor looseAt[2];			// a pad in this hand, off the other's pair
	private void OtherHand(PlayerPawn pmo, int h)
	{
		let p = pmo.player;
		let w = pmo.health > 0 ? InHand(p, h) : null;
		int o = 1 - h;
		bool vr = RSQGA_Geo.InVR(pmo), g = shut[o], closed = g && !gripWas[o];
		gripWas[o] = g;
		Carry(pmo, o);
		if (w != otherOf[h]) { otherOf[h] = w; pulling[h] = false; pushing[h] = false; twisting[h] = false; bothOn[h] = false; upOn[h] = false; offIt[h] = false; }
		if (!w) return;
		if (!vr)
		{
			// a flat screen has no second hand: the remote drives as soon as the car stands
			if (w.BothHands() != bothOn[h]) { bothOn[h] = !bothOn[h]; Send("rsqga_both", h, bothOn[h]); }
			return;
		}
		Vector3 mine = RSQGA_Geo.Pos(pmo, h);
		double off = level.Vec3Diff(mine, RSQGA_Geo.Pos(pmo, o)).Length();
		if (w.PullsApart() && !looseAt[o])
		{
			if (closed && off < NEAR_IT) { pulling[h] = true; pullFrom[h] = off; RSQGA_Buzzer.Start(pmo, o, 0.3, 2); }
			if (!g) pulling[h] = false;
			if (pulling[h] && off > pullFrom[h] + PULLED_OFF) { pulling[h] = false; Send("rsqga_pull", h); }
		}
		else pulling[h] = false;
		if (w.Presses())
		{
			if (closed && off < NEAR_IT + 3) { pushing[h] = true; pushFrom[h] = off; RSQGA_Buzzer.Start(pmo, o, 0.3, 2); }
			if (!g) pushing[h] = false;
			if (pushing[h] && off > pushFrom[h]) pushFrom[h] = off;			// (drawn back first: the push is from there)
			if (pushing[h] && off < pushFrom[h] - PUSHED_IN) { pushing[h] = false; Send("rsqga_push", h); }
		}
		else pushing[h] = false;
		if (w.Twists())
		{
			double turn = Actor.DeltaAngle(RollOf(pmo, h), RollOf(pmo, o));
			if (closed && off < NEAR_IT + 3) { twisting[h] = true; twistFrom[h] = turn; RSQGA_Buzzer.Start(pmo, o, 0.3, 2); }
			if (!g) twisting[h] = false;
			if (twisting[h] && abs(Actor.DeltaAngle(twistFrom[h], turn)) > TWISTED) { twisting[h] = false; Send("rsqga_twist", h); }
		}
		else twisting[h] = false;
		if (w.Opens()) { offIt[h] = false; if (off < NEAR_IT) Send("rsqga_open", h, 1); }
		else if (w.Smacked())
		{
			if (off > NEAR_IT + 3) offIt[h] = true;
			if (off > 40) { offIt[h] = false; Send("rsqga_open", h, 0); }			// the hand has gone away: the cage falls shut
			else if (offIt[h] && off < NEAR_IT - 1.5) { offIt[h] = false; Send("rsqga_act", h); RSQGA_Buzzer.Start(pmo, o, 1.0, 6); }
		}
		bool b = w.BothHands() && off < NEAR_REMOTE + (bothOn[h] ? 5 : 0);
		if (b != bothOn[h]) { bothOn[h] = b; Send("rsqga_both", h, b); if (b) { RSQGA_Buzzer.Start(pmo, 0, 0.4, 4); RSQGA_Buzzer.Start(pmo, 1, 0.4, 4); } }
		if (w.HeldUp())
		{
			// before the eyes: no lower than 45 cm under them, and no nearer his feet than his face
			double under = (pmo.player.viewz - mine.z) * RSQGA_Throw.Ps(pmo) / RSQGA_Throw.Vu();
			bool u = under < (upOn[h] ? 0.52 : 0.45);
			if (u != upOn[h]) { upOn[h] = u; Send("rsqga_up", h, u); }
		}
	}
	// THE SECOND PAD, off the pair: in the other hand while its grip is shut; the grip opened, it is thrown or it drops there (as from the hand that holds the pair)
	private void Loose(PlayerPawn pmo, int o)
	{
		if (looseAt[o]) return;
		looseAt[o] = Actor.Spawn("RSQGA_LoosePad", RSQGA_Geo.Pos(pmo, o), NO_REPLACE);
		RSQGA_Throw.Forget(pmo, o);
		pmo.A_StartSound("rsqga/clank", CHAN_AUTO, CHANF_OVERLAP, 0.7);
		RSQGA_Buzzer.Start(pmo, o, 0.7, 5);
	}
	private void Carry(PlayerPawn pmo, int o)
	{
		let a = looseAt[o];
		if (!a) return;
		Vector3 at = RSQGA_Geo.Pos(pmo, o);
		double yaw, pit;
		[yaw, pit] = RSQGA_Geo.Aim(pmo, o);
		a.SetOrigin(at + (cos(yaw) * 5, sin(yaw) * 5, -2), true); a.angle = yaw;
		let w = RSQGA_Teleporter(InHand(pmo.player, 1 - o));
		if (!w || w.Count() < 1 || pmo.health <= 0) { a.Destroy(); return; }			// (the pair went away: this one is still of it)
		if (shut[o]) return;
		a.Destroy();
		double ms; Vector3 v; bool ahead, fresh;
		[ms, v, ahead, fresh] = RSQGA_Throw.Read(pmo, o);
		SendThrow(pmo, w, 1 - o, ms < RSQGA_Throw.LOB_MPS ? 0.0 : ms, v, o);
	}
	// a monster, or a place two metres off or more: a hand hanging at your side points at nothing
	private void Point(PlayerPawn pmo, int h)
	{
		double yaw, pit;
		[yaw, pit] = RSQGA_Geo.Aim(pmo, h);
		FLineTraceData tr;
		if (!RSQGA_Geo.Trace(pmo, RSQGA_Geo.Pos(pmo, h), yaw, pit, 1500, 0, tr) || tr.HitType == TRACE_HitNone || tr.Distance < 70) return;
		Vector3 to = tr.HitLocation - tr.HitDir * 12;
		Send("rsqga_at", int(to.x * 8), int(to.y * 8), int(to.z * 8));
		Send("rsqga_lead", h);
	}

	// a head near a sentry; true: the trigger was for that
	private bool HeadOn(PlayerPawn pmo, RSQGA_Tool w, int h, bool press)
	{
		Vector3 at = RSQGA_Geo.Pos(pmo, h);
		RSQGA_SentryOut who = null;
		double best = NEARBY;
		for (int i = 0; i < outs.Size(); i++)
		{
			let s = RSQGA_SentryOut(outs[i]);
			if (!s || !s.Standing()) continue;
			double d = level.Vec3Diff(at, s.pos + (0, 0, s.PivotUp())).Length();
			if (d < best) { best = d; who = s; }
		}
		if (!who || best > TOUCH + 5) touched[h] = false;
		if (!who || (who.kind == w.HeadKind() && who.shots * 2 > who.Mag(who.kind))) return false;
		if (!(press || (best < TOUCH && !touched[h] && RSQGA_Geo.InVR(pmo)))) return false;
		touched[h] = true;
		Hide(h);
		Send("rsqga_head", h, who.id);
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
		int on = -1; Vector3 off3;
		bool vr = RSQGA_Geo.InVR(pmo);
		// PRESSED ON: a mine and a wall, a ceiling or a floor right by the hand; else where the hand points, whatever that is
		if (w.Sticks())
		{
			double best = PRESS;
			for (int i = 0; vr && i < 5; i++)
			{
				int o; Vector3 n;
				double ty = i < 1 ? yaw : yaw + (i == 1 ? 90 : -90), tp = i == 0 ? pit : i == 3 ? -90 : i == 4 ? 90 : 0;
				if (!RSQGA_Geo.Trace(pmo, at, ty, tp, PRESS, TRF_THRUACTORS, tr) || tr.Distance >= best) continue;
				[o, n] = RSQGA_Geo.Face(tr);
				if (o >= 0) { best = tr.Distance; on = o; off3 = n; to = tr.HitLocation; }
			}
			if (on < 0 && RSQGA_Geo.Trace(pmo, at, yaw, pit, REACH, TRF_THRUACTORS, tr)) { [on, off3] = RSQGA_Geo.Face(tr); to = tr.HitLocation; }
		}
		// SET DOWN AT THE HAND: a floor or a ledge right under it
		else if (vr && RSQGA_Geo.Trace(pmo, at, 0, 90, LOW, TRF_THRUACTORS, tr) && tr.HitType == TRACE_HitFloor) { on = 0; to = tr.HitLocation; }
		if (on >= 0) ok = true;
		else if (RSQGA_Geo.Trace(pmo, at, yaw, pit, REACH, TRF_THRUACTORS, tr) && tr.HitType == TRACE_HitFloor) to = tr.HitLocation;
		else
		{
			double far = max(0, (tr.HitType == TRACE_HitNone ? REACH : tr.Distance) - r - 4);
			to = at + (cos(pit) * cos(yaw), cos(pit) * sin(yaw), -sin(pit)) * far;
			[ok, to] = RSQGA_Geo.Floor(pmo, to);
		}
		Vector2 off = level.Vec2Diff(pmo.pos.xy, to.xy);
		spotYaw[h] = off.Length() > 20 ? VectorAngle(off.x, off.y) : pmo.angle;
		if (on == 1) spotYaw[h] = VectorAngle(off3.x, off3.y);
		spotOn[h] = max(on, 0);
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
		g.pitch = on == 1 ? 90 : on == 2 ? 180 : 0;
		spotOk[h] = ok && (on > 0 || g.Fits(r, tall, pmo));
		g.frame = w.GhostNo() + (spotOk[h] ? 0 : 5);
		g.alpha = 0.26 + 0.07 * sin(level.maptime * 13);
	}

	private void SetIt(PlayerPawn pmo, RSQGA_Tool w, int h)
	{
		bool any = ghost[h] != null;
		Hide(h);
		if (tapUp[h]) { tapUp[h] = false; Send("rsqga_act", h); Wait(h); return; }		// a tap with a still hand: it is set off
		if (w.GhostNo() < 0) { SendThrow(pmo, w, h, 0, (0, 0, 0)); return; }
		if (!any) return;
		if (!spotOk[h]) { pmo.A_StartSound("rsqga/no", CHAN_AUTO, CHANF_OVERLAP, 0.7); return; }
		Send("rsqga_at", int(spot[h].x * 8), int(spot[h].y * 8), spotOn[h] == 2 ? int(spot[h].z * 8) : int(ceil(spot[h].z * 8)));
		Send("rsqga_set", h, int(spotYaw[h] * 100), spotOn[h]);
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
	private void SendThrow(PlayerPawn pmo, RSQGA_Tool w, int h, double ms, Vector3 v, int from = -1)
	{
		bool offPair = from >= 0;
		if (!offPair) from = h;
		Vector3 at = RSQGA_Geo.Pos(pmo, from), tv;
		if (ms > 0)
		{
			// THE BALL RULE, a little over a real throw
			double lm = min(RSQGA_Throw.BALL_CAP, RSQGA_Throw.BallMps(pmo, ms, 0.7, RSQGA_Throw.FALL_GRAVITY) * 1.3);
			tv = RSQGA_Throw.LaunchVel(pmo, RSQGA_Throw.Line(pmo, from, v), lm, true, RSQGA_Throw.BALL_MAX_UP);
			tv = RSQGA_Throw.Assist(pmo, tv, at, RSQGA_Throw.FALL_GRAVITY);
		}
		else if (offPair) tv = pmo.vel + (0, 0, -1);			// let go with a still hand: it drops where that hand is
		else
		{
			// the ball let go with a still hand (or on a flat screen): a toss the way you point
			double yaw, pit;
			[yaw, pit] = RSQGA_Geo.Aim(pmo, from);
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

// the pad in the other hand, on its own player's machine only
class RSQGA_LoosePad : Actor
{
	Default { Scale 0.62; +NOINTERACTION +NOBLOCKMAP +DONTSPLASH +INTERPOLATEANGLES }
	States { Spawn: QGAP A -1; Stop; }
}
