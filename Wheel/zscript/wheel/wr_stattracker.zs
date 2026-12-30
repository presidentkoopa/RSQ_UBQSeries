// WEAPON STAT TRACKER.
//
// Everything else this wheel reads for the sheet -- RS Weapon's fields, the
// the other mods' compat files (parked here, wr_modsupport.zs) -- is a READ: some other mod already
// computed the number, this wheel just asks for it by name. Nothing,
// anywhere, computes "kills with this gun" or "shots fired" or "was that a
// headshot" as a queryable field, including for RS Weapon's own arsenal.
// So this file is a TRACKER, not a compat reader: it watches the game as it
// happens and keeps its own running counters, per weapon INSTANCE, entirely
// independent of which mod (if any) that weapon came from.
//
// IDENTITY, WITHOUT A FIELD ON A CLASS WE DON'T OWN. The soft-dependency
// rule this whole mod follows means never subclassing another mod's weapon
// -- so there is nowhere to stamp an ID on the gun itself. Instead, the
// PLAYER carries a hidden ledger item (wr_StatLedger, below), and each
// entry in it holds a real Weapon object reference. Actor references are
// ordinary savegame-serialized fields -- the same mechanism that already
// keeps target/tracer/every inventory chain alive across a save/load -- so
// the exact gun you are holding when you save is still the exact gun with
// the exact same stats when you load. No new engine capability needed.
//
// ATTRIBUTION IS A GUESS, AND IT FAILS CLOSED. A WorldThingDamaged/
// WorldThingDied event does not say which of your two hands (this rig is
// genuinely dual-wielded -- player.ReadyWeapon AND player.OffhandWeapon are
// both real) caused it. attributedWeapon() below picks whichever hand's
// weapon fired most recently, inside a short window, and if both fired the
// same tic -- or neither fired recently enough to plausibly be the cause --
// it attributes to NEITHER rather than guess wrong. Same reasoning as a
// reload-sized ammo drop not being counted as one giant shot: an
// undercounted stat is honest; a misattributed one is a lie wearing a
// number.
//
// ONE RULE FOR EVERY MOD (owner 2026-12-28: "ensure stat tracking is consistent across all mods"; read against Brutal Doom 22's own guns):
//   A SHOT is rounds leaving what the gun is LOADED with while that hand's trigger is down (or was, a moment ago: a charge goes off when it is let go), however many
//     it spends: a flame cannon's 11 to 30 gas, a BFG's 50. One tic is one shot.
//   A RELOAD is one pile going down as the other goes up, a round at a time or all at once. It is never a shot. (A 30 round rifle read as 30 shots, every reload.)
//   A GUN THAT KEEPS ITS OWN ROUNDS is asked for them (wr_Rig.setAsk). (Forge 2's sets never counted a shot, so never a kill or a hit either.)
//   A HIT is one shot of these that landed: a blast's pellets are one, a rocket's blow and its blast are one, and no shot is counted twice, so hits never pass shots.
//   A MISSILE belongs to the gun that sent it, for as long as it flies, whatever he holds when it lands.
//
// HEADSHOTS ONLY IF RS_HEADSHOTS IS ACTUALLY LOADED. That mod keeps no
// count of its own -- HS_Handler.WorldThingDamaged detects a headshot and
// calls HS_Marker.Confirm(), which spawns a cosmetic marker actor, plays a
// positional sound, and fades out. Nothing persists. So this counts
// HS_Marker spawns itself, via WorldThingSpawned -- zero duplicated
// hit-detection geometry, and the class simply not existing is what gates
// the row off when the mod is absent (HeadshotsOf's Object.FindClass check),
// exactly the same soft-dependency rule every compat file here follows.
//
// Its damage bonus needs one specific guard on the damage path -- see
// WorldThingDamaged below.
class wr_WeaponStats
{
	Weapon wpn;

	int kills;
	int shotsFired;
	int hits;
	int headshots;
	int lastHsTic;   // RSQ: one Brutal Doom headshot per shot, however many pellets reach the head

	// NO TIME-HELD COUNTER. There was one, and it was removed on the owner's
	// call: a running total of how much of your life you have spent holding a
	// particular gun is not a statistic anybody asked to be shown.
	//
	// Removed rather than hidden. A counter that still accrues costs a write
	// per weapon per tic and a field in every ledger entry, saved and loaded
	// forever, to feed a row that no longer exists.

	// DAMAGE AS A RANGE, NOT AN AVERAGE. Most Doom weapons roll their
	// damage -- a pistol lands 5, 10 or 15, never "10" -- so averaging the
	// hits into one figure invents a number the weapon cannot actually
	// deal, and makes the reading depend on how many times you happened to
	// fire it. The lowest and highest that have actually landed ARE what
	// the gun does, are honest after eight shots and after eight hundred,
	// and simply tighten toward the true bounds as the extremes get found.
	//
	// damageSamples is kept even though nothing averages any more: it is
	// what says whether the range has anything in it at all.
	int damageLow;
	int damageHigh;
	int damageSamples;

	// MAGAZINE CAPACITY, OBSERVED. The obvious source, Ammo2.MaxAmount, is
	// the ammo CLASS's default rather than this weapon's own capacity, and
	// mods routinely give that headroom -- so a full magazine prints as a
	// fraction of a number it never reaches. The highest load this weapon
	// has ever actually been seen holding IS its capacity, needs no field
	// from any mod, and self-corrects if a mod changes the cap mid-run.
	int magHigh;

	// PELLETS, AND THIS ONE IS A FLOOR RATHER THAN A COUNT. Nothing reports
	// "that shot was eight pellets" -- there is no field and no event for
	// it -- so this counts how many separate hits landed inside a single
	// shot's window, which only ever finds the pellets that CONNECTED. A
	// shotgun fired at a wall reads low forever. Shown as "at least N", not
	// as the spread, because that is all it can honestly claim.
	int pelletMax;
	int pelletRun;

	// Ammo-drain shot detection needs a baseline to compare against, per
	// weapon, updated every tic that weapon is in a hand -- see
	// wr_StatEvents.trackFire().
	int lastAmmo1;
	int lastAmmo2;
	bool seenAmmo;
	int  lastPollTic;   // the tic this weapon's ammo was last polled -- see trackFire

