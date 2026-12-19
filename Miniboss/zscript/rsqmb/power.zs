// ============================================================================
// RSQ_Miniboss -- YOUR DAMAGE KEEPS UP WITH THE COLOUR (owner 2026-11-25: "without developing any sort of BD dependent GBOVR
// trees (that would level up guns to stay competitive), the enemy numbers need to come down ... we may want to scale up damage
// with rank or tier, or successful Revenge / Revive").
//
//   BY THE COLOUR   every player's damage x (1 + rsqmb_power_step x (the World Tier - 1)): +10% a colour above Common, x1.9
//                   at Red (tier 10, the top since RSQ Monsters' WORLD_TOP). With RSQ Monsters' health curve (at most x2.5 at
//                   Red) a monster at the top takes about 1.3 times as long to kill as at Common. The World Tier is RSQ
//                   Monsters' rsq_mon_worldtier, by name: without it, x1.
//   THE COMEBACK    a REVENGE (RSQ SlowMo's DOWN: you killed the monster that downed you, "down.revenge") or a REVIVE (you got
//                   up from DOWN, "down.up") gives that player x rsqmb_comeback_mult (1.5) for rsqmb_comeback_secs (10 s), and
//                   RSQ VisualRewards' toast says so. RSQ SlowMo tells every service named *RSQDownJoin, so nothing links.
//   HOW             RSQMB_Power, a token every player carries (RSQMB_PowerHandler gives it), scales the damage he deals
//                   (Inventory.ModifyDamage, not passive): his guns, fists, blades and thrown things alike, whatever mod made
//                   them, since the engine asks the attacker's inventory for every hit he is the source of.
// ============================================================================

class RSQMB_Power : Inventory
{
	// 2026-12-12 code read: this was comebackUntil, a level.maptime stamp; the token travels with the player and maptime
	// restarts at 0 on the next map, so a REVENGE late in one map gave x1.5 for as long again on the next. Now a countdown
	// of tics, run down in DoEffect, so it means the same on any map.
	int comebackTics;      // tics of comeback left (0 none)
	// POWER PAST RED, IN A FIGHT (owner 2026-12-19 06:22, design/ECONOMY.md 6.7: "address 2"). The World Tier stops at Red
	// (10), and so did both of the player's bonuses, while a fight's thralls stand one color above the world and its
	// miniboss two: on a Red map an Abyss escort and a Black miniboss. While a fight is on and its miniboss stands above
	// Red, the player's colors count on to the miniboss's (11 Abyss, 12 Black, 13 White): this mod's +10% a color, and a
	// legendary's own color bonus at the rate it had up to the World Tier (BD22 VR Reloaded's "ld_scale", by name: the
	// mean of the two hands' guns, since the engine does not say which hand a hit came from). Read once a half second.
	int fightTier;         // the miniboss's color while a fight above Red is on, else 0
	double ldMean;         // the mean legendary color bonus of the guns in hand (0.27 = +27%), 0 none
	double ldPast;         // the legendary's extra multiplier past Red (1 none)
	static bool PastRedOn() { return RSQMB_Handler.CI('rsqmb_power_pastred', 1) != 0; }
	void ReadFight()
	{
		fightTier = 0; ldPast = 1.0; ldMean = 0;
		if (!owner || !owner.player) return;
		// the guns in hand: each one's legendary color bonus
		double sum = 0; int n = 0;
		let it = RSQMB_Lookup.Find("RSLDP_Service");
		Service s = it.Next();
		if (s)
		{
			let w0 = owner.player.ReadyWeapon, w1 = owner.player.OffhandWeapon;
			if (w0) { sum += max(0.0, s.GetDouble("ld_scale", w0.GetClassName())); n++; }
			if (w1 && !(w1.GetClassName() == 'RSQ_Hands')) { sum += max(0.0, s.GetDouble("ld_scale", w1.GetClassName())); n++; }   // (BD22 VR's empty off hand is no gun)
		}
		ldMean = n > 0 ? sum / n : 0;
		let c = RSQMB_CvKeep.Find('rsq_mon_worldtier');
		let h = RSQMB_Handler(RSQMB_CvKeep.Handler("RSQMB_Handler"));
		if (!c || !h || !h.BfBusy() || !PastRedOn()) return;
		int world = clamp(c.GetInt(), 1, 10);
		int top = min(13, world + 2);
		if (top <= 10) return;
		fightTier = top;
		if (world > 1) ldPast = 1.0 + ldMean / (world - 1) * (top - 10);
	}
	// what the fight adds past Red (1 outside one): the colors past Red, and the legendary's share of them
	clearscope double PastRed() const
	{
		if (fightTier <= 10) return 1.0;
		double step = clamp(RSQMB_Handler.CF('rsqmb_power_step', 0.10), 0.0, 0.5);
		double red = 1.0 + step * 9;
		return (red + step * (fightTier - 10)) / red * ldPast;
	}

	Default
	{
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		+INVENTORY.QUIET
		+INVENTORY.PERSISTENTPOWER
	}

	clearscope static double ColourMult()
	{
		let c = RSQMB_CvKeep.Find('rsq_mon_worldtier');
		if (!c) return 1.0;
		int t = clamp(c.GetInt(), 1, 10);
		return 1.0 + clamp(RSQMB_Handler.CF('rsqmb_power_step', 0.10), 0.0, 0.5) * (t - 1);
	}

	clearscope double Mult() const
	{
		double m = ColourMult();
		if (comebackTics > 0) m *= clamp(RSQMB_Handler.CF('rsqmb_comeback_mult', 1.5), 1.0, 4.0);
		return m * PastRed();
	}

