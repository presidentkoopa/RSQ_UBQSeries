// ============================================================================
// RS_ScoreBonus -- the extension point, and the registry that collects them.
//
// THE RULE THIS FILE EXISTS TO ENFORCE: a bonus ships from the mod that owns the
// fact it measures. (In practice the series' rows all live in Score now and SeedOwn
// below names every one of Score's own; the rule still stands for another mod's rows.) ShieldSaw's "parried" bonus needs ShieldSaw's state; the reload pack's
// "tactical" bonus needs the reload pack's state; neither is any of this pack's
// business. A fixed array of bonuses means adding one edits four files, which is
// exactly the shape we are avoiding.
//
// HOW A MOD ADDS ONE. Declare a subclass, and register it from your own handler:
//
//     class RSSS_Parried : RS_ScoreBonus { ... }
//
//     class RSSS_Handler : StaticEventHandler
//     {
//         override void OnRegister()
//         {
//             RS_ScoreRegistry.RegisterBonus("RSSS_Parried");
//         }
//     }
//
// WHY REGISTRATION AND NOT A CLASS SCAN. ZScript is only handed AllActorClasses,
// never the full class list, so there is no way to find every subclass of a
// non-actor class from script. Exposing PClass::AllClasses to ZScript would be a
// small and genuinely general engine addition -- it would serve any mod building a
// registry, not just this one -- and if it ever lands, the registry below becomes
// a scan and the RegisterBonus calls can go. Until then this is honest and it is
// deterministic, which matters more (see SORTING).
//
// SORTING, AND WHY IT IS NOT DECORATION. Bonuses are summed, and floating point
// addition is not associative -- a different order can land a different last bit.
// In a net game that is a desync. The registry sorts by class name so every
// machine sums in the same order regardless of load order.
// ============================================================================

class RS_ScoreBonus play
{
	enum EScoreFamily
	{
		FAM_EFFICIENCY,
		FAM_STYLE,
		FAM_DARING,
		FAM_MELEE,		// the Quest series' fourth (melee.zs): not in the original
		FAM_COUNTER,	// the fifth (11-03): defence turned into a kill -- Riposte, Return to Sender, Rally, the parries
		FAM_COUNT
	}

	// Which of the five families this belongs to (Efficiency, Style, Daring, Melee, Counterplay). The family decides the colour
	// on the HUD and which cap the bonus is charged against.
	virtual int Family() const { return FAM_STYLE; }

	// The label the breakdown shows. Kept here rather than in LANGUAGE because a
	// bonus from another mod should not have to add a string table to ship.
	virtual String DisplayName() const { return ""; }

	// The multiplier this bonus adds, as a fraction of base points. 0 means it did
	// not fire. The multipliers are SUMMED and the sum applied to the base once, so
	// they stack additively rather than compounding -- keep it that way.
	virtual double Evaluate(RS_ScoreEvent ev) { return 0.0; }

	// SORTED BY KIND OF KILL (work order item 4; codereads/Score.md step 5). A kill asked every bonus (161) whether it
	// pays, and most answered "no" from their first test: not that kind of kill, not that tool. A bonus whose Evaluate
	// BEGINS with such a test says so here, and the handler reads the answer off the kill record instead of calling
	// (handler.zs EvalGated): the same test, at the same place in the order, with the same "no".
	//   GateKinds  a bit for each RS_Melee.MK_ kind it can pay for (-1: not sorted by kind; 0: it never pays)
	//   GateTool   the one killing tool it pays for ("": not sorted by tool)
	//   GateFlag   the one plain fact of the kill record it pays for (GF_NONE: not sorted by one)
	//   GateFor    the class these were written for. A class built on it with an Evaluate of its own is asked as before
	//              (the handler uses the gate only where GateFor() is the object's own class).
	// tools/gates.py (design/REBUILD_LOG.md, 12-23) lists every bonus and how its test begins.
	enum EGateFlag { GF_NONE, GF_RINGOUT, GF_TURNCOAT, GF_MONSTER, GF_SELF, GF_TELEFRAG }
	virtual Name GateFor() const { return 'None'; }
	virtual int GateKinds() const { return -1; }
	virtual String GateTool() const { return ""; }
	virtual int GateFlag() const { return GF_NONE; }

