// RSQ_ArcadeSystems -- THE GADGET MACHINE (owner 2026-12-23 12:50: "Oh shit we should have a vending machine in the break room for our gadgets!!!! we can make little
// models of them or boxes labelled this or that for varying prices?"). It stands where the drinks machine stood, on the south wall, facing north. The model is
// tools/arcade/forge/gold.py's (vendor); every measure below is its too.
//
//   ON THE SHELVES  RSQ Gadgets' own tools, asked for by name (RSQGA_Service "list"), each its own floor model made small, standing on its coil. Its price is under
//                   it, red when he has not got it or his pockets are full (RSQGA_Service "room")
//   HE BUYS         a hand on the button under one, or laid on the glass before it: the coil turns, it goes over the edge and lies in the hatch
//   HE TAKES IT     out of the hatch with his hand: let go of, it is in his pockets. A hand that only stays on it has it too. What is left lying is his as he goes
//   A KNOCK         on the glass rattles everything in it, buys nothing, and turns the shelves to the other load (there are more gadgets than places)
// Without RSQ Score there is no gold: three a visit, as LUCKY CLAW has it. Without RSQ Gadgets its shelves are empty. Without a headset the use key is the hand.
class RSQAS_PropVendor : RSQAS_Prop {}
class RSQAS_PropVendorSign : RSQAS_Prop {}
class RSQAS_PropVendorGlass : RSQAS_Prop { Default { RenderStyle "Add"; Alpha 0.8; } }
class RSQAS_PropVendorKey : RSQAS_Prop {}
class RSQAS_PropCoil : RSQAS_Prop { Default { +INTERPOLATEANGLES } }

class RSQAS_Vended play              // one that was bought, on its way or lying there
{
	Actor mo;
	int slot, phase, age, by, stay;          // phase 0 pushed, 1 falling, 2 in the hatch, 3 in a hand (by)
	double fall, place;
}

class RSQAS_GadgetToy : RSQAS_Toy
{
	const VMX = 162.0; const VMY = -242.0;                     // its middle, on the floor; it looks north
	const HALFW = 24.0; const FRONT = 12.0; const TALLZ = 68.0;
	const WINX = 20.0; const WINZ0 = 24.5; const WINZ1 = 60.0;
	const HATZ = 9.6; const HATY = 7.0; const HATHALF = 13.0;
	const SLOTS = 12; const FREEBIES = 3;
	const HITGO = 1.0;                                         // a hand coming on the glass this fast in a tic is a knock
	const PUSHT = 42;                                          // tics the coil takes to turn once
	const LAID = 9;                                            // tics a hand lies on the glass before that is a choice
	// THE WARES (owner 2026-12-24 15:18: "increase the prices, they need to start at like 750 and go up to 2k"): two loads of twelve, top shelf, middle, bottom, each from his
	// left; "" is an empty place. A knock on the glass turns the shelves to the other load
	const LOADS = 2;
	static const String WARE[] = { "RSQGA_Mine", "RSQGA_MineArms", "RSQGA_MineTrip", "RSQGA_MineBall", "RSQGA_Decoy", "RSQGA_Shield", "RSQGA_Burner", "RSQGA_Teleporter", "", "RSQGA_Swarmers", "RSQGA_Car", "", "RSQGA_HeadMissile", "RSQGA_HeadFlame", "RSQGA_HeadShock", "", "RSQGA_SentryLight", "RSQGA_SentryGun", "RSQGA_SentryHeavy", "RSQGA_Scanner", "", "RSQGA_Emergency", "", "" };
	static const int COST[] = { 750, 900, 1000, 900, 1000, 1000, 1100, 1250, 0, 1250, 1500, 0, 1000, 1000, 1100, 0, 1250, 1400, 1750, 750, 0, 1800, 0, 0 };
	static const double SMALL[] = { 0.6, 0.5, 0.57, 0.68, 0.32, 0.27, 0.26, 0.19, 1, 0.65, 0.28, 1, 0.5, 0.27, 0.33, 0.24, 0.215, 0.21, 0.215, 0.33, 1, 0.48, 1, 1 };		// of its size on a floor: to 7.5 wide and 6.2 high
	static const double WAY[] = { 0, 0, 0, 0, 0, 30, 0, 0, 0, 0, 25, 0, 60, 38, 38, 60, 40, 25, 40, 90, 0, 90, 0, 0 };		// which side of it is to the front
	int side, turned;                                          // which load is on the shelves; when it last turned
	int No12(int i) { return side * SLOTS + i; }
	// what a gadget is worth, here and at the bar's register
	static int Price(String k) { for (int i = 0; i < RSQAS_GadgetToy.WARE.Size(); i++) if (RSQAS_GadgetToy.WARE[i] ~== k) return RSQAS_GadgetToy.COST[i]; return 1000; }
	Actor item[SLOTS], coil[SLOTS], key[SLOTS];
	int spin[SLOTS], back[SLOTS], keyIn[SLOTS];
	Array<RSQAS_Vended> sold;
	Array<Actor> tags;
	RSQAS_Page board;
	int paidIn, rattle, at[2], since[2], quiet;
	bool used[2], holds[2];
	String shown;

