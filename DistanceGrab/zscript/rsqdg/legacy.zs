// DOORS AND SWITCHES BY HAND LEFT DISTANCE GRAB (2026-12-12, owner: "door lift moves to RSQ Melee -- ONE copy, in Melee",
// then "palm switch moves to RSQ Melee too"): both are RSQ Melee's now (Melee/zscript/rsqml/door.zs). With Distance Grab
// alone a palm on a door or a switch does nothing; with Melee loaded its door answers by name (RSQML_DoorService, near.zs
// MeleeDoor): a hand on a door face does not walk-up grab, and its grip press is the door's.
//
// THE OLD CLASSES, as empty shells, so a game saved before the move loads (Melee's legacy.zs says why: a level's handlers
// and its actors are written into the save by class name and need the class to exist; their old fields are skipped on
// load). Nothing registers or spawns them now and they do nothing.
class RSQDG_Door : EventHandler {}
class RSQDG_PalmSwitch : StaticEventHandler {}	// the palm switch's handler for part of 2026-12-12 (static: never saved; kept by name only)
// A door's voice saved mid-lift: its looping sound is stopped and it goes on its first tic (the door it was lifting is
// left where it hangs; Use opens or closes it as any door).
class RSQDG_DoorVoice : Actor
{
	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP
		RenderStyle "None";
		Radius 1; Height 1;
	}
	override void Tick() { A_StopSound(CHAN_BODY); Destroy(); }
	States { Spawn: TNT1 A -1; Stop; }
}
