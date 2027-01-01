// RSQ_ArcadeSystems -- THE PARTS BENCH (owner 2026-12-29: "lets get parts into the engine / the arcade engine break room, even if right now it's just a button we press to
// have one drop in front of us"). South wall, where the gun bench stood, between the gadget machine and the gun kiosk's corner. The first of it: no price, no luck, no colors.
//
//   THE BUTTON      a push, and a part drops in over the bench and hangs there, turning. Another push puts that one away and brings the next
//   THE BOARD       its name; what it does to a gun; and which gun it is for, when it is for one
//   HE TAKES IT     with his hand, gripping. Without a headset: use on it. It is in his bag then, and goes on a gun as every part does (by hand, or the set's own page)
//
// ANY SET FORGE 2 MADE: each pack with parts has a service whose name ends in ForgePartsService and which tells of a part by its class, "about":
//     place=1;size=2;look=XXY0;tag=Red Dot;spread=0.8;only=,xxxx_Pistol,;...        (forge2/mounts.py says what may be in it)
// So the parts are found by asking after every item there is, once a visit; nothing here names a pack. What comes first: a part for a gun in his hands that he has not
// got, then one for a gun he carries, then any for those, then whatever there is.
class RSQAS_PartsToy : RSQAS_Toy
{
	const BNX = 330.0; const BNY = -240.0;
	const BUTY = 7.0; const TOPZ = 25.0;		// the button's middle on the bench's top
	const HANGZ = 40.0; const DROPZ = 66.0;
	Array<String> kinds, abouts;
	Array<int> last;							// the ones that came last, so that a few pushes bring a few different ones
	bool asked;
	Actor button;
	Inventory part;
	int partIs, spin, down;
	double fall;

	override void Lay()
	{
		part = null; partIs = -1; spin = 0; down = 0;
		button = null;
		if (RSQAS_Toys.SIDE_ROOMS) return;			// (the gun bench stands here then)
		Put("RSQAS_PropBench", (BNX, BNY, 0));
		button = Put("RSQAS_PropButton", (BNX, BNY + BUTY, TOPZ));
		for (int i = -1; i <= 1; i++) Block(BNX + i * 30, BNY + 1, 14, 26);
		Write((BNX, BNY - 9.4, 0), 90);
		Line("PARTS", "Y", 0.42, 62);
		Line("PUSH", "W", 0.2, 54);
	}

	void Line(String s, String fnt, double most, double z)
	{
		if (s == "") return;
		double sc = min(most, 80.0 / (16.0 * max(1, int(s.Length()))));
		page.Text(s, fnt, sc, -int(s.Length()) * 8 * sc, z, 1, sign);
	}

	// ---- WHAT THERE IS
	static String About(Name n)
	{
		let it = ServiceIterator.Find("ForgePartsService");
		Service s;
		while (s = it.Next()) { String a = s.GetString("about", "", 0, 0, null, n); if (a != "") return a; }
		return "";
	}
	static String Get(String about, String key)
	{
		Array<String> all;
		about.Split(all, ";");
		key = key .. "=";
		for (int i = 0; i < all.Size(); i++) if (all[i].IndexOf(key) == 0) return all[i].Mid(key.Length());
		return "";
	}
	void Ask()
	{
		if (asked) return;
		asked = true;
		let any = ServiceIterator.Find("ForgePartsService");
		if (any.Next()) for (int i = 0; i < AllActorClasses.Size(); i++)
		{
			let c = (class<Inventory>)(AllActorClasses[i]);
			if (!c || c is "Weapon" || c is "Ammo") continue;
			Name n = c.GetClassName();
			String a = About(n);
			if (a == "" || !GetDefaultByType(c).SpawnState) continue;
			// (silencers too: owner 2026-12-31, "let the bench do that". They were left out from 2026-12-29 on. A silenced shot is heard at some 24 m since, in the sets' own kit)
			kinds.Push(n); abouts.Push(a);
		}
		Console.Printf("RSQAS parts: %d parts are loaded", kinds.Size());
	}

