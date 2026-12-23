// RSQ Grenade -- THE HANDLING. Brutal Doom VR's way (the owner's BD22 VR Reloaded grenade, rsg/grenade.zs, his
// code, ported to this pack's own weapon), plus the teeth from his RS_Grenade (rs_vrgrenade.zs):
//   1. the OTHER hand's trigger takes the RING and pulls it away: the pin is out. Bring that hand back to the top and
//      take the ring again: the pin goes back in. (2026-12-14 07:12 to 15:13 a grenade drawn into the OFF hand had its
//      ring taken by the main hand's grip or Use; owner 15:13: "offhand grenade to mouth is super unreliable", the grenade
//      is the main hand's again, and that grab is gone. Since 17:22 RSQ Tactical Rig's grenade spot sits beside its ammo
//      pouch and only the main hand takes a grenade there: "mainhand grabs grenade and offhand grabs ammo".)
//   2. the holding hand's TRIGGER or ALT FIRE is your squeeze on the spoon (either held is the squeeze, both up the
//      let-go; 2026-11-09, Local below). Let go while swinging: thrown, at the speed and direction of the
//      swing. Let go while still: the spoon flies off and the fuse is lit in your hand (cooking). Squeeze and let go
//      again to throw it. With the pin still in, alt fire cycles the grenade kinds instead (THE KINDS below).
//   3. cook too long and it goes off in your hand.
//   4. THE FACE ROUTE (RS_Grenade): squeeze and hold the grenade at your mouth for a moment: you pull the pin with
//      your teeth (2026-11-03: the mouth measured from the headset, the trigger or a gripped squeeze; Face below).
//      Once the pin is out the hand has to have been clear of your mouth (the far radius) before it can take another;
//      letting go re-arms it too (RS_Grenade's own rule).
//   5. THE FUSE YOU CAN SEE: while the fuse burns the grenade flashes red, faster and faster, with a tick each flash
//      (RS_Grenade's README; the tick is its GPIN, the flash its idea, built here).
//
// THE GEOMETRY IS BRUTAL DOOM VR'S, so the ring is where it is drawn: the grenade is drawn with BD22 VR's own
// placement of nade.md3 (MODELDEF.txt, its HandGrenades block, lane B's fit_nade.py), and the ring and the body
// centre are BD22 VR's measured points in the holding hand's frame (cm forward, left, up of the controller).
//
// NETPLAY, THE SERIES' WAY: the hands are read on the console player's machine only (the engine writes the VR pose
// fields for the camera player alone), and what they decide travels as network events (rsqgn_pin, rsqgn_unpin,
// rsqgn_cook, rsqgn_at / rsqgn_v / rsqgn_throw). Everything that follows -- the pin state, the fuse, the cook-off,
// the throw -- runs from those events on every machine alike.
//
// THE THROW IS THE HAND'S OWN MOTION, measured the way the throws that work on the owner's PC VR measure it (BD22 VR
// Reloaded rsg/grenade.zs Swing, RSQ ShieldSaw pose.zs ThrowVel; 2026-11-09, below at Sample): the hand relative to
// the pawn, turned by the pawn's yaw into the body's frame (walking and turning are no swing), the fastest 2-tic
// window of the last seven tics, turned back into the world.
//
// STANDS DOWN with Brutal Doom VR Reloaded (its RSG_Handler, looked up by a String at run time: a quoted class name
// is resolved when the script compiles and would break this pack without Brutal Doom): then nothing here runs, and
// BD22 VR's own grenade does everything -- unless Replace BD Grenade (rsqgn_replace_bd) is on: then this
// pack runs, and BD22 VR stands its own grenade down on reading that cvar by name (Active, ReplacesBD).

class RSQGN_Geo play
{
	static bool InVR(PlayerPawn pmo)
	{
		return pmo && pmo.player && pmo.player.PlayInVR && pmo.OverrideAttackPosDir;
	}

	static Vector3 Pos(PlayerPawn pmo, int h) { return h == 0 ? pmo.AttackPos : pmo.OffhandPos; }

	// THE ENGINE'S FIXED EYE HEIGHT (owner 2026-11-11, design/rigtest_2026-11-10/RESULTS_DOWNSHOT.md). With
	// vr_crouch_use_button on, QuestZDoom 17.3 places the eyes and the hands at viewz + the headset's height - a height it
	// caches ONCE (hw_openxrdevice.cpp:158-170, getDoomPlayerHeightWithoutCrouch: the pawn's ViewHeight at its first
	// frame). RSQ SlowMo's DOWN scales the pawn's ViewHeight to 40% while you are down, so pmo.ViewHeight is not that number
	// then; the pawn class's default (pmo.Default) is, crouched or not. A crouch still reaches the eyes through viewz. Code only, not shown.
	static clearscope double StandEyeHeight(PlayerPawn pmo) { return pmo ? pmo.Default.ViewHeight : 41.0; }

	static double Ps(PlayerPawn pmo)
	{
		double ps = pmo.Level.pixelstretch;
		return ps > 0 ? ps : 1.2;
	}

	static double Vu()
	{
		double v = vr_vunits_per_meter;
		return v > 0 ? v : 34;
	}

	// a unit direction of hand h's own frame (yaw 0 pitch 0 forward, yaw 90 left, pitch 90 up), the vertical squash
	// taken back out (BD22 VR rsvr/vrhand.zs HandDir / OffDir). The engine's pointer behind AttackDir is set only
	// while a frame renders; a pawn restored from a save thinks before its first frame (BD22 VR's save crash), so it
	// is only called while live.
	static Vector3 Dir(PlayerPawn pmo, int h, double yaw, double pitch)
	{
		Vector3 ap;
		if (!pmo.OverrideAttackPosDir) ap = (pmo.angle + yaw, pmo.pitch + pitch, 0);
		else ap = h == 0 ? pmo.AttackDir(pmo, pmo.angle + yaw, pmo.pitch + pitch) : pmo.OffhandDir(pmo, pmo.angle + yaw, pmo.pitch + pitch);
		double cp = cos(ap.y);
		Vector3 v = (cp * cos(ap.x), cp * sin(ap.x), -sin(ap.y) * Ps(pmo));
		double l = v.Length();
		return l > 0 ? v / l : (1, 0, 0);
	}

	// hand h's frame, cm (forward, left, up) -> a world offset from that controller (BD22 VR RSR_State.FromGun)
	static Vector3 FromHand(PlayerPawn pmo, int h, Vector3 cm)
	{
		Vector3 w = Dir(pmo, h, 0, 0) * cm.x + Dir(pmo, h, 90, 0) * cm.y + Dir(pmo, h, 0, 90) * cm.z;
		w *= Vu() / 100.0;
		w.z /= Ps(pmo);
		return w;
	}

	// a map-space vector's real length in metres (34 units a metre across, 34 / 1.2 up)
	static double Metres(PlayerPawn pmo, Vector3 v)
	{
		return (v.x, v.y, v.z * Ps(pmo)).Length() / Vu();
	}

	// YOUR REAL EYES, where the headset is, in the frame the engine places the hands in (2026-11-03, the teeth fix).
	// The hands are AttackPos.z = viewz - ViewHeight + (controller height + vr_height_adjust) * vu / ps
	// (hw_openxrdevice.cpp:595, gl_openvr.cpp GetHandTransform: the same on PC), so the eyes are the same with the
	// headset's height. player.viewz alone is the pawn's fixed eye (41 units, 1.45 m): 0.25 m under a 1.70 m headset,
	// more with vr_height_adjust (RSQ Tactical Rig cig.zs Eyes, BD22 VR rsq/scope.zs found the same). With
	// vr_crouch_use_button off the engine scales viewz to the headset already. No headset height read: viewz.
	static Vector3 Eyes(PlayerPawn pmo)
	{
		let p = pmo.player;
		double vz = p ? p.viewz : pmo.pos.z + pmo.height * 0.9;
		double hy = pmo.HmdPosition.y;
		if (p && hy > 0.3 && (vr_crouch_use_button))
		{
			vz += (hy + (vr_height_adjust)) * Vu() / Ps(pmo) - StandEyeHeight(pmo);
		}
		return (pmo.pos.x, pmo.pos.y, vz);
	}

	// metres forward along where you look and down from the eyes, in the head's frame (it turns and nods with the
	// headset; the pawn's yaw and pitch are the headset's in VR). RSQ Tactical Rig cig.zs FromEyes.
	static Vector3 FromEyes(PlayerPawn pmo, double fwd, double down)
	{
		double u = Vu();
		double hp = clamp(pmo.pitch, -89, 89);
		double horiz = fwd * cos(hp) - down * sin(hp);
		double vert = -fwd * sin(hp) - down * cos(hp);
		return Eyes(pmo) + (cos(pmo.angle) * horiz * u, sin(pmo.angle) * horiz * u, vert * u / Ps(pmo));
	}

	// room metres from pt to the segment a-b (map points)
	static double SegDist(PlayerPawn pmo, Vector3 pt, Vector3 a, Vector3 b)
	{
		double ps = Ps(pmo), u = Vu();
		Vector3 ab = b - a, ap = pt - a;
		ab = (ab.x, ab.y, ab.z * ps) / u;
		ap = (ap.x, ap.y, ap.z * ps) / u;
		double ll = ab dot ab;
		double t = ll > 0 ? clamp((ap dot ab) / ll, 0.0, 1.0) : 0.0;
		return (ap - ab * t).Length();
	}
}

// THE THROW is the series' ONE STANDARD THROW (throw.zs, RSQGN_Throw; owner approved 2026-12-07): the measurement, the
// speed rule, the too-slow line and the aim assist are all there.

class RSQGN_Handler : EventHandler
{
	// A SHORT IN-PLAY MESSAGE AS A TOAST (design/PRESENTATION_GUIDE.md 5, owner 2026-11-16 03:11): RSQ VisualRewards, by name,
	// GetInt "toast" "<kind>|<text>" (kind: health, armor, invuln, ammo, lives, up, down, info). True when it took it; no
	// VisualRewards (or one without toasts, answering 0) -> false, and the caller prints as before
	static bool Toast(Actor who, String kind, String text)
	{
		if (!who) return false;
		let it = RSQGN_Lookup.Find("RSQVR_Service");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSQVR_Service') return s.GetInt("toast", kind .. "|" .. text, 0, 0, who) > 0;
		return false;
	}

