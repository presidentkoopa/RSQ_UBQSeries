// wr_q_tools.zs -- RSQ Wheel: THE SERIES' TOOLS ON THE ITEMS RING (owner 2026-12-23: "the flaregun and flashlight go into
// our gadgets wheel, off of the avatar, the shieldsaw can live in there too").
//
// Three cards on the ITEMS ring (wr_q_items.zs), each there only while its mod is loaded and has the tool to give:
//   FLASHLIGHT   RSQ FnF's flashlight. Taking the card is a grip at its clip: into the off hand, switched on; again, away.
//   FLARE GUN    RSQ FnF's flare pocket (the flare gun, or a loose flare with its Flare Pocket set to Hand Flares). Taking
//                the card is a grip at the pocket: out, or back. The card's number is the flares he carries.
//   SHIELDSAW    RSQ ShieldSaw's one button: into the off hand, away again, or called home while it flies.
//
// HOW, with what the ring already has: each tool is one small item of the Wheel's own on the inventory bar (RSQWR_Tool),
// so the ring finds it, pictures it (the Wheel's own icons, drawn for these three on 2026-11-05), names it, counts it and
// puts it on the data sheet exactly as it does any mod's item (ROLE_ITEM). The Wheel gives each player the item while
// the tool can be had and takes it away when it cannot, once a second, the same on every machine (tickTools). Using one
// is the tool's own network event, the one its own grip or key sends, sent by the machine of the player who used it:
// "rsqff_fl_take" / "rsqff_fl_back", "rsqff_take" / "rsqff_back", "ssq-draw". Nothing of either mod is changed, neither
// is needed, and each still has its own grip and its own key.
// The ShieldSaw itself is still no gun's card (notOnWheel, owner 2026-12-14): this is its button, on a card.
// Tools on the Items Ring (wr_tools, the player's own, on by default): off, the three items are taken away.
// 2026-12-23: written, not built, not run (his word: "no test until i say, get the code in").

// What the mods say, by name (none need be loaded). Play side: every machine asks and gets the same answer.
class RSQWR_Tools play
{
	const T_TORCH = 0;
	const T_FLARE = 1;
	const T_SAW = 2;
	const T_N = 3;

	static Class<Inventory> Cls(int kind)
	{
		if (kind == T_TORCH) return (Class<Inventory>)('RSQWR_ToolTorch');
		if (kind == T_FLARE) return (Class<Inventory>)('RSQWR_ToolFlare');
		return (Class<Inventory>)('RSQWR_ToolSaw');
	}
	static int KindOf(Class<Actor> c)
	{
		if (c is 'RSQWR_ToolTorch') return T_TORCH;
		if (c is 'RSQWR_ToolFlare') return T_FLARE;
		return T_SAW;
	}

	// a mod's service by its exact class name (the finder matches part of a name)
	private static Service Svc(Name cn)
	{
		let it = RSQWR_Lookup.Find(cn);
		Service s;
		while (s = it.Next()) if (s.GetClassName() == cn) return s;
		return null;
	}
	// the flashlight: -1 FnF absent or its flashlight off, 0 on its clip, 1 or 2 in the hand
	private static int TorchPhase(PlayerPawn mo)
	{
		let s = Svc('RSQFF_TorchService');
		return s ? s.GetInt("torch.phase", "", mo.PlayerNumber()) : -1;
	}
	// the flare pocket: -1 FnF absent or off, 0 nothing out, 1 an unlit flare or the flare gun in the hand, 2 a lit flare
	private static int FlarePhase(PlayerPawn mo)
	{
		let s = Svc('RSQFF_Service');
		return s ? s.GetInt("flare.phase", "", mo.PlayerNumber()) : -1;
	}
	private static int FlareCount(PlayerPawn mo)
	{
		let s = Svc('RSQFF_Service');
		return s ? max(0, s.GetInt("flare.count", "", mo.PlayerNumber())) : 0;
	}
	private static bool HasSaw(PlayerPawn mo)
	{
		// (looked up by name as it runs: a class of another pack, written as a class here, would not load without that pack)
		let c = (Class<Inventory>)(wr_Rig.clsNamed('SSQ_ShieldSaw'));
		return c && mo.FindInventory(c);
	}

