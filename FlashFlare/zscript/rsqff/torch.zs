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
// BUDGET, 2026-12-15 (owner: "our flashlight just needs to be an optimized as hell ... if that means we lose the cool cone
// then so be it ... a optimized, good vr flashlight that feels like the light has some weight to it"): ONE small point light
// where the beam lands (THE POOL, Beam), no shadow map, no spot light from the hand. The cone is one model, unlit (additive,
// full bright, drawn AddStencil in the beam's colour), now off by default (Show Cone); the hotspot one sprite, no light;
// at most one LineTrace a tic. Dust (PCVR, High, cone on) is particles, no actors.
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
	mixin RSQFF_CarryArms;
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

	// ON RS ENGINE, ITS OWN BODY WORN (2026-12-29): the engine draws that body's hand and closes its fingers round what is held, so no hand is drawn here at all. The one that
	// answers "worn" then is the engine's own service, and it is known by its name; QuestZDoom 17.3 has nothing of that name, so there the answer is always no.
	static bool EngineBody(PlayerInfo p)
	{
		if (!p || !p.mo) return false;
		let it = RSQFF_Lookup.Find("RSQ_BodyWorn");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSA_RSQ_BodyWorn') return s.GetInt("worn", "", 0, 0, p.mo) == 1;
		return false;
	}
	// before the hand rises or falls with it: the picture with no hand (the lowering may leave another weapon in that hand, so this goes first)
	static void Bare(PlayerInfo p, Weapon w)
	{
		let psp = p ? p.FindPSprite(PSP_OFFHANDWEAPON) : null;
		if (psp && psp.Caller == w && EngineBody(p)) psp.Frame = 2;
	}

	// WHOSE HAND IS DRAWN ON IT (2026-12-24): RSQ Avatar's, when its body is worn (it answers by a name every pack's copy keeps): sl the Slayer's gauntlet, dg
	// Doomguy's glove, each closed on this piece (Gadgets/tools/forge/others.py). No body worn: the hand it always had
	// (`own`: the picture with the Marine's hand and forearm on a thing that never had a hand of its own, 2027-01-01, the owner: "yes everything gets our forearm and hand now, if not using avatar")
	static Name Hands(PlayerInfo p, Name none, Name sl, Name dg, Name own = 'None')
	{
		let it = RSQFF_Lookup.Find("RSQ_BodyWorn");
		Service s;
		bool worn = false;
		if (EngineBody(p)) return none;
		while (!worn && (s = it.Next())) worn = s.GetInt("worn", "", 0, 0, p.mo) == 1;
		if (!worn) return own != 'None' ? own : none;
		let c = RSQFF_CvKeep.Get("rsqav_body", p);
		return c && c.GetInt() == 1 ? dg : sl;
	}

	// QFFT A in the hand, C no hand drawn (Show Hand off); D the glowing lens, an overlay drawn full bright while it is on
	action void A_RSQFFTorchReady()
	{
		A_WeaponReady(WRF_NOFIRE);
		if (!player || !player.mo) return;
		let psp = player.FindPSprite(PSP_OFFHANDWEAPON);
		if (!psp || player.OffhandWeapon != invoker) return;
		let hc = RSQFF_CvKeep.Get("rsqff_hand", player);
		bool hand = (!hc || hc.GetBool()) && !RSQFF_Torch.EngineBody(player);
		psp.Sprite = GetSpriteIndex(hand ? RSQFF_Torch.Hands(player, 'QFFT', 'QFTS', 'QFTD') : 'QFFT');
		psp.Frame = hand ? 0 : 2;
		int n = player.mo.PlayerNumber();
		bool on = RSQFF_Torches.IsOn(n);
		let gl = player.FindPSprite(GLOW);
		if (on && !gl) A_Overlay(GLOW, "Glow");
		else if (!on && gl) player.SetPSprite(GLOW, null);
		// THE BATTERY METER on the flashlight's body (battery.zs), while the battery is in use AND the light is on (owner
		// 2026-12-19: "only needs to be shown when the light is activated, not all the time"): its frame is the steps lit
		int step = on ? RSQFF_Battery.Shown(n) : -1;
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
		QFFT A 1 { RSQFF_Torch.Bare(player, invoker); A_Raise(24); }
		Loop;
	Deselect:
		QFFT A 1 { RSQFF_Torch.Bare(player, invoker); A_Lower(24); }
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
		QFFT BC 0; QFTS A 0; QFTD A 0;
		QFFM ABCDEFGHIJK 0;
		Stop;
	}
}

// THE BEAM'S ONE LIGHT (2026-12-15): a point light just in front of where the beam lands, sized and dimmed by the distance
// (RSQFF_Torches.Pool). No shadow map; attenuated, so the pool is brightest where the beam meets the surface square on.
class RSQFF_TorchPool : PointLight
{
	Default
	{
		+DYNAMICLIGHT.NOSHADOWMAP
		+DYNAMICLIGHT.ATTENUATE
	}
}