	// FOR A HUD (RSQ Score's DMG readout, owner 2026-12-07), any scope: the damage a player's hits get now, and the comeback's
	// tics left. A pawn without the token (not given yet, or dead) deals x1: nothing scales his hits.
	clearscope static double MultOf(Actor pmo)
	{
		let pw = pmo ? RSQMB_Power(pmo.FindInventory('RSQMB_Power')) : null;
		return pw ? pw.Mult() : 1.0;
	}
	// WHAT THE PLAYER EARNED, for a fight's life (bigfix.zs BossLifeHP / BigLifeHP): the part of his measured damage that
	// comes from what he bought or built up, which a miniboss's life must NOT grow with: his guns' legendary color bonus,
	// the fight's colors past Red, and RSQ Score's crit chance above where it starts (a crit is x2, so a chance c is x(1+c)).
	// The World Tier's own +10% a color is not in it: the miniboss matches that, as every monster's health does.
	static double Earned(Actor pmo)
	{
		let pw = pmo ? RSQMB_Power(pmo.FindInventory('RSQMB_Power')) : null;
		if (!pw) return 1.0;
		double e = (1.0 + pw.ldMean) * pw.PastRed();
		let sc = RSQMB_Lookup.Find("RS_ScoreService").Next();
		if (sc)
		{
			int c = sc.GetInt("crit.chance", "", 0, 0, pmo), b = sc.GetInt("crit.chance.base", "", 0, 0, pmo);
			if (c > 0 && b >= 0 && c > b) e *= (1000.0 + c) / (1000.0 + b);
		}
		// GUN LEVELS TOO (owner 2026-12-19 07:12: "Yes, build it"): what Gun Bonsai VR's upgrades multiply his damage by
		// (its RSQGB_Service "damage.earned", measured over about his last minute of fire: the shot's own damage after the
		// upgrades / before, and the damage the upgrades land themselves). Gun Levels Shorten Fights (rsqmb_boss_ttk_gb).
		if (RSQMB_Handler.CI('rsqmb_boss_ttk_gb', 1) != 0)
		{
			let gb = RSQMB_Lookup.Find("RSQGB_Service").Next();
			int k = gb ? gb.GetInt("damage.earned", "", 0, 0, pmo) : 1000;
			if (k > 1000) e *= k / 1000.0;
		}
		return max(1.0, e);
	}
	clearscope static int ComebackLeft(Actor pmo)
	{
		let pw = pmo ? RSQMB_Power(pmo.FindInventory('RSQMB_Power')) : null;
		return pw ? max(0, pw.comebackTics) : 0;
	}

	override void DoEffect()
	{
		super.DoEffect();
		if (comebackTics > 0) comebackTics--;
		if (level.maptime % 17 == 3) ReadFight();
	}

	override void ModifyDamage(int damage, Name damageType, out int newdamage, bool passive, Actor inflictor, Actor source, int flags)
	{
		if (passive || damage <= 0) return;
		double m = Mult();
		if (m == 1.0) return;
		newdamage = max(1, int(round(damage * m)));
	}

	// a REVENGE or a REVIVE: the comeback for that player, and the toast
	static void Comeback(int pn, String why)
	{
		if (pn < 0 || pn >= MAXPLAYERS || !playeringame[pn] || !players[pn].mo) return;
		let pmo = players[pn].mo;
		let pw = RSQMB_Power(pmo.FindInventory('RSQMB_Power'));
		if (!pw) pw = RSQMB_Power(pmo.GiveInventoryType('RSQMB_Power'));
		if (!pw) return;
		double secs = clamp(RSQMB_Handler.CF('rsqmb_comeback_secs', 10.0), 0.0, 60.0);
		if (secs <= 0) return;
		pw.comebackTics = int(secs * TICRATE);
		int pct = int(round((clamp(RSQMB_Handler.CF('rsqmb_comeback_mult', 1.5), 1.0, 4.0) - 1.0) * 100));
		let it = RSQMB_Lookup.Find("RSQVR_Service");
		Service s;
		while (s = it.Next())
		{
			if (s.GetClassName() != 'RSQVR_Service') continue;
			s.GetInt("toast", "up|DAMAGE UP", 0, 0, pmo);
			break;
		}
		if (RSQMB_Handler.CI('rsqmb_debug', 0))
			Console.Printf("RSQMB power t%d: player %d %s: damage x%.2f for %.0f s (color x%.2f)", level.maptime, pn, why, pw.Mult(), secs, ColourMult());
	}
}

// every player carries the token; a new life or a new game gives it again
class RSQMB_PowerHandler : EventHandler
{
	override void WorldTick()
	{
		if (level.maptime % 35 != 1) return;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo || players[i].mo.health <= 0) continue;
			if (!players[i].mo.FindInventory('RSQMB_Power')) players[i].mo.GiveInventory('RSQMB_Power', 1);
		}
	}
	override void NetworkProcess(ConsoleEvent e)
	{
		// test (console): netevent rsqmb_comeback -- the comeback as a REVIVE would give it
		if (e.Name ~== "rsqmb_comeback" && RSQMB_CvKeep.Find('sv_cheats') && RSQMB_CvKeep.Find('sv_cheats').GetBool()) RSQMB_Power.Comeback(e.Player, "test");
	}
}

// RSQ SlowMo's DOWN tells every *RSQDownJoin service (SlowMo down.zs Tell)
class RSQMB_RSQDownJoin : Service
{
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request == "down.revenge") { RSQMB_Power.Comeback(intArg, "REVENGE"); let h = RSQMB_Handler.Get(); if (h) h.RankComeback(intArg, true); return 1; }
		if (request == "down.up") { RSQMB_Power.Comeback(intArg, "REVIVE"); let h = RSQMB_Handler.Get(); if (h) h.RankComeback(intArg, false); return 1; }
		return 0;
	}
}