	// "only=,vdvr_Pistol,vdvr_Chaingun,": the guns it goes on. Without it: any that has the place
	static bool Fits(String about, Weapon w)
	{
		if (!w) return false;
		String only = Get(about, "only"); only = only.MakeLower();
		if (only == "") return true;
		String n = w.GetClassName(); n = n.MakeLower();
		return only.IndexOf("," .. n .. ",") >= 0;
	}
	int Pick(PlayerPawn mo)
	{
		let one = mo.player.ReadyWeapon, two = mo.player.OffhandWeapon;
		Array<int> best;
		int rank = -1;
		for (int i = 0; i < kinds.Size(); i++)
		{
			if (last.Find(i) != last.Size()) continue;
			class<Inventory> c = kinds[i];
			let has = c ? mo.FindInventory(c) : null;
			if (!c || (has && has.Amount >= has.MaxAmount)) continue;
			int r = 0;
			if (Fits(abouts[i], one) || Fits(abouts[i], two)) r = has ? 1 : 3;
			else for (let v = mo.Inv; v && !r; v = v.Inv) if (Fits(abouts[i], Weapon(v))) r = has ? 1 : 2;
			if (r < rank) continue;
			if (r > rank) { rank = r; best.Clear(); }
			best.Push(i);
		}
		return best.Size() ? best[Random[rsqastoy](0, best.Size() - 1)] : -1;
	}

	static bool Counted()
	{
		let it = ServiceIterator.Find("PartStatsService"); Service s;
		while (s = it.Next()) if (s.GetInt("on") == 1) return true;
		return false;
	}
	// ---- WHAT IT DOES, in a player's words; at most `most` of them
	static void Does(String about, Array<String> into, int most)
	{
		static const String KEY[] = { "hurt", "spread", "kick" };
		static const String SAYS[] = { "DAMAGE", "SPREAD", "RECOIL" };
		// WHAT A PART DOES TO A GUN'S NUMBERS IS SWITCHED OFF in the sets until ArcadeEngine is there (owner, 2027-01-01: "keep all parts but just switch off the stat thing until arcade engine is brought up to speed"): the bench does not
		// promise it. The sets count them, and the bench says them, when a service named ...PartStatsService answers "on" with 1 (RS_Forge2, kit/parts.zs, PartsCount). The bench is not that service
		bool counted = Counted();
		for (int i = 0; counted && i < 3; i++)
		{
			String v = Get(about, KEY[i]);
			if (v == "") continue;
			int by = int(round((v.ToDouble() - 1) * 100));
			if (by) into.Push(String.Format("%+d%% %s", by, SAYS[i]));
		}
		int more = Get(about, "more").ToInt(), tics = Get(about, "tics").ToInt(), stab = Get(about, "blade").ToInt();
		if (counted && more) into.Push(String.Format("%+d ROUNDS", more));
		if (counted && tics) into.Push(tics < 0 ? "FIRE RATE UP" : "FIRE RATE DOWN");
		if (stab) into.Push(String.Format("%d MELEE DMG", stab));
		if (Get(about, "fires") != "") into.Push("UNDERBARREL LAUNCHER");
		if (Get(about, "scope") != "") into.Push("SCOPE");
		else if (Get(about, "sight") != "") into.Push("SIGHT");
		if (counted && Get(about, "quiet").ToDouble() > 0) into.Push("SILENCED");
		if (Get(about, "light").ToDouble() > 0) into.Push("MOUNTED LIGHT");
		if (Get(about, "laser").ToDouble() > 0) into.Push("LASERSIGHT");
		while (into.Size() > most) into.Pop();
	}
	static String GunsFor(String about, PlayerPawn mo)
	{
		String only = Get(about, "only");
		if (only == "") return "FITS ANY GUN";
		for (let v = mo.Inv; v; v = v.Inv) { let w = Weapon(v); if (w && Fits(about, w)) return "ONLY FOR " .. w.GetTag(); }
		Array<String> g;
		only.Split(g, ",", TOK_SKIPEMPTY);
		class<Weapon> c = g.Size() ? g[0] : "";
		return c ? "ONLY FOR " .. GetDefaultByType(c).GetTag() : "";
	}
	void Tell(PlayerPawn mo)
	{
		Rub();
		String a = abouts[partIs], nm = Get(a, "tag");
		Line(nm != "" ? nm : kinds[partIs], "Y", 0.42, 63);
		Array<String> d;
		Does(a, d, 4);
		if (d.Size() == 0) d.Push("COSMETIC ONLY");
		for (int i = 0; i < d.Size(); i += 2) Line(i + 1 < d.Size() ? d[i] .. "   " .. d[i + 1] : d[i], "W", 0.2, 56.5 - i * 2.4);
		Line(GunsFor(a, mo), "G", 0.18, 46.5);
	}

