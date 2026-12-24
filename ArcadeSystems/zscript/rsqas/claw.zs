// RSQ_ArcadeSystems -- LUCKY CLAW, the break room's crane game, from the owner's own picture of it (design's 22_lucky_claw_kiosk.png; 2026-12-23 00:36:
// "we had a coooler idea for a crane game"). A hot pink cabinet (tools/arcade/forge/crane.py) with a bin of coloured balls and guns lying in them, each in the colour
// of its rarity: COMMON green, UNCOMMON blue, RARE purple, EPIC gold. A hand on the stick moves the claw. The red button is ONE GRAB, 300 gold. The cyan one
// bets a life: a LUCKY RE-ROLL, everything in the bin thrown out and dealt again a rarity better.
//
// WHAT LIES IN IT (Fill): the guns of whatever weapon set is loaded, dear by their slot; RSQ Gadgets' tools; a legendary on a gun he carries (BD22 VR Reloaded's
// kiosk service, with LegenDoom); a life (RSQ Score); a player level, the marine's helmet (RSQ Gun Bonsai VR). Each is asked for by name: what is not loaded is
// not in the bin. Without RSQ Score there is no gold: three grabs a visit, and nothing to bet.
class RSQAS_ClawTint : RSQAS_ToyPic { Default { Alpha 0.5; } override void BeginPlay() { Super.BeginPlay(); A_SetRenderStyle(Alpha, STYLE_TranslucentStencil); } }        // a prize's rarity, laid over its picture

class RSQAS_CraneToy : RSQAS_Toy
{
	const CRX = -424.0; const CRY = 150.0;
	const HOME_Z = 50.0; const BEAM_Z = 57.8; const HANG_Z = 56.0; const SHELFZ = 23.1;     // (the forged cabinet's: crane.py's BIN, GLASS1, AWAY)
	const PRICE = 300; const SPOTS = 9;
	const COMMON = 0; const UNCOMMON = 1; const RARE = 2; const EPIC = 3;
	Actor claw, cable, stick, beam, trolley, held, heldTint, imp, zombie;
	RSQAS_Puppet pi, pz;
	Array<Actor> prize, tint; Array<String> kind; Array<int> rar;
	Array<Actor> talk, tag;
	RSQAS_Page near1, near2, low;
	String won; int wonRar;
	double cx, cy, cz, leanX, leanY;
	int phase, wait, free, grabs, shown, talkT, slip;     // phase 0 his, 1 down, 2 shutting, 3 up, 4 to the chute, 5 letting go

	static double SpotX(int i) { return i < 2 ? 10 : i < 5 ? 1 : -9; }
	static double SpotY(int i) { static const int Y[] = { -12, 0, -13, -1, 11, -14, -5, 4, 13 }; return Y[i]; }
	static double Pile(double x, double y)          // how high the balls lie there, in the room's own height
	{
		double k = 57.2957795;
		return (38.5 + 2.4 + 1.5 * sin((x * 0.23 + 1) * k) * cos(y * 0.19 * k) + 1.6 * exp(-((x + 9) / 7) * ((x + 9) / 7)) + 0.8 * sin((y * 0.5 + x * 0.3) * k)) / 1.2;
	}
	static color Shade(int r) { return r == 0 ? color(255, 96, 255, 70) : r == 1 ? color(255, 60, 136, 255) : r == 2 ? color(255, 220, 70, 255) : color(255, 255, 178, 30); }
	static String RarName(int r) { return r == 0 ? "COMMON" : r == 1 ? "UNCOMMON" : r == 2 ? "RARE" : "EPIC"; }

	// the others, by name
	Service Of(String n) { let it = ServiceIterator.Find(n); return it.Next(); }
	Service Bank() { return Of("RS_ScoreService"); }
	Service Legends() { let s = Of("RSLD_KioskService"); return s && s.GetInt("ready") == 1 ? s : null; }
	Service Levels() { let s = Of("RSQGB_Service"); return s && s.GetInt("expanded") == 1 ? s : null; }
	PlayerPawn Me() { return players[consoleplayer].mo; }