	// BD22 VR rsg/grenade.zs, measured there for the placement MODELDEF.txt copies (holding hand's frame, cm F L U)
	const RING_F = 3.45;
	const RING_L = 5.12;
	const RING_U = 5.06;
	const NADE_F = 2.77;
	const NADE_L = 4.23;
	const NADE_U = -1.97;
	const RING_GRAB = 12.0;		// cm round the ring the other hand can take it (BD22 VR)
	const PULL = 8.0;			// cm past that: the pin is out (BD22 VR)
	// THE MOUTH (the teeth, 2026-11-03): RSQ Tactical Rig's cigarette zone (cig.zs ZONE_*), from the lips (0.04 m
	// forward of the eyes, 0.06 under them) to just under the chin (0.08 forward, 0.19 under), in the head's frame;
	// in it when the controller, the drawn grenade or its ring is within rsqgn_mouth_r of that line
	const MOUTH_AF = 0.04;
	const MOUTH_AD = 0.06;
	const MOUTH_BF = 0.08;
	const MOUTH_BD = 0.19;
	const FACE_SLACK = 4;		// tics out of the zone (or off the squeeze) a hold forgives: a wobble is no restart

	// ---- the playsim's state (every machine, from the network events) ----
	bool armed[MAXPLAYERS];		// pin out
	bool spoon[MAXPLAYERS];		// spoon gone: the fuse burns in the hand
	int cookTic[MAXPLAYERS];
	int flashNext[MAXPLAYERS];
	int redUntil[MAXPLAYERS];
	bool amber[MAXPLAYERS];		// COOK SENSE 2: this flash is amber (the first half of the fuse)
	bool teethPin[MAXPLAYERS];	// TEETH (Gun Bonsai VR patch): this pin came out by the teeth
	int kind[MAXPLAYERS];		// THE KINDS (Gun Bonsai VR patch, kinds.zs): the one in the hand, RSQGN_Kind's number
	bool kindRead[MAXPLAYERS];	// this map's handler has taken the kept type back from the weapon (weapon.zs keptKind)
	// Sets the type and keeps it on the weapon, so the next map starts on it (owner 2026-11-27: "Keep my pick").
	void KeepKind(int n, int k)
	{
		kind[n] = k;
		if (!players[n].mo) return;
		let w = RSQGN_Grenade(players[n].mo.FindInventory("RSQGN_Grenade"));
		if (w) w.keptKind = k;
	}
	Vector3 throwAt[MAXPLAYERS], throwVel[MAXPLAYERS];

	// ---- the console player's hands (local) ----
	private transient bool ringHeld, grabPrev, faceReady, altPrev, squeezePrev, standNoted;
	private transient bool upKept;	// a let-go that came while a Wait ran, kept for when it ends (2026-12-14)
	private transient int faceTic, faceMiss, lastHand, waitUntil;
	private transient bool waitArmed, waitSpoon;
	private transient RSQGN_ThrowRelease rel;	// a let-go read a tic on (two when that pose came late): ONE STANDARD THROW
	private transient bool relSpoon;			// the spoon was already off when it was let go (a cooking grenade throws at any speed)

	// SHOOT THROWN GRENADES: the live missiles that are not this mod's own (projectiles are not in the blockmap, so a
	// grenade cannot find them by area); pruned each tic, kept only while a thrown grenade exists to be shot
	Array<Actor> missiles;
	Array<double> missLX, missLY, missLZ;	// ...where each was a tic ago (spawned: where it appeared); MissLast(i)
	Vector3 MissLast(int i) { return (missLX[i], missLY[i], missLZ[i]); }
	int nadeSerial;
	int quickAt[MAXPLAYERS];	// QUICK GRENADE: the tic the queued quick throw leaves (0: none)
	int quickFree[MAXPLAYERS];	// ...and the tic the next press is taken
	// (performance 2026-11-27: Active() -- a class looked up by name and two settings -- once a tic, not once a missile)
	private transient int actTic;
	private transient bool actNow;
	// ONE SPAWN HOOK (work order item 13, 2026-12-23; codereads/Grenade.md step 7: "one spawn hook for launchers and
	// ceiling watch: one name lookup in place of two, on every spawn"). Three handlers of this mod were each told every
	// spawn in the game: this one (Brutal Doom's own toss, the missiles a thrown grenade can be shot by), RSQGN_BDLaunchers
	// (sixteen class names compared one by one) and RSQGN_CeilWatch (its own table by name). The engine tells this one
	// alone now; it reads ONE table by the class's name (gnAns: what the class is to all three) and calls the other two
	// itself, in the order the engine called them (MAPINFO: this, the launchers, the ceiling watch), each only when the
	// class is one of its own. A thing one of them removes is not handed on, as before (a removed thing read as none).
	const GA_ASKED = 1;        // the class has been looked at
	const GA_TOSS = 2;         // Brutal Doom's HandGrenade
	const GA_SHOT = 4;         // a Brutal Doom launcher shot (RSQGN_BDLaunchers.IsShot)
	const GA_LOOK = 8;         // one of its drawing-only explosion actors (IsLook)
	const GA_CEIL = 0x300;     // the ceiling watch's answer for the name: 0 not asked, 0x100 its art, 0x200 not
	transient Map<Name, int> gnAns;
	transient RSQGN_BDLaunchers gnLaunch;
	transient RSQGN_CeilWatch gnCeil;
	transient bool gnLooked;
	override void WorldThingSpawned(WorldEvent e)
	{
		let a = e.Thing;
		if (!a) return;
		Name cn = a.GetClassName();
		int v = gnAns.GetIfExists(cn);
		if (!v)
		{
			v = GA_ASKED | (cn == 'HandGrenade' ? GA_TOSS : 0) | (RSQGN_BDLaunchers.IsShot(cn) ? GA_SHOT : 0)
				| (RSQGN_BDLaunchers.IsLook(a) ? GA_LOOK : 0);
			gnAns.Insert(cn, v);
		}
		if (!gnLooked)
		{
			gnLooked = true;
			gnLaunch = RSQGN_BDLaunchers(EventHandler.Find("RSQGN_BDLaunchers"));
			gnCeil = RSQGN_CeilWatch(EventHandler.Find("RSQGN_CeilWatch"));
		}
		if ((v & GA_TOSS) || a.bMissile) { GnSpawnedOwn(a); if (!a || a.bDestroyed) return; }
		if ((v & (GA_SHOT | GA_LOOK)) && gnLaunch) { gnLaunch.GnSpawned(a, (v & GA_SHOT) != 0); if (!a || a.bDestroyed) return; }
		if (gnCeil)
		{
			int k = (v & GA_CEIL) >> 8;
			int k2 = gnCeil.GnSpawned(a, k);
			if (k2 != k) gnAns.Insert(cn, (v & ~GA_CEIL) | (k2 << 8));
		}
	}
	private void GnSpawnedOwn(Actor a)
	{
		// TWO GRENADES ON BD22'S TOSS KEY (owner 2026-12-16 06:12: "why does our quick grenade fire two grenades with
		// bd22 loaded"). BD22 VR Reloaded puts its HandGrenades weapon away for this pack, but every BD22 weapon's own
		// User1 / TossGrenade state (DEFAULTWEAPON.dec:633) still throws a HandGrenade while GrenadeAmmo is left, on
		// the same +user1 press that QuickTick throws ours on (rig: one press, RSQGN_Ammo 2 to 1 and a HandGrenade out).
		// QuickTick's NoBDToss stops that state at its first frame; this is the backstop for a toss that throws on the
		// press itself (BD22's Purist toss): the HandGrenade is taken back as it leaves the hand, its GrenadeAmmo returned.
		if (a && a.GetClassName() == 'HandGrenade' && a.target && a.target.player && BDVR() && Active())
		{
			if (PFlag(a.target.player, "rsqgn_quick", true))
			{
				// by name at run time: BD22's class is not there to compile against without Brutal Doom (2026-12-16 06:4x: the
				// literal stopped the pack loading with WoS, GNRC and Babel)
				Name gn = 'GrenadeAmmo';
				class<Inventory> gc = gn;
				if (gc) a.target.GiveInventory(gc, 1);
				if (Debug(a.target.player)) Console.Printf("RSQGN quick t%d: BD22's own toss taken back (its GrenadeAmmo returned)", level.maptime);
				a.Destroy();
				return;
			}
		}
		if (!a || !a.bMissile || a is "RSQGN_Thrown" || a is "RSQGN_Bomblet") return;
		if (actTic != level.maptime + 1) { actTic = level.maptime + 1; actNow = Active(); }
		if (!actNow) return;
		// 2026-12-12 code read (performance): every missile in the game was listed (BD's and RSQ Gore's blood, casings and
		// casing smoke among them), then copied and pruned every tic, though the list is only read while a thrown grenade
		// exists. Now one is listed only while a grenade is out or about to be (Watching: thrown, pin out, or a quick
		// throw queued), so a missile fired as the throw begins is still there to shoot it.
		if (!Watching()) return;
		missiles.Push(a);
		missLX.Push(a.pos.x); missLY.Push(a.pos.y); missLZ.Push(a.pos.z);
	}
	void PruneMissiles()
	{
		for (int i = missiles.Size() - 1; i >= 0; i--)
			if (!missiles[i] || missiles[i].bDestroyed || !missiles[i].bMissile) { missiles.Delete(i); missLX.Delete(i); missLY.Delete(i); missLZ.Delete(i); }
	}

