// THIS MOD'S SETTINGS WHILE RS ENGINE'S OWN BODY IS THE ONE WORN (handler.zs EngineBody). That body has settings of its own, under names of its own (vr_avatar...), and other
// mods know ours. So:
//   - what a player had set here, and what a mod sets here later (an outfit, a skin: SKINS_FROM_ANOTHER_MOD.md), goes over to the engine's setting ONCE, when it changes. What
//     the player then picks on the RS Avatar page is his, and is not written over again.
//   - put back to its first value here, the engine's setting gets back what it had, unless the player has picked something else there in the meantime.
//   - rsqav_body (which marine; sets of weapons read it) says the marine nearest the body worn. What he had chosen is given back when that body is off, or on QuestZDoom 17.3.
//   - the pages of the menu show the way to the RS Avatar page, and no row that does nothing there.
//
// WHAT WAS CHANGED IS WRITTEN DOWN in rsqav_carry (CVARINFO, nosave: this machine's own, kept between sessions), so that nothing is lost when the game is closed in the middle:
// "key:ours:his:lent" with a space between; `his` is what was there before us, `lent` what we wrote. ? is nothing. Without that setting nothing is carried at all.
//
// All of it is this machine's player's own settings, written by their one object (CVar.FindCVar): the engine itself tells the other machines.
class RSQAV_CarryOver : EventHandler
{
	const EVERY = 5;               // tics between two looks
	const OFF_FOR = 35;            // tics without the engine's body before the marine is given back (a new level's body comes a moment late)

	// on and off here, on and off there. All of ours start on. (Not here: Arms, Hands, Legs and Torso, which that body has not; Shoulder Tuck, Elbows Out and Hands Touch, which its own solver decides)
	static const Name OURS[] = { 'rsqav_damage', 'rsqav_hurt', 'rsqav_armor', 'rsqav_shine', 'rsqav_fingers', 'rsqav_quickdraw', 'rsqav_signs', 'rsqav_nod', 'rsqav_listen', 'rsqav_far',
		'rsqav_wound', 'rsqav_wipe', 'rsqav_alive', 'rsqav_kick', 'rsqav_zerk', 'rsqav_sweep', 'rsqav_dying', 'rsqav_elements', 'rsqav_gold' };
	static const Name THEIRS[] = { 'vr_avatar_wounds', 'vr_avatar_breathe', 'vr_avatar_armour_colour', 'vr_avatar_shine', 'vr_life_fingers', 'vr_life_quickdraw', 'vr_life_signs', 'vr_life_nod', 'vr_life_listen', 'vr_life_far',
		'vr_life_wound', 'vr_life_wipe', 'vr_life_alive', 'vr_life_kick', 'vr_look_zerk', 'vr_look_sweep', 'vr_look_dying', 'vr_look_elements', 'vr_look_gold' };

	private transient bool ready;
	private transient Array<String> keys, was, his, lent;
	private transient int offTics, lastLook;
	private transient String onBody;       // the class of the body the outfit was last tried on

	private void ReadRows(CVar store)
	{
		if (ready) return;
		ready = true;
		Array<String> rows;
		store.GetString().Split(rows, " ", TOK_SKIPEMPTY);
		for (int i = 0; i < rows.Size(); i++)
		{
			Array<String> t;
			rows[i].Split(t, ":", TOK_KEEPEMPTY);
			if (t.Size() == 4) { keys.Push(t[0]); was.Push(t[1]); his.Push(t[2]); lent.Push(t[3]); }
		}
	}
	private void WriteRows(CVar store)
	{
		String s = "";
		for (int i = 0; i < keys.Size(); i++) s = s .. (i ? " " : "") .. keys[i] .. ":" .. was[i] .. ":" .. his[i] .. ":" .. lent[i];
		if (!(store.GetString() == s)) store.SetString(s);
	}
	private int Row(String k)
	{
		for (int i = 0; i < keys.Size(); i++) if (keys[i] ~== k) return i;
		return -1;
	}
	private void DropRow(int i) { keys.Delete(i); was.Delete(i); his.Delete(i); lent.Delete(i); }

	// `now` is what our setting says, `first` what it says when nobody has touched it, `there` what that is called on the other side ("" it has no such thing)
	private void Carry(String k, String now, String first, String there, CVar e, bool again = false)
	{
		if (!e) return;
		int i = Row(k);
		if (now == (i >= 0 ? was[i] : first) && !(again && i >= 0)) return;
		String cur = e.GetString();
		if (now == first)
		{
			if (i < 0) return;
			if (his[i] != "?" && cur == lent[i]) e.SetString(his[i]);
			DropRow(i);
			return;
		}
		if (i < 0) { i = keys.Size(); keys.Push(k); was.Push(now); his.Push("?"); lent.Push("?"); }
		was[i] = now;
		if (there == "") return;                                             // (what he wears there stays on)
		if (his[i] == "?" || cur != lent[i]) his[i] = cur != "" ? cur : k == "outfit" ? "own" : "none";
		if (cur != there) e.SetString(there);
		lent[i] = there;
	}