	// Anything this bonus needs to REMEMBER for next time. The handler calls it
	// only for bonuses that fired and were not superseded, after every Evaluate has
	// run -- so one bonus writing state can never change what another one returned.
	virtual void Commit(RS_ScoreEvent ev) {}

	// When both this bonus and `other` fire, does this one replace it? Swan Song
	// replaces Redline: being dead is not also being nearly dead. Two bonuses that
	// can never both return non-zero get this for free; stating it out loud means a
	// bonus from another mod can do the same deliberately.
	virtual bool Supersedes(RS_ScoreBonus other) const { return false; }

	// A BIG MOMENT: this kill, paid `paid` by this bonus, is worth a short slow-motion pulse (RSQ_SlowMo,
	// rs_score_slowmo). The handler asks every bonus that paid, after the caps; one yes is enough.
	// Most bonuses never are: a moment that happens every few seconds is not a moment.
	virtual bool BigMoment(RS_ScoreEvent ev, double paid) const { return false; }

	// AFTER EVERY OTHER BONUS HAS ANSWERED (and the supersede pass): a bonus that is a function of the
	// others' answers -- Bullet Time multiplies the style of the kill -- returns its multiplier here.
	// `me` is this bonus's index in `all` / `mults`. Every other bonus keeps what Evaluate said.
	virtual double AfterOthers(RS_ScoreEvent ev, Array<RS_ScoreBonus> all, Array<double> mults, int me) { return mults[me]; }

	// MORE THAN ONE BREAKDOWN ROW (the combo chain, combo.zs: its named combo and its N-Tool part). The
	// handler gives the bonus RowCount rows labelled RowName(i), and after the caps splits what it paid
	// by RowShare(i) for this kill (the shares sum to 1). One row, the bonus's own name, by default.
	virtual int RowCount() const { return 1; }
	virtual String RowName(int i) const { return DisplayName(); }
	virtual double RowShare(int i) const { return i == 0 ? 1.0 : 0.0; }
	// what the debug line calls this kill's answer
	virtual String DebugName() const { return DisplayName(); }

	// ------------------------------------------------------------ small helpers

	// The colour name this family draws in. One per family, five in all.
	String FamilyColor() const
	{
		switch (Family())
		{
			case FAM_EFFICIENCY: return "RSScore_Efficiency";
			case FAM_DARING:     return "RSScore_Daring";
			case FAM_MELEE:      return "RSScore_Melee";
			case FAM_COUNTER:    return "RSScore_Counter";
			default:             return "RSScore_Style";
		}
	}
}


// ============================================================================
// RS_ScoreRegistry -- session-long, holds the bonus list.
//
// A StaticEventHandler because the list is the same for the whole session: it is
// decided by which mods are loaded, and that cannot change mid-game. The
// per-level RS_ScoreHandler asks this for the sorted, instantiated list.
// ============================================================================

class RS_ScoreRegistry : StaticEventHandler
{
	private Array<String> m_typeNames;
	private Array<RS_ScoreBonus> m_bonuses;
	private bool m_built;

	// THE COMBO TABLE (combo.zs): named signature combos, as data. Registered by name, pattern and pay;
	// sorted by name at Build (the same reason as the bonuses: every machine in the same order).
	private Array<String> m_comboName, m_comboPat;
	private Array<double> m_comboMult;
	private Array<int> cStart, cCount;
	private Array<String> cSteps;     // a step: id[@slow][+cond]... (tools.zs StepMatches)
	private Array<int> cStepU;        // each step's text as a number: two steps with the same text share it (StepU, below)
	private int nStepU;               // how many different step texts there are
	private Array<String> cFilter;    // the victim filter after "|", or ""
	// tools another mod adds, with the groups a pattern may name them by ("melee,shield")
	private Array<String> m_toolId, m_toolGroups;