	// THE THROWN GRENADES THAT EXIST (performance, 2026-11-27). WorldTick, and every hitscan the console player fires
	// (ShotTest), walked a ThinkerIterator for RSQGN_Thrown -- the engine walks EVERY thinker in every list to find them,
	// thousands in a fight, every tic and every pellet -- while nearly always there is no thrown grenade at all. Each
	// RSQGN_Thrown puts itself here as it spawns (thrown.zs BeginPlay, which the engine calls inside every Spawn), and the
	// first ask after this handler is new or restored (a save, a hub: transient) fills it by one walk, so an empty list
	// means no RSQGN_Thrown exists and the walk would have found nothing. Only that "none" is used: when there are any, the
	// walk runs exactly as before, in the engine's order. TEST-ONLY comparator: scratchpad agents/gngrac/thrown_compare.zs.
	private transient Array<RSQGN_Thrown> thrownLive;
	private transient bool thrownBuilt;
	void NoteThrown(RSQGN_Thrown g) { if (g) thrownLive.Push(g); }
	bool AnyThrown()
	{
		if (!thrownBuilt)
		{
			thrownBuilt = true;
			thrownLive.Clear();
			let ti = ThinkerIterator.Create("RSQGN_Thrown");
			RSQGN_Thrown tg;
			while (tg = RSQGN_Thrown(ti.Next())) thrownLive.Push(tg);
		}
		for (int i = thrownLive.Size() - 1; i >= 0; i--) if (!thrownLive[i] || thrownLive[i].bDestroyed) thrownLive.Delete(i);
		return thrownLive.Size() > 0;
	}

	static RSQGN_Handler Get() { return RSQGN_Handler(RSQGN_CvKeep.Handler("RSQGN_Handler")); }

	// a grenade out or about to be (2026-12-12 code read): a thrown one, a pin out in a hand, or a quick throw queued
	bool Watching()
	{
		if (AnyThrown()) return true;
		for (int n = 0; n < MAXPLAYERS; n++) if (armed[n] || quickAt[n] > 0) return true;
		return false;
	}
	// a pin out in any hand (WorldTick's stand-down return)
	bool AnyArmed()
	{
		for (int n = 0; n < MAXPLAYERS; n++) if (armed[n]) return true;
		return false;
	}

	// Brutal Doom VR Reloaded is loaded (its own grenade stands down while Replace BD Grenade, rsqgn_replace_bd, is on: the
	// default since 11-16; with it off its grenade does everything and this pack does nothing: Active)
	static bool BDVR()
	{
		Name n = 'RSG_Handler';
		class<Object> c = n;
		return c != null;
	}

	// REPLACE BRUTAL DOOM'S GRENADE (rsqgn_replace_bd, on by default since 2026-11-16, owner; BUGS_1.0 item 21): on, this pack does not stand down for
	// BD22 VR Reloaded. BD22 VR reads the same cvar by name and stands ITS grenade down (CVARINFO.txt says the handshake).
	static bool ReplacesBD()
	{
		if (rsqgn_replace_bd) return true;
		// BD22 VR's own "Use RSQ Grenade Instead" row (rsg_rsq_nade) means the same thing from its side
		let bd = RSQGN_CvKeep.Find("rsg_rsq_nade");
		return bd && bd.GetBool();
	}

	static bool Active()
	{
		if (BDVR() && !ReplacesBD()) return false;
		return rsqgn_on;
	}

	// A GRENADE IN A HAND ALWAYS WORKS (owner 2026-11-09 17:41, PC VR with BD22 VR Reloaded: "there is no way to throw
	// grenades. I have it in hand, I pull pin ... and I can't throw it"). Standing down for BD22 VR used to switch the
	// WHOLE handling off -- the ring, the spoon, the throw (WorldTick and NetworkProcess returned at once) -- while a
	// grenade already carried (from a run with Replace BD Grenade on, a save, a pickup) still went into the
	// hand from slot 9: a dead grenade nothing could throw. Standing down now only means no grenades are handed out
	// (Equip) and BD22 VR's grenade stays; a player holding this one gets its full handling.
	static bool Held()
	{
		for (int n = 0; n < MAXPLAYERS; n++)
			if (playeringame[n] && players[n].mo && HandOf(players[n]) >= 0) return true;
		return false;
	}
	static bool Live() { return Active() || Held(); }

	static bool PFlag(PlayerInfo p, Name n, bool d) { let c = RSQGN_CvKeep.Get(n, p); return c ? c.GetBool() : d; }
	static double PNum(PlayerInfo p, Name n, double d) { let c = RSQGN_CvKeep.Get(n, p); return c ? c.GetFloat() : d; }
	static double SNum(Name n, double d) { let c = RSQGN_CvKeep.Find(n); return c ? c.GetFloat() : d; }
	static bool Debug(PlayerInfo p) { return PFlag(p, "rsqgn_debug", false); }

	// SHORT FUSE (Gun Bonsai VR patch): the Fuse row less 0.5 s a level, never under half a second
	static int FuseTics(Actor who = null)
	{
		double s = clamp(rsqgn_fuse, 0.5, 10.0);
		int lv = RSQGN_Upg.Lv(who, "ShortFuse");
		if (lv > 0) s = max(0.5, s - RSQGN_Upg.Num("ShortFuse.secs", lv, 0));
		return int(s * TICRATE);
	}

	// the flash: every period tics, red for half of it; the period runs from 16 tics with the whole fuse left down to 2
	// at the end, so the flashes come faster and faster
	static int FlashPeriod(int left, int total)
	{
		if (total <= 0) return 2;
		return clamp(2 + int(14.0 * left / total + 0.5), 2, 16);
	}

	// Which hand holds the grenade: 0 main, 1 off, -1 neither (or the main hand is switching away).
	static int HandOf(PlayerInfo p)
	{
		if (!p) return -1;
		if (p.OffhandWeapon is "RSQGN_Grenade") return 1;
		if (p.ReadyWeapon is "RSQGN_Grenade" && (p.PendingWeapon == WP_NOCHANGE || p.PendingWeapon == p.ReadyWeapon)) return 0;
		return -1;
	}

	// The held grenade's picture (weapon.zs A_RSQGNReady): 0 ring in, 1 pin out, 2 cooking, 3 cooking + red,
	// 4 cooking + amber (Cook Sense 2).
	static int KindOf(int n) { let h = Get(); return (h && n >= 0 && n < MAXPLAYERS) ? h.kind[n] : 0; }
	static int HeldFrame(int n)
	{
		let h = Get();
		if (!h || n < 0 || n >= MAXPLAYERS || !h.armed[n]) return 0;
		if (!h.spoon[n]) return 1;
		if (level.maptime >= h.redUntil[n]) return 2;
		return h.amber[n] ? 4 : 3;
	}
	// COOK SENSE 2 (Gun Bonsai VR patch): with this much of the fuse left the flash is amber, after it red
	static bool AmberAt(Actor who, int left, int total)
	{
		return total > 0 && left * 2 > total;   // always (owner 2026-11-27; was Cook Sense 2)
	}

	// ---- the playsim ----------------------------------------------------------------------------------------------

	override void WorldLoaded(WorldEvent e)
	{
		// a new map starts clean (BD22 VR's quiet put-away): the pin goes back in, nothing is spent
		if (e.IsSaveGame) return;
		for (int n = 0; n < MAXPLAYERS; n++) Reset(n);
	}

	override void PlayerEntered(PlayerEvent e) { Equip(e.PlayerNumber); }
	override void PlayerRespawned(PlayerEvent e) { Equip(e.PlayerNumber); }

	// The grenade and a few to start with (rsqgn_start, 3), once: a player who has it already (carried from the last
	// map) gets nothing. With Brutal Doom VR loaded, only while Replace BD Grenade is on (the default).
	void Equip(int n)
	{
		if (!Active() || n < 0 || n >= MAXPLAYERS || !playeringame[n]) return;
		let pmo = players[n].mo;
		if (!pmo || pmo.FindInventory("RSQGN_Grenade")) return;
		pmo.GiveInventory("RSQGN_Grenade", 1);
		int want = clamp(int(double(rsqgn_start)), 0, 8);
		int have = pmo.CountInv("RSQGN_Ammo");
		if (want > have) pmo.GiveInventory("RSQGN_Ammo", want - have);
		if (Debug(players[n])) Console.Printf("RSQGN equip p%d: grenade + %d (start %d)", n, pmo.CountInv("RSQGN_Ammo"), want);
	}

	void Reset(int n)
	{
		armed[n] = false;
		spoon[n] = false;
		teethPin[n] = false;
		redUntil[n] = 0;
		flashNext[n] = 0;
	}

	// THE MENU'S GUN BONSAI VR GATING (RSQGN_Service GetIntUI, upg.zs): the console player's Skeet Window level, asked once a
	// second here in play (ui code cannot ask Gun Bonsai VR); and how many grenade kinds they have learned
	transient int menuSkeet, menuKinds, menuTic;
	void MenuRefresh()
	{
		if (menuTic > 0 && level.maptime >= menuTic && level.maptime < menuTic + 35) return;
		menuTic = max(level.maptime, 1);
		let mo = players[consoleplayer].mo;
		menuSkeet = RSQGN_Upg.Lv(mo, "SkeetWindow");
		menuKinds = 0;
		for (int k = RSQGN_Kind.FRAG + 1; k < RSQGN_Kind.COUNT; k++) if (RSQGN_Upg.Lv(mo, RSQGN_Kind.Node(k)) >= 1) menuKinds++;
	}