	static double SlotX(int i) { return 14.4 - (i % 4) * 9.6; }
	static double SlotZ(int i) { return i < 4 ? 48.5 : i < 8 ? 36.5 : 24.5; }
	static Service Of(String n) { return RSQAS_Toy.Svc(n); }
	bool Fits(int i, PlayerPawn mo) { let s = Of("RSQGA_Service"); return s && s.GetInt("room", WARE[i], 0, 0, mo) == 1; }

	override void Lay()
	{
		Put("RSQAS_PropVendor", (VMX, VMY, 0)); Put("RSQAS_PropVendorSign", (VMX, VMY, 0)); Put("RSQAS_PropVendorGlass", (VMX, VMY, 0));
		for (int i = -1; i <= 1; i += 2) Block(VMX + i * 12, VMY, 12, TALLZ);
		Write((VMX, VMY + FRONT, 0), 90); board = page;
		shown = ""; tags.Clear(); rattle = 0; stands1 = 0;
		at[0] = at[1] = -1; holds[0] = holds[1] = false;
		have.Clear(); side = 0; turned = 0;
		let s = Of("RSQGA_Service");
		if (s) { String l = s.GetString("list"); l.Split(have, ","); }
		for (int i = 0; i < SLOTS; i++)
		{
			spin[i] = back[i] = keyIn[i] = 0; item[i] = null;
			coil[i] = Put("RSQAS_PropCoil", (VMX + SlotX(i), VMY, SlotZ(i) + 1.6), 90);
			key[i] = Put("RSQAS_PropVendorKey", KeyAt(i));
			if (Has(i)) item[i] = Stock(No12(i), Rest(i));
		}
		// (a room out of a save: what lay in the hatch lies there again)
		for (int i = sold.Size() - 1; i >= 0; i--)
		{
			let v = sold[i];
			if (!v) { sold.Delete(i); continue; }
			v.phase = 2; v.stay = 0; v.mo = Stock(v.slot, Lies(v));
			if (!v.mo) sold.Delete(i);
		}
	}
	Array<String> have;                                        // what RSQ Gadgets has
	bool Has(int i) { String w = WARE[No12(i)]; return w != "" && have.Find(w) < have.Size(); }
	// a knock: these go back, the other load comes forward. What is on its way out of a coil is paid for and goes on
	void Turn()
	{
		if (have.Size() == 0 || level.maptime - turned < 25 && turned > 0) return;
		turned = level.maptime;
		side = (side + 1) % LOADS;
		for (int i = 0; i < SLOTS; i++)
		{
			if (item[i]) item[i].Destroy();
			back[i] = 0; item[i] = Has(i) ? Stock(No12(i), Rest(i) - (0, 6, 0)) : null;
			if (coil[i] && spin[i] == 0) coil[i].A_StartSound("rsqas/vend_turn", CHAN_BODY, 0, 0.25);
		}
		shown = "?";
	}
	override void Wipe() { Clean(); Super.Wipe(); }
	void Clean() { for (int i = 0; i < tags.Size(); i++) if (tags[i]) tags[i].Destroy(); tags.Clear(); }
	Vector3 KeyAt(int i) { return (VMX + SlotX(i) + 3.1, VMY + FRONT - 0.2 - (keyIn[i] > 0 ? 0.55 : 0), SlotZ(i) - 1.55); }
	Vector3 Rest(int i) { return (VMX + SlotX(i), VMY + 1.0, SlotZ(i) + 2.7); }
	Vector3 Lies(RSQAS_Vended v) { return (VMX + v.place, VMY + HATY, HATZ); }