	// Rate of fire, as an exponential moving average of tics between shots
	// rather than a straight average -- so a weapon's ROF reading tracks
	// its CURRENT firing pattern (burst vs. sustained) instead of being
	// dragged down by a slow first shot from ten minutes ago.
	int lastFireTic;
	double rofEma;

	// The window a shot leaves open for WorldThingDamaged to credit it as a
	// hit. Consumed by the first damage event that lands inside it, so a
	// ten-pellet shotgun blast counts as one hit against one shot fired,
	// not ten.
	int pendingHitUntilTic;
	Array<int> open;         // the tics of the shots that have not hit anything yet, oldest first
	int lastHitTic;          // hitscan: one hit a tic, however many pellets
	Actor lastInf;           // a missile: one hit, however often it hurts
	int earlyTic;            // a bullet landed before its round was seen to leave (HIT, THEN SPENT: some mods do it in that order)
	int lastTrigTic;         // when this hand's trigger was last down
	int lastMoveTic;         // when rounds last went from one pile to the other
	int lastLoaded;          // what a gun that keeps its own rounds had
	bool seenLoaded;
	void ShotNow(int now, int keep)
	{
		while (open.Size() > 0 && (now - open[0] > keep || open.Size() > 60)) open.Delete(0);
		open.Push(now);
	}
	// is there a shot this can be the hit of? It is used up. shot: the tic it was fired, for a missile whose shot is known; else the newest one, if it is no older than keep
	bool HitNow(int now, int keep, int shot)
	{
		int n = open.Size();
		if (n == 0) return false;
		int i = n - 1;
		if (shot > 0) { i = open.Find(shot); if (i >= n) return false; }       // (its other pellets, its blast after its blow: that shot has had its hit)
		else if (now - open[i] > keep) return false;
		open.Delete(i);
		return true;
	}


	// RSQ WH8 (owner's QoL pick, an option): kills, shots and hits for this visit to this level. The key is the game
	// time the level was entered (totaltime - maptime): a new level, or the same one entered again, starts at 0.
	int lvKey, lvKills, lvShots, lvHits;
	void LvRoll()
	{
		int k = level.totaltime - level.maptime + 1;
		if (lvKey != k) { lvKey = k; lvKills = 0; lvShots = 0; lvHits = 0; }
	}
}

// PER-CLASS HISTORY, kept alongside the per-instance records above.
//
// The instance records answer "how has THIS gun gone", which is the right
// question for a weapon in your hands and useless for one on the floor --
// you have never held that one, so it has no history at all. This answers
// the next best question, and arguably the more useful one when deciding
// whether to pick something up: how have guns OF THIS KIND gone for you.
// "Your plasma rifles: 44% accuracy over two hours" is something no mod and
// no HUD in this game can tell you, and it survives the weapon itself being
// dropped, destroyed or left behind.
class wr_ClassStats
{
	Name cls;

	int kills;
	int shotsFired;
	int hits;
	int headshots;
	int damageLow;
	int damageHigh;
	int damageSamples;
}

// RECORDS BY POINTER (work order item 11, 2026-12-23; codereads/Wheel.md step 4, "records of shots by pointer: two inventory
// searches and lists at each hit"). A gun's record was found by searching the player's inventory for the ledger and then
// walking the ledger's list, five times for one hit (both hands' drain polled, both hands' records for the attribution,
// then the gun's and its class's) and twice a tic besides. The ledger and the records of the two guns and the two classes
// asked about last are kept here, and handed back while they are still the same: the same pawn, the ledger still his, the
// record still that gun's (a record leaves the ledger's list only when its gun is gone, which this reads as null). Anything
// else goes the old way and is then kept. Nothing is counted differently. A Service: rows only, the engine keeps it for
// the session; after a load or on a new map the pawn is another object and everything is found afresh.
class RSQWR_StatKeep : Service
{
	PlayerPawn pawn;
	wr_StatLedger ledger;
	Weapon w0, w1;
	wr_WeaponStats s0, s1;
	bool wTurn;
	Name c0, c1;
	wr_ClassStats cs0, cs1;
	bool cTurn;
}

// The hidden per-player carrier. Auto-granted lazily (wr_StatLedger.StatsFor
// grants it itself the first time anything asks, rather than depending
// solely on PlayerSpawned/PlayerEntered firing) so an existing save from
// before this file existed still picks it up the moment it matters.
class wr_StatLedger : Inventory
{
	Array<wr_WeaponStats> mStats;
	Array<wr_ClassStats>  mClassStats;

	default
	{
		Inventory.Amount 1;
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		+INVENTORY.UNCLEARABLE
	}

	// the keeper's rows are written here, in play scope (the keeper holds rows only)
	static play void KeepStart(RSQWR_StatKeep k, PlayerPawn p, wr_StatLedger l)
	{
		k.pawn = p; k.ledger = l;
		k.w0 = null; k.w1 = null; k.s0 = null; k.s1 = null;
		k.c0 = 'None'; k.c1 = 'None'; k.cs0 = null; k.cs1 = null;
	}
	static play void KeepGun(RSQWR_StatKeep k, Weapon w, wr_WeaponStats s)
	{
		if (k.w0 == w) { k.s0 = s; return; }
		if (k.w1 == w) { k.s1 = s; return; }
		if (k.wTurn) { k.w1 = w; k.s1 = s; } else { k.w0 = w; k.s0 = s; }
		k.wTurn = !k.wTurn;
	}
	static play void KeepClass(RSQWR_StatKeep k, Name c, wr_ClassStats s)
	{
		if (k.c0 == c) { k.cs0 = s; return; }
		if (k.c1 == c) { k.cs1 = s; return; }
		if (k.cTurn) { k.c1 = c; k.cs1 = s; } else { k.c0 = c; k.cs0 = s; }
		k.cTurn = !k.cTurn;
	}