	override void Lay()
	{
		Put("RSQAS_PropCrane", (CRX, CRY, 0));
		stick = Put("RSQAS_PropStick", (CRX + 23.3, CRY, SHELFZ));
		Put("RSQAS_PropButton", (CRX + 23.2, CRY - 11.5, SHELFZ + 0.1));
		Put("RSQAS_PropButton2", (CRX + 23.2, CRY + 11.5, SHELFZ + 0.1));
		beam = Put("RSQAS_PropBeam", (CRX, CRY, BEAM_Z));
		trolley = Put("RSQAS_PropTrolley", (CRX, CRY, BEAM_Z + 1));
		cable = Put("RSQAS_PropCable", (CRX, CRY, HANG_Z));
		claw = Put("RSQAS_PropClaw", (CRX, CRY, HOME_Z));
		Put("RSQAS_PropGlass", (CRX, CRY, 0));
		Block(CRX, CRY, 19, 76);
		// the two who watch (his picture: an imp and a zombie, one each side)
		pi = RSQAS_Puppet.Make("DoomImp", (CRX + 8, CRY + 58, 0), 0.9); pz = RSQAS_Puppet.Make("ZombieMan", (CRX + 8, CRY + 36, 0), 0.9);
		Write((CRX + 12, CRY + 58, 0), 0); near1 = page; Write((CRX + 12, CRY + 36, 0), 0); near2 = page; Write((CRX + 18.6, CRY, 0), 0); low = page;
		Write((CRX + 19.3, CRY, 0), 0);
		cx = cy = 0; cz = HOME_Z; phase = 0; free = 3 - grabs; held = null; heldTint = null; shown = -1; slip = 0; talkT = 0;
		Fill(0);
	}
	override void Wipe() { Hush(); Untag(); if (pi) pi.Wipe(); if (pz) pz.Wipe(); Super.Wipe(); }

	// ---- the bin
	void Drop1(int i, String k, int r, String pic, double wide)
	{
		TextureID x = RSQAS_Toy.ItemPic(pic);
		if (!x.IsValid()) x = RSQAS_Toy.ItemPic("Clip");
		if (!x.IsValid()) return;
		int w, h; [w, h] = TexMan.GetSize(x);
		double px = SpotX(i), py = SpotY(i), s = min(wide / max(w, 1), 8.0 / max(h, 1));
		Vector3 at = (CRX + px, CRY + py, Pile(px, py) - 1.3);              // sunk a little into the balls
		let g = Actor.Spawn("RSQAS_ToyPic", at, NO_REPLACE); let t = Actor.Spawn("RSQAS_ClawTint", at + (0.15, 0, 0), NO_REPLACE);
		if (!g || !t) { if (g) g.Destroy(); if (t) t.Destroy(); return; }
		g.picnum = x; t.picnum = x; g.scale = (s, s); t.scale = (s, s); t.SetShade(Shade(r));
		all.Push(g); all.Push(t); prize.Push(g); tint.Push(t); kind.Push(k); rar.Push(r);
	}
	void Empty()
	{
		for (int i = 0; i < prize.Size(); i++) { if (prize[i]) prize[i].Destroy(); if (tint[i]) tint[i].Destroy(); }
		prize.Clear(); tint.Clear(); kind.Clear(); rar.Clear();
	}
	void Fill(int luck)
	{
		Empty();
		let mo = Me();
		if (!mo) return;
		// the guns of the set that is loaded, by slot: 1 to 3 common, 4 uncommon, 5 and 6 rare, 7 and over epic
		Array<String> guns; Array<int> dear;
		for (int s = 1; s < 10; s++) for (int j = 0; j < mo.player.weapons.SlotSize(s); j++)
		{
			class<Weapon> c = mo.player.weapons.GetWeapon(s, j);
			if (!c || GetDefaultByType(c).bCheatNotWeapon || GetDefaultByType(c).bPowered_Up || GetDefaultByType(c).bMeleeWeapon) continue;
			String n = c.GetClassName();
			if (n.Left(5) ~== "rsqga") continue;
			TextureID x = RSQAS_Toy.ItemPic(n);
			if (!x.IsValid()) continue;
			guns.Push(n); dear.Push(s <= 3 ? COMMON : s == 4 ? UNCOMMON : s <= 6 ? RARE : EPIC);
		}
		Array<String> tools;
		// the plain ones first, the dear ones last: a third of them for each colour
		static const String GA[] = { "RSQGA_Mine", "RSQGA_MineArms", "RSQGA_MineBall", "RSQGA_Scanner", "RSQGA_Decoy", "RSQGA_Shield", "RSQGA_MineTrip", "RSQGA_Burner", "RSQGA_SentryLight", "RSQGA_SentryGun", "RSQGA_Teleporter", "RSQGA_Car", "RSQGA_SentryHeavy", "RSQGA_Emergency" };
		for (int i = 0; i < GA.Size(); i++) { class<Actor> c = GA[i]; if (c) tools.Push(GA[i]); }
		Array<String> leg; let lg = Legends();
		if (lg) { String all6 = lg.GetString("roll.kiosk", "", 3, 4 + luck * 3); if (all6 != "") all6.Split(leg, ";"); }
		bool gold = Bank() != null, lev = Levels() != null;
		// what each spot holds: the back row is the dear one
		for (int i = 0; i < SPOTS; i++)
		{
			int roll = Random[rsqastoy](0, 99) + (i >= 5 ? 14 : 0), r = roll < 48 ? COMMON : roll < 78 ? UNCOMMON : roll < 100 ? RARE : EPIC;
			r = min(EPIC, r + luck);
			if (r == EPIC && Random[rsqastoy](0, 1))
			{
				if (lev && Random[rsqastoy](0, 1)) { Drop1(i, "level", EPIC, "ArmorBonus", 8); continue; }          // the marine's helmet
				if (gold) { Drop1(i, "life", EPIC, "Soulsphere", 8); continue; }
			}
			if (leg.Size() && Random[rsqastoy](0, 2) == 0)
			{
				Array<String> f; leg[0].Split(f, "|");
				String g = lg.GetString("class", leg[0]);
				if (g != "" && f.Size() >= 3) { Drop1(i, "legend:" .. leg[0], clamp(f[1].ToInt(), 0, 3), g, 13); leg.Delete(0); continue; }
				leg.Delete(0);
			}
			if (tools.Size() && r <= RARE && Random[rsqastoy](0, 3) == 0) { int j = min(tools.Size() - 1, r * tools.Size() / 3 + Random[rsqastoy](0, tools.Size() / 3)); Drop1(i, tools[j], r, tools[j], 9); continue; }
			Array<int> fit;
			for (int d = 0; d < 4 && !fit.Size(); d++) for (int j = 0; j < guns.Size(); j++) if (abs(dear[j] - r) == d) fit.Push(j);
			if (fit.Size()) { int j = fit[Random[rsqastoy](0, fit.Size() - 1)]; Drop1(i, guns[j], r, guns[j], 13); }
			else Drop1(i, r == COMMON ? "ClipBox" : r == UNCOMMON ? "GreenArmor" : r == RARE ? "BlueArmor" : "Soulsphere", r, r == COMMON ? "ClipBox" : r == UNCOMMON ? "GreenArmor" : r == RARE ? "BlueArmor" : "Soulsphere", 9);
		}
	}

