// THE TRAINING ROOM'S OWN PIECES (2026-12-12, phase 2): its two props, voxels drawn by tools/training/gen_training_props.py
// (owner: "keep them VOXEL"; Controls/VOXELDEF.txt maps their sprites to voxels/*.kvx, sprites/*.png are the fallback),
// and the door through which RSQ Distance Grab's news reaches the room. Nothing here is used outside the map RSQTRAIN.

// the target dummy: Barrel Alley's target and the specials wing's practice dummies. Not a monster (no AI, no kill
// count, no aim assist pulls onto it): a straw body on a post that takes a few hits and goes down. The room puts it back.
class RSQCT_Dummy : Actor
{
	Default
	{
		Health 40;
		Radius 12;
		Height 56;
		Mass 400;
		PainChance 0;
		+SHOOTABLE
		+SOLID
		+NOBLOOD
		+DONTTHRUST
		Tag "TARGET DUMMY";
		DeathSound "misc/gibbed";
	}
	States
	{
	Spawn:
		RQDU A -1;
		Stop;
	Death:
		RQDU A 4 A_Scream;
		RQDU A 4 A_NoBlocking;
		TNT1 A 1;
		Stop;
	}
}

// INSERT COIN's coin: turns over the coin plate (VOXELDEF's Spin), touched by nothing
class RSQCT_Coin : Actor
{
	Default
	{
		+NOGRAVITY
		+NOBLOCKMAP
		+NOINTERACTION
		+BRIGHT
		Radius 8;
		Height 16;
	}
	States
	{
	Spawn:
		RQCN A -1 Bright;
		Stop;
	}
}

// RSQ DISTANCE GRAB'S NEWS (its RSQDG_Events, feel.zs): every service whose class name holds "GrabEventService" is told
// GetInt("grab.event", what, hand, fromAir, thing, 'RSQ_DistanceGrab') for pull.lock, pull.start, pull.caught, hold.throw,
// hold.drop, throw.hit, ... ("the answer is ignored: an event is news"). The same door is also asked two questions
// ("pickup.first", "pickup.claim"): 0, nobody here takes a pickup. Passed on to the Training Room's handler on its map.
class RSQCT_TrainGrabEventService : Service play
{
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (!(request == "grab.event")) return 0;
		if (stringArg == "pickup.first" || stringArg == "pickup.claim") return 0;
		let h = RSQCT_Training(EventHandler.Find("RSQCT_Training"));
		if (h && h.active) h.GrabEvent(stringArg, intArg, Actor(objectArg));
		return 0;
	}
}
