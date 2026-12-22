// THE LAUNCH (GBOVR_TREES.md 4.1 A; owner 11-02). What a glove's uppercut lifts carries this until it lands (or LIFE tics):
// who launched it, and when. It only marks the flight ("launch.age", RSQML_Service: RSQ Score's Air Combo).
class RSQML_Launched : Inventory
{
	int pn, at;
	bool flew;

	const LIFE = 105;   // tics: a launch that never comes down (a flyer, a ledge) is forgotten after this

	Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE +INVENTORY.UNCLEARABLE }

	static void Mark(Actor mo, PlayerPawn pawn)
	{
		if (!mo || mo.health <= 0 || mo.player || !pawn) return;
		let t = RSQML_Launched(mo.FindInventory("RSQML_Launched"));
		if (!t) t = RSQML_Launched(mo.GiveInventoryType("RSQML_Launched"));
		if (!t) return;
		t.pn = pawn.PlayerNumber(); t.at = level.maptime; t.flew = false;
	}

	static bool Airborne(Actor mo) { return mo && mo.pos.z > mo.floorz + 1.0 && !mo.bOnMobj; }

	// tics since player pn launched it, while it is still off the floor; -1 otherwise
	static int AgeFor(Actor mo, int pn)
	{
		if (!mo) return -1;
		let t = RSQML_Launched(mo.FindInventory("RSQML_Launched"));
		if (!t || t.pn != pn || !Airborne(mo)) return -1;
		return level.maptime - t.at;
	}

	override void DoEffect()
	{
		Super.DoEffect();
		if (!owner || owner.health <= 0 || level.maptime - at > LIFE) { Destroy(); return; }
		if (Airborne(owner)) flew = true;
		else if (flew && level.maptime - at > 2) Destroy();      // landed
	}
}