	// RS_Score's own original thirteen (the rest are registered the same way), pushed DIRECTLY onto this instance.
	//
	// NOT through RegisterBonus, and NOT from OnRegister. A handler cannot Find
	// ITSELF from inside its own OnRegister -- it is not in the registered list yet,
	// so Find returns null and RegisterBonus takes its early return. That is exactly
	// what happened: all thirteen were dropped, the bonus list stayed empty, and
	// nothing complained. Kills still paid their base points, the HUD still drew, the
	// boot test still went green -- every bonus just silently paid nothing. Seeding
	// from Build, against `self`, is what stops that recurring.
	private void SeedOwn()
	{
		Own("RS_Bonus_Spree");
		Own("RS_Bonus_Untouchable");
		Own("RS_Bonus_Infighter");
		Own("RS_Bonus_Switcharoo");
		Own("RS_Bonus_Air");
		Own("RS_Bonus_Curveball");
		Own("RS_Bonus_Scrapping");
		Own("RS_Bonus_Darwin");
		Own("RS_Bonus_Telefrag");
		Own("RS_Bonus_Brawler");
		Own("RS_Bonus_Redline");
		Own("RS_Bonus_SwanSong");
		Own("RS_Bonus_PointBlank");
		// the Quest series' own: each file names its bonuses, so each can grow on its own
		Array<String> more;
		RS_MeleeSeed.Names(more);       // melee.zs: melee, saber, Force, shield
		RS_PhysicalSeed.Names(more);    // physical.zs: thrown things, the rig, VR, Gun Bonsai
		RS_AwardSeed.Names(more);       // awards.zs: rows paid by other mods (the training remote)
		RS_HookSeed.Names(more);        // hook.zs: the Grapple's and the Whip's rows, Bowling, Variety
		RS_BoostSeed.Names(more);       // boost.zs: what was killed -- Champions' tiers, LegenDoom's legendaries
		RS_ComboSeed.Names(more);       // combo.zs: the chain of tools that led to the kill
		RS_RowSeed.Names(more);         // rows.zs: the 11-03 rows (the sheet's kept bonuses)
		RS_Melee2Seed.Names(more);      // [11-09] rows_melee2.zs: the melee audit's new rows (SCORE_EXPANSION.md E)
		RS_PanelSeed.Names(more);       // [11-09] rows_panels.zs: Justice Shot, Read It (SCORE_EXPANSION.md D)
		for (int k = 0; k < more.Size(); k++) Own(more[k]);
		RS_ComboSeed.Combos(self);      // combo.zs: Score's own rows of the combo table
	}

	// ---- the combo table ----

	void OwnCombo(String name, String pattern, double mult)
	{
		for (int i = 0; i < m_comboName.Size(); i++) if (m_comboName[i] == name) return;
		m_comboName.Push(name);
		m_comboPat.Push(pattern);
		m_comboMult.Push(mult);
	}

	// A NAMED COMBO FROM ANY MOD, from its OnRegister (like RegisterBonus):
	//     RS_ScoreRegistry.RegisterCombo("Lion Tamer", "whip > shield.bash", 0.5);
	// Steps are tool ids or groups (combo.zs THE TOOLS), in order, the last the finishing blow; pay is
	// a multiplier of the kill's base, like any bonus. A mod that must not link registers the same row
	// by name: RS_ScoreService GetInt("combo", "<name>|<pattern>", <pay in permille>) from its OnRegister.
	static void RegisterCombo(String name, String pattern, double mult)
	{
		let reg = RS_ScoreRegistry(StaticEventHandler.Find("RS_ScoreRegistry"));
		if (!reg) return;
		if (reg.m_built) { Console.Printf("\cgRS_Score: combo '%s' registered too late to be used.", name); return; }
		reg.OwnCombo(name, pattern, mult);
	}

	// A TOOL ANOTHER MOD TOUCHES MONSTERS WITH (RS_ScoreService GetInt("touch", "<id>", playerNumber, 0,
	// monster) records a use), and the groups a pattern may call it by.
	static void RegisterTool(String id, String groups)
	{
		let reg = RS_ScoreRegistry(StaticEventHandler.Find("RS_ScoreRegistry"));
		if (!reg) return;
		// (work order item 4) the tool rows worked out from this list are emptied when it changes (tools.zs RSSC_ToolKeep)
		for (int i = 0; i < reg.m_toolId.Size(); i++) if (reg.m_toolId[i] == id)
		{
			if (reg.m_toolGroups[i] != groups) { reg.m_toolGroups[i] = groups; RS_Tool.KeepRegistryChanged(); }
			return;
		}
		reg.m_toolId.Push(id);
		reg.m_toolGroups.Push(groups);
		RS_Tool.KeepRegistryChanged();
	}

