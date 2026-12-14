// RSQ FnF -- THE FLASHLIGHT (owner 11-03 20:38: "I support the flashlight proposal. Allow for selectable size, color, and
// quality."). docs/FLASHLIGHT_PROPOSAL.md's B+: one real spot light from the lens, a see-through additive cone you can see in
// the air, cut where it meets a wall or a monster (one trace), and a soft hotspot where it lands.
//
// IN VR:
//   1. TAKE: the OFF hand at the flashlight clip, grip: the flashlight is in that hand, ON (a click). The main hand keeps its
//      gun. The clip: with RSQ Tactical Rig on, a hand's width behind the rig's flare holster on the off hand's hip (owner
//      11-11 15:19, Clip below; code only, not shown); without the rig, on your chest on the OFF hand's own side.
//   2. That hand's TRIGGER turns it off and on.
//   3. PUT BACK: grip at the clip again. Anything else that takes the off hand (a flare from the pocket, another weapon,
//      death) puts it away; given the hand back by the flare, it comes back as it was (on or off). On a new level it stays
//      in the hand, switched off.
//   With a flare in the off hand the clip does nothing (one thing in the hand at a time).
// HELD in Brutal Doom 22 VR Reloaded's shotgun pump / forend support hand (fbx_s192_L.md3 frame 1; tools/gen_torch.py),
// drawn in BD22 VR's off-hand MODELDEF placement (as the flare is), toned by its Hand Skin Tone (model slot 7).
//
// BUDGET (FLASHLIGHT_PROPOSAL.md 2: a spot light costs like a point light of its whole range): ONE spot light per flashlight,
// no shadow map, its range set by Beam Quality (Quest 448, PCVR 640, High 896). The cone is one model, unlit (additive,
// full bright, drawn AddStencil in the beam's colour); the hotspot one sprite, no light; one LineTrace a tic (every 2nd tic
// on Quest). Dust (PCVR, High) is particles, no actors.
// THE CONE IS A WORLD ACTOR, NEVER AN OVERLAY OF THE HAND (owner 11-05 06:02: "the flashlight hides enemy sprites when over
// them?"): in VR QuestZDoom 17.3 draws the player's HUD models after the opaque scene and before the translucent pass
// (hw_drawinfo.cpp: DrawPlayerSprites ahead of RenderTranslucent when RenderPlayerSpritesInScene) with depth writes on and
// their depth squeezed into the near 0.3 (hw_models.cpp BeginDrawHUDModel), and every sprite is drawn in that translucent
// pass (hw_drawlistadd.cpp AddSprite), so a beam drawn with the hand (11-05 01:15 to 06:02) hid every monster behind it. An
// AddStencil actor is drawn in the translucent pass itself, sorted, with no depth writes. Its lag (owner 11-05 00:43: "The
// flashlight cone lags") is met by moving it a tic ahead each tic: the engine draws it between where it was (Prev, set to
// the lens now) and where it is (one tic on), so it sits on the hand instead of a tic behind.
// 2026-11-27 (owner: "figure a way to get the flashlight beam not lagging with the flashlight mesh"): only the cone's
// PLACE was led; its DIRECTION, and the light's place and direction, were the hand's at the tic and stood for the whole
// tic while the engine drew the flashlight from the live controller every frame. Now the direction is led too and the
// light half a tic (Beam, "THE BEAM AHEAD OF THE HAND"). Code only, not run.
//
// THE OTHER MODS, BY NAME:
//   RSQ Tactical Rig: the clip hangs where the rig says, beside its flare holster ("torch.x/y/z", owner 11-11), else on its
//     body ("body.yaw"); while the off hand is in one of its places the grip is the rig's. A holster of the rig's could
//     take and put back the flashlight with the network events "rsqff_fl_take" / "rsqff_fl_back" (no mod sends them today:
//     only this mod's own grip at the clip), and ask "torch.phase" (RSQFF_TorchService, below).
//   RSQ Glow In The Dark: carries DarkDoomZ (Caligari87) without its own flashlight, so this is the only flashlight; its
//     Beam Look row can borrow DarkDoomZ's beam (ddzlight.zs). (The old stand-down of a second, DarkDoomZ flashlight was
//     removed 2026-11-09.)
//
// NETPLAY, the series' way: the hands are read on the console player's machine; take, put back and the switch travel as
// network events. The beam follows each player's synced hand on every machine.

class RSQFF_Torch : Weapon
{
	const GLOW = 7312;       // the overlay layer of the glowing lens
	const METER = 7313;      // the overlay layer of the battery meter on the body (QFFM A-K: 0-10 steps lit; battery.zs)
	// 2026-11-27 (owner, F6: "remember it across maps"): the weapon the off hand held before the flashlight, kept here as
	// well as on the handler (RSQFF_Torches.Take / OffBack), so it is still known after a level change. Code only, not run.
	String prevOff;

	Default
	{
		Weapon.SelectionOrder 99999;
		Weapon.AmmoUse 0;
		Weapon.Kickback 0;
		Tag "Flashlight";
		Inventory.Icon "WRITORCH";   // drawn for the series (Wheel/sources/icons/gen_item_icons.py; owner 2026-11-05)
		+WEAPON.OFFHANDWEAPON
		+WEAPON.NOAUTOFIRE +WEAPON.NOALERT +WEAPON.NOAUTOSWITCHTO +WEAPON.CHEATNOTWEAPON +WEAPON.WIMPY_WEAPON
		+WEAPON.NO_AUTO_SWITCH
		+INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE
	}

	// QFFT A in the hand, C no hand drawn (Show Hand off); D the glowing lens, an overlay drawn full bright while it is on
	action void A_RSQFFTorchReady()
	{
		A_WeaponReady(WRF_NOFIRE);
		if (!player || !player.mo) return;
		let psp = player.FindPSprite(PSP_OFFHANDWEAPON);
		if (!psp || player.OffhandWeapon != invoker) return;
		let hc = RSQFF_CvKeep.Get("rsqff_hand", player);
		bool hand = !hc || hc.GetBool();
		psp.Frame = hand ? 0 : 2;
		int n = player.mo.PlayerNumber();
		bool on = RSQFF_Torches.IsOn(n);
		let gl = player.FindPSprite(GLOW);
		if (on && !gl) A_Overlay(GLOW, "Glow");
		else if (!on && gl) player.SetPSprite(GLOW, null);
		// THE BATTERY METER on the flashlight's body (battery.zs), while the battery is in use: its frame is the steps lit
		int step = RSQFF_Battery.Shown(n);
		let mt = player.FindPSprite(METER);
		if (step < 0) { if (mt) player.SetPSprite(METER, null); }
		else
		{
			if (!mt) { A_Overlay(METER, "Meter"); mt = player.FindPSprite(METER); }
			if (mt) mt.Frame = step;
		}
	}

	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	Select:
		QFFT A 1 A_Raise(24);
		Loop;
	Deselect:
		QFFT A 1 A_Lower(24);
		Loop;
	Ready:
		QFFT A 1 A_RSQFFTorchReady;
		Loop;
	Fire:
		QFFT A 1;
		Goto Ready;
	Glow:
		QFFT D 1 Bright;
		Loop;
	Meter:
		QFFM A -1 Bright;
		Stop;
	Frames:
		QFFT BC 0;
		QFFM ABCDEFGHIJK 0;
		Stop;
	}
}