// THE CLASSIC FLASHLIGHT (Beam Look: Classic; the owner, 2027-01-01: "there should be an option for a more traditional, dark-doom esque flashlight in addition to our "beam""). Real spot lights out of the lens: what is near
// is lit as well as what is far, a wide round light with a hot middle that slides over the corners of a room, as Dark Doom's does. It costs what THE POOL (below) was made to save, so it is a choice and not the rule:
// Beam Quality Quest is one light, PCVR two (the middle, and the spill round it), High the same two with shadows (the engine's own row for shadows from lights must be on)
class RSQFF_ClassicLight : SpotLight
{
	Default { +DYNAMICLIGHT.NOSHADOWMAP +DYNAMICLIGHT.ATTENUATE }
}
class RSQFF_ClassicShadow : SpotLight
{
	Default { +DYNAMICLIGHT.ATTENUATE }
}

// the old beam light (a spot light from the lens, until 2026-12-15), kept by name only so a savegame made with the
// flashlight on still loads: such a light goes out on its first tic
class RSQFF_TorchSpot : SpotLight
{
	override void Tick() { Destroy(); }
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
	const BODY_JUMP = 64.0;    // 2026-12-12: the body moved this much further than its velocity carried it (a teleport, a new level)
	const HOT_JUMP = 32.0;     // 2026-12-12: the hotspot moved this far between traces (the beam crossed an edge): not led
	// THE POOL (2026-12-15; Pool)
	const POOL_MIN = 64.0;     // the smallest lit sphere (map units; the engine lights twice the light's intensity)
	const POOL_BACK = 0.3;     // the light stands this share of its sphere in front of what the beam meets
	const POOL_STEP = 4;       // its intensity moves in these steps ...
	const POOL_HYST = 6;       // ... and only once it is this far off (a new size re-links the light: a_dynlight.cpp)
	const POOL_MOVE = 1.5;     // map units: a smaller sideways move is not made (a move across the map re-links it)
	const RETRACE = 4;         // tics: a still hand traces again at least this often (a monster walking into the beam)

	// ---- synced ----
	int phase[MAXPLAYERS];
	bool resume[MAXPLAYERS];          // put away by something else while on: comes back on
	String prevOff[MAXPLAYERS];
	int pick[MAXPLAYERS];             // the colour picked at the last switch-on (Random)
	bool gripDown[MAXPLAYERS];
	RSQFF_TorchPool pool[MAXPLAYERS];   // the beam's one light (2026-12-15)
	DynamicLight classic[MAXPLAYERS * 2];   // Beam Look Classic: the hot middle, the spill round it
	int poolI[MAXPLAYERS];              // its intensity as last set (0: none yet)
	int onTic[MAXPLAYERS];              // when it was last switched on (the warm-up)
	Vector3 aim[MAXPLAYERS], aimVel[MAXPLAYERS];   // THE WEIGHT: the light's direction, a spring behind the hand's
	bool aimOk[MAXPLAYERS];
	Vector3 traceLens[MAXPLAYERS], traceDir[MAXPLAYERS];   // the last trace's start and direction (a still hand is not re-traced)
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
	int traceAt[MAXPLAYERS];          // the tic of the last trace (0: trace now)
	int takeWant[MAXPLAYERS];         // a take asked for while the engine steadies the gun (level.maptime + 1), as the flare's (handler.zs)
	int offKeyTic[MAXPLAYERS];        // when a key bound to +oh_attack last went down with the flashlight out (InputProcess)
	int lightsPeak;
	// THE FIELD (field.zs, 2026-12-18): RSQ Texture Lights shows the beam (a real cone, worked out by the surfaces
	// themselves) and this mod makes no light; how far the lens and the light's direction will move in this tic
	bool fieldOn[MAXPLAYERS];
	Vector3 fieldMv[MAXPLAYERS], fieldDv[MAXPLAYERS];

	// ---- the console player's hands (local) ----
	private transient bool gripPrev, trigPrev, bodyPrimed;
	private transient int waitUntil, offKeySeen;
	private transient double myBodyYaw;
	// DarkDoomZ's numbers for the type in use, made once and kept (not a new object a tic)
	private transient RSQFF_DdzType ddzKept;
	private transient int ddzKeptKind;

	static RSQFF_Torches Get() { return RSQFF_Torches(RSQFF_CvKeep.Handler("RSQFF_Torches")); }
	static bool FlOn() {  return rsqff_fl_on; }

