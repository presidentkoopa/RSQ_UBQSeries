// RSQ_ArcadeSystems -- THE KNIFE SWITCH (owner 2026-12-23 12:50: "some way to raise or lower monster tiers?"). A big old double throw switch on the east wall,
// beside the red hallway's mouth, and thirteen lamps up the wall by it in the monster tiers' colors: the one that stands is lit. The model is tools/arcade/forge/gold.py's.
//
//   UP      one color harder. Free: harder pays more gold as it is
//   DOWN    one color easier, 150 gold
// Twice each way a visit. A hand takes the grip and throws it; let go, it falls back out. Without a headset: use, looking over the hinge or under it.
// WHAT MOVES: RSQ Miniboss's Rank, which is what writes the monsters' color (its RSQMB_Service "rank.step"); without RSQ Miniboss, RSQ Monsters' World Tier itself.
// Without either there is no switch.
class RSQAS_PropSwitch : RSQAS_Prop {}
class RSQAS_PropThrow : RSQAS_Prop {}
class RSQAS_PropTierLamp : RSQAS_Prop {}                         // frames A to M: the thirteen lit; N to Z: out
class RSQAS_PropTierHalo : RSQAS_Prop { Default { RenderStyle "Add"; Alpha 0.9; } }

class RSQAS_SwitchToy : RSQAS_Toy
{
	const SWX = -447.6; const SWY = 204.0; const HINGEZ = 35.0; const HINGEOUT = 2.6; const REACH = 13.2;
	const LAMPS = 13; const LAMPY = 15.0; const LAMPZ = 11.67; const LAMPSTEP = 4.167;          // (map heights: its model is not stretched, as its lever turns)
	const EASIER = 150; const TWICE = 2;
	const FULL = 76.0;                                           // degrees up or down, in the jaws
	Actor bar, lamp[LAMPS], halo;
	int ups, downs, holding, lit, wait, showNow, autoT, autoWay, tagWas;
	double swing;
	bool thrown;
	Array<Actor> tag;

	static Service Of(String n) { let it = ServiceIterator.Find(n); return it.Next(); }
	static Service Ranker() { let s = Of("RSQMB_Service"); return s && s.GetInt("rank.tier") > 0 ? s : null; }
	static CVar World()
	{
		let on = CVar.FindCVar("rsq_mon_bdtier");
		if (on && !on.GetBool()) return null;
		return CVar.FindCVar("rsq_mon_worldtier");
	}
	static int Tier()
	{
		let s = Ranker();
		if (s) return s.GetInt("rank.tier");
		let c = World();
		return c ? clamp(c.GetInt(), 1, LAMPS) : 0;
	}
	Vector3 Grip() { return (SWX + HINGEOUT + REACH * cos(swing), SWY, HINGEZ + REACH * sin(swing) / level.pixelstretch); }

	override void Lay()
	{
		bar = null; halo = null; holding = -1; swing = 0; thrown = false; autoT = 0; wait = 0; tagWas = -1; tag.Clear();
		lit = Tier();
		if (lit < 1) return;
		Put("RSQAS_PropSwitch", (SWX, SWY, 0), 270);
		bar = Put("RSQAS_PropThrow", (SWX + HINGEOUT, SWY, HINGEZ), 0);
		for (int i = 0; i < LAMPS; i++) lamp[i] = Put("RSQAS_PropTierLamp", (SWX + 0.95, SWY - LAMPY, LAMPZ + i * LAMPSTEP), 270);
		halo = Put("RSQAS_PropTierHalo", (SWX + 1.6, SWY - LAMPY, LAMPZ), 270);
		Write((SWX + 1.9, SWY, 0), 0);
		Light(lit);
	}
	override void Wipe() { Untag(); Super.Wipe(); }
	void Untag() { for (int i = 0; i < tag.Size(); i++) if (tag[i]) tag[i].Destroy(); tag.Clear(); }
	void Light(int t)
	{
		lit = clamp(t, 1, LAMPS);
		for (int i = 0; i < LAMPS; i++) if (lamp[i]) lamp[i].frame = i + 1 == lit ? i : i + LAMPS;
		if (halo) { halo.frame = lit - 1; halo.SetOrigin((halo.pos.xy, LAMPZ + (lit - 1) * LAMPSTEP), false); }
	}
	// what down costs, between the lower jaws: gold when he can pay it and it will go
	void Price(PlayerPawn mo)
	{
		let b = Of("RS_ScoreService");
		int now = !b ? 0 : downs < TWICE && lit > 1 && b.GetInt("gold", "", 0, 0, mo) >= EASIER ? 1 : 2;
		if (now == tagWas) return;
		tagWas = now;
		Untag();
		if (now) page.Text(String.Format("%d", EASIER), now == 1 ? "Y" : "R", 0.105, -2.5, 30.3, 0.3, tag);
	}

