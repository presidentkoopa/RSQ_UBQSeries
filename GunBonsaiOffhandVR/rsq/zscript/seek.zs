// Gun Bonsai VR: no seeking dying bodies (2026-12-19).
//
// Brutal Doom and XMVE replace a killed monster with a "dying body" actor (DyingImp, BrutalizedZombieman, ...): +ISMONSTER
// and shootable, so a seeker's look-around (A_SeekerMissile with SMF_LOOK -- Gun Bonsai's Homing Shots) locks onto the
// corpse and spends the shot there. Rig (TestRig/gbovr/hrprobe, owner's order): a level-5 homing rocket fired past a DyingImp
// locked onto it and blew up on it in 10 tics. +CANTSEEK is the engine's own "seekers skip me" flag; the class-name test
// is TFLV_Util.IsDyingBody, the one the double-kill fix uses, and it runs only for +ISMONSTER -COUNTKILL things.
class RSQGB_Seek : EventHandler
{
	override void WorldThingSpawned(WorldEvent e)
	{
		let a = e.Thing;
		if (a && a.bISMONSTER && !a.bCOUNTKILL && TFLV_Util.IsDyingBody(a)) a.bCANTSEEK = true;
	}
}