	// THE HELMET MOUNT (owner 2026-12-18 17:17: "original darkdoom gave us the option to mount flashlight on helmet or
	// weapon ... can you and i find a way to get it just off the top left of the helmet as a selectable option?"; 17:39:
	// "if we already draw the model on the tac rig, why not draw it on the helmet? it'll look good in a mirror").
	// Flashlight Mount: Helmet (rsqff_fl_mount 1): the light is never in the hand. Its model sits on the head, up and to
	// the left, a little behind the eyes so it is out of your own sight (stowed.zs draws it, the clip's own model), and
	// the beam leaves its lens along where you look. THE SWITCH is two presses of the off hand's grip within a third of
	// a second, with no guard against doing it by accident (owner 17:39: "it's hardly the same thing as an accidential
	// grenade"); "netevent rsqff_fl_toggle" does the same for a key. The battery, the colors, the field's cone: unchanged.
	// (the name is the first mount's; it now means "worn, not held": 1 the helmet, 2 the chest)
	static bool Helmet() { return rsqff_fl_mount >= 1; }
	// CHEST (owner 2026-12-18 22:32: "can we angle the head mounted flashlight down slightly so that shadows are cast?").
	// A shadow is seen only from beside the light: on the helmet the light is a hand's width from the eyes, so every
	// shadow falls straight behind the thing that throws it, out of sight, and tilting the beam does not change that.
	// Flashlight Mount: Chest leaves the flashlight on its clip (where its model already hangs) and shines from there,
	// a forearm's length under the eyes, along where you look: shadows stand up behind things and move as you move.
	static bool Chest() { return rsqff_fl_mount == 2; }
	int helmGripAt[MAXPLAYERS];      // the map time of the first press, + 1 (0: none waiting)

	// a press of the off hand's grip, as it arrives (NetworkProcess, so two quick presses count even inside one tic)
	private void HelmetPress(PlayerPawn pmo, int n)
	{
		if (pmo.health <= 0 || !FlOn()) return;
		if (phase[n] == T_NONE) phase[n] = T_OFF;
		if (helmGripAt[n] > 0 && level.maptime + 1 - helmGripAt[n] <= 12)
		{
			SetOn(pmo, n, phase[n] != T_ON);
			helmGripAt[n] = 0;
			if (Debug(pmo.player)) Console.Printf("RSQFF helmet t%d: the off grip twice: the flashlight is %s", level.maptime, phase[n] == T_ON ? "on" : "off");
		}
		else helmGripAt[n] = level.maptime + 1;
	}

	// the middle of the flashlight on the helmet
	static Vector3 HelmetAt(PlayerPawn pmo)
	{
		Vector3 at = RSQFF_Geo.FromEyes(pmo, -0.04, -0.11);
		double k = 0.09 * RSQFF_Geo.Vu();
		return at + (-sin(pmo.angle) * k, cos(pmo.angle) * k, 0);
	}