	static String OutfitName(int n)
	{
		static const String LIVING[] = { "fire", "lightning", "acid", "berserk", "glitch", "gold" };
		if (n >= RSQAV_Fit.PAINTED) return n < RSQAV_Fit.COUNT ? LIVING[n - RSQAV_Fit.PAINTED] : "";
		return n > 0 ? RSQAV_Fit.Stem(n) : "";
	}

	private void Outfit(PlayerPawn mo, Actor body)
	{
		let cf = CVar.FindCVar('rsqav_outfit'), cs = CVar.FindCVar('rsqav_skin'), e = CVar.FindCVar(/*keep*/'vr_avatar_outfit');
		if (!cf || !e) return;
		int n = cf.GetInt(), i = Row("outfit");
		String skin = cs ? cs.GetString() : "";
		if (skin.IndexOf(" ") >= 0 || skin.IndexOf(":") >= 0 || skin.IndexOf("/") >= 0) skin = "";      // (no file has such a name)
		if (i >= 0)
		{
			// a mod's skin comes off when an outfit is chosen, here (as in handler.zs Look) or on the RS Avatar page
			int cut = was[i].IndexOf("/");
			bool picked = lent[i] != "?" && lent[i] != "!" && e.GetString() != lent[i];
			if (skin != "" && (picked || (was[i].Left(cut).ToInt() != n && was[i].Mid(cut + 1) == skin))) { cs.SetString(""); skin = ""; }
			if (picked)
			{
				if (n == 0 && skin == "") { DropRow(i); return; }
				was[i] = String.Format("%d/%s", n, skin); his[i] = "?"; lent[i] = "!";        // his own choice now: nothing to give back
				return;
			}
		}
		String now = String.Format("%d/%s", n, skin), cls = body.GetClassName();
		bool again = i >= 0 && lent[i] == "?" && cls != onBody;                             // this body may have what the last one had not
		if (now == (i >= 0 ? was[i] : "0/") && !again) return;
		onBody = cls;
		String want = skin != "" ? skin : OutfitName(n);
		want = want.MakeLower();
		let sv = RSQTR_Lookup.Find(/*keep*/"RSA_BodyCopyService").Next();
		if (want != "" && sv && !sv.GetInt("outfit", want, 0, 0, mo)) want = "";
		Carry("outfit", now, "0/", want, e, again);
	}

	// the marine nearest the body worn: 0 in the Slayer's armour and gauntlets, 1 anyone else, in gloves
	static int Marine(Actor body)
	{
		String n = body.GetClassName();
		n = n.MakeLower();
		return n.IndexOf("slayer") >= 0 || n.IndexOf("praetor") >= 0 ? 0 : 1;
	}
	private void LendMarine(int want)
	{
		let c = CVar.FindCVar('rsqav_body');
		if (!c) return;
		int i = Row("marine"), cur = c.GetInt();
		if (i < 0)
		{
			if (cur == want) return;
			i = keys.Size(); keys.Push("marine"); was.Push("?"); his.Push(String.Format("%d", cur)); lent.Push("?");
		}
		else if (cur != lent[i].ToInt()) his[i] = String.Format("%d", cur);      // chosen since: that is what he gets back
		lent[i] = String.Format("%d", want);
		if (cur != want) c.SetInt(want);
	}
	private void GiveMarine()
	{
		int i = Row("marine");
		if (i < 0) return;
		let c = CVar.FindCVar('rsqav_body');
		if (c && c.GetInt() == lent[i].ToInt()) c.SetInt(his[i].ToInt());
		DropRow(i);
	}

	override void WorldTick()
	{
		if (level.maptime > 5 && level.maptime - lastLook < EVERY && level.maptime >= lastLook) return;
		int gone = clamp(level.maptime - lastLook, 1, EVERY);
		lastLook = level.maptime;
		let mo = players[consoleplayer].mo;
		let av = RSQAV_Handler(RSQTR_CvKeep.Handler("RSQAV_Handler"));
		let store = CVar.FindCVar('rsqav_carry');
		if (!mo || !av || !store) return;
		bool worn = av.EngineBody(mo);
		if (av.ebAsked == 0) return;
		ReadRows(store);
		if (av.ebAsked != 2) GiveMarine();                                    // QuestZDoom 17.3, or no body of the engine's here: ours is worn, by our settings
		else
		{
			let on = RSQTR_CvKeep.Find('rsqav_enable');
			if (on) Carry("enable", on.GetBool() ? "true" : "false", "true", "none", CVar.FindCVar(/*keep*/'vr_avatar'));      // no body: none of either
			for (int k = 0; k < OURS.Size(); k++)
			{
				let c = RSQTR_CvKeep.Find(OURS[k]);
				if (!c) continue;
				bool v = c.GetBool();
				if (v && Row(OURS[k]) < 0) continue;
				Carry(OURS[k], v ? "true" : "false", "true", "false", CVar.FindCVar(THEIRS[k]));
			}
			if (worn)
			{
				offTics = 0;
				Outfit(mo, av.ebMine);
				LendMarine(Marine(av.ebMine));
			}
			else if ((offTics += gone) > OFF_FOR) GiveMarine();
		}
		WriteRows(store);
	}

