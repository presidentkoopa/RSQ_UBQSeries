// THE TRAINING ROOM'S OWN PIECES (2026-12-12, phase 2): its two props, voxels drawn by tools/training/gen_training_props.py
// (owner: "keep them VOXEL"; Controls/VOXELDEF.txt maps their sprites to voxels/*.kvx, sprites/*.png are the fallback),
// the answer buttons and the countdown's spot (2026-12-14), and the door through which RSQ Distance Grab's news reaches the room. Nothing here is used outside the map RSQTRAIN.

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

// THE ANSWER BUTTONS (2026-12-14, the owner's first desktop play, note 6: "the player needs a way to say YES, NO or REPEAT
// INSTRUCTIONS. Buttons, switches or shootables in the room"; 2026-12-14b, playtest note 9: "Buttons overall: BEGIN +
// REPEAT only"). Big arcade plates with their word (sprites RQBT, drawn by tools/training/gen_training_props.py: A BEGIN,
// B REPEAT, C and D the same lit; BEGIN stands in the middle of a row, REPEAT on its right). Shoot one, punch it, touch it
// with a hand, or press Use looking at it (training.zs ButtonsTick): the room's handler is told (Answer). Solid, so walking
// into one never answers it; it takes no damage (DamageMobj answers and returns 0: no other mod hears a hit), and only a
// player's hit counts (a monster's stray shot does not). Not a monster: no kill count, no aim assist, never a target.
class RSQCT_Button : Actor
{
	int kind;          // 1 BEGIN, 2 REPEAT (RSQCT_Training.A_*)
	int booth;         // the booth it answers for (0 the entrance)
	bool side;         // a drill's own REPEAT (the east wall), not the question's row
	int litTics;

	Default
	{
		Radius 42;         // (the plate 42 x 17 pixels at Scale 2: 84 x 34 map units; 2026-12-14b, bigger to read)
		Height 34;
		Health 1000;
		Mass 10000;
		Scale 2.0;
		+SHOOTABLE
		+SOLID
		+NOGRAVITY
		+NOBLOOD
		+DONTTHRUST
		+NOTAUTOAIMED
		+NEVERTARGET
		+NOTONAUTOMAP
		+BRIGHT
		Tag "BUTTON";
	}
	States
	{
	Spawn:
		RQBT A -1 Bright;
		Stop;
	}

	void Setup(int k, int b, bool sd)
	{
		kind = clamp(k, 1, 2);
		booth = b;
		side = sd;
		frame = kind - 1;
	}

	// lit for a moment: the answer was heard
	void Flash()
	{
		litTics = 12;
		frame = kind + 1;
	}

	override void Tick()
	{
		Super.Tick();
		if (litTics > 0 && --litTics == 0) frame = kind - 1;
	}

	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (source && source.player) Press(source);
		return 0;
	}

	void Press(Actor who)
	{
		let h = RSQCT_Training(EventHandler.Find("RSQCT_Training"));
		if (h && h.active) h.Answer(self, who);
	}
}

// a place the room points at for a moment (the mirror's countdown: where it will stand). Nothing to see of its own: the
// words and pops of Visual Rewards are held on it.
class RSQCT_Spot : Actor
{
	Default
	{
		+NOGRAVITY
		+NOINTERACTION
		+NOBLOCKMAP
		+NOTONAUTOMAP
		Radius 4;
		Height 8;
		RenderStyle "None";
	}
	States
	{
	Spawn:
		TNT1 A -1;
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