	void Throw(int dir, PlayerPawn mo)
	{
		bool go = dir > 0 ? ups < TWICE && lit < LAMPS : downs < TWICE && lit > 1;
		let b = Of("RS_ScoreService");
		if (go && dir < 0 && b) go = b.GetInt("gold", "", 0, 0, mo) >= EASIER;
		int t = 0;
		if (go)
		{
			let s = Ranker();
			let c = World();
			if (s) t = s.GetInt("rank.step", "", dir);
			else if (c) { t = clamp(c.GetInt() + dir, 1, LAMPS); c.SetInt(t); }
		}
		if (t < 1) { Say("rsqas/switch_no", bar); return; }
		if (dir > 0) ups++; else { downs++; if (b) b.GetInt("gold.spend", "switch", EASIER, 0, mo); }
		{ let hr = RSQAS_Handler(EventHandler.Find("RSQAS_Handler")); if (hr && hr.run && hr.run.valid) { hr.run.tint = clamp(hr.run.tint + dir, -12, 12); hr.run.Save(); } }      // (it stays so for the run: run.zs Tier)
		wait = 70;                                              // (a server setting's new value lands some tics later: until then the lamp is what was done here)
		Light(t); tagWas = -1;
		Say("rsqas/switch_throw", bar); Say("rsqas/switch_lamp", halo);
		Console.Printf("RSQAS switch: the monsters' color is %d now", t);
	}

	override void Step(RSQAS_ToyHands h)
	{
		if (!bar) return;
		let mo = h.mo;
		if (wait > 0) wait--;
		if (level.maptime % 9 == 2)
		{
			int t = Tier();
			if (t == lit) wait = 0;
			else if (t > 0 && wait == 0) Light(t);
			Price(mo);
		}
		if (holding < 0 && autoT <= 0)
			for (int i = 0; i < 2; i++)
			{
				if (!h.good[i]) continue;
				if (!h.vr)
				{
					if (!h.press[i]) continue;
					Vector3 e = (mo.pos.xy, mo.player.viewz);
					double far = h.way[i].x < -0.2 ? (SWX + 6 - e.x) / h.way[i].x : 999;
					double y = e.y + h.way[i].y * far - SWY, z = e.z + h.way[i].z * far - HINGEZ;
					if (far > 72 || abs(y) > 10 || abs(z) > 18) continue;
					autoT = 24; autoWay = z >= 0 ? 1 : -1;
					break;
				}
				if (h.Off(i, Grip()) > 6.5) continue;
				h.Want(i);
				if (h.press[i]) { holding = i; Say("rsqas/switch_take", bar); break; }
			}
		double to = 0, stiff = 0.22;
		if (holding >= 0)
		{
			if (h.good[holding] && h.grip[holding])
			{
				h.Want(holding);
				Vector3 p = h.palm[holding];
				to = clamp(atan2((p.z - HINGEZ) * level.pixelstretch, max(1.5, p.x - SWX - HINGEOUT)), -FULL, FULL);
				stiff = 0.6;
			}
			else holding = -1;
		}
		else if (autoT > 0) { autoT--; to = autoT > 8 ? autoWay * FULL : 0; stiff = 0.35; }
		swing += (to - swing) * stiff;
		if (!thrown && abs(swing) > FULL - 8) { thrown = true; Throw(swing > 0 ? 1 : -1, mo); }
		if (thrown && abs(swing) < 22) thrown = false;
		bar.pitch = -swing;
		if (holding >= 0) h.Hold(holding, "grip", Grip(), true);
	}
}