	// for the menu, which may be open with no game running: will the engine's body be the one worn?
	static clearscope bool EngineWears()
	{
		String n = /*keep*/"RSA_AvatarBase";
		class<Actor> base = n;
		let c = CVar.FindCVar(/*keep*/'vr_avatar');
		if (!base || !c || c.GetString() == "" || c.GetString() ~== "none") return false;
		for (int i = 0; i < AllActorClasses.Size(); i++)
			if (AllActorClasses[i] is base && AllActorClasses[i] != base) return true;
		return false;
	}
}

// the rows of each page as MENUDEF has them, kept while the page is shown with fewer
class RSQAV_MenuKeep : Service
{
	Array<OptionMenuItem> front, test;
}

class RSQAV_BodyMenu : RSQTR_TipMenu
{
	// rows for a body of ours: nothing happens when RS Engine's is worn
	static bool Idle(Name a)
	{
		static const Name ROWS[] = { 'rsqav_enable', 'rsqav_body', 'rsqav_outfit', 'rsqav_damage', 'rsqav_signs', 'rsqav_kick', 'rsqav_gear', 'rsqav_fingers', 'rsqav_touch', 'rsqav_quickdraw',
			'rsqav_tuck', 'rsqav_elbows', 'rsqav_alive', 'rsqav_nod', 'rsqav_listen', 'rsqav_far', 'rsqav_wound', 'rsqav_wipe', 'rsqav_zerk', 'rsqav_sweep', 'rsqav_dying', 'rsqav_elements',
			'rsqav_gold', 'rsqav_shine', 'rsqav_armor', 'rsqav_torso', 'rsqav_arms', 'rsqav_hands', 'rsqav_legs', 'rsqav_hurt', 'rsqav_lit', 'rsqtr_vest_low' };
		for (int i = 0; i < ROWS.Size(); i++) if (ROWS[i] == a) return true;
		return false;
	}
	static bool Text(OptionMenuItem it) { return it is "OptionMenuItemStaticText"; }
	static bool Blank(OptionMenuItem it) { return Text(it) && (it.mLabel == " " || it.mLabel == ""); }

	private void Fill(OptionMenuDescriptor desc, Array<OptionMenuItem> full)
	{
		Name link = /*keep*/'RSAV_Options';
		Name top = 'None';
		if (desc.mItems.Size() > 0) top = desc.mItems[0].GetAction();
		bool ours = top == link;        // it was left without its rows
		bool engine = RSQAV_CarryOver.EngineWears() && MenuDescriptor.GetDescriptor(link) != null;
		if (!ours) { if (!engine) return; full.Copy(desc.mItems); }
		else if (engine || full.Size() == 0) return;
		desc.mItems.Clear();
		desc.mSelectedItem = -1;
		desc.mScrollPos = 0;
		if (!engine) { desc.mItems.Copy(full); return; }

		desc.mItems.Push(new("OptionMenuItemSubmenu").Init("RS Avatar", link));
		desc.mItems.Push(new("OptionMenuItemStaticText").Init(" "));
		int n = full.Size();
		for (int i = 0; i < n; i++)
		{
			let it = full[i];
			Name a = it.GetAction();
			if (Idle(a)) continue;
			if (Blank(it) && Blank(desc.mItems[desc.mItems.Size() - 1])) continue;
			if (Text(it) && !Blank(it) && i + 1 < n && !Text(full[i + 1]))
			{
				// a heading whose rows are all gone goes with them
				bool any = false;
				for (int k = i + 1; !any && k < n && !Text(full[k]); k++) { Name b = full[k].GetAction(); any = !Idle(b); }
				if (!any) continue;
			}
			desc.mItems.Push(it);
		}
	}

	override void Init(Menu parent, OptionMenuDescriptor desc)
	{
		let keep = RSQAV_MenuKeep(Service.Find("RSQAV_MenuKeep"));
		if (keep && desc)
		{
			if (desc.mMenuName == 'RSQTR_Test') Fill(desc, keep.test);
			else Fill(desc, keep.front);
		}
		Super.Init(parent, desc);
	}
}