	// ---- his gold on the board (without RSQ Score: the grabs he has left)
	void Board()
	{
		let b = Bank();
		int n = b ? max(0, b.GetInt("gold", "", 0, 0, Me())) : free;
		if (n == shown) return;
		shown = n; Rub();
		String s = String.Format("%d", n);
		if (n >= 1000) s = String.Format("%d,%03d", n / 1000, n % 1000);
		page.Text(s, "W", 0.135, -16.4, 28.8, 0, sign);
	}
	void Hush() { for (int i = 0; i < talk.Size(); i++) if (talk[i]) talk[i].Destroy(); talk.Clear(); }
	void Untag() { for (int i = 0; i < tag.Size(); i++) if (tag[i]) tag[i].Destroy(); tag.Clear(); }
	void Speak(bool zom)
	{
		Hush(); talkT = 70;
		if (zom) near2.Text("RIGGED.", "W", 0.22, -10, 62, 0, talk); else near1.Text("DROP IT HERE!", "W", 0.22, -22, 66, 0, talk);
	}

	override void Step(RSQAS_ToyHands h)
	{
		if (!claw || !stick) return;
		if (pi && pi.mo) { pi.Step(); if (pi.ended) pi.Go(pi.Of("Spawn")); }
		if (pz && pz.mo) { pz.Step(); if (pz.ended) pz.Go(pz.Of("Spawn")); }
		if (talkT > 0 && --talkT == 0) Hush();
		if (shut) { if (sign.Size()) Rub(); shown = -1; Hush(); if (phase == 0) return; }                  // (order.zs: out of order)
		else if (level.maptime % 9 == 0) Board();
		bool here = (h.mo.pos.xy - (CRX + 50, CRY)).Length() < 44;
		double wantX = 0, wantY = 0;
		if (phase == 0 && taken) [wantX, wantY] = Guest();                                                 // somebody else has the stick
		else if (phase == 0)
		{
			Vector3 knob = (CRX + 23.3, CRY, 30.3), red = (CRX + 23.2, CRY - 11.5, 24.6), cyan = (CRX + 23.2, CRY + 11.5, 24.6);
			for (int i = 0; i < 2; i++)
			{
				double off = h.Off(i, knob);
				bool steers = h.vr && h.grip[i] && off < 11;                    // (the hand on the stick presses nothing by the way)
				if (h.vr)
				{
					if (off < 8) h.Want(i);
					if (steers) { wantX = clamp((h.palm[i].x - knob.x) / 5, -1, 1); wantY = clamp((h.palm[i].y - knob.y) / 5, -1, 1); }
					if (steers) h.Hold(i, "grip", knob + (leanX * 1.6, leanY * 1.6, 0), true);
					else if (h.Off(i, red) < 8 || h.Off(i, cyan) < 8) h.Hold(i, "open");
				}
				else if (here && h.good[i])                                     // no headset: the claw goes to where he looks, on the pile; use is the red button, and on the cyan one the cyan
				{
					Vector3 e = (h.mo.pos.xy, h.mo.player.viewz);
					double far = clamp((e.z - 36) / max(-h.way[i].z, 0.04), 0, 90);
					wantX = clamp((e.x + h.way[i].x * far - (CRX + cx)) * 0.2, -1, 1);
					wantY = clamp((e.y + h.way[i].y * far - (CRY + cy)) * 0.2, -1, 1);
					if (!h.press[i] || h.way[i].x > -0.3) continue;
					if (h.Off(i, cyan) < 6) { BetLife(h.mo); break; }
					far = (CRX + 20 - e.x) / h.way[i].x;                        // the front of it
					double fy = e.y + h.way[i].y * far - CRY, fz = e.z + h.way[i].z * far;
					if (abs(fy) < 19 && fz > 12 && fz < 64) { Pay(h.mo); break; }
					continue;
				}
				if (!h.vr) continue;
				bool one = h.Touched(i, red, 4.5, 0), life = h.Touched(i, cyan, 4.5, 1);
				if (steers) continue;
				if (one) { Pay(h.mo); break; }
				if (life) { BetLife(h.mo); break; }
			}
			cx = clamp(cx + wantX * 0.35, -12, 12); cy = clamp(cy + wantY * 0.35, -14.5, 14.5);
		}
		if (phase == 0 && taken) { cx = clamp(cx + wantX * 0.35, -12, 12); cy = clamp(cy + wantY * 0.35, -14.5, 14.5); }
		leanX += (wantX - leanX) * 0.3; leanY += (wantY - leanY) * 0.3;
		stick.SetOrigin((CRX + 23.3 + leanX * 1.6, CRY + leanY * 1.6, SHELFZ), true);
		if (phase == 1) { double lowest = Pile(cx, cy) + 7.4; cz -= 0.45; if (cz <= lowest) { cz = lowest; phase = 2; wait = 15; Say("rsqas/claw_shut"); Grab(); } }
		else if (phase == 2) { claw.frame = clamp(3 - wait / 5, 0, 3); if (--wait <= 0) { claw.frame = 3; phase = 3; } }
		else if (phase == 3)
		{
			cz += 0.35;
			if (slip && held && cz > slip) { Lose(); }
			if (cz >= HOME_Z) { cz = HOME_Z; phase = 4; }
		}
		else if (phase == 4)
		{
			Vector2 d = (11.9 - cx, 13.9 - cy);
			if (d.Length() < 0.5) { phase = 5; wait = 24; Give(h.mo); }
			else { d = d / d.Length() * 0.45; cx += d.x; cy += d.y; }
		}
		else if (phase == 5)
		{
			if (held) held.SetOrigin(held.pos - (0, 0, 1.6), true);
			if (heldTint) heldTint.SetOrigin(heldTint.pos - (0, 0, 1.6), true);
			if (claw.frame > 0 && wait % 3 == 0) claw.frame--;
			if (--wait <= 0) { if (held) held.Destroy(); if (heldTint) heldTint.Destroy(); held = null; heldTint = null; claw.frame = 0; phase = 0; Untag(); if (!prize.Size()) Fill(0); }
		}
		claw.SetOrigin((CRX + cx, CRY + cy, cz), true);
		if (beam) beam.SetOrigin((CRX + cx, CRY, BEAM_Z), true);
		if (trolley) trolley.SetOrigin((CRX + cx, CRY + cy, BEAM_Z + 1), true);
		if (cable) { cable.SetOrigin((CRX + cx, CRY + cy, HANG_Z), true); cable.scale = (1, max(0.5, HANG_Z - 2 - cz)); }
		if (held && phase != 5) { held.SetOrigin((CRX + cx, CRY + cy, cz - 9.6), true); if (heldTint) heldTint.SetOrigin((CRX + cx + 0.15, CRY + cy, cz - 9.6), true); }
	}

