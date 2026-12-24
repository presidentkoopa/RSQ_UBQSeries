// WHAT HAPPENS TO YOU SHOWS ON YOUR ARMS (2026-12-24, the owner: "melee all six"). The looks are tools/look.fp; which name is which: tools/looks.py, in the same order as here.
//
//   Berserk Veins     berserk: glowing veins, swelling with a heartbeat, both arms; hard for its first forty seconds, then a glow that stays as long as it does. And you breathe harder
//   Level-Up Sweep    Gun Bonsai's level-up: a white flash runs down the arm of the gun that got it, shoulder to hand, twice. Your own level: both arms
//   Near Death        under a quarter of your health the arms glitch, under an eighth they tear. A hand on the wound (gestures.zs) quiets it
//   Elements          fire, lightning, acid or poison on a gun (Gun Bonsai's): it creeps up the arm that holds it, the longer you hold it the further
//   Solid Gold        invulnerable: all of you. It blinks before it runs out
extend class RSQAV_Handler
{
	enum ELook { LK_NONE, LK_ZERK, LK_ZERK2, LK_SWEEP, LK_GLITCH, LK_GLITCH2, LK_FIRE, LK_FIRE2, LK_SHOCK, LK_SHOCK2, LK_ACID, LK_ACID2, LK_GOLD }
	transient int lkArm[4];              // this tic's: the upper arm and the forearm of the gun hand, then of the other
	transient bool lkGold;
	transient int lkRun[2];              // the sweep: tics into it + 1
	transient int lkEl[2], lkElFor[2], lkElAt[2]; transient Weapon lkElGun[2];
	transient double lkHard;             // how hard he breathes for it (gestures.zs GeAlive)

	// (a pack with a body of its own has pictures of its own: no look where there is no name for it)
	transient int lkBody; transient bool lkHas;
	private void Looks(PlayerInfo p, PlayerPawn pmo)
	{
		if (lkBody != body + 1) { lkBody = body + 1; lkHas = TexMan.CheckForTexture(RSQAV_B.Skin(body, false) .. "_o.png", TexMan.Type_Any).IsValid(); }
		if (!lkHas) { lkGold = false; lkHard = 0; for (int i = 0; i < 4; i++) lkArm[i] = 0; return; }
		let inv = Powerup(pmo.FindInventory("PowerInvulnerable", true));
		lkGold = inv && GeOn(GE_GOLD) && !(inv.EffectTics > 0 && inv.EffectTics < 4 * TICRATE && (level.maptime / 5) % 2);
		let zk = PowerStrength(pmo.FindInventory("PowerStrength", true));
		int zerk = zk && GeOn(GE_ZERK) ? (zk.EffectTics < 40 * TICRATE ? 2 : 1) : 0;      // (it counts up)
		lkHard += ((zerk == 2 ? 0.9 : zerk ? 0.35 : 0.0) - lkHard) * 0.03;
		int most = max(1, pmo.GetMaxHealth(true)), dying = GeOn(GE_DYING) && geCalm < 0.5 && pmo.health > 0 ? (pmo.health * 8 < most ? 2 : pmo.health * 4 < most ? 1 : 0) : 0;
		for (int r = 0; r < 2; r++)
		{
			int up = zerk ? LK_ZERK + zerk - 1 : 0, fo = up;
			int el = LkElement(p, pmo, r);
			if (el)
			{
				// up the arm: first the forearm, thinly; then thick, and the upper arm after it
				int kind = el & 1 ? LK_FIRE : el & 2 ? LK_SHOCK : LK_ACID;
				fo = kind + (lkElFor[r] > 90 ? 1 : 0);
				if (lkElFor[r] > 260) up = kind + (lkElFor[r] > 1000 ? 1 : 0);
			}
			if (dying) { up = LK_GLITCH + dying - 1; fo = up; }
			if (lkRun[r])
			{
				int t = lkRun[r]++ - 1, k = t % 16;
				if (k < 6) up = LK_SWEEP;
				else if (k < 11) fo = LK_SWEEP;
				if (t >= 31) lkRun[r] = 0;
			}
			if (lkGold) { up = LK_GOLD; fo = LK_GOLD; }
			lkArm[r * 2] = up; lkArm[r * 2 + 1] = fo;
		}
	}
	// Gun Bonsai's elements on this hand's gun, from its own service, once a second (as FX Lab Guns asks: rsqfxg_handler.zs Element). 1 fire, 2 lightning, 4 acid or poison
	private int LkElement(PlayerInfo p, PlayerPawn pmo, int r)
	{
		if (!GeOn(GE_ELEMENTS)) return 0;
		Weapon w = r ? p.OffhandWeapon : p.ReadyWeapon;
		if (w != lkElGun[r]) { lkElGun[r] = w; lkEl[r] = 0; lkElFor[r] = 0; lkElAt[r] = 0; }
		if (!w || geBare[r]) return 0;
		if (level.maptime >= lkElAt[r])
		{
			lkElAt[r] = level.maptime + TICRATE; lkEl[r] = 0;
			let sv = RSQTR_Lookup.Find(/*keep*/"RSQGB_Service").Next();
			String s = sv ? sv.GetString("upgrades", "", r, 0, pmo) : "";
			Array<String> ups; if (s != "") s.Split(ups, "|");
			for (int i = 0; i < ups.Size(); i++)
			{
				Array<String> f; ups[i].Split(f, ":");
				if (f.Size() < 5 || f[4] != "1" || f[1].ToInt() < 1) continue;
				String c = f[3];
				if (c ~== /*keep*/"TFLV_Upgrade_IncendiaryShots") lkEl[r] |= 1;
				else if (c ~== /*keep*/"TFLV_Upgrade_ShockingInscription") lkEl[r] |= 2;
				else if (c ~== /*keep*/"TFLV_Upgrade_CorrosiveShots" || c ~== /*keep*/"TFLV_Upgrade_PoisonShots") lkEl[r] |= 4;
			}
		}
		if (lkEl[r]) lkElFor[r]++; else lkElFor[r] = 0;
		return lkEl[r];
	}
	// (which hand: the one whose gun is at the new level, or one below it, its record still on the way; VisualRewards and FX Lab Guns do the same)
	private void LkLevel(PlayerPawn pmo, int gun, int lv)
	{
		if (!GeOn(GE_SWEEP)) return;
		int only = -1;
		let sv = RSQTR_Lookup.Find(/*keep*/"RSQGB_Service").Next();
		if (gun == 1)
		{
			only = 0;
			if (sv)
			{
				int a = sv.GetInt("level", "", 0, 0, pmo), b = sv.GetInt("level", "", 1, 0, pmo);
				if (!(a == lv || a == lv - 1) && (b == lv || b == lv - 1)) only = 1;
			}
		}
		for (int r = 0; r < 2; r++) if (only < 0 || only == r) lkRun[r] = 1;
	}
}