	// Finds (or, with create=true, makes) the record for one specific
	// weapon INSTANCE on one specific player. Prunes dead references on the
	// way past -- a weapon reference nulls itself out when the actor it
	// pointed to is destroyed, same as target/tracer anywhere else in the
	// engine, so a gun that got dropped and never picked back up just
	// quietly falls out of the ledger the next time anything looks.
	static play wr_WeaponStats StatsFor(PlayerPawn pawn, Weapon w, bool create)
	{
		if (!pawn || !w) return null;

		// RECORDS BY POINTER (see RSQWR_StatKeep): one of the two guns asked about last, and still that gun's record
		let k = RSQWR_StatKeep(Service.Find("RSQWR_StatKeep"));
		bool mine = k && k.pawn == pawn && k.ledger && k.ledger.Owner == pawn;
		if (mine)
		{
			if (k.w0 == w && k.s0 && k.s0.wpn == w) return k.s0;
			if (k.w1 == w && k.s1 && k.s1.wpn == w) return k.s1;
		}

		wr_StatLedger ledger = null;
		if (mine) ledger = k.ledger;
		else ledger = wr_StatLedger(pawn.FindInventory("wr_StatLedger"));
		if (!ledger)
		{
			if (!create) return null;
			ledger = wr_StatLedger(pawn.GiveInventoryType("wr_StatLedger"));
			if (!ledger) return null;
		}
		if (k && !mine) KeepStart(k, pawn, ledger);

		for (int i = ledger.mStats.Size() - 1; i >= 0; --i)
		{
			if (ledger.mStats[i].wpn == null) ledger.mStats.Delete(i);
		}

		for (int i = 0; i < ledger.mStats.Size(); ++i)
		{
			if (ledger.mStats[i].wpn == w)
			{
				if (k) KeepGun(k, w, ledger.mStats[i]);
				return ledger.mStats[i];
			}
		}

		if (!create) return null;

		let s = new("wr_WeaponStats");
		s.wpn = w;
		ledger.mStats.Push(s);
		if (k) KeepGun(k, w, s);
		return s;
	}

	// The per-CLASS counterpart. Keyed by the weapon's class name rather
	// than by an object reference, so unlike the instance records these are
	// never pruned -- the whole point is that they outlive the gun.
	static play wr_ClassStats ClassStatsFor(PlayerPawn pawn, Name cls, bool create)
	{
		if (!pawn || cls == 'None') return null;

		// RECORDS BY POINTER (see RSQWR_StatKeep). A class's record is never taken off the ledger's list, so one kept for
		// this ledger is still the one.
		let k = RSQWR_StatKeep(Service.Find("RSQWR_StatKeep"));
		bool mine = k && k.pawn == pawn && k.ledger && k.ledger.Owner == pawn;
		if (mine)
		{
			if (k.c0 == cls && k.cs0) return k.cs0;
			if (k.c1 == cls && k.cs1) return k.cs1;
		}

		wr_StatLedger ledger = null;
		if (mine) ledger = k.ledger;
		else ledger = wr_StatLedger(pawn.FindInventory("wr_StatLedger"));
		if (!ledger)
		{
			if (!create) return null;
			ledger = wr_StatLedger(pawn.GiveInventoryType("wr_StatLedger"));
			if (!ledger) return null;
		}
		if (k && !mine) KeepStart(k, pawn, ledger);

		for (int i = 0; i < ledger.mClassStats.Size(); ++i)
		{
			if (ledger.mClassStats[i].cls == cls)
			{
				if (k) KeepClass(k, cls, ledger.mClassStats[i]);
				return ledger.mClassStats[i];
			}
		}

		if (!create) return null;

		let c = new("wr_ClassStats");
		c.cls = cls;
		ledger.mClassStats.Push(c);
		if (k) KeepClass(k, cls, c);
		return c;
	}
}

// The EventHandler doing the actual watching. Its own file and its own
// class because it shares no state with wr_Rig, and folding an unrelated
// concern into an already-large class would only cost readability.
class wr_StatEvents : EventHandler
{
	// How many tics an ammo-drain-detected shot's hit-credit window stays
	// open. Generous enough for a slow projectile's travel time, short
	// enough that an unrelated later hit on the same target doesn't get
	// mistaken for this shot's result.
	const HIT_WINDOW    = 12;

	// Beyond this many tics since the last shot, a fresh one is treated as
	// the start of a new firing pattern rather than a continuation of the
	// old one -- so a rate-of-fire reading does not average in the pause
	// between one engagement and the next.
	const ROF_WINDOW    = 105;
	const TRIG_WINDOW   = 10;      // a trigger let go this many tics ago still fired it (a charge, a burst)
	const MOVE_WINDOW   = 20;      // rounds went from pile to pile this many tics ago: he is reloading
	const FLY_WINDOW    = 350;     // the longest a missile's shot is remembered
	const SENT_WINDOW   = 12;      // a missile seen this long after a shot is that shot's

	// How long a hand's last-fire timestamp stays eligible to explain a
	// kill or a hit. Past this, neither hand gets credit -- see the file
	// header on why undercounting beats guessing.
	// 70, not 35: with shot stamping now synchronous for hitscan (see
	// syncFire) this only has to cover a projectile's flight, and 35 tics
	// is a rocket landing within 700 units -- two rooms. Kills further out
	// were being dropped.
	const ATTRIB_WINDOW = 70;

	private static double cv(Name name, double fallback)
	{
		let c = RSQWR_CvKeep.Find(name);
		return c ? c.GetFloat() : fallback;
	}

	// (work order item 11, 2026-12-23: asked every tic and at every hit, death and spawn in the level; the setting is found
	// once and read from its own object, wr_inspect.zs cvAt's reason. The same value at the same moment.)
	transient CVar pcTrack;
	private bool active()
	{
		if (!pcTrack) pcTrack = RSQWR_CvKeep.Find("wr_stats_track");
		return pcTrack ? pcTrack.GetFloat() > 0.0 : true;
	}

