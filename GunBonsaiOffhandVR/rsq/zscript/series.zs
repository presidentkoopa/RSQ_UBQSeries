// Gun Bonsai VR: THE SERIES' PLAYER UPGRADES (owner 2026-12-19 01:57 "Series pool", 02:08 "go on 1 - 4"; design/GBOVR_GAMEPLAY.md 8).
// Player upgrades that make another RSQ mod's own system better. Each is offered on a player level-up only while its mod
// answers its service by name (nothing links: without the mod the card never shows), and each works through a hook that mod
// already has, so the mod itself is unchanged. No trees, no pages (the November trees were removed 11-25).
//   Adrenal   (RSQ SlowMo)         every kill adds 4 a level to the adrenaline meter (a kill gives 12 of its own)
//   Battery   (RSQ Flash and Flare) the flashlight's battery gains 1% a level every 5 s, the light on or off (Flash and
//             Flare refills it only while it is off)
//   Armourer  (RSQ Gun Cards, Weapon Condition on) the guns in your hands mend 2 condition a level every 20 s
// Play scope, deterministic (game tics and kills only): the same on every machine.

class RSQGB_Series play
{
	static Service Svc(String n)
	{
		let it = ServiceIterator.Find(n);
		Service s;
		while (s = it.Next()) if (s.GetClassName() == n) return s;
		return null;
	}
	static bool CvOn(String n, bool d) { let c = CVar.FindCVar(n); return c ? c.GetInt() != 0 : d; }
}

class RSQGB_Upgrade_Adrenal : TFLV_Upgrade_BaseUpgrade
{
	const PER_LEVEL = 4;
	const MAX_LEVELS = 5;
	override bool IsSuitableForPlayer(TFLV_PerPlayerStats stats)
	{
		return max_level < MAX_LEVELS && RSQGB_Series.Svc("RSQSM_Service") && RSQGB_Series.CvOn("rsqsm_adrenaline", false);
	}
	override void OnKill(PlayerPawn pawn, Actor shot, Actor target)
	{
		if (!pawn || !target || !target.bISMONSTER || target.bFRIENDLY || TFLV_Util.IsDyingBody(target)) return;
		let s = RSQGB_Series.Svc("RSQSM_Service");
		if (s) s.GetInt("adrenaline.add", "", level * PER_LEVEL, 0, pawn);
	}
	override void GetTooltipFields(Dictionary fields, uint level) { fields.insert("bonus", "+" .. (level * PER_LEVEL)); }
}

class RSQGB_Upgrade_Battery : TFLV_Upgrade_BaseUpgrade
{
	const EVERY = 175;      // 5 s
	const PER_LEVEL = 0.01; // a full battery's share, a level
	const MAX_LEVELS = 5;
	override bool IsSuitableForPlayer(TFLV_PerPlayerStats stats)
	{
		let s = RSQGB_Series.Svc("RSQFF_TorchService");
		return max_level < MAX_LEVELS && s && stats && stats.owner && stats.owner.player
			&& s.GetInt("battery", "", stats.owner.PlayerNumber(), 0, null) >= 0;
	}
	override void Tick(Actor owner)
	{
		if (!owner || !owner.player || owner.Level.maptime % EVERY != 0) return;
		let s = RSQGB_Series.Svc("RSQFF_TorchService");
		if (!s) return;
		int pn = owner.PlayerNumber();
		if (s.GetInt("battery", "", pn, 0, null) >= 1000) return;
		s.GetInt("battery.add", "", pn, self.level * PER_LEVEL, null);
	}
	override void GetTooltipFields(Dictionary fields, uint level) { fields.insert("rate", String.Format("%d%%", level)); }
}

class RSQGB_Upgrade_Armourer : TFLV_Upgrade_BaseUpgrade
{
	const EVERY = 700;      // 20 s
	const PER_LEVEL = 2;    // condition points (a gun is 0-100)
	const MAX_LEVELS = 5;
	override bool IsSuitableForPlayer(TFLV_PerPlayerStats stats)
	{
		let s = RSQGB_Series.Svc("RSQGC_Service");
		return max_level < MAX_LEVELS && s && s.GetInt("cnd.on", "", 0, 0, null) == 1;
	}
	override void Tick(Actor owner)
	{
		if (!owner || !owner.player || owner.Level.maptime % EVERY != 0) return;
		let s = RSQGB_Series.Svc("RSQGC_Service");
		if (!s || s.GetInt("cnd.on", "", 0, 0, null) != 1) return;
		s.GetInt("cnd.repair", "Gun Bonsai VR's Armourer", self.level * PER_LEVEL, 0, owner);
	}
	override void GetTooltipFields(Dictionary fields, uint level) { fields.insert("mend", "+" .. (level * PER_LEVEL)); }
}
