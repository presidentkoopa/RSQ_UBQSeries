// RSQ Portal Gun -- THE GUN (forged: RS_Forge2 examples/gadgets/portalgun). Trigger: the lab's portal. Alt fire: Hell's. Reload: both shut.
// It is drawn in four layers: the gun with the hand on it, the ring that turns, the door that stands still in it, and the keys on their chain.
//   the ring   a shot sends it round, and it comes to rest with the side that was shot to the left
//   the door   a little night; with a portal open, what the last one sees, live: look through the ring and see round the corner
//   the lamps  at the back: which of the two are open
//   the keys   hang from the gun by their own weight, lag, swing on, and jingle
class RSQPG_Gun : Weapon
{
	mixin RSQPG_CarryArms;
	const LAYER = 7400;                                        // ring, door, keys; the other hand's thirty on
	double turn, turnTo; int pulled, looks, bodyIs;             // the ring, degrees; tics the trigger is seen back; whose hands
	Vector3 wt, wtWas; int swung, rang;                        // the keys' weight, on the map with true heights, now and a tic ago
	Default
	{
		Weapon.SlotNumber 7; Weapon.SlotPriority 0.1; Weapon.SelectionOrder 9000; Weapon.AmmoUse 0; Weapon.Kickback 0;
		Tag "$RSQPG_TAG"; Inventory.PickupMessage "$RSQPG_GOT"; Inventory.PickupSound "rsqpg/up"; Weapon.UpSound "rsqpg/up"; Radius 16; Height 20;
		+WEAPON.NOALERT +WEAPON.NOAUTOFIRE +WEAPON.AMMO_OPTIONAL +WEAPON.ALT_AMMO_OPTIONAL +INVENTORY.UNDROPPABLE +WEAPON.NO_AUTO_SWITCH
	}
	States
	{
	Spawn: PGGF A -1; Stop;
	Select: PGGN A 1 { Lay(); A_Raise(18); } Loop;
	Deselect: PGGN A 1 A_Lower(18); Loop;
	Ready: PGGN A 1 { Lay(); A_WeaponReady(WRF_ALLOWRELOAD); } Loop;
	Fire: PGGN E 1 Shoot(0); PGGN E 8 Lay; Goto Ready;
	AltFire: PGGN E 1 Shoot(1); PGGN E 8 Lay; Goto Ready;
	Reload: PGGN A 1 Shut(); PGGN A 9 Lay; Goto Ready;
	Ring: PGRG A 1; Loop;
	Door: PGDN A 1 Bright; Loop;
	Keys: PGKA A 1; Loop;
	}
	clearscope int Side() { return bOffhandWeapon ? 1 : 0; }
	action void Lay()
	{
		int l = LAYER + invoker.Side() * 30;
		if (!player.FindPSprite(l)) A_Overlay(l, "Ring"); if (!player.FindPSprite(l + 1)) A_Overlay(l + 1, "Door"); if (!player.FindPSprite(l + 2)) A_Overlay(l + 2, "Keys");
	}
	action void Shoot(int k)
	{
		let p = PlayerPawn(self); if (!p || !p.player) return;
		int h = invoker.Side(); invoker.pulled = 7;
		Vector3 from = RSQPG_Geo.Hand(p, h), way = RSQPG_Geo.Aim(p, h);
		bool ok = RSQPG_Handler.Put(p, k, from, way, RSQPG_Geo.InVR(p) ? RSQPG_Geo.OnGun(p, h, RSQPG_Forged.Door()) : from + way * 14 - (0, 0, 5));
		p.A_StartSound(k == 0 ? "rsqpg/fire0" : "rsqpg/fire1", CHAN_WEAPON, 0, 1.0);
		p.A_StartSound("rsqpg/spin", CHAN_AUTO, 0, 0.5);
		double rest = k == 0 ? 0 : 180, t = invoker.turn; invoker.turnTo = floor(t / 360.0) * 360.0 + rest; while (invoker.turnTo < t + 300) invoker.turnTo += 360;
		RSQPG_Buzzer.Start(p, h, ok ? 0.9 : 0.4, 6);
	}
	action void Shut()
	{
		let p = PlayerPawn(self); if (!p) return;
		if (RSQPG_Handler.ShutAll(p)) { p.A_StartSound("rsqpg/close", CHAN_WEAPON, 0, 0.8); invoker.turnTo = invoker.turn + 180; }
	}