	// how many the card says; 0: the tool cannot be had, and its item goes
	static int Count(int kind, PlayerPawn mo)
	{
		if (!mo || !mo.player || mo.health <= 0) return 0;
		if (kind == T_TORCH) return TorchPhase(mo) >= 0 ? 1 : 0;
		if (kind == T_FLARE)
		{
			int ph = FlarePhase(mo);
			if (ph < 0) return 0;
			return max(FlareCount(mo), ph > 0 ? 1 : 0);     // the last one in the hand can still go back
		}
		return HasSaw(mo) ? 1 : 0;
	}

	// the tool's own event for what taking the card does now; "": nothing to do (a lit flare is not put back)
	static String Event(int kind, PlayerPawn mo)
	{
		if (!mo || !mo.player || mo.health <= 0) return "";
		if (kind == T_TORCH)
		{
			int ph = TorchPhase(mo);
			if (ph < 0) return "";
			return ph > 0 ? "rsqff_fl_back" : "rsqff_fl_take";
		}
		if (kind == T_FLARE)
		{
			int ph = FlarePhase(mo);
			if (ph == 1) return "rsqff_back";
			if (ph == 0 && FlareCount(mo) > 0) return "rsqff_take";
			return "";
		}
		return HasSaw(mo) ? "ssq-draw" : "";
	}
}

// One tool's item. It is never used up. Used from the ring (wr_q_items.zs tickItemUse) or from the engine's own inventory
// bar, it sends the tool's event from its owner's machine: the event is what every machine acts on.
class RSQWR_Tool : Inventory
{
	Default
	{
		Inventory.MaxAmount 999;
		+INVENTORY.INVBAR
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
	}
	override bool Use(bool pickup)
	{
		let mo = PlayerPawn(owner);
		if (!mo || !mo.player) return false;
		String ev = RSQWR_Tools.Event(RSQWR_Tools.KindOf(GetClass()), mo);
		if (ev != "" && mo.PlayerNumber() == consoleplayer) EventHandler.SendNetworkEvent(ev);
		return false;
	}
}
class RSQWR_ToolTorch : RSQWR_Tool
{
	Default
	{
		Tag "Flashlight - Takes the flashlight into your off hand, switched on. Take the card again to put it away.";
		Inventory.Icon "WRITORCH";
	}
}
class RSQWR_ToolFlare : RSQWR_Tool
{
	Default
	{
		Tag "Flare Gun - Takes the flare gun into your off hand. Take the card again to put it back. The number is your flares.";
		Inventory.Icon "WRIFLARE";
	}
}
class RSQWR_ToolSaw : RSQWR_Tool
{
	Default
	{
		Tag "ShieldSaw - Brings the ShieldSaw into your off hand. Take the card again to put it away, or to call it home when thrown.";
		Inventory.Icon "WRISSAW";
	}
}

extend class wr_Rig
{
	// Once a second, every player, every machine: each tool's item is there with its count while the tool can be had and
	// the player's own Tools on the Items Ring is on, and gone otherwise.
	private void tickTools()
	{
		if (level.maptime % 35 != 17) return;
		for (int p = 0; p < MAXPLAYERS; ++p)
		{
			let mo = playeringame[p] ? players[p].mo : null;
			if (!mo) continue;
			let cv = RSQWR_CvKeep.Get('wr_tools', players[p]);
			bool on = !cv || cv.GetBool();
			for (int k = 0; k < RSQWR_Tools.T_N; ++k)
			{
				Class<Inventory> c = RSQWR_Tools.Cls(k);
				let it = mo.FindInventory(c);
				int n = on ? RSQWR_Tools.Count(k, mo) : 0;
				if (n <= 0) { if (it) it.Destroy(); continue; }
				if (!it) { mo.GiveInventory(c, 1); it = mo.FindInventory(c); }
				if (it && it.Amount != n) it.Amount = min(n, it.MaxAmount);
			}
		}
	}
}