	// one of them, as it would lie on a floor, small, and nothing anybody can pick up
	Actor Stock(int i, Vector3 where)
	{
		class<Actor> c = WARE[i];
		if (!c) return null;
		let g = Put(c, where, WAY[i]);
		if (!g) return null;
		g.bSpecial = false; g.bNoGravity = true; g.bSolid = false; g.vel = (0, 0, 0);
		g.bNoInteraction = true;                                // GOLD-1 (code read 2026-12-24): no hand of RSQ Distance Grab's takes it off the shelf or out of the hatch
		g.scale *= SMALL[i];
		return g;
	}

	// the prices, drawn again when what he can pay for changes
	void Prices(PlayerPawn mo)
	{
		let b = Of("RS_ScoreService");
		int g = b ? max(0, b.GetInt("gold", "", 0, 0, mo)) : -1;
		String now = "";
		bool can[SLOTS];
		for (int i = 0; i < SLOTS; i++)
		{
			can[i] = (item[i] || back[i] > 0) && (g < 0 || g >= COST[No12(i)]) && Fits(No12(i), mo);
			now = now .. (!item[i] && !back[i] ? "-" : can[i] ? "1" : "0");
		}
		if (g < 0) now = "";
		now = now .. side;
		if (now == shown) return;
		shown = now;
		Clean();
		// (on the door beside the hatch, to his right)
		board.Text("KNOCK", "Y", 0.08, 14.9, 15.8, 0.12, tags); board.Text("FOR", "Y", 0.08, 14.9, 13.9, 0.12, tags); board.Text("MORE", "Y", 0.08, 14.9, 12.0, 0.12, tags);
		if (g < 0) return;
		for (int i = 0; i < SLOTS; i++)
		{
			if (now.Mid(i, 1) == "-") continue;
			String s = String.Format("%d", COST[No12(i)]);
			// (his right is west; four figures are drawn smaller, clear of the button on their left)
			bool wide = s.Length() > 3;
			board.Text(s, can[i] ? "Y" : "R", wide ? 0.092 : 0.115, wide ? -SlotX(i) - 1.55 : -SlotX(i) - int(s.Length()) * 0.92 + 1.0, SlotZ(i) - 0.65, 0.12, tags);
		}
	}

	void No() { if (quiet <= 0) { Say("rsqas/vend_no"); quiet = 12; } }
	void Buy(int i, PlayerPawn mo)
	{
		keyIn[i] = 6; Say("rsqas/vend_key", key[i]);
		if (!item[i] || spin[i] > 0 || sold.Size() >= 6 || !Fits(No12(i), mo)) { No(); return; }
		let b = Of("RS_ScoreService");
		if (b ? b.GetInt("gold.spend", "gadgets", COST[No12(i)], 0, mo) < 0 : paidIn >= FREEBIES) { No(); return; }
		if (b) Say("rsqas/coin_drop", key[i]); else paidIn++;
		let v = new("RSQAS_Vended");
		v.mo = item[i]; v.slot = No12(i); v.place = clamp(SlotX(i) * 0.55 + frandom[rsqastoy](-1.5, 1.5), -9.0, 9.0);
		sold.Push(v);
		item[i] = null; spin[i] = PUSHT; back[i] = PUSHT + 24;
		shown = "?";
		if (coil[i]) coil[i].A_StartSound("rsqas/vend_turn", CHAN_BODY, CHANF_LOOPING, 0.6);
	}
	bool Hand(RSQAS_Vended v, PlayerPawn mo)                  // into his pockets
	{
		let s = Of("RSQGA_Service");
		if (!s || s.GetInt("give", WARE[v.slot], 1, 0, mo) < 1) return false;
		mo.A_StartSound("rsqas/vend_got", CHAN_AUTO);
		if (v.mo) v.mo.Destroy();
		shown = "?";
		return true;
	}
	// GOLD-3 (code read 2026-12-24): his gold, exactly what he paid. RSQ Score adds Rank's part to all gold that comes in, so what is over goes back (as arena.zs Give)
	void PayBack(RSQAS_Vended v, PlayerPawn mo)
	{
		let b = Of("RS_ScoreService");
		if (!b) return;
		int n = COST[v.slot], had = b.GetInt("gold", "", 0, 0, mo), now = b.GetInt("gold.add", "gadgets", n, 0, mo);
		if (had >= 0 && now > had + n) b.GetInt("gold.spend", "gadgets", now - had - n, 0, mo);
	}
	// the room is being left: what lies in the hatch is his, and what his pockets will not hold is paid back
	static void Leaving()
	{
		let r = RSQAS_Toys(EventHandler.Find("RSQAS_Toys"));
		let mo = players[consoleplayer].mo;
		if (!r || !mo || multiplayer) return;
		for (int k = 0; k < r.toys.Size(); k++)
		{
			let t = RSQAS_GadgetToy(r.toys[k]);
			if (!t) continue;
			for (int i = 0; i < t.sold.Size(); i++)
			{
				if (!t.sold[i] || t.Hand(t.sold[i], mo)) continue;
				t.PayBack(t.sold[i], mo);
			}
			t.sold.Clear();
		}
	}