	// SHOT DETECTION. Not hooked off any weapon's own fire state -- there
	// is no such hook that works identically across nine mods with nothing
	// in common -- so this watches the one thing every ammo-using weapon
	// shares: its ammo pool getting smaller. A decrease big enough to be a
	// reload rather than a shot is folded into the new baseline and NOT
	// counted -- the same undercount-over-misattribute rule as everywhere
	// else in this file.
	override void WorldTick()
	{
		if (!active()) return;
		if (!playeringame[consoleplayer] || !players[consoleplayer].mo) return;

		let pawn = players[consoleplayer].mo;
		if (!pawn.player) return;

		// WHICH HAND, passed in, because the ammo pool cannot say.
		//
		// Weapon.Ammo1 points at the player's single Inventory item of that ammo
		// class, so two weapons sharing a pool -- pistol and chaingun, shotgun and
		// SSG, plasma and BFG, or any two copies of the same gun, which is the
		// flagship case of a dual-wield rig -- read the identical drain and BOTH
		// conclude they fired. Both then stamp the same lastFireTic, attribution
		// sees tA == tB and fails closed on every damage, death and marker event
		// after it, so kills, hits and headshots sat at zero forever while SHOTS
		// counted double. Audit finding #32.
		trackFire(pawn, pawn.player.ReadyWeapon,  false);
		trackFire(pawn, pawn.player.OffhandWeapon, true);
	}

	// THE DRAIN IS POLLED BEFORE ANY CREDIT IS GIVEN. P_PlayerThink runs
	// before WorldTick in this engine, and a hitscan weapon depletes its
	// ammo and lands its damage inside that same call -- so every damage,
	// death and headshot-marker event of a hitscan shot used to arrive
	// while lastFireTic still described the PREVIOUS shot. The first shot
	// after a pause credited nothing, the pistol never landed inside its
	// own 12-tic window (ACC 0% forever), and the shotgun and SSG, whose
	// refire is longer than the attribution window, were never credited a
	// hit, a kill or a pellet at all. trackFire rebases the ammo baseline
	// on every call, so the WorldTick poll that follows sees no second
	// drain and nothing is counted twice.
	private void syncFire(PlayerPawn pawn)
	{
		if (!pawn || !pawn.player) return;
		trackFire(pawn, pawn.player.ReadyWeapon,  false);
		trackFire(pawn, pawn.player.OffhandWeapon, true);
	}

	// Barrels and other shootable props the player set off report the
	// player as the damage source. Their blasts are not the gun's damage.
	private static bool viaProp(WorldEvent e, PlayerPawn pawn)
	{
		return e.Inflictor && e.Inflictor != pawn && !e.Inflictor.bMissile && e.Inflictor.bShootable;
	}