	// ---- IN AND OUT
	void Away() { if (part && !part.owner) part.Destroy(); part = null; partIs = -1; }

	void Bring(PlayerPawn mo)
	{
		Away();
		Ask();
		int k = kinds.Size() ? Pick(mo) : -1;
		if (k < 0 && last.Size()) { last.Clear(); k = Pick(mo); }
		if (k < 0)
		{
			Rub();
			Line(kinds.Size() ? "ALL PARTS FOUND" : "NO PARTS!", "R", 0.36, 62);
			if (!kinds.Size()) Line("LOAD WEAPONSET MADE BY FORGE2", "W", 0.2, 54);
			Say("rsqas/switch_no", button);
			return;
		}
		class<Inventory> c = kinds[k];
		part = Inventory(Actor.Spawn(c, (BNX, BNY + 3, DROPZ), NO_REPLACE));
		if (!part) return;
		part.bSpecial = false; part.bNoGravity = true; part.bNoInteraction = true; part.bDropped = false; part.vel = (0, 0, 0);
		partIs = k; fall = 0; spin = 0;
		last.Push(k);
		if (last.Size() > min(5, kinds.Size() / 2)) last.Delete(0);
		Tell(mo);
		Say("rsqas/switch_throw", button);
		Console.Printf("RSQAS parts: %s", kinds[k]);
	}

	void Take(PlayerPawn mo)
	{
		let it = part;
		part = null;							// (his from here on: Wipe is not to take it out of his bag)
		it.bNoInteraction = false; it.bNoGravity = false; it.bSpecial = true;
		it.Touch(mo);							// as if he had walked over it: its own sound and words
		if (it && !it.owner && !it.bDestroyed && it.bSpecial)
		{
			it.bSpecial = false; it.bNoGravity = true; it.bNoInteraction = true;
			part = it;
			Say("rsqas/switch_no", button);
			return;
		}
		partIs = -1;
		Rub();
		Line("PARTS", "Y", 0.42, 62);
		Line("PART AND PARCEL.", "W", 0.2, 54);
	}

	override void Step(RSQAS_ToyHands h)
	{
		if (!button) return;
		let mo = h.mo;
		if (down > 0 && --down == 0 && button) button.SetOrigin((BNX, BNY + BUTY, TOPZ), true);
		if (part)
		{
			spin++;
			double z = part.pos.z;
			if (z > HANGZ && spin < 60)			// it falls, and bounces once
			{
				fall -= 0.45; z += fall;
				if (z <= HANGZ) { z = HANGZ + 0.01; fall = fall < -1.5 ? -fall * 0.35 : 0; if (fall == 0) spin = 60; }
			}
			else z = HANGZ + sin(spin * 3.0);
			part.vel = (0, 0, 0);
			part.SetOrigin((BNX, BNY + 3, z), true);
			part.angle += 2;
		}
		if (shut || taken || (mo.pos.xy - (BNX, BNY + 30)).Length() > 90) return;
		for (int i = 0; i < 2; i++)
		{
			if (part && spin > 20 && h.Off(i, part.pos + (0, 0, 2)) < 9)
			{
				h.Want(i);
				if (h.press[i]) { Take(mo); return; }
				continue;						// (a hand that reaches for it does not push the button under it)
			}
			if (down == 0 && h.Touched(i, (BNX, BNY + BUTY, TOPZ + 2), 5, 13))
			{
				down = 10;
				if (button) button.SetOrigin((BNX, BNY + BUTY, TOPZ - 0.9), true);
				Bring(mo);
				return;
			}
		}
	}
	override void Wipe() { Away(); Super.Wipe(); }
}