	// which one a hand is at: 0 to 11 its button, 100 and over the glass before it, 200 the glass between them, -1 none
	int Spot(RSQAS_ToyHands h, int i)
	{
		if (!h.good[i]) return -1;
		int best = -1; double nigh = h.vr ? 2.7 : 2.2;
		for (int k = 0; k < SLOTS; k++) { double d = h.Off(i, KeyAt(k)); if (d < nigh) { nigh = d; best = k; } }
		if (best >= 0) return best;
		double x, z;
		if (h.vr)
		{
			Vector3 p = h.palm[i] - (VMX, VMY, 0);
			if (p.y < FRONT - 3.5 || p.y > FRONT + 2.6) return -1;
			x = p.x; z = p.z;
		}
		else                                                    // no headset: where his look meets the glass
		{
			Vector3 e = (h.mo.pos.xy, h.mo.player.viewz) - (VMX, VMY + FRONT, 0);
			if (e.y < 1 || h.way[i].y > -0.05) return -1;
			double far = e.y / -h.way[i].y;
			if (far > 72) return -1;
			x = e.x + h.way[i].x * far; z = e.z + h.way[i].z * far;
		}
		if (abs(x) > WINX || z < WINZ0 - 3 || z > WINZ1) return -1;
		for (int k = 0; k < SLOTS; k++) if (abs(x - SlotX(k)) < 4.4 && z > SlotZ(k) + 0.4 && z < SlotZ(k) + 8.6) return 100 + k;
		return 200;
	}