	private void trackFire(PlayerPawn pawn, Weapon w, bool offhand)
	{
		if (!w) return;

		let s = wr_StatLedger.StatsFor(pawn, w, true);
		if (!s) return;

		// 2026-12-12 code read: A WEAPON WITH NO AMMO AT ALL never drains a pool, so it never "fired" below: fists,
		// chainsaw, sabers and other melee kept lastFireTic at 0, their KILLS and HITS rows never drew, and a gun in the
		// other hand fired within ATTRIB_WINDOW took their kills. For these the hand's own trigger is the shot: a press
		// counts one swing (and opens its hit window, as a shot does), and the stamp is kept fresh while it is held, so
		// the swing's damage, landing a few tics later, is credited to this hand rather than the other hand's last shot.
		if (!w.Ammo1 && !w.Ammo2)
		{
			int mb = pawn.player.cmd.buttons;
			bool held = offhand ? (mb & (BT_OFFHANDATTACK | BT_OFFHANDALTATTACK)) != 0
			                    : (mb & (BT_ATTACK | BT_ALTATTACK)) != 0;
			if (!held) return;
			if (s.lastFireTic < level.totaltime - 1)   // the press, not the hold (syncFire may poll twice in a tic)
			{
				s.shotsFired++;
				s.LvRoll(); s.lvShots++;
				let mcs = wr_StatLedger.ClassStatsFor(pawn, w.GetClassName(), true);
				if (mcs) mcs.shotsFired++;
				s.pendingHitUntilTic = level.totaltime + HIT_WINDOW;
				s.ShotNow(level.totaltime, FLY_WINDOW);
			}
			s.lastFireTic = level.totaltime;
			return;
		}

		int a1 = w.Ammo1 ? w.Ammo1.Amount : 0;
		int a2 = w.Ammo2 ? w.Ammo2.Amount : 0;

		// MAGAZINE CAPACITY, observed as a high-water mark -- see the field's
		// own note. Ammo2 is the magazine where a weapon has one; the check
		// against Ammo1 being a DIFFERENT item is what distinguishes a real
		// magazine from a weapon whose Ammo1 and Ammo2 are the same pool.
		// THE ALT-FIRE EXCLUSION, which this third copy never got.
		//
		// Ammo2 is overloaded: a magazine on one weapon, a separate alt-fire pool
		// on another. wr_Rig.hasMagazine is the authoritative test and adds
		// `if (hasAltFire(w)) return false;` for exactly that reason; wr_gunhud's
		// copy was fixed to match and says so in its own comment. This one stayed
		// in the pre-fix two-part form.
		//
		// The result is a MAG row whose two halves come from DIFFERENT pools --
		// the numerator through the three-part test (Ammo1) and the denominator
		// through this one (Ammo2) -- printing nonsense like "MAG 187 / 12":
		// 187 rounds over a capacity of 12 grenades. Audit finding #33.
		// (the weapon sets' guns are magazine guns with an alt fire: wr_Rig.setGun, 2026-12-05)
		bool mag = wr_Rig.hasMagazine(w);
		if (mag && a2 > s.magHigh) s.magHigh = a2;

		int btn = pawn.player.cmd.buttons;
		bool mainDown = (btn & (BT_ATTACK | BT_ALTATTACK)) != 0;
		bool offDown  = (btn & (BT_OFFHANDATTACK | BT_OFFHANDALTATTACK)) != 0;
		if (offhand ? offDown : mainDown) s.lastTrigTic = level.totaltime;
		bool trig = s.lastTrigTic > 0 && level.totaltime - s.lastTrigTic <= TRIG_WINDOW;
		int own = wr_Rig.setAsk(w, "wheel.rounds") - 1;         // -1: it is in the ammo items
		if (own > s.magHigh) s.magHigh = own;

		if (!s.seenAmmo || (own >= 0) != s.seenLoaded)
		{
			s.lastLoaded = own; s.seenLoaded = own >= 0;
			s.lastAmmo1 = a1;
			s.lastAmmo2 = a2;
			s.seenAmmo  = true;
			return;
		}

		// A weapon that was NOT polled last tic (holstered, on the wheel's
		// shelf, in nobody's hand) has a stale baseline: whatever another gun
		// spent from the shared pool since then would read as this one's
		// shot the moment it came back. Rebase, uncounted.
		bool continuous = (s.lastPollTic == level.totaltime) || (s.lastPollTic == level.totaltime - 1);
		s.lastPollTic = level.totaltime;
		if (!continuous)
		{
			s.lastLoaded = own;
			s.lastAmmo1 = a1;
			s.lastAmmo2 = a2;
			return;
		}

		int down1 = s.lastAmmo1 - a1;
		int down2 = s.lastAmmo2 - a2;
		int use1  = w.default.AmmoUse1 > 0 ? w.default.AmmoUse1 : 1;
		int use2  = w.default.AmmoUse2 > 0 ? w.default.AmmoUse2 : use1;   // the alt pool's own cost

		bool fired;
		if (own >= 0)
		{
			// it says what is in it: fewer than before, with this hand's trigger, is a shot. (A magazine taken out by hand, or a round racked out, has no trigger)
			fired = own < s.lastLoaded && trig;
			s.lastLoaded = own;
		}
		else
		{
			// one pile down as the other goes up: a reload, or a gun being emptied
			bool two = w.Ammo1 && w.Ammo2 && w.Ammo1 != w.Ammo2;
			if (two && ((down1 > 0 && down2 < 0) || (down2 > 0 && down1 < 0))) s.lastMoveTic = level.totaltime;
			bool moving = s.lastMoveTic > 0 && level.totaltime - s.lastMoveTic <= MOVE_WINDOW;
			// what it is loaded with, and, for a gun that also fires from the pile behind (Brutal Doom's No Reloading), that too
			bool less = mag ? down2 > 0 || (down1 > 0 && down2 == 0 && !moving) : down1 > 0 || down2 > 0;
			if (s.lastMoveTic == level.totaltime) less = false;
			// THIS HAND'S TRIGGER. Two guns on one pile both see it go down; the one whose trigger is held spent it.
			// FAILS OPEN when no trigger is down at all, for a mod that fires without the engine seeing a press: then it has to be the loaded pile, and the size of one shot.
			if (trig) fired = less;
			else if (!mainDown && !offDown && !moving) fired = mag ? down2 > 0 && down2 <= use2 * 2 : (down1 > 0 && down1 <= use1 * 2) || (down2 > 0 && down2 <= use2 * 2);
			else fired = false;
		}

		s.lastAmmo1 = a1;
		s.lastAmmo2 = a2;

		if (!fired) return;

		s.shotsFired++;
		s.LvRoll(); s.lvShots++;   // RSQ WH8

		// Fetched HERE rather than near the top of the function. It used to be
		// looked up alongside the time-held counter that was removed, and this
		// was the other user of that one lookup -- so deleting the counter took
		// the declaration with it and left this orphaned. It belongs next to the
		// increment that needs it anyway: the function returns before here on
		// every tic that is not a shot, so fetching it early asked the ledger
		// for a class entry thirty-five times a second to use it once.
		let cs = wr_StatLedger.ClassStatsFor(pawn, w.GetClassName(), true);
		if (cs) cs.shotsFired++;

		// A new shot closes the last one's pellet run and starts a fresh
		// count -- see pelletMax's note on why this is a floor.
		if (s.pelletRun > s.pelletMax) s.pelletMax = s.pelletRun;
		s.pelletRun = 0;

		s.pendingHitUntilTic = level.totaltime + HIT_WINDOW;
		if (s.earlyTic > 0 && level.totaltime - s.earlyTic <= 2)
		{
			s.hits++; s.lvHits++;
			if (cs) cs.hits++;
		}
		else s.ShotNow(level.totaltime, FLY_WINDOW);
		s.earlyTic = 0;

		if (s.lastFireTic > 0)
		{
			int dt = level.totaltime - s.lastFireTic;
			if (dt > 0 && dt <= ROF_WINDOW)
				s.rofEma = (s.rofEma <= 0.0) ? double(dt) : (s.rofEma * 0.75 + double(dt) * 0.25);
		}
		s.lastFireTic = level.totaltime;
	}

	// Which hand's weapon most plausibly caused a hit/kill/headshot landing
	// right now. See the file header -- this fails closed on ambiguity
	// rather than guessing.
	private static Weapon attributedWeapon(PlayerPawn pawn)
	{
		if (!pawn || !pawn.player) return null;

		Weapon a = pawn.player.ReadyWeapon;
		Weapon b = pawn.player.OffhandWeapon;

		wr_WeaponStats sa = a ? wr_StatLedger.StatsFor(pawn, a, false) : null;
		wr_WeaponStats sb = b ? wr_StatLedger.StatsFor(pawn, b, false) : null;

		int tA = sa ? sa.lastFireTic : 0;
		int tB = sb ? sb.lastFireTic : 0;

		if ((tA <= 0 && tB <= 0) || level.totaltime - max(tA, tB) > ATTRIB_WINDOW)
		{
			// nothing fired lately that was seen to: a gun whose mod takes the round after the bullet has gone. The one hand whose trigger is down
			bool ma = sa && sa.lastTrigTic > 0 && level.totaltime - sa.lastTrigTic <= TRIG_WINDOW;
			bool mb = sb && sb.lastTrigTic > 0 && level.totaltime - sb.lastTrigTic <= TRIG_WINDOW;
			if (ma == mb) return null;
			return ma ? a : b;
		}
		// 2026-12-12 code read: a tie used to fail closed, so two guns fired together (akimbo pistols, both triggers
		// held) stamped the same tic on every shot and neither ever got a kill or a hit. The trigger that is down now
		// breaks it; with both down (or neither) the main hand takes it, so the pair's stats are not lost outright.
		if (tA == tB)
		{
			int tb = pawn.player.cmd.buttons;
			bool mainDown = (tb & (BT_ATTACK | BT_ALTATTACK)) != 0;
			bool offDown  = (tb & (BT_OFFHANDATTACK | BT_OFFHANDALTATTACK)) != 0;
			if (offDown && !mainDown) return b;
			return a;
		}

		return (tA > tB) ? a : b;
	}

