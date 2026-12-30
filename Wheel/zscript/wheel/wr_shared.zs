// RSQ Wheel -- TWO PLAYERS: the half of the wheel that is the game's (2026-12-28; the plan: TWO_PLAYERS_PLAN.txt).
// The wheel itself, its cards, its beams and what they point at, stands on the machine of the player who opened it. What it does
// to him in the game goes to every machine as an event and is done here, for any player, on the same tic everywhere:
//   wr_s_hold <0/1>              he is held still, or let go
//   wr_s_pick:<class> <hand>     that gun goes into that hand            (wr_Rig.sharedPick, wr_ring_reach.zs)
//   wr_s_kind <kind>             the grenade kind he took                (wr_Rig.sharedKind)
// One player alone needs none of it: the wheel does these at once, as it always has.
//
// THE DICE. The wheel's panels are ordinary actors, and every ordinary spawn rolls the engine's "SpawnActor" dice (LastLookPlayerNumber),
// which all machines must roll alike: opening the wheel was enough to part two games. A script can seed those dice by name, so in a netgame
// every machine seeds them alike from dice of the wheel's own, after the wheel has had its tic and after each of its events. The wheel's
// own dice are rolled here and nowhere else, the same number of times everywhere.
class wr_Shared : EventHandler
{
	bool mHeld[MAXPLAYERS];       // the wheel holds him
	bool mTotal[MAXPLAYERS];      // and which of the two freezes it made itself: it never takes off another mod's
	bool mStill[MAXPLAYERS];

	static wr_Shared Get() { return wr_Shared(EventHandler.Find("wr_Shared")); }

	static void SameDice()
	{
		if (multiplayer) SetRandomSeed[SpawnActor](random[RSQWR_Shared](0, 0x7FFFFFFF));
	}

	// WHAT THE WHEEL DRAWS, IN A NETGAME. RS Engine compares every actor of the world between the machines each tic and loads the game anew
	// when they differ, so a panel on one machine only looked like a split and brought the reload (first two-player start, 2026-12-28).
	// Its actors of one machine only (+CLIENTSIDE) are left out of that and roll dice of their own. The flag cannot be written here, for
	// 17.3 does not know it and would refuse the pack; so the panel is one of the engine's own plain ones, found by name, dressed as ours:
	// our sprite, and our model by its MODELDEF name, which every A_ChangeModel on it has to say again (Wears). On an engine without it, ours.
	static Actor Make(class<Actor> cls, Vector3 at)
	{
		string plain = "RAG_Pouch";       // RS Engine, zscript/rsavatar/gear/look.zs. It must stay +CLIENTSIDE and without code of its own: only the engine can declare one while this pack also loads on 17.3
		class<Actor> host = multiplayer ? plain : "";
		if (!host) return Actor.Spawn(cls, at);
		let a = Actor.Spawn(host, at, NO_REPLACE);
		if (!a) return null;
		let d = GetDefaultByType(cls);
		a.DamageType = cls.GetClassName();       // (nothing of it hurts anybody: a place to keep the name)
		if (cls is 'wr_BBQuad')
		{
			a.sprite = Actor.GetSpriteIndex('WRBQ');
			a.frame = 0;
			a.A_ChangeModel(a.DamageType);
		}
		a.tics = -1;
		a.bBright = d.bBright;
		a.bNoTimeFreeze = true;
		a.bInterpolateAngles = true;
		a.A_SetRenderStyle(d.Alpha, d.GetRenderStyle());
		return a;
	}
	static Name Wears(Actor a)
	{
		if (!a || a is 'wr_BBQuad') return 'None';
		return a.DamageType;
	}

	private void hold(int p, bool on)
	{
		if (on == mHeld[p]) return;
		mHeld[p] = on;
		let pl = players[p];
		if (on)
		{
			mTotal[p] = !(pl.cheats & CF_TOTALLYFROZEN);
			mStill[p] = !(pl.cheats & CF_FROZEN);
			pl.cheats |= CF_TOTALLYFROZEN | CF_FROZEN;
			return;
		}
		if (mTotal[p]) pl.cheats &= ~CF_TOTALLYFROZEN;
		if (mStill[p]) pl.cheats &= ~CF_FROZEN;
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (!(e.Name ~== "wr_s_hold") || e.Player < 0 || e.Player >= MAXPLAYERS) return;
		bool alive = playeringame[e.Player] && players[e.Player].mo && players[e.Player].playerstate == PST_LIVE;
		hold(e.Player, e.Args[0] != 0 && alive);
	}

	// He is let go by every machine by itself when he dies, leaves or the map ends: no word from his own is waited for.
	override void PlayerDied(PlayerEvent e)        { hold(e.PlayerNumber, false); }
	override void PlayerDisconnected(PlayerEvent e) { hold(e.PlayerNumber, false); }
	override void WorldUnloaded(WorldEvent e)      { for (int p = 0; p < MAXPLAYERS; ++p) hold(p, false); }

	override void WorldTick()
	{
		for (int p = 0; p < MAXPLAYERS; ++p)
		{
			if (!mHeld[p]) continue;
			let mo = playeringame[p] ? players[p].mo : null;
			if (!mo || players[p].playerstate != PST_LIVE) { hold(p, false); continue; }
			mo.vel.xy = (0, 0);
			wr_VRState.HeadStep(p);
		}
	}
}