	private void KeepHelmet(PlayerPawn pmo, int n)
	{
		let p = pmo.player;
		takeWant[n] = 0;
		if (p.OffhandWeapon is "RSQFF_Torch") OffBack(pmo, n);
		if (pmo.health <= 0 || !FlOn())
		{
			if (phase[n] != T_NONE) { phase[n] = T_NONE; LightsOff(n); }
			return;
		}
		if (phase[n] == T_NONE) phase[n] = T_OFF;
		if (phase[n] == T_ON) Beam(pmo, n);
	}
	static int SInt(Name n, int d) { let c = RSQFF_CvKeep.Find(n); return c ? c.GetInt() : d; }
	static double SFloat(Name n, double d) { let c = RSQFF_CvKeep.Find(n); return c ? c.GetFloat() : d; }
	static double LNum(Name n, double d) { let c = RSQFF_CvKeep.Find(n); return c ? c.GetFloat() : d; }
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
		int s = clamp(rsqff_fl_size, 0, 2);
		if (s == 0) { inner = 6; outer = 14; }
		else if (s == 1) { inner = 10; outer = 22; }
		else { inner = 16; outer = 32; }
	}
	// Beam Quality: Quest / PCVR / High -- how far the light reaches (map units along the beam; the pool fades out by then),
	// the largest sphere its pool may light, the cone's layers and dust. 2026-12-15: the reach was the spot light's
	// intensity 448 / 640 / 896, which lit a sphere of twice that round the hand.
	static int Quality() { return clamp(rsqff_fl_quality, 0, 2); }
	static int Range() { int q = Quality(); return q == 0 ? 640 : (q == 1 ? 896 : 1152); }
	static double PoolMax() { int q = Quality(); return q == 0 ? 192.0 : (q == 1 ? 256.0 : 320.0); }
	// Beam Weight (2026-12-15): the spring's smooth time in tics, Off / Light / Medium / Heavy
	static double WeightTics()
	{
		int w = clamp(rsqff_fl_weight, 0, 3);
		return w == 0 ? 0.0 : (w == 1 ? 1.2 : (w == 2 ? 2.0 : 3.5));
	}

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
		if (e.Name == "rsqff_grip")
		{
			bool was = gripDown[n];
			gripDown[n] = e.Args[0] != 0;
			if (gripDown[n] && !was && Helmet()) HelmetPress(pmo, n);
			return;
		}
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
		prevOff[n] = (cur && !(cur is "RSQFF_Torch") && !(cur is "RSQFF_Held") && !(cur is "RSQFF_Gun")) ? String.Format("%s", cur.GetClassName()) : "";
		let w = Weapon(pmo.FindInventory("RSQFF_Torch"));
		if (!w) { pmo.GiveInventory("RSQFF_Torch", 1); w = Weapon(pmo.FindInventory("RSQFF_Torch")); }
		if (!w) return;
		RSQFF_Handler.RaiseOff(p, w);
		let tw = RSQFF_Torch(w);
		if (tw) tw.prevOff = prevOff[n];   // 2026-11-27 (owner, F6: "remember it across maps"): it rides the item too
		phase[n] = T_OFF;
		if ((rsqff_sound ? 1 : 0) > 0) pmo.A_StartSound("rsqff/take", CHAN_AUTO, CHANF_LOCAL, 0.5);   // FF1: Sounds gates it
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
		if ((rsqff_sound ? 1 : 0) > 0) pmo.A_StartSound("rsqff/take", CHAN_AUTO, CHANF_LOCAL, 0.5);   // FF1: Sounds gates it
		if (Debug(pmo.player)) Console.Printf("RSQFF torch back t%d: on the clip again", level.maptime);
	}

	void SetOn(PlayerPawn pmo, int n, bool on)
	{
		if (phase[n] == T_NONE) return;
		// THE BATTERY (battery.zs): an empty one does not switch on (the click, and it stays off)
		if (on && RSQFF_Battery.Empty(n))
		{
			if ((rsqff_sound ? 1 : 0) > 0) pmo.A_StartSound("rsqff/click", CHAN_AUTO, CHANF_LOCAL, 0.6);
			if (Debug(pmo.player)) Console.Printf("RSQFF torch t%d: the battery is empty: it stays off", level.maptime);
			on = false;
			if (phase[n] == T_OFF) return;
		}
		phase[n] = on ? T_ON : T_OFF;
		if (on && rsqff_fl_color == RANDOM_COL)
		{
			// FF10 (11-16): a new colour at each switch-on, never the one it had
			int was = pick[n], nw = was;
			for (int t = 0; t < 8 && nw == was; t++) nw = Six(random[rsqff_torch](0, 5));
			pick[n] = nw;
		}
		if (!on) LightsOff(n);
		else onTic[n] = level.maptime;
		traceAt[n] = 0;
		if ((rsqff_sound ? 1 : 0) > 0) pmo.A_StartSound("rsqff/click", CHAN_AUTO, CHANF_LOCAL, 0.6);
		RSQFF_Buzzer.Start(pmo, 1, 0.15, 2);
		if (Debug(pmo.player))
		{
			double i, o; SizeAngles(i, o);
			Console.Printf("RSQFF torch t%d: %s (size %d: %.0f/%.0f deg, quality %d: range %d, color %d)", level.maptime, on ? "on" : "off",
				rsqff_fl_size, i, o, Quality(), Range(), rsqff_fl_color == RANDOM_COL ? pick[n] : rsqff_fl_color);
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
			Name hn = 'RSQ_Hands';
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
		if (fieldOn[n]) { fieldOn[n] = false; RSQFF_Field.BeamOff(n); }
		if (pool[n]) pool[n].Destroy();
		NoClassic(n);
		if (cone[n]) cone[n].Destroy();
		if (hot[n]) hot[n].Destroy();
		pool[n] = null; cone[n] = null; hot[n] = null;
		poolI[n] = 0;
		aimOk[n] = false;
		aimVel[n] = (0, 0, 0);
		traceAt[n] = 0;
		lastLensOk[n] = false;
		hitDist[n] = 0;
		hotMv[n] = (0, 0, 0);
		beamRange[n] = 0;
	}

	override void WorldThingDied(WorldEvent e) { RSQFF_Battery.Died(self, e); }

	// ---------------------------------------------------------------- every tic
	// (called by RSQFF_Handler.WorldTick, right after its own: handler.zs ONE TIC FOR THE THREE)
	transient Inventory battKeepInv[MAXPLAYERS];      // each player's battery token, found once (battery.zs Store)
	void FfTick()
	{
		int live = 0;
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n] || !players[n].mo) { if (phase[n] != T_NONE) { phase[n] = T_NONE; LightsOff(n); } continue; }
			Keep(players[n].mo, n);
			RSQFF_Battery.Tick(self, players[n].mo, n);
			if (pool[n]) live++;
		}
		lightsPeak = max(lightsPeak, live);
		let me = players[consoleplayer];
		if (me && me.mo && FlOn()) Hands(me.mo);
	}

	private void Keep(PlayerPawn pmo, int n)
	{
		let p = pmo.player;
		if (Helmet()) { KeepHelmet(pmo, n); return; }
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
		if (Helmet())
		{
			// worn: out of the lens, 6 cm ahead of the light's middle, along where you look; the middle is on the helmet
			// or, with Chest, on the clip
			dir = (cos(pmo.angle) * cos(pmo.pitch), sin(pmo.angle) * cos(pmo.pitch), -sin(pmo.pitch));
			lens = (Chest() ? Clip(pmo, ShownYaw(pmo)) : HelmetAt(pmo)) + dir * (0.06 * RSQFF_Geo.Vu());
		}
		else if (RSQFF_Geo.InVR(pmo))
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

		double inner, outer; SizeAngles(inner, outer);
		int q = Quality();
		int range = Range();
		beamLens[n] = lens;
		int c = rsqff_fl_color;
		Color col = Shade(c == RANDOM_COL ? pick[n] : c);
		// LIGHT STYLE DARKDOOMZ (owner 11-06, item 9; ddzlight.zs, a zlib rewrite of DarkDoomZ's flashlight): its type's
		// colour, angles and reach (one light since 2026-12-15: DarkDoomZ's own Simple quality)
		if (RSQFF_DdzLight.On())
		{
			int kind = RSQFF_DdzLight.Kind();
			if (!ddzKept || ddzKeptKind != kind) { ddzKept = RSQFF_DdzLight.Get(); ddzKeptKind = kind; }
			RSQFF_DdzLight.Main(ddzKept, col, inner, outer, range);
		}
		else if (ClassicLook())
		{
			outer = 20 + 7 * clamp(rsqff_fl_size, 0, 2);        // Beam Size: how wide the hot middle is; the spill is wider by half again (PlaceClassic)
			inner = 3;
			col = Color(255, 255, 244, 224);                   // a plain flashlight is white (Beam Color is the beam's)
		}
		// LOW BATTERY (battery.zs, Ermac's dim and flicker): the light's reach and the beam's angles, the cone fainter with it
		double dimI = 1.0, dimIn = 1.0, dimOut = 1.0;
		[dimI, dimIn, dimOut] = RSQFF_Battery.Dim(n);
		range = max(16, int(ceil(range * dimI)));
		inner *= dimIn;
		outer *= dimOut;
		beamRange[n] = range;
		beamOuter[n] = outer;

		// THE BEAM AHEAD OF THE HAND (owner 2026-11-27: "figure a way to get the flashlight beam not lagging with the
		// flashlight mesh"), for THE CONE only since 2026-12-15 (the light trails the hand on purpose now: THE WEIGHT).
		// The engine draws the flashlight in the hand from the controller's pose of each rendered frame; this runs once a
		// tic (WorldTick), from the pose the last frame before the tic left in the pawn's OffhandPos / OffhandAngle /
		// OffhandPitch / OffhandRoll (RSQFF_Geo.HandPoint). The cone's place and angles are led a tic: PrevAngles = the beam
		// now (set through ClearInterpolation), Angles = the beam one tic on, so between tics the engine draws now + f x the
		// last tic's turn, where a steadily turning hand is (RSQ Distance Grab's laser.zs, "LEADING THE HAND").
		// 2026-12-12: the body is led by the move it makes THIS tic (its Vel.xy: the players think before WorldTick, the
		// pawn moves after it, p_tick.cpp) and the hand by its own move against the body; a jump is the body landing far
		// from where its velocity sent it (a teleport, a new level), the hand jumping against the body, or a snap turn.
		Vector3 mv = (0, 0, 0), dv = (0, 0, 0);
		Vector3 body = RSQFF_HandSync.Body(pmo);
		bool jump = !lastLensOk[n];
		if (lastLensOk[n])
		{
			Vector3 bodyMv = body - lastBody[n];
			Vector3 handMv = (lens - body) - (lastLens[n] - lastBody[n]);
			jump = (bodyMv.xy - lastVel[n]).Length() >= BODY_JUMP || handMv.Length() >= LEAD_JUMP || (dir dot lastDir[n]) < LEAD_COS;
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

		// THE WEIGHT (owner 2026-12-15: "feels like the light has some weight to it"): the light's direction is a critically
		// damped spring behind the hand's (the closed-form "smooth damp" step, one tic at a time: stable at any setting, no
		// overshoot). A fast flick leaves the pool a few tics behind and it settles onto the beam's line with no bounce; the
		// hand's small tremor is smoothed out of it. Only the direction is weighted: the pool starts from the lens where it is,
		// so walking never drags it. A snap turn, a teleport or a new level puts it straight on the beam. Beam Weight sets the
		// spring's smooth time (Off, Light 1.2, Medium 2, Heavy 3.5 tics).
		double wt = WeightTics();
		Vector3 aimWas = aim[n];
		bool aimLed = false;
		if (!aimOk[n] || jump || wt <= 0)
		{
			aim[n] = dir;
			aimVel[n] = (0, 0, 0);
			aimOk[n] = true;
		}
		else
		{
			aimLed = true;
			double w = 2.0 / wt;
			double e = 1.0 / (1.0 + w + 0.48 * w * w + 0.235 * w * w * w);
			Vector3 ch = aim[n] - dir;
			Vector3 tmp = aimVel[n] + ch * w;
			aimVel[n] = (aimVel[n] - tmp * w) * e;
			Vector3 a = dir + (ch + tmp) * e;
			double al = a.Length();
			aim[n] = al > 0.000001 ? a / al : dir;
		}
		Vector3 ad0 = aim[n];
		beamDir[n] = ad0;   // a kill in the beam (battery.zs) is judged along the light
		// THE FIELD places the beam every frame, between tics: the lens along the move it makes this tic (mv, as the
		// cone is led), the light's direction along the turn the spring last made (unweighted: the hand's own turn)
		fieldMv[n] = mv;
		fieldDv[n] = aimLed ? ad0 - aimWas : dv;

		// THE TRACE: what the light's line meets first, a wall, a floor or a monster, out to the reach. A hand held still
		// (the light turned under 0.1 degree and the lens moved under half a unit) is traced again only every RETRACE tics.
		bool still = traceAt[n] > 0 && (ad0 dot traceDir[n]) > 0.9999985 && (lens - traceLens[n]).Length() < 0.5;
		int since = level.maptime - traceAt[n];
		if (traceAt[n] <= 0 || !still || since >= RETRACE)
		{
			Vector3 oldHit = hitPos[n];
			double oldDist = hitDist[n];
			Trace(pmo, n, lens, atan2(ad0.y, ad0.x), -asin(clamp(ad0.z, -1, 1)), range);
			traceLens[n] = lens;
			traceDir[n] = ad0;
			// 2026-12-12: the hotspot's move a tic, for its lead (below); a jump (the beam crossing an edge) is not led
			hotMv[n] = (0, 0, 0);
			if (traceAt[n] > 0 && oldDist > 0 && hitDist[n] > 0 && since > 0)
			{
				Vector3 hm = hitPos[n] - oldHit;
				if (hm.Length() < HOT_JUMP) hotMv[n] = hm / since;
			}
			traceAt[n] = max(1, level.maptime);
		}
		PlacePool(n, lens, ad0, range, inner, outer, col, dimI);

		// the cone, a tic ahead: Pos = the lens plus its last tic's move, Prev = the lens now, so the engine's interpolation
		// (Prev -> Pos over the tic) draws it where the hand is drawn, not a tic behind (owner 11-05 00:43: "The flashlight
		// cone lags"). A jump (a teleport, a new level) is not carried ahead.
		// 2026-11-27 (owner: "the flashlight beam not lagging with the flashlight mesh"): its direction a tic ahead as well
		// (mv and dv: THE BEAM AHEAD OF THE HAND, above), in the real direction the cone is drawn in
		// SHOW CONE (owner 11-06: "our tapered cone as an optional visual"): off, no cone and no dust; the light stays.
		// Off by default since 2026-12-15 (owner: "if that means we lose the cool cone then so be it"); it stays on the
		// flashlight's own line, so on a fast flick the pool trails it (THE WEIGHT).
		if (!rsqff_fl_cone || ClassicLook())                // (the classic flashlight is its light and nothing else: no cone hangs in the air)
		{
			if (cone[n]) { cone[n].Destroy(); cone[n] = null; }
		}
		else
		{
		double yaw = atan2(dir.y, dir.x);
		Vector3 rd = (dir.x, dir.y, dir.z * ps);
		rd /= rd.Length();                                                   // the real direction (the cone is drawn in it)
		double realPitch = -asin(clamp(rd.z, -1, 1));
		Vector3 ahead = lens + mv;
		Vector3 ad = dir + dv;
		ad = (ad.x, ad.y, ad.z * ps);
		double adl = ad.Length();
		ad = adl > 0.000001 ? ad / adl : rd;
		double aheadYaw = atan2(ad.y, ad.x);
		double aheadPitch = -asin(clamp(ad.z, -1, 1));
		double half = (inner + outer) * 0.5;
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
			double coneLen = clamp(rsqff_fl_cone_m, 1.0, 15.0) * RSQFF_Geo.Vu() * clamp(dimI, 0.1, 1.0);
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

		// the hotspot where it lands: sized by the distance, fainter on a glancing wall and toward the end of the reach
		// the hotspot is an Option, off by default (owner 11-05 08:30: "it doesn't seem like it lights anything, just slaps
		// some kind of 'lit' texture on things"): the pool light does the lighting; this sprite only marks where it lands
		if (hitDist[n] > 0 && (rsqff_fl_hot ? 1 : 0) > 0)
		{
			if (!hot[n]) hot[n] = RSQFF_TorchHot(Actor.Spawn("RSQFF_TorchHot", hitPos[n], NO_REPLACE));
			let t = hot[n];
			if (t)
			{
				double d = hitDist[n];
				// 2026-12-12 code read: SetOrigin(hit, true) drew it sliding from last tic's hit to this tic's, a full tic
				// behind the beam. Led as the cone is: Prev = the hit now (carried on by its move on a tic with no trace),
				// Pos = a tic on.
				int age = level.maptime - traceAt[n];
				Vector3 hotAt = hitPos[n] + hotMv[n] * age - ad0 * 2;
				t.SetOrigin(hotAt + hotMv[n], true);
				t.Prev = hotAt;
				double r = d * tan(outer) * 0.75;
				t.Scale.X = t.Scale.Y = clamp(r / 32.0, 0.08, 6.0);
				double face = abs(ad0 dot hitNorm[n]);
				double fade = clamp(1.0 - d / range, 0.0, 1.0) * 4.0;   // it fades out over the last quarter of the reach
				fade = min(fade, 1.0);
				t.alpha = (0.25 + 0.45 * face) * fade * (d < 24 ? d / 24.0 : 1.0);
				t.SetShade(col);
				t.bInvisible = t.alpha <= 0.01;
			}
		}
		else if (hot[n]) hot[n].bInvisible = true;

	}

	// THE POOL (2026-12-15): the beam's one light, a small point light just in front of what the beam meets.
	// WHY NOT THE SPOT LIGHT FROM THE HAND (QuestZDoom 17.3 source read, src/playsim/a_dynlight.cpp and
	// src/rendering/hwrenderer/hw_dynlightdata.cpp, wadsrc shaders material_normal.fp):
	//   - The engine lights a sphere of TWICE a light's intensity (UpdateLocation: radius = intensity * 2), spot or point
	//     alike: a spot's cone only darkens pixels in the shader, it links and lights every surface in the whole sphere.
	//     The old spot (intensity 448 / 640 / 896) lit a sphere of 896 / 1280 / 1792 units round the hand: every wall,
	//     floor and ceiling within up to 56 m ran the light's maths for every pixel, in both eyes.
	//   - A light whose place moves sideways (X or Y) or whose size changes is re-linked (LinkLight: a walk out over every
	//     map section within that sphere, its light lists rebuilt). A hand never holds still, so the old spot re-linked
	//     every tic over that whole sphere; a move in Z alone does not re-link.
	//   - NOSHADOWMAP skips the shadow map (CollectWithinRadius: shadowmapped only without it); kept.
	// So: one point light where the beam lands, its sphere just the pool's size (64 up to 192 / 256 / 320 units by Beam
	// Quality: at most a fifth of the old sphere's width, a thirtieth of its volume), placed POOL_BACK of that sphere in
	// front of the surface so the pool is brightest square on and soft at its edge. Its size grows with the distance as a
	// cone's footprint does (Beam Size's angles), its brightness falls off with the distance and is gone by the reach. It
	// is only re-linked when it moves sideways more than POOL_MOVE units or its size changes by POOL_HYST or more, set in
	// POOL_STEP steps; its colour (the dimming) is set freely, which re-links nothing. Pointed at nothing within the reach
	// it goes out (no light at all) and comes back when the beam meets something.
	// THE WARM-UP: at switch-on the light comes up over five tics with one small dip, as a bulb that catches.
	// THE FIELD (2026-12-18, field.zs; owner: "since we aren't using dynamic lights anymore the flashlight and flare will
	// need some kind of solution"): with RSQ Texture Lights' field running, the beam is told to it and it is the light: a
	// real cone from the lens, on walls, floors, ceilings and monsters, with the beam's angles, reach, color, the
	// battery's dim and the warm-up. No pool light is made then (the one there goes). Told every tic; the field says no
	// the tic it stops showing it (switched off in its menu, another wall shader loaded over it), and the pool is back.
	static bool ClassicLook() { return rsqff_fl_style == 2; }
	private void NoClassic(int n)
	{
		for (int k = 0; k < 2; k++) { if (classic[n * 2 + k]) classic[n * 2 + k].Destroy(); classic[n * 2 + k] = null; }
	}
	// the lights stand at the lens, moved on by what the hand does in this tic (the engine draws a light where the tic left it, and the hand where it is now), and turn with THE WEIGHT as the pool does
	private void PlaceClassic(int n, Vector3 lens, Vector3 ad, double outer, Color col, double bright)
	{
		static const int REACH[] = { 300, 420, 560 };             // a light's intensity; the engine lights out to twice that
		int q = Quality();
		class<Actor> want = q == 2 ? "RSQFF_ClassicShadow" : "RSQFF_ClassicLight";
		for (int k = 0; k < 2; k++)
		{
			int i = n * 2 + k;
			let l = classic[i];
			if (l && (l.GetClass() != want || (k == 1 && q == 0))) { l.Destroy(); l = null; classic[i] = null; }
			if (k == 1 && q == 0) return;                          // Quest: the one light, wide and soft by itself
			Vector3 at = lens + fieldMv[n];
			if (!l)
			{
				l = DynamicLight(Actor.Spawn(want, at, NO_REPLACE));
				classic[i] = l;
				if (!l) return;
			}
			else l.SetOrigin(at, true);
			l.angle = atan2(ad.y, ad.x);
			l.pitch = -asin(clamp(ad.z, -1, 1));
			l.SpotInnerAngle = k == 0 ? 2 : outer * 0.5;
			l.SpotOuterAngle = k == 1 ? outer * 1.9 : q == 0 ? outer * 1.5 : outer;
			double b = bright * (k == 0 ? 1.0 : 0.38);
			l.args[DynamicLight.LIGHT_RED] = int(col.r * b);
			l.args[DynamicLight.LIGHT_GREEN] = int(col.g * b);
			l.args[DynamicLight.LIGHT_BLUE] = int(col.b * b);
			l.args[DynamicLight.LIGHT_INTENSITY] = k == 0 ? REACH[q] : REACH[q] / 2;
		}
	}
	private void PlacePool(int n, Vector3 lens, Vector3 ad, int range, double inner, double outer, Color col, double dimI)
	{
		static const int WARM[] = { 30, 65, 50, 85, 95 };   // percent, tic by tic after the click
		int on = level.maptime - onTic[n];
		double wup = (on >= 0 && on < 5) ? WARM[on] * 0.01 : 1.0;
		if (RSQFF_Field.Beam(n, lens, ad, inner, outer, range, col, dimI * wup, fieldMv[n], fieldDv[n], hitDist[n] > 0, hitPos[n]))
		{
			if (pool[n]) { pool[n].Destroy(); pool[n] = null; poolI[n] = 0; }
			NoClassic(n);
			if (!fieldOn[n] && Debug(players[n])) Console.Printf("RSQFF torch t%d: the beam is RSQ Texture Lights' (the field): no light of our own", level.maptime);
			fieldOn[n] = true;
			return;
		}
		if (fieldOn[n])
		{
			fieldOn[n] = false;
			if (Debug(players[n])) Console.Printf("RSQFF torch t%d: the field no longer shows the beam: our own pool light again", level.maptime);
		}
		if (ClassicLook())
		{
			if (pool[n]) { pool[n].Destroy(); pool[n] = null; poolI[n] = 0; }
			PlaceClassic(n, lens, ad, outer, col, dimI * wup);
			return;
		}
		NoClassic(n);
		double d = hitDist[n];
		double t = clamp(d / max(range, 1), 0.0, 1.0);
		double bright = d > 0 ? (1.0 - t * t) * (1.0 - 0.3 * t) * dimI : 0.0;
		bright *= wup;
		int r = int(col.r * bright), g = int(col.g * bright), b = int(col.b * bright);
		if (r + g + b < 6)
		{
			if (pool[n]) { pool[n].Destroy(); pool[n] = null; poolI[n] = 0; }
			return;
		}
		double half = (inner + outer) * 0.5;
		double sphere = clamp(2.0 * d * tan(half) + 32.0, POOL_MIN, PoolMax());
		int want = int(sphere * 0.5 / POOL_STEP + 0.5) * POOL_STEP;
		double back = min(sphere * POOL_BACK, max(d - 4.0, 0.0));
		Vector3 at = lens + ad * (d - back);
		let p = pool[n];
		if (!p)
		{
			p = RSQFF_TorchPool(Actor.Spawn("RSQFF_TorchPool", at, NO_REPLACE));
			pool[n] = p;
			if (!p) return;
			poolI[n] = 0;
		}
		else
		{
			// a small sideways move is not made (it would re-link); up and down is free
			Vector3 was = p.pos;
			if ((at.xy - was.xy).Length() < POOL_MOVE) at = (was.x, was.y, at.z);
			if (at != was) p.SetOrigin(at, false);
		}
		if (poolI[n] <= 0 || abs(want - poolI[n]) >= POOL_HYST)
		{
			poolI[n] = want;
			p.args[DynamicLight.LIGHT_INTENSITY] = want;
		}
		p.args[DynamicLight.LIGHT_RED] = r;
		p.args[DynamicLight.LIGHT_GREEN] = g;
		p.args[DynamicLight.LIGHT_BLUE] = b;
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
		if (Helmet()) return;      // on the helmet the hand has nothing to take, put back or switch (KeepHelmet has the switch)
		if (!RSQFF_Geo.InVR(pmo) || pmo.health <= 0) return;
		if (level.maptime < waitUntil) return;
		if (!gripEdge && !trigEdge) return;
		bool dbg = Debug(p);
		Vector3 cp = Clip(pmo, BodyYaw(pmo));
		double d = RSQFF_Geo.Metres(pmo, RSQFF_Geo.Pos(pmo, 1) - cp);
		double reach = clamp(LNum("rsqff_fl_clip_r", 0.14), 0.04, 0.4);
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

	// The same two numbers for another mod's HUD code: read, never changed. (Our own meter, meter.zs, reads the handler.)
	override int GetIntUI(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (intArg < 0 || intArg >= MAXPLAYERS || !playeringame[intArg]) return -1;
		let h = RSQFF_Torches(EventHandler.Find("RSQFF_Torches"));
		if (!h || (!rsqff_fl_on)) return -1;
		if (request == "torch.phase") return h.phase[intArg];
		if (request != "battery") return -1;
		let cb = RSQFF_CvKeep.Find("rsqff_fl_batt"), ci = RSQFF_CvKeep.Find("rsqff_fl_batt_inf");
		if ((cb && cb.GetInt() <= 0) || (ci && ci.GetBool())) return -1;       // no battery in use: no meter
		return h.battOk[intArg] ? int(round(h.charge[intArg] * 1000)) : 1000;
	}
}