	override void WorldTick()
	{
		MenuRefresh();
		// 2026-12-12 code read: standing down for BD22 VR, Live() is only "a grenade in a hand"; switching away with the
		// pin out made HandOf -1 that very tic, so this returned before the loop below could drop the lit grenade at the
		// feet -- armed and the spoon stayed set with an old cook tic, and the grenade went off in the hand the next time
		// it was selected. A pin still out keeps the tic running until that loop has dropped it or put the pin back.
		if (!Live() && !AnyArmed()) return;
		// SHOOT THROWN GRENADES, projectiles: at the end of the tic every thing has moved, so each grenade's path this tic
		// (Prev to Pos) is tested against each missile's (RSQGN_Thrown.ShotByMissile, swept)
		{
			bool open = missiles.Size() > 0 && RSQGN_Slow.CanShoot();
			// 2026-12-12 code read (performance): the grenades are the list AnyThrown keeps (every RSQGN_Thrown, in the
			// order they were spawned: the engine's thinker order), not a walk of every thinker each tic a grenade is out
			if (AnyThrown())	// none in the world: nothing to test (performance, 2026-11-27)
			{
				for (int j = 0; j < thrownLive.Size(); j++)
				{
					let tg = thrownLive[j];
					if (!tg || tg.bDestroyed) continue;
					if (!tg.lastSet) { tg.lastPos = tg.pos; tg.lastSet = true; }
					if (open && !tg.boomed && tg.age >= RSQGN_Thrown.SHOT_GRACE) tg.ShotByMissile();
					tg.lastPos = tg.pos;
				}
			}
			// (2026-12-12 code read: the copy and the prune only while a grenade is out or about to be; at other times the
			// list is emptied, so no missile keeps a stale "a tic ago" for a later grenade's swept test)
			if (Watching())
			{
				for (int i = 0; i < missiles.Size(); i++) if (missiles[i]) { missLX[i] = missiles[i].pos.x; missLY[i] = missiles[i].pos.y; missLZ[i] = missiles[i].pos.z; }
			}
			else if (missiles.Size()) { missiles.Clear(); missLX.Clear(); missLY.Clear(); missLZ.Clear(); }
		}
		PruneMissiles();	// after the test: a missile that burst in this tic's movement still had its path tested
		if (Active()) QuickTick();
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n]) continue;
			let p = players[n];
			let pmo = p.mo;
			if (!pmo) continue;
			int h = HandOf(p);
			if (h < 0 || pmo.health <= 0)
			{
				// switched away (or died) with the pin out: a lit fuse is DROPPED AT YOUR FEET and goes off when its fuse ends
				// (C8, owner 11-16: "Drop it at my feet"; it went off in the hand, at your body); a held spoon goes back in
				if (armed[n] && spoon[n]) DropLive(pmo, n, pmo.health <= 0 ? "died with it lit" : "switched away with it lit");
				else if (armed[n]) Reset(n);
				continue;
			}
			if (spoon[n])
			{
				int cooked = level.maptime - cookTic[n];
				if (cooked < 0) { cookTic[n] = level.maptime; cooked = 0; }	// BD22 VR: re-base, never latch
				int fuse = FuseTics(pmo);
				if (cooked >= fuse) { Boom(pmo, n, "cooked too long"); continue; }
				Flash(pmo, n, fuse - cooked, fuse);
				// COOK SENSE 1 (Gun Bonsai VR patch): a tick in the holding hand at each second of the fuse
				if (cooked > 0 && cooked % TICRATE == 0) RSQGN_Buzzer.Start(pmo, h, 0.35, 3);   // always (owner 2026-11-27; was Cook Sense 1)
			}
			// the last grenade gone: the hand gets something else (BD22 VR 1.12: an empty grenade hand vanished)
			if (!armed[n] && pmo.CountInv("RSQGN_Ammo") <= 0) Empty(pmo, h);
		}
		if (level.maptime % 17 == 0) for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n] || !players[n].mo) continue;
			Carry(players[n].mo);
			if (!kindRead[n])
			{
				let kw = RSQGN_Grenade(players[n].mo.FindInventory("RSQGN_Grenade"));
				if (kw) { kindRead[n] = true; kind[n] = kw.keptKind; }
			}
			if (!RSQGN_Kind.Owns(players[n].mo, kind[n])) KeepKind(n, RSQGN_Kind.FRAG);	// a kind no longer learned
		}
		let cp = players[consoleplayer].mo;
		if (playeringame[consoleplayer] && cp) Local(cp);
	}

	// BANDOLIER (Gun Bonsai VR patch): the carry 8 + 2 a level, a backpack doubling whatever it is. Without the patch
	// the ammo's own 8 / 16, untouched.
	static void Carry(PlayerPawn pmo)
	{
		if (!RSQGN_Upg.On()) return;
		let am = Ammo(pmo.FindInventory("RSQGN_Ammo"));
		if (!am) return;
		int lv = RSQGN_Upg.Lv(pmo, "Bandolier");
		int cap = am.Default.MaxAmount + (lv > 0 ? int(RSQGN_Upg.Num("Bandolier.carry", lv, 0)) : 0);
		if (pmo.FindInventory("BackpackItem", true)) cap *= 2;
		am.MaxAmount = cap;
		am.BackpackMaxAmount = max(am.BackpackMaxAmount, cap);
	}

	void Flash(PlayerPawn pmo, int n, int left, int total)
	{
		if (level.maptime < flashNext[n]) return;
		int per = FlashPeriod(left, total);
		redUntil[n] = level.maptime + max(1, per / 2);
		flashNext[n] = level.maptime + per;
		amber[n] = AmberAt(pmo, left, total);
		pmo.A_StartSound("rsqgn/tick", CHAN_5, CHANF_OVERLAP, left < TICRATE ? 0.85 : 0.5);
		if (Debug(pmo.player)) Console.Printf("RSQGN flash hand t%d period %d left %d", level.maptime, per, left);
	}

	void Empty(PlayerPawn pmo, int h)
	{
		let p = pmo.player;
		if (h == 0)
		{
			if (p.PendingWeapon == WP_NOCHANGE) pmo.PickNewWeapon(null);
		}
		else
		{
			let g = p.OffhandWeapon;
			p.SetPsprite(PSP_OFFHANDWEAPON, null);
			p.OffhandWeapon = null;
			// (2026-12-14) out of the off hand, the grenade is a main-hand weapon again: slot 9 or the rig's main-hand draw
			// never sends it to the off hand by a flag left over
			if (g && g != p.ReadyWeapon) g.bOffhandWeapon = false;
		}
	}

	// It went off in the hand. At the body (the hand's pose is known on its owner's machine only, and where the blast
	// is decides who it hurts, so every machine must agree); at that range it makes no difference.
	void Boom(PlayerPawn pmo, int n, String why)
	{
		let b = RSQGN_HandBlast(Actor.Spawn("RSQGN_HandBlast", pmo.Pos + (0, 0, pmo.Height * 0.6), ALLOW_REPLACE));
		if (b) { b.target = pmo; b.kind = RSQGN_Kind.Owns(pmo, kind[n]) ? kind[n] : RSQGN_Kind.FRAG; }
		pmo.TakeInventory("RSQGN_Ammo", 1);
		if (Debug(pmo.player)) Console.Printf("RSQGN boom in hand p%d t%d (%s)", n, level.maptime, why);
		Reset(n);
	}

	// SHOOT THROWN GRENADES (owner 11-03 19:43; before it, only the Gun Bonsai VR patch's Skeet node, GBOVR_TREES.md
	// 4.5 Style): your own shot passing within RSQGN_Thrown.ShotR() (Shot Reach, 0.35 m = 12 units at most) of a thrown grenade, once it is
	// SHOT_GRACE tics out of the hand, sets it off there (in the air: a skeet). "Shoot Grenades" off: only the
	// Skeet node does, in the air, as before. Melee (a reach of 128 units or less) never does. Only the shooter's
	// machine knows where VR hands point (the engine writes the pose for the camera player alone), so it tests the ray
	// of the hand that fired and sends the grenade's serial; every machine sets off the same one (rsqgn_skeet). The shot
	// itself is untouched. Projectiles are caught by the grenade itself (RSQGN_Thrown.ShotByMissile).
	// WHICH HAND FIRED (0.99a bug 54; before, both hands' rays were tested, so the hand that only pointed could set a
	// grenade off): the shot says so itself. QuestZDoom 17.3's weapon attacks mark an off-hand shot -- A_FireBullets
	// LAF_ISOFFHAND, A_RailAttack RGF_ISOFFHAND (wadsrc stateprovider.zs) -- and P_LineAttack starts it from OffhandPos
	// for exactly that flag (p_map.cpp), which the hitscan event carries as AttackLineFlags and the railgun's as
	// RailParams.flags (events.cpp).
	// 11-03 (a scoping read): the railgun (A_RailAttack, BD's RailGun) does not call the hitscan hook on 4.14.3; it
	// has its own, taken the same way
	override bool WorldRailgunPreFired(WorldEvent e) { ShotTest(e, "railgun"); return false; }
	override bool WorldHitscanPreFired(WorldEvent e) { ShotTest(e, "hitscan"); return false; }

	void ShotTest(WorldEvent e, String how)
	{
		let pmo = PlayerPawn(e.Thing);
		if (!pmo || !pmo.player || pmo.PlayerNumber() != consoleplayer || !Live()) return;
		bool open = RSQGN_Slow.CanShoot();
		if (!open && RSQGN_Upg.Lv(pmo, "Skeet") <= 0) return;
		if (e.AttackDistance > 0 && e.AttackDistance <= 128) return;	// a punch, a bash: never
		double dist = e.AttackDistance > 0 ? e.AttackDistance : 8192;
		Vector3 a0, d0;
		int fh = 0;	// the hand that fired: its ray is the only one tested
		if (pmo.OverrideAttackPosDir)
		{
			bool off = how == "railgun" ? (e.RailParams.flags & RGF_ISOFFHAND) != 0 : (e.AttackLineFlags & LAF_ISOFFHAND) != 0;
			fh = off ? 1 : 0;
			a0 = off ? pmo.OffhandPos : pmo.AttackPos;
			d0 = RSQGN_Geo.Dir(pmo, fh, 0, 0);
		}
		else
		{
			double ca = cos(e.AttackPitch);
			a0 = pmo.pos + (0, 0, pmo.height * 0.5 - pmo.Floorclip + pmo.AttackZOffset * pmo.player.crouchfactor + e.AttackZ);
			d0 = (cos(e.AttackAngle) * ca, sin(e.AttackAngle) * ca, -sin(e.AttackPitch));
		}
		RSQGN_Thrown g;
		int seen = 0;
		// none in the world: nothing to test and `seen` stays 0 (performance, 2026-11-27: this ran for every pellet)
		// (2026-12-12 code read, performance: AnyThrown's list, in spawn order, not a walk of every thinker a pellet --
		// a super shotgun blast was 20 full walks in one tic)
		int gn = AnyThrown() ? thrownLive.Size() : 0;
		for (int gi = 0; gi < gn; gi++)
		{
			g = thrownLive[gi];
			if (!g || g.bDestroyed) continue;
			if (g.boomed) continue;
			seen++;
			if (!open && (g.target != pmo || g.pos.z <= g.floorz + 2)) continue;	// the Skeet node alone: yours, in the air
			for (int k = 0; k < 1; k++)		// one ray: the firing hand's (a loop so a miss can `continue` to the next grenade)
			{
				int r = fh;
				Vector3 ra = a0;
				Vector3 rd = d0;
				Vector3 c = g.pos + (0, 0, 1.4) - ra;
				double along = c dot rd;
				if (along < 0 || along > dist) continue;
				double miss = (c - rd * along).Length();
				if (miss > RSQGN_Thrown.ShotR())
				{
					if (miss < 2 * RSQGN_Thrown.SHOT_R && Debug(pmo.player)) Console.Printf("RSQGN shot missed t%d: hand %d, %.1f units off its center, reach %.1f", level.maptime, r, miss, RSQGN_Thrown.ShotR());
					continue;
				}
				if (g.age < RSQGN_Thrown.SHOT_GRACE)
				{
					if (Debug(pmo.player)) Console.Printf("RSQGN shot ignored t%d: the grenade is %d tics out of the hand (grace %d)", level.maptime, g.age, RSQGN_Thrown.SHOT_GRACE);
					continue;
				}
				if (Debug(pmo.player)) Console.Printf("RSQGN shot ray t%d (%s): hand %d, %.0f units out, %.1f units off its center (reach %.1f)", level.maptime, how, r, along, miss, RSQGN_Thrown.ShotR());
				EventHandler.SendNetworkEvent("rsqgn_skeet", g.serial, how == "railgun" ? 1 : 0);	// the grenade itself, by its serial (a fast one moves far in the tic the event takes)
				return;
			}
		}
		if (Debug(pmo.player)) Console.Printf("RSQGN shot t%d: nothing set off (%d thrown grenades in the world; one in a hand is never shootable)", level.maptime, seen);
		return;
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		// EVERY OTHER MOD'S EVENT LEAVES AT ONCE (performance, 2026-11-27): every handler is handed every event, ~10 a tic in a
		// fight (the series' hand syncs and poses), and each used to run Active() and HandOf() below before its name was
		// tested. Every branch here wants a name starting "rsqgn_" (compared exactly, as below), and nothing above them
		// changes anything, so a name without it was always a no-op.
		if (e.Name.Left(6) != "rsqgn_") return;
		// The Quick Grenade key is an alias for "netevent rsqgn_quick", and QuestZDoom's netevent command marks what it sends
		// as manual (gzdoom src/events.cpp:2454): a key bind is manual too. Only that one event may come from a key.
		if (e.IsManual && e.Name != "rsqgn_quick") return;
		int n = e.Player;
		if (n < 0 || n >= MAXPLAYERS || !playeringame[n]) return;
		let p = players[n];
		let pmo = p.mo;
		if (!pmo || pmo.health <= 0) return;
		if (!Active() && HandOf(p) < 0) return;		// standing down: only a grenade in a hand (Live)
		if (e.Name == "rsqgn_quick") { if (Active()) QuickPress(pmo, n); return; }
		if (e.Name == "rsqgn_kind")
		{
			if (spoon[n]) return;
			int k = RSQGN_Kind.Next(pmo, kind[n]);
			if (k == kind[n]) return;
			KeepKind(n, k);
			pmo.A_StartSound("rsqgn/bounce", CHAN_AUTO, CHANF_OVERLAP, 0.6, ATTN_NORM, 1.3);
			RSQGN_Buzzer.Start(pmo, max(HandOf(p), 0), 0.3, 3);
			// THE KIND'S WORD (owner 2026-11-22, kinds.zs PopWord): the new kind's name on the grenade in the hand (its top:
			// NADE_F along the aim, a little over NADE_U)
			RSQGN_Kind.PopWord(pmo, k, String.Format("hand:%d,%.1f,%.1f", max(HandOf(p), 0), NADE_F, NADE_U + 3.5));
			if (Debug(p)) Console.Printf("RSQGN kind p%d t%d: %s", n, level.maptime, k == 0 ? "Frag" : RSQGN_Kind.Node(k));
			return;
		}
		if (e.Name == "rsqgn_skeet")
		{
			// the thrown grenade the shooter's machine saw, by its serial (validated: still live, and this player's own
			// unless Shoot Grenades is on)
			let it = ThinkerIterator.Create("RSQGN_Thrown");
			RSQGN_Thrown g;
			bool any = RSQGN_Slow.CanShoot();
			while (g = RSQGN_Thrown(it.Next()))
				if (g.serial == e.Args[0] && !g.boomed && (any || g.target == pmo)) { g.Shot(e.Args[1] == 1 ? "railgun" : "hitscan", pmo); break; }
			return;
		}
		int h = HandOf(p);
		if (e.Name == "rsqgn_at") { throwAt[n] = (e.Args[0], e.Args[1], e.Args[2]) / 8.0; return; }
		if (e.Name == "rsqgn_v") { throwVel[n] = (e.Args[0], e.Args[1], e.Args[2]) / 100.0; return; }
		if (h < 0) return;
		if (e.Name == "rsqgn_pin")
		{
			if (armed[n] || pmo.CountInv("RSQGN_Ammo") <= 0) return;
			armed[n] = true;
			teethPin[n] = e.Args[0] == 1;
			// TEETH 1 "pays Score": the thrown grenade carries it (Throw), answered by name
			pmo.A_StartSound("rsqgn/pin", CHAN_WEAPON, CHANF_OVERLAP);
			RSQGN_Buzzer.Start(pmo, e.Args[0] == 1 ? h : 1 - h, 0.6, 5);
			if (Debug(p)) Console.Printf("RSQGN pin out p%d t%d by %s (hand %d)", n, level.maptime, e.Args[0] == 1 ? "teeth" : "ring", h);
		}
		else if (e.Name == "rsqgn_unpin")
		{
			if (!armed[n] || spoon[n]) return;
			Reset(n);
			pmo.A_StartSound("rsqgn/pin", CHAN_WEAPON, CHANF_OVERLAP);
			RSQGN_Buzzer.Start(pmo, 1 - h, 0.4, 4);
			if (Debug(p)) Console.Printf("RSQGN pin back in p%d t%d", n, level.maptime);
		}
		else if (e.Name == "rsqgn_cook")
		{
			if (!armed[n] || spoon[n]) return;
			spoon[n] = true;
			cookTic[n] = level.maptime;
			flashNext[n] = level.maptime;
			pmo.A_StartSound("rsqgn/spoon", CHAN_AUTO, CHANF_OVERLAP);
			RSQGN_Buzzer.Start(pmo, h, 0.5, 4);
			if (Debug(p)) Console.Printf("RSQGN spoon off p%d t%d: cooking (swing was %.2f m/s)", n, level.maptime, e.Args[0] / 100.0);
		}
		else if (e.Name == "rsqgn_throw")
		{
			if (!armed[n]) return;
			Throw(pmo, n, h, e.Args[0] / 100.0);
		}
	}

	// ---- QUICK GRENADE (owner 2026-11-10) ------------------------------------------------------------------------
	// A grenade thrown at any time from a key, whatever is in the hands, EXACTLY as Brutal Doom 22's Toss Grenade throws its
	// own (parsed from BD22 / BD22 VR Reloaded 2.0.4e actors/Weapons/DEFAULTWEAPON.dec, TossGrenade, and Grenades.dec
	// HandGrenade), so muscle memory carries over:
	//   - the key: BD22's own Toss Grenade (+user1, its default G) -- with RSQ Grenade in play BD22 VR stands its grenade
	//     down and that key throws nothing of its own -- or "Quick Grenade" (rsqgn_quickthrow) bound here. +user1 is read
	//     ONLY with BD22 VR Reloaded loaded (2026-12-07, owner: Grenade F10): elsewhere nothing stands Brutal Doom's own
	//     Toss Grenade down, and another mod's +user1 is not a grenade; there only the Quick Grenade key throws;
	//   - the timing: the pin at tic 7 (GRTH ABCDEF 1 after one tic), the toss sound at tic 15, the grenade out at tic 17
	//     (FGHIJK 1, TNT1 2, LM 1), the next press taken at tic 22 (NOP 1, TNT1 1 and the jump back);
	//   - the flight: A_ThrowGrenade(.., 5, 45, 5) from the pawn (5 units above its default 35, 45 units a tic along the
	//     view, 5 up turned by the pitch, half the pawn's own speed, the engine's own random spread), with HandGrenade's
	//     gravity 0.7, bounce 0.6 and wall bounce 0.3;
	//   - its fuse, its kind and the rest are this pack's grenade (its kind: the Quick Grenade row, else the kind in hand;
	//     Gun Bonsai VR's claim);
	//   - RSQ SlowMo: eight tics out, its Quick Grenade trigger (Your Triggers) slows the world so it can be shot in the air.
	// Off with Quick Grenade (rsqgn_quick, per player). Rig: not yet shown.
	const QUICK_PIN = 7;
	const QUICK_TOSS = 15;
	const QUICK_OUT = 17;
	const QUICK_NEXT = 22;
	const QUICK_SLOW_MS = 1500;		// RSQ SlowMo's slow after a quick throw (my number: a skeet-style window, 1.5 s)

	void QuickPress(PlayerPawn pmo, int n)
	{
		let p = pmo.player;
		if (!PFlag(p, "rsqgn_quick", true) || pmo.health <= 0) return;
		if (quickAt[n] > 0 || level.maptime < quickFree[n] || armed[n]) return;
		if (pmo.CountInv("RSQGN_Ammo") <= 0)
		{
			// a toast for every player (play code, the same on every machine); the old print only for this machine's player
			if (!Toast(pmo, "ammo", "No grenades") && n == consoleplayer) Console.MidPrint(null, "No grenades");
			quickFree[n] = level.maptime + QUICK_NEXT;
			return;
		}
		quickAt[n] = level.maptime + QUICK_OUT;
		quickFree[n] = level.maptime + QUICK_NEXT;
		if (Debug(p)) Console.Printf("RSQGN quick p%d t%d: queued, out at t%d", n, level.maptime, quickAt[n]);
	}

	void QuickTick()
	{
		bool tossKey = BDVR();     // BD22 VR's own Toss Grenade on +user1 has to be kept out only while BD22 VR Reloaded is loaded
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n]) continue;
			let p = players[n];
			let pmo = p.mo;
			if (!pmo) { quickAt[n] = 0; continue; }
			// NO BD22 GRENADE AT ALL (owner 2026-12-16 06:17: "THERE IS NO BD22 GRENADE ... WHEN WE USE RSQ GRENADE"):
			// that key also sends the weapon in hand into BD22's own TossGrenade state (DEFAULTWEAPON.dec:633 "User1:"),
			// its hand animation, pin and toss sounds and its HandGrenade. The weapon is put straight back to ready the
			// tic it gets there (its first frame, before anything of the toss has run), so nothing of BD22's shows.
			if (tossKey) { NoBDToss(p); NoBDAmmo(p); }
			// THE SERIES' QUICK GRENADE BUTTON (+user1: grip + stick up in RSQ Controls, design/controls/CONTROLS.md), pressed
			// this tic (the synced command, so every machine sees it). It was read only with BD22 VR loaded, so beside any
			// other weapon set the button threw nothing: the set's own quick grenade stands down for this pack, and this pack
			// did not answer (owner 2026-12-16: "only one quick grenade will prevail: RSQ"). Read always now.
			if ((p.cmd.buttons & BT_USER1) && !(p.oldbuttons & BT_USER1)) QuickPress(pmo, n);
			if (quickAt[n] <= 0) continue;
			if (pmo.health <= 0) { quickAt[n] = 0; continue; }
			int t = level.maptime - (quickAt[n] - QUICK_OUT);
			if (t == QUICK_PIN) pmo.A_StartSound("rsqgn/pin", CHAN_AUTO, CHANF_OVERLAP);
			if (t == QUICK_TOSS) pmo.A_StartSound("rsqgn/toss", CHAN_AUTO, CHANF_OVERLAP);
			if (level.maptime >= quickAt[n]) { quickAt[n] = 0; QuickThrow(pmo, n); }
		}
	}

	// NO BD22 GRENADES IN THE POCKET EITHER (owner 2026-12-16 06:18: "THE FUCKING RIFLE SHOOTS RSQ GRENADES WE THROW RSQ
	// GRENADES THERE ARE NO BD22 GRENADES WHEN RSQ GRENADE IS LOADED"): BD22's GrenadeAmmo (the one it starts you with,
	// its grenade pickups) becomes this pack's grenades, one for one, as it arrives; what does not fit is dropped.
	void NoBDAmmo(PlayerInfo p)
	{
		let mo = p.mo;
		if (!mo) return;
		Name bn = 'GrenadeAmmo';
		class<Inventory> bc = bn;
		if (!bc) return;
		int n = mo.CountInv(bc);
		if (n <= 0) return;
		mo.TakeInventory(bc, n);
		mo.GiveInventory("RSQGN_Ammo", n);
		if (Debug(p)) Console.Printf("RSQGN t%d: %d of BD22's GrenadeAmmo became RSQ Grenade's (now %d)", level.maptime, n, mo.CountInv("RSQGN_Ammo"));
	}

	// Both hands (owner 2026-12-17 10:19: "fires two grenades when bd22 is loaded"): every layer a weapon in either hand
	// owns is looked at, the main hand's (PSP_WEAPON, PSP_FLASH) and the off hand's (PSP_OFFHANDWEAPON and its flash),
	// by walking the player's layers. Only PSP_WEAPON and PSP_FLASH were looked at before, so with a BD22 gun in the off
	// hand its own TossGrenade ran to the end and threw BD22's grenade beside this pack's Quick Grenade: two at once.
	void NoBDToss(PlayerInfo p)
	{
		if (!PFlag(p, "rsqgn_quick", true)) return;
		for (int k = 0; k < 2; k++)
		{
			Weapon w = k ? p.OffhandWeapon : p.ReadyWeapon;
			if (!w) continue;
			State tg = w.FindState("TossGrenade");
			State tf = w.FindState("TossGrenadeFlash");     // a weapon that tosses from its flash layer (BD22's HellishMissile)
			if (!tg && !tf) continue;
			for (let ps = p.psprites; ps; ps = ps.Next)
			{
				if (ps.Caller != w || !ps.CurState) continue;
				if (tg && Actor.InStateSequence(ps.CurState, tg))
				{
					State back = w.FindState("Ready3");
					if (!back) back = w.GetReadyState();
					ps.SetState(back);
					if (Debug(p)) Console.Printf("RSQGN quick t%d: %s (%s hand, layer %d) left BD22's TossGrenade state", level.maptime, w.GetClassName(), k ? "off" : "main", ps.ID);
				}
				else if (tf && Actor.InStateSequence(ps.CurState, tf)) ps.SetState(null);
			}
		}
	}

	void QuickThrow(PlayerPawn pmo, int n)
	{
		if (pmo.CountInv("RSQGN_Ammo") <= 0) return;
		// 2026-12-12 code read: the pin was checked only at the press; a ring pulled in the 17 tics before the quick
		// grenade left let it take the last grenade, and the armed one in the hand was then thrown free (Throw spawns
		// it whatever is left). The grenade in the hand owns one: with no other, the quick throw is called off.
		if (armed[n] && pmo.CountInv("RSQGN_Ammo") <= 1) return;
		pmo.A_ThrowGrenade("RSQGN_Thrown", 5, 45, 5, false);
		// the grenade it just threw: the newest of ours with this thrower and no serial yet
		RSQGN_Thrown g = null;
		let it = ThinkerIterator.Create("RSQGN_Thrown");
		RSQGN_Thrown t;
		while (t = RSQGN_Thrown(it.Next())) if (t.target == pmo && t.serial == 0 && t.age == 0) g = t;
		if (!g) return;
		g.serial = ++nadeSerial;
		let gw = Weapon(pmo.FindInventory("RSQGN_Grenade"));
		if (gw)
		{
			g.master = gw;
			let si = RSQGN_Lookup.Find("RSQ_MeleeUpgradeService");
			Service gb = si.Next();
			if (gb) gb.GetInt("claim", "", 0, 0, g);
		}
		int fuse = FuseTics(pmo);
		g.angle = VectorAngle(g.Vel.x, g.Vel.y);
		g.fuse = fuse;
		g.fuseTotal = fuse;
		g.dmgMult = 1.0;
		// its own kind (Quick Grenade row, owner 2026-12-15 12:53: "so we can set our quick grenade as a separate kind of
		// grenade throw"): a kind you own, else the kind in your hand, else the frag
		int qk = int(PNum(pmo.player, "rsqgn_quick_kind", -1));
		if (qk >= 0 && qk < RSQGN_Kind.COUNT && RSQGN_Kind.Owns(pmo, qk)) g.kind = qk;
		else g.kind = RSQGN_Kind.Owns(pmo, kind[n]) ? kind[n] : RSQGN_Kind.FRAG;
		if (g.kind == RSQGN_Kind.FLASH) g.bBright = true;
		g.Gravity = 0.7;            // BD22's HandGrenade
		g.BounceFactor = 0.6;
		g.WallBounceFactor = 0.3;
		g.quick = true;
		pmo.TakeInventory("RSQGN_Ammo", 1);
		if (Debug(pmo.player))
			Console.Printf("RSQGN quick thrown p%d t%d: %.1f u/tic from (%.0f %.0f %.0f), fuse %d", n, level.maptime, g.Vel.Length(), g.pos.x, g.pos.y, g.pos.z, fuse);
	}

	// C8 DROP IT AT MY FEET (owner 2026-11-16): the cooking grenade leaves the hand that let it go. It falls at your feet,
	// half a body ahead of your middle, with half your own motion, and keeps what is left of its fuse; a dropped Impact
	// grenade waits for its fuse too. Thrown through Throw, so it is the same grenade every machine agrees on (serial,
	// kind, Gun Bonsai's claim).
	void DropLive(PlayerPawn pmo, int n, String why)
	{
		throwAt[n] = pmo.Pos + (cos(pmo.Angle) * pmo.Radius * 0.5, sin(pmo.Angle) * pmo.Radius * 0.5, 6);
		throwVel[n] = (pmo.Vel.x * 0.5, pmo.Vel.y * 0.5, 0);
		if (Debug(pmo.player)) Console.Printf("RSQGN dropped at the feet p%d t%d (%s)", n, level.maptime, why);
		Throw(pmo, n, -1, 0);
	}

	void Throw(PlayerPawn pmo, int n, int h, double ms)
	{
		bool dropped = h < 0;	// DropLive: no hand let it go by a swing
		int fuse = FuseTics(pmo);
		int left = spoon[n] ? fuse - (level.maptime - cookTic[n]) : fuse;
		left = max(left, 1);
		Vector3 mid = pmo.Pos + (0, 0, pmo.Height * 0.6);
		Vector3 at = throwAt[n];
		if ((at - mid).Length() > 96) at = mid;		// a hand never further than an arm's length
		// the hand through a wall: it leaves from where the wall stops it (a missile ignores the player who threw it,
		// so starting inside the player is fine; TestMobjLocation would refuse the player's own body)
		Vector3 dv = at - mid;
		double dl = dv.Length();
		if (dl > 0.5)
		{
			FLineTraceData tr;
			pmo.LineTrace(VectorAngle(dv.x, dv.y), dl, -atan2(dv.z, dv.xy.Length()), TRF_THRUACTORS, mid.z - pmo.pos.z, 0, 0, tr);
			if (tr.HitType != TRACE_HitNone && tr.Distance < dl) at = mid + dv / dl * max(0, tr.Distance - 4);
		}
		let g = RSQGN_Thrown(Actor.Spawn("RSQGN_Thrown", at, ALLOW_REPLACE));
		if (!g) return;
		g.serial = ++nadeSerial;	// every machine throws the same grenades in the same order: the same serial
		g.target = pmo;
		// GUN BONSAI VR (2026-11-02, GBOVR_TREES.md section 1): the grenade weapon earns this throw. Gun Bonsai sees
		// the thrown grenade at its spawn, before target is set, so it registers nothing and would later guess a
		// hand by position. Naming the weapon as master and claiming the actor through the patch's service (by
		// name; nothing happens without it) pays the blast, its kills and anything it spawns to RSQGN_Grenade's
		// own record, so the grenade levels like a weapon. master is otherwise unused by RSQGN_Thrown.
		let gw = Weapon(pmo.FindInventory("RSQGN_Grenade"));
		if (gw)
		{
			g.master = gw;
			let it = RSQGN_Lookup.Find("RSQ_MeleeUpgradeService");
			Service gb = it.Next();
			if (gb) gb.GetInt("claim", "", 0, 0, g);
		}
		g.Vel = throwVel[n];
		g.angle = VectorAngle(g.Vel.x, g.Vel.y);
		g.fuse = left;
		g.fuseTotal = fuse;
		g.dmgMult = 1.0;
		g.sticky = RSQGN_Upg.Lv(pmo, "Sticky");	// STICKY (Gun Bonsai VR patch)
		// TEETH 2-3 (Gun Bonsai VR patch): the throw after a teeth pull hits harder
		int tl = teethPin[n] ? RSQGN_Upg.Lv(pmo, "Teeth") : 0;
		if (tl >= 2) g.dmgMult *= RSQGN_Upg.Num("Teeth.mult", tl, 1.0);
		g.skeetWin = RSQGN_Upg.Lv(pmo, "SkeetWindow");			// SKEET WINDOW
		g.teeth = teethPin[n];									// for a scorer (RSQGN_Service "teeth")
		g.cooked = spoon[n] ? level.maptime - cookTic[n] : 0;	// SLOW BURN reads it (RSQGN_Service "cooked")
		g.kind = RSQGN_Kind.Owns(pmo, kind[n]) ? kind[n] : RSQGN_Kind.FRAG;	// THE KINDS
		if (g.kind == RSQGN_Kind.FLASH) g.bBright = true;
		g.dropped = dropped;
		int bo = RSQGN_Upg.Lv(pmo, "Bounce");
		g.Gravity = RSQGN_Throw.FALL_GRAVITY;	// ONE STANDARD THROW: a falling thing falls at 0.35 of Doom's
		g.BounceFactor = clamp(rsqgn_bounce, 0.0, 0.9);
		g.WallBounceFactor = clamp(rsqgn_wallbounce + (bo > 0 ? RSQGN_Upg.Num("Bounce.wall", bo, 0) : 0), 0.0, 0.9);	// BOUNCE
		if (!dropped)
		{
			pmo.A_StartSound("rsqgn/toss", CHAN_WEAPON, CHANF_OVERLAP);
			if (!spoon[n]) pmo.A_StartSound("rsqgn/spoon", CHAN_AUTO, CHANF_OVERLAP);
			RSQGN_Buzzer.Start(pmo, h, 0.6, 5);
		}
		if (Debug(pmo.player))
			Console.Printf("RSQGN %s p%d t%d hand %d swing %.2f m/s, leaves at %.1f u/tic (%.2f m/s) from (%.0f %.0f %.0f), fuse %d of %d%s",
				dropped ? "dropped" : "thrown", n, level.maptime, h, ms, g.Vel.Length(), RSQGN_Geo.Metres(pmo, g.Vel) * TICRATE, g.pos.x, g.pos.y, g.pos.z, left, fuse, spoon[n] ? " (cooked)" : "");
		pmo.TakeInventory("RSQGN_Ammo", 1);
		Reset(n);
	}

	// ---- the console player's hands -------------------------------------------------------------------------------

	private void Send(String what, int a = 0, int b = 0, int c = 0)
	{
		EventHandler.SendNetworkEvent(what, a, b, c);
	}

	// wait for the event just sent to come back as a state change (or 4 tics) before deciding anything else
	private void Wait(int n)
	{
		waitUntil = level.maptime + 4;
		waitArmed = armed[n];
		waitSpoon = spoon[n];
	}

	private void Local(PlayerPawn pmo)
	{
		let p = pmo.player;
		int n = consoleplayer;
		if (!RSQGN_Geo.InVR(pmo)) return;
		int h = HandOf(p);
		if (h < 0 || pmo.health <= 0) { ringHeld = false; squeezePrev = false; faceTic = 0; lastHand = -1; return; }
		if (!Active() && !standNoted && Debug(p))
		{
			standNoted = true;
			Console.Printf("RSQGN t%d: standing down for Brutal Doom VR (Replace BD Grenade off), but this grenade is in your hand: it works", level.maptime);
		}
		if (h != lastHand) { ringHeld = false; faceTic = 0; faceMiss = 0; faceReady = true; lastHand = h; }
		int o = 1 - h;
		int btn = p.cmd.buttons;
		bool trig = (btn & (h == 0 ? BT_ATTACK : BT_OFFHANDATTACK)) != 0;
		bool grab = (btn & (o == 0 ? BT_ATTACK : BT_OFFHANDATTACK)) != 0;
		bool grabPress = grab && !grabPrev;
		grabPrev = grab;
		// THE KINDS: the holding hand's alt trigger cycles the kinds you own (Gun Bonsai VR patch) or, without the patch,
		// every kind (rsqgn_kinds_free, kinds.zs Owns), until the spoon flies. "Alt Fire Changes Type"
		// (rsqgn_kind_alt) off: the alt trigger cycles nothing. At your mouth with the pin in, the alt trigger is the
		// teeth's squeeze instead (below), so it cycles nothing there.
		bool alt = (btn & (h == 0 ? BT_ALTATTACK : BT_OFFHANDALTATTACK)) != 0;
		bool altPress = alt && !altPrev;
		altPrev = alt;
		// THE SQUEEZE ON THE SPOON IS THE TRIGGER OR THE GRIPPED TRIGGER (owner 2026-11-09: "can't throw it while
		// holding trigger, can't throw it while holding altfire"). QuestZDoom's default vr_secondary_button_mappings
		// makes the grip a shift key: a hand closed round the grenade (grip) and squeezing (trigger) sends ALT fire and
		// no fire at all, so the spoon's let-go -- the fire button coming up -- never came, and nothing cooked or threw.
		// Either one held is the squeeze; both up is the let-go. (Once the pin is out the alt trigger is the squeeze
		// only: it cycles grenade kinds with the pin in, below.)
		bool squeeze = trig || alt;
		bool squeezeUp = !squeeze && squeezePrev;
		squeezePrev = squeeze;
		// A LET-GO INSIDE A WAIT IS KEPT (2026-12-14, audit): the squeeze's last tic was read above, then a Wait (4 tics after
		// the pin, the teeth, a throw) returned before anything used it, and the let-go was lost: the grenade stayed in the
		// hand. It is kept until the Wait ends (squeezed again meanwhile: forgotten) and read then.
		if (squeeze) upKept = false;
		else if (upKept) squeezeUp = true;
		// A LET-GO IS READ WHEN ITS POSE HAS COME (ONE STANDARD THROW: on its tic, or the next when that tic's pose was late)
		if (rel && rel.pending)
		{
			if (!rel.Due(pmo)) { if (squeezeUp) upKept = true; return; }
			upKept = false;
			Released(pmo, n, h, Debug(p));
			return;
		}
		double mouth = MouthDist(pmo, h);
		bool faceOn = PFlag(p, "rsqgn_face", true);
		bool biting = faceOn && !armed[n] && mouth <= MouthReach(p);
		if (altPress && !armed[n])
		{
			bool cyc = PFlag(p, "rsqgn_kind_alt", true);
			int nk = RSQGN_Kind.Next(pmo, kind[n]);
			if (cyc && !biting && nk != kind[n]) Send("rsqgn_kind");
			else if (Debug(p))
				Console.Printf("RSQGN alt t%d: no cycle (%s)", level.maptime, !cyc ? "Alt Fire Changes Type is off" : biting ? "at the mouth: the teeth's squeeze" : "no other kind owned");
		}
		if (!grab) ringHeld = false;
		if (level.maptime < waitUntil && armed[n] == waitArmed && spoon[n] == waitSpoon) { if (squeezeUp) upKept = true; return; }
		waitUntil = 0;
		upKept = false;

		Vector3 ring = RSQGN_Geo.Pos(pmo, h) + RSQGN_Geo.FromHand(pmo, h, (RING_F, RING_L, RING_U));
		double d = RSQGN_Geo.Metres(pmo, RSQGN_Geo.Pos(pmo, o) - ring) * 100.0;
		bool dbg = Debug(p);

		if (!armed[n])
		{
			if (pmo.CountInv("RSQGN_Ammo") <= 0) return;
			if (grabPress && d < RING_GRAB)
			{
				ringHeld = true;
				RSQGN_Buzzer.Start(pmo, o, 0.3, 3);
				if (dbg) Console.Printf("RSQGN ring taken t%d (other hand %.1f cm from it)", level.maptime, d);
			}
			else if (grabPress && dbg) Console.Printf("RSQGN ring missed t%d (other hand %.1f cm from it, needs < %.0f)", level.maptime, d, RING_GRAB);
			if (ringHeld && d > RING_GRAB + PULL)
			{
				ringHeld = false;
				if (dbg) Console.Printf("RSQGN ring pulled t%d (%.1f cm)", level.maptime, d);
				Send("rsqgn_pin", 0);
				Wait(n);
				return;
			}
			Face(pmo, p, n, h, trig || alt, trig ? "trigger" : alt ? "alt" : "none", mouth, dbg);
			return;
		}
		faceTic = 0;
		faceMiss = 0;
		if (!trig && !alt) faceReady = true;

		if (!spoon[n])
		{
			if (grabPress && d < RING_GRAB * 0.6)
			{
				Send("rsqgn_unpin");
				Wait(n);
				return;
			}
			if (dbg && squeeze && level.maptime % 3 == 0)
				Console.Printf("RSQGN squeeze t%d: hand %d trigger %d alt %d, swing %.2f m/s", level.maptime, h, trig, alt, RSQGN_Throw.Speed(pmo, h));
			if (squeezeUp) LetGo(pmo, n, h, dbg);
			return;
		}
		if (squeezeUp) LetGo(pmo, n, h, dbg);
	}

	// the squeeze let go: read a tic on, or two when that tic's pose came late (RSQGN_ThrowRelease)
	private void LetGo(PlayerPawn pmo, int n, int h, bool dbg)
	{
		if (!rel) rel = new("RSQGN_ThrowRelease");
		relSpoon = spoon[n];
		rel.Begin(pmo, h);
		if (rel.Due(pmo)) Released(pmo, n, h, dbg);
	}

	// THE BALL RULE's too-slow rule (2026-12-14 evening; MIN_MPS 2.2 until then, and a gentle lob cooked): under LOB_MPS
	// (1.2 m/s) the spoon flies and it cooks in the hand; a grenade already cooking is thrown at any speed (the fuse is
	// burning: letting go is letting go). The reading comes a tic after the let-go (RSQGN_ThrowRelease: the hand AT the
	// release).
	private void Released(PlayerPawn pmo, int n, int h, bool dbg)
	{
		double ms; Vector3 v; bool ahead, fresh;
		[ms, v, ahead, fresh] = RSQGN_Throw.Read(pmo, h);
		if (relSpoon)
		{
			if (dbg) Console.Printf("RSQGN release t%d (cooking): swing %.2f m/s, thrown", level.maptime, ms);
			SendThrow(pmo, h, ms, v);
		}
		else
		{
			if (dbg) Console.Printf("RSQGN release t%d: swing %.2f m/s (throws from %.2f)%s", level.maptime, ms, RSQGN_Throw.LOB_MPS, fresh ? "" : " (its pose came late)");
			if (ms >= RSQGN_Throw.LOB_MPS) SendThrow(pmo, h, ms, v);
			else { Send("rsqgn_cook", int(ms * 100)); RSQGN_Throw.Log(pmo, h, "cooks", ms, 0); }
		}
		Wait(n);
	}

	// THE TEETH (RS_Grenade's face route): the grenade squeezed and held at your mouth for a run of tics (12).
	// 2026-11-03 (owner: "I still haven't seen the face-mouth pin pull work"), what it was and what it is:
	//   THE EYES were player.viewz, the pawn's fixed 1.45 m eye, not the headset (RSQGN_Geo.Eyes): a 1.70 m player's
	//     mouth sat 0.25 m from where it was looked for, a tall one's with vr_height_adjust past the old 0.47 m.
	//   THE PLACE was a 0.47 m ball round that point: the chest counted, a high mouth did not. It is now the mouth:
	//     RSQ Tactical Rig's cigarette zone (lips to under the chin, the head's frame), the controller, the drawn
	//     grenade or its ring within "Teeth: Mouth Reach" (rsqgn_mouth_r, 0.15 m) of it.
	//   THE SQUEEZE was the holding hand's fire alone. QuestZDoom's default vr_secondary_button_mappings makes the main
	//     grip a shift key: grip and trigger together send ALT fire, never fire, so a fist round the grenade at the
	//     mouth was no squeeze. The holding hand's alt fire counts too here (and cycles no kind while at the mouth).
	//   A WOBBLE restarted the count: FACE_SLACK tics out of the zone or off the squeeze are forgiven.
	// Once taken, a let-go squeeze re-arms it. (A hand clear of the mouth by "Again Beyond", 0.71 m, re-armed it too; every
	// way back to a pin in passes through a let-go, so that row changed nothing a player could see and went 2026-12-07.)
	double MouthReach(PlayerInfo p) { return clamp(PNum(p, "rsqgn_mouth_r", 0.15), 0.03, 0.40); }

	// metres from the mouth zone's line to the nearest of the controller, the drawn grenade and its ring
	double MouthDist(PlayerPawn pmo, int h)
	{
		Vector3 a = RSQGN_Geo.FromEyes(pmo, MOUTH_AF, MOUTH_AD), b = RSQGN_Geo.FromEyes(pmo, MOUTH_BF, MOUTH_BD);
		Vector3 c = RSQGN_Geo.Pos(pmo, h);
		double d = RSQGN_Geo.SegDist(pmo, c, a, b);
		d = min(d, RSQGN_Geo.SegDist(pmo, c + RSQGN_Geo.FromHand(pmo, h, (NADE_F, NADE_L, NADE_U)), a, b));
		return min(d, RSQGN_Geo.SegDist(pmo, c + RSQGN_Geo.FromHand(pmo, h, (RING_F, RING_L, RING_U)), a, b));
	}

	private void Face(PlayerPawn pmo, PlayerInfo p, int n, int h, bool squeeze, String by, double mouth, bool dbg)
	{
		if (!PFlag(p, "rsqgn_face", true)) { faceTic = 0; faceMiss = 0; return; }
		double reach = MouthReach(p);
		int hold = clamp(int(PNum(p, "rsqgn_face_hold", 12)), 1, 70);
		bool atMouth = mouth <= reach;
		if (!squeeze) faceReady = true;
		if (squeeze && atMouth) { faceTic++; faceMiss = 0; }
		else if (faceTic > 0 && ++faceMiss > FACE_SLACK) { faceTic = 0; faceMiss = 0; }
		if (faceReady && faceTic >= hold)
		{
			faceReady = false;
			faceTic = 0;
			faceMiss = 0;
			if (dbg) Console.Printf("RSQGN teeth t%d: hand %d, squeezed by %s, %.2f m from the mouth (reach %.2f) for %d tics", level.maptime, h, by, mouth, reach, hold);
			Send("rsqgn_pin", 1);
			Wait(n);
		}
		else if (dbg && (squeeze || atMouth) && level.maptime % 5 == 0)
		{
			Vector3 e = RSQGN_Geo.Eyes(pmo);
			Vector3 hp = RSQGN_Geo.Pos(pmo, h);
			Console.Printf("RSQGN face t%d hand %d mouth %.2f m (reach %.2f) squeeze %s held %d/%d ready %d; eyes %.2f m over viewz, hand %.2f m under the eyes",
				level.maptime, h, mouth, reach, by, faceTic, hold, faceReady, (e.z - p.viewz) * RSQGN_Geo.Ps(pmo) / RSQGN_Geo.Vu(),
				(e.z - hp.z) * RSQGN_Geo.Ps(pmo) / RSQGN_Geo.Vu());
		}
	}

	// WHAT LEAVES THE HAND (THE BALL RULE, 2026-12-14 evening; owner: "do you not know what throwing a baseball is?"): the
	// way the hand was going at the release, in full 3D (a fastball forward-and-down, a lob or an underhand toss up), at the
	// hand's own speed, scaled only so it lands where a real ball from that release would land (it falls at 0.35 of Doom's
	// gravity, 1.54 x real: RSQGN_Throw.BallMps, about 1.3 x), x the weight factor (NADE_KG: 1.02), at most 40 m/s, up to 75
	// degrees, the run you were in on top; a monster a few degrees off the throw is pulled onto, heading and arc
	// (RSQGN_Throw.Assist). Until then: the hand x 3 along 70% the arm and 30% where the hand points, laid down to 40
	// degrees, a 12-degree heading-only cone, over a reading that averaged the stroke a tic before the release.
	const NADE_KG = 0.4;
	const NADE_GAIN = 2.0;
	static Vector3 LaunchVel(PlayerPawn pmo, int h, double ms, Vector3 v, Vector3 at)
	{
		Vector3 line = RSQGN_Throw.Line(pmo, h, v);
		// TWICE AS HARD (owner 2026-12-15 16:23: "why is grenade throw weak as shit, i said baseball not waterballoon"): the
		// ball rule's speed x NADE_GAIN, still under 40 m/s
		double lm = min(40.0, RSQGN_Throw.BallMps(pmo, ms, NADE_KG, RSQGN_Throw.FALL_GRAVITY) * NADE_GAIN);
		Vector3 tv = RSQGN_Throw.LaunchVel(pmo, line, lm, true, RSQGN_Throw.BALL_MAX_UP);
		return RSQGN_Throw.Assist(pmo, tv, at, RSQGN_Throw.FALL_GRAVITY);
	}

	private void SendThrow(PlayerPawn pmo, int h, double ms, Vector3 v)
	{
		Vector3 at = RSQGN_Geo.Pos(pmo, h) + RSQGN_Geo.FromHand(pmo, h, (NADE_F, NADE_L, NADE_U));
		Vector3 tv = LaunchVel(pmo, h, ms, v, at);
		RSQGN_Throw.Log(pmo, h, "thrown", ms, RSQGN_Throw.Mps(pmo, tv - pmo.vel));
		Send("rsqgn_at", int(at.x * 8), int(at.y * 8), int(at.z * 8));
		Send("rsqgn_v", int(tv.x * 100), int(tv.y * 100), int(tv.z * 100));
		Send("rsqgn_throw", int(ms * 100));
	}

}

