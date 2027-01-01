// RSQ FlashFlare -- THE FLARE GUN (owner 2026-12-18 17:58: "get flaregun mesh from RSQ Blood repo and write us up a
// flaregun, give it the range of our quick-grenade but make sure it comes out of the flaregun, not our face like the
// quick-grenade. have it use our flares for ammo, and live in the flare's tacrig spot").
//
// WHAT: Flare Pocket (rsqff_gun, on by default) "Flare Gun": the flare pocket -- and with RSQ Tactical Rig its flare
// holster, the same place and the same network events -- holds a flare gun instead of loose flares. The off hand's grip
// there takes it (as it took a flare: "rsqff_take"), the grip there again puts it back ("rsqff_back"), and the off
// hand's trigger fires ONE OF OUR FLARES (RSQFF_Ammo), lit, out of the barrel's end along the barrel. The flare in
// flight is the road flare itself (RSQFF_Flare): it strikes and sets alight what it hits, bounces, lies and burns for
// Burn Time, lights the room (dynamic light, or RSQ Texture Lights' field), all as a thrown one does.
// "Hand Flares" (rsqff_gun 0): the pocket gives loose flares, as before.
// THE FLIGHT is RSQ Grenade's Quick Grenade's (hand.zs: Brutal Doom's A_ThrowGrenade numbers): 45 units a tic, half the
// pawn's own speed added, gravity 0.7; from the muzzle, not from the pawn (and without the quick throw's 5 up: a barrel
// aims). A muzzle through a wall: the flare starts where the wall stops it (Release's own check).
// THE MESH, since 2026-12-24 (owner: "flashlight, flaregun, i forgot those"): forged, a break-open signal pistol, its barrel's end and its bore where the old
// gun's were, RSQ Avatar's hand closed on its grip when a body is worn (Gadgets/tools/forge/others.py). Before that: iAmErmac's ZBloody Hell VR flare gun, as RSQ Blood Reloaded builds it for the off hand (its pk3 0.2:
// models/rsqbl/flaregun body.obj + barrels.obj, its MODELDEF Scale / Offset, the grip at the hand; CREDITS.txt). No
// hand is drawn on it, as on that pack's guns.
// THE RIG needs no change: it asks "flare.phase" (the gun in the hand answers 1, "can go back"), sends our two events
// and draws RSQFF_Stowed at its holster, which shows the gun while Flare Pocket says Flare Gun (items.zs).
// ONE FLARE IN THE BARREL: after a shot it is empty until a flick down of the gun hand or the engine's reload
// buttons (BT_RELOAD, BT_OFFHANDRELOAD) load the next ("rsqff_gunload"). It is a tool for the off hand, not a weapon.
// NETPLAY: the shot is one network event with no arguments; the muzzle is worked out on the play side from the pawn's
// synced hand fields, as the flashlight's beam is. Not run in a headset, in netplay or over a save.
class RSQFF_Gun : Weapon
{
	mixin RSQFF_CarryArms;
	String prevOff;          // the weapon the off hand held before (rides the item over a level change, as RSQFF_Held's)

	Default
	{
		Weapon.SelectionOrder 99999;
		Weapon.AmmoUse 0;
		Weapon.Kickback 0;
		Tag "Flare Gun";
		+WEAPON.OFFHANDWEAPON
		+WEAPON.NOAUTOFIRE +WEAPON.NOALERT +WEAPON.NOAUTOSWITCHTO +WEAPON.CHEATNOTWEAPON +WEAPON.WIMPY_WEAPON
		+WEAPON.NO_AUTO_SWITCH
		+INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE
	}
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	Select:
		QFFG A 1 A_Raise(24);
		Loop;
	Deselect:
		QFFG A 1 A_Lower(24);
		Loop;
	Ready:
		QFFG A 1 { A_WeaponReady(WRF_NOFIRE); let q = player ? player.FindPSprite(OverlayID()) : null; if (q) q.Sprite = GetSpriteIndex(RSQFF_Torch.Hands(player, 'QFFG', 'QFGS', 'QFGD', 'QFGM')); }
		Loop;
	Fire:
		QFFG A 1;
		Goto Ready;
	Frames:
		QFFG B 0; QFGS A 0; QFGD A 0; QFGM A 0;
		Stop;
	}
}