	static bool ToolInGroup(String id, String group)
	{
		let reg = Get();
		if (!reg) return false;
		for (int i = 0; i < reg.m_toolId.Size(); i++)
		{
			if (reg.m_toolId[i] != id) continue;
			Array<String> g;
			reg.m_toolGroups[i].Split(g, ",", TOK_SKIPEMPTY);
			for (int k = 0; k < g.Size(); k++) { if (Trim(g[k]) == group) return true; }
		}
		return false;
	}

	// THE SERIES' SERVICES, FOUND ONCE (svc.zs). Services are made once at start-up and never change
	// in a session, so the list of each one a name matches is kept here, rebuilt only when this static
	// handler is new (transient: nothing to save).
	transient bool svcBuilt;
	transient Array<Service> svcList;
	transient Array<int> svcStart, svcCount;
	void EnsureSvc()
	{
		if (svcBuilt) return;
		svcBuilt = true;
		svcList.Clear(); svcStart.Clear(); svcCount.Clear();
		for (int w = 0; w < RS_Svc.NUM; w++)
		{
			svcStart.Push(svcList.Size());
			let it = ServiceIterator.Find(RS_Svc.NameOf(w));
			Service s;
			while (s = it.Next()) svcList.Push(s);
			svcCount.Push(svcList.Size() - svcStart[w]);
		}
	}

	static RS_ScoreRegistry Get()
	{
		let reg = RS_ScoreRegistry(StaticEventHandler.Find("RS_ScoreRegistry"));
		if (reg && !reg.m_built) reg.Build();
		return reg;
	}

	int NumCombos() const { return cStart.Size(); }
	int, int, double ComboSteps(int c) const { return cStart[c], cCount[c], m_comboMult[c]; }
	String Step(int i) const { return cSteps[i]; }
	// THE STEP'S TEXT AS A NUMBER (performance, 2026-11-27): the combo table's ~250 rows repeat the same few step texts
	// ("gun", "glove", "saber.cut"...), and a kill matched every row's steps one by one, the same text against the same
	// ledger entry again and again. Steps with the same text get the same number here, so a kill can work each text out
	// once (RS_Combo.StepAt). 0 .. NumStepU() - 1.
	int StepU(int i) const { return cStepU[i]; }
	int NumStepU() const { return nStepU; }
	String Filter(int c) const { return cFilter[c]; }
	static int ComboCount() { let reg = Get(); return reg ? reg.cStart.Size() : 0; }
	static String ComboName(int c) { let reg = Get(); return (reg && c >= 0 && c < reg.m_comboName.Size()) ? reg.m_comboName[c] : ""; }
	static int ComboLength(int c) { let reg = Get(); return (reg && c >= 0 && c < reg.cCount.Size()) ? reg.cCount[c] : 0; }

	static String Trim(String x)
	{
		int a = 0, b = x.Length();
		while (a < b && (x.ByteAt(a) == 32 || x.ByteAt(a) == 9)) a++;
		while (b > a && (x.ByteAt(b - 1) == 32 || x.ByteAt(b - 1) == 9)) b--;
		return x.Mid(a, b - a);
	}