	int stands1;                                                // for how long nothing in it has moved
	override void Step(RSQAS_ToyHands h)
	{
		let mo = h.mo;
		// nothing in it moves and he is not at it: its prices are looked at, and no more
		if (stands1 > 35 && shown != "?" && rattle <= 0 && quiet <= 0 && !sold.Size() && (mo.pos.xy - (VMX, VMY)).Length() > 200)
		{
			if (level.maptime % 9 == 4) Prices(mo);
			return;
		}
		stands1 = rattle > 0 || sold.Size() ? 0 : stands1 + 1;
		if (quiet > 0) quiet--;
		if (rattle > 0) rattle--;
		if (level.maptime % 9 == 4 || shown == "?") Prices(mo);
		for (int i = 0; i < SLOTS; i++)
		{
			if (keyIn[i] > 0 || spin[i] > 0 || back[i] > 0) stands1 = 0;
			if (keyIn[i] > 0) keyIn[i]--;
			if (key[i]) key[i].SetOrigin(KeyAt(i), true);
			double shake = rattle * 0.03 * sin(level.maptime * 140.0 + i * 77);
			if (spin[i] > 0 && --spin[i] == 0 && coil[i]) { coil[i].roll = 0; coil[i].A_StopSound(CHAN_BODY); }
			if (coil[i]) coil[i].roll = spin[i] > 0 ? (PUSHT - spin[i]) * 360.0 / PUSHT : shake * 9;
			if (back[i] > 0 && --back[i] == 0) { item[i] = Has(i) ? Stock(No12(i), Rest(i) - (0, 6, 0)) : null; shown = "?"; }
			if (item[i])                                         // the next one comes forward to the edge
			{
				Vector3 to = Rest(i);
				double y = min(to.y, item[i].pos.y + 0.35);
				if (y < to.y) stands1 = 0;
				if (rattle > 0 || y < to.y || item[i].pos != to) item[i].SetOrigin((to.x + shake, y, to.z), true);
				if (rattle >= 0) item[i].angle = WAY[No12(i)] + shake * 14;
			}
		}
		for (int k = sold.Size() - 1; k >= 0; k--) 
		{
			let v = sold[k];
			if (v && !v.mo) { v.phase = 2; v.stay = 0; v.mo = Stock(v.slot, Lies(v)); }          // (something swept it away: it is paid for)
			if (!v || !v.mo || Goes(v, h)) sold.Delete(k);
		}

		if ((mo.pos.xy - (VMX, VMY)).Length() > 90) { at[0] = at[1] = -1; return; }
		for (int i = 0; i < 2; i++)
		{
			if (holds[i]) continue;                              // (it has something out of the hatch)
			int n = Spot(h, i);
			if (!h.vr)
			{
				if (!h.press[i] || n < 0) continue;
				if (n == 200) Knock(0.6); else Buy(n % 100, mo);
				return;
			}
			if (n >= 0) h.Hold(i, "open");                      // (his gun is out of the way of the finger)
			if (n < 0) { at[i] = -1; used[i] = false; continue; }
			bool fresh = at[i] < 0;
			if (n != at[i]) { since[i] = level.maptime; if (!fresh && n < 100) used[i] = false; }
			at[i] = n;
			if (fresh)
			{
				used[i] = false;
				double go = h.going[i].Length();
				if (n >= 100 && go > HITGO) { Knock(clamp(go * 0.4, 0.4, 1.0)); used[i] = true; }
			}
			if (used[i] || n == 200) continue;
			if (n < 100 || level.maptime - since[i] >= LAID) { used[i] = true; Buy(n % 100, mo); }
		}
	}
	void Knock(double much)
	{
		rattle = int(10 + much * 16);
		if (all.Size() && all[0]) all[0].A_StartSound("rsqas/vend_knock", CHAN_AUTO, 0, much);
		Turn();
	}

	// one on its way. True: it is his, and gone from here
	bool Goes(RSQAS_Vended v, RSQAS_ToyHands h)
	{
		v.age++;
		Vector3 p = v.mo.pos;
		if (v.phase == 0)                                        // the coil turns and walks it to the edge
		{
			double k = min(1.0, v.age / double(PUSHT));
			v.mo.SetOrigin((p.x, VMY + 1.0 + 7.2 * k, p.z), true);
			if (v.age >= PUSHT) { v.phase = 1; v.fall = 0; }
			return false;
		}
		if (v.phase == 1)
		{
			v.fall = min(v.fall + 0.55, 6.0);
			double z = p.z - v.fall, x = p.x + (VMX + v.place - p.x) * 0.12;
			v.mo.angle += 5;
			if (z <= HATZ) { z = HATZ; v.phase = 2; v.stay = 0; v.mo.A_StartSound("rsqas/vend_drop", CHAN_AUTO); }
			v.mo.SetOrigin((x, VMY + HATY, z), true);
			return false;
		}
		if (v.phase == 3)                                        // it goes with the hand; let go of, it is in his pockets
		{
			int i = v.by;
			if (h.good[i]) v.mo.SetOrigin(h.palm[i] - (0, 0, 2), true);
			v.mo.angle = h.ang[i];
			if (h.good[i] && h.grip[i]) { h.Want(i); h.Hold(i, "grip"); return false; }
			holds[i] = false;
			if (Hand(v, h.mo)) return true;
			v.phase = 2; v.stay = 0; No();                        // (no room for it any more: back where it lay)
			return false;
		}
		v.mo.SetOrigin(p + (Lies(v) - p) * 0.4, true);
		bool on = false;
		for (int i = 0; i < 2; i++)
		{
			if (!h.good[i] || holds[i] || h.Off(i, v.mo.pos + (0, 0, 2.5)) > (h.vr ? 6.5 : 5.0)) continue;
			on = true;
			if (h.vr) h.Want(i);
			if (!h.press[i]) continue;
			if (!h.vr) { if (Hand(v, h.mo)) return true; No(); return false; }
			v.phase = 3; v.by = i; holds[i] = true;
			return false;
		}
		v.stay = on && h.vr ? v.stay + 1 : 0;
		if (v.stay < 30) return false;
		v.stay = 0;
		if (Hand(v, h.mo)) return true;
		No();
		return false;
	}
}