	override void DoEffect()
	{
		Super.DoEffect();
		let p = PlayerPawn(owner); if (!p || !p.player) return;
		int h = Side();
		if ((h ? p.player.OffhandWeapon : p.player.ReadyWeapon) != self) { looks = 0; return; }
		bool fresh = looks++ == 0; int l = LAYER + h * 30, n = p.PlayerNumber();
		let hd = RSQPG_Handler.Get(); if (!hd || n < 0) return;
		turn += clamp((turnTo - turn) * 0.13, -40, 40); if (abs(turnTo - turn) < 0.5) turn = turnTo;
		if (pulled > 0) pulled--;
		if (fresh || level.maptime % 35 == 0) bodyIs = Body(p);
		RSQPG_Portal a = hd.gate[n * 2], b = hd.gate[n * 2 + 1], last = hd.last[n]; bool ao = a && a.Live(), bo = b && b.Live();
		let ps = p.player.FindPSprite(h ? PSP_OFFHANDWEAPON : PSP_WEAPON);
		if (ps && ps.Caller == self) { ps.Sprite = GetSpriteIndex(bodyIs == 0 ? 'PGGN' : bodyIs == 1 ? 'PGGS' : bodyIs == 2 ? 'PGGD' : 'PGGM'); ps.Frame = (ao ? 1 : 0) + (bo ? 2 : 0) + (pulled > 0 ? 4 : 0); }
		ps = p.player.FindPSprite(l); if (ps && ps.Caller == self) ps.Frame = int(turn / 360.0 * RSQPG_Forged.SPIN + 0.5) % RSQPG_Forged.SPIN;
		bool sees = last && last.Live() && rsqpg_peek; if (sees) TexMan.SetCameraToTexture(last, "RSQPGCC", 100);
		ps = p.player.FindPSprite(l + 1); if (ps && ps.Caller == self) ps.Sprite = GetSpriteIndex(sees ? 'PGDC' : 'PGDN');
		ps = p.player.FindPSprite(l + 2); if (ps && ps.Caller == self) Swing(p, h, ps, fresh);
	}
	// a weight at the end of the chain: it goes on as it was going, falls, and is pulled back to its length
	void Swing(PlayerPawn p, int h, PSprite ps, bool fresh)
	{
		double f = 0, s = 0; int HALF = RSQPG_Forged.SWINGS / 2;
		if (RSQPG_Geo.InVR(p))
		{
			Vector3 t = RSQPG_Forged.Tie(), o = Tall(p, RSQPG_Geo.OnGun(p, h, t)), x = Tall(p, RSQPG_Geo.OnGun(p, h, t + (10, 0, 0))) - o, y = Tall(p, RSQPG_Geo.OnGun(p, h, t + (0, 10, 0))) - o, z = Tall(p, RSQPG_Geo.OnGun(p, h, t + (0, 0, 10))) - o;
			double len = z.Length() * 0.1 * RSQPG_Forged.KEYLEN; if (len < 0.01) return;
			if (vr_control_scheme >= 10 ? h == 0 : h == 1) y = -y;             // (the engine mirrors what is in the left hand)
			if (fresh || (wt - o).Length() > 90) { wt = o - (0, 0, len); wtWas = wt; }
			Vector3 go = wt - wtWas; if (go.Length() > 24) go = go.Unit() * 24;
			wtWas = wt; wt += go * 0.955 - (0, 0, 0.27);
			Vector3 d = wt - o; d = d.Unit() * len; wt = o + d; d /= len;
			x = x.Unit(); y = y.Unit(); z = z.Unit();
			f = asin(clamp(-(d dot x), -1, 1)); s = atan2(d dot y, -(d dot z));
			if ((wt - wtWas - go).Length() > 1.1 && level.maptime - rang > 9) { rang = level.maptime; p.A_StartSound("rsqpg/keys", CHAN_AUTO, 0, 0.35); }
		}
		int i = clamp(int(round(f / RSQPG_Forged.SWING)) + HALF, 0, RSQPG_Forged.SWINGS - 1) * RSQPG_Forged.SWINGS + clamp(int(round(max(s, -32) / RSQPG_Forged.SWING)) + HALF, 0, RSQPG_Forged.SWINGS - 1);
		Name q = String.Format("PGK%c", 65 + i / 26); ps.Sprite = GetSpriteIndex(q); ps.Frame = i % 26;
	}
	static Vector3 Tall(PlayerPawn p, Vector3 v) { return (v.x, v.y, v.z * RSQPG_Geo.Ps(p)); }
	// ON RS ENGINE, ITS OWN BODY WORN (2026-12-29): the engine draws that body's hand and closes its fingers round what is held, so no hand is drawn here at all. The one that
	// answers "worn" then is the engine's own service, and it is known by its name; QuestZDoom 17.3 has nothing of that name, so there the answer is always no.
	static bool EngineBody(PlayerInfo p)
	{
		if (!p || !p.mo) return false;
		let it = ServiceIterator.Find("RSQ_BodyWorn");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSA_RSQ_BodyWorn') return s.GetInt("worn", "", 0, 0, p.mo) == 1;
		return false;
	}
	// whose body is worn (RSQ Avatar, asked by name): 0 none, 1 the Slayer, 2 Doomguy
	static int Body(PlayerPawn p)
	{
		if (EngineBody(p.player)) return 0;
		let it = ServiceIterator.Find("RSQ_BodyWorn"); Service s; bool worn = false;
		while (!worn && (s = it.Next())) worn = s.GetInt("worn", "", 0, 0, p) == 1;
		if (!worn) return 3;      // no avatar: the Marine's hand and forearm (2027-01-01, the owner: "everything gets our forearm and hand now, if not using avatar")
		let c = CVar.GetCVar("rsqav_body", p.player); return c && c.GetInt() == 1 ? 2 : 1;
	}
}