// the beam's one light: a spot light at the lens, turned to the beam each tic
class RSQFF_TorchSpot : SpotLight
{
	Default
	{
		+DYNAMICLIGHT.NOSHADOWMAP
		+DYNAMICLIGHT.ATTENUATE
	}
}

// the visible beam: tools/gen_torch.py's cone (along model +Z), turned by pitch + 90, its frame the length (A-Z, 1/26 steps),
// QFFC the Quest cone, QFFK the two-layer one. AddStencil: drawn in the translucent pass with no depth writes, so it never
// hides a monster behind it (11-05 06:02)
class RSQFF_TorchCone : Actor
{
	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +DONTSPLASH +NOTONAUTOMAP +NOTELEPORT
		// 2026-11-27 (owner: "the flashlight beam not lagging with the flashlight mesh"): the engine draws a model at its
		// tic's angles unless this is set; with it the cone turns between tics as it already moves (RSQFF_Torches.Beam)
		+INTERPOLATEANGLES
		RenderStyle "AddStencil";
		Alpha 0.3;
		RenderRadius 1024;
		Radius 1; Height 1;
	}
	States
	{
	Spawn:
		QFFC A -1 Bright;
		Stop;
	Frames:
		QFFC ABCDEFGHIJKLMNOPQRSTUVWXYZ 0 Bright;
		QFFK ABCDEFGHIJKLMNOPQRSTUVWXYZ 0 Bright;
		Stop;
	}
}

// where the beam lands: one soft sprite, no light
class RSQFF_TorchHot : Actor
{
	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +DONTSPLASH +NOTONAUTOMAP +NOTELEPORT +FORCEXYBILLBOARD
		RenderStyle "AddStencil";
		Alpha 0.5;
		Radius 1; Height 1;
	}
	States
	{
	Spawn:
		QFFS A -1 Bright;
		Stop;
	}
}

class RSQFF_Torches : EventHandler
{
	// the lens and the beam's axis of torch_h.md3, md3 cm in the hand mesh's space (tools/gen_torch.py prints them)
	const LENS_X = 15.15;
	const LENS_Y = 1.70;
	const LENS_Z = 3.73;
	const AX_X = 0.933;
	const AX_Y = -0.250;
	const AX_Z = 0.259;
	const T_NONE = 0;
	const T_OFF = 1;
	const T_ON = 2;
	const RANDOM_COL = 98;
	const WARM_WHITE = 20;
	// 2026-11-27 (owner: "the flashlight beam not lagging with the flashlight mesh"; Beam, "THE BEAM AHEAD OF THE HAND")
	const LEAD_JUMP = 24.0;    // map units the lens moves in one tic that is no hand moving (a teleport, a new level)
	const LEAD_COS = 0.9;      // the beam turned further than this in one tic (about 26 degrees: a snap turn) is not led
	const LIGHT_LEAD = 0.5;    // tics the light is placed ahead of the hand (the engine holds a light still for a tic)
	const BODY_JUMP = 64.0;    // 2026-12-12: the body moved this much further than its velocity carried it (a teleport, a new level)
	const HOT_JUMP = 32.0;     // 2026-12-12: the hotspot moved this far between traces (the beam crossed an edge): not led

	// ---- synced ----
	int phase[MAXPLAYERS];
	bool resume[MAXPLAYERS];          // put away by something else while on: comes back on
	String prevOff[MAXPLAYERS];
	int pick[MAXPLAYERS];             // the colour picked at the last switch-on (Random)
	bool gripDown[MAXPLAYERS];
	RSQFF_TorchSpot spot[MAXPLAYERS];
	RSQFF_TorchSpill spill[MAXPLAYERS];   // Light Style DarkDoomZ, Fancy: its spill light (ddzlight.zs)
	RSQFF_TorchCone cone[MAXPLAYERS];
	RSQFF_TorchHot hot[MAXPLAYERS];
	Vector3 lastLens[MAXPLAYERS];     // the lens a tic ago (the cone is moved a tic ahead of the hand)
	Vector3 lastDir[MAXPLAYERS];      // the beam's direction a tic ago (2026-11-27: the cone is turned a tic ahead too)
	Vector3 lastBody[MAXPLAYERS];     // 2026-12-12: the body (RSQFF_HandSync.Body) a tic ago, the lead's hand-against-body
	Vector2 lastVel[MAXPLAYERS];      // 2026-12-12: the pawn's Vel.xy a tic ago (the move the body was expected to make)
	Vector3 hotMv[MAXPLAYERS];        // 2026-12-12: the hotspot's move a tic, from the last two traces (it is led as the cone is)
	Vector3 beamLens[MAXPLAYERS], beamDir[MAXPLAYERS];   // the beam this tic (map units; battery.zs: a kill in the beam)
	int beamRange[MAXPLAYERS];
	double beamOuter[MAXPLAYERS];
	// the battery (battery.zs): charge 0..1, primed on a player's first tic; the low-battery dim and its countdown
	double charge[MAXPLAYERS];
	bool battOk[MAXPLAYERS];
	int flick[MAXPLAYERS];
	double dimI[MAXPLAYERS], dimIn[MAXPLAYERS], dimOut[MAXPLAYERS];
	bool lastLensOk[MAXPLAYERS];
	double hitDist[MAXPLAYERS];       // map units along the beam to what it meets (0: nothing in reach)
	Vector3 hitPos[MAXPLAYERS], hitNorm[MAXPLAYERS];
	int traceAt[MAXPLAYERS];
	int takeWant[MAXPLAYERS];         // a take asked for while the engine steadies the gun (level.maptime + 1), as the flare's (handler.zs)
	int offKeyTic[MAXPLAYERS];        // when a key bound to +oh_attack last went down with the flashlight out (InputProcess)
	int lightsPeak;

	// ---- the console player's hands (local) ----
	private transient bool gripPrev, trigPrev, bodyPrimed;
	private transient int waitUntil, offKeySeen;
	private transient double myBodyYaw;