	// WHOSE MISSILE: written down as it appears, so a rocket that lands after he has put the launcher away is still the launcher's
	private Array<Actor> mFly;
	private Array<Weapon> mFlyGun;
	private Array<int> mFlyShot;         // the tic of the shot that sent it: a shotgun whose pellets are missiles fires one shot, and lands one hit
	private int mShot;                   // gunOf's other answer: that tic, 0 when it is not known
	private void noteMissile(Actor m, PlayerPawn pawn)
	{
		syncFire(pawn);
		Weapon w = attributedWeapon(pawn);
		wr_WeaponStats s = w ? wr_StatLedger.StatsFor(pawn, w, false) : null;
		if (!s || level.totaltime - s.lastFireTic > SENT_WINDOW) return;       // (a grenade out of his pocket, a rocket's own splinters: judged when they land, as ever)
		for (int i = mFly.Size() - 1; i >= 0; --i) if (!mFly[i] || !mFlyGun[i]) { mFly.Delete(i); mFlyGun.Delete(i); mFlyShot.Delete(i); }
		if (mFly.Size() > 200) { mFly.Delete(0); mFlyGun.Delete(0); mFlyShot.Delete(0); }
		mFly.Push(m); mFlyGun.Push(w); mFlyShot.Push(s.lastFireTic);
	}
	private Weapon gunOf(PlayerPawn pawn, Actor inflictor)
	{
		mShot = 0;
		if (inflictor && inflictor != pawn)
		{
			int i = mFly.Find(inflictor);
			if (i < mFly.Size() && mFlyGun[i] && mFlyGun[i].Owner == pawn) { mShot = mFlyShot[i]; return mFlyGun[i]; }
		}
		return attributedWeapon(pawn);
	}

	// RSQ (owner 2026-11-24: "brutaldoom itself has a headshot thing and we have feedback for them in visualrewards"):
	// Brutal Doom's head hits, as VisualRewards reads them (rsqthp/damnums/events.zs IsHead): your shot on a HeadHitbox
	// (brutal22test6 actors/MISC/Head_Sys.dec), or its 'Head' damage -- blood landing high runs ACS "Head_Shot" ->
	// Thing_Damage2(0, 30, "Head"), which has no source, so it goes to the gun you just fired. One per shot, however many
	// pellets reach the head. By name: no Brutal Doom, nothing matches.
	private void bdHeadshot(WorldEvent e)
	{
		if (!e.Thing || !playeringame[consoleplayer]) return;
		let pawn = PlayerPawn(players[consoleplayer].mo);
		if (!pawn || e.Thing == pawn) return;
		Name dt = e.DamageType;
		bool head = (dt == 'Head' || dt == 'MinorHead' || dt == 'Headshot' || dt == 'decaptate');
		if (head)
		{
			// sourced head damage must be yours; sourceless (the ACS route) is credited to a gun fired just now
			if (e.DamageSource && e.DamageSource != pawn && !wr_StatTracker.IsBDHead(e.DamageSource)) return;
		}
		else
		{
			// the source first (performance, 2026-11-27): this runs for every damage in the level, and IsBDHead looks its
			// class up by name; both tests only read, so which goes first changes nothing but the cost
			if (e.DamageSource != pawn || !wr_StatTracker.IsBDHead(e.Thing)) return;
		}
		syncFire(pawn);
		Weapon w = attributedWeapon(pawn);
		if (!w) return;
		let s = wr_StatLedger.StatsFor(pawn, w, true);
		if (!s || s.lastHsTic == level.maptime + 1) return;
		s.lastHsTic = level.maptime + 1;
		s.headshots++;
		let cs = wr_StatLedger.ClassStatsFor(pawn, w.GetClassName(), true);
		if (cs) cs.headshots++;
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		if (!active()) return;
		bdHeadshot(e);
		if (!e.DamageSource || !e.DamageSource.player) return;
		if (e.DamageSource.player != players[consoleplayer]) return;

		let pawn = PlayerPawn(e.DamageSource);
		if (!pawn) return;
		if (e.Thing == pawn) return;          // self-splash is not a landed shot
		if (viaProp(e, pawn)) return;         // a barrel's blast is not the gun's damage
		bool viaMissile = e.Inflictor && e.Inflictor.bMissile;

		syncFire(pawn);
		Weapon w = gunOf(pawn, e.Inflictor);
		if (!w) return;

		let s = wr_StatLedger.StatsFor(pawn, w, true);
		if (!s) return;

		// RS_HEADSHOTS' BONUS IS NOT A SECOND HIT, AND MUST NOT COUNT AS ONE.
		//
		// That mod cannot raise a headshot's damage in place -- WorldThing
		// Damaged fires AFTER DamageMobj has already applied the number -- so
		// it deals a separate immediate follow-up hit for the difference,
		// tagged 'HS_HeadshotBonus' (hs_detect.zs). That arrives here as its
		// own damage event, and counting it as its own sample would average
		// one headshot's total damage across two samples: a 30-damage hit
		// plus its 15-damage bonus reading as 22 per hit rather than the 45
		// it actually was -- the bonus would make the weapon look WEAKER.
		//
		// So the damage is added (it was really dealt) but the sample is not
		// (it was not a separate hit). Hits themselves need no such guard:
		// pendingHitUntilTic is consumed by the first event and cannot be
		// claimed twice.
		//
		// The range is recorded from the ORIGINAL hit only, for the same
		// reason: a bonus is part of one landed shot, not a second landing,
		// and folding it in as its own sample would put a 15-damage bonus
		// into the low end of a weapon whose real floor is 30.
		if (e.DamageType != 'HS_HeadshotBonus')
		{
			int d = e.Damage;
			if (d > 0)
			{
				if (s.damageSamples <= 0) { s.damageLow = d; s.damageHigh = d; }
				else
				{
					if (d < s.damageLow)  s.damageLow  = d;
					if (d > s.damageHigh) s.damageHigh = d;
				}
				s.damageSamples++;

				let cs = wr_StatLedger.ClassStatsFor(pawn, w.GetClassName(), true);
				if (cs)
				{
					if (cs.damageSamples <= 0) { cs.damageLow = d; cs.damageHigh = d; }
					else
					{
						if (d < cs.damageLow)  cs.damageLow  = d;
						if (d > cs.damageHigh) cs.damageHigh = d;
					}
					cs.damageSamples++;
				}
			}

			// PELLETS, counted as separate landings inside one shot's window
			// -- a floor on the true count, never the spread itself. Only
			// the original hits count; a headshot bonus would inflate a
			// single-pellet weapon to two.
			// THE SHOT'S OWN WINDOW, not the hit-credit token.
			//
			// pendingHitUntilTic is deliberately SINGLE USE -- the first damage
			// event that lands inside it takes the hit credit and closes it four
			// lines below. Sharing it here meant pellet one raised the count to 1
			// and shut the window, and pellets two through eight of the same blast
			// all failed this test. pelletRun could only ever hold 0 or 1, so the
			// PELLETS row never drew and DPS multiplied by one: a vanilla shotgun
			// read a seventh of its real damage, an SSG a twentieth.
			//
			// Measured against lastFireTic instead, which is the shot's own span
			// and is not consumed by anything. Audit finding #31.
			// Not for a missile: its impact and its splash on the same monster
			// are two events for one shot, and every other monster in the
			// blast is another -- a rocket read PELLETS 2+ and its DPS
			// multiplied by the crowd.
			// (2026-12-12 code read: not for a weapon with no ammo either; its stamp now stays fresh while its trigger
			// is held, so a held chainsaw's every bite would read as one more pellet.)
			if (!viaMissile && (w.Ammo1 || w.Ammo2) && level.totaltime <= s.lastFireTic + HIT_WINDOW)
				s.pelletRun++;
		}

		// A projectile's credit lasts its flight (ATTRIB_WINDOW); hitscan's
		// stays short so an unrelated later hit on the same target is not
		// mistaken for this shot's.
		int hitWin = viaMissile ? ATTRIB_WINDOW : HIT_WINDOW;
		bool again = viaMissile ? mShot == 0 && e.Inflictor == s.lastInf : s.lastHitTic == level.totaltime;        // (its other pellets; the blast after the blow of one whose shot is not known)
		if (viaMissile) s.lastInf = e.Inflictor; else s.lastHitTic = level.totaltime;
		bool landed = !again && s.HitNow(level.totaltime, hitWin, mShot);
		if (!again && !landed && !viaMissile && mShot == 0 && (w.Ammo1 || w.Ammo2) && s.lastTrigTic > 0 && level.totaltime - s.lastTrigTic <= 1) s.earlyTic = level.totaltime;
		if (landed)
		{
			s.hits++;
			s.LvRoll(); s.lvHits++;   // RSQ WH8
			s.pendingHitUntilTic = 0;

			let cs = wr_StatLedger.ClassStatsFor(pawn, w.GetClassName(), true);
			if (cs) cs.hits++;
		}
	}

