// RSQ_TacticalRig -- weapons carried on the body.
//
// SIX GUN HOLSTERS AND TWO SABER SPOTS (the owner's simple rig, 2026-10-27; the chest pair added
// 2026-10-31: "i want two more holsters, six seems like good number", both sides of the chest): both
// hips, both sides of the chest and both shoulders hold one gun each, exactly the one you put there; just below each hip is a
// spot for RSQ_Saber's hilts. Grip (or press Use) at a holster with a gun in the
// hand and it goes in: into its own holster, or, the first time, into an empty one that becomes its own (a gun that already
// has a home, put at another holster, goes home and brings that holster's gun out); with the hand empty, the holster's
// gun is drawn. Each hand holsters and draws its own gun.
//
// Credit: the tactical vest and the cigarette are Ermac's ideas (his Virtual
// Tactical Vest for Doom VR). This is a new implementation for stock QuestZDoom
// 17.3 that reads the real hand poses and keeps the rig on the body rather than the
// head.
//
// NETPLAY: the hand poses exist only for the camera player, so the console player's
// machine decides (hover, press) and sends one network event per ACTION;
// every machine applies it from the same inventory, so the worlds agree. Feedback
// (markers, icons, rumble, sound) is local.

class RSQTR_Region
{
	// FOURTEEN INDICES, THIRTEEN IN USE. The index is a place's identity: its cvars (rsqtr_rN_*) and its
	// position in a saved holster profile. 0 1 hips, 3 the grenade spot, 4 5 shoulders, 6 7 the chest
	// (cross-draw, owner 2026-10-31), 8 the keyring (owner 2026-11-01: "its own spot"), 9 10 saber spots,
	// 11 the whip, 12 the flare, 13 the ammo pouch.
	// 2 (the stomach) is RETIRED: never live, no settings; kept as an index so nothing renumbers. A
	// profile saved before the chest pair has them empty: they keep the values they had. One saved
	// before the keyring had index 8 (then retired, the lower back) empty: loading it puts the keyring
	// back at its default (Profile).
	const N = 14;
	static const String NAMES[] = { "Left hip", "Right hip", "", "Grenades", "Left shoulder", "Right shoulder", "Left chest", "Right chest", "Keyring", "Left saber", "Right saber", "Whip", "Flare", "Ammo pouch" };
	const SABER_L = 9;
	const GRENADES = 3;
	const KEYRING = 8;
	const SABER_R = 10;
	const WHIP = 11;
	const FLARE = 12;
	const POUCH = 13;
	static bool Retired(int r) { return r == 2; }

	// Defaults, metres from the head in the body frame: forward, left, up, radius (0: retired).
	// The chest pair: 0.46 m under the eyes, 0.12 m either side of the breastbone, 0.10 m in front;
	// a little smaller (0.11) so a gun held at the chest does not sit in one. No two places overlap:
	// 0.27 m from the hips, 0.40 m from the shoulders, 0.21 m from the cigarette pocket (cig.zs, radius
	// 0.09 at 0.25 m under the eyes) -- at 0.38 m they sat on the pocket.
	// 3, THE GRENADE SPOT (owner 2026-10-31: "dedicated grenade spot"): the front of the belt, the buckle, 0.62 m
	// under the eyes, radius 0.08 -- 0.19 m from each chest holster and 0.22 m from each hip.
	// MOVED TO A SIDE POUCH (2026-12-14, owner's note 32: "the grenade's place on the rig makes it look like a penis (belt/groin
	// area, pointing out) ... e.g. to a side pouch on the hip ... not at the groin, not pointing forward"). Now on the belt
	// behind the OFF hip, where a grenade pouch is worn: (-0.22, 0.24, -0.60), radius 0.08, its "left" TOWARD THE OFF HAND
	// (Settings, as the pouch's and the flare's; a left-hander's is behind the right hip). The off hand's side because the
	// off hand is the one that reaches it while the main hand holds a gun (the grenade still comes to the MAIN hand, from
	// either hand's grip), and BD22 VR's under-barrel launcher is loaded from here by the off hand (NadeAt). Searched on a
	// 1 cm grid by the rig's own math (tools/measure_nade_spot.py: BodyPoint's Rig Length stretch under -0.40 at 0.8 / 1.0
	// / 1.2, Body Scale 0.7 / 1.0 / 1.3 scaling centres and radii alike) for the most room behind the hip at belt height:
	// clear of the off hip holster by 0.022 m at Rig Length 0.8 (0.029 at 1.0, 0.038 at 1.2), and at their tightest (Rig
	// Length 0.8) the flare holster by 0.095, the flashlight clip by 0.098, the cigarette pocket by 0.128, the off saber spot
	// by 0.129, the off chest holster by 0.150, the keyring by 0.185, the ammo pouch by 0.255; x0.7 / x1.3 with Body Scale.
	// (The buckle overlapped the keyring by 0.046 and both chest holsters by 0.009.) The grid's roomiest spot, (-0.24, 0.28,
	// -0.56) at +0.063, sat further round the back and off the belt: not taken. The buckle is empty now. SEATED (SDF / SDL / SDU): behind the hip is the seat back, so beside
	// the waist on the MAIN hand's side (-0.05, -0.28 toward the off hand, -0.56), the mirror of the flashlight clip's
	// seated place, clear of everything by 0.023 or more; the old seated spot (0.13, 0, -0.59) was the lap's front.
	// The grenade stands upright in it (DrawNade): never tipped forward.
	// TO THE MAIN HIP (2026-12-14 15:13, owner: "move grenade to mainhand hip, like, the position is fine it's just on the
	// wrong side, offhand grenade to mouth is super unreliable"): the same pouch mirrored, behind the MAIN hip: (-0.22, 0.24,
	// -0.60), radius 0.08, its "left" now TOWARD THE MAIN HAND (Settings, as the whip's; a left-hander's is behind the left
	// hip). The grenade comes to the main hand again from either hand's grip, the off-hand grenade is gone. Clearances are
	// the off-side numbers' mirror where the main side has the same places (the main hip holster by 0.022 at Rig Length
	// 0.8, 0.029 at 1.0, 0.038 at 1.2; the main chest and saber spots as the off ones); the main side has no flare,
	// flashlight clip, cigarette pocket, keyring or pouch; its whip spot (-0.06, 0.30, -0.84, radius 0.08) is clear by
	// 0.097 at Rig Length 0.8 (0.135 at 1.0, 0.175 at 1.2), the off hip by 0.261 (tools/measure_nade_spot.py): no nudge. SEATED: beside the waist on the main hand's
	// side, as it already was (0.28 toward the main hand now that "left" is). BD22 VR's under-barrel launcher is still
	// loaded here (NadeAt), by the hand that reaches it.
	// BESIDE THE AMMO POUCH, THE MAIN HAND'S ALONE (2026-12-14 17:22, owner: "lets move the grenade next to the ammopouch,
	// vertical, very close to it, and prevnt it from being grabbed by offhand. this way mainhand grabs fgrenade and offhand
	// fgrabs ammo"): (0.24, 0.11, -0.66), radius 0.08, its "left" TOWARD THE OFF HAND again (Settings, as the pouch's; a
	// left-hander's is the mirror). On the pouch's BUCKLE SIDE, so each hand comes to its own from its own side (the main
	// hand never reaches across the pouch, the off hand never across the grenade), and still off the middle line: the
	// grenade's edge is 0.08 m from it. 0.07 m from the pouch's centre toward the main hand (the pouch is 7 cm wide, the
	// grenade 6: about half a centimetre between them), 0.02 forward (both backs on one belt line) and 0.02 down (their
	// tops level: the grenade is 13 cm tall, the pouch 10). It stands upright (DrawNade), its ring and spoon facing away
	// from the pouch. Measured (tools/measure_nade_spot.py --beside, the 1 cm grid around the pouch, Rig Length 0.8 / 1.0 /
	// 1.2, x0.7 / x1.3 with Body Scale): it overlaps only the pouch (by 0.115, on purpose: the off hand never takes the
	// grenade, WorldTick, so there the pouch is the off hand's) and is clear of the off chest holster by 0.003 (0.034 at
	// 1.0, 0.068 at 1.2), the off hip by 0.032 (0.033, 0.035), the off saber spot by 0.101, the main chest by 0.103. The
	// main hand, by the nearest-centre rule (pouch included), owns 1.76 L of its 2.14 L sphere (1.76 / 1.78 at 1.0 / 1.2),
	// holding a gun or not. The keyring's grab (keyring.zs, Keys Open Doors; no rig place outside edit mode) overlaps it by
	// 0.090, as it overlaps the pouch by 0.118. The grid's roomiest spot on this side, (0.26, 0.10, -0.67) at +0.023, sat 2
	// cm further out and lower than the pouch: not taken. The other side of the pouch, (0.26, 0.26, -0.66) at +0.054, had
	// more room but put the grenade past the pouch from the main hand: not taken. SEATED (SDF / SDL / SDU): beside the
	// seated pouch on its main hand's side again, (0.35, -0.05 toward the off hand, -0.52): 0.07 from its centre sideways,
	// 0.03 forward and 0.03 up (the seated hips crowd the lap below); it overlaps the pouch (0.110), the main hip (0.060 at
	// Rig Length 0.8, 0.036 at 1.0, 0.011 at 1.2; the seated pouch overlaps both hips by 0.086) and the main saber spot
	// (0.039), and is clear of the off hip by 0.003. A hand holding a gun takes the main hip there (OVERLAP PRIORITY), so the
	// main hand with a gun owns 1.64 L of the sphere at Rig Length 1.0 (1.34 at 0.8, 1.82 at 1.2), an empty main hand 1.82
	// (1.79, 1.84). Seated nothing beside the pouch is clear of the hips (the grid's best -0.032, 3 cm higher); its other
	// side, (0.34, 0.09, -0.53), overlapped the off hip by 0.085: not taken.
	// 8, THE KEYRING: where keyring.zs hung it until 11-01 (its RING_F / RING_L / RING_U constants, 0.14 forward,
	// 0.13 to the off-hand side, 0.70 under the eyes), radius its old grab reach (GRAB_M, 0.12). Its "left" is
	// TOWARD THE OFF HAND (mirrored for a left-handed layout, as it always hung), not the body's left.
	// It is no gun holster: only the keyring and its key-doors grip use it.
	// 11 THE WHIP and 12 THE FLARE (owner 2026-11-03 20:14: "a dedicated whip holster on the right hip, a few units behind
	// and to the right (outside) of the lightsaber holster, same height above the ground; and its mirror on the left hip
	// for the flare"). Measured against the saber spots' own numbers (above: 0.02 forward, 0.21 out, 0.84 under the eyes,
	// radius 0.10): 0.08 m further back and 0.09 m further out, the same 0.84 down -- 0.12 m (4.1 map units at 34 a metre)
	// from the saber spot's centre, 0.19 m from the hip holster's. Radius 0.09: the spheres touch the saber's and the hip's
	// a little, and the nearest centre wins (WorldTick), so each is found by reaching a hand's width past the saber.
	// Their "left" is TOWARD A HAND (as the keyring's): the whip's toward the MAIN hand, the flare's toward the OFF hand
	// (Settings turns it into the body's left for the engine's handedness, LeftHanded, as the saber spots follow it).
	// 13 THE AMMO POUCH (owner 2026-11-03 20:46: "a dedicated ammo pouch ... directly to the left of the belt-buckle grenade
	// spot, at about buckle height, spaced so it never overlaps the buckle or the left-hip flare holster"): for Brutal Doom
	// 22 VR's hand reloads, which take their magazines, shells and rounds ONLY here while the rig answers (its "pouch.at").
	// Searched against every place near it (a 1 cm grid, the spot with the most room within 4 cm of the buckle's height and
	// 4 cm of its depth): 0.16 forward, 0.13 toward the off hand, 0.61 under the eyes, radius 0.045 -- 0.011 m clear of the
	// buckle, 0.005 of the off hip, 0.007 of the off chest holster, 0.276 of the flare holster. Its "left" is toward the OFF
	// hand (the engine's handedness, LeftHanded: the reload's hand), so a left-hander's is beside the buckle on the right.
	// MUCH LARGER (owner 11-05 01:07 "Ammo pouch needs to be much larger"): radius 0.10 (2.2x), moved 0.04 forward, 0.01
	// toward the off hand and 0.01 down to (0.20, 0.14, -0.62) -- the belt-bound spot (no further forward than 0.20) where a
	// 0.10 sphere is closest to clear: it overlaps the off hip's sphere by 0.021 and nothing else; by the nearest-centre rule
	// (WorldTick) the pouch owns 99% of its sphere (measured, 1 cm grid + Monte Carlo against every place). The old spot
	// had room for 0.063 at most. SHRUNK TO THE ITEM (owner 11-05 01:07 "their spheres can shrink a little ... just a little
	// larger than it"): the whip 0.09 -> 0.08, the coiled mesh's thickness out of and into the hip (0.051 / 0.070 m, the
	// rsqwp_coil.md3 thong measured) plus a centimetre. The grenade (mesh 0.069 m from its centre: 0.08 already), keyring
	// (keys hang 0.11 m below the ring), flare and sabers (meshes longer than their spheres: 0.116 and 0.125 m half-length,
	// a hand in the sphere is already on the mesh) keep theirs.
	// BIGGER THAN THE GRENADE SPOT, NUDGED TOWARD THE OFF HAND (owner 11-09 17:26 "ammo pouch holster has to be reasonably
	// bigger than the grenade holster, maybe moved just a little to the left"): MEASURED (tools/measure_pouch.py, the hover
	// loop's rule, every place, worst case all equal so the nearest centre wins): the 11-05 pouch (0.20, 0.14, -0.62, 0.10)
	// won 4.1 L against the grenade spot's 2.1 L (x1.9) and overlapped the off hip (0.021), the grenade spot (0.019) and the
	// off chest holster (0.020). Now (0.22, 0.18, -0.64), radius 0.11: it wins 5.5 L (x2.6 the grenade spot's), 4 cm further
	// toward the off hand, 2 cm forward and 2 cm down; the off hip overlap stays 0.022 (as before), and it is clear of the
	// grenade spot (+0.017), the off chest (+0.004), the off saber spot (+0.074) and the flare holster (+0.164). A 0.12 sphere
	// (x3.4) overlapped the off hip by 0.03-0.05 at every spot tried: not taken. The reach assist (PouchReach) adds up to
	// 3.5 cm toward the off hand on top.
	// THE GRENADE, MIRRORED (owner 2026-12-15 02:18: "grenade needs to live where ammo pouch lives but on right side of
	// body"): the ammo pouch's place on the main hand's side, (0.22, -0.18 toward the off hand, -0.64), radius 0.08, the
	// main hand's alone. Standing clearances: the main hip 0.008, the main chest holster 0.014, the main saber spot 0.084,
	// the keyring and the pouch far off. Seated stays as version 16 set it (the seated pouch sits on the middle line, so its
	// mirror would be on top of it): (0.35, -0.05, -0.52), already on the main hand's side.
	static const double DF[] = {  0.00,  0.00, 0,  0.22, -0.08, -0.08,  0.10,  0.10,  0.14,  0.02,  0.02, -0.06, 0.033,  0.22 };
	static const double DL[] = {  0.18, -0.18, 0, -0.18,  0.18, -0.18,  0.12, -0.12,  0.13,  0.21, -0.21,  0.30, 0.411,  0.18 };
	// 12 THE FLARE, MOVED (owner 2026-11-24 22:53: "the offhandsaber and the flare are very close together"): from (-0.06,
	// 0.30, -0.84), 0.12 m from the off saber spot's centre (radii 0.10 + 0.09: overlapping by 0.07), to (-0.12, 0.34, -0.88):
	// 0.195 m from it (clear by 0.005), 0.27 from the off hip (clear by 0.04). The flashlight clip behind it (TORCH_F -0.18).
	static const double DU[] = { -0.70, -0.70, 0, -0.64, -0.10, -0.10, -0.46, -0.46, -0.70, -0.84, -0.84, -0.84, -0.632, -0.64 };
	// 12 THE FLARE, owner 2026-12-16 15:16 ("i moved a few and i want this to be my new defaults"): his own place, (0.033,
	// 0.411, -0.632), read from his config.
	// the chest pair 0.13 since 2026-11-23 (owner: "the two chest holsters on the tactical rig aren't as responsive as i'd
	// like"; 0.11 before, and a config from 10-31 still at 0.08): 0.01 short of the hips' and shoulders' 0.14, so a gun held
	// at the chest still does not sit in one. It now touches the ammo pouch and the grenade spot a little: a gun holster wins
	// there (OVERLAP PRIORITY, WorldTick)
	static const double DR[] = {  0.14,  0.14, 0,  0.16,  0.14,  0.14,  0.13,  0.13,  0.12,  0.10,  0.10,  0.08,  0.15,  0.11 };   // 2026-12-15 16:23: grenades 0.16 (was 0.11), the flare 0.15 (was 0.09)
	// RSQ FnF'S FLASHLIGHT BESIDE THE FLARE (owner 11-11 15:19: "lets move the flashlight adjacent to the flare, you pick
	// where ... the problem is that i cant get to the cigarettes"). FnF's flashlight clip hung on the left chest (FnF's
	// 0.10 forward, 0.17 toward the off hand, 0.22 under the eyes, grab radius 0.12): its centre 0.037 m from the cigarette
	// pocket's (cig.zs), the two zones overlapping by 0.163 m and the hanging flashlight on the cigarettes. Now, with the rig
	// on, the clip hangs a hand's width BEHIND THE FLARE HOLSTER (place 12), same side and height: TORCH_F / _L / _U metres
	// from the flare place's own centre (the place as set: moved by hand, a profile or the seated defaults, it follows), in
	// the body's frame, "left" toward the off hand. FnF asks for it by name (RSQTR_RigService GetDouble "torch.x/y/z") and
	// keeps its grab (radius rsqff_fl_clip_r, 0.08 since FnF cfgver 4: the 12 cm light's half-length plus 2 cm, as the
	// cigarette pocket's). Measured (tools/measure_torch_spot.py, parsed from this file, cig.zs and FnF's CVARINFO; standing, Body Scale 1, Reach 1):
	// at (-0.27, 0.30, -0.84), centre 0.210 m from the flare place's (radii 0.09 + 0.08: clear by 0.040), 0.327 from the
	// off hip (0.14: clear by 0.107), 0.304 from the off saber spot (0.10: clear by 0.124), 0.721 from the cigarette
	// pocket. Body Scale 0.7 to 1.3 keeps it clear of everything (+0.004 to +0.076 against the flare place, the nearest).
	// It is clear of every place, so FnF's grab (which stands down while the off hand is in a rig place) owns its whole
	// sphere. SEATED (profiles 3 / 4): behind the seated flare would be the seat, so beside the waist instead, over the flare:
	// STORCH_* from the seated flare place, at (-0.05, 0.30, -0.54): clear of the flare place by 0.056 and the off chest
	// holster by 0.058. Code only, not shown.
	const TORCH_F = -0.18;   // 2026-11-24: the flare moved 0.06 back, the light 0.03 nearer it: (-0.30, 0.34, -0.88), clear of the flare by 0.01
	const TORCH_L = 0.00;
	const TORCH_U = 0.00;
	const STORCH_F = -0.12;
	const STORCH_L = 0.15;
	const STORCH_U = 0.12;
	// SEATED DEFAULTS (Report rec 8, 11-08): in the two seated profiles (Seated A / B,
	// rsqtr_profile_active 3 / 4) the hips and the low belt spots (SeatedMoves) that still sit at their standing default
	// (never moved by hand, by slider or by a profile) are put here instead: up and forward onto the front of the lap and
	// the lower belly, inboard of the hips' outer side (clear of armrests). Same "left" conventions and radii as above.
	// Measured, tools/seated_layout.py: seated, the frame hangs from the seated eyes; ANSUR II 50th percentile (men /
	// women, scaled to REF_EYE) puts the seat 0.794 / 0.799 under them, the top of the thighs 0.616 / 0.621, an armrest's
	// top 0.551 / 0.550, the hips' outer side 0.170 / 0.189 out. Hips 0.124 / 0.129 over the seat, 0.27 forward of the
	// hip joint (the standing hips' f 0); every low spot no lower than the hips. No overlap worse than standing's.
	static const double SDF[] = {  0.27,  0.27, 0,  0.35, -0.08, -0.08,  0.10,  0.10,  0.45,  0.45,  0.45,  0.07,  0.07,  0.32 };
	static const double SDL[] = {  0.12, -0.12, 0, -0.05,  0.18, -0.18,  0.12, -0.12,  0.00,  0.11, -0.11,  0.15,  0.15,  0.02 };
	static const double SDU[] = { -0.67, -0.67, 0, -0.52, -0.10, -0.10, -0.46, -0.46, -0.55, -0.62, -0.62, -0.66, -0.66, -0.55 };
	static bool SeatedMoves(int r) { return r == 0 || r == 1 || r == 3 || r >= 8; }
	// the grenade spot's place until 2026-12-14 (the buckle): a setting or a saved profile still there is taken as the
	// default, and moves (MigratePlaces, Profile)
	const NADE_OLD_F = 0.12;
	const NADE_OLD_L = 0.00;
	const NADE_OLD_U = -0.62;
	static bool NadeOldPlace(double f, double l, double u) { return abs(f - NADE_OLD_F) < 0.0005 && abs(l - NADE_OLD_L) < 0.0005 && abs(u - NADE_OLD_U) < 0.0005; }
	// its default from 2026-12-14 07:12 to 17:22 (the pouch behind a hip, settings versions 14 and 15): taken as the default
	// too, and moves beside the ammo pouch (settings version 16, Profile)
	const NADE_HIP_F = -0.22;
	const NADE_HIP_L = 0.24;
	const NADE_HIP_U = -0.60;
	static bool NadeHipPlace(double f, double l, double u) { return abs(f - NADE_HIP_F) < 0.0005 && abs(l - NADE_HIP_L) < 0.0005 && abs(u - NADE_HIP_U) < 0.0005; }
	// 2026-12-14 17:22 to 2026-12-15 02:18: beside the pouch on its buckle side (settings version 16)
	const NADE_V16_F = 0.24;
	const NADE_V16_L = 0.11;
	const NADE_V16_U = -0.66;
	static bool NadeV16Place(double f, double l, double u) { return abs(f - NADE_V16_F) < 0.0005 && abs(l - NADE_V16_L) < 0.0005 && abs(u - NADE_V16_U) < 0.0005; }
	static bool NadeRetiredPlace(double f, double l, double u) { return NadeOldPlace(f, l, u) || NadeHipPlace(f, l, u) || NadeV16Place(f, l, u); }
}

class RSQTR_Rig : EventHandler
{
	// A SHORT IN-PLAY MESSAGE AS A TOAST (design/PRESENTATION_GUIDE.md 5, owner 2026-11-16 03:11): RSQ VisualRewards, by name,
	// GetInt "toast" "<kind>|<text>" (kind: health, armor, invuln, ammo, lives, up, down, info). True when it took it; no
	// VisualRewards (or one without toasts, answering 0) -> false, and the caller prints as before
	static bool Toast(Actor who, String kind, String text)
	{
		if (!who) return false;
		let it = RSQTR_Lookup.Find("RSQVR_Service");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSQVR_Service') return s.GetInt("toast", kind .. "|" .. text, 0, 0, who) > 0;
		return false;
	}


	// ---- synced state (written by NetworkProcess on every machine) --------------
	bool   gripDown[MAXPLAYERS * 2];
	String lastPut[MAXPLAYERS * RSQTR_Region.N];   // the weapon last holstered there (its icon)
	bool lastPair[MAXPLAYERS * RSQTR_Region.N];    // ...and it went away as a PAIR (one in each hand)
	// HOLSTER ASSIGNMENT (owner 2026-11-07 07:36-07:47, design/PARKED.md "Wheel holster web"; replaces 11-06's Holster
	// Lock and its option row): the gun each gun holster is ASSIGNED to ("" unassigned). A gun put by hand into an
	// unassigned, empty holster is assigned to it; RSQ Wheel's holster web assigns ("rsqtr_assign:<gun>", taking the
	// holster over from another gun) and clears ("rsqtr_unassign:<gun>"). An assigned holster is its gun's whether the gun
	// is in it or in a hand: no other gun goes in. An assigned gun put at any other holster goes to its own, and a full
	// holster's gun comes out to the hand (Quick Swap, LockedHome); an unassigned gun at a full or another gun's holster:
	// nothing happens.
	String lockCls[MAXPLAYERS * RSQTR_Region.N];
	// THE SHIELDSAW'S MOUNT (owner 2026-11-27: "we can optionally mount it on the offhand shoulder. when doing so, it takes
	// the left shoulder slot ... it does not live anywhere by default"; "CAN BE ASSIGNED BUT ONLY TO OFFHAND SHOULDER"): RSQ
	// ShieldSaw's saw is assigned to this player's off shoulder gun holster. Set and cleared by RSQ Wheel's holster
	// assignment screen through the same events as a gun's ("rsqtr_assign:SSQ_ShieldSaw" / "rsqtr_unassign:SSQ_ShieldSaw",
	// WebAssign / WebUnassign), kept between levels with the holsters (RSQTR_Loadout). The saw is no gun: it is never in
	// lockCls or lastPut; this flag only makes that holster the saw's (hooks.zs ShieldHolster) and the off hand's grip
	// there the saw's (Press). RSQ ShieldSaw draws it there and asks where by name ("rig.locked", "region.x").
	bool sawMount[MAXPLAYERS];
	String offNext[MAXPLAYERS];                     // the off-hand weapon to raise once the main hand has switched
	int offWait[MAXPLAYERS];
	// The last draw from a holster, PER HAND (11-03: since 11-02 each hand draws its own gun, and a scorer judges the
	// hand that fired), for a scorer's Quick Draw (RSQTR_RigService "rig.drawtic" / "rig.drawn", intArg the hand).
	// Written in Draw() / DrawOff(), which every machine runs from the same network event, so it is the same
	// everywhere. Index player * 2 + hand (0 main, 1 off); drawTic is level.maptime + 1 (0 = none).
	int drawTic[MAXPLAYERS * 2];
	String drawClass[MAXPLAYERS * 2];

	// ---- local state (console player) -------------------------------------------
	private transient RSQTR_Body body;
	private transient int  hoverR[2];          // region each hand is in, -1 none
	private transient bool pressWas[2];
	private transient bool useWas;
	private transient Vector3 rawHand[2];

	transient Actor marker[RSQTR_Region.N];   // read by the mirror (mirror.zs)
	transient Actor fnfMark[2];               // RSQ FlashFlare's flare pocket and flashlight clip (DrawFnFMarkers), read by the mirror too
	transient Actor icon[RSQTR_Region.N];
	transient Actor pip[RSQTR_Region.N];      // the ammo light in a full holster
	transient Actor ammoArc[RSQTR_Region.N];  // the arc round it: how full the gun is (DrawAmmoArc)
	transient int ammoArcLog[RSQTR_Region.N]; // the arc last logged: step + 1 (0 hidden or not yet logged)
	transient Actor nadeShow;                 // the grenade at the grenade spot (DrawNade)
	transient RSQTR_Ghost ghost;              // the holster tip's ghost hand (ghost.zs), this machine's
	private transient int  buzzCool[2];
	private transient bool offHeldSaid[MAXPLAYERS];   // said once per hold, why the off-hand raise is waiting (TickPairs)
	private transient int  hoverT[2];          // tics the hand has been in its region
	private transient bool pendPress[2];       // pressed before the dwell was up
	private transient int  editHand, editRegion;   // a region being carried in edit mode
	private transient Vector3 editAt;

	// ui: the grip arrives as raw key events
	ui Array<int> keysMain, keysOff;
	ui String keysMainFrom, keysOffFrom;
	ui bool keyState[2];

	static RSQTR_Rig Get() { return RSQTR_Rig(RSQTR_CvKeep.Handler("RSQTR_Rig")); }

	// ONE SET OF HOLSTERS AT A TIME (2026-12-22, owner: "we need a standard"). The packs that carry a body carry this code
	// too, under names of their own (Avatar/tools/port.py). With RSQ Tactical Rig or RSQ Avatar loaded beside such a pack,
	// the loaded one's holsters are the ones worn and the pack's own stand down: nothing drawn, no event answered, and what
	// other mods ask its services is passed on (hooks.zs). In this file under its first names the answer is always no.
	transient int outrank;              // 0 not asked yet, 1 no, 2 yes
	bool Outranked()
	{
		if (outrank == 0)
		{
			Name n = /*keep*/'RSQTR_Rig';
			class<StaticEventHandler> c = n;
			outrank = c != null && c != GetClass() ? 2 : 1;
		}
		return outrank == 2;
	}
	static bool StandDown() { let r = Get(); return r && r.Outranked(); }

	// ---- THE GUN BONSAI VR PATCH'S LEVELS (GBOVR_TREES.md 4.8), asked by name once a second per player ----------------
	// Without the patch Gb is -1 and every row works as before. With it, Smoker lengthens the smoke's slow motion and makes
	// you untouchable through it (cig.zs); Chain Smoker adds to the pack. (Gun Toss and Boomerang Gun acted on a thrown gun:
	// read by nothing since gun throwing was removed, 2026-12-14.)
	// (Owner, 11-03: Ammo Count, Keys to Doors and Cigarettes are menu rows, never unlocks; the cigarette is yours from the
	// start.)
	transient int gbTic[MAXPLAYERS], gbSmoker[MAXPLAYERS], gbChain[MAXPLAYERS];
	transient bool gbOn;
	void GbRefresh(int n)
	{
		if (n < 0 || n >= MAXPLAYERS || !playeringame[n] || !players[n].mo) return;
		if (gbTic[n] > 0 && level.maptime < gbTic[n] && level.maptime >= gbTic[n] - 35) return;
		gbTic[n] = level.maptime + 35;
		let svc = RSQTR_Lookup.Find("RSQ_MeleeUpgradeService").Next();
		if (svc && svc.GetInt("loaded") != 1) svc = null;   // its Unlock RSQ Features off (owner 2026-11-22): as without it
		gbOn = svc != null;
		gbSmoker[n] = 0; gbChain[n] = 0;
		if (!svc) return;
		let pmo = players[n].mo;
		gbSmoker[n] = max(0, svc.GetInt("plevel", "Smoker", 0, 0, pmo));
		gbChain[n]  = max(0, svc.GetInt("plevel", "ChainSmoker", 0, 0, pmo));
	}
	// that player's level of a node, -1 without the patch
	static int Gb(PlayerInfo p, Name what)
	{
		let me = Get();
		if (!me || !me.gbOn || !p || !p.mo) return -1;
		int n = p.mo.PlayerNumber();
		if (n < 0 || n >= MAXPLAYERS) return -1;
		switch (what)
		{
		case 'Smoker':       return me.gbSmoker[n];
		case 'ChainSmoker':  return me.gbChain[n];
		}
		return -1;
	}
	RSQTR_Body GetBody() const { return body; }
	private transient RSQTR_Fit fitData;
	RSQTR_Fit GetFit() { if (!fitData) fitData = RSQTR_Fit.Load(); return fitData; }
	int HoverRegion(int h) const { return (h == 0 || h == 1) ? hoverR[h] : -1; }
	// Busy = INSIDE a holster. "Near" was tried (10-27) and switched Distance Grab off
	// for good: a hand resting at your side is always within reach of a hip holster.
	bool HandBusy(int h) const { return (h == 0 || h == 1) && hoverR[h] >= 0; }

	// ---- settings ----------------------------------------------------------------
	// (Name, not String, 2026-12-21: every caller passes a literal, and a String parameter made the engine build and free a
	// string and look its name up at each call; a Name literal is settled when the script is compiled)
	static double Num(Name n, PlayerInfo p, double d) { let c = RSQTR_CvKeep.Get(n, p); return c ? c.GetFloat() : d; }
	static int Opt(Name n, PlayerInfo p, int d) { let c = RSQTR_CvKeep.Get(n, p); return c ? c.GetInt() : d; }
	static bool Flag(Name n, PlayerInfo p, bool d) { let c = RSQTR_CvKeep.Get(n, p); return c ? c.GetBool() : d; }

	// THE SETTINGS' CVAR OBJECTS, KEPT (performance, 2026-12-03). A setting read by name (CVar.GetCVar) cost 0.5-0.9 us on the
	// interpreted engine with the series' load order (Linux rig, 2026-12-03: the name is looked up among every cvar each
	// time), and the rig read about 300 by name a tic, 56 of them first building the name with String.Format (Settings below:
	// 0.25 ms a tic in a fight on its own). The object GetCVar answers for a name and a player is the same object every time
	// while that player's pawn lives: a server setting is the engine's one cvar for the session, a user setting that player's
	// own userinfo copy (written in place when the setting changes; carried over on a respawn, which brings a new pawn).
	// So, for the CONSOLE PLAYER only, the object is looked up once and kept, and its value is still read at every ask, as
	// before: the same value at the same moment. Kept per pawn (a new pawn: everything is looked up afresh); a name with no
	// cvar is never kept (asked by name again every time), nor is a string cvar (a cvar made at the console with `set` is a
	// string cvar, the only kind `unset` can delete: a kept object is never deleted under us); transient (after a load, looked
	// up again). Any other player, or no pawn: by name, exactly as Flag / Num / Opt. Instance code of the rig uses FlagC /
	// NumC / OptC; the statics go through RSQTR_CvKeep (tools/cvkeep), the same rule kept in a service.
	const CV_MAX = 192;
	private transient Map<Name, int> cvIdx;
	private transient CVar cvPtr[CV_MAX];
	private transient int cvN;
	private transient Actor cvMo;
	CVar CvC(Name n, PlayerInfo p)
	{
		if (!p || p != players[consoleplayer] || !p.mo) return RSQTR_CvKeep.Get(n, p);
		if (cvMo != p.mo) { cvIdx.Clear(); cvN = 0; cvMo = p.mo; }
		bool ok; int i;
		[i, ok] = cvIdx.CheckValue(n);
		if (ok) return cvPtr[i];
		let c = RSQTR_CvKeep.Get(n, p);
		if (c && cvN < CV_MAX && c.GetRealType() != CVar.CVAR_String) { cvIdx.Insert(n, cvN); cvPtr[cvN] = c; cvN++; }
		return c;
	}
	double NumC(Name n, PlayerInfo p, double d) { let c = CvC(n, p); return c ? c.GetFloat() : d; }
	int OptC(Name n, PlayerInfo p, int d) { let c = CvC(n, p); return c ? c.GetInt() : d; }
	bool FlagC(Name n, PlayerInfo p, bool d) { let c = CvC(n, p); return c ? c.GetBool() : d; }
	// the places' setting names ("rsqtr_r%d_f" / "_l" / "_u" / "_rad"), built once instead of every tic
	private transient Name nmF[RSQTR_Region.N], nmL[RSQTR_Region.N], nmU[RSQTR_Region.N], nmR[RSQTR_Region.N];
	private transient bool nmOk;
	private void RegionNames()
	{
		nmOk = true;
		for (int r = 0; r < RSQTR_Region.N; r++)
		{
			nmF[r] = String.Format("rsqtr_r%d_f", r);
			nmL[r] = String.Format("rsqtr_r%d_l", r);
			nmU[r] = String.Format("rsqtr_r%d_u", r);
			nmR[r] = String.Format("rsqtr_r%d_rad", r);
		}
	}

	// THE PLACES' SETTINGS, READ ONCE A TIC (the runtime audit, 10-27: building "rsqtr_r%d_f" names
	// and looking each up, 11 places x 2 hands x several loops every tic, made the rig the suite's
	// costliest handler, 0.37-0.54 ms/tic on BD22Q).
	private transient double cF[RSQTR_Region.N], cL[RSQTR_Region.N], cU[RSQTR_Region.N], cR[RSQTR_Region.N];
	private transient int cTic, cWho;
	private transient bool cEdit;
	const C_KEEP = 6;
	private transient bool cOk;
	private void Settings(PlayerInfo p)
	{
		int who = p ? p.mo.PlayerNumber() : -1;
		// (12-22: read again every C_KEEP tics, not every one: 60 settings a tic that only a menu changes. At once when a
		// profile is loaded, and on every tic in Move Holsters by Hand)
		int age = level.maptime - cTic;
		if (cOk && cWho == who && age >= 0 && (age == 0 || (age < C_KEEP && !cEdit))) return;
		cEdit = editHand >= 0 || FlagC('rsqtr_edit', p, false);
		cOk = true; cTic = level.maptime; cWho = who;
		double reach = NumC('rsqtr_reach', p, 1.0) * BodyScaleC(p);
		if (!nmOk) RegionNames();
		for (int r = 0; r < RSQTR_Region.N; r++)
		{
			if (RSQTR_Region.Retired(r)) { cF[r] = 0; cL[r] = 0; cU[r] = 0; cR[r] = 0; continue; }
			cF[r] = NumC(nmF[r], p, RSQTR_Region.DF[r]);
			cL[r] = NumC(nmL[r], p, RSQTR_Region.DL[r]);
			cU[r] = NumC(nmU[r], p, RSQTR_Region.DU[r]);
			cR[r] = NumC(nmR[r], p, RSQTR_Region.DR[r]) * reach;
		}
		SeatedDefaults(p);
		BodyDefaults(p);
		// the keyring's "left" is toward the off hand (RSQTR_Region.DL's note)
		if (RSQTR_Body.LayoutLeft()) cL[RSQTR_Region.KEYRING] = -cL[RSQTR_Region.KEYRING];
		// the whip's "left" is toward the main hand, the flare's toward the off hand (RSQTR_Region.DL's note)
		bool lh = RSQTR_Body.LeftHanded();
		if (!lh) cL[RSQTR_Region.WHIP] = -cL[RSQTR_Region.WHIP];
		if (lh) cL[RSQTR_Region.FLARE] = -cL[RSQTR_Region.FLARE];
		if (lh) cL[RSQTR_Region.POUCH] = -cL[RSQTR_Region.POUCH];
		if (lh) cL[RSQTR_Region.GRENADES] = -cL[RSQTR_Region.GRENADES];     // toward the OFF hand since 2026-12-14 17:22 (as the pouch; 15:13 to 17:22 toward the main hand)
	}

	// THE GUN HOLSTERS' DEFAULTS COME FROM THE BODY WORN (2026-12-21; the owner: several bodies now -- Doom, Simon Belmont,
	// Little Mac, Jones -- each a copy of this mod with its own model; asked "the holster defaults from each body's own
	// hips and shoulders, so the same code fits all four": "yes"). A gun holster still at its standing default (all
	// three of f, l, u, as SeatedDefaults tells) is placed from that body's own joints (rsqav/consts.zs, generated with
	// the model: Eye, Hip, Shoulder, EYEHEIGHT) instead of fixed metres:
	//   hips       the hip joint, BD_HIP_F forward, BD_HIP_LK times as far out, BD_HIP_U up
	//   shoulders  the shoulder joint, BD_SH_F forward, BD_SH_LK times as far out, BD_SH_U up
	//   chest      BD_CH_T of the way down from the shoulder joint to the hip joint, BD_CH_F forward, BD_CH_LK of the
	//              shoulder's distance out
	// The numbers are where today's defaults (RSQTR_Region.DF / DL / DU) sit against the Doom body's joints, so on that
	// body every default lands within a millimetre of where it was. A place moved by hand, a seated profile's place,
	// another player's pawn and a body not worn keep what they had. The menu's sliders still show the plain defaults
	// for a place never moved. After SeatedDefaults, before the "toward a hand" flips.
	const BD_HIP_F = 0.0729;  const BD_HIP_LK = 1.8762;  const BD_HIP_U = -0.0467;
	const BD_SH_F = 0.0642;   const BD_SH_LK = 1.1191;   const BD_SH_U = 0.0818;
	const BD_CH_T = 0.59;     const BD_CH_F = 0.2021;    const BD_CH_LK = 0.7461;
	private void BodyDefaults(PlayerInfo p)
	{
		if (!p || p != players[consoleplayer] || !p.mo) return;
		let av = RSQAV_Handler(RSQTR_CvKeep.Handler("RSQAV_Handler"));
		if (!av || !av.Worn(p.mo)) return;
		double m = REF_EYE / RSQAV_B.EyeHeight(av.body);       // metres a model unit at the height the defaults are written for
		Vector3 e = RSQAV_B.Eye(av.body);
		bool bdSay = !bdSaid && FlagC("rsqtr_messages", p, false);     // Messages On: the numbers, once a map
		for (int r = 0; r < RSQTR_Region.N; r++)
		{
			if (!IsGunRegion(r)) continue;
			if (abs(cF[r] - RSQTR_Region.DF[r]) >= 0.0005 || abs(cL[r] - RSQTR_Region.DL[r]) >= 0.0005 || abs(cU[r] - RSQTR_Region.DU[r]) >= 0.0005) continue;
			int side = RSQTR_Region.DL[r] > 0 ? 1 : 0;      // consts.zs: side 1 is the left limb, +Y is left
			Vector3 h = (RSQAV_B.Hip(av.body, side) - e) * m;
			Vector3 s = (RSQAV_B.Shoulder(av.body, side) - e) * m;
			if (r == 0 || r == 1) { cF[r] = h.x + BD_HIP_F; cL[r] = h.y * BD_HIP_LK; cU[r] = h.z + BD_HIP_U; }
			else if (r == 4 || r == 5) { cF[r] = s.x + BD_SH_F; cL[r] = s.y * BD_SH_LK; cU[r] = s.z + BD_SH_U; }
			else { cF[r] = s.x + (h.x - s.x) * BD_CH_T + BD_CH_F; cL[r] = s.y * BD_CH_LK; cU[r] = s.z + (h.z - s.z) * BD_CH_T; }
			if (bdSay) Console.Printf("T_BODYDEF %s f %.4f l %.4f u %.4f (plain %.2f %.2f %.2f)", RSQTR_Region.NAMES[r], cF[r], cL[r], cU[r], RSQTR_Region.DF[r], RSQTR_Region.DL[r], RSQTR_Region.DU[r]);
		}
		if (bdSay) bdSaid = true;
	}
	private transient bool bdSaid;

	// SEATED DEFAULTS (Report rec 8, 11-08): in a seated profile, a place of RSQTR_Region.SeatedMoves still at its
	// standing default (all three of f, l, u) takes the seated default (SDF / SDL / SDU); a place moved by hand keeps its
	// own. Standing profiles: nothing changes. Before Settings' "toward a hand" flips, as the cvars are.
	private transient String seatSaid;
	private void SeatedDefaults(PlayerInfo p)
	{
		bool seatedProf = OptC("rsqtr_profile_active", p, 1) >= 3;
		bool dbg = p && p == players[consoleplayer] && FlagC("rsqtr_messages", p, false);
		String moved = "", kept = "";
		if (seatedProf)
		{
			for (int r = 0; r < RSQTR_Region.N; r++)
			{
				if (!RSQTR_Region.SeatedMoves(r)) continue;
				if (abs(cF[r] - RSQTR_Region.DF[r]) < 0.0005 && abs(cL[r] - RSQTR_Region.DL[r]) < 0.0005 && abs(cU[r] - RSQTR_Region.DU[r]) < 0.0005)
				{
					cF[r] = RSQTR_Region.SDF[r]; cL[r] = RSQTR_Region.SDL[r]; cU[r] = RSQTR_Region.SDU[r];
					if (dbg) moved = moved .. String.Format(" %s(%.2f %.2f %.2f)", RSQTR_Region.NAMES[r], cF[r], cL[r], cU[r]);
				}
				else if (dbg) kept = kept .. String.Format(" %s(%.2f %.2f %.2f)", RSQTR_Region.NAMES[r], cF[r], cL[r], cU[r]);
			}
		}
		if (!dbg) return;
		String said = seatedProf ? String.Format("profile %d: seated defaults (f l u, x%.2f):%s; kept as moved by hand:%s", OptC("rsqtr_profile_active", p, 1),
			BodyScale(p), moved == "" ? " none" : moved, kept == "" ? " none" : kept) : "standing profile: standing defaults";
		if (said == seatSaid || (seatSaid == "" && !seatedProf)) return;
		seatSaid = said;
		Console.Printf("T_SEATED t%d %s", level.maptime, said);
	}

	// Where region r is, in the world, for this player.
	Vector3 RegionAt(PlayerPawn pmo, int r)
	{
		let p = pmo.player;
		if (editHand >= 0 && editRegion == r && pmo.player == players[consoleplayer]) return editAt;
		Settings(p);
		Vector3 at = BodyPoint(pmo, cF[r], cL[r], cU[r]);
		if (r == RSQTR_Region.POUCH && pouchShift > 0 && pmo.player == players[consoleplayer]) at += pouchDir * pouchShift;
		return DownLift(pmo, at);
	}

	// ---- THE RIG RIDES UP WHILE YOU ARE DOWN (owner 11-11 23:56: "can't reach holsters when DOWN"; 11-12 03:41: "stopping
	// view from lowering doesn't make us down, does it, find a new solution"; Holsters Ride Up When Down, rsqtr_down_lift,
	// on; code only, not run on the rig) ---------------------------------------------------
	// RSQ SlowMo's DOWN drops the view to 40% of standing by scaling the pawn's ViewHeight (its down.zs Crouch). The
	// rig hangs from that view and the engine places your hands from it, so everything stays where your body is, but
	// 25 units lower in the map: the hips (0.70 m under the eyes) end AT the floor and the saber, whip and flare spots
	// (0.84 m) under it, where nothing can be seen or taken. So while the view is held low, every place under the head
	// is squeezed toward the head by one factor, just enough that the lowest clears the floor by DOWN_CLEAR: the hips
	// come up about 6 units (a hand's width under the ribs instead of at the hip), the shoulders barely move, and the
	// order top to bottom is kept. The factor follows the view as it eases down and up, so nothing jumps. A crouch of
	// your own (the button or your knees) changes crouchfactor, not ViewHeight, and is left as it was.
	const DOWN_CLEAR = 0.14;    // metres the lowest place's centre keeps over your feet (a holster's radius)
	Vector3 DownLift(PlayerPawn pmo, Vector3 at)
	{
		if (!pmo || !pmo.player || pmo.ViewHeight >= pmo.Default.ViewHeight * 0.95) return at;
		if (!FlagC("rsqtr_down_lift", pmo.player, true)) return at;
		double low = 0;
		for (int i = 0; i < RSQTR_Region.N; i++) if (!RSQTR_Region.Retired(i) && cU[i] < low) low = cU[i];
		if (low >= 0) return at;
		Vector3 hp = BodyPoint(pmo, 0, 0, 0);
		double head = hp.z;
		if (at.z >= head) return at;
		Vector3 lp = BodyPoint(pmo, 0, 0, low);
		double lowZ = lp.z;
		double line = pmo.pos.z + DOWN_CLEAR * RSQTR_Body.Upm() / RSQTR_Body.Ps();
		if (lowZ >= line || head <= line) return at;
		double k = (head - line) / (head - lowZ);
		return (at.x, at.y, head - (head - at.z) * k);
	}

	// ---- THE POUCH REACHES FOR YOUR HAND (owner 11-09 17:26: "We could even consider letting the ammo pouch move to the
	// player's hand a few cm"; Pouch Reaches for Your Hand, rsqtr_pouch_reach, on) ---------
	// While the OFF hand (the reload hand) is within the pouch's radius + POUCH_REACH_BAND of its own place, the pouch's
	// centre eases toward the hand, by at most POUCH_REACH_M (never more than half the way to the hand), and eases back as
	// the hand leaves: full at the sphere's edge and inside it, nothing POUCH_REACH_BAND further out. The grab zone, its
	// ring and the drawn pouch with its light all move with it (RegionAt). At most POUCH_REACH_STEP a tic each way, so it
	// glides (3.5 cm in 7 tics). Worked out where the hover is, for the console player's own hands (as every rig hover:
	// QuestZDoom 17.3 has the controller poses on the hand's own machine only; the actions it leads to go out as events).
	const POUCH_REACH_M = 0.035;      // metres the pouch may come toward the hand
	const POUCH_REACH_BAND = 0.06;    // metres outside its sphere where it starts to come
	const POUCH_REACH_STEP = 0.005;   // metres a tic it moves (each way)
	private transient double pouchShift;      // map units the centre is moved now, along pouchDir
	private transient Vector3 pouchDir;       // unit vector, map units, from the pouch's own place toward the off hand
	private transient double pouchSaidShift;
	private void PouchReach(PlayerPawn pmo, PlayerInfo p)
	{
		double want = 0;
		Vector3 base = (0, 0, 0);
		double dm = -1;
		if (FlagC("rsqtr_pouch_reach", p, true) && RegionLive(pmo, RSQTR_Region.POUCH) && !FlagC("rsqtr_edit", p, false))
		{
			double keep = pouchShift;
			pouchShift = 0;
			base = RegionAt(pmo, RSQTR_Region.POUCH);
			pouchShift = keep;
			Vector3 hp = RSQTR_Body.Hand(pmo, 1);
			dm = RSQTR_Body.RoomMetres(hp, base);
			double rad = RegionRadius(p, RSQTR_Region.POUCH);
			double ease = clamp((rad + POUCH_REACH_BAND - dm) / POUCH_REACH_BAND, 0.0, 1.0);
			double wantM = min(POUCH_REACH_M * ease, dm * 0.5);
			Vector3 d = hp - base;
			double len = d.Length();
			if (wantM > 0 && dm > 0.001 && len > 0.001)
			{
				pouchDir = d / len;
				want = len * wantM / dm;       // the same fraction of the way, in map units
			}
		}
		double step = len3m(pmo) * POUCH_REACH_STEP;
		if (pouchShift < want) pouchShift = min(want, pouchShift + step);
		else if (pouchShift > want) pouchShift = max(want, pouchShift - step);
		if (FlagC("rsqtr_messages", p, false) && abs(pouchShift - pouchSaidShift) > 0.0001)
		{
			pouchSaidShift = pouchShift;
			double f, l, u;
			BodyOffsets(pmo, RegionAt(pmo, RSQTR_Region.POUCH), f, l, u);
			if (RSQTR_Body.LeftHanded()) l = -l;
			Console.Printf("T_POUCH t%d off hand %.3f m from the pouch's place; pouch moved %.3f m toward it; zone center %.3f forward %.3f toward the off hand %.3f up, radius %.3f",
				level.maptime, dm, pouchShift / len3m(pmo), f, l, u, RegionRadius(p, RSQTR_Region.POUCH));
		}
	}
	// map units in one metre along the hand's line (RoomMetres' metric: the vertical is stretched by Ps)
	private double len3m(PlayerPawn pmo)
	{
		if (pouchShift <= 0 && pouchDir == (0, 0, 0)) return RSQTR_Body.Upm();
		Vector3 d = pouchDir;
		double m = (d.x, d.y, d.z * RSQTR_Body.Ps()).Length();
		return m > 0.0001 ? RSQTR_Body.Upm() / m : RSQTR_Body.Upm();
	}

	// Any point on the body (metres, body frame): the cigarette pocket uses it too.
	// Scaled to the player: the defaults are for an eye height of 1.62 m (a ~1.75 m
	// person); after "Measure my height" every offset scales by your eye height over
	// that, so a short and a tall player both find the hips at their own hips.
	const REF_EYE = 1.62;
	static double BodyScale(PlayerInfo p)
	{
		double eye = Num("rsqtr_eye_m", p, 0);
		return eye > 0.8 ? clamp(eye / REF_EYE, 0.7, 1.3) : 1.0;
	}
	// the same, the setting through the kept cvar (CvC)
	double BodyScaleC(PlayerInfo p)
	{
		double eye = NumC('rsqtr_eye_m', p, 0);
		return eye > 0.8 ? clamp(eye / REF_EYE, 0.7, 1.3) : 1.0;
	}

	// RIG LENGTH (rsqtr_rig_stretch, 2026-12-12, with Rig Height: the owner's "more expanded options for raising and
	// lowering it"): every point more than STRETCH_FROM under the eyes (the chest holsters, belt, hips, saber, whip and
	// flare spots, the flashlight clip) is moved away from that line by this factor, before the height scale, so the hips
	// can go lower or higher while the shoulders, the cigarette pocket and the torso's collar stay. Continuous at the
	// line, so nothing jumps. At 1.2: chest -1 cm, hips -6 cm, sabers -9 cm. Its inverse: BodyOffsets.
	const STRETCH_FROM = -0.40;
	double RigStretch(PlayerInfo p) { return clamp(NumC('rsqtr_rig_stretch', p, 1.0), 0.8, 1.2); }

	Vector3 BodyPoint(PlayerPawn pmo, double f, double l, double u)
	{
		// the two scales, read once a tic (thirty points a tic ask)
		if (bpTic != level.maptime + 1 || bpMo != pmo) { bpK = BodyScaleC(pmo.player); bpS = RigStretch(pmo.player); bpTic = level.maptime + 1; bpMo = pmo; }
		if (u < STRETCH_FROM) u = STRETCH_FROM + (u - STRETCH_FROM) * bpS;
		f *= bpK; l *= bpK; u *= bpK;
		if (body && body.primed) return body.At(pmo, f, l, u);
		RSQTR_Body tmp = new("RSQTR_Body");
		tmp.yaw = pmo.angle; tmp.primed = true;
		return tmp.At(pmo, f, l, u);
	}

	private transient Weapon emptyKept, emptyR, emptyO;
	private transient int bpTic; private transient PlayerPawn bpMo; private transient double bpK, bpS;

	double BodyYaw(PlayerPawn pmo) { return (body && body.primed) ? body.yaw : pmo.angle; }

	// The other way: a world point as body-frame metres (unscaled), for edit mode.
	// 2026-12-12 code read: this was not the inverse of At. At adds the nod taken out (NeckShift, about -4 cm along where
	// the head faces at 30-60 degrees down, the look you place a hip or belt spot with) and this did not take it off, so
	// Move Holsters by Hand saved the place ~4 cm behind where you let go (the ring jumped back from the hand, and each
	// tweak drifted further back). Now it takes off NeckShift, Rig Height (RigU) and Rig Length's stretch too.
	void BodyOffsets(PlayerPawn pmo, Vector3 at, out double f, out double l, out double u)
	{
		double yaw = (body && body.primed) ? body.yaw : pmo.angle;
		Vector3 d = at - ((body && body.primed) ? body.Origin(pmo) : RSQTR_Body.Head(pmo) + RSQTR_Body.NeckShift(pmo));
		double k = BodyScaleC(pmo.player);
		f = (d.x * cos(yaw) + d.y * sin(yaw)) / RSQTR_Body.Upm() / k;
		l = (-d.x * sin(yaw) + d.y * cos(yaw)) / RSQTR_Body.Upm() / k;
		u = (d.z * RSQTR_Body.Ps() / RSQTR_Body.Upm() - RSQTR_Body.RigU(pmo)) / k;
		if (u < STRETCH_FROM) u = STRETCH_FROM + (u - STRETCH_FROM) / RigStretch(pmo.player);
	}

	double RegionRadius(PlayerInfo p, int r)
	{
		Settings(p);
		return cR[r];
	}

	// RSQ FnF's flashlight clip, beside the flare place (RSQTR_Region.TORCH_F's note): the flare place's centre as set, plus
	// the standing or the seated offset, "left" toward the off hand (cL[FLARE] is already the body's left, Settings).
	Vector3 TorchAt(PlayerPawn pmo)
	{
		let p = pmo.player;
		Settings(p);
		int fr = RSQTR_Region.FLARE;
		bool belted; Vector3 on;
		[belted, on] = BeltAt(pmo, fr, 3);                     // on the armour, over the flare
		if (belted) return on;
		bool seatedProf = OptC("rsqtr_profile_active", p, 1) >= 3;
		double df = seatedProf ? RSQTR_Region.STORCH_F : RSQTR_Region.TORCH_F;
		double dl = seatedProf ? RSQTR_Region.STORCH_L : RSQTR_Region.TORCH_L;
		double du = seatedProf ? RSQTR_Region.STORCH_U : RSQTR_Region.TORCH_U;
		if (RSQTR_Body.LeftHanded()) dl = -dl;
		return BodyPoint(pmo, cF[fr] + df, cL[fr] + dl, cU[fr] + du);
	}

	// THE FLARES' ONE HOME (owner 11-11 15:19: "i want that gone, flare has its own"): with this player's flare holster live
	// (on, RSQ FnF loaded and on, the rig on) the flares are kept there only, and FnF's chest pocket is off (FnF asks
	// RSQTR_RigService "flare.home" by name). Rig off or the flare holster off: FnF's pocket is the flares' home again.
	static bool FlareHome(PlayerInfo p) { return p && Flag("rsqtr_on", p, true) && FlareHolsterOn(p); }

	// ---- the saber spots ------------------------------------------------------------
	// The saber classes this player owns that belong at place r. ONE SPOT PER SABER (the owner,
	// 10-27): the main saber's is on the main hand's side (the home spot, SaberHome), the
	// second saber's on the off hand's side (10-29; it was cross-draw). Found by class name so the saber
	// need not be loaded. (2026-11-27, owner: "Remove the row": the main saber is no longer listed on a hip, Saber on Hip is gone.)
	// Gun holsters hold what was put there (Content), not a list.
	static void Owned(PlayerPawn pmo, int r, out Array<String> into)
	{
		into.Clear();
		if (!pmo || !pmo.player) return;
		int home = SaberHome();
		int away = SaberAway();
		if (r != home && r != away) return;      // (12-21) no other place holds a saber: the walk found nothing there
		for (let it = pmo.Inv; it; it = it.Inv)
		{
			let w = Weapon(it);
			if (!w || w.bPOWERED_UP || w.Amount <= 0 || !IsSaber(w)) continue;
			if (IsSecondSaber(w)) { if (r == away && SecondSaberAllowed()) into.Push(w.GetClassName()); }
			else if (r == home) into.Push(w.GetClassName());
		}
	}

	// WHAT THE HAND HOLDS, as the rig files it. Brutal Doom's dual guns (DualRifles,
	// DualPistols, DualSMG, ...) are separate weapons outside the slots
	// (CHEATNOTWEAPON), switched to from inside the single gun with A_SelectWeapon
	// (BD22 Rifle.dec:830). They are filed as the single gun they pair: the class whose
	// name ends with the dual's name minus "Dual" and a plural s (Rifle, BrutalPistol,
	// BrutalSMG), else the slotted gun with the same SelectionOrder (DualRifles and
	// Rifle are both 800). Holstering a pair puts the gun away; drawing gives the
	// single, and Brutal Doom's own control pairs it again.
	static String HeldAs(PlayerPawn pmo, Weapon w)
	{
		if (!w) return "";
		String cls = w.GetClassName();
		if (w.bOffhandWeapon) return cls;      // (BD22Q's DualRifles is not CHEATNOTWEAPON: measured)
		String low = cls.MakeLower();
		if (low.IndexOf("dual") != 0) return cls;
		String stem = low.Mid(4);
		if (stem.Length() > 1 && stem.Mid(stem.Length() - 1) == "s") stem = stem.Left(stem.Length() - 1);
		Weapon bySel = null;
		for (let it = pmo.Inv; it; it = it.Inv)
		{
			let o = Weapon(it);
			if (!o || o == w || o.bCHEATNOTWEAPON || o.bOffhandWeapon) continue;
			String on = o.GetClassName();
			if (on.MakeLower().IndexOf("dual") == 0) continue;
			String ol = on.MakeLower();
			if (stem.Length() > 0 && ol.Length() >= stem.Length() && ol.Mid(ol.Length() - stem.Length()) == stem) return on;
			if (!bySel && o.SelectionOrder == w.SelectionOrder) bySel = o;
		}
		if (bySel) { String bn = bySel.GetClassName(); return bn; }
		return cls;
	}

	// EACH SABER ON ITS OWN HAND'S SIDE (the owner, 10-29: "saber holsters seem to be swapped"):
	// the main saber hangs on the main hand's side, the second saber on the off hand's side.
	// Until 10-29 they were cross-draw (main saber on the left hip for a right-handed player).
	static int SaberHome() { return RSQTR_Body.LeftHanded() ? RSQTR_Region.SABER_L : RSQTR_Region.SABER_R; }
	static int SaberAway() { return RSQTR_Body.LeftHanded() ? RSQTR_Region.SABER_R : RSQTR_Region.SABER_L; }

	static bool IsSecondSaber(Weapon w) { return (RSQTR_Kinds.Of(w) & RSQTR_Kinds.SABER_OFF) != 0; }

	// The saber's own switches (server cvars, read by name): a second saber at all, and not "one only".
	static bool SecondSaberAllowed()
	{
		let d = RSQTR_CvKeep.Find("ubqs_dual");
		let m = RSQTR_CvKeep.Find("ubqs_dual_mode");
		return (!d || d.GetBool()) && (!m || m.GetInt() != 0);
	}

	static bool IsSaber(Weapon w) { return (RSQTR_Kinds.Of(w) & RSQTR_Kinds.SABER) != 0; }

	// The series' own slot-1 tools are never an "empty hand" (owner 2026-11-02: on the full set the empty hand
	// was the Whip, RSQWP_WhipWeapon, the highest SelectionOrder in slot 1). Whip, ShieldSaw, Grapple, Grenade.
	static bool IsSeriesTool(Weapon w) { return (RSQTR_Kinds.Of(w) & RSQTR_Kinds.TOOL) != 0; }

	// ---- THE WHIP AND FLARE HOLSTERS (owner 2026-11-03 20:14, "Build both now") ---------------------------------------
	// Two dedicated holsters, each holding ONE thing and nothing else, found by name (the rig works without either mod):
	//   THE WHIP (RSQ Whip's RSQWP_WhipWeapon) at place 11, on the main hand's hip (rsqtr_whip_holster). Like the saber's
	//   spot it holds no copy: the whip is in its holster whenever you own it and it is in neither hand. So it never goes
	//   into a gun holster (HoldsGun / IsMovedGun / Content leave it out while this holster is on), and whatever takes it
	//   out of the hand -- a draw from another holster, the weapon wheel, a slot key, BD's own switches -- leaves it home.
	//   A hand holding it at an EMPTY gun holster puts it home (as the saber's "put anywhere, goes home"). Drawn into the
	//   hand RSQ Whip's Whip In names (rsqwp_whip_hand, by name: main unless set to the off hand); only that hand works it.
	//   THE FLARE (RSQ FnF's road flare) at place 12, on the off hand's hip (rsqtr_flare_holster). It holds the same
	//   flares as FnF's chest pocket (its RSQFF_Ammo): the off hand grips there and FnF's own take brings an unlit flare up
	//   (its "rsqff_take", which waits out the engine's two-hand steadying and gives the hand back what it had); an unlit
	//   flare gripped there goes back (FnF's "rsqff_back"). A LIT FLARE CANNOT GO IN (FnF's rule: only unlit flares go
	//   back): the rig refuses with a short tick and FnF's own grip rule acts as anywhere else (a still grip drops it at
	//   your feet, burning; a swing throws it). Taken from the off hand any other way (an off-hand draw from another
	//   holster, another weapon raised there), FnF itself puts an unlit flare back (so it is in this holster again) and
	//   lets a lit one fall burning. FnF's state is asked of its RSQFF_Service ("flare.phase", "flare.count").
	// Each shows on the body as its own model while stored (RSQ Whip's Show Whip / RSQ FnF's Show Flare, by name): the class RSQ Whip /
	// RSQ FnF ship for it (RSQWP_Stowed, RSQFF_Stowed, MODELDEF in their pk3s), spawned by name; without it, nothing.
	const WHIP_CLASS = "RSQWP_WhipWeapon";
	static bool WhipLoaded() { Name n = 'RSQWP_WhipWeapon'; class<Weapon> c = n; return c != null; }
	static bool FlareLoaded() { Name n = 'RSQFF_Held'; class<Weapon> c = n; return c != null; }
	static bool IsWhip(Weapon w) { return w && (RSQTR_Kinds.Of(w) & RSQTR_Kinds.WHIP) != 0; }
	static bool WhipHolsterOn(PlayerInfo p) { return Flag("rsqtr_whip_holster", p, true) && WhipLoaded(); }
	static bool FlareHolsterOn(PlayerInfo p)
	{
		if (!Flag("rsqtr_flare_holster", p, true) || !FlareLoaded()) return false;
		let c = RSQTR_CvKeep.Find("rsqff_on");
		return !c || c.GetBool();
	}
	// a whip that stays out of the gun holsters: the holster is on for its owner
	static bool HomeWhip(Weapon w) { return IsWhip(w) && w.Owner && w.Owner.player && WhipHolsterOn(w.Owner.player); }
	static Weapon WhipOf(PlayerPawn pmo)
	{
		String n = WHIP_CLASS;
		class<Weapon> c = n;
		return (c && pmo) ? Weapon(pmo.FindInventory(c)) : null;
	}
	// the hand the whip belongs to: the hand holding it, else RSQ Whip's Whip In (0 main, 1 off)
	static int WhipHand(PlayerPawn pmo)
	{
		let w = WhipOf(pmo);
		let p = pmo.player;
		if (w && p.ReadyWeapon == w) return 0;
		if (w && p.OffhandWeapon == w) return 1;
		let cv = RSQTR_CvKeep.Get("rsqwp_whip_hand", p);
		return (cv && cv.GetInt() == 1) ? 1 : 0;
	}
	static bool WhipInHand(PlayerPawn pmo)
	{
		let w = WhipOf(pmo);
		let p = pmo.player;
		return w && (p.ReadyWeapon == w || p.OffhandWeapon == w || p.PendingWeapon == w);
	}
	// RSQ FnF, asked by name: the flare in that player's off hand (0 none, 1 unlit, 2 lit; -1 no answer) and the flares
	// carried (its pocket's count, the same flares this holster holds)
	static int FlareAsk(String what, PlayerPawn pmo)
	{
		let it = RSQTR_Lookup.Find("RSQFF_Service");
		Service s;
		while (s = it.Next()) return s.GetInt(what, "", pmo.PlayerNumber(), 0, pmo);
		return -1;
	}

	// ---- THE AMMO POUCH (owner 2026-11-03 20:46) ---------------------------------------------------------------------------
	// Live with Ammo Pouch on (rsqtr_pouch) and Brutal Doom 22 VR loaded (its RSQ_Hands, by name: the pouch is for its hand
	// reloads). Published as RSQTR_RigService "pouch.at": 1 the hand is in the pouch, 0 it is not, -1 no pouch (off, no BD22
	// VR, the rig off or out of VR) -- then BD22 VR keeps its own rule. Pressing in it does nothing of the rig's own.
	static bool PouchOn(PlayerInfo p) { return Flag("rsqtr_pouch", p, true) && RSQAV_Own.Pouch(); }
	transient bool rigLive;          // the rig ran this tic (on, alive, in VR): hover is meaningful
	int PouchAt(PlayerPawn pmo, int h)
	{
		if (!pmo || !rigLive || !PouchOn(pmo.player)) return -1;
		return hoverR[h & 1] == RSQTR_Region.POUCH ? 1 : 0;
	}

	// ---- THE GRENADE SPOT FOR AN UNDER-BARREL LAUNCHER (owner 2026-11-17: "we grab grenade, alt fire cycle to the one we
	// want ... and we load it into the launcher") ------------------------------------------------------------------------------
	// Published as RSQTR_RigService "nade.at": 1 the hand is at the grenade spot, 0 it is not, -1 no grenade spot (off, no
	// hand grenade, the rig off or out of VR). BD22 VR Reloaded's Rifle and Machinegun take a grenade of the player's kind
	// from here while their launcher is open for loading; while it is (its RSM_LauncherService "ubl.loading", by name), the
	// off hand's press here is the launcher's and the spot does not hand out the hand grenade (Press). Since 2026-12-14
	// 17:22 the spot is the main hand's alone: the off hand is at it (and this answers 1 for it) only while that launcher
	// is open for loading (WorldTick).
	int NadeAt(PlayerPawn pmo, int h)
	{
		if (!pmo || !rigLive || !RegionLive(pmo, RSQTR_Region.GRENADES)) return -1;
		return hoverR[h & 1] == RSQTR_Region.GRENADES ? 1 : 0;
	}
	static bool LauncherLoading(PlayerPawn pmo, int h)
	{
		let it = RSQTR_Lookup.Find("RSM_LauncherService");
		Service s;
		while (s = it.Next()) return s.GetInt("ubl.loading", "", h, 0, pmo) == 1;
		return false;
	}

	// The weapon an empty hand holds: a slot-1 weapon you own, the fist rather than
	// the chainsaw (the higher SelectionOrder: Doom picks the chainsaw first).
	// rsqtr_empty names one explicitly.
	static Weapon EmptyHand(PlayerPawn pmo)
	{
		String want = "";
		let cv = RSQTR_CvKeep.Get("rsqtr_empty", pmo.player);
		if (cv) want = cv.GetString();
		if (want == "") want = RSQAV_Own.BareHand(0);      // the pack's own answer (own.zs)
		if (want != "")
		{
			class<Weapon> wc = want;
			if (wc) { let w = Weapon(pmo.FindInventory(wc)); if (w) return w; }
		}
		Weapon best = null;
		// NO SLOT-1 FIST IS NOT NO EMPTY HAND (2026-12-15, owner 03:35: "why can't i holster anything"; found on the rig with
		// brutal22test6 + BD22 VR Reloaded 3.0.6.1): that load order leaves the main hand no slot-1 weapon at all. Brutal
		// Doom's KEYCONF sets slot 1 itself, so RSQ Melee's glove (RSQ_Glove, SlotNumber 1, in no KEYCONF slot since 11-11)
		// is not found in it, and the kit has no Melee_Attacks. This answered null, Holster then had nothing to put in the
		// hand, the gun stayed there and two tics later the holster let go of it: a holster press did nothing unless the
		// holster already held another gun to swap. So when no slot-1 weapon is found, a fist known by what it is answers:
		// Brutal Doom's or Doom's own fists first, then RSQ Melee's main-hand glove.
		Weapon fist = null, glove = null;
		for (let it = pmo.Inv; it; it = it.Inv)
		{
			let w = Weapon(it);
			// CHEATNOTWEAPON is allowed here: Brutal Doom's own fists (Melee_Attacks, slot 1,
			// SelectionOrder 3700) are one; otherwise the axe or the DSweap won.
			if (!w || w.bOffhandWeapon || IsSaber(w) || IsSeriesTool(w)) continue;   // the saber is not an empty hand
			bool found; int slot, idx;
			[found, slot, idx] = pmo.player.weapons.LocateWeapon(w.GetClass());
			if (!found || slot != 1)
			{
				String wn = w.GetClassName();
				wn = wn.MakeLower();
				if (wn == "rsq_glove") glove = w;
				else if (w is "Fist" || wn == "melee_attacks") fist = w;
				continue;
			}
			if (!best || w.SelectionOrder > best.SelectionOrder) best = w;
		}
		if (best) return best;
		return fist ? fist : glove;
	}

	// ---- input: the grips ----------------------------------------------------------
	// QuestZDoom sends the off-hand grip as KEY_PAD_RTHUMB (443), or KEY_PAD_DPAD_UP
	// (436) while the main grip is held as a shift; the main grip is a key of its own
	// (KEY_PAD_LTRIGGER, 446) only when vr_secondary_button_mappings is off. Both lists
	// are cvars, so another layout is a menu change, not a code change.
	override bool InputProcess(InputEvent e)
	{
		if (e.Type != InputEvent.Type_KeyDown && e.Type != InputEvent.Type_KeyUp) return false;
		let me = players[consoleplayer];
		Refresh("rsqtr_keys_main", "446", me, keysMain, keysMainFrom);
		Refresh("rsqtr_keys_off", "443 436", me, keysOff, keysOffFrom);
		bool down = e.Type == InputEvent.Type_KeyDown;
		for (int h = 0; h < 2; h++)
		{
			bool mine = h == 0 ? keysMain.Find(e.KeyScan) < keysMain.Size() : keysOff.Find(e.KeyScan) < keysOff.Size();
			if (!mine) continue;
			if (keyState[h] == down) continue;
			keyState[h] = down;
			EventHandler.SendNetworkEvent("rsqtr_grip", h, down ? 1 : 0);
		}
		// THE TURN STICK (owner 2026-12-16 13:51: "WHY DOES THE RIG NOT FOLLOW MY HEAD WHEN I SMOOTH TURN"). QuestZDoom adds the
		// stick's smooth turn to the headset's yaw before any script sees it, so the body could only guess a turn from head
		// and controllers turning together, and missed. But the turn stick also sends Axis3Plus / Axis3Minus as keys
		// (VrInputDefault.cpp, survey 21_INPUT 9.2): while one is held, the body turns with the view (body.zs Update).
		if (e.KeyScan == InputEvent.Key_JoyAxis1Plus + 4 || e.KeyScan == InputEvent.Key_JoyAxis1Plus + 5)
		{
			int dir = !down ? 0 : (e.KeyScan == InputEvent.Key_JoyAxis1Plus + 4 ? 1 : -1);
			if (dir != stickSent) { stickSent = dir; EventHandler.SendNetworkEvent("rsqtr_turnstick", dir); }
		}
		return false;   // never eaten: the grip keeps everything else it does
	}
	ui int stickSent;

	private ui void Refresh(Name cvn, String def, PlayerInfo me, out Array<int> keys, out String from)
	{
		let cv = RSQTR_CvKeep.Get(cvn, me);
		String s = cv ? cv.GetString() : def;
		if (s == from) return;
		from = s;
		keys.Clear();
		Array<String> w;
		s.Split(w, " ", TOK_SKIPEMPTY);
		for (int i = 0; i < w.Size(); i++) keys.Push(w[i].ToInt());
	}

	// ---- actions (every machine) -----------------------------------------------------
	override void NetworkProcess(ConsoleEvent e)
	{
		if (Outranked()) return;
		int n = e.Player;
		if (n < 0 || n >= MAXPLAYERS || !playeringame[n]) return;
		let pmo = players[n].mo;
		// the turn stick held (InputProcess): the body turns with the view while it is (body.zs Update)
		if (e.Name == "rsqtr_turnstick")
		{
			if (n == consoleplayer) { if (!body) body = new("RSQTR_Body"); body.StickTurn(e.Args[0]); }
			return;
		}
		// HOW TO PLAY'S SHOW ME / SHOW ON MY BODY (ghost.zs Ask): the menu asked by name (hooks.zs "ghost.demo" / "mirror.show")
		// and sent the event it was told; the ghost and the lit rings are the console player's own machine's
		if (e.Name.IndexOf("rsqtr_ghostdemo:") == 0 || e.Name.IndexOf("rsqtr_mirrorshow:") == 0 || e.Name == "rsqtr_mirrorhide")
		{
			if (n == consoleplayer) { if (!ghost) ghost = new("RSQTR_Ghost"); ghost.Ask(e.Name); }
			return;
		}
		if (e.Name == "rsqtr_grip")
		{
			int h = e.Args[0];
			if (h == 0 || h == 1) gripDown[n * 2 + h] = e.Args[1] != 0;
			return;
		}
		if (e.Name == "rsqtr_calib")
		{
			// The headset's own height above the room floor. Measured on the machine
			// that owns the headset and stored in that player's own setting.
			if (n == consoleplayer && pmo)
			{
				double eye = pmo.HmdPosition.y;
				if (eye > 0.8 && eye < 2.3)
				{
					RSQTR_CvKeep.Find("rsqtr_eye_m").SetFloat(eye);     // this machine's own setting (GetCVar with a player is that player's copy)
					// 2026-12-12: also where the shoulder holster now sits above the floor, so the anchor (rsqtr_anchor) can be
					// checked in the headset. Your Eyes and Measured Height hang from this eye (+ vr_height_adjust); Game
					// View, or the crouch button off, from the view (RSQTR_Body.UpdateStand).
					double k = clamp(eye / REF_EYE, 0.7, 1.3);
					let cb = RSQTR_CvKeep.Find("vr_crouch_use_button"), ha = RSQTR_CvKeep.Find("vr_height_adjust");
					bool fromEyes = Num("rsqtr_anchor", players[n], 1) >= 1 && (!cb || cb.GetBool());
					double anc = fromEyes ? eye + (ha ? ha.GetFloat() : 0) : (pmo.player.viewz - RSQTR_Body.RoomFloor(pmo)) * RSQTR_Body.Ps() / RSQTR_Body.Upm();
					double su = Num("rsqtr_r4_u", players[n], RSQTR_Region.DU[4]);
					if (su < STRETCH_FROM) su = STRETCH_FROM + (su - STRETCH_FROM) * clamp(Num("rsqtr_rig_stretch", players[n], 1.0), 0.8, 1.2);
					double sh = anc + su * k + RSQTR_Body.RigU(pmo);
					pmo.A_Print(String.Format("Tactical Rig: eye height %.2f m (rig scaled %.0f%%, shoulders %.2f m up)", eye, 100 * k, sh), 0);
				}
				else pmo.A_Print("Tactical Rig: stand up straight and try again (no headset height read)", 0);
			}
			return;
		}
		if (e.Name == "rsqtr_prof_save" || e.Name == "rsqtr_prof_load")
		{
			if (n == consoleplayer) Profile(pmo, e.Args[0], e.Name == "rsqtr_prof_save");
			return;
		}
		// "Recenter Torso" (KEYCONF rsqtr_recenter, 11-03 18:56): the body is this machine's own, so only its player's
		if (e.Name == "rsqtr_recenter")
		{
			if (n == consoleplayer && pmo) DoRecenter(pmo, true);      // (the body itself starts over on the same event: RSQ Avatar's signs.zs)
			return;
		}
		if (!pmo || pmo.health <= 0) return;
		if (e.Name == "rsqtr_whip") { WhipApply(pmo, e.Args[0] & 1, e.Args[1] != 0); return; }
		if (e.Name == "rsqtr_holster_off") { String gw = RSQTR_Ghost.Snap(self, n); bool gg = OffHoldsGun(pmo); HolsterOff(pmo, e.Args[0]); RSQTR_Ghost.ByHand(self, pmo, gw, gg, 1); return; }   // (ghost.zs: the holster tip ends)
		// RSQ Wheel's holster web (11-07): the gun's name rides in the event's name
		if (e.Name.Left(13) == "rsqtr_assign:") { WebAssign(pmo, e.Name.Mid(13), e.Args[0]); return; }
		if (e.Name.Left(15) == "rsqtr_unassign:") { WebUnassign(pmo, e.Name.Mid(15), e.Args[0] == 1); return; }
		if (e.Name == "rsqtr_draw_off") { DrawOff(pmo, e.Args[0]); return; }
		if (e.Name == "rsqtr_holster") { String gw = RSQTR_Ghost.Snap(self, n); bool gg = HoldsGun(pmo); Holster(pmo, e.Args[0]); RSQTR_Ghost.ByHand(self, pmo, gw, gg, 0); }
		else if (e.Name == "rsqtr_draw") Draw(pmo, e.Args[0], e.Args[1]);
		else if (e.Name == "rsqtr_nade") Nade(pmo);     // (the main hand's grip or Use: the grenade comes to the MAIN hand; the off hand is never at the spot since 12-14 17:22, WorldTick)
		else if (e.Name == "rsqtr_watchmove") WatchMoveApply(pmo, e.Args[0] & 1);
	}

	// HOLSTER PROFILES (the owner, 10-27: "save up to four holster profiles"). Every place's
	// position and size, written into one of this machine's own settings (rsqtr_profile1..4) or
	// read back from it. Format: "f,l,u,rad|..." by place index (a retired index is left empty).
	// Profiles saved before 10-27 carry a fifth field, the old slot list: ignored. Index 8 is the keyring
	// (11-01); a profile saved before it has that field empty, and loading it puts the keyring at its default.
	private void Profile(Actor who, int k, bool save)
	{
		if (k < 1 || k > 4) return;
		let pc = RSQTR_CvKeep.Find(String.Format("rsqtr_profile%d", k));
		if (!pc) return;
		if (save)
		{
			String txt = "";
			for (int r = 0; r < RSQTR_Region.N; r++)
			{
				if (r) txt = txt .. "|";
				if (RSQTR_Region.Retired(r)) continue;
				txt = txt .. String.Format("%.3f,%.3f,%.3f,%.3f",
					RSQTR_CvKeep.Find(String.Format("rsqtr_r%d_f", r)).GetFloat(), RSQTR_CvKeep.Find(String.Format("rsqtr_r%d_l", r)).GetFloat(),
					RSQTR_CvKeep.Find(String.Format("rsqtr_r%d_u", r)).GetFloat(), RSQTR_CvKeep.Find(String.Format("rsqtr_r%d_rad", r)).GetFloat());
			}
			pc.SetString(txt);
			RSQTR_CvKeep.Find("rsqtr_profile_active").SetInt(k); { let me = Get(); if (me) me.cOk = false; }
			if (who) who.A_Print(String.Format("Tactical Rig: holsters saved to %s", ProfileName(k)), 0);
			return;
		}
		String all = pc.GetString();
		if (all == "") { if (who) who.A_Print(String.Format("Tactical Rig: %s is empty -- save to it first", ProfileName(k)), 0); return; }
		Array<String> places;
		all.Split(places, "|");
		for (int r = 0; r < RSQTR_Region.N; r++)
		{
			if (RSQTR_Region.Retired(r)) continue;
			Array<String> f;
			if (r < places.Size()) places[r].Split(f, ",");
			if (f.Size() < 4)
			{
				// a profile from before the keyring was a place: the keyring goes back to its default
				if (r == RSQTR_Region.KEYRING)
				{
					static const String KR[] = { "f", "l", "u", "rad" };
					for (int j = 0; j < 4; j++) RSQTR_CvKeep.Find(String.Format("rsqtr_r%d_%s", r, KR[j])).ResetToDefault();
				}
				continue;
			}
			// a profile saved with the grenade spot at the buckle (its default until 2026-12-14) or at the hip pouch (its default
			// from 07:12 to 17:22 that day): the new default, beside the ammo pouch (settings version 16). One placed by hand
			// keeps its numbers
			if (r == RSQTR_Region.GRENADES && (RSQTR_Region.NadeRetiredPlace(f[0].ToDouble(), f[1].ToDouble(), f[2].ToDouble()) || f[1].ToDouble() > -0.05))   // 2026-12-15: a profile's spot off the main hand's side too (settings version 18)
			{
				static const String NR[] = { "f", "l", "u" };
				for (int j = 0; j < 3; j++) RSQTR_CvKeep.Find(String.Format("rsqtr_r%d_%s", r, NR[j])).ResetToDefault();
				RSQTR_CvKeep.Find(String.Format("rsqtr_r%d_rad", r)).SetFloat(f[3].ToDouble());
				continue;
			}
			RSQTR_CvKeep.Find(String.Format("rsqtr_r%d_f", r)).SetFloat(f[0].ToDouble());
			RSQTR_CvKeep.Find(String.Format("rsqtr_r%d_l", r)).SetFloat(f[1].ToDouble());
			RSQTR_CvKeep.Find(String.Format("rsqtr_r%d_u", r)).SetFloat(f[2].ToDouble());
			RSQTR_CvKeep.Find(String.Format("rsqtr_r%d_rad", r)).SetFloat(f[3].ToDouble());
		}
		RSQTR_CvKeep.Find("rsqtr_profile_active").SetInt(k); { let me = Get(); if (me) me.cOk = false; }
		if (who) who.A_Print(String.Format("Tactical Rig: holsters loaded from %s", ProfileName(k)), 0);
	}

	static String ProfileName(int k)
	{
		static const String NM[] = { "Standing A (blue)", "Standing B (orange)", "Seated A (purple)", "Seated B (yellow)" };
		return NM[clamp(k, 1, 4) - 1];
	}

	// THE SIMPLE RIG (the owner, 10-27: "it's impossible to keep track what is where, everything
	// moves around"). Six gun holsters -- both hips, both sides of the chest, both shoulders -- and the two
	// saber spots.
	// A gun holster holds exactly what you put in it: any gun, one at a time, never chosen for
	// you. Grip a holster with a gun in your hand and the gun goes in if the holster is its own, or empty and unassigned
	// (it becomes its own); a gun with a home put at another holster goes home and that holster's gun comes out;
	// anything else is refused (ASSIGNMENT, Holster). Grip a full holster with your hand empty and you draw it; an
	// empty holster with an empty hand does nothing.
	static bool IsGunRegion(int r) { return r == 0 || r == 1 || r == 4 || r == 5 || r == 6 || r == 7; }
	static bool LockOn(PlayerInfo p) { return true; }   // assignment is always on (the option row is removed, 11-07)
	// the gun holster cls is assigned to, or -1
	int LockedTo(int n, String cls)
	{
		if (n < 0 || n >= MAXPLAYERS || cls == "" || !playeringame[n] || !LockOn(players[n])) return -1;
		for (int r = 0; r < RSQTR_Region.N; r++) if (lockCls[n * RSQTR_Region.N + r] ~== cls) return r;
		return -1;
	}
	// May gun cls (unassigned) go into gun holster r by hand? Only an unassigned, empty one (owner 07:44-07:46).
	// THINGS WITH THEIR OWN HOME NEVER TAKE A GUN HOLSTER (owner 2026-11-09 12:15: "flare, grenade, cigarette, flashlight,
	// whip, saber, shieldsaw should not be assigned a holster, they have their own"): RSQ FnF's flashlight and held flare
	// (RSQFF_*), RSQ Grenade's grenade (RSQGN_* / RSQ_Grenade*), the cigarette and Zippo (RSQTR_CigWeapon / ZippoWeapon),
	// RSQ Whip's whip, the saber (UBQS_Saber*), RSQ ShieldSaw (SSQ_*). By name, so any of them may be missing. Never assigned
	// (Assign, WebAssign); put by hand into a gun holster, refused (MayEnter) -- except the whip and the saber, which keep
	// their "put anywhere, it goes home" rule, handled before this. (2026-11-27, owner: the ShieldSaw's saw can be mounted on
	// the off shoulder, sawMount above: its own flag, handled in WebAssign before this, never a gun's assignment.)
	static bool OwnHome(String cls)
	{
		if (Fists(cls)) return true;
		String n = cls.MakeLower();
		return n.IndexOf("rsqff_") == 0 || n.IndexOf("rsqgn_") == 0 || n.IndexOf("rsq_grenade") == 0
			|| n == "rsqtr_cigweapon" || n == "rsqtr_zippoweapon" || n == "rsqwp_whipweapon"
			|| n.IndexOf("ubqs_saber") == 0 || n.IndexOf("ssq_") == 0 || Dedicated(cls);
	}
	// BARE FISTS ARE NO GUN (rig attack, 2026-12-24): a weapon set can have a fist for each hand (Vanilla Doom VR's VDVR_FistTwin, filed as VDVR_Fist), and the
	// off hand's was taken for a gun: gripped at an empty holster it was put in, and the holster was the fist's from then on.
	static bool Fists(String cls)
	{
		if (cls == "") return false;
		class<Actor> f = Actor.GetReplacement("Fist");
		String fn = "Fist";
		if (cls ~== fn) return true;
		if (f) fn = f.GetClassName();
		return cls ~== fn;
	}
	// NEVER IN A GUN HOLSTER (owner 2026-12-14 13:22: "let's not have the saber or whip or shieldsaw capable of being assigned
	// via wheel / rig, the latter two have their own dedicated holsters and the former has a dedicated button"): RSQ Saber's
	// sabers (UBQS_SaberBase, both blades), RSQ Whip's whip (RSQWP_WhipWeapon) and RSQ ShieldSaw's saw (SSQ_ShieldSaw), and
	// anything built on them, by the class tree (names looked up at run time: any of the mods may be missing). Never put in,
	// assigned, kept or restored in one of the six gun holsters (a saved loadout that holds one drops it, ShieldTick /
	// RestoreLoadout). Their own holsters (the saber spots, the whip holster) are untouched.
	static bool Dedicated(String cls)
	{
		if (cls == "") return false;
		class<Actor> c = cls;
		if (!c) return false;
		String sn = "UBQS_SaberBase", wn = "RSQWP_WhipWeapon", hn = "SSQ_ShieldSaw";
		class<Actor> sb = sn, wb = wn, hb = hn;
		return (sb && c is sb) || (wb && c is wb) || (hb && c is hb);
	}
	// TAKING A HOLSTER OVER (owner 2026-11-27: "unassigning weapons has to be a smoother process"; the way the body-holster
	// VR shooters do it -- any gun into any empty slot, the slot is where you put it): a gun with no holster of its own put
	// into an EMPTY holster that another gun owns takes it over. That gun is in a hand or no longer carried (an owned gun
	// in no hand goes back into its own holster, ReconcileTick), so nothing is pushed out; it just loses the holster, and
	// the ring flashes the assignment. Until now this was refused (the red flash and the owner's picture), and the only
	// ways out were the Wheel's Clear node or a held empty hand.
	bool MayTakeOver(PlayerPawn pmo, String cls, int r)
	{
		if (!IsGunRegion(r) || cls == "" || OwnHome(cls) || r == RSQTR_Hooks.ShieldHolster(pmo)) return false;
		int n = pmo.PlayerNumber();
		String x = lockCls[n * RSQTR_Region.N + r];
		return x != "" && !(x ~== cls) && Content(pmo, r) == "" && LockedTo(n, cls) < 0;
	}
	bool MayEnter(PlayerPawn pmo, String cls, int r)
	{
		if (OwnHome(cls)) return false;
		int k = pmo.PlayerNumber() * RSQTR_Region.N + r;
		if (lockCls[k] != "" && !(lockCls[k] ~== cls)) return false;
		String c = Content(pmo, r);
		return c == "" || c ~== cls;
	}
	// cls is assigned to gun holster r (and to no other). A holster that was unassigned shows it (RULES SHOWN, 11-08: the
	// ring flashes and the gun's picture appears above it, on this machine only).
	void Assign(int n, String cls, int r, bool show = true)
	{
		if (n < 0 || n >= MAXPLAYERS || cls == "" || !IsGunRegion(r) || OwnHome(cls)) return;
		if (show && lockCls[n * RSQTR_Region.N + r] == "" && players[n].mo) ShowRule(players[n].mo, r, RULE_ASSIGN, cls);
		for (int j = 0; j < RSQTR_Region.N; j++) if (lockCls[n * RSQTR_Region.N + j] ~== cls) lockCls[n * RSQTR_Region.N + j] = "";
		lockCls[n * RSQTR_Region.N + r] = cls;
	}
	// a press at a holster the gun may not enter: nothing happens but the refusal (RefuseFeel: the double pulse and Doom's
	// use-fail sound), and (RULES SHOWN, 11-08) the ring flashes red with the picture of the gun that owns the holster --
	// or the ShieldSaw's, on its shoulder -- above it. All on this machine only.
	private void Refused(PlayerPawn pmo, int h, String cls, int r)
	{
		RefuseFeel(pmo, h);
		String owner = r == RSQTR_Hooks.ShieldHolster(pmo) ? "SSQ_ShieldSaw" : lockCls[pmo.PlayerNumber() * RSQTR_Region.N + r];
		if (owner == "") owner = Content(pmo, r);
		ShowRule(pmo, r, RULE_REFUSE, owner);
		if (FlagC("rsqtr_messages", pmo.player, false))
			Console.Printf("T_ASSIGN t%d: %s may not go into %s (assigned to %s, holding %s)", level.maptime, cls, RSQTR_Region.NAMES[r],
				lockCls[pmo.PlayerNumber() * RSQTR_Region.N + r], Content(pmo, r));
	}
	// ---- SOUND AND BUZZ VOCABULARY (owner 2026-11-08) ---------------------------------------------------------------
	// One feel per thing that happens at a holster, the same everywhere: a hand ENTERING a ring one short light pulse; a
	// STORE one pulse; a DRAW one pulse; a REFUSED press (nothing happens: an assigned holster, an empty one, the other
	// hand's spot, no grenades left, a lit flare) the ONLY double pulse (RSQTR_Buzzer.Refuse), with Doom's own use-fail
	// sound ("*usefail"). All on the pressing machine only. (The watch move, cigarette, recenter and Move Holsters by Hand
	// keep their own buzzes.)
	const ENTER_AMP = 0.18;
	const ENTER_TICS = 3;
	void StoreDrawFeel(PlayerPawn pmo, int h, bool draw)
	{
		if (draw) RSQTR_Buzzer.Start(pmo, h, 0.65, 6);
		else RSQTR_Buzzer.Start(pmo, h, 0.55, 5);
	}
	void RefuseFeel(PlayerPawn pmo, int h)
	{
		if (!pmo || pmo.player != players[consoleplayer]) return;
		RSQTR_Buzzer.Refuse(pmo, h);
		pmo.A_StartSound("*usefail", CHAN_AUTO, CHANF_LOCAL, 0.8);
		if (FlagC("rsqtr_messages", pmo.player, false)) Console.Printf("T_REFUSE t%d hand %d: double pulse and *usefail", level.maptime, h);
	}
	// The gun the hand holds would be refused at gun holster r (Holster / HolsterOff's own tests, run where the press is
	// made): its class, or "" when it may go in.
	String WouldRefuse(PlayerPawn pmo, int h, int r)
	{
		let p = pmo.player;
		String cls;
		if (h == 0)
		{
			if (!p.ReadyWeapon) return "";
			cls = HeldAs(pmo, p.ReadyWeapon);
			String single = SingleOf(pmo, cls);       // Brutal Doom's two-gun weapon goes in as one gun (Holster)
			if (single != "" && single != cls) { class<Weapon> sc = single; if (sc) cls = single; }
		}
		else
		{
			if (!p.OffhandWeapon) return "";
			cls = MainOf(p.OffhandWeapon.GetClassName());
		}
		if (r == RSQTR_Hooks.ShieldHolster(pmo)) return cls;
		if (LockedTo(pmo.PlayerNumber(), cls) < 0 && !MayEnter(pmo, cls, r) && !SwapGun(pmo, cls, r, h) && !MayTakeOver(pmo, cls, r)) return cls;
		return "";
	}

	// ---- A GUN IN THE HAND AT ANOTHER GUN'S HOLSTER (owner 2026-11-12: "with a weapon in hand, trying to go for a gun in
	// holster, i seem to be refused ... when i really want the gun in hand to return home (to holster or to wheel) and swap
	// for the gun in the holster i am trying to get at"). Until then an unassigned gun at a holster that is another gun's
	// was refused (MayEnter). Now the holster's gun comes to the hand that reached, and the gun that hand held goes by the
	// player's choice, Swap at Another Gun's Holster (rsqtr_swap; to be revisited in Big Pass 5: Options):
	//   0 Into the Wheel (default): it leaves the hand and stays carried (the Wheel); a gun with its own holster goes home
	//     to it, as before (LockedHome, the HOME streak).
	//   1 Takes That Holster: a straight swap -- it goes into the holster you reached, which becomes its own; the gun that
	//     was there is now unassigned (put it anywhere free and that holster becomes its own).
	// The deliberate refusals stay: a lit flare, the ShieldSaw's shoulder, the saber's rules (all tested before this in
	// Press); and a holster with nothing to hand out refuses as before (SOFT REFUSAL, below).
	// (2026-12-24, rig attack: without RSQ Wheel there is no wheel for it to go into, and the gun was on no holster and in no hand, to be found by its number alone.
	// Then it is always the straight swap.)
	static int SwapMode(PlayerInfo p) { return WheelLoaded() ? clamp(Opt("rsqtr_swap", p, 0), 0, 1) : 1; }
	static bool WheelLoaded() { String n = /*keep*/"wr_Rig"; class<Object> c = n; return c != null; }
	// THE GUN'S OWN HOLSTER GIVES IT BACK (owner 2026-11-12, the axe: "i can't get one out of my holster"). An EMPTY gun
	// holster that is gun X's, while X is carried but in neither hand and in no holster (the Wheel: drawn out of the
	// holster into one hand, then that hand's copy thrown or put away elsewhere), hands X out as if it were in it. For hand
	// h: the off hand takes X's off-hand version when you carry one (BD22 VR's RSQ_Off_<gun>, filed as X by MainOf), the
	// main hand X itself; either version when only one is carried (BD22 VR turns it into the right one in that hand, so a
	// single axe stays a single axe). Not while either hand holds X or its copy, or one is on its way to a hand (one gun,
	// one place; Dual is its own key). except: a class the asking hand holds (the gun about to be swapped out).
	// THE AXE ONLY (owner 2026-11-12 20:4x: "why are we forgetting guns? this was an axe problem"). Every other gun's empty
	// holster is as it was before 11-12: nothing comes out (2026-11-27, owner: "Remove the hold": holding there no longer frees it).
	// THE AXE'S HOLSTER REFILLS (owner 2026-11-12 20:42-20:5x, BD22 VR Reloaded 2.0.4r: axes are a count of up to 10, shared
	// by both hands, and owning any is owning both hands' versions): while you have axes, the axe's holster always has one
	// for a hand that holds none -- throw the one you drew and another takes its place -- the off hand gets the off-hand
	// axe, the main hand the axe; at 0 axes the holster is unassigned (AxeTick).
	static bool HandsBack(String x) { return x ~== "BrutalAxe"; }     // BD22 VR's axe (RSQ_Off_BrutalAxe files as it, MainOf)
	Weapon HomeGun(PlayerPawn pmo, int r, int h, String except = "")
	{
		if (!pmo || !IsGunRegion(r) || r == RSQTR_Hooks.ShieldHolster(pmo) || Content(pmo, r) != "") return null;
		int n = pmo.PlayerNumber();
		String x = lockCls[n * RSQTR_Region.N + r];
		if (x == "" || !HandsBack(x) || (except != "" && x ~== except)) return null;
		let p = pmo.player;
		if (AxePool(pmo) >= 0)
		{
			// the axe pool: either hand; not into a hand that holds an axe already. 2.0.4s (BD22 VR Reloaded; owner 11-12
			// 21:36, "why do i have 0 axes but still an axe in hand?"): the count is the axes you have, the ones in your hands
			// included, so the holster has one only while an axe is left that the other hand is not holding
			Weapon held = h == 1 ? p.OffhandWeapon : p.ReadyWeapon;
			Weapon oth = h == 1 ? p.ReadyWeapon : p.OffhandWeapon;
			int spare = AxePool(pmo) - ((oth && MainOf(HeldAs(pmo, oth)) ~== x) ? 1 : 0);
			if (spare <= 0 || (held && MainOf(HeldAs(pmo, held)) ~== x)) return null;
			Name axn = h == 1 ? 'RSQ_Off_BrutalAxe' : 'BrutalAxe';
			class<Weapon> axc = axn;
			let axw = axc ? Weapon(pmo.FindInventory(axc)) : null;
			if (axw && h == 0 && axw.GetClass() != axc) axw = null;
			return axw;
		}
		if (p.ReadyWeapon && MainOf(HeldAs(pmo, p.ReadyWeapon)) ~== x) return null;
		if (p.OffhandWeapon && MainOf(p.OffhandWeapon.GetClassName()) ~== x) return null;
		if (p.PendingWeapon != WP_NOCHANGE && p.PendingWeapon && MainOf(p.PendingWeapon.GetClassName()) ~== x) return null;
		if (offNext[n] != "" && MainOf(offNext[n]) ~== x) return null;
		for (int k = 0; k < RSQTR_Region.N; k++) if (k != r && IsGunRegion(k) && Content(pmo, k) ~== x) return null;
		class<Weapon> xc = x;
		Weapon mainW = xc ? Weapon(pmo.FindInventory(xc)) : null;
		Weapon copyW = null;
		for (let it = pmo.Inv; it; it = it.Inv)
		{
			let w = Weapon(it);
			if (!w || w.GetClass() == xc) continue;
			String wn = w.GetClassName();
			if (MainOf(wn) ~== x) { copyW = w; break; }
		}
		if (h == 1) return copyW ? copyW : mainW;
		return mainW ? mainW : copyW;
	}
	// The gun a swap at gun holster r hands out to hand h (holding gun cls): the gun in r, else r's own gun from the Wheel
	// (HomeGun); null when there is none, or it is cls itself.
	Weapon SwapGun(PlayerPawn pmo, String cls, int r, int h)
	{
		if (!IsGunRegion(r) || r == RSQTR_Hooks.ShieldHolster(pmo)) return null;
		String c = Content(pmo, r);
		if (c != "")
		{
			if (c ~== cls) return null;
			return GunFor(pmo, c);
		}
		return HomeGun(pmo, r, h, cls);
	}
	// BD22 VR Reloaded 2.0.4r's axe count (its ammo, RSVR_Axes, by name), or -1 without it (an older BD22 VR)
	static int AxePool(Actor pmo)
	{
		Name pn = 'RSVR_Axes';
		class<Inventory> pc = pn;
		return pc ? pmo.CountInv(pc) : -1;
	}
	// AT 0 AXES THE AXE'S HOLSTER IS UNASSIGNED (owner 2026-11-12): once, as the last axe goes; assign it again in the Wheel
	// or put an axe into a holster and it is the axe's again. Every machine (play), from WorldTick.
	private transient bool hadAxes[MAXPLAYERS];
	private void AxeTick()
	{
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n] || !players[n].mo) continue;
			let pmo = players[n].mo;
			int c = AxePool(pmo);
			if (c < 0) return;
			bool has = c > 0;
			if (hadAxes[n] && !has)
			{
				for (int k = 0; k < RSQTR_Region.N; k++)
				{
					if (!HandsBack(lockCls[n * RSQTR_Region.N + k])) continue;
					if (FlagC("rsqtr_messages", players[n], false))
						Console.Printf("T_AXE t%d: no axes left: %s is unassigned (it was the axe's)", level.maptime, RSQTR_Region.NAMES[k]);
					if (n == consoleplayer && IsGunRegion(k)) ShowRule(pmo, k, RULE_FREE, lockCls[n * RSQTR_Region.N + k]);
					lockCls[n * RSQTR_Region.N + k] = "";
					lastPut[n * RSQTR_Region.N + k] = "";
					lastPair[n * RSQTR_Region.N + k] = false;
				}
			}
			hadAxes[n] = has;
		}
	}

	// SOFT REFUSAL (owner 2026-11-12): an empty hand at the AXE's empty holster, no axe carried (thrown, out in the world):
	// nothing comes out -- no draw is faked -- and the refusal says whose holster it is (the ring red, the axe's picture
	// over it, the double pulse). Every other empty holster (a gun's, or a free one): the refusal alone, as before 11-12
	// (owner 20:4x: the hand-back and this were for the axe only). (2026-11-27, owner: "Remove the hold": holding an
	// empty hand there no longer frees it; the Wheel's Clear and putting another gun in are the ways.)
	void EmptyRefused(PlayerPawn pmo, int h, int r)
	{
		RefuseFeel(pmo, h);
		String x = IsGunRegion(r) ? lockCls[pmo.PlayerNumber() * RSQTR_Region.N + r] : "";
		if (!HandsBack(x)) x = "";
		if (x != "") ShowRule(pmo, r, RULE_REFUSE, x);
		if (FlagC("rsqtr_messages", pmo.player, false))
		{
			if (x != "")
			{
				class<Weapon> xc = x;
				bool carried = xc && pmo.FindInventory(xc);
				for (let it = pmo.Inv; it && !carried; it = it.Inv)
				{
					if (!Weapon(it)) continue;
					String wn = it.GetClassName();
					if (MainOf(wn) ~== x) carried = true;
				}
				Console.Printf("T_EMPTY t%d hand %d: %s is %s's, and %s is %s: refused, nothing drawn", level.maptime, h, RSQTR_Region.NAMES[r], x, x,
					carried ? "carried but in a hand or on its way" : "not carried (out in the world)");
			}
			String em = String.Format("%s: empty", RSQTR_Region.NAMES[r]);
			if (!Toast(pmo, "info", em)) pmo.A_Print(em, 0);
		}
	}

	// ---- RULES SHOWN AS THEY HAPPEN (owner 2026-11-08; all on this machine only, about a second, fading) ---------------
	//   ASSIGN: an unassigned gun holster becomes a gun's (Assign): the ring flashes bright (the "hand inside" colour) and
	//     the gun's own pickup picture appears just above it.
	//   REFUSE: a gun refused at a holster (Refused): the ring flashes red and the picture of the gun that owns the holster
	//     (or the ShieldSaw's, on its shoulder) appears above it.
	//   FREE: a holster freed (the axes run out): the ring flashes white and the former owner's picture
	//     appears and fades. (2026-11-27, owner: "Remove the hold": no longer by a hand held there.)
	//   HOME: a gun sent home to its own holster from another (LockedHome): a streak of light runs from the hand to the home
	//     holster (StreakTick, particles, STREAK_TICS).
	// The ring flash follows Holster Rings (none while it is Never); the picture always shows.
	const RULE_ASSIGN = 1;
	const RULE_REFUSE = 2;
	const RULE_FREE = 3;
	const RULE_TICS = 35;          // the whole show, tics (1 s)
	const RULE_HOLD = 8;           // tics at full strength before it fades
	private transient int ruleTic[RSQTR_Region.N];       // level.maptime + 1 when it started, 0 none
	private transient int ruleKind[RSQTR_Region.N];
	private transient String ruleCls[RSQTR_Region.N];
	transient RSQTR_RulePic rulePic[RSQTR_Region.N];
	void ShowRule(PlayerPawn pmo, int r, int kind, String cls)
	{
		if (!pmo || pmo.player != players[consoleplayer] || r < 0 || r >= RSQTR_Region.N) return;
		ruleTic[r] = level.maptime + 1; ruleKind[r] = kind; ruleCls[r] = cls;
		if (FlagC("rsqtr_messages", pmo.player, false))
			Console.Printf("T_RULE t%d %s at %s, picture %s", level.maptime, kind == RULE_ASSIGN ? "assign (bright)" : kind == RULE_REFUSE ? "refuse (red)" : "free (white)",
				RSQTR_Region.NAMES[r], cls == "" ? "(none)" : cls);
	}
	// how strong the show at r is now: 1 at the start, fading to 0 over RULE_TICS (0 none)
	double RuleFade(int r)
	{
		if (ruleTic[r] <= 0) return 0;
		int age = level.maptime + 1 - ruleTic[r];
		if (age < 0 || age >= RULE_TICS) { ruleTic[r] = 0; return 0; }
		return age < RULE_HOLD ? 1.0 : 1.0 - double(age - RULE_HOLD) / (RULE_TICS - RULE_HOLD);
	}
	// THE PICTURE (owner 11-08, "the gun picture is not readable"): ABOVE the ring's centre, on a card the rig turns to your
	// EYES every tic (the headset's place, not the body's yaw: a sprite's billboard turned to the view's yaw stood ~70 degrees
	// off), fullbright, RULE_PIC_W ring radii wide. Both it and its glow are models (RSQTR_RulePic, RSQTR_RulePicGlow;
	// MODELDEF): a voxel pack never swaps them, and the rig, not the engine, faces them.
	// THE GLOW (owner 11-08, mockup option A: "no card, no hard edges"): a soft light in the flash's own colour (bright,
	// red, white) hugging the gun's OWN outline, so a dark gun reads over a dark floor. Built here from the gun's own sprite,
	// so it fits any gun a mod adds: GLOW_DIRS copies of the picture on each of the GLOW_PX rings, each drawn behind it as a
	// solid fill of the flash colour (AddStencil: the sprite's shape, its colour replaced, added to the scene), shifted in the
	// card's plane by the ring's radius in sprite pixels and faint (GLOW_A), so together they read as a halo that is
	// brightest at the outline and fades outward (CSS drop-shadow 3 + 8 + 14 px in the mockup).
	const RULE_PIC_W = 3.0;        // the picture's width, in ring radii (the owner: 2-3x)
	const RULE_ROLL_SIGN = 1;      // the model roll's sense against the turn about the face (rig frames 11-08)
	const GLOW_DIRS = 8;           // copies on each ring
	const GLOW_RINGS = 3;
	static const double GLOW_PX[] = { 1.0, 2.4, 4.2 };      // each ring's shift, in the picture's own pixels
	static const double GLOW_A[] = { 0.30, 0.14, 0.06 };    // each copy's strength on that ring, at full show
	const GLOW_N = GLOW_DIRS * GLOW_RINGS;
	const GLOW_BACK = 0.04;        // metres the glow sits behind the picture, at least
	const GLOW_FADE = 6;           // tics into the picture's fade the glow is gone
	transient Array<RSQTR_RulePicGlow> ruleGlow;           // [r * GLOW_N + k]
	private transient bool ruleUp[RSQTR_Region.N];     // a picture or glow may be up at r (ClearRulePic has work)
	void ClearRulePic(int r)
	{
		ruleUp[r] = false;
		if (rulePic[r]) { rulePic[r].Destroy(); rulePic[r] = null; }
		if (ruleGlow.Size() < RSQTR_Region.N * GLOW_N) return;
		for (int k = 0; k < GLOW_N; k++)
			if (ruleGlow[r * GLOW_N + k]) { ruleGlow[r * GLOW_N + k].Destroy(); ruleGlow[r * GLOW_N + k] = null; }
	}
	// the flash's colour as the ring shows it (the skins of its MODELDEF frame: rtwireht, rtwirerd, rtwirewh)
	static int RuleColour(int kind)
	{
		if (kind == RULE_REFUSE) return 0xFF463C;
		if (kind == RULE_FREE) return 0xFFFFFF;
		return 0x6EFF78;
	}
	private void DrawRulePic(PlayerPawn pmo, int r, Vector3 at, double rad, double f)
	{
		if (f <= 0 || ruleCls[r] == "") { if (ruleUp[r]) ClearRulePic(r); return; }
		TextureID tx; double pm;
		[tx, pm] = RSQTR_RulePic.PicOf(ruleCls[r]);
		if (!tx.IsValid()) { ClearRulePic(r); return; }
		ruleUp[r] = true;
		bool fresh = !rulePic[r];
		if (fresh) rulePic[r] = RSQTR_RulePic(Actor.Spawn("RSQTR_RulePic", at));
		let q = rulePic[r];
		if (!q) { ClearRulePic(r); return; }
		q.Wear(tx, ruleCls[r]);
		if (ruleGlow.Size() < RSQTR_Region.N * GLOW_N) ruleGlow.Resize(RSQTR_Region.N * GLOW_N);
		double u = RSQTR_Body.Upm(), ps = RSQTR_Body.Ps();
		double wm = RULE_PIC_W * rad;                          // metres across
		double hm = wm * q.picH / max(1.0, q.picW);            // metres tall (the sprite's own proportions)
		// the eyes: the headset's height when the engine gives it (the hands are placed from it), else the view height
		Vector3 eye = (pmo.pos.xy, pmo.HmdPosition.y > 0.3 ? RSQTR_Body.RoomFloor(pmo) + RSQTR_Body.EyeUnits(pmo, pmo.HmdPosition.y) : pmo.player.viewz);
		// ABOVE THE RING'S CENTRE AS YOU SEE IT: along the head's own up (the top of your view), its foot clear of the ring's
		// top (swollen by the flash). Straight up in the world is not above it in your view: looking down at a hip from over
		// the body, a point straight over the hip sits out beside it (rig frames 11-08).
		double ha = pmo.angle, hp = pmo.pitch;
		Vector3 hu = (sin(hp) * cos(ha), sin(hp) * sin(ha), cos(hp));     // the head's up, room metres
		double lift = rad * 1.3 + 0.015 + hm * 0.5;                         // metres from the ring's centre to the picture's
		Vector3 c = at + (hu.x * lift * u, hu.y * lift * u, hu.z * lift * u / ps);
		Vector3 d = eye - c;
		double yaw = atan2(d.y, d.x);
		double pit = -atan2(d.z * ps, max(0.001, d.xy.Length()));   // looking up at the eyes: a negative pitch
		Vector3 dir = (cos(pit) * cos(yaw), cos(pit) * sin(yaw), -sin(pit) / ps);
		RSQTR_Carry.Put(q, c + dir * 0.4);                      // the picture just in front of its glow
		// UPRIGHT AS YOU SEE IT: turned about its face so its top is toward the top of your view (the head's own up, from its
		// yaw and pitch), not the world's up -- looking down at a hip the world's up leaned the picture on its side
		Vector3 n = (cos(pit) * cos(yaw), cos(pit) * sin(yaw), -sin(pit));
		Vector3 u0 = (sin(pit) * cos(yaw), sin(pit) * sin(yaw), cos(pit));
		Vector3 up = hu - n * (hu dot n);
		double rl = 0;
		if (up.Length() > 0.01) { up = up.Unit(); rl = RULE_ROLL_SIGN * atan2((u0 cross up) dot n, u0 dot up); }
		else up = u0;
		Vector3 side = up cross n;                             // the card's sideways (the rings are symmetric: its sense does not matter)
		q.angle = yaw; q.pitch = pit; q.roll = rl;
		if (fresh) q.ClearInterpolation();                     // a new one is not drawn sliding in from the ring
		q.Scale = (wm * u, hm * u);
		double al = clamp(f, 0.0, 1.0);
		q.Alpha = al;
		q.bINVISIBLE = false;
		// the glow: the same picture, shifted round each ring in the card's plane. BEHIND the picture by GLOW_BACK (and more
		// than its widest shift): the engine draws the translucent cards far to near with no depth between them, and a glow
		// copy sorted nearer than the picture washed the gun itself in the colour (rig frames 11-08). Grown by the distance it
		// was pushed back, so from the eyes it lies exactly round the gun.
		int col = RuleColour(ruleKind[r]);
		double pxm = wm / max(1.0, q.picW);                    // metres per sprite pixel
		double back = max(GLOW_BACK, 3.0 * GLOW_PX[GLOW_RINGS - 1] * pxm);
		double dm = max(0.05, (d.x, d.y, d.z * ps).Length() / u);   // metres from the eyes to the picture
		double gk = (dm + back) / dm;
		Vector3 gc = c - dir * (back * u);
		// it lasts the hold and is gone GLOW_FADE tics into the picture's fade: the copies overlap UNDER the gun, and while
		// the picture fades they showed through it at their summed strength, a gun washed in the colour (rig frames 11-08,
		// fading with the picture or with its cube)
		double ga = clamp(1.0 - (1.0 - al) * (RULE_TICS - RULE_HOLD) / GLOW_FADE, 0.0, 1.0);
		ga *= ga;
		for (int i = 0; i < GLOW_RINGS; i++)
		{
			for (int j = 0; j < GLOW_DIRS; j++)
			{
				int k = r * GLOW_N + i * GLOW_DIRS + j;
				let g = ruleGlow[k];
				bool gnew = !g;
				if (gnew) { g = RSQTR_RulePicGlow(Actor.Spawn("RSQTR_RulePicGlow", c)); ruleGlow[k] = g; }
				if (!g) continue;
				g.Wear(tx, ruleCls[r]);
				double t = 360.0 * (j + 0.5 * (i & 1)) / GLOW_DIRS;     // every other ring turned half a step: rounder
				Vector3 o = (side * cos(t) + up * sin(t)) * (GLOW_PX[i] * pxm * gk);
				RSQTR_Carry.Put(g, gc + (o.x * u, o.y * u, o.z * u / ps));
				g.angle = yaw; g.pitch = pit; g.roll = rl;
				g.Scale = q.Scale * gk;
				if (gnew) g.ClearInterpolation();                    // a new one is not drawn sliding in from its spawn spot
				g.SetShade(col);
				g.Alpha = ga * GLOW_A[i];
				g.bINVISIBLE = false;
			}
		}
	}

	// THE STREAK HOME: from where the hand was to the home holster (followed as the body moves), STREAK_TICS long, a bright
	// head of particles with a short fading tail.
	const STREAK_TICS = 14;        // 0.4 s
	private transient int streakTic, streakTo;
	private transient Vector3 streakFrom, streakLast;
	void StartStreak(PlayerPawn pmo, int h, int home)
	{
		if (!pmo || pmo.player != players[consoleplayer] || home < 0) return;
		streakTic = level.maptime + 1;
		streakTo = home;
		streakFrom = RSQTR_Body.Hand(pmo, h & 1);
		streakLast = streakFrom;
		if (FlagC("rsqtr_messages", pmo.player, false))
			Console.Printf("T_STREAK t%d from the %s hand (%.0f %.0f %.0f) to %s", level.maptime, h ? "off" : "main", streakFrom.x, streakFrom.y, streakFrom.z, RSQTR_Region.NAMES[home]);
	}
	private void StreakTick(PlayerPawn pmo)
	{
		if (streakTic <= 0) return;
		int age = level.maptime + 1 - streakTic;
		if (age < 0 || age > STREAK_TICS) { streakTic = 0; return; }
		Vector3 to = RegionAt(pmo, streakTo);
		Vector3 head = streakFrom + (to - streakFrom) * (double(age) / STREAK_TICS);
		FSpawnParticleParams pp;
		pp.color1 = 0xFFFFF0B0;
		pp.style = STYLE_Add;
		pp.flags = SPF_FULLBRIGHT;
		pp.lifetime = 9;
		pp.size = 2.5;
		pp.sizestep = -0.15;
		pp.startalpha = 1.0;
		pp.fadestep = -1;
		pp.vel = (0, 0, 0);
		pp.accel = (0, 0, 0);
		for (int k = 0; k < 5; k++)
		{
			pp.pos = streakLast + (head - streakLast) * (k / 4.0);
			level.SpawnParticle(pp);
		}
		streakLast = head;
		if (age == STREAK_TICS && FlagC("rsqtr_messages", pmo.player, false))
			Console.Printf("T_STREAK t%d arrived at %s (%.0f %.0f %.0f)", level.maptime, RSQTR_Region.NAMES[streakTo], to.x, to.y, to.z);
	}

	// THE HOLSTER WEB (RSQ Wheel, "rsqtr_assign:<gun>", Args[0] the holster): the gun is assigned to holster r. A gun r held
	// or was assigned to loses its assignment and leaves the holster (it stays in your inventory). A gun in neither hand
	// goes into r at once (out of any other holster). A GUN IN A HAND STAYS IN THAT HAND (owner 2026-11-22: "if we have a
	// weapon in hand but then assign to a holster via wheel, it removes itself from our hand, which isn't helpful"): only
	// the assignment is recorded, r is left empty for it, and it goes there the next time you holster it (at r, or at any
	// other holster: LockedHome sends an assigned gun to its own).
	private void WebAssign(PlayerPawn pmo, String cls, int r)
	{
		if (!IsGunRegion(r) || cls == "") return;
		// THE SHIELDSAW IS MOUNTED, AND ONLY ON THE OFF SHOULDER (owner 2026-11-27: "SAW ... CAN BE ASSIGNED BUT ONLY TO
		// OFFHAND SHOULDER"; "when doing so, it takes the left shoulder slot"): any other holster refuses it. A gun that held
		// the shoulder loses it (ShieldTick, as before).
		// (2026-12-14, owner: the ShieldSaw takes no holster, and neither does a saber or the whip: Dedicated. Refused here
		// before anything else, by name, so nothing below can mount or assign one.)
		if (cls ~== "SSQ_ShieldSaw" || Dedicated(cls) || Dedicated(MainOf(cls)))
		{
			RefuseFeel(pmo, 0);
			if (FlagC("rsqtr_messages", pmo.player, false)) Console.Printf("T_ASSIGN t%d: web: %s refused, it has its own button or holster", level.maptime, cls);
			return;
		}
		cls = MainOf(cls);
		let w = GunFor(pmo, cls);
		if (!w || IsSaber(w) || RSQTR_Cig.IsProp(w) || HomeWhip(w) || w == EmptyHand(pmo)) return;
		if (OwnHome(cls))
		{
			if (FlagC("rsqtr_messages", pmo.player, false)) Console.Printf("T_ASSIGN t%d: web: %s refused, it has its own home", level.maptime, cls);
			RefuseFeel(pmo, 0);
			return;
		}
		let p = pmo.player;
		if (r == RSQTR_Hooks.ShieldHolster(pmo))
		{
			if (FlagC("rsqtr_messages", p, false)) Console.Printf("T_ASSIGN t%d: web: %s refused, %s is the ShieldSaw's", level.maptime, cls, RSQTR_Region.NAMES[r]);
			return;
		}
		int n = pmo.PlayerNumber();
		int base = n * RSQTR_Region.N;
		String was = lockCls[base + r];
		if (was != "" && !(was ~== cls)) lockCls[base + r] = "";
		if (lastPut[base + r] != "" && !(lastPut[base + r] ~== cls)) { lastPut[base + r] = ""; lastPair[base + r] = false; }
		for (int k = 0; k < RSQTR_Region.N; k++) if (k != r && lastPut[base + k] ~== cls) { lastPut[base + k] = ""; lastPair[base + k] = false; }
		Assign(n, cls, r, was == "");
		// in a hand (held, or on its way up): it stays there; only the assignment is new
		bool inMain = (p.ReadyWeapon && MainOf(HeldAs(pmo, p.ReadyWeapon)) ~== cls)
			|| (p.PendingWeapon && p.PendingWeapon != WP_NOCHANGE && MainOf(HeldAs(pmo, p.PendingWeapon)) ~== cls);
		bool inOff = p.OffhandWeapon && MainOf(p.OffhandWeapon.GetClassName()) ~== cls;
		if (!inMain && !inOff) { lastPut[base + r] = cls; lastPair[base + r] = false; }
		pmo.A_StartSound("rsqtr/holster", CHAN_AUTO, CHANF_LOCAL, 0.8);
		if (FlagC("rsqtr_messages", p, false))
			Console.Printf("T_ASSIGN t%d: web: %s assigned to %s%s%s", level.maptime, cls, RSQTR_Region.NAMES[r],
				(inMain || inOff) ? String.Format(", kept in the %s hand (it goes there when you holster it)", inMain ? "main" : "off") : " and holstered there",
				(was != "" && !(was ~== cls)) ? String.Format(" (%s loses it)", was) : "");
	}
	// THE SHIELDSAW'S SHOULDER IS NO GUN'S (owner 11-07 10:31, hooks.zs ShieldHolster; 2026-11-27: "when doing so, it takes
	// the left shoulder slot"): while the saw is mounted there, a gun assigned to or holstered in that holster loses it (it
	// stays in the inventory), as a gun whose holster is taken over.
	private void ShieldTick()
	{
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n] || !players[n].mo) continue;
			// an assignment saved before 11-09 for something with its own home (OwnHome) is dropped; and (2026-12-14) a saber,
			// the whip or the ShieldSaw kept in a gun holster by an older save (Dedicated) leaves it, quietly
			for (int j = 0; j < RSQTR_Region.N; j++)
			{
				int kj = n * RSQTR_Region.N + j;
				if (lockCls[kj] != "" && OwnHome(lockCls[kj])) lockCls[kj] = "";
				if (lastPut[kj] != "" && IsGunRegion(j) && (Dedicated(lastPut[kj]) || Fists(lastPut[kj]))) { lastPut[kj] = ""; lastPair[kj] = false; }
			}
			// (2026-12-21: what followed took the mounted ShieldSaw's shoulder from a gun; nothing has been mounted since 2026-12-14)
		}
	}
	// THE WEB'S CLEAR ("rsqtr_unassign:<gun>"): no holster is assigned to the gun, and it is in none (inventory only)
	private void WebUnassign(PlayerPawn pmo, String cls, bool byHand = false)
	{
		if (cls == "") return;
		// (owner 2026-11-27: Clear on the assignment screen un-mounts the ShieldSaw; the shoulder is the guns' again)
		if (cls ~== "SSQ_ShieldSaw")
		{
			sawMount[pmo.PlayerNumber()] = false;
			if (FlagC("rsqtr_messages", pmo.player, false)) Console.Printf("T_ASSIGN t%d: web: the ShieldSaw is no longer mounted", level.maptime);
			return;
		}
		int base = pmo.PlayerNumber() * RSQTR_Region.N;
		for (int k = 0; k < RSQTR_Region.N; k++)
		{
			if (lockCls[base + k] ~== cls) lockCls[base + k] = "";
			if (IsGunRegion(k) && lastPut[base + k] ~== cls) { lastPut[base + k] = ""; lastPair[base + k] = false; }
		}
		if (FlagC("rsqtr_messages", pmo.player, false)) Console.Printf("T_ASSIGN t%d: %s: %s cleared (no holster)", level.maptime, byHand ? "by hand" : "web", cls);
	}
	// A LOCKED GUN GOES HOME. The hand holding gun cls at gun holster r, cls locked to holster home (not r): cls goes into
	// home, and r's gun (if any) comes out to that hand as a draw. A gun someone put in home meanwhile goes into r, so no
	// holstered gun is lost. Returns the gun that comes out to the hand (or null).
	// (RULES SHOWN, 11-08: a streak of light runs from the hand to the home holster, on this machine only.)
	private Weapon LockedHome(PlayerPawn pmo, String cls, int r, int home, int h)
	{
		int n = pmo.PlayerNumber();
		StartStreak(pmo, h, home);
		int base = n * RSQTR_Region.N;
		String atR = Content(pmo, r);
		String atHome = lastPut[base + home];
		class<Weapon> ic = atR;
		Weapon outW = (atR != "" && !(atR ~== cls) && ic) ? GunFor(pmo, atR) : null;
		for (int k = 0; k < RSQTR_Region.N; k++) if (lastPut[base + k] ~== cls) { lastPut[base + k] = ""; lastPair[base + k] = false; }
		lastPut[base + home] = cls; lastPair[base + home] = false;
		lastPut[base + r] = (atHome != "" && !(atHome ~== cls)) ? atHome : "";
		lastPair[base + r] = false;
		if (FlagC("rsqtr_messages", pmo.player, false))
			Console.Printf("T_LOCK t%d: %s is locked to %s: it goes there, not to %s%s", level.maptime, cls, RSQTR_Region.NAMES[home], RSQTR_Region.NAMES[r],
				outW ? String.Format(" (%s comes out)", outW.GetClassName()) : "");
		return outW;
	}
	static bool IsSaberRegion(int r) { return r == RSQTR_Region.SABER_L || r == RSQTR_Region.SABER_R; }
	static bool IsGrenadeRegion(int r) { return r == RSQTR_Region.GRENADES; }
	// the colour of RSQ Grenade's kind in this player's hand (its "kind.colour", by name; -1 the frag or no RSQ Grenade)
	static int KindColour(PlayerPawn pmo) { return KindColourOf(pmo, (pmo && pmo.player) ? NadeWeapon() : ""); }
	// the same, NadeWeapon's answer given (wn)
	static int KindColourOf(PlayerPawn pmo, String wn)
	{
		if (!pmo || !pmo.player || wn != RSQ_GRENADE) return -1;
		let s = RSQTR_Lookup.Find("RSQGN_Service").Next();
		return s ? s.GetInt("kind.colour", "", pmo.PlayerNumber()) : -1;
	}

	// THE GRENADE SPOT. Grip it with the main hand (or Use; the off hand is never at it since 2026-12-14 17:22) and the weapon pack's own hand grenade comes to the MAIN hand -- with
	// Brutal Doom VR that is its VR grenade: the off hand pulls the pin, you throw it by hand. Grip it again with the
	// grenade in the hand and the gun you had comes back. The spot shows only when the pack has a hand grenade
	// (NadeWeapon: Brutal Doom's, else RSQ Grenade's) and rsqtr_grenades is on; its light is the grenade count (green 2+, yellow 1, red none).
	// 2026-11-01: without Brutal Doom's grenade, RSQ Grenade's own (RSQGN_Grenade, its ammo RSQGN_Ammo) when that pk3
	// is loaded, handed out the same way. Brutal Doom's comes first: with Brutal Doom VR loaded RSQ Grenade stands down.
	const GRENADE_WEAPON = "HandGrenades";
	const GRENADE_AMMO = "GrenadeAmmo";
	const RSQ_GRENADE = "RSQGN_Grenade";
	const RSQ_GRENADE_AMMO = "RSQGN_Ammo";
	String nadePrev[MAXPLAYERS];
	// The hand grenade the spot hands out ("" for none), and its ammo. Looked up from Strings at run time: a const
	// or quoted class name would be resolved at compile time and fail without that pk3 ("Unknown class name").
	// ANOTHER GAME'S GRENADE (2026-11-13, Selaco VR): a pack whose grenade is not Brutal Doom's or RSQ Grenade's answers
	// as a Service named RSQTR_NadeService (its class name contains that): GetString("nade.weapon") the weapon the spot
	// hands out, GetString("nade.ammo", "", 0, 0, pawn) what it counts for that player. Asked first; "" from it (or no
	// such service) leaves the rules below exactly as they were.
	static Service NadeService()
	{
		return RSQTR_Lookup.Find(/*keep*/"RSQTR_NadeService").Next();
	}
	static String NadeWeapon()
	{
		{
			let ns = NadeService();
			if (ns)
			{
				String sn = ns.GetString("nade.weapon");
				class<Weapon> sc = sn;
				if (sc) return sn;
			}
		}
		// BD22 VR's grenade standing down for RSQ Grenade's (BD22's rsg_rsq_nade, or RSQ Grenade's rsqgn_replace_bd, with
		// RSQ Grenade's handler there): the spot hands out RSQ Grenade's grenades
		{
			String rn = RSQ_GRENADE;
			class<Weapon> rc = rn;
			Name hn = 'RSQGN_Handler';
			class<StaticEventHandler> hc = hn;
			let c1 = RSQTR_CvKeep.Find("rsg_rsq_nade"), c2 = RSQTR_CvKeep.Find("rsqgn_replace_bd");
			bool yield = (c1 && c1.GetInt() != 0) || (c2 && c2.GetInt() != 0);
			if (rc && hc && yield && (RSQTR_CvKeep.Handler(hc) || StaticEventHandler.Find(hc))) return rn;
		}
		String wn = GRENADE_WEAPON;
		class<Weapon> wc = wn;
		if (wc) return wn;
		wn = RSQ_GRENADE;
		wc = wn;
		return wc ? wn : "";
	}
	static String NadeAmmo() { return NadeAmmoOf(NadeWeapon()); }
	// the ammo of grenade weapon wn (NadeWeapon's answer)
	static String NadeAmmoOf(String wn)
	{
		if (wn == GRENADE_WEAPON) return GRENADE_AMMO;
		if (wn == RSQ_GRENADE) return RSQ_GRENADE_AMMO;
		return "";
	}
	// THE PACK'S GRENADE, ASKED ONCE A RIG TIC (performance, 2026-11-27): the local loop (WorldTick, from the console
	// player's hover to the rings and the grenade on the belt) asked NadeWeapon six to nine times a tic -- a service
	// lookup, up to three class lookups, two cvars and two handler finds each -- through RegionLive, Grenades, KindColour,
	// DrawNade and the clutter signature. Inside that one WorldTick nothing it reads can change: its cvars are set from the
	// menu or the console between tics, the classes and handlers are the load order, and the events the loop sends act next
	// tic. So while nadeTicOn (set at the top of the local loop, cleared at its end) the first answer stands for the rest of
	// it; anywhere else NadeW asks NadeWeapon afresh, exactly as before.
	private transient bool nadeTicOn, nadeTicHave;
	private transient String nadeTicW;
	String NadeW()
	{
		if (!nadeTicOn) return NadeWeapon();
		if (!nadeTicHave) { nadeTicW = NadeWeapon(); nadeTicHave = true; }
		return nadeTicW;
	}
	// Grenades, its weapon asked through NadeW (the same count)
	int GrenadesNow(PlayerPawn pmo)
	{
		let ns = NadeService();
		if (ns && pmo)
		{
			String sa = ns.GetString("nade.ammo", "", 0, 0, pmo);
			class<Inventory> sac = sa;
			if (sac) return pmo.CountInv(sac);
		}
		String an = NadeAmmoOf(NadeW());
		class<Inventory> ac = an;
		return ac ? pmo.CountInv(ac) : 0;
	}
	static int Grenades(PlayerPawn pmo)
	{
		let ns = NadeService();
		if (ns && pmo)
		{
			String sa = ns.GetString("nade.ammo", "", 0, 0, pmo);
			class<Inventory> sac = sa;
			if (sac) return pmo.CountInv(sac);
		}
		String an = NadeAmmo();        // run-time, as above
		class<Inventory> ac = an;
		return ac ? pmo.CountInv(ac) : 0;
	}
	private void Nade(PlayerPawn pmo)
	{
		let p = pmo.player;
		int n = pmo.PlayerNumber();
		String wn = NadeWeapon();      // run-time, as above
		class<Weapon> wc = wn;
		if (!wc) return;
		let w = Weapon(pmo.FindInventory(wc));
		if (p.ReadyWeapon && p.ReadyWeapon is wc)
		{
			// back: the gun you had
			class<Weapon> pc = nadePrev[n];
			let back = pc ? Weapon(pmo.FindInventory(pc)) : null;
			if (!back) back = EmptyHand(pmo);
			if (back) p.PendingWeapon = back;
			pmo.A_StartSound("rsqtr/holster", CHAN_AUTO, CHANF_LOCAL, 0.7);
			return;
		}
		if (!w || Grenades(pmo) <= 0) return;
		if (p.PendingWeapon == w) return;      // already coming to the main hand
		w.bOffhandWeapon = false;              // (a flag a 12-14 off-hand grenade left in a save never sends this draw to the off hand)
		nadePrev[n] = p.ReadyWeapon ? p.ReadyWeapon.GetClassName() : 'None';
		if (nadePrev[n] == "None") nadePrev[n] = "";
		p.PendingWeapon = w;
		drawTic[n * 2] = level.maptime + 1;
		drawClass[n * 2] = w.GetClassName();
		pmo.A_StartSound("rsqtr/draw", CHAN_AUTO, CHANF_LOCAL, 0.8);	if (FlagC("rsqtr_messages", p, false)) Console.Printf("T_RIG grenade out t%d (had %s, %d grenades)", level.maptime, nadePrev[n], Grenades(pmo));
	}

	// GUN THROWING IS REMOVED (owner 2026-12-14: "Guns are never thrown"; throws work as Half-Life: Alyx, by a release, and a
	// gun is never one). The grip or Use (A) press outside every holster that threw the gun in that hand (Throw Guns,
	// rsqtr_throw; Throw With Use, rsqtr_throw_use; since 2026-10-31), the thrown gun's hit (Thrown Guns Hurt, Thrown Gun
	// Damage) and Gun Bonsai VR's Gun Toss and Boomerang Gun that acted on it went with it. That press now does what it
	// always did when no throw was read: nothing of the rig's (the gun's own grip, or the engine's Use).

	// The gun in gun holster r for player n: what was put there, while you still own it. A whip filed in a gun holster
	// before the whip holster existed (or while it was off) is not there while the whip holster is on: it is home.
	String Content(PlayerPawn pmo, int r)
	{
		Weapon g;
		String c;
		[c, g] = ContentGun(pmo, r);
		return c;
	}
	// Content and the gun it found (GunFor of it). Inside DrawMarkers (ctOn) each place is worked out once: nothing there
	// changes lastPut or the inventory.
	private transient bool ctOn;
	private transient PlayerPawn ctPmo;
	private transient bool ctOk[RSQTR_Region.N];
	private transient String ctCls[RSQTR_Region.N];
	private transient Weapon ctGun[RSQTR_Region.N];
	String, Weapon ContentGun(PlayerPawn pmo, int r)
	{
		if (!pmo || !IsGunRegion(r)) return "", null;
		if (ctOn && pmo == ctPmo)
		{
			if (!ctOk[r])
			{
				String c; Weapon g;
				[c, g] = ContentNow(pmo, r);
				ctCls[r] = c; ctGun[r] = g; ctOk[r] = true;
			}
			return ctCls[r], ctGun[r];
		}
		String c2; Weapon g2;
		[c2, g2] = ContentNow(pmo, r);
		return c2, g2;
	}
	String, Weapon ContentNow(PlayerPawn pmo, int r)
	{
		String c = lastPut[pmo.PlayerNumber() * RSQTR_Region.N + r];
		if (c == "") return "", null;
		if (Dedicated(c)) return "", null;     // a saber, the whip or the ShieldSaw is never in a gun holster (Dedicated)
		let g = GunFor(pmo, c);
		return g ? c : "", g;
	}

	// THE GUN A HOLSTER'S NAME STANDS FOR (bugfix 2026-11-27, owner's pick "Rig accepts the copy"): the weapon cls itself if
	// owned, else BD22 VR's off-hand version of it (RSQ_Off_<cls>: a DECORATE subclass, filed under cls by MainOf). BD22 VR
	// takes the main version away when a gun with no copy of its own passes through the off hand (dual.zs VersionFor), and
	// the holster -- filed under the main name -- then showed nothing and drew nothing while the Wheel still listed it.
	// Drawn into the main hand, BD22 turns the copy back into the gun.
	static Weapon GunFor(PlayerPawn pmo, String cls)
	{
		if (!pmo || cls == "") return null;
		class<Weapon> wc = cls;
		if (!wc) return null;
		let w = Weapon(pmo.FindInventory(wc));
		if (w) return w;
		for (let it = pmo.Inv; it; it = it.Inv)
		{
			let o = Weapon(it);
			if (o && o is wc && o.GetClass() != wc && MainOf(o.GetClassName()) ~== cls) return o;
		}
		return null;
	}
	// any version of gun cls in a hand, or on its way to one (the main hand's pending switch, the off hand's queued raise)
	bool InHandOrComing(PlayerPawn pmo, String cls)
	{
		let p = pmo.player;
		int n = pmo.PlayerNumber();
		if (p.ReadyWeapon && MainOf(HeldAs(pmo, p.ReadyWeapon)) ~== cls) return true;
		if (p.OffhandWeapon && MainOf(p.OffhandWeapon.GetClassName()) ~== cls) return true;
		if (p.PendingWeapon != WP_NOCHANGE && p.PendingWeapon && MainOf(HeldAs(pmo, p.PendingWeapon)) ~== cls) return true;
		if (offNext[n] != "" && MainOf(offNext[n]) ~== cls) return true;
		return false;
	}

	// ---- NO GUN IS LOST BETWEEN HOLSTER AND HAND (bugfix 2026-11-27, owner's pick "keep it filed until it arrives") --------
	// A press takes the gun off its holster the moment the switch is asked for; anything that interrupted that switch -- a
	// second holster press while the old gun was still lowering, a Wheel pick (it cancels every pending switch), next/prev
	// weapon, a main-hand press over a queued off-hand raise, the off-hand queue running out, a throw -- left the gun in no
	// hand and no holster, still assigned (the Wheel showed it), and its holster refused every draw. Two rules, every tic,
	// on every machine (they read only synced state, so netplay stays in step):
	//   HOME: an assigned gun you own, in neither hand, not coming to one and in no holster, goes back into its own holster
	//         (when that holster is empty) after HOME_TICS. A switch that never arrives puts the gun back where it was.
	//   IN HAND: a holster whose gun is settled in a hand (no switch pending for either hand) for SETTLE_TICS lets go of it:
	//         a Wheel pick of a holstered gun, or a holster switch cancelled with the gun still up, no longer leaves it filed
	//         (shown on the body and in the hand at once, drawn twice). When it leaves the hand, HOME puts it back.
	// Not the axe (its holster refills from the count: HomeGun, AxeTick), nothing with a home of its own, not the ShieldSaw's
	// shoulder, not while dead.
	const HOME_TICS = 10;
	const SETTLE_TICS = 3;
	int homeT[MAXPLAYERS * RSQTR_Region.N], settleT[MAXPLAYERS * RSQTR_Region.N];
	private void ReconcileTick()
	{
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n] || !players[n].mo) continue;
			let pmo = players[n].mo;
			let p = players[n];
			bool alive = pmo.health > 0;
			bool dbg = FlagC("rsqtr_messages", p, false);
			bool settled = p.PendingWeapon == WP_NOCHANGE && offNext[n] == "";
			int shield = RSQTR_Hooks.ShieldHolster(pmo);
			for (int r = 0; r < RSQTR_Region.N; r++)
			{
				int k = n * RSQTR_Region.N + r;
				if (!IsGunRegion(r) || r == shield || !alive) { homeT[k] = 0; settleT[k] = 0; continue; }
				String c = Content(pmo, r);
				// IN HAND
				if (c != "")
				{
					homeT[k] = 0;
					let g = GunFor(pmo, c);
					if (settled && g && (g == p.ReadyWeapon || g == p.OffhandWeapon))
					{
						if (++settleT[k] >= SETTLE_TICS)
						{
							settleT[k] = 0;
							lastPut[k] = ""; lastPair[k] = false;
							if (dbg) Console.Printf("T_RECONCILE t%d: %s is in the %s hand: %s lets go of it (still its holster)", level.maptime, c, g == p.ReadyWeapon ? "main" : "off", RSQTR_Region.NAMES[r]);
						}
					}
					else settleT[k] = 0;
					continue;
				}
				settleT[k] = 0;
				// HOME
				String x = lockCls[k];
				if (x == "" || HandsBack(x) || OwnHome(x) || !GunFor(pmo, x) || InHandOrComing(pmo, x)) { homeT[k] = 0; continue; }
				bool elsewhere = false;
				for (int j = 0; j < RSQTR_Region.N && !elsewhere; j++) if (j != r && Content(pmo, j) ~== x) elsewhere = true;
				if (elsewhere) { homeT[k] = 0; continue; }
				if (++homeT[k] >= HOME_TICS)
				{
					homeT[k] = 0;
					lastPut[k] = x; lastPair[k] = false;
					if (dbg) Console.Printf("T_RECONCILE t%d: %s was in no hand and no holster: back into its own %s", level.maptime, x, RSQTR_Region.NAMES[r]);
				}
			}
		}
	}

	// THE WHIP HOLSTER'S ACTION (every machine, from the network event): put the whip away from hand h, or draw it into h.
	private void WhipApply(PlayerPawn pmo, int h, bool draw)
	{
		let p = pmo.player;
		int n = pmo.PlayerNumber();
		let w = WhipOf(pmo);
		if (!w || !WhipHolsterOn(p)) return;
		bool dbg = FlagC("rsqtr_messages", p, false);
		if (!draw)
		{
			if (h == 0 && p.ReadyWeapon == w)
			{
				let empty = EmptyHand(pmo);
				if (empty && empty != w) p.PendingWeapon = empty;
			}
			else if (h == 1 && p.OffhandWeapon == w) EmptyOff(pmo);
			else return;
			pmo.A_StartSound("rsqtr/holster", CHAN_AUTO, CHANF_LOCAL, 0.8);
			if (dbg) Console.Printf("T_RIG whip holster t%d: the whip goes home from the %s hand", level.maptime, h ? "off" : "main");
			return;
		}
		if (p.ReadyWeapon == w || p.OffhandWeapon == w) return;
		if (h == 0) { w.bOffhandWeapon = false; p.PendingWeapon = w; }
		else { w.bOffhandWeapon = true; QueueOff(n, WHIP_CLASS); }
		drawTic[n * 2 + h] = level.maptime + 1;
		drawClass[n * 2 + h] = w.GetClassName();
		pmo.A_StartSound("rsqtr/draw", CHAN_AUTO, CHANF_LOCAL, 0.8);
		if (dbg) Console.Printf("T_RIG whip holster t%d: the whip drawn into the %s hand", level.maptime, h ? "off" : "main");
	}

	// A real gun in the main hand: not the empty hand (fists / BD22Q's hands), not a saber.
	// haveEmpty: the caller passes EmptyHand(pmo) as empty, worked out already this tic (WorldTick's hand loop: EmptyHand
	// walks the whole inventory; performance, 2026-11-27)
	static bool HoldsGun(PlayerPawn pmo, bool haveEmpty = false, Weapon empty = null)
	{
		let w = pmo.player.ReadyWeapon;
		if (!w || IsSaber(w) || RSQTR_Cig.IsProp(w)) return false;    // the cigarette is no gun (never thrown, never holstered)
		if (HomeWhip(w)) return false;                                 // the whip has its own holster
		if (!haveEmpty) empty = EmptyHand(pmo);
		return w != empty;
	}

	// A GUN IN THE OFF HAND, put there by the engine's own switchhand (the owner's "move weapon to
	// off hand" button): a weapon whose class is NOT an off-hand weapon by default. Off-hand-only
	// things -- Brutal Doom Quest's hands and its Dual copies, the saber's second hilt, the shield --
	// are not guns the rig moves (Dual is its own key).
	static bool IsMovedGun(Weapon w)
	{
		if (!w || IsSaber(w) || RSQTR_Cig.IsProp(w) || HomeWhip(w)) return false;
		// BD22 VR's off-hand version of a gun (2.0.3y: it passes between hands, BD22 turns it into the right version
		// in each hand) is a gun the rig moves, filed under its gun's name (MainOf)
		String cn = w.GetClassName();
		String mn = MainOf(cn);
		if (Fists(mn)) return false;
		if (!(mn ~== cn)) return true;
		let d = GetDefaultByType(w.GetClass());
		return d && !d.bOffhandWeapon;
	}

	// The main-hand gun a BD22 VR off-hand version belongs to, asked by name (RSQ_BD22OffhandService "main.of"): the class
	// itself for anything else, and without BD22 VR.
	static String MainOf(String cls)
	{
		String own = RSQAV_Own.MainOf(cls);      // the pack's own copies (own.zs)
		if (own != "") return own;
		let sv = RSQTR_Lookup.Find("RSQ_BD22OffhandService").Next();
		if (!sv || cls == "") return cls;
		String m = sv.GetString("main.of", cls);
		return m != "" ? m : cls;
	}

	static bool OffHoldsGun(PlayerPawn pmo) { return OffIsGun(pmo.player.OffhandWeapon); }
	// a moved gun in the off hand -- never the grenade (2026-12-14: in the off hand it is no gun to holster or throw away)
	static bool OffIsGun(Weapon w) { return IsMovedGun(w) && !OwnHome(w.GetClassName()); }

	// The off hand goes empty: Brutal Doom Quest's hands if it has them, else nothing.
	private void EmptyOff(PlayerPawn pmo)
	{
		let p = pmo.player;
		String en = OffEmptyName(pmo);
		if (en != "") { QueueOff(pmo.PlayerNumber(), en); return; }
		p.SetPsprite(PSP_OFFHANDWEAPON, null);
		p.OffhandWeapon = null;
	}

	// The OFF hand's gun onto holster r (a full one swaps: its gun comes to the off hand).
	// A GUN IS WHERE YOU PUT IT (2026-12-24, rig attack). A gun with a holster of its own, put into an empty one that is nobody's, flew home to its own: the next grab where it
	// had been put found nothing. Now it stays there, and that is its own from then on (as a gun with none, and one that takes a holster over: "any gun into any empty slot").
	// rsqtr_putwhere off: it flies home, as before. A holster that is another gun's, or full, is as it was.
	private int PutHere(PlayerPawn pmo, String cls, int r, int home)
	{
		int n = pmo.PlayerNumber();
		if (home < 0 || home == r || !IsGunRegion(r) || r == RSQTR_Hooks.ShieldHolster(pmo) || OwnHome(cls) || !Flag("rsqtr_putwhere", pmo.player, true)) return home;
		if (lockCls[n * RSQTR_Region.N + r] != "" || Content(pmo, r) != "") return home;
		Assign(n, cls, r);
		return r;
	}
	private void HolsterOff(PlayerPawn pmo, int r)
	{
		if (!IsGunRegion(r)) return;
		let p = pmo.player;
		let w = p.OffhandWeapon;
		if (!OffIsGun(w)) return;      // (never the grenade, 2026-12-14)
		int n = pmo.PlayerNumber();
		String cls = MainOf(w.GetClassName());     // BD22 VR's off-hand version goes in under its gun's name
		if (r == RSQTR_Hooks.ShieldHolster(pmo)) { Refused(pmo, 1, cls, r); return; }   // the ShieldSaw's shoulder
		int lockHome = PutHere(pmo, cls, r, LockedTo(n, cls));
		// A GUN IN THE HAND AT ANOTHER GUN'S HOLSTER (owner 11-12, SwapMode; Holster's rule, for the off hand)
		Weapon swapW = SwapGun(pmo, cls, r, 1);
		bool takes = swapW && SwapMode(p) == 1 && !OwnHome(cls) && lockHome != r;
		bool toWheel = swapW && !takes && lockHome < 0 && !MayEnter(pmo, cls, r);
		bool takeOver = !takes && !toWheel && lockHome < 0 && !MayEnter(pmo, cls, r) && MayTakeOver(pmo, cls, r);   // (2026-11-27)
		if (!takes && !toWheel && !takeOver && lockHome < 0 && !MayEnter(pmo, cls, r)) { Refused(pmo, 1, cls, r); return; }
		if (takeOver)
		{
			if (FlagC("rsqtr_messages", p, false)) Console.Printf("T_TAKEOVER t%d off hand: %s takes over %s from %s", level.maptime, cls, RSQTR_Region.NAMES[r], lockCls[n * RSQTR_Region.N + r]);
			ShowRule(pmo, r, RULE_ASSIGN, cls);
		}
		String offCn0 = w.GetClassName();
		bool dual0 = !(cls ~== offCn0) && p.ReadyWeapon && MainOf(HeldAs(pmo, p.ReadyWeapon)) ~== cls;
		if (takes)
		{
			String was = lockCls[n * RSQTR_Region.N + r];
			ShowRule(pmo, r, RULE_ASSIGN, cls);
			Assign(n, cls, r, false);
			lockHome = r;
			if (FlagC("rsqtr_messages", p, false))
				Console.Printf("T_SWAP t%d off hand, Takes That Holster: %s goes into %s (now %s's; it was %s's), %s comes to the %s hand",
					level.maptime, cls, RSQTR_Region.NAMES[r], cls, was == "" ? "nobody" : was, swapW.GetClassName(), dual0 ? "main (both copies went in)" : "off");
		}
		if (toWheel)
		{
			// INTO THE WHEEL: the off hand's gun stays carried, out of every holster; the gun comes to the off hand -- or, when
			// the off hand held the off-hand copy of the main hand's gun (BD22 VR dual), both copies leave and the gun comes to
			// the MAIN hand, the off hand to its fist (the dual rule of 11-04, below)
			if (Content(pmo, r) != "") { lastPut[n * RSQTR_Region.N + r] = ""; lastPair[n * RSQTR_Region.N + r] = false; }
			if (dual0)
			{
				EmptyOff(pmo);
				if (IsMovedGun(swapW)) swapW.bOffhandWeapon = false;
				p.PendingWeapon = swapW;
				drawTic[n * 2] = level.maptime + 1;
				drawClass[n * 2] = swapW.GetClassName();
			}
			else
			{
				swapW.bOffhandWeapon = true;
				QueueOff(n, swapW.GetClassName());
				drawTic[n * 2 + 1] = level.maptime + 1;
				drawClass[n * 2 + 1] = swapW.GetClassName();
			}
			pmo.A_StartSound("rsqtr/draw", CHAN_AUTO, CHANF_LOCAL, 0.8);
			pmo.A_StartSound("rsqtr/holster", CHAN_AUTO, CHANF_LOCAL, 0.8);
			if (FlagC("rsqtr_messages", p, false))
				Console.Printf("T_SWAP t%d off hand, Into the Wheel: %s leaves the hand (carried, no holster), %s comes out of %s to the %s hand; %s",
					level.maptime, offCn0, swapW.GetClassName(), RSQTR_Region.NAMES[r], dual0 ? "main (dual copy: both leave)" : "off", HolsterList(pmo));
			return;
		}
		// BD22 VR DUAL WIELD AND ASSIGNED HOLSTERS (owner 11-04-11:06, design/PARKED.md): the off hand holds assigned gun G's
		// off-hand copy (RSQ_Off_<gun>, filed as G by MainOf) while the main hand holds G itself. Put away, the copy takes G
		// with it: G goes home to its own holster, and
		//   A. at G's own holster (or an empty one: an assigned gun only enters its own): both hands go to their fists;
		//   B. at a holster assigned to another gun X with X in it: the off hand goes to its fist and the MAIN hand takes X.
		// Without BD22 VR there is no off-hand copy (MainOf answers the class itself) and this never fires.
		// AN UNASSIGNED G (owner 11-07 11:3x, design/PARKED.md "Dual edge cases"): its copy at a free unassigned holster
		// (MayEnter passed above): that holster becomes G's, G goes in, both hands go to their fists (as A).
		String offCn = w.GetClassName();
		bool dualCopy = !(cls ~== offCn) && p.ReadyWeapon && MainOf(HeldAs(pmo, p.ReadyWeapon)) ~== cls;
		bool fresh = false;
		if (dualCopy && lockHome < 0) { Assign(n, cls, r); lockHome = r; fresh = true; }
		bool dual = lockHome >= 0 && dualCopy;
		if (dual)
		{
			String before = DualHands(pmo);
			Weapon outW = null;
			if (lockHome != r) { outW = LockedHome(pmo, cls, r, lockHome, 1); if (!outW && swapW) outW = swapW; }
			else
			{
				if (takes) outW = swapW;     // Takes That Holster: the gun that was there (or its own, from the Wheel) to the main hand
				for (int k = 0; k < RSQTR_Region.N; k++)
					if (k != r && lastPut[n * RSQTR_Region.N + k] ~== cls) { lastPut[n * RSQTR_Region.N + k] = ""; lastPair[n * RSQTR_Region.N + k] = false; }
				lastPut[n * RSQTR_Region.N + r] = cls;
				lastPair[n * RSQTR_Region.N + r] = false;
			}
			EmptyOff(pmo);
			if (outW && outW != p.ReadyWeapon)
			{
				outW.bOffhandWeapon = false;
				p.PendingWeapon = outW;
				drawTic[n * 2] = level.maptime + 1;
				drawClass[n * 2] = outW.GetClassName();
				pmo.A_StartSound("rsqtr/draw", CHAN_AUTO, CHANF_LOCAL, 0.8);
			}
			else
			{
				let empty = EmptyHand(pmo);
				if (empty && empty != p.ReadyWeapon) p.PendingWeapon = empty;
			}
			pmo.A_StartSound("rsqtr/holster", CHAN_AUTO, CHANF_LOCAL, 0.8);
			if (FlagC("rsqtr_messages", p, false))
				Console.Printf("T_DUAL t%d: off-hand %s at %s: %s home to %s%s; hands before %s; main -> %s, off -> %s; %s",
					level.maptime, w.GetClassName(), RSQTR_Region.NAMES[r], cls, RSQTR_Region.NAMES[lockHome],
					fresh ? " (was unassigned: assigned there now)" : "", before,
					p.PendingWeapon != WP_NOCHANGE && p.PendingWeapon ? p.PendingWeapon.GetClassName() : 'unchanged',
					offNext[n] != "" ? offNext[n] : "(nothing)", HolsterList(pmo));
			return;
		}
		if (lockHome >= 0 && lockHome != r)
		{
			let outW = LockedHome(pmo, cls, r, lockHome, 1);
			if (!outW && swapW) outW = swapW;      // the holster's own gun from the Wheel (HomeGun)
			if (outW && outW != p.ReadyWeapon) { outW.bOffhandWeapon = true; QueueOff(n, outW.GetClassName()); }
			else EmptyOff(pmo);
			pmo.A_StartSound("rsqtr/holster", CHAN_AUTO, CHANF_LOCAL, 0.8);
			return;
		}
		String was = Content(pmo, r);
		for (int k = 0; k < RSQTR_Region.N; k++)
			if (k != r && lastPut[n * RSQTR_Region.N + k] == cls) lastPut[n * RSQTR_Region.N + k] = "";
		lastPut[n * RSQTR_Region.N + r] = cls;
		lastPair[n * RSQTR_Region.N + r] = false;
		Assign(n, cls, r);
		class<Weapon> ic = was;
		let incoming = (was != "" && was != cls && ic) ? GunFor(pmo, was) : null;
		if (!incoming && takes && swapW != w) incoming = swapW;      // Takes That Holster: its own gun from the Wheel
		if (incoming && incoming != p.ReadyWeapon)
		{
			incoming.bOffhandWeapon = true;
			QueueOff(n, incoming.GetClassName());
		}
		else EmptyOff(pmo);
		pmo.A_StartSound("rsqtr/holster", CHAN_AUTO, CHANF_LOCAL, 0.8);
	}

	// for the T_DUAL log line: "main / off"
	static String DualHands(PlayerPawn pmo)
	{
		let p = pmo.player;
		return String.Format("%s / %s", p.ReadyWeapon ? p.ReadyWeapon.GetClassName() : 'none', p.OffhandWeapon ? p.OffhandWeapon.GetClassName() : 'none');
	}
	// for the T_DUAL / T_HANDS log lines: every gun holster's gun and its assignment, "Name=gun(assigned) ..."
	String HolsterList(PlayerPawn pmo)
	{
		String s = "";
		int base = pmo.PlayerNumber() * RSQTR_Region.N;
		for (int r = 0; r < RSQTR_Region.N; r++)
		{
			if (!IsGunRegion(r)) continue;
			String c = Content(pmo, r);
			s = s .. String.Format("[%s=%s a:%s] ", RSQTR_Region.NAMES[r], c == "" ? "-" : c, lockCls[base + r] == "" ? "-" : lockCls[base + r]);
		}
		return s;
	}

	// Holster r's gun into the OFF hand.
	private void DrawOff(PlayerPawn pmo, int r)
	{
		let p = pmo.player;
		String c = Content(pmo, r);
		Weapon w = null;
		if (c == "")
		{
			// THE GUN'S OWN HOLSTER GIVES IT BACK (HomeGun): its gun from the Wheel
			w = HomeGun(pmo, r, 1);
			if (!w) return;
			c = w.GetClassName();
			if (FlagC("rsqtr_messages", p, false)) Console.Printf("T_HOME t%d off hand at the empty %s: %s's own holster gives it from the Wheel -> %s", level.maptime, RSQTR_Region.NAMES[r], lockCls[pmo.PlayerNumber() * RSQTR_Region.N + r], c);
		}
		else
		{
			w = GunFor(pmo, c);
		}
		if (!w || w == p.ReadyWeapon || !RSQAV_Own.OffHand(c)) return;
		w.bOffhandWeapon = true;
		lastPut[pmo.PlayerNumber() * RSQTR_Region.N + r] = "";
		QueueOff(pmo.PlayerNumber(), w.GetClassName());     // the version owned (the copy when only it is): never a gun given free
		drawTic[pmo.PlayerNumber() * 2 + 1] = level.maptime + 1;   // the off hand's draw, for a scorer
		drawClass[pmo.PlayerNumber() * 2 + 1] = w.GetClassName();
		pmo.A_StartSound("rsqtr/draw", CHAN_AUTO, CHANF_LOCAL, 0.8);
	}

	// ---- MOVE A GUN TO THE OTHER HAND AT THE WATCH CHECK (owner 2026-11-01, rsqtr_watch_move, off by default) ----
	// "use during watch check, as a toggle on off option". While a hand's watch check is held (RSQ Gestures' "inspect"
	// answer 2, the one that brings up RSQ_GunCards' watch card), a tap of Use (WATCH_TAP) moves the gun in THAT
	// hand to the other hand; a movable gun in the other hand comes back (a swap). A hand left empty gets its empty-hand
	// weapon (EmptyHand / OffEmptyName).
	// WHO READS THE WATCH CHECK (owner 2026-11-04 19:45: every mod's standout works alone): RSQ Gun Cards' reader when it
	// is loaded (RSQGC_GCopyService, by name: the same reader the watch card shows from); else the Rig's own copy
	// (gestcopy.zs, tools/gestcopy). One reader at a time.
	// The holsters' rules: sabers, the ShieldSaw, the cigarette and Zippo, fists / the empty hands and Brutal
	// Doom's off-hand dual copies (RSQ_Off_*) never move, and a hand holding one blocks the move; Brutal Doom's
	// Dual (DualPistols ...) stays on BD's own key. A hand inside a holster (or the keyring in edit mode) keeps
	// Use for the holster: no move while either hand is in one. A Bossfight ready to call (RSQ Miniboss) keeps Use for its
	// call-in: no move while it would take the press (BossfightCallReady).
	// Not into the off hand while the engine's two-hand latch is on (WF_TWOHANDSTABILIZED: an off-hand weapon
	// raised then arrives invisible, apply/07_WHEEL.md 4; TickPairs' note).
	const WATCH_GRACE = 8;                   // tics after the watch check lets go that a Use press still counts (a thumb on a button can tip the wrist)
	private transient int watchTic[2];       // level.maptime + 1 when that hand's watch check was last held (GestureInspect)

	static int GestureInspect(PlayerPawn pmo, int h)
	{
		// RSQ Gun Cards' reader, then our own (-1 from Gun Cards: its reader is not there, ask our own)
		let it = RSQTR_Lookup.Find("RSQGC_GCopyService");
		Service s;
		while (s = it.Next()) { int g = s.GetInt("inspect", "", h, 0, pmo); if (g >= 0) return g; }
		let own = RSQTR_GCopy.Get();
		return own ? own.Inspect(pmo.PlayerNumber(), h) : -1;
	}

	// RSQ Miniboss's call-in would take a watch check + Use press now (RSQMB_Service "callin", by name; 0 without Miniboss)
	static bool BossfightCallReady(PlayerPawn pmo)
	{
		let it = RSQTR_Lookup.Find("RSQMB_Service");
		Service s;
		while (s = it.Next()) if (s.GetInt("callin", "", 0, 0, pmo) == 1) return true;
		return false;
	}

	// What a hand holds, for the move: 0 empty (its empty-hand weapon or nothing), 1 a gun that may move, 2 anything else.
	// (haveEmpty / empty: as HoldsGun's, for the main hand)
	static int HandKind(PlayerPawn pmo, int h, bool haveEmpty = false, Weapon empty = null)
	{
		let p = pmo.player;
		if (h == 0)
		{
			let w = p.ReadyWeapon;
			if (!w) return 0;
			if (!haveEmpty) empty = EmptyHand(pmo);
			if (w == empty) return 0;
			if (w is "RSQTR_CigWeapon" || !IsMovedGun(w)) return 2;
			return HeldAs(pmo, w) == w.GetClassName() ? 1 : 2;    // a BD Dual (filed as its single gun) stays on BD's key
		}
		let o = p.OffhandWeapon;
		if (!o) return 0;
		String on = o.GetClassName();
		String en = OffEmptyName(pmo);
		if (en != "" && on ~== en) return 0;     // (BD22 VR Reloaded's class reads back as "rsq_hands")
		return OffIsGun(o) ? 1 : 2;
	}

	bool CanWatchMove(PlayerPawn pmo, int h)
	{
		let p = pmo.player;
		int n = pmo.PlayerNumber();
		if (p.PendingWeapon != WP_NOCHANGE || offNext[n] != "") return false;    // a switch already under way
		let cig = RSQTR_Cig.Get();
		if (cig && cig.phase[n] != RSQTR_Cig.PH_NONE) return false;
		int mine = HandKind(pmo, h), other = HandKind(pmo, 1 - h);
		if (mine != 1 || other == 2) return false;
		bool latched = (p.WeaponState & WF_TWOHANDSTABILIZED) != 0;
		if (latched && (h == 0 || other == 1)) return false;               // that would put a gun into the off hand
		if (h == 0 && other == 0 && !EmptyHand(pmo)) return false;         // nothing for the main hand to hold
		return true;
	}

	// this machine: is a watch check up, and was Use pressed?
	// A TAP OF USE, NOT A HOLD (2027-01-01): the same look at the wrist with Use held opens a weapon set's attachment menu (RS_Forge2, kit/attach.zs; the owner, 2026-12-31: "a watch check and hold use"). So the gun moves
	// when Use is let go of again within WATCH_TAP tics, and a longer press is the menu's
	const WATCH_TAP = 12;
	// is a weapon set's attachment menu open, or was it a moment ago? (by name: any set made by RS_Forge2)
	static bool AttachMenuOpen(PlayerPawn pmo)
	{
		let it = RSQTR_Lookup.Find("AttachMenuService");
		Service s;
		while (s = it.Next()) if (s.GetInt("open", "", 0, 0, pmo) == 1) return true;
		return false;
	}
	private transient int watchPress, watchHand;      // level.maptime + 1 when Use went down in the watch check, and whose wrist it was
	private void WatchMove(PlayerPawn pmo, PlayerInfo p, bool useEdge, bool useDown)
	{
		if (!FlagC("rsqtr_watch_move", p, false)) { watchTic[0] = 0; watchTic[1] = 0; watchPress = 0; return; }
		for (int h = 0; h < 2; h++) if (GestureInspect(pmo, h) >= 2) watchTic[h] = level.maptime + 1;
		if (FlagC("rsqtr_edit", p, false)) { watchPress = 0; return; }
		if (!useEdge)
		{
			if (watchPress <= 0 || useDown) return;                 // nothing pressed here, or still down
			int held = level.maptime + 1 - watchPress;
			watchPress = 0;
			if (held >= 0 && held <= WATCH_TAP) WatchMoveNow(pmo, p, watchHand);
			return;
		}
		watchPress = 0;
		if (hoverR[0] >= 0 || hoverR[1] >= 0) return;          // a hand in a holster: Use is the holster's
		int h = -1;
		for (int k = 0; k < 2 && h < 0; k++)
		{
			int ago = level.maptime + 1 - watchTic[k];
			if (watchTic[k] > 0 && ago >= 0 && ago <= WATCH_GRACE) h = k;
		}
		if (h < 0) return;
		// A BOSSFIGHT READY TO CALL TAKES THE PRESS (owner 11-05: "Calling a Bossfight must never also move the gun"): RSQ
		// Miniboss calls a full meter's Bossfight in on the same watch check + Use. While its call-in would take this press
		// (RSQMB_Service "callin", by name: the meter full, not yet called, Call It In on) the press is the call-in's and the
		// gun stays; otherwise (no Miniboss, the meter not full) the press is ours as before.
		if (BossfightCallReady(pmo))
		{
			if (FlagC("rsqtr_messages", p, false)) Console.Printf("T_RIG watch move hand %d t%d: skipped, the press calls the miniboss fight in (RSQ Miniboss)", h, level.maptime);
			watchTic[0] = 0; watchTic[1] = 0;
			return;
		}
		if (AttachMenuOpen(pmo)) return;                     // that tap closes a weapon set's attachment menu
		watchPress = level.maptime + 1;
		watchHand = h;
	}
	private void WatchMoveNow(PlayerPawn pmo, PlayerInfo p, int h)
	{
		if (!CanWatchMove(pmo, h))
		{
			RSQTR_Buzzer.Start(pmo, h, 0.12, 2);
			if (FlagC("rsqtr_messages", p, false)) Console.Printf("T_RIG watch move hand %d t%d: refused (%s / %s)", h, level.maptime,
				p.ReadyWeapon ? p.ReadyWeapon.GetClassName() : 'none', p.OffhandWeapon ? p.OffhandWeapon.GetClassName() : 'none');
			return;
		}
		EventHandler.SendNetworkEvent("rsqtr_watchmove", h);
		RSQTR_Buzzer.Start(pmo, h, 0.55, 5);
		RSQTR_Buzzer.Start(pmo, 1 - h, 0.65, 6);
		watchTic[0] = 0; watchTic[1] = 0;
	}

	// every machine
	private void WatchMoveApply(PlayerPawn pmo, int h)
	{
		let p = pmo.player;
		int n = pmo.PlayerNumber();
		if (!FlagC("rsqtr_watch_move", p, false) || !CanWatchMove(pmo, h)) return;
		let mainW = p.ReadyWeapon, offW = p.OffhandWeapon;
		bool swap = HandKind(pmo, 1 - h) == 1;
		String toOff;
		if (h == 0 && !swap)
		{
			// the main hand's gun across; the main hand goes empty
			p.PendingWeapon = EmptyHand(pmo);
			toOff = mainW.GetClassName();
		}
		else
		{
			// the off hand's gun comes to the main hand (h 1, or the other half of a swap)
			p.SetPsprite(PSP_OFFHANDWEAPON, null);
			p.OffhandWeapon = null;
			offW.bOffhandWeapon = false;
			p.PendingWeapon = offW;
			if (swap) toOff = mainW.GetClassName();
			else toOff = OffEmptyName(pmo);
		}
		// into the off hand once the main hand has switched (TickPairs flips a gun to an off-hand weapon there)
		if (toOff != "") QueueOff(n, toOff);
		pmo.A_StartSound("rsqtr/draw", CHAN_AUTO, CHANF_LOCAL, 0.8);
		if (FlagC("rsqtr_messages", p, false))
			Console.Printf("T_RIG watch move hand %d t%d: %s -> main, %s -> off", h, level.maptime,
				p.PendingWeapon ? p.PendingWeapon.GetClassName() : 'none', toOff == "" ? "(nothing)" : toOff);
	}

	// Put the main hand's weapon on the body at region r. On a gun holster that already holds
	// a gun, the two swap.
	private void Holster(PlayerPawn pmo, int r)
	{
		if (r < 0 || r >= RSQTR_Region.N) return;
		let p = pmo.player;
		let w = p.ReadyWeapon;
		if (!w) return;
		String cls = HeldAs(pmo, w);
		int n = pmo.PlayerNumber();
		Weapon incoming = null;
		// BRUTAL DOOM'S COMBINED DUAL (BD22's DualPistols and kin: one weapon that is two guns; selecting it takes the
		// single gun out of the inventory, DualPistol.dec Select) GOES IN AS ONE GUN (the owner, 11-02: "storing a weapon
		// for which i have two of ... causes me to instantly equip them both when i unholster just one"). The holster
		// keeps the single gun, given back as BD22's own switch to single does (DualPistol.dec gives BrutalPistol), so
		// drawing gives one; BD22's single Select takes the Dual item away itself, and its HasDual token stays for the Dual key.
		if (IsGunRegion(r) && HoldsGun(pmo))
		{
			String single = SingleOf(pmo, cls);
			if (single != "" && single != cls)
			{
				class<Weapon> sc = single;
				if (sc && !pmo.FindInventory(sc))
				{
					let g = Weapon(Actor.Spawn(sc, pmo.pos, NO_REPLACE));
					if (g) { g.AmmoGive1 = 0; g.AmmoGive2 = 0; if (!g.CallTryPickup(pmo)) g.Destroy(); }
				}
				if (sc && pmo.FindInventory(sc))
				{
					if (FlagC("rsqtr_messages", p, false)) Console.Printf("T_RIG holster t%d: %s (Brutal Doom's two-gun weapon) goes in as one %s", level.maptime, cls, single);
					cls = single;
				}
			}
		}
		int lockHome = IsGunRegion(r) && HoldsGun(pmo) ? PutHere(pmo, cls, r, LockedTo(n, cls)) : -1;
		// A GUN IN THE HAND AT ANOTHER GUN'S HOLSTER (owner 11-12, SwapMode): the gun there (or the holster's own gun from
		// the Wheel) comes to this hand; cls goes into the Wheel (0) or takes that holster (1)
		Weapon swapW = IsGunRegion(r) && HoldsGun(pmo) ? SwapGun(pmo, cls, r, 0) : null;
		bool takes = swapW && SwapMode(p) == 1 && !OwnHome(cls) && lockHome != r;
		bool toWheel = swapW && !takes && lockHome < 0 && !MayEnter(pmo, cls, r);
		// A SABER, THE WHIP OR THE SHIELDSAW NEVER GOES IN (Dedicated, 2026-12-14): refused here whatever the holster says (a
		// full holster's gun still comes to the hand, toWheel, as for any gun with no holster)
		if (IsGunRegion(r) && HoldsGun(pmo) && Dedicated(cls) && !toWheel) { Refused(pmo, 0, cls, r); return; }
		// ASSIGNMENT (11-07): an unassigned gun enters only an unassigned, empty holster (and is assigned to it) -- or takes over
		// an empty one another gun owns (MayTakeOver, 2026-11-27)
		bool takeOver = !takes && !toWheel && lockHome < 0 && IsGunRegion(r) && HoldsGun(pmo) && !MayEnter(pmo, cls, r) && MayTakeOver(pmo, cls, r);
		if (!takes && !toWheel && !takeOver && lockHome < 0 && IsGunRegion(r) && HoldsGun(pmo) && !MayEnter(pmo, cls, r)) { Refused(pmo, 0, cls, r); return; }
		if (takeOver)
		{
			if (FlagC("rsqtr_messages", p, false)) Console.Printf("T_TAKEOVER t%d main hand: %s takes over %s from %s", level.maptime, cls, RSQTR_Region.NAMES[r], lockCls[n * RSQTR_Region.N + r]);
			ShowRule(pmo, r, RULE_ASSIGN, cls);
		}
		if (takes)
		{
			// TAKES THAT HOLSTER: cls is assigned to r (its old holster freed), and goes in below as at its own holster
			String was = lockCls[n * RSQTR_Region.N + r];
			ShowRule(pmo, r, RULE_ASSIGN, cls);
			Assign(n, cls, r, false);
			lockHome = r;
			if (FlagC("rsqtr_messages", p, false))
				Console.Printf("T_SWAP t%d main hand, Takes That Holster: %s goes into %s (now %s's; it was %s's), %s comes to the main hand",
					level.maptime, cls, RSQTR_Region.NAMES[r], cls, was == "" ? "nobody" : was, swapW.GetClassName());
		}
		if (toWheel)
		{
			// INTO THE WHEEL: cls stays carried, out of every holster; the gun comes to the main hand
			if (Content(pmo, r) != "") { lastPut[n * RSQTR_Region.N + r] = ""; lastPair[n * RSQTR_Region.N + r] = false; }
			if (IsMovedGun(swapW)) swapW.bOffhandWeapon = false;
			p.PendingWeapon = swapW;
			drawTic[n * 2] = level.maptime + 1;
			drawClass[n * 2] = swapW.GetClassName();
			pmo.A_StartSound("rsqtr/draw", CHAN_AUTO, CHANF_LOCAL, 0.8);
			pmo.A_StartSound("rsqtr/holster", CHAN_AUTO, CHANF_LOCAL, 0.8);
			if (FlagC("rsqtr_messages", p, false))
				Console.Printf("T_SWAP t%d main hand, Into the Wheel: %s leaves the hand (carried, no holster), %s comes out of %s; %s",
					level.maptime, cls, swapW.GetClassName(), RSQTR_Region.NAMES[r], HolsterList(pmo));
			return;
		}
		if (lockHome >= 0 && lockHome != r)
		{
			incoming = LockedHome(pmo, cls, r, lockHome, 0);
			if (!incoming && swapW && swapW != w) incoming = swapW;    // the holster's own gun from the Wheel (HomeGun)
			if (incoming && incoming != w)
			{
				if (IsMovedGun(incoming)) incoming.bOffhandWeapon = false;
				p.PendingWeapon = incoming;
				drawTic[n * 2] = level.maptime + 1;
				drawClass[n * 2] = incoming.GetClassName();
				pmo.A_StartSound("rsqtr/draw", CHAN_AUTO, CHANF_LOCAL, 0.8);
			}
			else
			{
				let empty = EmptyHand(pmo);
				if (empty && empty != w) p.PendingWeapon = empty;
			}
			pmo.A_StartSound("rsqtr/holster", CHAN_AUTO, CHANF_LOCAL, 0.8);
			return;
		}
		if (IsSaberRegion(r))
		{
			Array<String> own;
			Owned(pmo, r, own);
			if (own.Find(cls) == own.Size()) return;
		}
		else
		{
			if (!IsGunRegion(r) || !HoldsGun(pmo)) return;
			String was = Content(pmo, r);
			if (was != "" && was != cls)
			{
				class<Weapon> ic = was;
				incoming = ic ? GunFor(pmo, was) : null;
			}
			if (!incoming && takes && swapW != w) incoming = swapW;      // Takes That Holster: its own gun from the Wheel
			// one gun, one place: put here, it leaves wherever else it was
			for (int k = 0; k < RSQTR_Region.N; k++)
				if (k != r && lastPut[n * RSQTR_Region.N + k] == cls) { lastPut[n * RSQTR_Region.N + k] = ""; lastPair[n * RSQTR_Region.N + k] = false; }
		}
		int slot = n * RSQTR_Region.N + r;
		lastPut[slot] = cls;
		if (IsGunRegion(r)) Assign(n, cls, r);
		// ONE GUN IN, ONE GUN OUT (11-02; Dual is its own key, the owner 10-27): the off hand is never touched here. Its
		// copy of the gun (BD22 VR's RSQ_Off_<gun>) stays in the off hand if it is there.
		let off = p.OffhandWeapon;
		class<Weapon> wc = cls;
		lastPair[slot] = off && wc && off is wc && off.GetClass() != wc;    // kept for the profiles' format only
		if (incoming)
		{
			if (IsMovedGun(incoming)) incoming.bOffhandWeapon = false;
			p.PendingWeapon = incoming;
			drawTic[n * 2] = level.maptime + 1;
			drawClass[n * 2] = incoming.GetClassName();
			pmo.A_StartSound("rsqtr/draw", CHAN_AUTO, CHANF_LOCAL, 0.8);   // a swap: the draw as well
		}
		else
		{
			let empty = EmptyHand(pmo);
			if (empty && empty != w) p.PendingWeapon = empty;
		}
		pmo.A_StartSound("rsqtr/holster", CHAN_AUTO, CHANF_LOCAL, 0.8);
	}

	// Draw from region r: a gun holster's one gun, or (a saber spot) the saber.
	private void Draw(PlayerPawn pmo, int r, int idx)
	{
		if (r < 0 || r >= RSQTR_Region.N) return;
		let p = pmo.player;
		int n = pmo.PlayerNumber();
		int slot = n * RSQTR_Region.N + r;
		class<Weapon> wc = null;
		String wname = "";
		Weapon home = null;
		if (IsGunRegion(r))
		{
			String c = Content(pmo, r);
			if (c == "")
			{
				// THE GUN'S OWN HOLSTER GIVES IT BACK (HomeGun): its gun from the Wheel
				home = HomeGun(pmo, r, 0);
				if (!home) return;
				if (FlagC("rsqtr_messages", p, false)) Console.Printf("T_HOME t%d main hand at the empty %s: %s's own holster gives it from the Wheel -> %s", level.maptime, RSQTR_Region.NAMES[r], lockCls[slot], home.GetClassName());
			}
			else { wc = c; wname = c; }
		}
		else
		{
			Array<String> own;
			Owned(pmo, r, own);
			if (idx < 0 || idx >= own.Size()) return;
			wc = own[idx]; wname = own[idx];
		}
		Weapon w = home;
		if (!w && wc) w = GunFor(pmo, wname);
		if (!w) return;
		if (IsSaber(w) && IsSecondSaber(w)) return;     // the saber moves its own second hilt (Press)
		if (w == p.OffhandWeapon) return;               // already in the other hand
		if (IsMovedGun(w)) w.bOffhandWeapon = false;
		if (p.ReadyWeapon != w) p.PendingWeapon = w;
		// ONE GUN, IN THE HAND THAT DREW IT (the owner, 11-02: "storing a weapon for which i have two of ... causes me to
		// instantly equip them both when i unholster just one, this is a problem"). The off-hand copy is never brought
		// along: Dual is its own key (the owner, 10-27). The Draw Pairs row (rsqtr_pairs) that did so is retired.
		if (IsGunRegion(r)) { lastPut[slot] = ""; lastPair[slot] = false; }
		drawTic[n * 2] = level.maptime + 1;
		drawClass[n * 2] = w.GetClassName();
		pmo.A_StartSound("rsqtr/draw", CHAN_AUTO, CHANF_LOCAL, 0.8);
	}

	// The gun's own off-hand copy, if the player has one: a weapon flagged OFFHANDWEAPON that
	// is a subclass of it (BD22Q's RSQ_Off_<gun>). Found by inheritance, not by name.
	static Weapon OffCopy(PlayerPawn pmo, class<Weapon> wc)
	{
		if (!pmo || !wc) return null;
		for (let it = pmo.Inv; it; it = it.Inv)
		{
			let w = Weapon(it);
			if (w && w.bOffhandWeapon && w is wc && w.GetClass() != wc) return w;
		}
		return null;
	}

	// The single gun of Brutal Doom's combined two-gun weapon ("DualPistols" -> "BrutalPistol"), or "" if cls is not one.
	// Found, not named: the parent of an off-hand copy you own whose name ends the same way (BD22 VR's RSQ_Off_<gun>),
	// else a weapon class (not a copy, not CHEATNOTWEAPON) whose name ends in the Dual name's stem.
	static String SingleOf(PlayerPawn pmo, String cls)
	{
		String low = cls.MakeLower();
		if (low.IndexOf("dual") != 0) return "";
		String stem = low.Mid(4);
		if (stem.Length() > 1 && stem.Mid(stem.Length() - 1) == "s") stem = stem.Left(stem.Length() - 1);
		if (stem.Length() < 3) return "";
		for (let it = pmo.Inv; it; it = it.Inv)
		{
			let w = Weapon(it);
			if (!w || !w.bOffhandWeapon) continue;
			class<Weapon> pc = (class<Weapon>)(w.GetParentClass());
			if (!pc) continue;
			String pn = pc.GetClassName(); String pl = pn.MakeLower();
			if (pl.IndexOf("dual") != 0 && pl.Length() >= stem.Length() && pl.Mid(pl.Length() - stem.Length()) == stem) return pn;
		}
		for (int i = 0; i < AllActorClasses.Size(); i++)
		{
			class<Weapon> c = (class<Weapon>)(AllActorClasses[i]);
			if (!c) continue;
			let d = GetDefaultByType(c);
			if (!d || d.bOffhandWeapon || d.bCHEATNOTWEAPON) continue;
			String cn = c.GetClassName(); String cl = cn.MakeLower();
			if (cl.IndexOf("dual") == 0 || cl.Length() < stem.Length() || cl.Mid(cl.Length() - stem.Length()) != stem) continue;
			return cn;
		}
		return "";
	}

	// What the off hand holds when it is empty: the pack's own hands weapon (BD22Q's RSQ_Hands).
	static String OffEmptyName(PlayerPawn pmo)
	{
		String hn = RSQAV_Own.BareHand(1);      // the pack's own answer (own.zs)
		if (hn == "") hn = "RSQ_Hands";        // a run-time lookup: null without Brutal Doom Quest
		class<Weapon> h = hn;
		return h ? hn : "";
	}

	void QueueOff(int n, String cls)     // (cig.zs: the Zippo into the off hand, and back)
	{
		if (cls == "") return;
		offNext[n] = cls;
		offWait[n] = 70;
	}

	// Once the main hand has finished switching, raise the queued weapon into the off hand
	// (an OFFHANDWEAPON raised through PendingWeapon goes to the off hand, as BD22Q's Dual key
	// does it). Every player, every tic: this is the playsim, not the local look.
	private void TickPairs()
	{
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (offNext[n] == "") continue;
			let p = players[n];
			if (!playeringame[n] || !p.mo || p.mo.health <= 0) { offNext[n] = ""; continue; }
			// WHILE THE ENGINE IS STEADYING THE GUN, THE OFF HAND CANNOT HOLD ANYTHING: WAIT.
			//
			// The holster still wins the press -- that is the owner's rule of 10-29 and it is
			// untouched here; only the RAISE waits. With vr_two_handed_weapons on (default
			// true, hw_vrmodes.cpp:119) the off-hand grip pressed with the hands inside 0.50 m
			// latches weaponStabilised on the grip's rising edge (gl_openvr.cpp:1716-1727) --
			// and that is the same edge the rig acts on, with the two shipped hips 0.36 m apart
			// (CVARINFO.txt:34-35, rsqtr_r0_l / rsqtr_r1_l at +-0.18), so a cross-draw is in the
			// window. A weapon raised into the off hand then fires nothing (player.zs:393-396,
			// :426), answers no button (p_pspr.cpp:755-757) and is not drawn at all (sprites
			// hw_weapon.cpp:832-835, models :917-920): the player hears the draw, feels the
			// buzz, and gets an empty hand for as long as the grip is held.
			//
			// So hold the queued gun rather than hand over a dead one, and do NOT run offWait
			// down while holding: release clears the latch with no distance test
			// (gl_openvr.cpp:1724-1726), so the wait is however long the grip is held, which
			// for a player who holds grip to keep hold of a gun is the rest of the fight. The
			// gun arrives on release. Nothing is leaked by waiting: the next QueueOff replaces
			// it, and death or a level change clears it above.
			//
			// NOT a distance test of our own (that was the pre-10-29 guard): once latched the
			// engine ignores distance entirely, so a geometric guard lets go before the engine
			// does. NOT by clearing the flag either -- p_pspr.cpp:512-515 re-asserts it from
			// the C++ global on every psprite state set. Only gl_openvr.cpp:1723 / :1726 write
			// weaponStabilised in this tree, so this holds on OpenVR/SteamVR and never fires
			// on Quest/OpenXR.
			if ((p.WeaponState & WF_TWOHANDSTABILIZED) != 0)
			{
				if (!offHeldSaid[n])
				{
					offHeldSaid[n] = true;
					if (n == consoleplayer && FlagC("rsqtr_messages", p, false))
						p.mo.A_Print("Off hand is steadying the gun: the draw waits for the grip", 0);
				}
				continue;
			}
			offHeldSaid[n] = false;
			// (bugfix 2026-11-27: the main hand still switching no longer spends the off hand's wait -- during fast main-hand
			// switching the queued off-hand draw ran out of time and silently never happened)
			if (p.PendingWeapon != WP_NOCHANGE) continue;          // the main hand is still switching
			if (--offWait[n] <= 0) { offNext[n] = ""; continue; }
			String cname = offNext[n];
			class<Weapon> c = cname;
			offNext[n] = "";
			if (!c) continue;
			let w = Weapon(p.mo.FindInventory(c));
			if (!w) w = GunFor(p.mo, MainOf(cname));
			// (bugfix 2026-11-27: a gun queued for the off hand and no longer owned -- thrown, or turned into its other version
			// meanwhile -- was GIVEN, a free gun with its pickup ammo; only the off hand's empty-hands weapon is given now)
			if (!w)
			{
				let cd = GetDefaultByType(c);
				if (cd && cd.bOffhandWeapon && MainOf(cname) ~== cname) { p.mo.GiveInventory(c, 1); w = Weapon(p.mo.FindInventory(c)); }
			}
			// a gun that is not an off-hand weapon by default goes to the off hand flagged as one (the flip the
			// holsters make in HolsterOff / DrawOff); done here, once the main hand has let go of it, for a gun
			// moved across at the watch check (WatchMoveApply)
			if (w && IsMovedGun(w) && w != p.ReadyWeapon) w.bOffhandWeapon = true;
			if (w && w == p.ReadyWeapon && OwnHome(cname)) continue;     // (2026-12-14) the grenade went to the main hand meanwhile: one grenade out, never both hands
			if (w && p.OffhandWeapon != w) p.PendingWeapon = w;
		}
	}

	// ---- the local loop (console player) ----------------------------------------------
	override void WorldTick()
	{
		if (Outranked()) return;
		// SWITCHED OFF, AND NOTHING LEFT TO PUT AWAY (2026-12-22): the body still needs its heading, nothing else runs. A pack
		// whose hero carries nothing (Little Mac) ships like this.
		if (Resting()) return;
		for (int gn = 0; gn < MAXPLAYERS; gn++) GbRefresh(gn);
		AxeTick();
		TickPairs();
		ReconcileTick();
		TickLoadout();
		if (afterLoad) { afterLoad = false; ClearLocalMarks(); }
		if (!migrated) { migrated = true; MigratePlaces(); }
		ShieldTick();
		if (level.maptime % 35 == 1) RSQTR_DualCatch.Ensure();     // dualkey.zs: Brutal Doom's Dual key with a gun in the off hand only
		RSQTR_DualCatch.Apply();
		let p = players[consoleplayer];
		if (!p || !p.mo) return;
		let pmo = p.mo;
		if (!body) body = new("RSQTR_Body");
		body.Update(pmo);
		body.FrameNow(pmo);     // the body's frame for this tic, from the heading just turned (body.zs Origin)

		// NOT IN VR, NO RIG (Quest teardown, apply/06 1.9): without OverrideAttackPosDir the hand fields are not the
		// controllers -- both collapse to one point -- and a hand "in" a holster there held the rig busy for good,
		// standing every other mod's grip down with it.
		bool on = pmo.health > 0 && FlagC("rsqtr_on", p, true) && pmo.OverrideAttackPosDir;
		rigLive = on;
		if (on) RegionLiveOpen(pmo);        // RegionLive: each place's answer once, from here to the end of this tic's loop
		RSQTR_Ghost.Avail(self, pmo, on);   // what How To Play's Show Me can play now (ghost.zs)
		// (bugfix 2026-11-27: the hands' places are forgotten while the rig is off -- dead, out of VR, Tactical Rig off -- so
		// "rig.busy" / "rig.region" stop saying a hand is in a holster and Distance Grab, the flares and Melee work again)
		if (!on) { HideAll(); pouchShift = 0; hoverR[0] = -1; hoverR[1] = -1; return; }

		nadeTicHave = false; nadeTicOn = true;     // NadeW: the pack's grenade asked once, from here to the end of this tic's loop
		PouchReach(pmo, p);
		int n = consoleplayer;
		bool useDown = (p.cmd.buttons & BT_USE) != 0;
		bool useEdge = useDown && !useWas;
		// WHILE THE CIGARETTE IS OUT, USE IS ITS (cig.zs): no holster, no watch move on a Use press
		bool usePress = FlagC("rsqtr_use", p, true) && !RSQTR_Cig.IsOut(n);
		bool gripOk = FlagC("rsqtr_grip", p, true);
		bool editing = FlagC("rsqtr_edit", p, false);

		// WORKED OUT ONCE FOR BOTH HANDS (performance, 2026-11-27): the hand loop asked every place's RegionLive and RegionAt
		// for each hand (each a body point and up to a dozen cvar and class lookups), and HoldsGun / HandKind, which walk the
		// whole inventory for the empty hand, up to five times a tic. Nothing in the loop changes any of it: its presses go
		// out as network events and act next tic, and what it does write (hover, struggle counts, the swing samples) none of
		// these read. The one exception is a place carried in Move Holsters by Hand (editAt moves with the hand inside the
		// loop, and editHand is let go there the tic the mode is turned off), so the places are shared between the hands
		// only outside it. Each is worked out where the loop first asked for it, and handed to the second hand.
		bool shared = !editing && editHand < 0;
		for (int i = 0; i < RSQTR_Region.N; i++) { handAtOk[i] = false; handLiveOk[i] = false; }
		// (12-22: the walk through his 200 items for the empty hand's weapon, every 6th tic, at once when that weapon is gone
		// or a hand changes)
		if (!emptyKept || emptyKept.owner != pmo || emptyKept.Amount <= 0 || level.maptime % 6 == 0 || emptyR != p.ReadyWeapon || emptyO != p.OffhandWeapon)
		{ emptyKept = EmptyHand(pmo); emptyR = p.ReadyWeapon; emptyO = p.OffhandWeapon; }
		Weapon emptyW = emptyKept;
		bool gunIn0 = HoldsGun(pmo, true, emptyW), gunIn1 = OffHoldsGun(pmo);
		int kind0 = editing ? 2 : (gunIn0 ? 1 : HandKind(pmo, 0, true, emptyW));
		int kind1 = editing ? 2 : HandKind(pmo, 1);

		for (int h = 0; h < 2; h++)
		{
			if (buzzCool[h] > 0) buzzCool[h]--;
			Vector3 hp = RSQTR_Body.Hand(pmo, h);
			int r = -1;
			double best = 1e9;
			// OVERLAP PRIORITY (owner 11-08): a hand inside two or more places at once takes, of those, one it can use -- a
			// hand holding a gun a gun holster, an empty hand a place with something in it (SpotHolds) -- and the nearest
			// centre among them; ties and every other case, the nearest centre as before. Not while moving holsters by hand.
			int kind = h == 0 ? kind0 : kind1;
			int bestRank = -1, nIn = 0, nearR = -1;
			double nearD = 1e9;
			// SHOULDER GRACE (b) (Report rec 10): rawHand is still last tic's here (SwingPeak, below, updates it)
			bool shStale = hp == rawHand[h];
			shStaleN[h] = shStale ? shStaleN[h] + 1 : 0;
			bool shHold = shStale && shStaleN[h] <= SH_GRACE;
			shHeldIn[h] = false;
			for (int i = 0; i < RSQTR_Region.N; i++)
			{
				// (the ShieldSaw's shoulder answers a main hand holding a gun: Press refuses it with a dull tick, owner 11-07
				// 10:31. Since 2026-11-27 the place is always live: nothing claims it, hooks.zs Claimed)
				bool live;
				if (handLiveOk[i]) live = handLive[i];
				else { live = RegionLive(pmo, i); handLive[i] = live; handLiveOk[i] = shared; }
				if (!live && !(h == 0 && i == RSQTR_Hooks.ShieldHolster(pmo) && gunIn0)) continue;
				// THE KEYRING IS NO HOLSTER: a hand there is the rig's only to carry it in edit mode. Its grip
				// (keys to a door) is keyring.zs's own, as before it was a place.
				if (i == RSQTR_Region.KEYRING && !editing) continue;
				Vector3 at;
				if (handAtOk[i]) at = handAt[i];
				else { at = RegionAt(pmo, i); handAt[i] = at; handAtOk[i] = shared; }
				double d = WornNear(pmo, i, hp, RSQTR_Body.RoomMetres(hp, at));
				if (i == 4 || i == 5)
				{
					int si = h * 2 + i - 4;
					if (shHold && shFreshOk[si]) { if (d > RegionRadius(p, i) && shFreshD[si] <= RegionRadius(p, i)) shHeldIn[h] = true; d = shFreshD[si]; }
					else { shFreshD[si] = d; shFreshOk[si] = true; }
				}
				// A HOLSTER KEEPS THE HAND THAT IS IN IT (rig attack, 2026-12-24): a hand shaking a few millimetres at the edge went in and out of the ring 34 times in
				// three seconds, a buzz each. In, it has to go STICK_OUT further to be out, and another place has to be STICK_NEAR nearer to have it.
				bool mineNow = hoverR[h] == i;
				if (d > RegionRadius(p, i) * (mineNow ? STICK_OUT : 1.0)) continue;
				if (mineNow) d -= STICK_NEAR;
				// THE GRENADE IS THE MAIN HAND'S ALONE (owner 2026-12-14 17:22: "prevnt it from being grabbed by offhand. this
				// way mainhand grabs fgrenade and offhand fgrabs ammo"): the off hand is never at the grenade spot, so where the
				// two overlap beside each other the ammo pouch is the off hand's, and its grip there draws no grenade. The one
				// exception is Brutal Doom 22 VR's under-barrel launcher open for loading: its own load, by the off hand, reads
				// "nade.at" (NadeAt), so then the off hand is at the spot as before (asked only with the hand inside it).
				if (h == 1 && i == RSQTR_Region.GRENADES && !editing && !LauncherLoading(pmo, 1)) continue;
				// (owner 2026-11-23: "the weapon holsters need to take priority over things around them, but not obscure other
				// things (like the tools, the whip and the saber [ammo and grenade spots are fine)": for an empty hand a full gun
				// holster outranks the ammo pouch and the grenade spot; against the whip, the sabers and the flares it is the
				// nearest centre, as before)
				int rank = kind == 1 ? (IsGunRegion(i) ? 1 : 0)
					: kind == 0 ? (SpotHolds(pmo, p, i) ? ((i == RSQTR_Region.POUCH || i == RSQTR_Region.GRENADES) ? 1 : 2) : 0) : 0;
				// (the places the hand is in, for the overlap line; the line's text is built below only when there are two or
				// more, the only time it is read: performance, 2026-11-27)
				ovI[nIn] = i; ovD[nIn] = d; ovP[nIn] = rank != 0;
				nIn++;
				if (d < nearD) { nearD = d; nearR = i; }
				if (rank > bestRank || (rank == bestRank && d < best)) { bestRank = rank; best = d; r = i; }
			}
			String inList = "";
			if (nIn >= 2)
				for (int k = 0; k < nIn; k++) inList = inList .. String.Format(" %s(%.3f%s)", RSQTR_Region.NAMES[ovI[k]], ovD[k], ovP[k] ? ",preferred" : "");
			if (nIn >= 2 && inList != overlapSaid[h] && FlagC("rsqtr_messages", p, false))
				Console.Printf("T_OVERLAP t%d %s hand (%s) inside%s -> %s (nearest center %s)", level.maptime, h ? "off" : "main",
					kind == 1 ? "a gun" : kind == 0 ? "empty" : "other", inList, RSQTR_Region.NAMES[r], RSQTR_Region.NAMES[nearR]);
			overlapSaid[h] = nIn >= 2 ? inList : "";
			// A HAND GRIPPING IN A HOLSTER COMES FIRST (the owner, 10-29: "when hands are gripping in
			// holsters they should take precedent over everything"). Until 10-29 an off hand within
			// half a metre of the gun with grip held was read as the engine's two-hand steadying and
			// the holster was ignored; now the holster wins. Other mods yield through "rig.busy".
			// DOWN IS REFRESHED EVERY TIC (rig batch 2, 2026-11-09: StruggleMove only runs when a hand changes place, so a
			// crouched hand resting in the pouch through a DOWN left stgDown stale, and the 1 s grace after getting up had
			// already run out when the hand left the pouch: counts came right after the revive)
			if (h == 0 && IsDown(pmo)) stgDown = level.maptime;
			if (r != hoverR[h])
			{
				StruggleMove(pmo, p, h, hoverR[h], r, editing);
				if (r >= 0 && buzzCool[h] <= 0) { RSQTR_Buzzer.Start(pmo, h, ENTER_AMP, ENTER_TICS); buzzCool[h] = 10; }
				hoverR[h] = r;
				hoverT[h] = 0;
				pendPress[h] = false;
			}
			else if (r >= 0) hoverT[h]++;
			if (r == 4 || r == 5) { shLastR[h] = r; shLastTic[h] = level.maptime; shLastT[h] = hoverT[h]; }
			if (r != 4 && r != 5) shHeldIn[h] = false;

			bool gripNow = gripOk && gripDown[n * 2 + h];
			bool pressNow = gripNow || (usePress && useDown && h == 0);   // Use (A) is the MAIN hand's alone (owner 2026-11-27 19:20: "a is on mainhand"); the off hand uses its grip
			bool edge = pressNow && !pressWas[h] && (gripNow || useEdge);
			if (edge && r >= 0) StrugglePress(p, h);
			// (THROW THE GUN, the grip or Use pressed with the hand swinging fast outside every holster, is removed: owner
			// 2026-12-14, guns are never thrown. That press goes on below as any other.)
			rawHand[h] = hp;	// (the shoulder grace above reads last tic's: kept here as the old SwingPeak kept it)
			bool release = !pressNow && pressWas[h];
			pressWas[h] = pressNow;

			// EDIT MODE (rsqtr_edit): grip in a region carries it with the hand; let go
			// and it stays there, saved to that region's settings.
			if (editing)
			{
				if (editHand == h)
				{
					editAt = hp;
					if (release) { SaveEdit(pmo, p); RSQTR_Buzzer.Start(pmo, h, 0.5, 5); }
				}
				else if (edge && r >= 0 && editHand < 0)
				{
					editHand = h; editRegion = r; editAt = hp;
					RSQTR_Buzzer.Start(pmo, h, 0.4, 4);
				}
				continue;
			}
			else if (editHand >= 0) editHand = -1;

			// FREE A HOLSTER BY HAND IS REMOVED (owner 2026-11-27: "Remove the hold"): an empty hand held in an empty, assigned
			// gun holster no longer frees it. The press is refused (EmptyRefused); the Wheel's Clear and putting another gun in
			// (the take-over rule) are the ways.

			// A hand passing through a region does not act on it: the press counts once
			// the hand has been there rsqtr_dwell tics (a press a moment early waits).
			int dwell = OptC("rsqtr_dwell", p, 3);
			// QUICK SWAP (owner 2026-10-31): a gun in the hand at a full holster acts at once, no wait (a swap, or a refusal)
			if (r >= 0 && IsGunRegion(r) && FlagC("rsqtr_quickswap", p, true) && Content(pmo, r) != ""
				&& (h == 0 ? gunIn0 : gunIn1)) dwell = 0;
			if (edge && r < 0) ShoulderGrace(pmo, p, h, hp);
			if (edge) gripTic[h] = level.maptime + 1;
			if (edge && r >= 0) pendPress[h] = true;
			else if (pressNow && r >= 0 && IsGunRegion(r) && hoverT[h] == 0 && gripTic[h] > 0 && level.maptime + 1 - gripTic[h] <= EARLY && !pendPress[h]) { pendPress[h] = true; StrugglePress(p, h); }
			if (pressNow) tapTic[h] = level.maptime;
			else if (r < 0 || level.maptime - tapTic[h] > dwell) pendPress[h] = false;
			if (pendPress[h] && r >= 0 && hoverT[h] >= dwell && shHeldIn[h] && FlagC("rsqtr_messages", p, false))
				Console.Printf("T_SHOULDER t%d %s hand: press at %s accepted on the stale hand's last fresh place (stale %d tics)", level.maptime, h ? "off" : "main", RSQTR_Region.NAMES[r], shStaleN[h]);
			if (pendPress[h] && r >= 0 && hoverT[h] >= dwell) { pendPress[h] = false; Press(pmo, p, h, r, hp); }
		}
		AutoHeight(pmo, p);
		RecentreTip(pmo, p);
		SeatedTip(pmo, p);
		// after the holsters: a Use press with a hand in a holster was the holster's (WatchMove stands down)
		WatchMove(pmo, p, useEdge, useDown);
		useWas = useDown;
		RecenterTick(pmo, p, n);
		DrawMarkers(pmo, p);
		if (!ghost) ghost = new("RSQTR_Ghost");
		ghost.Tick(self, pmo, p);      // the holster tip's ghost hand (ghost.zs), after the rings
		nadeTicOn = false;
		rlOn = false;
	}

	// Holsters and cigarettes both off, no gun on its way to a hand, and the last tic had already put everything away
	private transient int restTics;
	private bool Resting()
	{
		let p = players[consoleplayer];
		if (multiplayer || !p || !p.mo || FlagC("rsqtr_on", p, true) || FlagC("rsqtr_cig", p, true) || offNext[consoleplayer] != "")
		{
			restTics = 0;
			return false;
		}
		if (restTics < 2) { restTics++; return false; }       // two whole tics off first: HideAll and the rest have run
		if (!body) body = new("RSQTR_Body");
		body.Update(p.mo);
		body.FrameNow(p.mo);
		return true;
	}

	// ---- SHOULDER GRACE (Report rec 10): on the Quest a hand reaching behind the head can leave the headset cameras' view,
	// so a shoulder grab can miss. The engine gives ZScript no tracking flag: QuestZDoom 17.3 computes one
	// (TrackedController.Active, OpenXrInput.cpp) but never uses it, and writes AttackPos / OffhandPos from whatever pose
	// the runtime reports (hw_openxrdevice.cpp), so a lost hand reads as frozen, drifting or jumped. For the two SHOULDER
	// gun holsters only: (a) a grip / Use press with the hand in no place counts at the shoulder ring it was in (its press
	// delay met) at any point in the last SH_GRACE tics; (b) while the hand is stale (the same position as last tic) it is
	// measured against the shoulder rings where it was last fresh, for up to SH_GRACE tics (WorldTick). A press in another
	// place is that place's, as before.
	const SH_GRACE = 10;
	private transient int shStaleN[2], shLastR[2], shLastTic[2], shLastT[2];
	private transient bool shHeldIn[2];
	private transient double shFreshD[4];
	private transient bool shFreshOk[4];
	const STICK_OUT = 1.18;
	const STICK_NEAR = 0.025;      // metres
	// A GRIP A MOMENT EARLY OR A SHORT ONE COUNTS (2026-12-24): squeezed up to EARLY tics before the hand is in, and still held; or let go before the press delay is over
	const EARLY = 6;
	private transient int gripTic[2], tapTic[2];
	private void ShoulderGrace(PlayerPawn pmo, PlayerInfo p, int h, Vector3 hp)
	{
		int sr = shLastR[h];
		int ago = level.maptime - shLastTic[h];
		if ((sr != 4 && sr != 5) || ago < 0 || ago > SH_GRACE) return;
		int dwell = OptC("rsqtr_dwell", p, 3);
		if (IsGunRegion(sr) && FlagC("rsqtr_quickswap", p, true) && Content(pmo, sr) != ""
			&& (h == 0 ? HoldsGun(pmo) : OffHoldsGun(pmo))) dwell = 0;
		if (shLastT[h] < dwell) return;
		shLastR[h] = -1;
		if (FlagC("rsqtr_messages", p, false))
			Console.Printf("T_SHOULDER t%d %s hand: press %d tics after leaving %s accepted (hand now %.2f m from its center, radius %.2f, stale %d tics)",
				level.maptime, h ? "off" : "main", ago, RSQTR_Region.NAMES[sr], RSQTR_Body.RoomMetres(hp, RegionAt(pmo, sr)), RegionRadius(p, sr), shStaleN[h]);
		Press(pmo, p, h, sr, hp);
	}

	// ---- OVERLAP PRIORITY (owner 11-08): does place r hold something an empty hand would take? A full gun holster; the
	// grenade spot with a grenade not in a hand; a saber spot with its saber not in a hand; the whip holster with the whip
	// home; the flare holster with a flare carried; the ammo pouch while the gun in the main hand has reserve (what a reload
	// takes there). The keyring is no holster outside Move Holsters by Hand.
	private transient String overlapSaid[2];
	private transient int ovI[RSQTR_Region.N];       // this hand's places it is inside, this tic (WorldTick's overlap line)
	private transient double ovD[RSQTR_Region.N];
	private transient bool ovP[RSQTR_Region.N];
	// each place's RegionAt / RegionLive as the hand loop first asked them this tic, for the second hand (WorldTick, shared)
	private transient Vector3 handAt[RSQTR_Region.N];
	private transient bool handLive[RSQTR_Region.N], handAtOk[RSQTR_Region.N], handLiveOk[RSQTR_Region.N];
	bool SpotHolds(PlayerPawn pmo, PlayerInfo p, int r)
	{
		if (IsGunRegion(r)) return Content(pmo, r) != "" || HomeGun(pmo, r, 0);
		if (IsGrenadeRegion(r)) return GrenadesNow(pmo) > 0 && !NadeInHandOf(p, NadeW());
		if (IsSaberRegion(r))
		{
			Array<String> own;
			Owned(pmo, r, own);
			for (int k = 0; k < own.Size(); k++)
			{
				let sw = Weapon(pmo.FindInventory(own[k]));
				if (sw && sw != p.ReadyWeapon && sw != p.OffhandWeapon) return true;
			}
			return false;
		}
		if (r == RSQTR_Region.WHIP) return WhipOf(pmo) && !WhipInHand(pmo);
		if (r == RSQTR_Region.FLARE) return FlareAsk("flare.count", pmo) > 0;
		if (r == RSQTR_Region.POUCH) { int st = ReserveState(p.ReadyWeapon); return st == 0 || st == 1; }
		return false;
	}

	// ---- AUTO HEIGHT (owner 11-08) -------------------------------------------------------------------------------------
	// Eye height never measured (rsqtr_eye_m 0) and standing (profile Standing A or B, Seated off): the first time the head stays within STILL_M for STILL_TICS, Measure My Height is done for you -- the
	// same "rsqtr_calib" event the menu sends, so the same reading, range check, setting and note. Once: a set value is
	// never overwritten.
	const STILL_M = 0.02;
	const STILL_TICS = 70;         // 2 s
	private transient bool heightDone;
	private transient int stillFor;
	private transient Vector3 stillAt;
	private void AutoHeight(PlayerPawn pmo, PlayerInfo p)
	{
		if (heightDone) return;
		let ec = RSQTR_CvKeep.Find("rsqtr_eye_m");
		if (!ec || ec.GetFloat() != 0) { heightDone = true; return; }
		bool seated = FlagC("rsqtr_seated", p, false);
		if (OptC("rsqtr_profile_active", p, 1) > 2 || seated) { stillFor = 0; return; }
		Vector3 hmd = pmo.HmdPosition;
		if (hmd.y <= 0.8 || hmd.y >= 2.3) { stillFor = 0; return; }     // the range Measure My Height accepts
		if (stillFor == 0 || (hmd - stillAt).Length() > STILL_M) { stillAt = hmd; stillFor = 1; return; }
		if (++stillFor < STILL_TICS) return;
		heightDone = true;
		Console.Printf("T_HEIGHT t%d: eye height unset, standing, head still %d tics within %.2f m at %.3f m: Measure My Height", level.maptime, STILL_TICS, STILL_M, hmd.y);
		EventHandler.SendNetworkEvent("rsqtr_calib");
	}

	// ---- THE RECENTRE TIP (owner 11-08): once ever (rsqtr_tip_recentre), about 10 s into the first map the rig runs, a
	// 5 s note on how to bring the holsters back. Only while the hands' recenter is on (it is the gesture it tells of).
	const TIP_TIC = 350;
	private transient bool tipDone;
	const TIP_OFF = 140;
	private transient int tipOff;
	// he is playing: not held still by a screen, a tally or a cutscene, and no menu or slide is up
	static bool InPlay(PlayerInfo p) { return p && p.mo && p.mo.health > 0 && !(p.cheats & (CF_FROZEN | CF_TOTALLYFROZEN)) && !level.IsFrozen()  && p.camera == p.mo; }
	private void RecentreTip(PlayerPawn pmo, PlayerInfo p)
	{
		if (tipDone) return;
		let tc = RSQTR_CvKeep.Find("rsqtr_tip_recentre");
		if (!tc || tc.GetBool()) { tipDone = true; return; }
		if (level.maptime < TIP_TIC || !FlagC("rsqtr_recenter_hands", p, true)) return;
		// ONLY WHEN IT IS TRUE (2026-12-24, the Arcade Systems lane: its red words came up over the board check). It used to print ten seconds into the first map whether
		// anything was wrong or not. Now: the body has faced well away from the head for TIP_OFF tics, in play, with no screen up
		bool off = abs(RSQAV_M.Wrap(pmo.angle - BodyYaw(pmo))) > 50.0;
		tipOff = off && InPlay(p) ? tipOff + 1 : 0;
		if (tipOff < TIP_OFF) return;
		tipDone = true;
		tc.SetBool(true);
		pmo.A_Print("Holsters in the wrong place? Bring both hands to your chest.", 5);
		Console.Printf("T_TIP t%d: the recentre tip shown (once ever)", level.maptime);
	}

	// ---- HELP AFTER REPEATED FAILURE (Report rec 9, 11-08) ---------------------------------------------------------------
	// Per hand: a hand that ENTERS a Rig place (a gun holster or an item spot, the places hovered in WorldTick) and LEAVES it
	// again with no press inside (grip, or Use as every holster press) is one miss on that place. STRUGGLE_N misses on the
	// same place within STRUGGLE_WIN tics: that ring shows at full strength (even with Holster Rings on Never) and "Grip
	// inside the ring" prints for STRUGGLE_SHOW tics, the same print as the recentre tip. A press inside, or entering another
	// place, starts that hand's count again; a hand resting inside is no miss until it leaves. Never while Move Holsters by
	// Hand is on. At most STRUGGLE_MAP hints a map, and never on the same place twice within STRUGGLE_AGAIN tics. Not kept:
	// every player gets it. Local only (the print and the ring are this machine's).
	const STRUGGLE_N = 3;
	const STRUGGLE_WIN = 210;      // 6 s
	const STRUGGLE_SHOW = 105;     // 3 s
	const STRUGGLE_MAP = 3;
	const STRUGGLE_AGAIN = 1050;   // 30 s
	private transient int stgR[2];                       // the place each hand's count is on, -1 none
	private transient int stgT[2 * STRUGGLE_N];          // per hand, the tics of its last misses there (0 unused)
	private transient bool stgPressed[2];                // a press during this stay
	private transient int stgUntil[RSQTR_Region.N];      // the ring shows full until this tic
	private transient int stgLast[RSQTR_Region.N];       // the tic of that place's last hint (0 none)
	private transient int stgHints;
	private transient String stgMap;
	private transient int stgTwoHand;                    // last tic the engine's two-hand steadying was on (0 never)
	private transient int stgThrow[2];                   // per hand, last tic it held a grenade (0 never)
	private transient int stgDown;                       // last tic the player was DOWN in RSQ SlowMo (0 never)

	// RSQ SlowMo's DOWN, by name only (RSQSM_Service "down", intArg the player: 1 while he is DOWN)
	static bool IsDown(PlayerPawn pmo)
	{
		let s = RSQTR_Lookup.Find("RSQSM_Service").Next();
		return s && pmo && s.GetInt("down", "", pmo.PlayerNumber(), 0, null) == 1;
	}

	// the hand holds a grenade (RSQ Grenade's, by class name only: rsqgn_grenade / rsq_grenade*)
	static bool HoldsGrenade(PlayerInfo p, int h)
	{
		let w = h ? p.OffhandWeapon : p.ReadyWeapon;
		return w && (RSQTR_Kinds.Of(w) & RSQTR_Kinds.NADE) != 0;
	}

	private void StruggleReset(int h)
	{
		stgR[h] = -1;
		for (int k = 0; k < STRUGGLE_N; k++) stgT[h * STRUGGLE_N + k] = 0;
	}

	// a hand changes place: from (-1 none) to (-1 none)
	private void StruggleMove(PlayerPawn pmo, PlayerInfo p, int h, int from, int to, bool editing)
	{
		if (stgMap != level.MapName)
		{
			stgMap = level.MapName; stgHints = 0;
			for (int i = 0; i < RSQTR_Region.N; i++) { stgUntil[i] = 0; stgLast[i] = 0; }
			StruggleReset(0); StruggleReset(1);
		}
		bool dbg = FlagC("rsqtr_messages", p, false);
		if (editing) { StruggleReset(h); stgPressed[h] = false; return; }
		// TWO-HANDING IS NO MISS (owner 2026-11-09 17:52: seated, right-handed, two-handing a rifle with the support hand near
		// the shoulders, "Grip inside the ring" printed in firefights): while the engine steadies the gun with the off hand
		// (WF_TWOHANDSTABILIZED) and for 2 s after, a hand passing through a holster's sphere is not counting toward the hint.
		if ((p.WeaponState & WF_TWOHANDSTABILIZED) != 0) stgTwoHand = level.maptime;
		if (stgTwoHand > 0 && level.maptime - stgTwoHand < 70) { StruggleReset(h); stgPressed[h] = false; return; }
		// NOR IS A HAND THAT IS DOING SOMETHING ELSE THERE (2026-12-24): lying on the chest, wiping it, or on its way to the ear (rsqav/gestures.zs)
		let wb = WornBody();
		if (wb && (wb.geFeel[h] || wb.geRubs[h] || wb.geUp[h] || wb.geOnChest[h])) { StruggleReset(h); stgPressed[h] = false; return; }
		// A THROW IS NO MISS (owner 2026-11-09 18:53, rig test: the grenade wind-up through the shoulder ring counted 2 of 3):
		// while that hand holds a grenade and for 1 s after it leaves the hand (the follow-through), no count.
		// NEVER WHILE DOWN (owner 2026-11-09 19:27; rig follow-up: crouched DOWN, the resting off hand went in and out of
		// the ammo pouch's ring as its reach assist moved the zone, and the hint showed): while RSQ SlowMo has the player
		// DOWN and for 1 s after he is up, no count.
		if (IsDown(pmo)) stgDown = level.maptime;
		if (stgDown > 0 && level.maptime - stgDown < 35) { StruggleReset(h); stgPressed[h] = false; return; }
		if (HoldsGrenade(p, h)) stgThrow[h] = level.maptime;
		if (stgThrow[h] > 0 && level.maptime - stgThrow[h] < 35) { StruggleReset(h); stgPressed[h] = false; return; }
		if (from >= 0 && !stgPressed[h] && stgR[h] == from)
		{
			// one miss: keep the misses within the window, newest last
			int base = h * STRUGGLE_N, c = 0;
			for (int k = 0; k < STRUGGLE_N; k++)
			{
				int t = stgT[base + k];
				if (t > 0 && level.maptime - t < STRUGGLE_WIN) stgT[base + c++] = t;
			}
			if (c >= STRUGGLE_N) { for (int k = 1; k < STRUGGLE_N; k++) stgT[base + k - 1] = stgT[base + k]; c = STRUGGLE_N - 1; }
			stgT[base + c++] = level.maptime + 1;           // + 1: tic 0 is a real tic, 0 means unused
			for (int k = c; k < STRUGGLE_N; k++) stgT[base + k] = 0;
			if (dbg) Console.Printf("T_STRUGGLE t%d %s hand left %s without a press: count %d/%d in %d s", level.maptime, h ? "off" : "main",
				RSQTR_Region.NAMES[from], c, STRUGGLE_N, STRUGGLE_WIN / TICRATE);
			if (c >= STRUGGLE_N)
			{
				String why = "";
				if (stgHints >= STRUGGLE_MAP) why = String.Format("capped, %d hints this map", stgHints);
				else if (stgLast[from] > 0 && level.maptime - stgLast[from] < STRUGGLE_AGAIN)
					why = String.Format("capped, this ring's hint %d s ago", (level.maptime - stgLast[from]) / TICRATE);
				if (why == "")
				{
					stgHints++;
					stgLast[from] = level.maptime;
					stgUntil[from] = level.maptime + STRUGGLE_SHOW;
					// (the words "Grip inside the ring" are no longer printed -- owner 11-12 14:11: "lets remove GRIP INSIDE THE
					// RING"; the ring still fills in for STRUGGLE_SHOW)
				}
				if (dbg) Console.Printf("T_STRUGGLE t%d %s hand %s: %s", level.maptime, h ? "off" : "main", RSQTR_Region.NAMES[from],
					why == "" ? String.Format("shown (the ring full for 3 s, no words since 11-12; hint %d/%d this map)", stgHints, STRUGGLE_MAP) : why);
				StruggleReset(h);
				stgR[h] = from;
			}
		}
		stgPressed[h] = false;
		if (to >= 0 && to != stgR[h])
		{
			if (dbg && stgR[h] >= 0 && stgT[h * STRUGGLE_N] > 0)
				Console.Printf("T_STRUGGLE t%d %s hand entered %s: count reset (was on %s)", level.maptime, h ? "off" : "main",
					RSQTR_Region.NAMES[to], RSQTR_Region.NAMES[stgR[h]]);
			StruggleReset(h);
			stgR[h] = to;
		}
	}

	// a press (grip or Use) inside a place: that hand's count starts again
	private void StrugglePress(PlayerInfo p, int h)
	{
		if (!stgPressed[h] && stgT[h * STRUGGLE_N] > 0 && FlagC("rsqtr_messages", p, false))
			Console.Printf("T_STRUGGLE t%d %s hand pressed inside %s: count reset", level.maptime, h ? "off" : "main", RSQTR_Region.NAMES[max(stgR[h], 0)]);
		stgPressed[h] = true;
		int r = stgR[h];
		StruggleReset(h);
		stgR[h] = r;
	}

	bool StruggleShows(int r) { return stgMap == level.MapName && stgUntil[r] > level.maptime; }


	// ---- THE SEATED NOTE (Report rec 8, 11-08): once ever (rsqtr_tip_seated), the first time a seated profile (Seated A /
	// B) is active, a 5 s note that the hip and belt spots sit higher and forward (SeatedDefaults). The same HUD print as
	// the recentre tip; held back while that tip is due or showing, so neither cuts the other short.
	private transient bool seatTipDone, recentreDue;
	private void SeatedTip(PlayerPawn pmo, PlayerInfo p)
	{
		if (seatTipDone) return;
		let tc = RSQTR_CvKeep.Find("rsqtr_tip_seated");
		if (!tc || tc.GetBool()) { seatTipDone = true; return; }
		if (!rsqtr_tip_recentre && FlagC("rsqtr_recenter_hands", p, true)) recentreDue = true;   // shown (or to be shown) this run
		if (OptC("rsqtr_profile_active", p, 1) < 3 || !InPlay(p)) return;
		seatTipDone = true;
		tc.SetBool(true);
		pmo.A_Print("Seated: your hip and belt spots sit higher and forward.", 5);
		if (FlagC("rsqtr_messages", p, false)) Console.Printf("T_SEATED t%d: the seated note shown (once ever), profile %d", level.maptime, OptC("rsqtr_profile_active", p, 1));
	}

	// ---- RECENTER (the owner's choice, 11-03 18:56: "Stick turns + recenter") ---------------------------------------
	// The torso turns only with snap and smooth turns (body.zs), so after a real turn in the room it is put back in
	// front of you by hand: BOTH HANDS TO THE CHEST (rsqtr_recenter_hands, on), both controllers held against your
	// chest for REC_HOLD tics, or the bound key "Recenter Torso" (rsqtr_recenter). Either turns the torso to where your
	// head faces (yaw only), with a soft click and a short tick in both hands. On its own, silently, at map start, a
	// level change and a loaded save (the body is this level's and transient: a new one starts facing the head) and at
	// a respawn (PlayerRespawned).
	// THE POSE, in the HEAD's frame from your live eyes (RSQTR_Body.HeadLocal), room metres: each controller within
	// REC_RAD of the chest point REC_F forward, on the centre line, REC_U down. Measured on the rig (turnprobe, 11-03):
	// controllers held against the sternum (0.12 m in front of and 0.30 m under the eyes, 0.07 m either side of the
	// centre) read 0.12 forward, +-0.07 left, -0.30 up. The ready pose (0.25 to the side, 0.30 forward, 0.30 down) is
	// 0.31 m out; hands at the hips 0.4 m out.
	// IT CANNOT FIRE WHILE DRAWING FROM A CHEST HOLSTER: it wants BOTH hands there, no grip held (rsqtr_grip's keys)
	// and no Use or fire button, and (with the torso within REC_NEAR of the head) neither hand inside any holster, all
	// for the whole hold; and once it fired, a hand must leave the pose before it can fire again.
	const REC_F = 0.12;
	const REC_U = -0.30;
	const REC_RAD = 0.20;
	const REC_HOLD = 14;      // tics (0.4 s)
	const REC_NEAR = 20.0;    // degrees: a torso this close to the head's facing has its holsters in place (below)
	private transient int recFor;
	private transient bool recDone;
	transient double recGap[2];       // each hand's distance from the chest point, metres (the turn probe reads it)

	void RecenterTick(PlayerPawn pmo, PlayerInfo p, int n)
	{
		bool inPose = true;
		for (int h = 0; h < 2; h++)
		{
			Vector3 l = RSQTR_Body.HeadLocal(pmo, RSQTR_Body.Hand(pmo, h));
			recGap[h] = (l.x - REC_F, l.y, l.z - REC_U).Length();
			if (recGap[h] > REC_RAD) inPose = false;
		}
		if (!inPose) { recFor = 0; recDone = false; return; }
		int bt = p.cmd.buttons;
		// a hand in a holster counts only while the torso already faces within REC_NEAR of the head: then the holsters are
		// where they belong and a hand at one is drawing (and a recenter would move nothing anyway); with the torso turned
		// away they hang somewhere else, and measured on the rig (turnprobe, 11-03) the off hand at the chest was in the
		// off shoulder holster of a torso left 90 degrees round, which blocked the very recenter it needed
		bool near = body && body.primed && abs(Actor.DeltaAngle(body.yaw, pmo.angle)) < REC_NEAR;
		bool busy = (near && (hoverR[0] >= 0 || hoverR[1] >= 0)) || gripDown[n * 2] || gripDown[n * 2 + 1]
			|| (bt & (BT_USE | BT_ATTACK | BT_ALTATTACK | BT_OFFHANDATTACK | BT_OFFHANDALTATTACK)) != 0;
		if (busy || recDone || !FlagC("rsqtr_recenter_hands", p, true)) { recFor = 0; return; }
		if (++recFor < REC_HOLD) return;
		recFor = 0;
		recDone = true;
		DoRecenter(pmo);
	}

	// the torso to the head's facing, with the click and the tick (the gesture, the key, RSQ ShieldSaw's key)
	// all: the key, everything put right (RSQTR_Body.ResetAll). Not from the two hands on the chest: he may be looking down at them
	void DoRecenter(PlayerPawn pmo, bool all = false)
	{
		if (!pmo || !pmo.player || pmo.player != players[consoleplayer]) return;
		if (!body) body = new("RSQTR_Body");
		if (all) body.ResetAll(pmo); else body.Recenter(pmo);
		// a soft click: Doom's own switch sound (doom2.wad DSSWTCHN), quiet, heard only here
		pmo.A_StartSound("switches/normbutn", CHAN_AUTO, CHANF_LOCAL, 0.3);
		RSQTR_Buzzer.Start(pmo, 0, 0.3, 3);
		RSQTR_Buzzer.Start(pmo, 1, 0.3, 3);
		// no words (owner 2026-12-15 10:01: "the TORSO RECENTERED message has to go, the sound can stay"): the click and the buzz say it
	}

	// a respawn: the new pawn's torso faces where its head does
	override void PlayerRespawned(PlayerEvent e)
	{
		if (e.PlayerNumber == consoleplayer && body) body.primed = false;
	}

	// Saved settings outlive new defaults (a user cvar keeps its stored value), so a setting
	// still at an OLD default is moved to the new one, once (rsqtr_cfgver).
	private transient bool migrated;
	private void MigratePlaces()
	{
		// settings version 2 (10-27): the saber has two holsters of its own, so it no longer
		// also hangs on the hips. (2026-11-27, owner: "Remove the row": Saber on Hip is retired, so nothing is set here.)
		let ver = RSQTR_CvKeep.Find("rsqtr_cfgver");
		int verWas = ver ? ver.GetInt() : 0;     // the version this config came with (settings version 15 reads it)
		if (ver && ver.GetInt() < 2) ver.SetInt(2);
		// settings version 3 (10-27, the simple rig): the body's turn rule becomes 35 degrees
		// held 1 s with a slow ease (it was 25 at once: "everything moves around")
		// settings version 4 (10-27): DUAL IS ITS OWN THING (the owner: "I have a button that is
		// dedicated to... put it in offhand / take it out of offhand; leave its appearance and
		// disappearance in the off hand as a different kind of thing"). The rig never touches the
		// off hand for a pair any more: rsqtr_pairs 0 (it was 2).
		if (ver && ver.GetInt() < 4)
		{
			let pr = RSQTR_CvKeep.Find("rsqtr_pairs");
			if (pr) pr.SetInt(0);
			if (ver.GetInt() >= 3) ver.SetInt(4);
		}
		if (ver && ver.GetInt() < 3)
		{
			let bt3 = RSQTR_CvKeep.Find("rsqtr_body_turn"), bs3 = RSQTR_CvKeep.Find("rsqtr_body_secs");
			if (bt3) bt3.SetFloat(35);
			if (bs3) bs3.SetFloat(1);
			ver.SetInt(4);
		}
		// the body's turn rule was 60 degrees held 2 s until 10-27 (the regions stood in the
		// room while he turned); still at those, it moves to the new 25 / 0
		let bt = RSQTR_CvKeep.Find("rsqtr_body_turn"), bs = RSQTR_CvKeep.Find("rsqtr_body_secs");
		if (bt && bs && abs(bt.GetFloat() - 60) < 0.01 && abs(bs.GetFloat() - 2) < 0.01) { bt.SetFloat(25); bs.SetFloat(0); }
		// settings version 5 (10-31): the chest holsters' first height (-0.38) sat on the cigarette pocket;
		// still there, they move to -0.46
		if (ver && ver.GetInt() < 5)
		{
			for (int r = 6; r <= 7; r++)
			{
				let u = RSQTR_CvKeep.Find(String.Format("rsqtr_r%d_u", r));
				if (u && abs(u.GetFloat() + 0.38) < 0.001) u.SetFloat(-0.46);
			}
			ver.SetInt(5);
		}
		// settings version 6 (11-03 18:56, "Stick turns + recenter"): the torso never guesses a turn from the head or
		// hands, so "Torso Turns With Head and Hands" goes off (it was on from 11-03 13:00) whatever was saved
		if (ver && ver.GetInt() < 6)
		{
			let bh = RSQTR_CvKeep.Find("rsqtr_body_hands");
			if (bh) bh.SetBool(false);
			ver.SetInt(6);
		}
		// settings version 7 (11-05 01:07): the whip holster shrinks to its coil (0.09 -> 0.08) and the ammo pouch grows
		// (0.045 -> 0.10, re-placed 0.16/0.13/-0.61 -> 0.20/0.14/-0.62); each moves only while still at its old default
		if (ver && ver.GetInt() < 7)
		{
			let wr = RSQTR_CvKeep.Find("rsqtr_r11_rad");
			if (wr && abs(wr.GetFloat() - 0.09) < 0.001) wr.SetFloat(RSQTR_Region.DR[RSQTR_Region.WHIP]);
			let pf = RSQTR_CvKeep.Find("rsqtr_r13_f"), pl = RSQTR_CvKeep.Find("rsqtr_r13_l"), pu = RSQTR_CvKeep.Find("rsqtr_r13_u"), pr = RSQTR_CvKeep.Find("rsqtr_r13_rad");
			int k = RSQTR_Region.POUCH;
			if (pf && pl && pu && abs(pf.GetFloat() - 0.16) < 0.001 && abs(pl.GetFloat() - 0.13) < 0.001 && abs(pu.GetFloat() + 0.61) < 0.001)
			{
				pf.SetFloat(RSQTR_Region.DF[k]); pl.SetFloat(RSQTR_Region.DL[k]); pu.SetFloat(RSQTR_Region.DU[k]);
			}
			if (pr && abs(pr.GetFloat() - 0.045) < 0.001) pr.SetFloat(RSQTR_Region.DR[k]);
			ver.SetInt(7);
		}
		// settings version 8 (owner 11-05 01:53, "switch off weapon throwing and hide the options for it, I'm not happy
		// with it"): gun throwing goes off, whatever was saved (its rows came back to the menu later, off by default)
		if (ver && ver.GetInt() < 8)
		{
			// (2026-12-14: gun throwing and its two settings are removed; the step only moves the version on)
			ver.SetInt(8);
		}
		// settings version 9 (owner 2026-11-11 13:54, "Cigarettes: default 15"): Smoke Slow-Mo Time still at its old
		// default (6 s) moves to 15
		if (ver && ver.GetInt() < 9)
		{
			let cs = RSQTR_CvKeep.Find("rsqtr_cig_secs");
			if (cs && abs(cs.GetFloat() - 6) < 0.01) cs.SetFloat(15);
			ver.SetInt(9);
		}
		// settings version 10 (owner 2026-11-23, "the two chest holsters ... aren't as responsive as i'd like"): a chest
		// holster's radius still at an old default (0.11, or 10-31's 0.08) moves to 0.13; one you set yourself is kept
		if (ver && ver.GetInt() < 10)
		{
			for (int r = 6; r <= 7; r++)
			{
				let rd = RSQTR_CvKeep.Find(String.Format("rsqtr_r%d_rad", r));
				if (rd && (abs(rd.GetFloat() - 0.11) < 0.001 || abs(rd.GetFloat() - 0.08) < 0.001)) rd.SetFloat(RSQTR_Region.DR[r]);
			}
			ver.SetInt(10);
		}
		// settings version 11 (owner 2026-12-08, "tacrig: body ON by default"): the torso goes on, whatever was saved
		if (ver && ver.GetInt() < 11)
		{
			// (it switched the rig's own torso on; RSQ Avatar has no rig torso: 2026-12-21)
			ver.SetInt(11);
		}
		// settings version 12 (2026-12-12, the standing anchor: RSQTR_Body.UpdateStand): the rig now hangs from your eyes
		// (Rig Anchor, rsqtr_anchor 1), which lifts every place by (your eye height - 1.45 m). A layout placed by hand
		// against the old anchor (any place's forward / left / up off its default) or a saved holster profile (profiles
		// keep places relative to the anchor) would move under you, so such a config keeps Game View (0), with one note.
		// A fresh or untouched config keeps the new default.
		if (ver && ver.GetInt() < 12)
		{
			bool placed = false;
			for (int r = 0; r < RSQTR_Region.N && !placed; r++)
			{
				if (RSQTR_Region.Retired(r)) continue;
				let mf = RSQTR_CvKeep.Find(String.Format("rsqtr_r%d_f", r)), ml = RSQTR_CvKeep.Find(String.Format("rsqtr_r%d_l", r)), mu = RSQTR_CvKeep.Find(String.Format("rsqtr_r%d_u", r));
				// the grenade spot at an old default (the buckle, moved 12-14: version 14; the hip pouch, version 16) was never
				// placed by hand
				if (r == RSQTR_Region.GRENADES && mf && ml && mu && RSQTR_Region.NadeRetiredPlace(mf.GetFloat(), ml.GetFloat(), mu.GetFloat())) continue;
				if ((mf && abs(mf.GetFloat() - RSQTR_Region.DF[r]) > 0.0005) || (ml && abs(ml.GetFloat() - RSQTR_Region.DL[r]) > 0.0005)
					|| (mu && abs(mu.GetFloat() - RSQTR_Region.DU[r]) > 0.0005)) placed = true;
			}
			for (int k = 1; k <= 4 && !placed; k++)
			{
				let pc = RSQTR_CvKeep.Find(String.Format("rsqtr_profile%d", k));
				if (pc && pc.GetString() != "") placed = true;
			}
			let an = RSQTR_CvKeep.Find("rsqtr_anchor");
			if (placed && an)
			{
				an.SetInt(0);
				Console.Printf("RSQ Tactical Rig: kept your hand-placed holster layout where it was (Rig Anchor: Game View). Set Rig Anchor to Your Eyes to use the new default height.");
			}
			ver.SetInt(12);
		}
		// settings version 13 (2026-12-14, owner's note 9: "a little space between the helmet and torso, this is meshed
		// together now"): Torso Height still at a shipped default (0, the 12-14 default, or -0.20 before it: "the torso
		// sits too low", notes 5 and 6) moves to -0.05; one set by hand is kept
		if (ver && ver.GetInt() < 13)
		{
			// (it moved the rig torso's height; RSQ Avatar has no rig torso: 2026-12-21)
			ver.SetInt(13);
		}
		// settings version 14 (2026-12-14):
		//  - owner's note 32: the grenade spot leaves the buckle for a side pouch behind the off hip (RSQTR_Region's note).
		//    Still at the old default (0.12, 0, -0.62): the new one. Placed by hand: kept where it is on the body, its
		//    "left" now toward the off hand (Settings), so a left-hander's number changes sign (a right-hander's off hand
		//    is the body's left already).
		//  - owner's note 26: Body Turn Angle / Body Turn Delay still at the shipped 35 degrees / 1 s (which Torso Follows
		//    Room reads) move to 30 / 0.5; values set by hand are kept.
		// (Since version 16 the default these steps moved to is NADE_HIP_*, and a spot already at today's default, DF, is
		// left alone by all three: a fresh config holds it from CVARINFO.)
		if (ver && ver.GetInt() < 14)
		{
			let nf = RSQTR_CvKeep.Find("rsqtr_r3_f"), nl = RSQTR_CvKeep.Find("rsqtr_r3_l"), nu = RSQTR_CvKeep.Find("rsqtr_r3_u");
			if (nf && nl && nu)
			{
				if (RSQTR_Region.NadeOldPlace(nf.GetFloat(), nl.GetFloat(), nu.GetFloat()))
				{
					nf.SetFloat(RSQTR_Region.NADE_HIP_F); nl.SetFloat(RSQTR_Region.NADE_HIP_L); nu.SetFloat(RSQTR_Region.NADE_HIP_U);
				}
				else if (RSQTR_Body.LeftHanded() && !NadeAtDefault(nf, nl, nu)) nl.SetFloat(-nl.GetFloat());
			}
			let bt14 = RSQTR_CvKeep.Find("rsqtr_body_turn"), bs14 = RSQTR_CvKeep.Find("rsqtr_body_secs");
			if (bt14 && bs14 && abs(bt14.GetFloat() - 35) < 0.01 && abs(bs14.GetFloat() - 1) < 0.01) { bt14.SetFloat(30); bs14.SetFloat(0.5); }
			ver.SetInt(14);
		}
		// settings version 15 (2026-12-14 15:13, owner: "move grenade to mainhand hip, like, the position is fine it's just on
		// the wrong side"): the grenade spot's "left" is now toward the MAIN hand (Settings), the same numbers. So a spot at
		// today's off-hip pouch (the default, or nudged there by hand since) keeps its numbers and is mirrored to the main
		// hip; one still at the buckle takes the new default. A spot placed by hand before today (this config older than
		// version 14, which kept it where it was, its "left" toward the off hand) is still kept where it is on the body: its
		// number changes sign.
		if (ver && ver.GetInt() < 15)
		{
			let nf = RSQTR_CvKeep.Find("rsqtr_r3_f"), nl = RSQTR_CvKeep.Find("rsqtr_r3_l"), nu = RSQTR_CvKeep.Find("rsqtr_r3_u");
			if (nf && nl && nu)
			{
				if (RSQTR_Region.NadeOldPlace(nf.GetFloat(), nl.GetFloat(), nu.GetFloat()))
				{
					nf.SetFloat(RSQTR_Region.NADE_HIP_F); nl.SetFloat(RSQTR_Region.NADE_HIP_L); nu.SetFloat(RSQTR_Region.NADE_HIP_U);
				}
				else if (verWas < 14 && !NadeAtDefault(nf, nl, nu)) nl.SetFloat(-nl.GetFloat());
			}
			ver.SetInt(15);
		}
		// settings version 16 (2026-12-14 17:22, owner: "lets move the grenade next to the ammopouch, vertical, very close to
		// it, and prevnt it from being grabbed by offhand"): the grenade spot moves beside the ammo pouch (RSQTR_Region's
		// note) and its "left" is toward the OFF hand again (Settings). A spot still at the hip pouch's default (NADE_HIP_*,
		// versions 14 and 15) or at the buckle takes the new default. One placed by hand (its "left" toward the main hand,
		// as versions 14 and 15 left it) is kept where it is on the body: its number changes sign.
		if (ver && ver.GetInt() < 16)
		{
			let nf = RSQTR_CvKeep.Find("rsqtr_r3_f"), nl = RSQTR_CvKeep.Find("rsqtr_r3_l"), nu = RSQTR_CvKeep.Find("rsqtr_r3_u");
			int g = RSQTR_Region.GRENADES;
			if (nf && nl && nu)
			{
				if (RSQTR_Region.NadeRetiredPlace(nf.GetFloat(), nl.GetFloat(), nu.GetFloat()))
				{
					nf.SetFloat(RSQTR_Region.DF[g]); nl.SetFloat(RSQTR_Region.DL[g]); nu.SetFloat(RSQTR_Region.DU[g]);
				}
				else if (!NadeAtDefault(nf, nl, nu)) nl.SetFloat(-nl.GetFloat());
			}
			ver.SetInt(16);
		}
		// settings version 17 (2026-12-15 02:18, owner: "grenade needs to live where ammo pouch lives but on right side of
		// body"): the grenade spot is the ammo pouch's mirror on the main hand's side (RSQTR_Region's note). A spot still at
		// version 16's default takes the new one; one placed by hand stays.
		if (ver && ver.GetInt() < 17)
		{
			let nf = RSQTR_CvKeep.Find("rsqtr_r3_f"), nl = RSQTR_CvKeep.Find("rsqtr_r3_l"), nu = RSQTR_CvKeep.Find("rsqtr_r3_u");
			int g = RSQTR_Region.GRENADES;
			if (nf && nl && nu && RSQTR_Region.NadeRetiredPlace(nf.GetFloat(), nl.GetFloat(), nu.GetFloat()))
			{
				nf.SetFloat(RSQTR_Region.DF[g]); nl.SetFloat(RSQTR_Region.DL[g]); nu.SetFloat(RSQTR_Region.DU[g]);
			}
			ver.SetInt(17);
		}
		// settings version 18 (2026-12-15 02:34, owner: "i asked you to move grenade to same place as ammo pouch on right
		// side, why didn't you?"): version 17 kept a spot placed by hand, and his stayed where it was. Now every grenade spot
		// not already on the main hand's side (its "left", toward the off hand, above -0.05) takes the new default.
		if (ver && ver.GetInt() < 18)
		{
			let nf = RSQTR_CvKeep.Find("rsqtr_r3_f"), nl = RSQTR_CvKeep.Find("rsqtr_r3_l"), nu = RSQTR_CvKeep.Find("rsqtr_r3_u");
			int g = RSQTR_Region.GRENADES;
			if (nf && nl && nu && (RSQTR_Region.NadeRetiredPlace(nf.GetFloat(), nl.GetFloat(), nu.GetFloat()) || nl.GetFloat() > -0.05))
			{
				nf.SetFloat(RSQTR_Region.DF[g]); nl.SetFloat(RSQTR_Region.DL[g]); nu.SetFloat(RSQTR_Region.DU[g]);
			}
			ver.SetInt(18);
		}
		// settings version 19 (2026-12-15 07:13, owner: "grenade grab zone too small"): the grenade spot's zone is the size
		// of the ammo pouch's, its mirror (0.11 m, was 0.08: 2.6 times the room). A saved zone smaller than that grows to it.
		if (ver && ver.GetInt() < 19)
		{
			let nr = RSQTR_CvKeep.Find("rsqtr_r3_rad");
			if (nr && nr.GetFloat() < RSQTR_Region.DR[RSQTR_Region.GRENADES]) nr.SetFloat(RSQTR_Region.DR[RSQTR_Region.GRENADES]);
			ver.SetInt(19);
		}
		// settings version 20 (2026-12-15 07:58, owner: "smoking is supposed to last for 2 seconds then the cig is spat out then
		// bullet time begins, right? right now it stays the whole time"; 02:03: "inhale, spit out cig, go to action"): Lit
		// Through The Slow Time is Off by default and is switched off once here, so the cigarette is spat as the slow time
		// begins. The row stays on the Cigarettes page for whoever wants it lit throughout.
		if (ver && ver.GetInt() < 20)
		{
			let cl = RSQTR_CvKeep.Find("rsqtr_cig_lit");
			if (cl) cl.SetBool(false);
			ver.SetInt(20);
		}
		// settings version 21 (2026-12-15 16:23, owner: "why is it so hard to grab a flare or flashlight or grenade"): the
		// grenade spot's zone is 0.16 m (was 0.11) and the flare holster's 0.15 m (was 0.09). A saved zone smaller than
		// that grows to it. (The flashlight clip's reach is RSQ Flash and Flare's own, 0.14 m now.)
		if (ver && ver.GetInt() < 21)
		{
			let nr = RSQTR_CvKeep.Find("rsqtr_r3_rad");
			if (nr && nr.GetFloat() < RSQTR_Region.DR[RSQTR_Region.GRENADES]) nr.SetFloat(RSQTR_Region.DR[RSQTR_Region.GRENADES]);
			let fr = RSQTR_CvKeep.Find("rsqtr_r12_rad");
			if (fr && fr.GetFloat() < 0.15) fr.SetFloat(0.15);
			ver.SetInt(21);
		}
	}
	// the grenade spot's setting at a shipped default: the hip pouch's of versions 14 and 15 (NADE_HIP_*) or today's (DF)
	static bool NadeAtDefault(CVar nf, CVar nl, CVar nu)
	{
		double f = nf.GetFloat(), l = nl.GetFloat(), u = nu.GetFloat();
		int g = RSQTR_Region.GRENADES;
		return RSQTR_Region.NadeHipPlace(f, l, u) || (abs(f - RSQTR_Region.DF[g]) < 0.0005 && abs(l - RSQTR_Region.DL[g]) < 0.0005 && abs(u - RSQTR_Region.DU[g]) < 0.0005);
	}

	private void SaveEdit(PlayerPawn pmo, PlayerInfo p)
	{
		int r = editRegion;
		double f, l, u;
		BodyOffsets(pmo, editAt, f, l, u);
		if (r == RSQTR_Region.KEYRING && RSQTR_Body.LayoutLeft()) l = -l;     // its "left" is toward the off hand
		if ((r == RSQTR_Region.WHIP && !RSQTR_Body.LeftHanded()) || ((r == RSQTR_Region.FLARE || r == RSQTR_Region.POUCH || r == RSQTR_Region.GRENADES) && RSQTR_Body.LeftHanded())) l = -l;   // toward a hand
		RSQTR_CvKeep.Find(String.Format("rsqtr_r%d_f", r)).SetFloat(f);
		RSQTR_CvKeep.Find(String.Format("rsqtr_r%d_l", r)).SetFloat(l);
		RSQTR_CvKeep.Find(String.Format("rsqtr_r%d_u", r)).SetFloat(u);
		pmo.A_Print(String.Format("%s: %.2f forward, %.2f left, %.2f up", RSQTR_Region.NAMES[r], f, l, u), 0);
		editHand = -1; editRegion = -1;
	}

	static bool CVarOn(Name name)
	{
		let cv = RSQTR_CvKeep.Find(name);
		return cv && cv.GetBool();
	}

	// A region another mod has claimed right now answers here (RSQTR_Hooks.Claimed,
	// hooks.zs); a claimed region is not ours to act on.
	// ONCE A PLACE A RIG TIC (performance, 2026-12-03): the hand loop, DrawMarkers, the clutter pass and the ghost's Avail
	// asked every place's answer again, about 40 a tic. Inside the rig's own tic (WorldTick, from the ghost's Avail to the
	// end of the loop, NadeW's nadeTicOn window inside it) nothing it reads can change: its settings are written only by the
	// menu and the console, between tics (no script sets them); the classes it tests are fixed once loaded; NadeW answers
	// the pack's grenade weapon, which nothing in that stretch changes (it is kept from nadeTicOn on); Claimed answers
	// false. So inside the window each place's answer for the console player's pawn is worked out once (RegionLiveNow) and
	// handed out again; outside it, and for any other pawn, it is worked out every time as before.
	private transient bool rlOn;
	private transient PlayerPawn rlPmo;
	private transient int rlVal[RSQTR_Region.N];     // 0 not asked yet this window, 1 live, 2 not
	private void RegionLiveOpen(PlayerPawn pmo)
	{
		rlOn = true; rlPmo = pmo;
		for (int i = 0; i < RSQTR_Region.N; i++) rlVal[i] = 0;
	}
	bool RegionLive(PlayerPawn pmo, int r)
	{
		if (!rlOn || pmo != rlPmo || r < 0 || r >= RSQTR_Region.N) return RegionLiveNow(pmo, r);
		if (rlVal[r] == 0) rlVal[r] = RegionLiveNow(pmo, r) ? 1 : 2;
		return rlVal[r] == 1;
	}
	bool RegionLiveNow(PlayerPawn pmo, int r)
	{
		if (IsSaberRegion(r)) { if (!SaberLoaded()) return false; }
		else if (IsGrenadeRegion(r)) { if (NadeW() == "" || !FlagC("rsqtr_grenades", pmo.player, true)) return false; }   // (NadeW: HasGrenadeWeapon, once a rig tic)
		else if (r == RSQTR_Region.KEYRING) { if (!FlagC("rsqtr_keyring", pmo.player, true)) return false; }
		else if (r == RSQTR_Region.WHIP) { if (!WhipHolsterOn(pmo.player)) return false; }
		else if (r == RSQTR_Region.FLARE) { if (!FlareHolsterOn(pmo.player)) return false; }
		else if (r == RSQTR_Region.POUCH) { if (!PouchOn(pmo.player)) return false; }
		else if (!IsGunRegion(r)) return false;      // a retired index (RSQTR_Region.Retired)
		return !RSQTR_Hooks.Claimed(pmo, r);
	}

	static bool SaberLoaded()
	{
		Name n = 'UBQS_Saber';
		class<Actor> c = n;
		return c != null;
	}

	private void Press(PlayerPawn pmo, PlayerInfo p, int h, int r, Vector3 hp)
	{
		if (FlagC("rsqtr_messages", p, false))
			Console.Printf("T_PRESS t%d %s hand at %s: main %s, off %s; holding %s, assigned %s; swap mode %s", level.maptime, h ? "off" : "main", RSQTR_Region.NAMES[r],
				p.ReadyWeapon ? p.ReadyWeapon.GetClassName() : 'none', p.OffhandWeapon ? p.OffhandWeapon.GetClassName() : 'none',
				Content(pmo, r) == "" ? "-" : Content(pmo, r), IsGunRegion(r) && lockCls[pmo.PlayerNumber() * RSQTR_Region.N + r] != "" ? lockCls[pmo.PlayerNumber() * RSQTR_Region.N + r] : "-",
				SwapMode(p) == 1 ? "Takes That Holster" : "Into the Wheel");
		// WITH THE CIGARETTE OUT, A HOLSTER ENDS IT AND IS CARRIED OUT (cig.zs "the end", the owner 11-03): either hand's
		// grip at a holster ends the ritual (unlit: the pocket, lit: flicked, the Zippo gone that tic), then the press does
		// what it does with the hands as they are, in the events after the end's: a hand holding the cigarette (or the
		// Zippo) is an empty hand, so it draws a full holster; the gun back in the main hand (cigarette in the mouth) goes
		// in, or swaps. The grenade spot, the saber spots and the keyring only end it.
		if (RSQTR_Cig.IsOut(pmo.PlayerNumber()))
		{
			EventHandler.SendNetworkEvent("rsqtr_cigend", h);
			RSQTR_Buzzer.Start(pmo, h, 0.4, 4);
			if (!IsGunRegion(r)) return;
		}
		if (IsGrenadeRegion(r))
		{
			// AN UNDER-BARREL LAUNCHER OPEN FOR LOADING (2026-11-17, NadeAt): that hand's press here is the launcher's (BD22 VR
			// Reloaded takes its grenade itself); the hand grenade is not handed out
			if (LauncherLoading(pmo, h))
			{
				if (FlagC("rsqtr_messages", p, false)) Console.Printf("T_RIG t%d: grenade spot left to the open under-barrel launcher (%s hand)", level.maptime, h ? "off" : "main");
				return;
			}
			// the main hand's alone since 2026-12-14 17:22 (WorldTick never puts the off hand here otherwise): no grenade
			if (h == 1) return;
			String nw = NadeWeapon();
			bool inHand = p.ReadyWeapon && nw != "" && p.ReadyWeapon.GetClassName() == Name(nw);
			if (inHand || Grenades(pmo) > 0) { EventHandler.SendNetworkEvent("rsqtr_nade"); StoreDrawFeel(pmo, h, !inHand); }
			else
			{
				RefuseFeel(pmo, h);
				if (FlagC("rsqtr_messages", p, false) && !Toast(pmo, "ammo", "Grenades: none")) pmo.A_Print("Grenades: none", 0);
			}
			return;
		}
		// A LIT FLARE IS NEVER HOLSTERED (owner 11-05: "A lit flare should not be holstered"): with RSQ FnF's flare lit in the
		// off hand, that hand's grip at any place here does nothing (a short buzz) -- no draw or swap that would take the hand
		// and let it fall, nothing put away. FnF keeps it in the hand there too; it leaves by a throw or a drop elsewhere.
		if (h == 1 && FlareAsk("flare.phase", pmo) == 2)
		{
			RefuseFeel(pmo, h);
			if (FlagC("rsqtr_messages", p, false)) Console.Printf("T_RIG t%d: %s refused, a lit flare is in the off hand", level.maptime, RSQTR_Region.NAMES[r]);
			return;
		}
		if (r == RSQTR_Region.POUCH) return;     // the pouch is Brutal Doom VR's: its reload reads "pouch.at" (no rig action here)
		if (r == RSQTR_Region.WHIP) { WhipPress(pmo, p, h); return; }
		if (r == RSQTR_Region.FLARE) { FlarePress(pmo, p, h); return; }
		Array<String> own;
		Owned(pmo, r, own);
		// THE WHIP AND AN UNLIT FLARE PUT ON AN EMPTY GUN HOLSTER GO TO THEIR OWN (as the saber below): the hand holding
		// one at an empty gun holster puts it home. At a full one the gun is drawn as always (the whip is no gun here,
		// HoldsGun), and the whip -- or the flare, which FnF puts back once the hand is taken -- is home.
		if (IsGunRegion(r) && Content(pmo, r) == "")
		{
			let hw = h == 0 ? p.ReadyWeapon : p.OffhandWeapon;
			if (HomeWhip(hw))
			{
				EventHandler.SendNetworkEvent("rsqtr_whip", h, 0);
				StoreDrawFeel(pmo, h, false);
				return;
			}
			if (h == 1 && FlareHolsterOn(p) && FlareAsk("flare.phase", pmo) == 1)
			{
				EventHandler.SendNetworkEvent("rsqff_back");
				StoreDrawFeel(pmo, h, false);
				return;
			}
		}
		// A SABER PUT ANYWHERE GOES TO ITS OWN HOLSTER (the owner, 10-27: "if I try to put the
		// sabers anywhere else, they just jump to their dedicated slots"). Put on an empty holster,
		// the saber goes home instead; on a holster with a gun, the gun is drawn as always and the
		// saber, out of the hand, shows in its own holster (DrawMarkers).
		// "Empty": a gun holster with nothing put in it, a saber spot with no saber of its own.
		bool spotEmpty = IsGunRegion(r) ? Content(pmo, r) == "" : own.Size() == 0;
		let offW = p.OffhandWeapon;
		if (h == 1 && spotEmpty && offW && IsSaber(offW) && IsSecondSaber(offW))
		{
			EventHandler.SendNetworkEvent("ubqs_dual_in");
			pmo.A_StartSound("rsqtr/holster", CHAN_AUTO, CHANF_LOCAL, 0.8);
			StoreDrawFeel(pmo, h, false);
			return;
		}
		let mainW = p.ReadyWeapon;
		if (h == 0 && mainW && IsSaber(mainW) && !IsSecondSaber(mainW))
		{
			int home = SaberHome();
			bool itsOwn = r == home;     // (2026-11-27, owner: "Remove the row": Saber on Hip no longer makes a hip its own)
			if (!itsOwn && spotEmpty)
			{
				EventHandler.SendNetworkEvent("rsqtr_holster", home);
				StoreDrawFeel(pmo, h, false);
				return;
			}
		}
		// EACH HAND ITS OWN SABER HOLSTER (the owner, 10-29: "offhand grip needs to store and retrieve
		// into its own hand, mainhand grip needs to do the same"). The main saber's holster answers
		// the main hand only, the second saber's the off hand only; the other hand there does nothing.
		if (IsSaberRegion(r) && ((r == SaberHome() && h != 0) || (r == SaberAway() && h != 1)))
		{
			RefuseFeel(pmo, h);
			return;
		}
		// THE SECOND SABER'S HOLSTER: the saber itself takes it out to the off hand or puts it
		// back (its ubqs_dual_out / ubqs_dual_in). The second saber is an off-hand weapon with no key of its
		// own (the owner, 11-01), so this holster is the only way it is put away and drawn.
		if (own.Size() == 1)
		{
			class<Weapon> sc = own[0];
			let sw = sc ? Weapon(pmo.FindInventory(sc)) : null;
			if (sw && IsSaber(sw) && IsSecondSaber(sw))
			{
				bool inHand = p.OffhandWeapon == sw;
				EventHandler.SendNetworkEvent(inHand ? "ubqs_dual_in" : "ubqs_dual_out");
				pmo.A_StartSound(inHand ? "rsqtr/holster" : "rsqtr/draw", CHAN_AUTO, CHANF_LOCAL, 0.8);
				StoreDrawFeel(pmo, h, !inHand);
				return;
			}
		}
		// EACH HAND ITS OWN GUN (the owner, 10-27: guns move between hands with the engine's own
		// switchhand button). The off hand puts the gun it holds on a holster, or draws a holster's
		// gun into itself; the main hand does the same for itself.
		// A GUN THAT MAY NOT GO IN IS REFUSED HERE, on the pressing machine (sound and buzz vocabulary, 11-08: a refused
		// press is only the refusal, never a store pulse first); Holster / HolsterOff keep their own check
		if (IsGunRegion(r) && (h == 0 ? HoldsGun(pmo) : OffHoldsGun(pmo)))
		{
			String rc = WouldRefuse(pmo, h, r);
			if (rc != "") { Refused(pmo, h, rc, r); return; }
		}
		if (h == 1 && IsGunRegion(r))
		{
			if (OffHoldsGun(pmo))
			{
				EventHandler.SendNetworkEvent("rsqtr_holster_off", r);
				StoreDrawFeel(pmo, h, false);
			}
			else if (Content(pmo, r) != "" || HomeGun(pmo, r, 1))
			{
				EventHandler.SendNetworkEvent("rsqtr_draw_off", r);
				StoreDrawFeel(pmo, h, true);
			}
			else EmptyRefused(pmo, h, r);
			return;
		}
		if (IsGunRegion(r))
		{
			// gun in hand: in it goes, as assignment allows (Holster); hand empty: draw what is there
			if (HoldsGun(pmo))
			{
				EventHandler.SendNetworkEvent("rsqtr_holster", r);
				StoreDrawFeel(pmo, h, false);
			}
			else if (Content(pmo, r) != "" || HomeGun(pmo, r, 0))
			{
				EventHandler.SendNetworkEvent("rsqtr_draw", r, 0);
				StoreDrawFeel(pmo, h, true);
			}
			else EmptyRefused(pmo, h, r);
			return;
		}
		String cur = HeldAs(pmo, p.ReadyWeapon);
		if (cur != "" && own.Find(cur) < own.Size())
		{
			EventHandler.SendNetworkEvent("rsqtr_holster", r);
			StoreDrawFeel(pmo, h, false);
			return;
		}
		if (own.Size() == 0)
		{
			RefuseFeel(pmo, h);
			String nh = String.Format("%s: nothing here", RSQTR_Region.NAMES[r]);
			if (FlagC("rsqtr_messages", p, false) && !Toast(pmo, "info", nh)) pmo.A_Print(nh, 0);
			return;
		}
		// a saber spot lists one saber at most (Owned): draw it
		EventHandler.SendNetworkEvent("rsqtr_draw", r, 0);
		StoreDrawFeel(pmo, h, true);
	}

	// THE WHIP HOLSTER: the whip's own hand (WhipHand) puts it away or draws it; a gun in that hand stays in the inventory
	// (as at the saber's spot). The other hand, or no whip, does nothing.
	private void WhipPress(PlayerPawn pmo, PlayerInfo p, int h)
	{
		let w = WhipOf(pmo);
		bool dbg = FlagC("rsqtr_messages", p, false);
		if (!w || h != WhipHand(pmo))
		{
			RefuseFeel(pmo, h);
			if (dbg) pmo.A_Print(!w ? "Whip: none" : "Whip: the other hand's", 0);
			return;
		}
		bool inHand = (h == 0 ? p.ReadyWeapon : p.OffhandWeapon) == w;
		EventHandler.SendNetworkEvent("rsqtr_whip", h, inHand ? 0 : 1);
		StoreDrawFeel(pmo, h, !inHand);
	}

	// THE FLARE HOLSTER: the off hand only (the flare is RSQ FnF's off-hand weapon). Empty of a flare: one comes up, unlit
	// (FnF's take); an unlit flare goes back (FnF's back); a lit one cannot go in (refused; FnF's own grip rule acts).
	private void FlarePress(PlayerPawn pmo, PlayerInfo p, int h)
	{
		bool dbg = FlagC("rsqtr_messages", p, false);
		int ph = FlareAsk("flare.phase", pmo);
		if (h != 1 || ph < 0 || ph == 2)
		{
			RefuseFeel(pmo, h);
			if (dbg) Console.Printf("T_RIG flare holster t%d: refused (hand %d, flare %d)", level.maptime, h, ph);
			return;
		}
		if (ph == 1)
		{
			EventHandler.SendNetworkEvent("rsqff_back");
			StoreDrawFeel(pmo, h, false);
			if (dbg) Console.Printf("T_RIG flare holster t%d: the unlit flare goes back", level.maptime);
			return;
		}
		if (FlareAsk("flare.count", pmo) <= 0)
		{
			RefuseFeel(pmo, h);
			// obeys Messages like the other short lines (2026-11-16, owner: "Hide with Messages off"); the refusal buzz stays
			if (FlagC("rsqtr_messages", p, false) && !Toast(pmo, "ammo", "No flares left")) pmo.A_Print("No flares left", 1);
			return;
		}
		EventHandler.SendNetworkEvent("rsqff_take");
		StoreDrawFeel(pmo, h, true);
		if (dbg) Console.Printf("T_RIG flare holster t%d: a flare drawn into the off hand", level.maptime);
	}

	// The sphere's skin (MODELDEF RSQTR_Marker): A blue idle, B green with a hand inside, C-E
	// profiles 2-4 orange, purple, yellow.
	// A stored gun's ammo: 0 green (half a magazine or more), 1 yellow (low, or empty with rounds to reload),
	// 2 red (nothing at all), -1 a gun with no ammo. A gun with a magazine counts its magazine (as RSQ Gun Cards).
	static int AmmoState(Weapon w)
	{
		if (!w || !w.Ammo1) return -1;
		bool mag = w.Ammo2 && w.Ammo2 != w.Ammo1;
		let lo = mag ? w.Ammo2 : w.Ammo1;
		int have = lo.Amount, cap = max(1, lo.MaxAmount);
		int spare = mag ? w.Ammo1.Amount : 0;
		if (have <= 0) return spare > 0 ? 1 : 2;
		return have * 2 >= cap ? 0 : 1;
	}

	// UTILITY PLACES HAVE THEIR OWN COLOUR (owner 11-05 01:07 "utility and off-limit holsters a different colour that we
	// are not using yet"): every place no gun can be holstered in (grenade, keyring, sabers, whip, flare, pouch, FnF's pocket
	// and clip, the cigarette pocket) is magenta FF00FF while idle, whatever the profile -- the colour farthest from the six
	// in use (CIEDE2000 16.7 over a dark wall, drawn as the additive wire is; tools/gen_cb_skins.py). A hand inside is the
	// same "inside" colour as a gun holster's. Frame U (20).
	const STOWED_SPHERE = 0.4;
	// the rules' ring flashes (MODELDEF RSQTR_Marker / RSQTR_ItemMarker frames Y, Z): red (refused), white (freed)
	const FRAME_RED = 24;
	const FRAME_WHITE = 25;
	// THE EMPTY LIGHT PULSES SLOWLY (owner 11-08, not colour alone): the red "empty" ammo light (a holster's, the pouch's)
	// swells and fades once a second (smooth, never off: 0.25 .. 1 of its alpha), where it blinked on and off every 8 tics.
	const PULSE_TICS = 35;
	static double EmptyPulse() { return 0.625 + 0.375 * cos(level.maptime * 360.0 / PULSE_TICS); }

	// THE AMMO ARC (Report rec 7, not colour alone): a thin wire arc round a full gun holster's ammo light, its length how
	// full the gun is, in the light's own colour. The measure is AmmoState's: the magazine (Ammo2) for a gun that has one,
	// else Ammo1, against its MaxAmount -- green is half or more of it, yellow less. 12 steps (models/rsqtr/rtarc01..12.obj,
	// tools/gen_ammoarc.py): 0 only when empty (no arc), 12 (the closed circle) only when full, else the nearest twelfth.
	// It shows exactly when a gun holster's light shows (pip[r] visible, so Holster Rings and Ammo Light rule it), at its
	// alpha, and is turned to the eyes as the rule picture is (DrawRulePic). Local, never in play.
	const ARC_R = 0.40;            // the arc's radius, in holster radii (the light is 0.26, the holster's ring 1.0)
	const ARC_STEPS = 12;
	static double AmmoFrac(Weapon w)
	{
		if (!w || !w.Ammo1) return -1;
		bool mag = w.Ammo2 && w.Ammo2 != w.Ammo1;
		let lo = mag ? w.Ammo2 : w.Ammo1;
		return clamp(double(lo.Amount) / max(1, lo.MaxAmount), 0.0, 1.0);
	}
	static int ArcStep(double f)
	{
		if (f <= 0) return 0;
		if (f >= 1) return ARC_STEPS;
		return clamp(int(round(f * ARC_STEPS)), 1, ARC_STEPS - 1);
	}
	private void DrawAmmoArc(PlayerPawn pmo, PlayerInfo p, int r, Vector3 at, double rad, Weapon pw)
	{
		let q = pip[r];
		double f = (pw && q && !q.bINVISIBLE) ? AmmoFrac(pw) : -1;
		int step = f >= 0 ? ArcStep(f) : 0;
		bool show = f >= 0 && step > 0 && (q.frame == 0 || q.frame == 1);
		if (FlagC("rsqtr_messages", p, false))
		{
			int lg = f >= 0 ? step + 1 : 0;
			if (lg != ammoArcLog[r])
			{
				if (f >= 0) Console.Printf("T_AMMOARC t%d %s: %s fraction %.3f step %d/%d %s", level.maptime, RSQTR_Region.NAMES[r], pw.GetClassName(), f, step, ARC_STEPS,
					!show ? "(no arc)" : q.frame == 0 ? "green" : "yellow");
				else Console.Printf("T_AMMOARC t%d %s: hidden", level.maptime, RSQTR_Region.NAMES[r]);
			}
			ammoArcLog[r] = lg;
		}
		if (!show) { if (ammoArc[r]) ammoArc[r].bINVISIBLE = true; return; }
		bool fresh = !ammoArc[r];
		if (fresh) ammoArc[r] = Actor.Spawn("RSQTR_AmmoArc", at);
		let c = ammoArc[r];
		if (!c) return;
		// turned to the eyes, upright as you see them: DrawRulePic's eye, yaw, pitch and roll (rig frames 11-08)
		double u = RSQTR_Body.Upm(), ps = RSQTR_Body.Ps();
		Vector3 eye = (pmo.pos.xy, pmo.HmdPosition.y > 0.3 ? RSQTR_Body.RoomFloor(pmo) + RSQTR_Body.EyeUnits(pmo, pmo.HmdPosition.y) : pmo.player.viewz);
		double ha = pmo.angle, hp = pmo.pitch;
		Vector3 hu = (sin(hp) * cos(ha), sin(hp) * sin(ha), cos(hp));
		Vector3 d = eye - at;
		double yaw = atan2(d.y, d.x);
		double pit = -atan2(d.z * ps, max(0.001, d.xy.Length()));
		Vector3 n = (cos(pit) * cos(yaw), cos(pit) * sin(yaw), -sin(pit));
		Vector3 u0 = (sin(pit) * cos(yaw), sin(pit) * sin(yaw), cos(pit));
		Vector3 up = hu - n * (hu dot n);
		double rl = 0;
		if (up.Length() > 0.01) { up = up.Unit(); rl = RULE_ROLL_SIGN * atan2((u0 cross up) dot n, u0 dot up); }
		RSQTR_Carry.Put(c, at);
		c.angle = yaw; c.pitch = pit; c.roll = rl;
		if (fresh) c.ClearInterpolation();
		c.frame = (q.frame == 1 ? ARC_STEPS : 0) + step - 1;   // MODELDEF: A-L green, M-X yellow
		double s = ARC_R * rad * u;
		c.Scale = (s, s);
		c.Alpha = q.Alpha;
		c.bINVISIBLE = false;
	}
	static int MarkerFrame(bool inside, int prof, bool util = false)
	{
		static const int IDLE[] = { 0, 2, 3, 4 };
		prof = clamp(prof, 1, 4);
		if (util && !inside) return 20;
		return inside ? 1 : IDLE[prof - 1];
	}

	// ---- RIG CLUTTER (owner 2026-11-08, design/PARKED.md "Rig clutter") ----------------
	// What is DRAWN only: grab zones, presses and overlap rules are unchanged. Local (this machine's rings).
	//   1. ONLY WHAT THE HAND CAN USE: a ring shows to a hand only if a grip / Use by THAT hand there would do something
	//      today (holster, draw, swap, take an item, put an item home; a refusal is not doing something).
	//      HandActs mirrors Press (and WhipPress, FlarePress, WouldRefuse), the keyring's key grab (keyring.zs
	//      KeysTick), FnF's pocket and clip (its own grips, handler.zs / torch.zs Hands) and the cigarette pocket (cig.zs).
	//      A ring shown to either hand shows: the stronger of the two hands' alphas.
	//   2. ONE RING AT A TIME: of the rings a hand can act on, the nearest (centre) keeps today's alpha; the others draw at
	//      RING_FAR of it.
	//   4. "ALWAYS" ONLY WHILE SETTING UP: Holster Rings "Always" (2) is Hand Nearby (1) unless Move Holsters by Hand is on.
	// Move Holsters by Hand on: 1 and 2 are off, every ring as before (it forces "Always" as before). The rule flashes,
	// the struggle hint and the ghost hand's ring are laid over the result as before.
	// Ring keys: a rig place 0 .. N-1, FnF's pocket N, its clip N + 1, the cigarette pocket N + 2.
	const RING_FAR = 0.35;
	const RK_FNF = RSQTR_Region.N;
	const RK_CIG = RSQTR_Region.N + 2;
	const RK_N = RSQTR_Region.N + 3;
	private transient bool ringActs[2 * RK_N];
	private transient int ringNear[2];
	private transient bool ringFilter;
	private transient Vector3 fnfAt[2];
	private transient double fnfRad[2];
	private transient String clutSaid[2];

	// Holster Rings as drawn: 0 never, 1 hand nearby, 2 always -- "Always" only while Move Holsters by Hand is on (4)
	static int RingMode(PlayerInfo p)
	{
		if (Flag("rsqtr_edit", p, false)) return 2;
		return min(Opt("rsqtr_markers", p, 1), 1);
	}
	// today's alpha for one hand (DrawMarkers' rule before 11-08, per hand). A sphere starts showing when a hand comes within
	// SHOW_FAR of its radius; THE SHOULDERS only within SHOULDER_SHOW_FAR (owner 2026-12-16 15:16: "i can't bring aim down a
	// rifle without a big blue sphere overtaking my head from the shoulder ovals ... not have them light up as
	// sensitively": a rifle's cheek weld puts a hand 0.2-0.3 m from the shoulder's centre, inside 2.5 x its 0.14). Only the
	// showing changes; a grip there holsters and draws exactly as before.
	const SHOW_FAR = 2.5;
	const SHOULDER_SHOW_FAR = 1.2;
	static double HandAlpha(int mode, double d, double rad, bool inside, int key = -1)
	{
		if (mode <= 0) return 0;
		if (mode >= 2) return inside ? 0.7 : 0.25;
		double far = (key == 4 || key == 5) ? SHOULDER_SHOW_FAR : SHOW_FAR;
		if (inside) return 0.7;
		if (d >= rad * far) return 0;
		return 0.35 * clamp(1.0 - (d - rad) / (rad * (far - 1.0)), 0.0, 1.0);
	}
	// the ring's alpha from both hands, rules 1 and 2 applied (insideMask: bit h, hand h is inside it)
	double RingAlpha(PlayerPawn pmo, int mode, int key, Vector3 at, double rad, int insideMask, bool filtered = true)
	{
		double a = 0;
		for (int h = 0; h < 2; h++)
		{
			double ah = HandAlpha(mode, RSQTR_Body.RoomMetres(RSQTR_Body.Hand(pmo, h), at), rad, (insideMask & (1 << h)) != 0, key);
			if (ringFilter && filtered)
			{
				if (!ringActs[h * RK_N + key]) ah = 0;
				else if (ringNear[h] != key) ah *= RING_FAR;
			}
			a = max(a, ah);
		}
		return a;
	}

	static bool HasKeys(PlayerPawn pmo)
	{
		for (let it = pmo.Inv; it; it = it.Inv) if (it is "Key" && it.Amount > 0) return true;
		return false;
	}

	// Would a grip / Use by hand h at rig place r do something today? Press's own tests, in Press's order.
	// gunKnown: what HoldsGun (h 0) / OffHoldsGun (h 1) answers now, 1 or 0, when the caller has it (ClutterPass asks every
	// place of a hand in a row, and HoldsGun walks the whole inventory for the empty hand: performance, 2026-11-27); -1
	// works it out here, as before.
	bool HandActs(PlayerPawn pmo, PlayerInfo p, int h, int r, int gunKnown = -1)
	{
		// THE KEYRING is no holster (never hovered outside Move Holsters by Hand): its grip is keyring.zs's key grab,
		// with Keys Open Doors on, a key carried and the keys on the ring
		if (r == RSQTR_Region.KEYRING)
		{
			let kr = RSQTR_Keyring(RSQTR_CvKeep.Handler("RSQTR_Keyring"));
			return RegionLive(pmo, r) && FlagC("rsqtr_key_doors", p, false) && HasKeys(pmo) && (!kr || kr.keysIn == 0);
		}
		if (!RegionLive(pmo, r)) return false;
		// with the cigarette out a press at a place that is no gun holster only ends the cigarette
		if (RSQTR_Cig.IsOut(pmo.PlayerNumber()) && !IsGunRegion(r)) return false;
		if (IsGrenadeRegion(r))
		{
			if (h == 1) return false;      // the main hand's alone (2026-12-14 17:22; the open launcher's load is BD22 VR's own)
			String nw = NadeW();
			bool inHand = p.ReadyWeapon && nw != "" && p.ReadyWeapon.GetClassName() == Name(nw);
			return inHand || GrenadesNow(pmo) > 0;
		}
		if (h == 1 && FlareAsk("flare.phase", pmo) == 2) return false;      // a lit flare: refused everywhere
		bool gunIn = gunKnown >= 0 ? gunKnown == 1 : (h == 0 ? HoldsGun(pmo) : OffHoldsGun(pmo));
		// THE POUCH: no rig action; Brutal Doom 22 VR's reload reads "pouch.at" for either hand. Shown while the main hand's
		// gun has reserve there (SpotHolds), to both hands: which hand its reload asks for is BD22 VR's
		if (r == RSQTR_Region.POUCH) return SpotHolds(pmo, p, r);
		if (r == RSQTR_Region.WHIP) return WhipOf(pmo) && h == WhipHand(pmo);
		if (r == RSQTR_Region.FLARE)
		{
			int ph = FlareAsk("flare.phase", pmo);
			if (h != 1 || ph < 0 || ph == 2) return false;
			return ph == 1 || FlareAsk("flare.count", pmo) > 0;
		}
		Array<String> own;
		Owned(pmo, r, own);
		if (IsGunRegion(r) && Content(pmo, r) == "")
		{
			let hw = h == 0 ? p.ReadyWeapon : p.OffhandWeapon;
			if (HomeWhip(hw)) return true;                                                      // the whip goes home
			if (h == 1 && FlareHolsterOn(p) && FlareAsk("flare.phase", pmo) == 1) return true;  // the unlit flare goes home
		}
		bool spotEmpty = IsGunRegion(r) ? Content(pmo, r) == "" : own.Size() == 0;
		let offW = p.OffhandWeapon;
		if (h == 1 && spotEmpty && offW && IsSaber(offW) && IsSecondSaber(offW)) return true;
		let mainW = p.ReadyWeapon;
		if (h == 0 && mainW && IsSaber(mainW) && !IsSecondSaber(mainW))
		{
			bool itsOwn = r == SaberHome();     // (2026-11-27, owner: "Remove the row", as Press)
			if (!itsOwn && spotEmpty) return true;
		}
		if (IsSaberRegion(r) && ((r == SaberHome() && h != 0) || (r == SaberAway() && h != 1))) return false;
		if (own.Size() == 1)
		{
			class<Weapon> sc = own[0];
			let sw = sc ? Weapon(pmo.FindInventory(sc)) : null;
			if (sw && IsSaber(sw) && IsSecondSaber(sw)) return true;
		}
		if (IsGunRegion(r))
		{
			if (gunIn) return WouldRefuse(pmo, h, r) == "";          // in it goes, or a swap / sent home
			if (Content(pmo, r) != "" || HomeGun(pmo, r, h)) return true;   // a draw (or its own gun from the Wheel)
			// (2026-11-27, owner: "Remove the hold": an empty hand at an empty holster that is a gun's is only refused, so no ring)
			return false;
		}
		// a saber spot, the main hand: its saber goes in, or the saber there is drawn
		String cur = HeldAs(pmo, p.ReadyWeapon);
		if (cur != "" && own.Find(cur) < own.Size()) return true;
		return own.Size() > 0;
	}

	// Once a tic, before any ring is drawn: what each hand can act on, and the nearest of those to each hand.
	private void ClutterPass(PlayerPawn pmo, PlayerInfo p)
	{
		ringFilter = !FlagC("rsqtr_edit", p, false);
		// FnF's pocket and clip, as FnF publishes them (DrawFnFMarkers draws them from here)
		let svc = RSQTR_Lookup.Find("RSQFF_Service").Next();
		double by = BodyYaw(pmo);
		static const String ZX[] = { "pocket.x", "clip.x" };
		static const String ZY[] = { "pocket.y", "clip.y" };
		static const String ZZ[] = { "pocket.z", "clip.z" };
		static const String ZR[] = { "pocket.r", "clip.r" };
		for (int k = 0; k < 2; k++)
		{
			fnfRad[k] = 0;
			if (!svc) continue;
			double x = svc.GetDouble(ZX[k], "", 0, by, pmo);
			double rr = svc.GetDouble(ZR[k], "", 0, by, pmo);
			if (x >= 1e8 || rr <= 0 || rr >= 1e8) continue;
			fnfAt[k] = (x, svc.GetDouble(ZY[k], "", 0, by, pmo), svc.GetDouble(ZZ[k], "", 0, by, pmo));
			fnfRad[k] = rr;
		}
		let cig = RSQTR_Cig.Get();
		bool cigOn = cig && FlagC("rsqtr_cig", p, false);
		int n = pmo.PlayerNumber();
		bool dbg = FlagC("rsqtr_messages", p, false);
		// WHAT EACH HAND CAN ACT ON IS WORKED OUT ONLY WHEN IT CAN HAVE CHANGED (performance, 2026-11-27: measured on the rig in
		// a fight with the full load order, this pass was 2.7 ms of the Rig's 4.3 ms a tic -- HandActs runs every holster rule
		// for both hands at every place). Its answers depend on what the hands hold, what the holsters hold, the counts and
		// phases below; ClutterSig sums them up, and HandActs runs again only when that changes, and at least every
		// CLUTTER_REFRESH tics (anything the sig does not see: another mod claiming a place, a setting). The nearest place
		// is still measured every tic.
		// (12-22: the sum itself walks the inventory twice and joins thirty words: every 4th tic, at once when a hand changes)
		bool look = clutSig == "" || (level.maptime & 3) == 0 || clutR != p.ReadyWeapon || clutO != p.OffhandWeapon || clutP != p.PendingWeapon;
		clutR = p.ReadyWeapon; clutO = p.OffhandWeapon; clutP = p.PendingWeapon;
		String sig = look ? ClutterSig(pmo, p, cig, cigOn) : clutSig;
		bool fresh = sig != clutSig || level.maptime >= clutNext || level.maptime < clutTic;
		if (fresh)
		{
			clutSig = sig; clutTic = level.maptime; clutNext = level.maptime + CLUTTER_REFRESH;
			for (int h = 0; h < 2; h++)
			{
				String said = "";
				// what this hand holds, once for all its places (HandActs' gunKnown; nothing here changes it)
				int gunK = (h == 0 ? HoldsGun(pmo) : OffHoldsGun(pmo)) ? 1 : 0;
				for (int key = 0; key < RK_N; key++)
				{
					bool acts = false;
					if (key < RSQTR_Region.N)
						acts = !RSQTR_Region.Retired(key) && HandActs(pmo, p, h, key, gunK);
					else if (key < RK_CIG)
					{
						int k = key - RK_FNF;
						// FnF's grips are the off hand's. The pocket: no flare in the hand and one carried -> take; an unlit one in the
						// hand -> back; a lit one -> nothing. The clip: the flashlight comes out, or goes back (always one or the other).
						if (h == 1 && fnfRad[k] > 0)
						{
							int ph = FlareAsk("flare.phase", pmo);
							acts = k == 1 || ph == 1 || (ph == 0 && FlareAsk("flare.count", pmo) > 0);
						}
					}
					else if (cigOn && h == 0)
					{
						// the cigarette pocket (cig.zs): the main hand's grip takes one (none out, one left) or puts the one in the hand back
						int ph = cig.phase[n];
						acts = (ph == RSQTR_Cig.PH_NONE && RSQTR_Cig.Packs(pmo) > 0) || ph == RSQTR_Cig.PH_HAND;
					}
					ringActs[h * RK_N + key] = acts;
					if (acts && dbg) said = said .. " " .. RingName(key);
				}
				if (dbg && said != clutSaid[h])
				{
					Console.Printf("T_CLUTTER t%d %s hand (kind %d) can act on:%s%s", level.maptime, h ? "off" : "main", h == 0 ? (HoldsGun(pmo) ? 1 : HandKind(pmo, 0)) : HandKind(pmo, 1),
						said == "" ? " nothing" : said, ringFilter ? "" : " (Move Holsters by Hand: every ring shown)");
					clutSaid[h] = said;
				}
			}
		}
		for (int h = 0; h < 2; h++)
		{
			Vector3 hp = RSQTR_Body.Hand(pmo, h);
			double best = 1e9;
			ringNear[h] = -1;
			for (int key = 0; key < RK_N; key++)
			{
				if (!ringActs[h * RK_N + key]) continue;
				Vector3 at;
				if (key < RSQTR_Region.N) at = drawAt[key];      // (DrawMarkers worked every place out before this pass)
				else if (key < RK_CIG) at = fnfAt[key - RK_FNF];
				else at = cig.Pocket(pmo);
				double d = RSQTR_Body.RoomMetres(hp, at);
				if (d < best) { best = d; ringNear[h] = key; }
			}
		}
	}
	const CLUTTER_REFRESH = 35;
	private transient String clutSig;
	private transient Weapon clutR, clutO, clutP;
	private transient int clutTic, clutNext;
	// everything HandActs' answers turn on that can change from one tic to the next, as one string
	String ClutterSig(PlayerPawn pmo, PlayerInfo p, RSQTR_Cig cig, bool cigOn)
	{
		int n = pmo.PlayerNumber();
		String s = String.Format("%s|%s|%s|%s|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d",
			p.ReadyWeapon ? p.ReadyWeapon.GetClassName() : 'none', p.OffhandWeapon ? p.OffhandWeapon.GetClassName() : 'none',
			(p.PendingWeapon != WP_NOCHANGE && p.PendingWeapon) ? p.PendingWeapon.GetClassName() : 'none', offNext[n],
			pmo.health > 0, GrenadesNow(pmo), AxePool(pmo), HasKeys(pmo), cigOn ? cig.phase[n] : -1, cigOn ? RSQTR_Cig.Packs(pmo) : -1,
			RSQTR_Cig.IsOut(n), FlareAsk("flare.phase", pmo), FlareAsk("flare.count", pmo),
			(p.ReadyWeapon && p.ReadyWeapon.Ammo1) ? p.ReadyWeapon.Ammo1.Amount : -1);
		int nw = 0;
		for (let it = pmo.Inv; it; it = it.Inv) if (it is "Weapon") nw++;
		s = s .. "|" .. nw .. "|" .. ringFilter;
		for (int r = 0; r < RSQTR_Region.N; r++) s = s .. "|" .. lastPut[n * RSQTR_Region.N + r] .. ":" .. lockCls[n * RSQTR_Region.N + r];
		s = s .. "|" .. (sawMount[n] ? 1 : 0);     // (2026-11-27: the ShieldSaw's mount changes what the off hand does at its shoulder)
		return s;
	}
	static String RingName(int key)
	{
		if (key < RSQTR_Region.N) return "[" .. RSQTR_Region.NAMES[key] .. "]";
		if (key == RK_FNF) return "[FnF pocket]";
		if (key == RK_FNF + 1) return "[FnF clip]";
		return "[Cigarette pocket]";
	}

	// ---- what you see ------------------------------------------------------------------
	// EVERY PLACE'S CENTRE, WORKED OUT ONCE FOR THE RINGS (performance, 2026-11-27): DrawMarkers' own loop and ClutterPass's
	// nearest ring each asked RegionAt for the same places, up to 40 times a tic (each a body point: the scale, the neck,
	// the view, four cvars). Filled at the top of DrawMarkers; nothing from there to the end of DrawMarkers moves a place
	// (the body turned this tic already, the pouch's reach and a carried place in Move Holsters by Hand were set in the
	// hand loop before it, and the events sent act next tic), so every read is what RegionAt would answer there.
	private transient Vector3 drawAt[RSQTR_Region.N];

	// ---- THE HOLSTERS ON THE BODY (2026-12-24; rsqav/handler.zs Holsters places them and the guns in them, this side says what is where) ----------
	private transient bool wornNow[RSQTR_Region.N];      // this place's gun is in a holster of the body's this tic: the body places it
	private transient int wornFit[RSQTR_Region.N];
	private transient int wornDrawn;                     // level.maptime + 1 of the last DrawMarkers
	private transient RSQAV_Handler wornAv;
	private RSQAV_Handler WornBody() { if (!wornAv) wornAv = RSQAV_Handler(RSQTR_CvKeep.Handler("RSQAV_Handler")); return wornAv; }
	private bool WornAt(PlayerPawn pmo, int r) { let b = WornBody(); return b && IsGunRegion(r) && b.HolstersOn(pmo); }
	bool Seated() { return body && body.seatOn; }
	bool WornReady(PlayerInfo p) { return wornDrawn == level.maptime + 1; }
	// which side of the body place r is on: 1 the left, -1 the right (a left-hander's layout is the mirror)
	double WornSide(PlayerPawn pmo, int r) { Settings(pmo.player); return cL[r] > 0 ? 1 : -1; }
	// the body's holster (0 right hip, 1 left hip, 2 right chest, 3 left chest, 4 the back) of a place, and the other way about; -1 none
	int WornMount(PlayerPawn pmo, int r)
	{
		if (r == 4 || r == 5) return 4;
		if (r != 0 && r != 1 && r != 6 && r != 7) return -1;
		return (r >= 6 ? 2 : 0) + (WornSide(pmo, r) > 0 ? 1 : 0);
	}
	int WornRegion(PlayerPawn pmo, int m)
	{
		static const int A[] = { 0, 0, 6, 6, 4 };
		for (int k = 0; k < 2; k++) if (WornMount(pmo, A[m] + k) == m && RegionLive(pmo, A[m] + k)) return A[m] + k;
		return -1;
	}
	bool HandIsAt(int r) { return hoverR[0] == r || hoverR[1] == r; }
	RSQTR_Icon WornIcon(int r) { return wornNow[r] && icon[r] && !icon[r].bINVISIBLE ? RSQTR_Icon(icon[r]) : null; }
	// too long for the moulded holster: it hangs on the lock. A pack that gives true lengths (RSQTRFIT's twelfth number) is taken at its word, else its shape
	bool WornBig(int r)
	{
		if (!WornIcon(r) || wornFit[r] < 0) return false;
		let f = GetFit(); int at = wornFit[r];
		return f.real[at] > 0 ? f.real[at] > 0.30 : f.squat[at] < 0.5;
	}
	// how long it is drawn and half how thick, metres. where: 0 a hip, 1 the chest, 2 the back
	double, double WornSize(int r, int where)
	{
		let f = GetFit(); int at = wornFit[r]; let p = players[consoleplayer];
		double real = f.real[at], m = where == 2 ? NumC('rsqtr_icon_back_m', p, 0.70) : !WornBig(r) ? 0.25 : where == 1 ? 0.40 : 0.62;
		if (real > 0) m = min(m, real);
		if (where == 2 && f.squat[at] > 0.7) m = min(m, 0.25);
		m *= NumC('rsqtr_icon_scale', p, 1.0);
		return m, real > 0 && f.thick[at] > 0 ? f.thick[at] * m / real * 0.5 : m * 0.07;
	}
	void WornPut(int r, Vector3 at, double metres, double a, double pt, double rl)
	{
		let ic = WornIcon(r);
		if (!ic) return;
		ic.bINTERPOLATEANGLES = true;       // it turns with the piece it hangs on, which does
		ic.Place(at);
		ic.Fit(metres, 0.28, a, pt, rl, wornFit[r]);
		// a model that is whole and true (CorrectPixelStretch) but not about its own middle: the way to its middle in the map, its height over the stretch
		ic.tall = ic.hasOff && ic.cOff != (0, 0, 0);
		if (ic.tall)
		{
			Vector3 F, L, U;
			[F, L, U] = RSQTR_Fit.Basis(ic.angle, ic.pitch, ic.roll);
			Vector3 d = F * ic.cOff.x + L * ic.cOff.y + U * ic.cOff.z;
			RSQTR_Carry.Put(ic, at - (d.x, d.y, d.z / RSQTR_Body.Ps()));
		}
	}
	// the same on RS Engine's own body (rsqav/enginebody.zs): placed in holster m's own frame, centimetres, and the engine draws it on the bone. `cm`: centimetres a map unit
	void WornHang(int r, Service sv, int m, Vector3 at, double metres, double a, double pt, double rl, double cm, PlayerPawn pmo)
	{
		let ic = WornIcon(r);
		if (!ic) return;
		ic.bINTERPOLATEANGLES = false;      // (its angles are the holster's, and stand still)
		ic.placed = pmo.pos; ic.hasOff = false; ic.tall = false;
		ic.Fit(metres, 0.28, a, pt, rl, wornFit[r]);
		if (ic.hasOff)
		{
			Vector3 F, L, U;
			[F, L, U] = RSQTR_Fit.Basis(ic.angle, ic.pitch, ic.roll);
			at -= (F * ic.cOff.x + L * ic.cOff.y + U * ic.cOff.z) * cm;
		}
		ic.hung = sv.GetInt("hang", String.Format("%.4f %.4f %.4f", at.x, at.y, at.z), m, pmo.PlayerNumber(), ic) != 0;
	}
	// how far a hand is from place r: from where it is on his own body, or from the holster he sees, whichever is nearer
	private double WornNear(PlayerPawn pmo, int r, Vector3 hp, double d)
	{
		let b = WornBody();
		if (!b) return d;
		if (r == 0 || r == 1 || r == 6 || r == 7)
		{
			bool ok; Vector3 g;
			[ok, g] = b.WornGrip(pmo, WornMount(pmo, r));
			return ok ? min(d, RSQTR_Body.RoomMetres(hp, g)) : d;
		}
		if (r == 4 || r == 5) return d;
		bool belted; Vector3 on;
		[belted, on] = BeltAt(pmo, r);
		if (belted) return RSQTR_Body.RoomMetres(hp, on);         // he takes it where he sees it, and nothing is left in the air beside him
		return min(d, RSQTR_Body.RoomMetres(hp, ShownAt(pmo, r)));
	}
	// where a place that is not a gun's is drawn: on the belt he sees, which stands back from under his eyes as he looks down
	// ON THE ARMOUR ITSELF (2027-01-01; rsqav/handler.zs BeltAt): the sabers, the whip and the flare or its gun, while each is where it was given (a place he has moved himself is his, and stays where he put it)
	private bool AtDefault(int r)
	{
		return abs(cF[r] - RSQTR_Region.DF[r]) < 0.006 && abs(abs(cL[r]) - abs(RSQTR_Region.DL[r])) < 0.006 && abs(cU[r] - RSQTR_Region.DU[r]) < 0.006;
	}
	bool, Vector3 BeltAt(PlayerPawn pmo, int r, int thing = -1)
	{
		if (thing < 0) thing = r == RSQTR_Region.SABER_L || r == RSQTR_Region.SABER_R ? 0 : r == RSQTR_Region.FLARE ? 1 : r == RSQTR_Region.WHIP ? 2 : -1;
		if (thing < 0 || (editHand >= 0 && editRegion == r)) return false, (0, 0, 0);
		let b = WornBody();
		if (!b) return false, (0, 0, 0);
		Settings(pmo.player);
		if (!AtDefault(r)) return false, (0, 0, 0);
		bool ok; Vector3 at;
		[ok, at] = b.BeltAt(pmo, thing, cL[r] > 0 ? 1 : -1);
		return ok, at;
	}
	Vector3 ShownAt(PlayerPawn pmo, int r)
	{
		bool belted; Vector3 on;
		[belted, on] = BeltAt(pmo, r);
		if (belted) return on;
		Vector3 at = RegionAt(pmo, r);
		let b = WornBody();
		return b && !(editHand >= 0 && editRegion == r) ? at + b.LookShift(pmo) : at;
	}
	// A soft ring at each region while a hand is near it (or always, rsqtr_markers 2),
	// green with the hand inside; and the weapon last holstered there, as its own
	// pickup sprite, hanging at the region.
	private void DrawMarkers(PlayerPawn pmo, PlayerInfo p)
	{
		int mode = RingMode(p);
		for (int r = 0; r < RSQTR_Region.N; r++) if (!RSQTR_Region.Retired(r)) drawAt[r] = IsGunRegion(r) ? RegionAt(pmo, r) : ShownAt(pmo, r);
		wornDrawn = level.maptime + 1;
		ctOn = true; ctPmo = pmo;
		for (int r = 0; r < RSQTR_Region.N; r++) ctOk[r] = false;
		ClutterPass(pmo, p);
		bool icons = FlagC("rsqtr_icons", p, true);
		for (int r = 0; r < RSQTR_Region.N; r++)
		{
			if (RSQTR_Region.Retired(r)) continue;
			Vector3 at = drawAt[r];
			double rad = RegionRadius(p, r);
			// (the hands' nearest distance was worked out here and never used: gone, performance 2026-11-27)
			// (the keyring is hovered only in edit mode; outside it, "inside" is a hand within its sphere)
			int inMask = 0;
			for (int h = 0; h < 2; h++)
				if (hoverR[h] == r || (r == RSQTR_Region.KEYRING && RSQTR_Body.RoomMetres(RSQTR_Body.Hand(pmo, h), at) <= rad)) inMask |= 1 << h;
			bool inside = inMask != 0;
			bool live = RegionLive(pmo, r);
			double a = live ? RingAlpha(pmo, mode, r, at, rad, inMask) : 0;
			// AN ITEM STOWED IN IT IS NOT GHOSTED (owner 11-05 01:07 "holstered models are like, see through?"): the additive
			// sphere drawn through the solid item washed it out, so a place showing its item (last tic's: a gun or saber, the
			// coiled whip, a flare, the grenade, the pouch) draws its sphere at STOWED_SPHERE of the alpha.
			// (not the pouch: its 0.11 sphere is far larger than the 10 cm pouch and is meant to be seen)
			// ON THE BODY: no ring in the air at a holster you can see (its lamp says a hand is there), unless asked for, or while the places are being moved
			bool worn = WornAt(pmo, r);
			wornNow[r] = false;
			double lampA = a;
			if (worn && mode < 2 && !FlagC('rsqav_holster_rings', p, false)) a = 0;
			bool holds = r != RSQTR_Region.POUCH && ((icon[r] && !icon[r].bINVISIBLE) || (IsGrenadeRegion(r) && nadeShow && !nadeShow.bINVISIBLE));
			if (holds) a *= STOWED_SPHERE;
			// RULES SHOWN (11-08): a first fit, a refusal or a freed holster flashes the ring (with Holster Rings on) and
			// shows a gun's picture above it
			double rf = RuleFade(r);
			bool ringFlash = rf > 0 && mode > 0 && !(worn && mode < 2 && !FlagC('rsqav_holster_rings', p, false));
			if (ringFlash) a = max(a, rf);
			if (live && StruggleShows(r) && !(worn && mode < 2)) a = 1.0;      // HELP AFTER REPEATED FAILURE (11-08): full, even with Holster Rings Never
			DrawRulePic(pmo, r, at, rad, rf);
			// NOT BY COLOUR ALONE (11-08): an item spot is a wire diamond (RSQTR_ItemMarker), a gun holster the wire sphere
			Name mk = IsGunRegion(r) ? 'RSQTR_Marker' : 'RSQTR_ItemMarker';
			if (marker[r] && marker[r].GetClassName() != mk) { marker[r].Destroy(); marker[r] = null; }
			if (a > 0.01)
			{
				if (!marker[r]) marker[r] = Actor.Spawn(mk, at);
				let m = marker[r];
				if (m)
				{
					RSQTR_Carry.Put(m, at);
					m.bINVISIBLE = false;
					m.Alpha = clamp(a, 0.0, 1.0);
					// THE PROFILE IN USE SHOWS IN THE COLOUR (the owner, 10-27): idle blue, orange,
					// purple or yellow for profiles 1-4, green with a hand inside. Not by colour
					// alone: a sphere with a hand in it is also brighter and a size larger.
					double s = rad * RSQTR_Body.Upm() * (inside ? 1.15 : 1.0);   // the wireframe sphere has radius 1.0
					m.frame = MarkerFrame(inside, OptC("rsqtr_profile_active", p, 1), !IsGunRegion(r));
					if (ringFlash)
					{
						s *= 1.0 + 0.25 * rf;
						m.frame = ruleKind[r] == RULE_REFUSE ? FRAME_RED : ruleKind[r] == RULE_FREE ? FRAME_WHITE : MarkerFrame(true, 1);
					}
					m.Scale = (s, s);
				}
			}
			else if (marker[r]) marker[r].bINVISIBLE = true;

			// THE AMMO LIGHT (owner 2026-10-31, "holster ammo"): with the ring showing, a full holster has a small
			// sphere in its middle: green half full or more, yellow low or needing a reload, red empty. Not by
			// colour alone: an empty one is smaller and blinks.
			String inIt = "";
			Weapon pw = null;
			if (live && IsGunRegion(r)) { [inIt, pw] = ContentGun(pmo, r); }     // (pw: GunFor(inIt), as before)
			int nades = (live && IsGrenadeRegion(r)) ? GrenadesNow(pmo) : -1;
			// RED AT NONE (2026-11-27, rig check round 2 TacticalRig #30): with none left the spot does nothing, so the
			// clutter filter (ringFilter) hid its ring, and the light went with it: a hand near an empty spot saw nothing,
			// never the red. The grenade spot's light follows the hand's nearness alone (the ring's own alpha unfiltered).
			double la = (nades >= 0 && live) ? max(a, RingAlpha(pmo, mode, r, at, rad, inMask, false)) : a;
			// (performance 2026-12-14: light, arc and count stay hidden while la is 0 and they were hidden last time)
			bool quiet = la <= 0.01;
			if (!quiet || ammoUp[r])
			{
				if ((pw || nades >= 0) && la > 0.01 && FlagC("rsqtr_ammo_light", p, true) && (nades >= 0 || AmmoState(pw) >= 0))
				{
					int st = nades >= 0 ? (nades >= 2 ? 0 : (nades == 1 ? 1 : 2)) : AmmoState(pw);
					if (!pip[r]) pip[r] = Actor.Spawn("RSQTR_AmmoPip", at);
					let q = pip[r];
					if (q)
					{
						q.frame = st;
						double ps = rad * RSQTR_Body.Upm() * (st == 2 ? 0.18 : 0.26);
						// THE GRENADE SPOT'S LIGHT SITS ON TOP OF ITS GRENADE (rig 2026-11-27, TacticalRig.md row 30): the hanging
						// grenade (DrawNade, NADE_M tall, centred on the spot) is solid and the light was its own size at the same
						// centre, so it was drawn inside the mesh and never seen (rig F3_TV2: pip green / yellow per the count, no
						// light in the frame). Lifted half the grenade's height and its own radius, it sits between the eyes and
						// the grenade, which are almost straight above it.
						Vector3 pat = at;
						if (nades >= 0 && nadeShow && !nadeShow.bINVISIBLE)
							pat.z += NADE_M * NumC("rsqtr_icon_scale", p, 1.0) * 0.5 * RSQTR_Body.Upm() / RSQTR_Body.Ps() + ps;
						RSQTR_Carry.Put(q, pat);
						q.Scale = (ps, ps);
						q.bINVISIBLE = false;
						q.Alpha = clamp(la + 0.2, 0.0, 1.0);
						if (st == 2) q.Alpha *= EmptyPulse();
						// THE KIND'S COLOUR (owner 11-02): with RSQ Grenade's kind in hand not the frag, the grenade spot glows in
						// its colour; the count still reads -- empty is the small blinking light, one left pulses slowly
						int kc = nades >= 0 ? KindColourOf(pmo, (pmo && pmo.player) ? NadeW() : "") : -1;
						if (kc >= 0)
						{
							q.A_SetRenderStyle(q.Alpha, STYLE_AddShaded);
							q.SetShade(kc);
							if (st == 1) q.Alpha *= 0.55 + 0.45 * sin(level.maptime * 9.0);
						}
						else if (q.GetRenderStyle() != STYLE_Add) q.A_SetRenderStyle(q.Alpha, STYLE_Add);
					}
				}
				else if (pip[r]) pip[r].bINVISIBLE = true;
				DrawAmmoArc(pmo, p, r, at, rad, pw);
				AmmoCount(pmo, p, r, at, rad, a, pw);
				ammoUp[r] = !quiet;
			}

			// WHAT IS STORED THERE: exactly what you put there, nothing chosen for you (the owner,
			// 10-27: "impossible to keep track what is where").
			// (performance, 2026-11-27: this asked Content and GunFor again, the very answers inIt and pw hold -- Content is ""
			// for every place that is no gun holster, and nothing since has changed what either reads; and it worked out
			// HeldAs for the main hand at every place and never used it)
			String put = inIt;
			// (the very gun in a hand is not also drawn on the body: the same object, so a dual pair's copy kept in the off
			// hand while its gun is holstered still shows the holstered one)
			if (put != "") { let pg = pw; if (pg && (pg == p.ReadyWeapon || pg == p.OffhandWeapon)) put = ""; }
			// ONLY A MEASURED MODEL IS SHOWN ON THE BODY. A weapon not in the fit table has no
			// model of its own here (BD's hand grenades are a flat sprite), and a flat sprite
			// floating at the chest is just a picture by your face (the owner, 10-27, asked
			// three times what the little grenade icons were).
			int fitAt = FitRow(r, put);      // its row, handed on to Hang (Icon.Fit looked it up again)
			if (put != "" && fitAt < 0) put = "";
			// EACH SABER HAS ITS HOLSTER and shows there whenever it is not in its hand: the main
			// saber in the home holster unless the main hand holds it, the second saber in the
			// other unless the off hand holds it (Owned lists only that one saber per holster).
			if (r == RSQTR_Region.SABER_L || r == RSQTR_Region.SABER_R)
			{
				put = "";
				Array<String> own;
				Owned(pmo, r, own);
				for (int k = 0; k < own.Size(); k++)
				{
					let sw = Weapon(pmo.FindInventory(own[k]));
					if (sw && sw != p.ReadyWeapon && sw != p.OffhandWeapon) { put = own[k]; break; }
				}
				fitAt = FitRow(r, put);
				if (put != "" && fitAt < 0) put = "";
				// SHOW SABERS (owner 11-04 menu pass): RSQ Saber's own row (ubqs_show, by name; on without it) decides
				if (!FlagC("ubqs_show", p, true)) put = "";
			}
			if (r == RSQTR_Region.WHIP || r == RSQTR_Region.FLARE) { DrawStowed(pmo, p, r, at, live); continue; }
			if (r == RSQTR_Region.POUCH) { DrawPouch(pmo, p, at, live); continue; }
			if (icons && live && put != "")
			{
				if (!icon[r]) icon[r] = Actor.Spawn("RSQTR_Icon", at);
				let ic = RSQTR_Icon(icon[r]);
				if (ic)
				{
					double sc = NumC("rsqtr_icon_scale", p, 1.0);
					bool backside = r == 4 || r == 5;
					// One size on the body (a pistol's), longer on the back: the butt shows
					// over the shoulder at the edge of your view.
					double metres = sc * (backside ? NumC("rsqtr_icon_back_m", p, 0.70) : NumC("rsqtr_icon_m", p, 0.25));
					if (worn) { ic.Wear(put, ic.Scale.X, 1.0); wornNow[r] = true; wornFit[r] = fitAt; if (IsGrenadeRegion(r)) DrawNade(pmo, p, at, live, nades); continue; }
					ic.bINTERPOLATEANGLES = false; ic.tall = false;
					ic.Wear(put, 0.28 * sc, 1.0);     // solid (11-05: at 0.85 Translucent the gun showed its own inside faces)
					double by = (body && body.primed) ? body.yaw : pmo.angle;
					ic.Place(ShowAt(at, r, by, metres));
					Hang(ic, r, by + NumC("rsqtr_icon_turn", p, 0), metres, 0.28 * sc, fitAt);
				}
			}
			else if (icon[r]) icon[r].bINVISIBLE = true;
			if (IsGrenadeRegion(r)) DrawNade(pmo, p, at, live, nades);
		}
		ctOn = false;
		DrawFnFMarkers(pmo, p, mode);
		StreakTick(pmo);
	}
	private transient bool ammoUp[RSQTR_Region.N];     // r's light, arc or count may be showing
	// the fit table's row for put at place r (fitT.Find), kept per place while put stays the same (the table never changes)
	private transient String fitPut[RSQTR_Region.N];
	private transient int fitRowAt[RSQTR_Region.N];
	private transient bool fitOk[RSQTR_Region.N];
	private transient bool fitHi;
	int FitRow(int r, String put)
	{
		if (put == "") return -1;
		bool hi = RSQTR_Fit.High();
		if (hi != fitHi) { fitHi = hi; for (int i = 0; i < RSQTR_Region.N; i++) { fitOk[i] = false; let gi = RSQTR_Icon(icon[i]); if (gi) gi.reTic = 0; } }        // (the whip and the flare hang in the same list and are no RSQTR_Icon: until 2026-12-24 18:40 this wrote to nothing and the game fell over)
		if (!fitOk[r] || !(fitPut[r] == put)) { fitPut[r] = put; fitRowAt[r] = GetFit().Find(put); fitOk[r] = true; }
		return fitRowAt[r];
	}

	// EVERY GRAB ZONE ON THE BODY SHOWS THE SPHERE (owner 11-04 19:07: "I would expect all of my holsters to have that
	// spherical fading holster zone"). RSQ FlashFlare's flare pocket and flashlight clip are FnF's own grab zones and FnF
	// draws nothing there, so with both loaded the rig draws its marker at the spot FnF publishes (RSQFF_Service
	// GetDouble "pocket.x/y/z/r" and "clip.x/y/z/r", asked with this body's yaw), with the same switch (rsqtr_markers,
	// edit mode shows all), the same fade and colours as the rig's own places (sized as below). Green while the off
	// hand (the one that takes from them) is inside. FnF alone draws nothing, as before.
	// RIG CLUTTER (owner 11-08, fix 3): FnF's diamonds are drawn NO LARGER THAN THE LARGEST GUN HOLSTER'S RING as drawn
	// (that place's radius, x1.15 with a hand inside, as DrawMarkers draws it); FnF's grab zones (its own radius) are not
	// touched. Rules 1, 2 and 4 as every ring (ClutterPass: FnF's grips are the off hand's).
	private void DrawFnFMarkers(PlayerPawn pmo, PlayerInfo p, int mode)
	{
		double gunMax = 0;
		for (int r = 0; r < RSQTR_Region.N; r++) if (IsGunRegion(r)) gunMax = max(gunMax, RegionRadius(p, r));
		for (int k = 0; k < 2; k++)
		{
			double a = 0;
			double rad = fnfRad[k];
			if (rad > 0 && mode > 0)
			{
				Vector3 at = fnfAt[k];
				bool inside = RSQTR_Body.RoomMetres(RSQTR_Body.Hand(pmo, 1), at) <= rad;
				a = RingAlpha(pmo, mode, RK_FNF + k, at, rad, inside ? 2 : 0);
				if (a > 0.01)
				{
					if (!fnfMark[k]) fnfMark[k] = Actor.Spawn("RSQTR_ItemMarker", at);   // an item spot: a wire diamond (11-08)
					let m = fnfMark[k];
					if (m)
					{
						RSQTR_Carry.Put(m, at);
						m.bINVISIBLE = false;
						m.Alpha = clamp(a, 0.0, 1.0);
						double s = min(rad, gunMax) * RSQTR_Body.Upm() * (inside ? 1.15 : 1.0);
						m.Scale = (s, s);
						m.frame = MarkerFrame(inside, OptC("rsqtr_profile_active", p, 1), true);
					}
				}
			}
			if (a <= 0.01 && fnfMark[k]) fnfMark[k].bINVISIBLE = true;
		}
	}

	// ---- THE WHIP AND THE FLARE ON THE BODY (owner 2026-11-03 20:14: "draw the holstered whip/flare on the body as their
	// models when stored, switchable") -------------------------------------------------------------------------------
	// The whip, coiled, while you own it and it is in neither hand (nor being raised); a flare while you carry one (the
	// holster shares FnF's pocket: one in the hand, more in the holster, one still shows). Each is its own mod's class
	// (RSQWP_Stowed, RSQFF_Stowed: their MODELDEF sizes the mesh to the real thing and centres it on the actor), spawned
	// by name and held in icon[] so the mirror copies it. Hung as worn, in the body's frame:
	//   the whip's coil flat against the outside of the hip, the coil facing out (the mesh's coil plane is its own X-Z),
	//     the handle down and toward the back (STOW_WHIP_ROLL leans it a little out at the bottom, as a clip holds it);
	//   the flare upright, cap up, leaning STOW_FLARE_LEAN forward so the cap is toward the hand reaching down.
	// Size: Stored Gun Size (rsqtr_icon_scale) scales both. Left-handed: each is on its own hand's side (Settings) and the
	// whip's handle still points back (the coil is symmetric; the roll is mirrored).
	const STOW_WHIP_ROLL = 8;
	const STOW_FLARE_LEAN = 15;
	private void DrawStowed(PlayerPawn pmo, PlayerInfo p, int r, Vector3 at, bool live)
	{
		bool whip = r == RSQTR_Region.WHIP;
		// SHOW WHIP / SHOW FLARE (owner 11-04 menu pass): the item's own mod's row decides (RSQ Whip's rsqwp_show, RSQ FnF's
		// rsqff_show_flare, read by name; on when that mod has no such row). The rig's old Show ... in Holster rows are gone.
		bool want = live && FlagC(whip ? 'rsqwp_show' : 'rsqff_show_flare', p, true);
		if (want) want = whip ? (WhipOf(pmo) && !WhipInHand(pmo)) : FlareAsk("flare.count", pmo) > 0;
		String cn = whip ? "RSQWP_Stowed" : "RSQFF_Stowed";
		class<Actor> c = cn;
		if (!want || !c)
		{
			if (icon[r]) icon[r].bINVISIBLE = true;
			return;
		}
		if (icon[r] && icon[r].GetClass() != c) { icon[r].Destroy(); icon[r] = null; }
		if (!icon[r]) icon[r] = Actor.Spawn(c, at);
		let a = icon[r];
		if (!a) return;
		double by = (body && body.primed) ? body.yaw : pmo.angle;
		double side = (whip != RSQTR_Body.LeftHanded()) ? -1 : 1;     // +1 the body's left side, -1 its right
		double sc = NumC("rsqtr_icon_scale", p, 1.0);
		RSQTR_Carry.Put(a, at);
		a.Scale = (sc, sc);
		if (whip) { a.angle = by; a.pitch = 0; a.roll = -side * STOW_WHIP_ROLL; }
		else { a.angle = by; a.pitch = -(90 - STOW_FLARE_LEAN); a.roll = 0; }
		a.bINVISIBLE = false;
	}

	// ---- THE POUCH ON THE BELT (Show Ammo Pouch, rsqtr_pouch_show): a small canvas pouch (models/rsqtr/rtpouch.md3,
	// tools/gen_pouch.py, 5 x 8 x 10 cm) at the pouch place, facing out from the body, and on its flap a light for the
	// gun in the main hand's RESERVE (the ammo a reload takes): green two magazines or more (a gun without a magazine: a
	// quarter of its carry or more), yellow less, red and blinking none, nothing for a gun with no ammo. Held in icon[]
	// (the mirror copies it) and pip[] (the holsters' light).
	const POUCH_LIGHT_M = 0.011;     // the light's radius, metres
	static int ReserveState(Weapon w)
	{
		if (!w || !w.Ammo1) return -1;
		bool mag = w.Ammo2 && w.Ammo2 != w.Ammo1;
		int have = w.Ammo1.Amount;
		int need = mag ? 2 * max(1, w.Ammo2.MaxAmount) : max(1, w.Ammo1.MaxAmount / 4);
		if (have <= 0) return 2;
		return have >= need ? 0 : 1;
	}
	private void DrawPouch(PlayerPawn pmo, PlayerInfo p, Vector3 at, bool live)
	{
		int r = RSQTR_Region.POUCH;
		if (!live || !FlagC("rsqtr_pouch_show", p, true))
		{
			if (icon[r]) icon[r].bINVISIBLE = true;
			if (pip[r]) pip[r].bINVISIBLE = true;
			return;
		}
		double by = (body && body.primed) ? body.yaw : pmo.angle;
		if (icon[r] && !(icon[r] is "RSQTR_PouchShow")) { icon[r].Destroy(); icon[r] = null; }
		if (!icon[r]) icon[r] = Actor.Spawn("RSQTR_PouchShow", at);
		let a = icon[r];
		if (a) { RSQTR_Carry.Put(a, at); a.angle = by; a.pitch = 0; a.roll = 0; a.bINVISIBLE = false; }
		int st = ReserveState(p.ReadyWeapon);
		if (st < 0) { if (pip[r]) pip[r].bINVISIBLE = true; return; }
		double u = RSQTR_Body.Upm();
		// on the flap, at its front top edge: 1.6 cm out from the pouch's middle, 5.8 cm up (the flap's top is at 5.4), so it
		// shows looking down at your belt (rig frames, 11-03: on the flap's front face it was hidden from above)
		Vector3 lp = at + (cos(by) * 0.016 * u, sin(by) * 0.016 * u, 0.058 * u / RSQTR_Body.Ps());
		if (!pip[r]) pip[r] = Actor.Spawn("RSQTR_AmmoPip", lp);
		let q = pip[r];
		if (!q) return;
		RSQTR_Carry.Put(q, lp);
		q.frame = st;
		double ps = POUCH_LIGHT_M * u;      // (red is told apart by its blink, not by a smaller size: on the belt it vanished)
		q.Scale = (ps, ps);
		q.Alpha = 0.95 * (st == 2 ? EmptyPulse() : 1.0);
		if (q.GetRenderStyle() != STYLE_Add) q.A_SetRenderStyle(q.Alpha, STYLE_Add);
		q.bINVISIBLE = false;
	}

	// ---- THE GRENADE IN ITS HOLSTER (owner 2026-11-03 17:10: "When I have a grenade in my inventory I should see it in
	// the designated grenade holster") -------------------------------------------------------------------------------
	// Before: the grenade spot drew no picture at all. Only Content() (a gun you put there) is ever shown at a holster,
	// the grenade spot never has one, and the stored-gun picture shows only guns in the fit table (BD's grenade sprite
	// was taken off the body on 10-27). What the spot did draw, its ring and its count light, shows only with a hand
	// within 2.5 radii (Holster Rings: Hand Nearby). So with grenades in the inventory and the hands away: nothing.
	// Now: while you have one or more grenades (Grenades(): BD22's GrenadeAmmo on the Brutal Doom order, RSQ Grenade's
	// RSQGN_Ammo without it; the spot's own count, by name) and none is in either hand, a grenade hangs at the spot,
	// following the torso (RegionAt, as the stored guns). Hidden at 0, in the hand (drawn or being drawn), with the spot
	// off or claimed, or with rsqtr_nade_show off. The mesh is picked by name (RSQTR_NadeShow.Choose).
	// NO COUNT DIGITS here (tried on the rig, 11-03, and taken out): the spot is almost straight under the eyes, so the
	// holster digits' upright billboard is edge-on (2 pixels at 640), a forced-facing one came out a smeared wedge, and
	// a flat one, even at twice the size, was an unreadable blob at 800. The count stays the spot's light (green 2+,
	// yellow 1, red none) and the grenade itself (none shown at 0).
	const NADE_M = 0.13;           // the grenade's height on the belt, metres (x Stored Gun Size), BD's chunky grenade
	const NADE_SIDE = 0.06;        // metres off the body's middle line past which the grenade spot is on a side (DrawNade)
	const NADE_BESIDE = 0.12;      // metres (each of forward, left, up) within which the grenade spot is beside the ammo pouch (DrawNade)
	// the grenade weapon wn (NadeWeapon's answer) is in a hand
	static bool NadeInHandOf(PlayerInfo p, Name wn)
	{
		class<Weapon> wc = wn;         // run-time, as NadeWeapon
		if (!wc || !p) return false;
		if (p.ReadyWeapon && p.ReadyWeapon is wc) return true;
		if (p.OffhandWeapon && p.OffhandWeapon is wc) return true;
		return p.PendingWeapon && p.PendingWeapon != WP_NOCHANGE && p.PendingWeapon is wc;
	}
	// nades: the count DrawMarkers read for the spot's light this tic (GrenadesNow, -1 with the spot not live), the same
	// number this asked again before (performance, 2026-11-27)
	private void DrawNade(PlayerPawn pmo, PlayerInfo p, Vector3 at, bool live, int nades)
	{
		int cnt = live ? nades : 0;
		if (cnt <= 0 || NadeInHandOf(p, NadeW()) || !FlagC("rsqtr_nade_show", p, true))
		{
			if (nadeShow) nadeShow.bINVISIBLE = true;
			return;
		}
		if (!nadeShow) nadeShow = Actor.Spawn("RSQTR_NadeShow", at);
		let g = RSQTR_NadeShow(nadeShow);
		if (!g) return;
		double by = (body && body.primed) ? body.yaw : pmo.angle;
		// which side of the body the spot is on (2026-12-14: a side pouch, no longer the buckle; beside the ammo pouch since 17:22): its spoon faces out there
		Settings(p);
		int gr = RSQTR_Region.GRENADES, pk = RSQTR_Region.POUCH;
		double gl = cL[gr];
		int side = gl > NADE_SIDE ? 1 : (gl < -NADE_SIDE ? -1 : 0);
		// BESIDE THE AMMO POUCH (2026-12-14 17:22): its ring and spoon face away from the pouch, not into it
		double pl = cL[pk];
		if (abs(cF[gr] - cF[pk]) < NADE_BESIDE && abs(gl - pl) < NADE_BESIDE && abs(cU[gr] - cU[pk]) < NADE_BESIDE && abs(gl - pl) > 0.01)
			side = gl > pl ? 1 : -1;
		g.Show(at, by, NADE_M * NumC("rsqtr_icon_scale", p, 1.0), NadeAmmoOf(NadeW()), side);
	}

	// HOW A STORED GUN HANGS, the way it is worn (the owner's reference pictures, 10-27:
	// concealed-carry positions, a slung rifle, rifles on a pack). Degrees from the body's
	// heading; an actor's pitch is positive nose-DOWN; a pickup points its muzzle along its
	// own forward axis, lying level with the grip down. For a right-handed player:
	//   hips, saber spots  muzzle down
	//   shoulders          on the back: butt up over the shoulder, muzzle down toward the other hip
	//   chest              cross-draw: muzzle down, butt tilted toward the middle of the chest
	// A left-handed player gets the mirror image. Sprites face you whatever is set.
	// fitAt: the gun's row in the fit table when the caller has it (RSQTR_Icon.Fit's fitAt), else -2
	static void Hang(RSQTR_Icon ic, int r, double yaw, double metres, double fallback, int fitAt = -2)
	{
		double s = RSQTR_Body.LayoutLeft() ? -1 : 1;   // flips left and right (the engine's handedness)
		double off = 0, pt = 0, rl = 0;               // off: muzzle heading from the body's
		switch (r)
		{
		case 9: case 0: off = 0;   pt = 80; rl = -10; break;  // left hip, left saber: hanging down
		case 10: case 1: off = 0;  pt = 80; rl = 10;  break;  // right hip, right saber
		case 6: off = 0;   pt = 70; rl = 35;  break;  // left chest: butt toward the middle (right hand draws across)
		case 7: off = 0;   pt = 70; rl = -35; break;  // right chest: the mirror
		case 4: off = -90; pt = 65; break;            // left shoulder: muzzle toward the right hip
		default: off = 90;  pt = 65; break;           // right shoulder: toward the left hip
		}
		if (s < 0) { off = -off; rl = -rl; }
		ic.Fit(metres, fallback, yaw + off, pt, rl, fitAt);
	}

	// Where a stored gun is SHOWN: at its region, except over the shoulders, where it hangs
	// on the back -- behind the region (or it fills your view looking down) and below it,
	// so its butt, not its middle, is where your hand reaches over the shoulder.
	static Vector3 ShowAt(Vector3 at, int r, double yaw, double metres)
	{
		if (r != 4 && r != 5) return at;
		double u = RSQTR_Body.Upm();
		double down = DOWN_SHOW * metres;
		return at - (cos(yaw) * BACK_SHOW * u, sin(yaw) * BACK_SHOW * u, down * u / RSQTR_Body.Ps());
	}
	const BACK_SHOW = 0.12;   // metres behind a shoulder region
	// Below it, as a share of the gun's length: hanging 65 degrees down, its middle is 0.45 of
	// its length below its butt; 0.31 leaves the butt about 0.1 m above the shoulder (0.7 m gun).
	const DOWN_SHOW = 0.31;

	private void HideAll()
	{
		for (int r = 0; r < RSQTR_Region.N; r++)
		{
			if (marker[r]) marker[r].bINVISIBLE = true;
			if (icon[r]) icon[r].bINVISIBLE = true;
			if (pip[r]) pip[r].bINVISIBLE = true;
			if (ammoArc[r]) ammoArc[r].bINVISIBLE = true;
			ClearRulePic(r);
		}
		for (int k = 0; k < 2; k++) if (fnfMark[k]) fnfMark[k].bINVISIBLE = true;
		if (nadeShow) nadeShow.bINVISIBLE = true;
		for (int k = 0; k < 6; k++) HideAmmo(k);
	}

	// ---- THE AMMO COUNT (owner's pick 18, 2026-10-31; off by default, rsqtr_ammo_count) ------------------------
	// A full gun holster, while its ring shows, carries its gun's rounds as a small number just above the ring:
	// the magazine for a gun that has one (Ammo2, as AmmoState reads it), else its ammo. No panel, no frame: the
	// digits alone, 2.4 cm tall, in the ammo light's colour (green, amber low or needing a reload, red empty).
	// NOT A CANVAS, though that is RSQ_LaserSight's method (sight.zs UpdateReadout): QZD 17.3 draws a canvas texture
	// black in VR (Quest teardown apply/07_WHEEL.md 6.2, measured; measured again here: the quad came up black).
	// So each digit is a billboard sprite of Doom's own small font (TEXTURES RTNM A-J = STCFN048-057) drawn as an
	// additive stencil, laid out across your line of sight; billboards face your eyes on their own.
	const AMMO_DIGITS = 3;
	const AMMO_DIGIT_M = 0.024;   // a digit's height, metres
	transient Actor ammoDig[6 * AMMO_DIGITS];
	static int GunSlot(int r)
	{
		static const int S[] = { 0, 1, -1, -1, 2, 3, 4, 5 };
		return (r >= 0 && r < 8) ? S[r] : -1;
	}
	private void HideAmmo(int k) { for (int i = 0; i < AMMO_DIGITS; i++) if (ammoDig[k * AMMO_DIGITS + i]) ammoDig[k * AMMO_DIGITS + i].bINVISIBLE = true; }
	private void AmmoCount(PlayerPawn pmo, PlayerInfo p, int r, Vector3 at, double rad, double a, Weapon pw)
	{
		int k = GunSlot(r);
		if (k < 0) return;
		int st = pw ? AmmoState(pw) : -1;
		if (!pw || st < 0 || a <= 0.01 || !FlagC("rsqtr_ammo_count", p, false)) { HideAmmo(k); return; }
		bool mag = pw.Ammo2 && pw.Ammo2 != pw.Ammo1;
		int rounds = clamp(mag ? pw.Ammo2.Amount : pw.Ammo1.Amount, 0, 999);
		static const int RGB[] = { 0x9CF09C, 0xFFC850, 0xFF5A5A };
		int c = RGB[clamp(st, 0, 2)];
		String txt = String.Format("%d", rounds);
		int n = txt.Length();
		double upm = RSQTR_Body.Upm();
		double hU = AMMO_DIGIT_M * upm;
		double sc = hU / 7.0;                                       // the glyphs are 7 px tall
		// BESIDE THE RING, ON ITS FAR SIDE FROM YOU (rig 2026-11-27, TacticalRig.md row 80): a holster is almost straight
		// under the eyes, so "above the ring" (the old place, straight up) landed on the ring's middle as seen from the
		// eyes, over the stored gun's picture, and the number was lost in it (rig F3_TV5). Out along your line of sight to
		// the ring, past its edge, it sits clear of the gun and reads as the top of the ring when you look down at it.
		Vector2 v = at.xy - pmo.pos.xy;
		double vl = v.Length();
		Vector2 outw = vl > 0 ? v / vl : (1.0, 0.0);
		double reach = rad * 1.15 * upm + hU;
		Vector3 pos = at + (outw.x * reach, outw.y * reach, hU * 0.5);
		// across your line of sight, left to right as you look at it
		Vector2 right = (outw.y, -outw.x);
		for (int i = 0; i < AMMO_DIGITS; i++)
		{
			int slot = k * AMMO_DIGITS + i;
			if (i >= n) { if (ammoDig[slot]) ammoDig[slot].bINVISIBLE = true; continue; }
			if (!ammoDig[slot]) ammoDig[slot] = Actor.Spawn("RSQTR_AmmoDigit", pos);
			let q = ammoDig[slot];
			if (!q) continue;
			double off = (i - (n - 1) * 0.5) * 8.5 * sc;
			RSQTR_Carry.Put(q, pos + (right.x * off, right.y * off, 0));
			q.frame = txt.ByteAt(i) - 48;
			q.Scale = (sc, sc);
			q.A_SetRenderStyle(clamp(a + 0.6, 0.0, 1.0), STYLE_AddShaded);
			q.SetShade(c);
			q.bINVISIBLE = false;
		}
	}

	override void WorldLoaded(WorldEvent e)
	{
		if (Outranked()) return;
		hoverR[0] = -1; hoverR[1] = -1;
		if (body) body.primed = false;     // a new map: the torso starts facing where the head faces (RECENTER)
		afterLoad = false;
		if (!e.IsSaveGame) RestoreLoadout();
	}

	// ---- the loadout between levels, and new guns into holsters (owner 2026-10-31) ---------------------
	//
	// KEPT BETWEEN LEVELS (rsqtr_keep): this handler is the level's, so what each holster held went with the
	// level. RSQTR_Loadout (a static handler, it outlives levels) keeps a copy every tic and a new level takes
	// it back. A holster shows a gun only while you own it (Content), so after a death or a pistol start a
	// holster is empty until you have that gun again -- then it is back where you kept it.
	//
	// NEW GUNS TO HOLSTERS (rsqtr_autoholster) is REMOVED (owner 2026-11-07 07:36): holstering by hand is the main way,
	// RSQ Wheel's holster web the remote. (The list of guns each player had, rebuilt every 5 tics with no reader, and
	// lastLock went 2026-12-07, owner.)

	private void RestoreLoadout()
	{
		let L = RSQTR_Loadout.Get();
		if (!L || !L.have) return;
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (playeringame[n] && !FlagC("rsqtr_keep", players[n], true)) continue;
			for (int r = 0; r < RSQTR_Region.N; r++)
			{
				int k = n * RSQTR_Region.N + r;
				// (2026-12-14: a saber, the whip or the ShieldSaw in a saved holster is dropped, no error: Dedicated)
				bool gunR = IsGunRegion(r);
				if (lastPut[k] == "" && !(gunR && Dedicated(L.put[k]))) { lastPut[k] = L.put[k]; lastPair[k] = L.pair[k]; }
				if (lockCls[k] == "" && !OwnHome(L.lock[k])) lockCls[k] = L.lock[k];
			}
			// 2026-12-14 (owner: the ShieldSaw takes no holster): a mount saved by an older build (2026-11-27 to 12-13) is
			// dropped, never restored; the shoulder is the guns' again
			sawMount[n] = false; L.saw[n] = false;
		}
	}

	private void TickLoadout()
	{
		let L = RSQTR_Loadout.Get();
		if (L)
		{
			for (int k = 0; k < MAXPLAYERS * RSQTR_Region.N; k++) { L.put[k] = lastPut[k]; L.pair[k] = lastPair[k]; L.lock[k] = lockCls[k]; }
			for (int sm = 0; sm < MAXPLAYERS; sm++) L.saw[sm] = sawMount[sm];
			L.have = true;
		}
	}

	// The rings and icons are this machine's alone and held by transient pointers, so a
	// save carries orphan copies of them: cleared on load (and respawned as needed).
	static void ClearLocalMarks()
	{
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next()))
			if (a is "RSQTR_Marker" || a is "RSQTR_Icon" || a is "RSQTR_HeldShow" || a is "RSQTR_AmmoDigit"
				|| a.GetClassName() == 'RSQWP_Stowed' || a.GetClassName() == 'RSQFF_Stowed' || a is "RSQTR_CigStowed" || a is "RSQTR_NadeShow" || a is "RSQTR_PouchShow"
				|| a.special2 == RSQTR_MirrorView.MIRROR_MARK) a.Destroy();
	}

	// OnRegister also runs when a save is loaded (a level's handlers get no WorldLoaded
	// then), so it notes it: the first tic clears the orphan rings and icons the save held.
	private transient bool afterLoad;
	override void OnRegister()
	{
		editHand = -1; editRegion = -1;
		hoverR[0] = -1; hoverR[1] = -1;
		afterLoad = true;
		if (body) body.primed = false;     // a loaded save: the torso starts facing where the head faces (RECENTER)
	}
}

// The soft ring that shows a region.
// The ammo light in a full holster (MODELDEF: the wire sphere, green / yellow / red frames A B C).
// THE AMMO COUNT's digit (rsqtr_ammo_count): one glyph of Doom's small font, a billboard, frame = the digit
class RSQTR_AmmoDigit : Actor
{
	// FACES THE EYE, PITCH TOO (rig 2026-11-27, TacticalRig.md row 80): a holster is almost straight under the eyes, so
	// an upright (Y) billboard was seen edge-on, a sliver nobody could read (rig F3_TV2). XY billboard: the digit turns
	// to the eye up and down as well.
	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP +BRIGHT +FORCEXYBILLBOARD
		RenderStyle "AddShaded";
		Radius 1; Height 1;
	}
	States { Spawn: RTNM A -1 Bright; Stop; }
}

// THE GRENADE IN ITS HOLSTER (rig.zs DrawNade). The mesh by name, first found: BD22 VR Reloaded's grenade
// (models/bd/Grenade/nade.md3; the BD voxel pack has no grenade voxel), else RSQ Grenade's (models/rsqgn/nade.md3, the
// same file, byte for byte), else the grenade ammo's own pickup sprite (BD22's GRND I without BD22 VR). MODELDEF
// RSQTR_NadeShow centres frame 2 (ring and spoon on) on the actor: measured, Grenade/tools/md3info.py on both meshes:
// frame 2's body centre (28.53, -0.02, -1.28), the body 17.01 units tall (-9.73 .. 7.28). Its own model (the wire
// sphere, invisible skin) is only a carrier: A_ChangeModel swaps the mesh and skin in by path, so nothing is linked
// and a missing pk3 only means the next choice.
class RSQTR_NadeShow : Actor
{
	int how;                        // 0 not chosen yet, 1 BD22 VR's mesh, 2 RSQ Grenade's, 3 a sprite, 4 nothing
	String ammoUsed;
	// the mirror's copy (mirror.zs Copy): the same mesh chosen (A_ChangeModel is not copied with the actor)
	void Mimic(RSQTR_NadeShow o) { if (o && !how && o.how) Choose(o.ammoUsed); }
	double sprH;                    // the sprite's height in pixels (3)
	const BODY_H = 17.01;           // the mesh's body height in model units (frame 2)
	// UPRIGHT (2026-12-14, owner's note 32: at the buckle, its top leaning 35 degrees out from the belt, it "looks like a
	// penis ... pointing out"). It now stands straight up in its side pouch, pitch 0, its ring and spoon facing out from
	// that side of the body (side, from DrawNade: +1 the body's left, -1 its right, 0 a spot moved to the middle by hand:
	// facing you, still upright). Nothing tips it forward.
	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP +BRIGHT
		Radius 1; Height 1;
	}
	States { Spawn: RTGN A -1; Stop; }
	private void Choose(Name ammo)
	{
		if (Wads.CheckNumForFullName("models/bd/Grenade/nade.md3") >= 0 && Wads.CheckNumForFullName("models/bd/Grenade/nade.png") >= 0)
		{
			A_ChangeModel(GetClassName(), 0, "models/bd/Grenade", 'nade.md3', 0, "models/bd/Grenade", 'nade.png');
			SetModelFlag(MDL_USEACTORPITCH);
			how = 1;
			return;
		}
		if (Wads.CheckNumForFullName("models/rsqgn/nade.md3") >= 0 && Wads.CheckNumForFullName("models/rsqgn/nade.png") >= 0)
		{
			A_ChangeModel(GetClassName(), 0, "models/rsqgn", 'nade.md3', 0, "models/rsqgn", 'nade.png');
			SetModelFlag(MDL_USEACTORPITCH);
			how = 2;
			return;
		}
		// no mesh: the ammo's pickup sprite, the first visible frame of its Spawn state
		class<Actor> c = ammo;
		let d = c ? GetDefaultByType(c) : null;
		State st = d ? d.SpawnState : null;
		int tnt = GetSpriteIndex('TNT1');
		for (int i = 0; i < 16 && st && st.sprite == tnt; i++) st = st.NextState;
		if (st && st.sprite != tnt)
		{
			sprite = st.sprite; frame = st.Frame;
			TextureID tx = st.GetSpriteTexture(0);
			int w, h;
			[w, h] = TexMan.GetSize(tx);
			sprH = max(1, h);
			how = 3;
			return;
		}
		how = 4;
	}
	void Show(Vector3 at, double yaw, double metres, String ammo, int side = 0)
	{
		ammoUsed = ammo;
		if (!how) Choose(ammo);
		if (how == 4) { bINVISIBLE = true; return; }
		double u = RSQTR_Body.Upm();
		if (how == 3)
		{
			double s = metres * u / sprH;
			Scale = (s, s);
			RSQTR_Carry.Put(self, at - (0, 0, metres * u * 0.5));   // a sprite stands on its origin
		}
		else
		{
			double s = metres * u / BODY_H;
			Scale = (s, s);
			RSQTR_Carry.Put(self, at);                              // centred by MODELDEF
			// upright, ring and spoon out from its side of the body (UPRIGHT, above)
			angle = side > 0 ? yaw + 90 : (side < 0 ? yaw - 90 : yaw + 180);
			pitch = 0;
			roll = 0;
		}
		bINVISIBLE = false;
	}
}

// THE POUCH ON THE BELT (rig.zs DrawPouch): its mesh, centred, facing out from the body. Local, never in play.
class RSQTR_PouchShow : Actor
{
	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP
		Radius 1; Height 1;
	}
	States { Spawn: RTGN A -1; Stop; }
}

class RSQTR_AmmoPip : Actor
{
	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP +BRIGHT
		RenderStyle "Add";
	}
	States { Spawn: RSTM A -1; Stop; }
}

// THE AMMO ARC (rig.zs DrawAmmoArc; MODELDEF RSQTR_AmmoArc): frames A-L green, M-X yellow, fill steps 1-12. A subclass of
// RSQTR_Marker (additive, bright), so a load clears it with the rings (ClearLocalMarks). Local, never in play.
class RSQTR_AmmoArc : RSQTR_Marker {}

// THE LOADOUT BETWEEN LEVELS: a static handler outlives the level, so the rig keeps a copy of every holster
// here each tic and a new level takes it back (rig.zs RestoreLoadout). Cleared on a new game.
class RSQTR_Loadout : StaticEventHandler
{
	String put[MAXPLAYERS * RSQTR_Region.N];
	bool pair[MAXPLAYERS * RSQTR_Region.N];
	String lock[MAXPLAYERS * RSQTR_Region.N];   // the holster locks (rig.zs lockCls)
	bool saw[MAXPLAYERS];                       // RSQ ShieldSaw's saw is mounted on the off shoulder (rig.zs sawMount, 2026-11-27)
	bool have;
	static RSQTR_Loadout Get() { return RSQTR_Loadout(StaticEventHandler.Find("RSQTR_Loadout")); }
	override void NewGame()
	{
		for (int k = 0; k < MAXPLAYERS * RSQTR_Region.N; k++) { put[k] = ""; pair[k] = false; lock[k] = ""; }
		for (int n = 0; n < MAXPLAYERS; n++) saw[n] = false;
		have = false;
	}
}

// WHAT KIND OF WEAPON A CLASS IS, worked out once per class (structure lane, 2026-12-21). These questions depend on the
// class's name alone, and were asked of every weapon the player carries, several times a tic, by making a lower-case copy of
// its name and searching it. A Service because it is the one kind of object that lasts the session in every scope.
class RSQTR_Kinds : Service
{
	enum EKind { SABER = 1, SABER_OFF = 2, TOOL = 4, WHIP = 8, NADE = 16 }
	private Map<Name, int> kinds;
	static clearscope int Of(Weapon w)
	{
		let k = RSQTR_Kinds(Service.Find("RSQTR_Kinds"));
		Name cn = w.GetClassName();
		int v; bool ok;
		if (k) { [v, ok] = k.kinds.CheckValue(cn); if (ok) return v; }
		String n = cn;
		n = n.MakeLower();
		v = (n.IndexOf("ubqs_saber") == 0 ? SABER : 0) | (n == "ubqs_saberoff" ? SABER_OFF : 0)
			| ((n.IndexOf("rsqwp_") == 0 || n.IndexOf("ssq_") == 0 || n.IndexOf("rsqgr_") == 0 || n.IndexOf("rsqgn_") == 0 || n.IndexOf("rsq_grenade") == 0) ? TOOL : 0)
			| (n ~== RSQTR_Rig.WHIP_CLASS ? WHIP : 0) | ((n.IndexOf("rsqgn_grenade") == 0 || n.IndexOf("rsq_grenade") == 0) ? NADE : 0);
		if (k) k.kinds.Insert(cn, v);
		return v;
	}
}

class RSQTR_Marker : Actor
{
	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP +BRIGHT
		RenderStyle "Add";
		Radius 1; Height 1;
	}
	States { Spawn: RSTM A -1 Bright; Stop; }
}

// AN ITEM SPOT'S MARKER (owner 11-08, not colour alone): the grenade spot, keyring, saber spots, whip, flare and pouch are a
// wire DIAMOND (an octahedron, models/rsqtr/rtwoct.obj from tools/gen_octawire.py, radius 1.0 as rtwire.obj), the gun
// holsters the wire sphere. Same frames and skins as RSQTR_Marker (MODELDEF).
class RSQTR_ItemMarker : RSQTR_Marker {}

// RULES SHOWN (rig.zs ShowRule, DrawRulePic): a gun's own pickup picture -- the texture of the first visible frame of its
// Spawn state, as RSQTR_Icon finds it -- worn by a flat card MODEL (MODELDEF RSQTR_RulePic, models/rsqtr/rtquad.obj) that the
// rig turns to the eyes, fading. A model: a voxel pack (BD_VoxelPack's Voxels/Weapons/RIFLA0.kvx) turns an actor SHOWING that
// sprite frame into its voxel, and a visual thinker's billboard is turned by the engine to the view's yaw (11-08: ~70 degrees
// off the head). The card shows sprite RSTM A (its own MODELDEF frame); the gun's texture is its skin, by name. A subclass of
// RSQTR_Marker, so a load clears it with the rings (ClearLocalMarks). Local, never in play.
class RSQTR_RulePic : RSQTR_Marker
{
	String wearing;
	TextureID tex;
	double picMax, picW, picH;     // the picture's longest side, width, height, pixels
	Default { RenderStyle "Translucent"; }
	void Wear(TextureID tx, String cls)
	{
		wearing = cls;
		if (tx == tex) return;
		tex = tx;
		int w, h;
		[w, h] = TexMan.GetSize(tx);
		picW = max(1, w); picH = max(1, h); picMax = max(picW, picH);
		A_ChangeModel(GetClassName(), 0, "", "", 0, "", Name(TexMan.GetName(tx)));
	}
	static TextureID, double PicOf(Name cls)
	{
		TextureID none;
		class<Actor> c = cls;
		let d = c ? GetDefaultByType(c) : null;
		State st = d ? d.SpawnState : null;
		int tnt = Actor.GetSpriteIndex('TNT1');
		for (int i = 0; i < 16 && st && st.sprite == tnt; i++) st = st.NextState;
		if (!st || st.sprite == tnt) return none, 0;
		TextureID tx = st.GetSpriteTexture(0);
		if (!tx.IsValid()) return none, 0;
		int w, h;
		[w, h] = TexMan.GetSize(tx);
		if (w <= 0 || h <= 0) return none, 0;
		return tx, max(w, h);
	}
}
// ITS GLOW (rig.zs DrawRulePic): a copy of the picture drawn as a solid fill of the flash's colour (AddStencil, SetShade),
// added to the scene behind it; many, shifted round the gun's outline, make the soft halo. Its own MODELDEF entry (a model
// definition binds to the class exactly), the same card.
class RSQTR_RulePicGlow : RSQTR_RulePic
{
	Default { RenderStyle "AddStencil"; }
}

// WHAT A HOLSTERED WEAPON OF A BODY'S OWN PACK IS DRAWN BY (2026-12-22): one frame a weapon, a light mesh made for hanging
// (tools/hang.py writes the meshes, this class's MODELDEF and the RSQTRFIT rows that name it). Never spawned: RSQTR_Icon
// borrows its models. The states only make the engine know the sprite names.
class RSQTR_Hung : Actor
{
	States
	{
	Spawn:
		RQHG ABCDEFGHIJKLMNOPQRSTUVWXYZ -1;
		RQHH ABCDEFGHIJKLMNOPQRSTUVWXYZ -1;
		RQHI ABCDEFGHIJKLMNOPQRSTUVWXYZ -1;
		Stop;
	}
}

// A weapon shown by its own pickup sprite: the frame its Spawn state starts on.
// Sprites and voxels show; a pickup drawn by a MODEL shows its sprite instead
// (MODELDEF is keyed to the pickup's own class).
class RSQTR_Icon : Actor
{
	String wearing;

	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP +BRIGHT
		RenderStyle "Normal";     // solid (owner 11-05 01:07: "holstered models are like, see through?")
		Radius 1; Height 1;
	}
	States { Spawn: TNT1 A -1; Stop; }

	// Shown as the weapon's own PICKUP, as it looks lying in the world: its sprite,
	// the voxel a voxel pack gives that sprite, or the 3D model a weapon pack binds to
	// it. MODELDEF binds a model to a class exactly (a subclass does not inherit it), so
	// A_ChangeModel borrows the weapon's model definition for this actor -- the way
	// the owner's RS_Holsters showed its stored guns. The frame worn is the first
	// visible state of the pickup's Spawn sequence (Brutal Doom's often start TNT1).
	int reTic;      // the next tic its model is put back (bugfix 2026-11-27, owner's pick)
	void Wear(String cls, double sc, double al)
	{
		// ITS MODEL IS PUT BACK every REWEAR tics: BD22 VR's voxel pass (rsq/voxels.zs) swaps a fresh actor's borrowed model
		// for its voxel holder, and every voxel option change strips models off every actor; the holstered gun then showed
		// as a voxel or a flat sprite until it changed. Re-worn here, it is right again within REWEAR tics.
		if (cls != wearing || level.maptime >= reTic)
		{
			reTic = level.maptime + 5;
			wearing = cls;
			class<Actor> c = cls;
			let d = c ? GetDefaultByType(c) : null;
			State st = d ? d.SpawnState : null;
			int tnt = GetSpriteIndex('TNT1');
			for (int i = 0; i < 16 && st && st.sprite == tnt; i++) st = st.NextState;
			let rig = RSQTR_Rig.Get();
			let fit = rig ? rig.GetFit() : null;
			int at = fit ? fit.Find(cls) : -1;
			if (at >= 0 && fit.spr[at] != "")
			{
				// MEASURED: the frame the table names (the model you hold), drawn by the
				// class it names
				sprite = GetSpriteIndex(Name(fit.spr[at]));
				frame = fit.frn[at];
				A_ChangeModel(Name(fit.holder[at]));
				SetModelFlag(MDL_USEACTORPITCH | MDL_USEACTORROLL);
			}
			else if (st && st.sprite != tnt)
			{
				sprite = st.sprite; frame = st.Frame;
				A_ChangeModel(at >= 0 ? Name(fit.holder[at]) : Name(cls));
				// Pickup models seldom turn with their actor's pitch and roll (they lie on
				// the floor); these do, so the gun can hang as worn. Voxels too.
				SetModelFlag(MDL_USEACTORPITCH | MDL_USEACTORROLL);
			}
			else { sprite = tnt; frame = 0; }
		}
		Scale = (sc, sc);
		Alpha = al;
		int want = al >= 0.999 ? STYLE_Normal : STYLE_Translucent;
		if (GetRenderStyle() != want) A_SetRenderStyle(al, want);
		bINVISIBLE = false;
	}

	Vector3 placed;		// where it was Placed (its middle goes here), for the mirror
	Vector3 cOff;		// its middle in model axes, scaled, when Fit moved it
	bool hasOff;
	bool tall;          // ...and its height goes over the pixel stretch (rig.zs WornPut)

	bool hung;          // on a bone of RS Engine's body (rig.zs WornHang)
	void Place(Vector3 at)
	{
		if (hung)
		{
			hung = false;
			let sv = ServiceIterator.Find(/*keep*/"RSA_HolsterService").Next();
			if (sv) sv.GetInt("free", "", 0, 0, self);
		}
		placed = at;
		hasOff = false;
		RSQTR_Carry.Put(self, at);
	}

	// SIZED AND TURNED BY MEASURE (fit.zs): a measured gun is shown `metres` long whatever
	// its pickup's size, turned so its muzzle goes where (a, p, r) says, and moved so its
	// middle is where it was Placed; one not measured keeps its pickup size times
	// `fallback` and its own facing.
	// fitAt: the row of `wearing` in the rig's fit table, when the caller looked it up already (DrawMarkers, after Wear:
	// performance, 2026-11-27); -2 looks it up here, as before
	void Fit(double metres, double fallback, double a, double p, double r, int fitAt = -2)
	{
		let rig = RSQTR_Rig.Get();
		let fit = rig ? rig.GetFit() : null;
		int at = fitAt != -2 && fit ? fitAt : (fit && wearing != "" ? fit.Find(wearing) : -1);
		if (at < 0)
		{
			Scale = (fallback, fallback);
			angle = a; pitch = p; roll = r;
			return;
		}
		// A squat pickup (a missile pod, a box) is not a long gun: it never grows past a
		// pistol's size, even on the back.
		if (fit.squat[at] > 0.7) metres = min(metres, RSQTR_Rig.Num("rsqtr_icon_m", players[consoleplayer], 0.25));
		if (fit.real[at] > 0) metres = min(metres, fit.real[at]);     // never bigger than it is in the hand (2026-12-22)
		double s = metres * RSQTR_Body.Upm() / fit.len[at];
		Scale = (s, s);
		// still backwards in your pack? listed in "Flip These Guns" (rsqtr_icon_flip)
		double cy = fit.yaw[at], cp = fit.pitch[at];
		if (RSQTR_Fit.Listed(wearing, players[consoleplayer])) { cy += 180; cp = -cp; }
		double oa, op, orl;
		RSQTR_Fit.Compose(a, p, r, cy, cp, oa, op, orl);
		// THE ENGINE DRAWS AN ACTOR'S ROLL AS fit.zs's Basis MEANS IT (rig 2026-11-24, tools/rigtest/fitcal: a BrutalPistol
		// hung in 8 turns, the chest hangs among them, its drawn outline against its mesh placed by a fitted camera: outline
		// overlap 0.74 with Basis(angle, pitch, +roll), at most 0.48 with -roll). So the actor gets orl itself.
		// The 11-23 flip (roll = -orl) was read off chest guns centred by a stale RSQTRFIT (measured on BD22Q, whose meshes' middles sat 9 units to the side of BD22 VR's): drawn turned the mirror
		// way and centred for the meant turn, the right chest's gun hung in the middle of the chest (owner 11-24).
		angle = oa; pitch = op; roll = orl;
		// its middle, not its origin, on the spot it was Placed at (call after Place)
		Vector3 F, L, U;
		[F, L, U] = RSQTR_Fit.Basis(oa, op, orl);
		Vector3 c = fit.Centre(at) * s;
		cOff = c; hasOff = true;
		// (the model's squash by the pixel stretch is in the table: tools/measure_pickups.py place())
		RSQTR_Carry.Put(self, pos - (F * c.x + L * c.y + U * c.z));
	}
}