	// A GUEST AT IT (order.zs): he steers for something, thinks better of it, drops the claw, and it always lets go: nothing leaves the bin but by the player
	bool his; int aims, aimT;
	double, double Guest()
	{
		if (aimT <= 0 || aims >= prize.Size()) { aims = prize.Size() ? Random[rsqastoy](0, prize.Size() - 1) : 0; aimT = Random[rsqastoy](70, 200); }
		if (!prize.Size() || !prize[aims]) { aimT = 0; return 0.0, 0.0; }
		aimT--;
		double dx = prize[aims].pos.x - CRX - cx, dy = prize[aims].pos.y - CRY - cy;
		if (aimT == 0 && abs(dx) < 3 && abs(dy) < 3) { his = true; phase = 1; Say("rsqas/claw_drop"); return 0.0, 0.0; }
		if (aimT % 50 > 38) return 0.0, 0.0;                                                          // (a look at it from the side)
		return clamp(dx * 0.4, -0.8, 0.8), clamp(dy * 0.4, -0.8, 0.8);
	}

	// ONE GRAB 300
	void Pay(PlayerPawn mo)
	{
		let b = Bank();
		if (b ? b.GetInt("gold.spend", "LUCKY CLAW", PRICE, 0, mo) < 0 : free <= 0) { Say("*usefail", mo); return; }
		if (!b) { free--; grabs++; }
		phase = 1; his = false; shown = -1; Say("rsqas/claw_drop");
		if (Random[rsqastoy](0, 2) == 0) Speak(false);
	}
	// OR BET 1 LIFE: LUCKY RE-ROLL
	void BetLife(PlayerPawn mo)
	{
		let b = Bank();
		if (!b || b.GetInt("life.spend", "LUCKY CLAW", 0, 0, mo) < 0) { Say("*usefail", mo); return; }
		Fill(1); Say("rsqas/claw_win");
	}
	void Grab()
	{
		int best = -1; double near = 99;
		for (int i = 0; i < prize.Size(); i++)
		{
			if (!prize[i]) continue;
			double d = (prize[i].pos.xy - (CRX + cx, CRY + cy)).Length();
			if (d < near) { near = d; best = i; }
		}
		held = null; heldTint = null; won = ""; slip = 0; Untag();
		if (best < 0 || near > 5.0 - rar[best] * 0.7) { Speak(true); return; }             // the dear ones want a truer drop
		held = prize[best]; heldTint = tint[best]; won = kind[best]; wonRar = rar[best];
		if (his || Random[rsqastoy](0, 99) < wonRar * 8) slip = int(HOME_Z) - 5;                       // and now and then the claw is what claws are
		String n = RarName(wonRar);
		low.Text(n, wonRar == 3 ? "Y" : "W", 0.24, -int(n.Length()) * 1.92, 36, 0, tag);
		prize.Delete(best); tint.Delete(best); kind.Delete(best); rar.Delete(best);
	}
	// it falls back in the bin
	void Lose()
	{
		double px = cx, py = cy;
		held.SetOrigin((CRX + px, CRY + py, Pile(px, py) - 1.3), true); if (heldTint) heldTint.SetOrigin((CRX + px + 0.15, CRY + py, Pile(px, py) - 1.3), true);
		prize.Push(held); tint.Push(heldTint); kind.Push(won); rar.Push(wonRar);
		held = null; heldTint = null; won = ""; slip = 0; Untag(); Say("rsqas/claw_slip"); Speak(true);
	}
	void Give(PlayerPawn mo)
	{
		if (won == "") return;
		String k = won; won = "";
		if (k == "life") { let b = Bank(); if (b) b.GetInt("givelife", "", 1, 0, mo); Say("rsqas/claw_win", mo); return; }
		if (k == "level") { let g = Levels(); if (g) g.GetInt("player.levels.add", "LUCKY CLAW", 1, 0, mo); Say("rsqas/claw_win", mo); return; }
		if (k.Left(7) == "legend:") { let l = Legends(); if (l) l.GetInt("give", k.Mid(7), 0, 0, mo); Say("rsqas/claw_win", mo); return; }
		class<Actor> c = k;
		if (!c) return;
		let g = Actor.Spawn(c, (CRX + 44, CRY, 10), ALLOW_REPLACE);           // out of the PRIZE door
		if (g) { g.vel = (2, 0, 2); g.A_StartSound("rsqas/claw_win", CHAN_AUTO); }
	}
}