	// sort the table by name, split each pattern into its steps
	private void BuildCombos()
	{
		for (int i = 1; i < m_comboName.Size(); i++)
		{
			for (int j = i; j > 0 && m_comboName[j] < m_comboName[j - 1]; j--)
			{
				String a = m_comboName[j]; m_comboName[j] = m_comboName[j - 1]; m_comboName[j - 1] = a;
				String b = m_comboPat[j]; m_comboPat[j] = m_comboPat[j - 1]; m_comboPat[j - 1] = b;
				double c = m_comboMult[j]; m_comboMult[j] = m_comboMult[j - 1]; m_comboMult[j - 1] = c;
			}
		}
		for (int i = 0; i < m_comboName.Size(); i++)
		{
			// "a > b > c | filter": the filter (on the victim) comes off first
			Array<String> halves, parts;
			m_comboPat[i].Split(halves, "|", TOK_SKIPEMPTY);
			cFilter.Push(halves.Size() > 1 ? Trim(halves[1]) : "");
			String pat = halves.Size() > 0 ? halves[0] : "";
			pat.Split(parts, ">", TOK_SKIPEMPTY);
			cStart.Push(cSteps.Size());
			int n = 0;
			for (int k = 0; k < parts.Size(); k++)
			{
				String x = Trim(parts[k]);
				if (x == "") continue;
				cSteps.Push(x);
				n++;
			}
			cCount.Push(n);
		}
		// the same text, the same number (StepU): once, at the build
		Array<String> texts;
		cStepU.Clear();
		for (int i = 0; i < cSteps.Size(); i++)
		{
			int u = texts.Size();
			for (int j = 0; j < texts.Size(); j++) if (texts[j] == cSteps[i]) { u = j; break; }
			if (u == texts.Size()) texts.Push(cSteps[i]);
			cStepU.Push(u);
		}
		nStepU = texts.Size();
	}

	private void Own(String typeName)
	{
		for (int i = 0; i < m_typeNames.Size(); i++)
		{
			if (m_typeNames[i] == typeName) { return; }
		}

		m_typeNames.Push(typeName);
	}

	// Called from any mod's OnRegister. Safe to call twice with the same name.
	static void RegisterBonus(String typeName)
	{
		let reg = RS_ScoreRegistry(StaticEventHandler.Find("RS_ScoreRegistry"));
		if (!reg) { return; }

		if (reg.m_built)
		{
			// The list has already been handed out this session. Silently growing it
			// now would give two machines different lists if their load orders
			// differed, so say so instead of desyncing later.
			Console.Printf("\cgRS_Score: bonus '%s' registered too late to be used.", typeName);
			return;
		}

		for (int i = 0; i < reg.m_typeNames.Size(); i++)
		{
			if (reg.m_typeNames[i] == typeName) { return; }
		}

		reg.m_typeNames.Push(typeName);
	}

	// The sorted, instantiated list. Built once, on first ask -- by which time
	// every mod's OnRegister has run.
	static void GetBonuses(out Array<RS_ScoreBonus> outList)
	{
		outList.Clear();

		let reg = RS_ScoreRegistry(StaticEventHandler.Find("RS_ScoreRegistry"));
		if (!reg) { return; }

		if (!reg.m_built) { reg.Build(); }

		for (int i = 0; i < reg.m_bonuses.Size(); i++)
		{
			outList.Push(reg.m_bonuses[i]);
		}
	}

	private void Build()
	{
		m_built = true;

		// Ours first, then whatever other mods registered during their OnRegister.
		SeedOwn();
		BuildCombos();

		// Insertion sort by class name. Small list, and a stable order on every
		// machine is the entire point (see SORTING in the header).
		Array<String> sorted;
		for (int i = 0; i < m_typeNames.Size(); i++)
		{
			String name = m_typeNames[i];
			int at = sorted.Size();

			for (int j = 0; j < sorted.Size(); j++)
			{
				if (name < sorted[j]) { at = j; break; }
			}

			sorted.Insert(at, name);
		}

		for (int i = 0; i < sorted.Size(); i++)
		{
			class<RS_ScoreBonus> type = sorted[i];

			if (!type)
			{
				Console.Printf("\cgRS_Score: no such bonus class '%s'.", sorted[i]);
				continue;
			}

			let b = RS_ScoreBonus(new(type));
			if (b) { m_bonuses.Push(b); }
		}

		// SAY SO IF THE LIST IS EMPTY. An empty registry is never correct and is
		// invisible from the outside: the score still counts, the HUD still draws, and
		// every bonus just quietly pays nothing. That failure ran green for hours.
		if (m_bonuses.Size() == 0)
		{
			Console.Printf("\cgRS_Score: NO BONUSES REGISTERED -- base points only. This is a bug.");
		}
		else
		{
			if (rs_score_debug)
			{
				Console.Printf("RS_Score: %d bonuses registered.", m_bonuses.Size());
			}
		}
	}
}
