// RSQ Environment: STAND-INS for the three mods that live in here now (OpenWindows, LiveReverb, MTO Liquids; 2026-12-22), so
// that the old pk3s may stay in the load order (before this one). A save made with LiveReverb loads only while its pk3 is
// still there: the game checks which script files were loaded, and in what order. Tried on the rig, both ways:
//   old pk3s left in: an old save loads, saves, loads again, the next map starts; nothing is done twice.
//   old pk3s taken out: a new game is fine; an old save is refused with a line of text (without acs/lr_script.o: a crash).
//   acs/lr_script.o is LiveReverb's own compiled script with every instruction set to "end": of two with one name the game
//     takes the last, so the old one is silent. windows_events.zs in this pack's root (empty) takes the place of OpenWindows'
//     code in the same way, and its handler is the empty one here. MTO's actors and floors are the same as ours.
class windows_EventHandler : EventHandler {}
class DistanceCheckerCeiling : Actor
{
	States
	{
	Spawn:
	Death:
		TNT1 A 1;
		TNT1 A 3;
		Stop;
	}
}