// what is seen flying to the wall. The portal itself is there already, and waits for it
class RSQPG_Bolt : Actor
{
	int kind, left;
	Default { +NOINTERACTION +NOGRAVITY +BRIGHT +DONTSPLASH Radius 2; Height 2; }
	static void Send(Vector3 from, Vector3 to, int k, int tics)
	{
		let b = RSQPG_Bolt(Spawn("RSQPG_Bolt", from)); if (!b) return; Vector3 d = to - from;
		b.kind = k; b.left = tics; b.vel = d / max(1, tics); b.angle = RSQPG_Geo.Yaw(d); b.pitch = RSQPG_Geo.Pit(d); b.frame = k;
	}
	override void Tick()
	{
		if (IsFrozen()) return;
		for (int i = 0; i < 4; i++) { Vector3 o = -vel * frandom(0, 1) + (frandom(-1.5, 1.5), frandom(-1.5, 1.5), frandom(-1.5, 1.5)); A_SpawnParticle(RSQPG_Portal.Hue(kind, random(0, 2)), SPF_FULLBRIGHT, random(8, 16), frandom(0.8, 2.0), 0, o.x, o.y, o.z, frandom(-0.3, 0.3), frandom(-0.3, 0.3), frandom(-0.3, 0.3), 0, 0, kind ? 0.03 : 0, 1, -1, -0.08); }
		SetOrigin(pos + vel, true); if (--left <= 0) Destroy();
	}
	States { Spawn: PGBL A -1; Stop; Names: PGBL B 0; Stop; }
}