	override void WorldThingDied(WorldEvent e)
	{
		if (!active()) return;

		// THE ENGINE FILLS e.Thing AND e.Inflictor ONLY for a death (events.cpp
		// WorldThingDied; DamageSource is a thingdamaged-only field), so the
		// old `!e.DamageSource` bail returned on every death and KILLS read 0
		// for every weapon, forever. AActor::Die sets the victim's target to
		// the source just before firing the hook, and a missile's target is
		// its shooter, so the killer is recoverable from what does arrive.
		Actor src = e.DamageSource;
		if (!src && e.Thing) src = e.Thing.target;
		if ((!src || !src.player) && e.Inflictor)
			src = e.Inflictor.player ? e.Inflictor : e.Inflictor.target;
		if (!src || !src.player) return;
		if (src.player != players[consoleplayer]) return;

		let pawn = PlayerPawn(src);
		if (!pawn || e.Thing == pawn) return;
		if (viaProp(e, pawn)) return;         // a barrel the player set off is not a gun kill

		syncFire(pawn);
		Weapon w = gunOf(pawn, e.Inflictor);
		if (!w) return;

		let s = wr_StatLedger.StatsFor(pawn, w, true);
		if (s) { s.kills++; s.LvRoll(); s.lvKills++; }   // RSQ WH8

		let cs = wr_StatLedger.ClassStatsFor(pawn, w.GetClassName(), true);
		if (cs) cs.kills++;
	}

	override void WorldThingSpawned(WorldEvent e)
	{
		// (performance 2026-11-27: the class tested by name first, no string built; the setting only for a marker)
		if (!e.Thing) return;
		if (e.Thing.bMissile)
		{
			let me = players[consoleplayer].mo;
			if (me && e.Thing.target == me && active()) noteMissile(e.Thing, me);
			return;
		}
		if (e.Thing.GetClassName() != 'HS_Marker') return;
		if (!active()) return;
		if (!playeringame[consoleplayer] || !players[consoleplayer].mo) return;

		let pawn = players[consoleplayer].mo;
		syncFire(pawn);
		Weapon w = attributedWeapon(pawn);
		if (!w) return;

		let s = wr_StatLedger.StatsFor(pawn, w, true);
		if (s) s.headshots++;

		let cs = wr_StatLedger.ClassStatsFor(pawn, w.GetClassName(), true);
		if (cs) cs.headshots++;
	}

	// Lazy-grant covers the general case (StatsFor grants on first use),
	// but granting here too means a fresh player pawn already carries the
	// ledger before the first shot rather than creating it mid-tick.
	override void PlayerSpawned(PlayerEvent e)   { grantLedger(e.PlayerNumber); }
	override void PlayerEntered(PlayerEvent e)   { grantLedger(e.PlayerNumber); }