extend class RSQFF_Handler
{
	const PH_GUN = 3;            // the flare gun in the off hand
	const GUN_SPEED = 45.0;      // units a tic along the barrel (the Quick Grenade's)
	const GUN_GRAVITY = 0.7;     // (the Quick Grenade's: HandGrenade's)
	const GUN_NEXT = 18;         // tics between shots (RSQ Blood Reloaded's flare gun: 18)
	// the barrel of models/rsqff/flaregun, cm in the gun's own space (x along the barrel, z up; the grip at 0 0 0)
	const MUZ_X = 19.3;
	const BRE_X = 5.0;
	const BORE_Z = 7.9;
	int gunNext[MAXPLAYERS];
	bool gunLoaded[MAXPLAYERS];      // a flare in the barrel (it comes out of its place loaded)

	static bool GunOn() { let c = RSQFF_CvKeep.Find("rsqff_gun"); return !c || c.GetBool(); }

	// a point of the gun drawn in the off hand. RSQFF_Geo.HandPoint is written for the flare's MODELDEF Offset (0 -24 -10);
	// the gun's is RSQ Blood Reloaded's (0 -30 -5): 6 along and 5 up of the flare's, un-scaled by the weapon scale
	static Vector3 GunPoint(PlayerPawn pmo, double mx, double mz)
	{
		let wsv = RSQFF_CvKeep.Find("vr_weaponScale");
		double ws = wsv ? max(0.1, wsv.GetFloat()) : 1.02;
		return RSQFF_Geo.HandPoint(pmo, 1, mx + 6.0 / ws, 0, mz + 5.0 / ws);
	}

	// Take, with Flare Pocket: Flare Gun: the gun into the off hand; no flare leaves the pocket until it fires
	private bool GunTake(PlayerPawn pmo, int n)
	{
		if (!GunOn()) return false;
		let p = pmo.player;
		let cur = p.OffhandWeapon;
		prevOff[n] = (cur && !(cur is "RSQFF_Held") && !(cur is "RSQFF_Gun")) ? String.Format("%s", cur.GetClassName()) : "";
		let w = Weapon(pmo.FindInventory("RSQFF_Gun"));
		if (!w) { pmo.GiveInventory("RSQFF_Gun", 1); w = Weapon(pmo.FindInventory("RSQFF_Gun")); }
		if (!w) return true;
		RaiseOff(p, w);
		phase[n] = PH_GUN;
		gunLoaded[n] = true;
		RSQFF_Gun(w).prevOff = prevOff[n];
		takeTic[n] = level.maptime;
		if ((rsqff_sound ? 1.0 : 0.0) > 0) pmo.A_StartSound("rsqff/take", CHAN_AUTO, CHANF_LOCAL, 0.5);
		RSQFF_Buzzer.Start(pmo, 1, 0.25, 3);
		if (Debug(p)) Console.Printf("RSQFF gun take t%d: the flare gun in the off hand (had %s), %d flares", level.maptime, prevOff[n] == "" ? "nothing" : prevOff[n], pmo.CountInv("RSQFF_Ammo"));
		return true;
	}

	private void GunBack(PlayerPawn pmo, int n, bool sound)
	{
		phase[n] = PH_NONE;
		OffBack(pmo, n);
		if (sound && (rsqff_sound ? 1.0 : 0.0) > 0) pmo.A_StartSound("rsqff/take", CHAN_AUTO, CHANF_LOCAL, 0.5);
		if (Debug(pmo.player)) Console.Printf("RSQFF gun back t%d: the flare gun is home", level.maptime);
	}

	// every tic while it is out (Keep): gone from the hand any other way, dead, or the pack off: home
	private void GunKeep(PlayerPawn pmo, int n)
	{
		if (!(pmo.player.OffhandWeapon is "RSQFF_Gun") || pmo.health <= 0 || !On()) GunBack(pmo, n, false);
	}

	private void GunFire(PlayerPawn pmo, int n, bool far = false)
	{
		if (phase[n] != PH_GUN || pmo.health <= 0 || level.maptime < gunNext[n]) return;
		let p = pmo.player;
		if (!gunLoaded[n] && pmo.CountInv("RSQFF_Ammo") > 0)
		{
			// fired and not loaded again: a dry click and a word on how
			gunNext[n] = level.maptime + 8;
			if ((rsqff_sound ? 1.0 : 0.0) > 0) pmo.A_StartSound("rsqff/click", CHAN_AUTO, CHANF_LOCAL, 0.6);
			if (!Toast(pmo, "reload", "Flick down to reload")) pmo.A_Print("Flick down to reload", 1);
			if (Debug(p)) Console.Printf("RSQFF gun t%d: not loaded", level.maptime);
			return;
		}
		if (pmo.CountInv("RSQFF_Ammo") <= 0)
		{
			gunNext[n] = level.maptime + 8;
			if ((rsqff_sound ? 1.0 : 0.0) > 0) pmo.A_StartSound("rsqff/click", CHAN_AUTO, CHANF_LOCAL, 0.6);
			if (!Toast(pmo, "ammo", "No flares left")) pmo.A_Print("No flares left", 1);
			if (Debug(p)) Console.Printf("RSQFF gun t%d: empty", level.maptime);
			return;
		}
		gunNext[n] = level.maptime + GUN_NEXT;
		gunLoaded[n] = false;
		pmo.TakeInventory("RSQFF_Ammo", 1);
		// the muzzle and the barrel's line: the hand's own in VR, else from the view (a flat screen has no hand)
		Vector3 at, dir;
		if (RSQFF_Geo.InVR(pmo))
		{
			at = GunPoint(pmo, MUZ_X, BORE_Z);
			dir = at - GunPoint(pmo, BRE_X, BORE_Z);
			double dl = dir.Length();
			dir = dl > 0.001 ? dir / dl : (cos(pmo.angle), sin(pmo.angle), 0);
		}
		else
		{
			dir = (cos(pmo.angle) * cos(pmo.pitch), sin(pmo.angle) * cos(pmo.pitch), -sin(pmo.pitch));
			at = pmo.Pos + (0, 0, pmo.player.viewz - pmo.Pos.z - 6) + dir * 16 + (sin(pmo.angle), -cos(pmo.angle), 0) * -8;
		}
		// a hand never further than an arm's length, and a muzzle through a wall leaves from where the wall stops it (Release)
		Vector3 mid = pmo.Pos + (0, 0, pmo.Height * 0.6);
		if ((at - mid).Length() > 96) at = mid;
		Vector3 dv = at - mid;
		double dvl = dv.Length();
		if (dvl > 0.5)
		{
			FLineTraceData tr;
			pmo.LineTrace(VectorAngle(dv.x, dv.y), dvl, -atan2(dv.z, dv.xy.Length()), TRF_THRUACTORS, mid.z - pmo.pos.z, 0, 0, tr);
			if (tr.HitType != TRACE_HitNone && tr.Distance < dvl) at = mid + dv / dvl * max(0, tr.Distance - 4);
		}
		let f = RSQFF_Flare(Actor.Spawn("RSQFF_Flare", at, NO_REPLACE));
		if (f)
		{
			f.target = pmo;
			f.ownerNum = n;
			// the long shot: twice the range is the square root of two times the speed (a thrown thing's reach goes by
			// its speed squared)
			f.vel = dir * (GUN_SPEED * (far ? 1.4142 : 1.0)) + (pmo.vel.x, pmo.vel.y, 0) * 0.5;
			f.Gravity = GUN_GRAVITY;
			f.angle = atan2(dir.y, dir.x);
			f.pitch = -asin(clamp(dir.z, -1, 1));
			f.Ignite(BurnTics(), 0);
			lit.Push(f);
		}
		if ((rsqff_sound ? 1.0 : 0.0) > 0) pmo.A_StartSound("rsqff/strike", CHAN_WEAPON, 0, 1.0);
		RSQFF_Buzzer.Start(pmo, 1, 0.9, 5);
		if (Debug(p))
		{
			Vector3 hp = RSQFF_Geo.Pos(pmo, 1), mz = GunPoint(pmo, MUZ_X, BORE_Z), bz = GunPoint(pmo, BRE_X, BORE_Z);
			Console.Printf("RSQFF gun fire t%d: %s; the off hand at (%.1f %.1f %.1f), the muzzle by the hand's own fields (%.1f %.1f %.1f), the breech (%.1f %.1f %.1f)", level.maptime, RSQFF_Geo.InVR(pmo) ? "VR" : "flat", hp.x, hp.y, hp.z, mz.x, mz.y, mz.z, bz.x, bz.y, bz.z);
		}
		if (Debug(p)) Console.Printf("RSQFF gun fire t%d: from (%.0f %.0f %.0f) along (%.2f %.2f %.2f), %d flares left", level.maptime, at.x, at.y, at.z, dir.x, dir.y, dir.z, pmo.CountInv("RSQFF_Ammo"));
	}

	// the next flare into the barrel (a flick down or the reload button: handler.zs Hands)
	private void GunLoad(PlayerPawn pmo, int n)
	{
		if (phase[n] != PH_GUN || gunLoaded[n] || pmo.health <= 0) return;
		if (pmo.CountInv("RSQFF_Ammo") <= 0)
		{
			if (!Toast(pmo, "ammo", "No flares left")) pmo.A_Print("No flares left", 1);
			return;
		}
		gunLoaded[n] = true;
		gunNext[n] = max(gunNext[n], level.maptime + 6);
		if ((rsqff_sound ? 1.0 : 0.0) > 0) pmo.A_StartSound("rsqff/take", CHAN_AUTO, CHANF_LOCAL, 0.7);
		RSQFF_Buzzer.Start(pmo, 1, 0.5, 4);
		if (Debug(pmo.player)) Console.Printf("RSQFF gun load t%d: loaded (%d flares)", level.maptime, pmo.CountInv("RSQFF_Ammo"));
	}
}
