// RSQ_Avatar -- the pieces of the body.
//
// Each piece is a world actor that carries one rigid MD3 model. World actors, not weapon-layer models, because
// a weapon layer is drawn after the world on top of everything, cannot be seen in a mirror, and can only ride
// the main hand unless a weapon owns it (survey 11_HUD_MODELS section 5). A world actor has none of those
// limits, and the price is one tic of lag behind the hand, which the handler leads out.
//
// RIGID, NOT SKINNED. The first build bent skinned IQM limbs by keyframe; on the series' test rig the renderer
// never applies an IQM's bones (see tools/bake.py), so every piece here is a plain MD3 and a limb is two of
// them. The engine glides each one between tics by itself: position always, angles with +INTERPOLATEANGLES.
//
// One class per piece because a MODELDEF block binds to exactly the class it names.

class RSQAV_Part : Actor
{
	bool fresh;         // set by the handler when it spawns the piece (RSQAV_Handler.Make)
	int worn;           // the picture it wears (skins.zs): 0 its own

	Default
	{
		// SMALL, FOR SPEED. Nothing collides with a piece, so its size only costs: every move relinks the actor into
		// the sectors within its render radius (p_maputl.cpp:498), and the renderer's light pass walks the same
		// circle per piece per eye. 16 units still reaches the next sector when you stand in a doorway.
		Radius 1;
		Height 1;
		RenderRadius 16;
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTELEPORT
		+DONTSPLASH
		+NOTONAUTOMAP
		+SYNCHRONIZED
		// Without this a limb turns in 35 steps a second (models.cpp:89-92).
		+INTERPOLATEANGLES
		RenderStyle "Normal";
	}

	States
	{
	Spawn:
		// A real sprite name on purpose: an actor on TNT1 (sprite 0) is thrown out by the renderer before it
		// ever looks for a model (hw_sprites.cpp:795). RQAVA0 is a 1x1 clear pixel in this pk3.
		RQAV A -1;
		Stop;
	// Never entered: they only make the engine know the other sprite names, which the handler switches a piece to
	// for per-pixel light and for the blue skin (MODELDEF.txt; rsqav_lit, rsqav_armor). Each is a clear pixel too.
	Looks:
		RQAP A -1;
		RQBV A -1;
		RQBP A -1;
		RQDV A -1;	// body 1
		RQDP A -1;	// body 1
		RQEV A -1;	// body 1
		RQEP A -1;	// body 1
		RQMA A -1; RQMB A -1; RQMC A -1; RQMD A -1; RQME A -1; RQMF A -1; RQMG A -1; RQMH A -1;	// the holsters (tools/mounts.py)
		Stop;
	}
}

class RSQAV_Torso : RSQAV_Part {}

// The head, and the ring of collar armour within a hand's width of your eyes. Both would fill your view from
// the inside, so they are drawn only in mirrors (hw_sprites.cpp:839-848).
class RSQAV_Head : RSQAV_Part
{
	Default
	{
		+ONLYVISIBLEINMIRRORS
	}
}
class RSQAV_Collar : RSQAV_Head {}

class RSQAV_UArmR : RSQAV_Part {}
class RSQAV_UArmL : RSQAV_Part {}
class RSQAV_FArmR : RSQAV_Part {}
class RSQAV_FArmL : RSQAV_Part {}
// The hands' five finger poses are five frames of one MD3; the handler sets the frame.
class RSQAV_HandR : RSQAV_Part {}
class RSQAV_HandL : RSQAV_Part {}
class RSQAV_ThighR : RSQAV_Part {}
class RSQAV_ThighL : RSQAV_Part {}
class RSQAV_ShinR : RSQAV_Part {}
class RSQAV_ShinL : RSQAV_Part {}
class RSQAV_FootR : RSQAV_Part {}
class RSQAV_FootL : RSQAV_Part {}
// THE HOLSTERS ON THE BODY (tools/mounts.py; 2026-12-24, the owner): one on each thigh, two on the chest, a plate on the back
class RSQAV_HolR : RSQAV_Part {}
class RSQAV_HolL : RSQAV_Part {}
class RSQAV_ChestR : RSQAV_Part {}
class RSQAV_ChestL : RSQAV_Part {}
class RSQAV_Back : RSQAV_Part {}