	private void grantLedger(int pnum)
	{
		if (!multiplayer && !active()) return;      // (a netgame: an item is every machine's, whatever this one's setting)
		if (pnum < 0 || pnum >= MAXPLAYERS || !playeringame[pnum] || !players[pnum].mo) return;
		if (players[pnum].mo.FindInventory("wr_StatLedger") != null) return;
		players[pnum].mo.GiveInventoryType("wr_StatLedger");
	}
}

// Public read API for the sheet -- zscript.zs's buildSheetRows() calls
// into this exactly the way it calls into every wr_CompatXxx file, even
// though this one reads the wheel's OWN tracked state rather than another
// mod's fields.
class wr_StatTracker
{
	private static double cv(Name name, double fallback)
	{
		let c = RSQWR_CvKeep.Find(name);
		return c ? c.GetFloat() : fallback;
	}

	// PLAY-SCOPED, and everything that calls into it has to be too --
	// wr_StatLedger.StatsFor ultimately touches FindInventory/
	// GiveInventoryType, which are live-game-state operations the compiler
	// will not let a data-scope function (this class's default, since it
	// is a plain Object, not an Actor) reach. Every other compat file in
	// this mod avoids the question entirely by only ever calling clearscope
	// reflection natives (Level.GetFieldInt and friends) -- this is the
	// first one that needs an actual inventory search, so it is the first
	// one that needs the keyword.
	private static play wr_WeaponStats lookup(Weapon w)
	{
		if (!w || !w.Owner || cv("wr_stats_track", 1.0) <= 0.0) return null;
		let pawn = PlayerPawn(w.Owner);
		if (!pawn) return null;
		return wr_StatLedger.StatsFor(pawn, w, false);
	}

	// FOUND, KILLS, SHOTS FIRED, HITS. Found only once at least one shot
	// has actually been detected -- a weapon that has never fired showing
	// "KILLS 0 SHOTS 0 ACC 0%" is noise, not information.
	static play bool, int, int, int BasicsOf(Weapon w)
	{
		let s = lookup(w);
		if (!s || s.shotsFired <= 0) return false, 0, 0, 0;
		return true, s.kills, s.shotsFired, s.hits;
	}

	// FOUND, LOW, HIGH. A range rather than an average -- see damageLow's
	// own note. low == high is a weapon that has only ever landed one value,
	// which is either a fixed-damage weapon or one that has not been fired
	// enough to find its spread; the caller prints a single number for that
	// case rather than "12-12".
	// RSQ WH8: kills, shots, hits this visit to this level (found = the gun is tracked at all)
	static play bool, int, int, int LevelBasicsOf(Weapon w)
	{
		let s = lookup(w);
		if (!s) return false, 0, 0, 0;
		s.LvRoll();
		return true, s.lvKills, s.lvShots, s.lvHits;
	}

	static play bool, int, int DamageOf(Weapon w)
	{
		let s = lookup(w);
		if (!s || s.damageSamples <= 0) return false, 0, 0;
		return true, s.damageLow, s.damageHigh;
	}

	// FOUND, CAPACITY. The observed high-water load -- see magHigh's note on
	// why the ammo class's own MaxAmount is the wrong number.
	static play bool, int MagazineOf(Weapon w)
	{
		let s = lookup(w);
		if (!s || s.magHigh <= 0) return false, 0;
		return true, s.magHigh;
	}

	// FOUND, AT-LEAST-N. A floor, never the real pellet count -- only
	// reported once more than one hit has ever landed from a single shot,
	// since "at least 1" is true of every weapon in the game and says
	// nothing.
	static play bool, int PelletsOf(Weapon w)
	{
		let s = lookup(w);
		if (!s) return false, 0;
		int best = s.pelletMax > s.pelletRun ? s.pelletMax : s.pelletRun;
		if (best < 2) return false, 0;
		return true, best;
	}

	// PER-CLASS HISTORY -- what guns of this KIND have done for you, as
	// opposed to what this particular one has. The answer for a weapon lying
	// on the floor, which by definition has no history of its own.
	//
	// FOUND, KILLS, SHOTS, HITS.
	//
	// NOTE: nothing calls this. It is kept because it is the only reader
	// written for a weapon NOBODY OWNS -- the case a floor pickup needs --
	// and that is worth having ready. Delete it if that never lands.
	static play bool, int, int, int ClassHistoryOf(Weapon w)
	{
		if (!w || cv("wr_stats_track", 1.0) <= 0.0) return false, 0, 0, 0;

		// Deliberately NOT w.Owner -- this is the reader that has to work for
		// a weapon nobody owns. The console player's own ledger is the one
		// being asked, about a class, so the weapon's ownership is irrelevant.
		if (!playeringame[consoleplayer] || !players[consoleplayer].mo) return false, 0, 0, 0;
		let pawn = players[consoleplayer].mo;

		let c = wr_StatLedger.ClassStatsFor(pawn, w.GetClassName(), false);
		if (!c || c.shotsFired <= 0) return false, 0, 0, 0;
		return true, c.kills, c.shotsFired, c.hits;
	}

	// FOUND, SHOTS PER SECOND. 35.0 is Doom's fixed tic rate.
	static play bool, double RofOf(Weapon w)
	{
		let s = lookup(w);
		if (!s || s.rofEma <= 0.0) return false, 0.0;
		return true, 35.0 / s.rofEma;
	}

	// FOUND(mod loaded), COUNT. Found means "Headshots is loaded", not
	// "this weapon has landed one" -- shown at zero once the mod is
	// present, same honesty rule as every other conditional row on the
	// sheet: present-but-zero is real information, absent is not.
	static clearscope bool IsBDHead(Actor a)
	{
		if (!a) return false;
		Name hn = "HeadHitbox";
		class<Actor> bc = hn;
		return bc && a is bc;
	}

	static play bool, int HeadshotsOf(Weapon w)
	{
		if (!w || !w.Owner || cv("wr_stats_track", 1.0) <= 0.0) return false, 0;
		if (Object.FindClass("HS_Marker") == null && Object.FindClass("HeadHitbox") == null) return false, 0;

		let pawn = PlayerPawn(w.Owner);
		if (!pawn) return false, 0;

		let s = wr_StatLedger.StatsFor(pawn, w, false);
		return true, s ? s.headshots : 0;
	}
}