	static RSQFF_Torches Get() { return RSQFF_Torches(RSQFF_CvKeep.Handler("RSQFF_Torches")); }
	static bool FlOn() { let c = RSQFF_CvKeep.Find("rsqff_fl_on"); return !c || c.GetBool(); }
	static int SInt(String n, int d) { let c = RSQFF_CvKeep.Find(n); return c ? c.GetInt() : d; }
	static double SFloat(String n, double d) { let c = RSQFF_CvKeep.Find(n); return c ? c.GetFloat() : d; }
	static double LNum(String n, double d) { let c = RSQFF_CvKeep.Find(n); return c ? c.GetFloat() : d; }
	static bool Debug(PlayerInfo p) { let c = RSQFF_CvKeep.Get("rsqff_debug", p); return c && c.GetBool(); }

	static bool IsOn(int n)
	{
		let h = Get();
		return h && n >= 0 && n < MAXPLAYERS && h.phase[n] == T_ON;
	}

	// ---------------------------------------------------------------- the settings
	// Beam Size: the spot's inner and outer angles (the cone is drawn at the half-way angle)
	static void SizeAngles(out double inner, out double outer)
	{
		int s = clamp(SInt("rsqff_fl_size", 1), 0, 2);
		if (s == 0) { inner = 6; outer = 14; }
		else if (s == 1) { inner = 10; outer = 22; }
		else { inner = 16; outer = 32; }
	}
	// Beam Quality: Quest / PCVR / High -- the light's range, the cone, its brightness, dust, the trace's rate
	static int Quality() { return clamp(SInt("rsqff_fl_quality", 0), 0, 2); }
	static int Range() { int q = Quality(); return q == 0 ? 448 : (q == 1 ? 640 : 896); }

