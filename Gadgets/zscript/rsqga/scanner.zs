// RSQ Gadgets -- THE MOTION SCANNER (owner 2026-12-24: "C is a clear motion scanner"; "A battery, then it is dead"). Hold it up and it looks where it points:
// what of theirs is on the move, through the walls, as a red dot on its glass, near ones low and far ones high; it ticks faster the nearer they are. It draws on its battery only
// while it is up, and the figures under the glass are what is left of it.
class RSQGA_Scanner : RSQGA_Tool
{
	const LASTS = 60 * TICRATE;
	const FAR = 1100.0;
	const WIDE = 70.0;				// to each side
	int left;
	bool isUp;
	int seen;						// a bit a dot: 5 bearings by 4 distances (fg_dot0-19, tools/forge_in.py)
	double nearest;
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoUse 0; Weapon.AmmoGive 0; RSQGA_Tool.Most 3; Inventory.Icon "QGAICSCA"; Inventory.PickupMessage "MOTION SCANNER"; Tag "Motion Scanner - Hold it up. It sees them move through walls, for a minute"; }
	override void BeginPlay() { Super.BeginPlay(); left = LASTS; }
	override bool Acts() { return true; }
	override void Act(PlayerPawn pmo) { if (!RSQGA_Geo.InVR(pmo)) Up(pmo, !isUp); }		// on a flat screen the trigger is its switch
	override bool HeldUp() { return true; }
	override void Up(PlayerPawn pmo, bool on)
	{
		if (on == isUp) return;
		isUp = on; seen = 0;
		pmo.A_StartSound("rsqga/click", CHAN_AUTO, CHANF_OVERLAP, 0.7, ATTN_NORM, on ? 1.2 : 0.9);
	}
	override int HeldFrame() { return 22; }
	override void DoEffect()
	{
		Super.DoEffect();
		if (!owner || !owner.player || stock <= 0) return;
		let p = owner.player;
		int h = p.OffhandWeapon == self ? 1 : 0;
		if (h == 0 && p.ReadyWeapon != self) { isUp = false; return; }
		if (!isUp) return;
		if (--left <= 0)
		{
			// dead: it goes, and the next one, if you carry one, is whole
			owner.A_StartSound("rsqga/die", CHAN_AUTO, CHANF_OVERLAP, 0.6, ATTN_NORM, 1.6);
			isUp = false; seen = 0; left = LASTS; stock--;
			return;
		}
		if (level.maptime % 7 == 0) Look(PlayerPawn(owner), h);
		int beat = seen == 0 ? 35 : nearest < FAR * 0.25 ? 9 : nearest < FAR * 0.5 ? 14 : nearest < FAR * 0.75 ? 21 : 28;
		if (level.maptime % beat == 0) { owner.A_StartSound(seen ? "rsqga/blip" : "rsqga/tick", CHAN_AUTO, CHANF_OVERLAP | CHANF_LOCAL, seen ? 0.7 : 0.3); if (seen) RSQGA_Buzzer.Start(owner, h, 0.2, 2); }
	}
	void Look(PlayerPawn pmo, int h)
	{
		seen = 0; nearest = FAR;
		double yaw = pmo.angle;
		if (RSQGA_Geo.InVR(pmo)) { double pit; [yaw, pit] = RSQGA_Geo.Aim(pmo, h); }
		let it = BlockThingsIterator.Create(pmo, FAR);
		while (it.Next())
		{
			let m = it.thing;
			if (!m || !m.bIsMonster || m.health <= 0 || m.bFRIENDLY || m.bDORMANT) continue;
			// on the move: after somebody, or carried along by something
			if (!m.target && m.vel.Length() < 0.5) continue;
			double d = pmo.Distance2D(m), a = Actor.DeltaAngle(yaw, pmo.AngleTo(m));
			if (d > FAR || abs(a) > WIDE) continue;
			nearest = min(nearest, d);
			seen |= 1 << (clamp(int(floor((-a + WIDE) / 28)), 0, 4) + 5 * clamp(int(d / FAR * 4), 0, 3));
		}
	}
	override void Draw(PlayerInfo p)
	{
		Lay2(p, left * 99 / LASTS, double(left) / LASTS);
		if (isUp) for (int i = 0; i < 20; i++) if (seen & (1 << i)) Lay(p, 'QGDT', i);
	}
	override void Travelled() { isUp = false; Super.Travelled(); }
	States { Spawn: QGAI T -1; Stop; }
}