// It went off in the hand: the same blast and damage as a thrown one, credited to its owner.
class RSQGN_HandBlast : Actor
{
	int kind;	// THE KINDS: what went off in the hand
	Default
	{
		+NOBLOCKMAP +NOGRAVITY +DONTSPLASH +NOTELEPORT
		Radius 1;
		Height 1;
		DamageType "Explosive";
		Obituary "%o was popped by %k's grenade";
	}
	States
	{
	Spawn:
		TNT1 A 0 NoDelay { RSQGN_Kind.Look(self, kind, target); }
		TNT1 A 1 { RSQGN_Thrown.Blast(self, target, 0, 1.0); }
		TNT1 A 1 { RSQGN_Thrown.Blast(self, target, 1, 1.0); }
		Stop;
	}
}

// AN UNDER-BARREL LAUNCHER'S GRENADE GOING OFF (RSQGN_Service "burst", 2026-11-17): BD22 VR Reloaded's Rifle and
// Machinegun fire the grenade loaded from RSQ Tactical Rig's grenade spot as their own 40 mm round; where it bursts, this
// is the grenade of its kind going off -- the hand blast's own states (the kind's Look, then the blast's two parts), only
// the obituary names the launcher.
class RSQGN_RoundBlast : RSQGN_HandBlast
{
	Default
	{
		Obituary "%o was popped by %k's launched grenade";
	}
}