	// BEAM COLOUR: SIX (owner 2026-11-06: "Warm White, White, and the four Bossfight colours", no special powers): 20 Warm White
	// (the default), 0 White, and RSQ Miniboss's PALETTE (handler.zs): 21 Pink FF3CC8, 22 Cyan 40E0FF, 23 Amber FFB020, 24 Violet
	// A060FF. 98 Random draws one of the six at each switch-on. Any other value (the 18-colour list's 1-16, saved before) is read
	// as the nearest of the six by its old RGB (Nearest; handler.zs Migrate moves the saved value once, settings version 3).
	static int Six(int i) { static const int SIX[] = { 20, 0, 21, 22, 23, 24 }; return SIX[clamp(i, 0, 5)]; }
	static int Rgb(int c)
	{
		switch (c)
		{
			case 0: return 0xFFFFFF;
			case 21: return 0xFF3CC8;
			case 22: return 0x40E0FF;
			case 23: return 0xFFB020;
			case 24: return 0xA060FF;
		}
		return 0xFFDCA8;   // 20: Warm White
	}
	// the nearest of the six to a value of the old 18-colour list (its palette: VisualRewards tools/gen_dn_art.py PALETTE)
	static int Nearest(int c)
	{
		for (int i = 0; i < 6; i++) if (c == Six(i)) return c;
		if (c == RANDOM_COL) return c;
		static const int OLD[] = {
			0xFFFFFF, 0xB3BDD1, 0xFFEB38, 0xFFBD2E, 0xFF7A14, 0xFF291A, 0xDB0A42, 0xFF80C2, 0xFF2EF2,
			0xC299FF, 0x943DFF, 0x3D66FF, 0x70C2FF, 0x14F2FF, 0x14CCA3, 0x33FF4D, 0xB8FF24 };
		if (c < 0 || c >= OLD.Size()) return WARM_WHITE;
		int o = OLD[c], best = WARM_WHITE, bd = 0x7FFFFFFF;
		for (int i = 0; i < 6; i++)
		{
			int s = Rgb(Six(i));
			int dr = ((o >> 16) & 255) - ((s >> 16) & 255), dg = ((o >> 8) & 255) - ((s >> 8) & 255), db = (o & 255) - (s & 255);
			int d = dr * dr + dg * dg + db * db;
			if (d < bd) { bd = d; best = Six(i); }
		}
		return best;
	}
	static Color Shade(int c)
	{
		int rgb = Rgb(Nearest(c));
		return Color(255, (rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255);
	}

	// ---------------------------------------------------------------- events
	// THE SWITCH AS A KEY TOO (RSQ Tactical Rig cig.zs, the Zippo's trigger): a tap shorter than a tic never reaches the
	// command's button (rig, 11-03: a press 3 tics after a frame stall was missed), so the key going down counts as well.
	override bool InputProcess(InputEvent e)
	{
		if (e.Type != InputEvent.Type_KeyDown) return false;
		if (consoleplayer < 0 || consoleplayer >= MAXPLAYERS || phase[consoleplayer] == T_NONE) return false;
		String b = Bindings.GetBinding(e.KeyScan);
		if (b.MakeLower().IndexOf("+oh_attack") >= 0) EventHandler.SendNetworkEvent("rsqff_fl_key");
		return false;
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		int n = e.Player;
		if (n < 0 || n >= MAXPLAYERS || !playeringame[n]) return;
		let pmo = players[n].mo;
		if (!pmo) return;
		if (e.Name == "rsqff_grip") { gripDown[n] = e.Args[0] != 0; return; }
		if (e.Name == "rsqff_fl_key") { offKeyTic[n] = level.maptime; return; }
		if (e.Name == "rsqff_fl_take") { takeWant[n] = level.maptime + 1; return; }   // Keep takes it once the steadying lets go
		if (e.Name == "rsqff_fl_back") { Back(pmo, n); return; }
		if (e.Name == "rsqff_fl_toggle") { SetOn(pmo, n, phase[n] != T_ON); return; }
	}

	private void Take(PlayerPawn pmo, int n)
	{
		let p = pmo.player;
		if (phase[n] != T_NONE || pmo.health <= 0 || !FlOn()) return;
		let fh = RSQFF_Handler.Get();
		if (fh && fh.phase[n] != 0) { if (Debug(p)) Console.Printf("RSQFF torch t%d: the off hand holds a flare", level.maptime); return; }
		let cur = p.OffhandWeapon;
		prevOff[n] = (cur && !(cur is "RSQFF_Torch") && !(cur is "RSQFF_Held")) ? String.Format("%s", cur.GetClassName()) : "";
		let w = Weapon(pmo.FindInventory("RSQFF_Torch"));
		if (!w) { pmo.GiveInventory("RSQFF_Torch", 1); w = Weapon(pmo.FindInventory("RSQFF_Torch")); }
		if (!w) return;
		RSQFF_Handler.RaiseOff(p, w);
		let tw = RSQFF_Torch(w);
		if (tw) tw.prevOff = prevOff[n];   // 2026-11-27 (owner, F6: "remember it across maps"): it rides the item too
		phase[n] = T_OFF;
		if (SInt("rsqff_sound", 1) > 0) pmo.A_StartSound("rsqff/take", CHAN_AUTO, CHANF_LOCAL, 0.5);   // FF1: Sounds gates it
		RSQFF_Buzzer.Start(pmo, 1, 0.25, 3);
		if (Debug(p)) Console.Printf("RSQFF torch take t%d: the flashlight in the off hand (had %s)", level.maptime, prevOff[n] == "" ? "nothing" : prevOff[n]);
		SetOn(pmo, n, true);
	}

	private void Back(PlayerPawn pmo, int n)
	{
		if (phase[n] == T_NONE) return;
		phase[n] = T_NONE;
		resume[n] = false;
		LightsOff(n);
		OffBack(pmo, n);
		if (SInt("rsqff_sound", 1) > 0) pmo.A_StartSound("rsqff/take", CHAN_AUTO, CHANF_LOCAL, 0.5);   // FF1: Sounds gates it
		if (Debug(pmo.player)) Console.Printf("RSQFF torch back t%d: on the clip again", level.maptime);
	}

	void SetOn(PlayerPawn pmo, int n, bool on)
	{
		if (phase[n] == T_NONE) return;
		// THE BATTERY (battery.zs): an empty one does not switch on (the click, and it stays off)
		if (on && RSQFF_Battery.Empty(n))
		{
			if (SInt("rsqff_sound", 1) > 0) pmo.A_StartSound("rsqff/click", CHAN_AUTO, CHANF_LOCAL, 0.6);
			if (Debug(pmo.player)) Console.Printf("RSQFF torch t%d: the battery is empty: it stays off", level.maptime);
			on = false;
			if (phase[n] == T_OFF) return;
		}
		phase[n] = on ? T_ON : T_OFF;
		if (on && SInt("rsqff_fl_color", 20) == RANDOM_COL)
		{
			// FF10 (11-16): a new colour at each switch-on, never the one it had
			int was = pick[n], nw = was;
			for (int t = 0; t < 8 && nw == was; t++) nw = Six(random[rsqff_torch](0, 5));
			pick[n] = nw;
		}
		if (!on) LightsOff(n);
		traceAt[n] = 0;
		if (SInt("rsqff_sound", 1) > 0) pmo.A_StartSound("rsqff/click", CHAN_AUTO, CHANF_LOCAL, 0.6);
		RSQFF_Buzzer.Start(pmo, 1, 0.15, 2);
		if (Debug(pmo.player))
		{
			double i, o; SizeAngles(i, o);
			Console.Printf("RSQFF torch t%d: %s (size %d: %.0f/%.0f deg, quality %d: range %d, colour %d)", level.maptime, on ? "on" : "off",
				SInt("rsqff_fl_size", 1), i, o, Quality(), Range(), SInt("rsqff_fl_color", 20) == RANDOM_COL ? pick[n] : SInt("rsqff_fl_color", 20));
		}
	}

	// the off hand gets back what it had: that weapon, else BD22 VR's empty hands (RSQ_Hands, by name), else nothing
	// 2026-11-27 (owner, F6: "remember it across maps"): this handler is new on every map, so its prevOff is empty after
	// a level change; the flashlight itself (RSQFF_Torch.prevOff, set in Take) travels with the player and is read when
	// the handler has none. A remembered weapon no longer carried: RSQ_Hands or nothing, as before. Code only, not run.
	private void OffBack(PlayerPawn pmo, int n)
	{
		let p = pmo.player;
		let tw = RSQFF_Torch(pmo.FindInventory("RSQFF_Torch"));
		String was = prevOff[n];
		if (was == "" && tw && tw.prevOff != "")
		{
			was = tw.prevOff;
			if (Debug(p)) Console.Printf("RSQFF torch t%d: the off hand held %s before the flashlight (kept on the flashlight from the last map)", level.maptime, was);
		}
		if (tw) tw.prevOff = "";
		if (!(p.OffhandWeapon is "RSQFF_Torch")) { prevOff[n] = ""; return; }
		p.SetPSprite(RSQFF_Torch.GLOW, null);
		Weapon want = null;
		class<Weapon> pc = was;
		if (pc) want = Weapon(pmo.FindInventory(pc));
		if (!want)
		{
			String hn = "RSQ_Hands";
			class<Weapon> hc = hn;
			if (hc) want = Weapon(pmo.FindInventory(hc));
		}
		prevOff[n] = "";
		if (want && want.bOffhandWeapon) { p.OffhandWeapon = null; RSQFF_Handler.RaiseOff(p, want); return; }
		p.SetPsprite(PSP_OFFHANDWEAPON, null);
		p.OffhandWeapon = null;
	}

	private void LightsOff(int n)
	{
		if (spot[n]) spot[n].Destroy();
		if (spill[n]) spill[n].Destroy();
		spill[n] = null;
		if (cone[n]) cone[n].Destroy();
		if (hot[n]) hot[n].Destroy();
		spot[n] = null; cone[n] = null; hot[n] = null;
		lastLensOk[n] = false;
		hitDist[n] = 0;
		hotMv[n] = (0, 0, 0);
		beamRange[n] = 0;
	}

	override void WorldThingDied(WorldEvent e) { RSQFF_Battery.Died(self, e); }

	// ---------------------------------------------------------------- every tic
	override void WorldTick()
	{
		int live = 0;
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n] || !players[n].mo) { if (phase[n] != T_NONE) { phase[n] = T_NONE; LightsOff(n); } continue; }
			Keep(players[n].mo, n);
			RSQFF_Battery.Tick(self, players[n].mo, n);
			if (spot[n]) live++;
		}
		lightsPeak = max(lightsPeak, live);
		let me = players[consoleplayer];
		if (me && me.mo && FlOn()) Hands(me.mo);
	}

	private void Keep(PlayerPawn pmo, int n)
	{
		let p = pmo.player;
		// THE TAKE WAITS FOR THE ENGINE'S TWO-HAND STEADYING, as the flare's does (handler.zs Keep, its reason written out
		// there): an off-hand weapon raised while the engine steadies the gun can arrive invisible, and without the Tactical
		// Rig the clip is on the chest, near the gun hand (FINDINGS 2026-11-27 FnF F4). Up to the flare's TAKE_WAIT, then
		// a low buzz on the off hand says the take was let go.
		if (takeWant[n] > 0)
		{
			if ((p.WeaponState & WF_TWOHANDSTABILIZED) == 0) { takeWant[n] = 0; Take(pmo, n); }
			else if (level.maptime - takeWant[n] > RSQFF_Handler.TAKE_WAIT)
			{
				takeWant[n] = 0;
				RSQFF_Buzzer.Start(pmo, 1, 0.5, 6);
				if (Debug(p)) Console.Printf("RSQFF torch take t%d: let go (the grip held the gun steady for %d s)", level.maptime, RSQFF_Handler.TAKE_WAIT / TICRATE);
			}
		}
		bool inHand = p.OffhandWeapon is "RSQFF_Torch";
		if (phase[n] == T_NONE)
		{
			// given the hand back (the flare's put back or thrown, and it had the flashlight before): as it was
			if (inHand && pmo.health > 0 && FlOn())
			{
				phase[n] = T_OFF;
				if (resume[n]) SetOn(pmo, n, true);
				resume[n] = false;
			}
			else if (inHand) OffBack(pmo, n);
			return;
		}
		if (!inHand || pmo.health <= 0 || !FlOn())
		{
			resume[n] = inHand ? false : phase[n] == T_ON;
			phase[n] = T_NONE;
			LightsOff(n);
			if (inHand) OffBack(pmo, n);
			if (Debug(p)) Console.Printf("RSQFF torch t%d: put away (%s)", level.maptime, !inHand ? "the off hand took something else" : "dead or switched off");
			return;
		}
		if (phase[n] == T_ON) Beam(pmo, n);
	}

	// THE BEAM: the light, the cone and the hotspot from the lens along the flashlight's axis
	private void Beam(PlayerPawn pmo, int n)
	{
		Vector3 lens, dir;
		double ps = RSQFF_Geo.Ps(pmo);
		if (RSQFF_Geo.InVR(pmo))
		{
			lens = RSQFF_Geo.HandPoint(pmo, 1, LENS_X, LENS_Y, LENS_Z);
			Vector3 b = RSQFF_Geo.HandPoint(pmo, 1, LENS_X - AX_X * 10, LENS_Y - AX_Y * 10, LENS_Z - AX_Z * 10);
			dir = lens - b;
		}
		else
		{
			lens = pmo.Vec3Angle(10, pmo.angle - 20, pmo.height * 0.6);
			dir = (cos(pmo.angle) * cos(pmo.pitch), sin(pmo.angle) * cos(pmo.pitch), -sin(pmo.pitch));
		}
		double dl = dir.Length();
		dir = dl > 0 ? dir / dl : (cos(pmo.angle), sin(pmo.angle), 0);    // map units
		double yaw = atan2(dir.y, dir.x);
		double mapPitch = -asin(clamp(dir.z, -1, 1));
		Vector3 rd = (dir.x, dir.y, dir.z * ps);
		rd /= rd.Length();                                                   // the real direction (the cone is drawn in it)
		double realPitch = -asin(clamp(rd.z, -1, 1));

		double inner, outer; SizeAngles(inner, outer);
		int q = Quality();
		int range = Range();
		beamDir[n] = dir;
		beamLens[n] = lens;
		int c = SInt("rsqff_fl_color", 20);
		Color col = Shade(c == RANDOM_COL ? pick[n] : c);
		// LIGHT STYLE DARKDOOMZ (owner 11-06, item 9; ddzlight.zs, a zlib rewrite of DarkDoomZ's flashlight): its type's
		// colour, angles and radius, its spill light, from our lens
		RSQFF_DdzType ddz = null;
		if (RSQFF_DdzLight.On())
		{
			ddz = RSQFF_DdzLight.Get();
			RSQFF_DdzLight.Main(ddz, col, inner, outer, range);
		}
		// LOW BATTERY (battery.zs, Ermac's dim and flicker): the light's reach and the spot's angles, the cone fainter with it
		double dimI = 1.0, dimIn = 1.0, dimOut = 1.0;
		[dimI, dimIn, dimOut] = RSQFF_Battery.Dim(n);
		range = max(16, int(ceil(range * dimI)));
		inner *= dimIn;
		outer *= dimOut;
		beamRange[n] = range;
		beamOuter[n] = outer;

		// THE BEAM AHEAD OF THE HAND (owner 2026-11-27: "figure a way to get the flashlight beam not lagging with the
		// flashlight mesh"). WHY IT LAGGED: the engine draws the flashlight in the hand from the controller's pose of each
		// rendered frame; this runs once a tic (WorldTick), from the pose the last frame before the tic left in the pawn's
		// OffhandPos / OffhandAngle / OffhandPitch / OffhandRoll (RSQFF_Geo.HandPoint; no network event in between).
		//   THE CONE: its place was already led a tic (below), but its direction was set to the hand's at the tic and the
		//     engine drew it at exactly that until the next tic (a model's angles are only blended between tics with
		//     +INTERPOLATEANGLES, which the cone did not have): up to a tic behind a turning wrist, in 35 steps a second,
		//     and worst at the cone's far end. Now its angles are led as its place is: PrevAngles = the beam now (set
		//     through ClearInterpolation), Angles = the beam one tic on, so between tics the engine draws now + f x the
		//     last tic's turn, where a steadily turning hand is (RSQ Distance Grab's laser.zs, "LEADING THE HAND").
		//   THE LIGHT: the engine copies a dynamic light's place from its actor once a tic and never blends it between
		//     tics (a_dynlight.cpp UpdateLocation; hw_dynlightdata.cpp AddLightToList), so SetOrigin's `moving` does
		//     nothing for it and it stood where the lens was at the tic: 0 to 1 tic behind the hand, half a tic on
		//     average. It is now placed and turned LIGHT_LEAD (half) a tic ahead, so it is as often ahead as behind. It
		//     still steps 35 times a second: ZScript cannot move a light between tics.
		// A jump (a teleport, a new level, a snap turn) is led nowhere. What the beam meets (Trace) and a kill in the beam
		// (beamLens / beamDir, battery.zs) still use the hand as it is this tic. Code only, not run.
		// 2026-12-12 code read: the lead was the lens's whole WORLD move last tic, cut at LEAD_JUMP (24 units) -- so a Grapple
		// pull, a Distance Grab flight, a strafe-run or a fast lift (the body alone 24+ units a tic) dropped the lead and the
		// beam sat a full tic behind exactly when moving fastest (flicking led / not led near the line), and on every stop
		// it was still led a tic of walking ahead, then snapped back. Now the body is led by the move it makes THIS tic (its
		// Vel.xy: the players think before WorldTick, the pawn moves after it, p_tick.cpp) and the hand by its own move
		// against the body; a jump is the body landing far from where its velocity sent it (a teleport, a new level), the
		// hand jumping against the body, or a snap turn. Exact with the HandSync'd lens (RSQFF_Geo.HandPoint).
		Vector3 mv = (0, 0, 0), dv = (0, 0, 0);
		Vector3 body = RSQFF_HandSync.Body(pmo);
		if (lastLensOk[n])
		{
			Vector3 bodyMv = body - lastBody[n];
			Vector3 handMv = (lens - body) - (lastLens[n] - lastBody[n]);
			bool jump = (bodyMv.xy - lastVel[n]).Length() >= BODY_JUMP || handMv.Length() >= LEAD_JUMP || (dir dot lastDir[n]) < LEAD_COS;
			if (!jump)
			{
				mv = handMv + (pmo.Vel.x, pmo.Vel.y, bodyMv.z);
				dv = dir - lastDir[n];
			}
		}
		lastBody[n] = body;
		lastVel[n] = pmo.Vel.xy;
		lastLens[n] = lens;
		lastDir[n] = dir;
		lastLensOk[n] = true;
		Vector3 lightAt = lens + mv * LIGHT_LEAD;
		Vector3 ld = dir + dv * LIGHT_LEAD;
		double ldl = ld.Length();
		ld = ldl > 0.000001 ? ld / ldl : dir;
		double lightYaw = atan2(ld.y, ld.x);
		double lightPitch = -asin(clamp(ld.z, -1, 1));

		// the light
		// 2026-12-12 code read (ENGINE LIMIT, no fix here): the pool of light still steps 35 times a second -- QZD copies a
		// light's place from its actor once a tic (a_dynlight.cpp UpdateLocation) and draws it unblended
		// (hw_dynlightdata.cpp), so next to the cone (blended every frame) a fast wrist sweep shows the pool stepping.
		// LIGHT_LEAD only centres the error. Only an engine change (an interpolated position for actor lights) removes it.
		if (!spot[n]) spot[n] = RSQFF_TorchSpot(Actor.Spawn("RSQFF_TorchSpot", lens, NO_REPLACE));
		let s = spot[n];
		if (s)
		{
			s.SetOrigin(lightAt, true);
			s.angle = lightYaw;
			s.pitch = lightPitch;
			s.args[DynamicLight.LIGHT_RED] = col.r;
			s.args[DynamicLight.LIGHT_GREEN] = col.g;
			s.args[DynamicLight.LIGHT_BLUE] = col.b;
			// 2026-12-12 code read: the engine lights (and links every surface within) a sphere of TWICE the intensity
			// (a_dynlight.cpp UpdateLocation: radius = intensity * 2; GetRadius() = m_currentRadius * 2), so Range()
			// 448 / 640 / 896 lights 896 / 1280 / 1792 units: 4x the area FLASHLIGHT_PROPOSAL.md budgeted, re-linked every
			// tic the lens moves. KEPT as it is (lead): that reach is the look the owner tuned by eye; halving it would
			// halve the beam. If the frame rate in big rooms needs it, (range + 1) / 2 here is the switch.
			s.args[DynamicLight.LIGHT_INTENSITY] = range;
			s.SpotInnerAngle = inner;
			s.SpotOuterAngle = outer;
		}
		if (ddz && RSQFF_DdzLight.Spill() && !RSQFF_FakeLights.On())   // Fake Lights: the beam's one light only, no spill
		{
			if (!spill[n]) spill[n] = RSQFF_TorchSpill(Actor.Spawn("RSQFF_TorchSpill", lens, NO_REPLACE));
			if (spill[n]) RSQFF_DdzLight.PlaceSpill(spill[n], ddz, lightAt, lightYaw, lightPitch);   // 2026-11-27: led with the light
		}
		else if (spill[n]) { spill[n].Destroy(); spill[n] = null; }

		// the trace: every tic (PCVR, High) or every 2nd (Quest); what the beam meets first, a wall or a monster
		int every = q == 0 ? 2 : 1;
		if (traceAt[n] <= level.maptime)
		{
			traceAt[n] = level.maptime + every;
			Vector3 oldHit = hitPos[n];
			double oldDist = hitDist[n];
			Trace(pmo, n, lens, yaw, mapPitch, range * 2.5);
			// 2026-12-12: the hotspot's move a tic, for its lead (below); a jump (the beam crossing an edge) is not led
			hotMv[n] = (0, 0, 0);
			if (oldDist > 0 && hitDist[n] > 0)
			{
				Vector3 hm = hitPos[n] - oldHit;
				if (hm.Length() < HOT_JUMP) hotMv[n] = hm / every;
			}
		}

		// the cone, a tic ahead: Pos = the lens plus its last tic's move, Prev = the lens now, so the engine's interpolation
		// (Prev -> Pos over the tic) draws it where the hand is drawn, not a tic behind (owner 11-05 00:43: "The flashlight
		// cone lags"). A jump (a teleport, a new level) is not carried ahead.
		// 2026-11-27 (owner: "the flashlight beam not lagging with the flashlight mesh"): its direction a tic ahead as well
		// (mv and dv: THE BEAM AHEAD OF THE HAND, above), in the real direction the cone is drawn in
		Vector3 ahead = lens + mv;
		Vector3 ad = dir + dv;
		ad = (ad.x, ad.y, ad.z * ps);
		double adl = ad.Length();
		ad = adl > 0.000001 ? ad / adl : rd;
		double aheadYaw = atan2(ad.y, ad.x);
		double aheadPitch = -asin(clamp(ad.z, -1, 1));
		double half = (inner + outer) * 0.5;
		// SHOW CONE (owner 11-06: "our tapered cone as an optional visual"): off, no cone and no dust; the light stays
		if (SInt("rsqff_fl_cone", 1) <= 0)
		{
			if (cone[n]) { cone[n].Destroy(); cone[n] = null; }
		}
		else
		{
		if (!cone[n]) cone[n] = RSQFF_TorchCone(Actor.Spawn("RSQFF_TorchCone", lens, NO_REPLACE));
		let k = cone[n];
		if (k)
		{
			// 2026-11-27: the beam now into PrevAngles (ClearInterpolation copies Angles there, and Pos into Prev, which
			// the next two lines set), then the beam a tic on as its Pos and Angles: the engine draws between the two
			k.angle = yaw;
			k.pitch = 90 + realPitch;
			k.ClearInterpolation();
			k.SetOrigin(ahead, true);
			k.Prev = lens;
			k.angle = aheadYaw;
			k.pitch = 90 + aheadPitch;
			// BEAM LENGTH (owner 11-05 08:30: "can the cone taper off after a few meters"): the visible cone is its own
			// length, Beam Length metres (default 4), and fades out over it; the light still reaches the whole range.
			// FF3 (11-16): the cone is no longer cut at the light's range (Quest quality 13.2 m made 14 and 15 m the same as
			// 13); a low battery still shortens it, as it shortens the light.
			double coneLen = clamp(SFloat("rsqff_fl_cone_m", 4.0), 1.0, 15.0) * RSQFF_Geo.Vu() * clamp(dimI, 0.1, 1.0);
			double len = coneLen;
			if (hitDist[n] > 0)
			{
				Vector3 h = hitPos[n] - lens;
				len = min(coneLen, (h.x, h.y, h.z * ps).Length());
			}
			int fr = clamp(int(ceil(len / coneLen * 26)) - 1, 0, 25);
			k.sprite = k.GetSpriteIndex(q == 0 ? 'QFFC' : 'QFFK');
			k.frame = fr;
			k.Scale.Y = coneLen / 64.0;                        // the full length (the frame folds it shorter)
			k.Scale.X = k.Scale.Y * tan(half) / tan(20.0);     // across: the same stretch, at the beam's own angle
			k.SetShade(col);
			k.alpha = (q == 0 ? 0.30 : (q == 1 ? 0.34 : 0.38)) * dimI;
			// dust: motes drifting in the beam (PCVR one every 3rd tic, High one a tic)
			if (q > 0 && (q == 2 || level.maptime % 3 == 0)) Dust(pmo, lens, rd, len, half, col, ps);
		}
		}

		// the hotspot where it lands: sized by the distance, fainter on a glancing wall; it reaches past the light (to 2.5 x its
		// range, fading from 1 x), so a far wall still shows where the beam lands for no light
		// the hotspot is an Option, off by default (owner 11-05 08:30: "it doesn't seem like it lights anything, just slaps
		// some kind of 'lit' texture on things"): the spot light does the lighting; this sprite only marks where it lands
		if (hitDist[n] > 0 && SInt("rsqff_fl_hot", 0) > 0)
		{
			if (!hot[n]) hot[n] = RSQFF_TorchHot(Actor.Spawn("RSQFF_TorchHot", hitPos[n], NO_REPLACE));
			let t = hot[n];
			if (t)
			{
				double d = hitDist[n];
				// 2026-12-12 code read: SetOrigin(hit, true) drew it sliding from last tic's hit to this tic's, a full tic
				// behind the beam (two on Quest, which traces every 2nd tic). Led as the cone is: Prev = the hit now (carried
				// on by its move on a tic with no trace), Pos = a tic on.
				int age = level.maptime + every - traceAt[n];
				Vector3 hotAt = hitPos[n] + hotMv[n] * age - dir * 2;
				t.SetOrigin(hotAt + hotMv[n], true);
				t.Prev = hotAt;
				double r = d * tan(outer) * 0.75;
				t.Scale.X = t.Scale.Y = clamp(r / 32.0, 0.08, 6.0);
				double face = abs(dir dot hitNorm[n]);
				double fade = d <= range ? 1.0 : clamp(1.0 - (d - range) / (1.5 * range), 0.0, 1.0);   // the hotspot reaches past the light
				t.alpha = (0.25 + 0.45 * face) * fade * (d < 24 ? d / 24.0 : 1.0);
				t.SetShade(col);
				t.bInvisible = t.alpha <= 0.01;
			}
		}
		else if (hot[n]) hot[n].bInvisible = true;

	}

	private void Trace(PlayerPawn pmo, int n, Vector3 lens, double yaw, double pitch, double dist)
	{
		// from the pawn (a trace never hits its own shooter), started at the lens
		Vector3 d = lens - pmo.pos;
		double fwd = d.x * cos(yaw) + d.y * sin(yaw);
		double side = d.x * sin(yaw) - d.y * cos(yaw);
		FLineTraceData t;
		pmo.LineTrace(yaw, dist, pitch, TRF_SOLIDACTORS, d.z, fwd, side, t);
		if (t.HitType == TRACE_HitNone) { hitDist[n] = 0; return; }
		hitDist[n] = t.Distance;
		hitPos[n] = t.HitLocation;
		Vector3 nm = (0, 0, 1);
		if (t.HitType == TRACE_HitWall && t.HitLine)
		{
			Vector2 ld = t.HitLine.delta;
			nm = (ld.y, -ld.x, 0);
			double l = nm.Length();
			nm = l > 0 ? nm / l : (1, 0, 0);
		}
		else if (t.HitType == TRACE_HitCeiling) nm = (0, 0, -1);
		else if (t.HitType == TRACE_HitActor) nm = -(cos(yaw), sin(yaw), 0);
		hitNorm[n] = nm;
	}

	private void Dust(Actor k, Vector3 lens, Vector3 rd, double len, double half, Color col, double ps)
	{
		double t = frandom[rsqff_torch](0.08, 0.85) * len;
		double r = t * tan(half) * frandom[rsqff_torch](0.0, 0.8);
		double a = frandom[rsqff_torch](0, 360);
		// a direction across the beam
		Vector3 u = (abs(rd.z) < 0.9) ? (-rd.y, rd.x, 0) : (1, 0, 0);
		u /= u.Length();
		Vector3 w = (rd.y * u.z - rd.z * u.y, rd.z * u.x - rd.x * u.z, rd.x * u.y - rd.y * u.x);
		Vector3 p = rd * t + (u * cos(a) + w * sin(a)) * r;
		p.z /= ps;     // back to map units
		p += lens - k.pos;   // from the lens (k: the pawn, the particle's spawner)
		int rgb = (col.r << 16) | (col.g << 8) | col.b;
		k.A_SpawnParticle(rgb, SPF_FULLBRIGHT, random[rsqff_torch](24, 40), frandom[rsqff_torch](1.2, 2.4), 0,
			p.x, p.y, p.z, frandom[rsqff_torch](-0.08, 0.08), frandom[rsqff_torch](-0.08, 0.08), frandom[rsqff_torch](-0.04, 0.06),
			0, 0, 0, 0.55, -1);
	}

	// ---------------------------------------------------------------- the console player's hands
	private void Hands(PlayerPawn pmo)
	{
		let p = pmo.player;
		int n = consoleplayer;
		bool grip = gripDown[n];
		bool gripEdge = grip && !gripPrev;
		gripPrev = grip;
		// the command's button OR the original command's (RSQ Tactical Rig cig.zs: BD22 VR's own off hand can clear it from cmd)
		bool trig = ((p.cmd.buttons | p.original_cmd.buttons) & BT_OFFHANDATTACK) != 0;
		bool trigEdge = trig && !trigPrev;
		trigPrev = trig;
		bool offKey = offKeyTic[n] != offKeySeen && offKeyTic[n] >= level.maptime - 1;
		offKeySeen = offKeyTic[n];
		if (offKey && !trigEdge && trig) offKey = false;      // the command already holds it: the same press
		trigEdge = trigEdge || offKey;
		if (!RSQFF_Geo.InVR(pmo) || pmo.health <= 0) return;
		if (level.maptime < waitUntil) return;
		if (!gripEdge && !trigEdge) return;
		bool dbg = Debug(p);
		Vector3 cp = Clip(pmo, BodyYaw(pmo));
		double d = RSQFF_Geo.Metres(pmo, RSQFF_Geo.Pos(pmo, 1) - cp);
		double reach = clamp(LNum("rsqff_fl_clip_r", 0.08), 0.04, 0.4);
		bool rig = RigHasHand(pmo);
		bool atClip = d <= reach && !rig;
		if (phase[n] == T_NONE)
		{
			if (gripEdge && atClip) { Send("rsqff_fl_take"); Wait(6); }
			else if (gripEdge && dbg) Console.Printf("RSQFF torch grip t%d: off hand %.2f m from the clip (needs %.2f)%s", level.maptime, d, reach, rig ? ", in a Tactical Rig place" : "");
			return;
		}
		if (gripEdge && atClip) { Send("rsqff_fl_back"); Wait(6); return; }
		if (trigEdge) { Send("rsqff_fl_toggle"); Wait(3); }
	}

	private void Send(String nm) { EventHandler.SendNetworkEvent(nm); }
	private void Wait(int tics) { waitUntil = level.maptime + tics; }

	// THE CLIP: on the chest, on the OFF hand's own side (the flare pocket's mirror), hung from the neck and turned by the
	// body's yaw, as the pocket is (RSQFF_Geo.Pocket)
	// NETPLAY (owner 2026-11-09 20:23: "mark netplay bug for later fix"; fixed 2026-12-07, FINDINGS 2026-11-27 FnF F11): the
	// clip offsets are the pawn's own player's user cvars, as the pocket's (RSQFF_Geo.Pocket), not this machine's: every
	// other player's clip is drawn at HIS offsets (stowed.zs) and RSQFF_Service "clip.*" answers with his.
	// MOVED BESIDE THE FLARE HOLSTER (owner 11-11 15:19): with RSQ Tactical Rig on, the rig's place for it, a hand's width
	// behind the rig's flare holster (RSQFF_Geo.RigTorch); it used to hang here on the left chest, on the rig's cigarette
	// pocket (centres 0.037 m apart, the zones overlapping by 0.163 m). Without the rig, this pack's own place below.
	// Code only, not shown.
	static Vector3 Clip(PlayerPawn pmo, double bodyYaw)
	{
		bool rigSays; Vector3 rigAt;
		[rigSays, rigAt] = RSQFF_Geo.RigTorch(pmo);
		if (rigSays) return rigAt;
		let pp = pmo.player;
		let cf = RSQFF_CvKeep.Get("rsqff_fl_clip_f", pp), cl = RSQFF_CvKeep.Get("rsqff_fl_clip_l", pp), cu = RSQFF_CvKeep.Get("rsqff_fl_clip_u", pp);
		double f = cf ? cf.GetFloat() : 0.10;
		double l = cl ? cl.GetFloat() : 0.17;
		double u = cu ? cu.GetFloat() : -0.22;
		double left = RSQFF_Geo.LeftHanded() ? -l : l;      // toward the off hand: the left for a right-handed player
		Vector3 neck = RSQFF_Geo.FromEyes(pmo, -0.10, 0.10);
		double vu = RSQFF_Geo.Vu();
		f += 0.10; u += 0.10;
		Vector2 fw = (cos(bodyYaw), sin(bodyYaw)), lf = (-sin(bodyYaw), cos(bodyYaw));
		Vector2 xy = (fw * f + lf * left) * vu;
		return neck + (xy.x, xy.y, u * vu / RSQFF_Geo.Ps(pmo));
	}

	private bool RigHasHand(PlayerPawn pmo)
	{
		let it = RSQFF_Lookup.Find("RSQTR_RigService");
		Service s;
		while (s = it.Next()) if (s.GetInt("rig.region", "", 1, 0, pmo) >= 0) return true;
		return false;
	}

	// the body's yaw: RSQ Tactical Rig's when it is loaded, else our own (RSQFF_Handler.BodyYaw's way)
	private double BodyYaw(PlayerPawn pmo)
	{
		let it = RSQFF_Lookup.Find("RSQTR_BodyService");
		Service s;
		while (s = it.Next())
		{
			double y = s.GetDouble("body.yaw", "", 0, 0, pmo);
			if (y != 999) return y;
		}
		if (!bodyPrimed) { myBodyYaw = pmo.angle; bodyPrimed = true; }
		if (pmo.pitch < 20) myBodyYaw += Actor.DeltaAngle(myBodyYaw, pmo.angle) * 0.04;
		return myBodyYaw;
	}
	// THE YAW THE CLIP IS DRAWN AT (stowed.zs, Show Flashlight): the body BodyYaw last gave for the console player (no easing
	// step here); another player's: the rig's body when it is loaded, else where he faces
	double ShownYaw(PlayerPawn pmo)
	{
		let it = RSQFF_Lookup.Find("RSQTR_BodyService");
		Service s;
		while (s = it.Next())
		{
			double y = s.GetDouble("body.yaw", "", 0, 0, pmo);
			if (y != 999) return y;
		}
		return (pmo.player == players[consoleplayer] && bodyPrimed) ? myBodyYaw : pmo.angle;
	}
}

// WHAT THE FLASHLIGHT IS DOING, FOR ANY MOD THAT ASKS BY NAME (a holster of RSQ Tactical Rig's). intArg: the player.
//   GetInt("torch.phase", "", player)   0 on the clip, 1 in the off hand and off, 2 in the hand and on (-1: Flashlight off)
// To take it or put it back, send FnF's network events "rsqff_fl_take" / "rsqff_fl_back" (what a grip at the clip does).
class RSQFF_TorchService : Service
{
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		// THE BATTERY (battery.zs): "battery" permille charged (-1: no battery in use); "battery.add" doubleArg = the share of a
		// full battery to add (RSQ VisualRewards' battery bit: 0.15), returns the new permille
		if (request == "battery" || request == "battery.add")
		{
			if (intArg < 0 || intArg >= MAXPLAYERS || !playeringame[intArg]) return -1;
			if (request == "battery.add") RSQFF_Battery.Add(intArg, doubleArg, "a battery bit");
			return RSQFF_Battery.Permille(intArg);
		}
		if (request != "torch.phase") return -1;
		if (intArg < 0 || intArg >= MAXPLAYERS || !playeringame[intArg]) return -1;
		let h = RSQFF_Torches.Get();
		if (!h || !RSQFF_Torches.FlOn()) return -1;
		return h.phase[intArg];
	}
}
