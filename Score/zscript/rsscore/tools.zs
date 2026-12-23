// ============================================================================
// THE TOOL VOCABULARY: one set of ids for every move in the series (Score/ideas/COMBOS_MASTER.md section 1,
// built 2026-11-03). A tool id is `mod.move`, lower case. The ledger (combo.zs) records tools; a pattern step
// names a tool, a group, or a prefix; the melee family (melee.zs) reads the kill's tool back out of the ledger,
// so there is ONE classification of a blow and two readers.
//
//   Canon     the ids the mods send today (their touch calls) mapped onto the vocabulary, so no mod has to
//             change its strings for Score to understand them; an unknown id passes through unchanged
//   IsTag     facts ABOUT a blow (an upgrade hook, how it landed): stored on the blow's run, never a tool
//   ActionOf  what a tool counts as when the tools of a chain are counted (every gun.* is the one action gun)
//   ModOf     which mod delivered it (the generic chain's breadth: +0.1 a mod past two)
//   Guess     a classification from the damage type alone, which a mod's own name for the move replaces when
//             it arrives on the same tic (Melee's pound, clearout and shove)
//   InGroup   does tool t answer pattern step g (exact, prefix, or a group: melee, hands, fists, headlock,
//             block, parry, return, throw, dodge, any, or one a mod registered with RegisterTool)
//   Classify  what struck, for a blow a player dealt
// ============================================================================

// ============================================================================
// TOOLS AND TAGS AS NUMBERS (work order item 4; codereads/Score.md step 3). Every question below was answered from
// the word's letters each time it was asked: Canon 19 comparisons, IsTag up to 60 and then the registry's list, InGroup
// a dozen and the registry again, a pattern step cut into its parts, a blow's inflictor compared with some 30 class
// names. They are asked for every blow a player lands and many times a kill. Each WORD (and each inflictor or weapon
// CLASS) now has a row number, found once, and the answers sit in that row as numbers and ready words.
//   THE RULES themselves are the functions ending in Raw, unchanged: a row is filled by asking them once.
//   WORDS keep their upper and lower case (a text-keyed table tells them apart, as == does); CLASSES go by the engine's
//   name number (as ~== compared them).
//   THE REGISTRY (another mod's RegisterTool) can add a tag or a group at any time: it empties the word and group rows.
//   The service still takes words, the ledger still keeps words (they are in every save).
// ============================================================================
class RSSC_ToolKeep : Service
{
	// a word: Canon, Prefix, ActionOf, ModOf as ready words; IsTag, Guess, IsMelee as bits
	Map<String, int> wAt;
	Array<String> wCanon, wPre, wAct, wMod;
	Array<int> wBits;
	int regGen;                     // counts the registry's changes (KeepRegistryChanged): a row worked out across one is worked out again
	// "tool<newline>group" -> 1 no, 2 yes (InGroup)
	Map<String, int> gAt;
	// a pattern step, cut up once: its id, its bits (valid, slow), the facts it wants (the ledger's C_ bits), the tags it wants
	Map<String, int> sAt;
	Array<String> sId;
	Array<int> sBits, sCond, sFrom, sCount;
	Array<String> sWant;
	// an inflictor's class: which of Classify's names it bears, and its missile's gun class
	Map<Name, int> cAt;
	Array<int> cKind;
	Array<String> cGun;
	// a weapon's class: its gun class
	Map<Name, int> nAt;
	Array<String> nGun;
}

class RS_Tool play
{
	const WB_TAG = 1;
	const WB_GUESS = 2;
	const WB_MELEE = 4;
	const SB_VALID = 1;
	const SB_SLOW = 2;
	// Classify's names (a class bears at most one of the exact names; the saw and axe families are told by how the name begins)
	enum EInfKind
	{
		IK_NONE, IK_DISC, IK_THROWN, IK_FORCE, IK_BOLT, IK_GNFRAG, IK_GNCLUSTER, IK_GNFIRE, IK_NEON, IK_MLROUND,
		IK_SAW = 64, IK_AXE = 128, IK_MAIN = 63
	}

	static RSSC_ToolKeep Keep() { return RSSC_ToolKeep(Service.Find("RSSC_ToolKeep")); }

	// the registry changed (bonus.zs RegisterTool): what was worked out from it goes
	static void KeepRegistryChanged()
	{
		let k = Keep();
		if (!k) return;
		k.wAt.Clear(); k.wCanon.Clear(); k.wPre.Clear(); k.wAct.Clear(); k.wMod.Clear(); k.wBits.Clear();
		k.gAt.Clear();
		k.regGen++;
	}

	// a word's row, filled from the rules the first time
	private static int WordRow(RSSC_ToolKeep k, String w)
	{
		int i; bool ok;
		[i, ok] = k.wAt.CheckValue(w);
		if (ok && i < k.wCanon.Size()) return i;
		// EVERY ANSWER FIRST, THE ROW AFTER. A rule read for the first time can register tools (bonus.zs RegisterTool), and
		// that empties these lists (KeepRegistryChanged, above): a row filled list by list across such a clearing would
		// leave the lists of different lengths. So the answers are worked out into plain values, worked out again if the
		// registry changed meanwhile (at most twice more), and only then put in.
		// (This was NOT the abort of 2026-12-23, "array access out of bounds. Size = 0" from Canon in the first fight: that
		// was `list[WordRow(...)]` written as one expression. The engine reads the list's length BEFORE it works out the
		// number between the brackets, and WordRow had just made the list's first row. Every reader below takes the row's
		// number first, on a line of its own.)
		String canon, pre, act, mod;
		int bits;
		for (int pass = 0; pass < 3; pass++)
		{
			int gen = k.regGen;
			canon = CanonRaw(w); pre = PrefixRaw(w); act = ActionOfRaw(w); mod = ModOfRaw(w);
			bits = (IsTagRaw(w) ? WB_TAG : 0) | (GuessRaw(w) ? WB_GUESS : 0) | (IsMeleeRaw(w) ? WB_MELEE : 0);
			if (k.regGen == gen) break;
		}
		[i, ok] = k.wAt.CheckValue(w);       // (a call inside may have made this word's row already)
		if (ok && i < k.wCanon.Size()) return i;
		if (k.wCanon.Size() >= 4096) { k.wAt.Clear(); k.wCanon.Clear(); k.wPre.Clear(); k.wAct.Clear(); k.wMod.Clear(); k.wBits.Clear(); }
		i = k.wCanon.Size();
		k.wCanon.Push(canon);
		k.wPre.Push(pre);
		k.wAct.Push(act);
		k.wMod.Push(mod);
		k.wBits.Push(bits);
		k.wAt.Insert(w, i);
		return i;
	}
	static String Canon(String id)    { let k = Keep(); if (!k) return CanonRaw(id);   int row = WordRow(k, id); return k.wCanon[row]; }
	static bool   IsTag(String id)    { let k = Keep(); if (!k) return IsTagRaw(id);   int row = WordRow(k, id); return (k.wBits[row] & WB_TAG) != 0; }
	static String Prefix(String t)    { let k = Keep(); if (!k) return PrefixRaw(t);   int row = WordRow(k, t); return k.wPre[row]; }
	static String ActionOf(String t)  { let k = Keep(); if (!k) return ActionOfRaw(t); int row = WordRow(k, t); return k.wAct[row]; }
	static String ModOf(String t)     { let k = Keep(); if (!k) return ModOfRaw(t);    int row = WordRow(k, t); return k.wMod[row]; }
	static bool   Guess(String t)     { let k = Keep(); if (!k) return GuessRaw(t);    int row = WordRow(k, t); return (k.wBits[row] & WB_GUESS) != 0; }
	static bool   IsMelee(String t)   { let k = Keep(); if (!k) return IsMeleeRaw(t);  int row = WordRow(k, t); return (k.wBits[row] & WB_MELEE) != 0; }

	static bool InGroup(String t, String g)
	{
		if (g == "any" || t == g) return true;
		let k = Keep();
		if (!k) return InGroupRaw(t, g);
		String key = t .. "\n" .. g;
		int a; bool ok;
		[a, ok] = k.gAt.CheckValue(key);
		if (ok) return a == 2;
		if (k.gAt.CountUsed() >= 8192) k.gAt.Clear();
		bool yes = InGroupRaw(t, g);
		k.gAt.Insert(key, yes ? 2 : 1);
		return yes;
	}

	// a weapon's class and a missile's class, by the engine's name number
	static String GunClassOf(String weapon) { return GunClassOfRaw(weapon); }
	static String GunClassOfName(Name weapon)
	{
		let k = Keep();
		String w = weapon;
		if (!k) return GunClassOfRaw(w);
		int i; bool ok;
		[i, ok] = k.nAt.CheckValue(weapon);
		if (ok) return k.nGun[i];
		i = k.nGun.Size();
		k.nGun.Push(GunClassOfRaw(w));
		k.nAt.Insert(weapon, i);
		return k.nGun[i];
	}
	static String GunClassOfMissile(String icn) { return GunClassOfMissileRaw(icn); }

	// an inflictor class's row: Classify's names and its missile's gun class
	private static int InfRow(RSSC_ToolKeep k, Name cn)
	{
		int i; bool ok;
		[i, ok] = k.cAt.CheckValue(cn);
		if (ok) return i;
		String icn = cn;
		int kind = IK_NONE;
		if (icn ~== "SSQ_Disc") kind = IK_DISC;
		else if (icn ~== "UBQS_Thrown") kind = IK_THROWN;
		else if (icn ~== "UBQS_Force") kind = IK_FORCE;
		else if (icn ~== "UBQS_Bolt" || icn ~== "UBQS_RemoteBolt") kind = IK_BOLT;
		else if (icn ~== "RSQGN_Thrown" || icn ~== "RSQGN_HandBlast" || icn ~== "HandGrenade" || icn ~== "FragGrenadeExplosion") kind = IK_GNFRAG;
		else if (icn ~== "RSQGN_Bomblet") kind = IK_GNCLUSTER;
		else if (icn ~== "RSQGN_FireField") kind = IK_GNFIRE;
		else if (icn ~== "RSQGN_NeonSpike") kind = IK_NEON;
		else if (icn ~== "RSQML_Round") kind = IK_MLROUND;
		if (icn.Left(8) ~== "SSawPuff" || icn.Left(9) ~== "SawDamage") kind |= IK_SAW;
		else if (icn.Left(9) ~== "AxeAttack" || icn ~== "AxePuffs" || icn.Left(10) ~== "ThrowedAxe") kind |= IK_AXE;
		i = k.cKind.Size();
		k.cKind.Push(kind);
		k.cGun.Push(GunClassOfMissileRaw(icn));
		k.cAt.Insert(cn, i);
		return i;
	}

	// a pattern step's row, cut up once (StepMatches)
	private static int StepRow(RSSC_ToolKeep k, String step)
	{
		int i; bool ok;
		[i, ok] = k.sAt.CheckValue(step);
		if (ok) return i;
		String id = step;
		int bits = 0, cond = 0;
		int at = step.IndexOf("@slow");
		if (at >= 0) { bits |= SB_SLOW; id = step.Left(at) .. step.Mid(at + 5); }
		Array<String> parts;
		id.Split(parts, "+", TOK_SKIPEMPTY);
		int from = k.sWant.Size(), count = 0;
		if (parts.Size() > 0)
		{
			bits |= SB_VALID;
			id = RS_ScoreRegistry.Trim(parts[0]);
			for (int p = 1; p < parts.Size(); p++)
			{
				String w = RS_ScoreRegistry.Trim(parts[p]);
				if (w == "air") cond |= RS_ComboLedger.C_AIR;
				else if (w == "pb") cond |= RS_ComboLedger.C_PB;
				else if (w == "head") cond |= RS_ComboLedger.C_HEAD;
				else { k.sWant.Push(w); count++; }
			}
		}
		i = k.sId.Size();
		k.sId.Push(id); k.sBits.Push(bits); k.sCond.Push(cond); k.sFrom.Push(from); k.sCount.Push(count);
		k.sAt.Insert(step, i);
		return i;
	}

	// ---- the ids the mods send today, onto the vocabulary ------------------------------------------------
	static String CanonRaw(String id)
	{
		// RSQ Grenade's kinds (kinds.zs Effect, thrown.zs): one throw is one tool, grenade.<kind>
		if (id == "stun.nade")   return "grenade.stun";
		if (id == "freeze.nade") return "grenade.freeze";
		if (id == "flash")       return "grenade.flash";
		if (id == "smoke")       return "grenade.smoke";
		if (id == "fire.nade")   return "grenade.fire";
		if (id == "sticky")      return "grenade.sticky";
		if (id == "charm")       return "grenade.charm";
		if (id == "infight")     return "grenade.infight";
		// RSQ Whip. 2026-11-27 (owner: "New rows for new moves"): its Ground Crack, which deals no blow and so is told
		// by a touch (Whip/zscript/rsqwp/lash.zs GroundImpact). The ids of the moves the Whip no longer has (lasso,
		// bola, tarzan, crack.shot, crack.return) went the same day.
		if (id == "ground.crack") return "whip.ground";
		if (id == "whip")         return "whip.crack";
		// RSQ Melee
		if (id == "swat.back")   return "swat";
		if (id == "parry")       return "guard.parry";
		if (id == "slam")        return "headlock.slam";
		if (id == "whip.pistol") return "shove";          // the Pistol Whip: one move with the gun-butt shove and BD22's butt strike
		// the rig and Distance Grab
		if (id == "gun.toss")    return "throw.gun";      // a gun.* id would join the group gun (C's gun.throw)
		// 2026-11-27 (owner, on the rows no mod can trigger: "Remove, keep Chain Gang"): body.shield, zip.kick and
		// finisher were mapped here; no mod sends them and their rows and combos are gone
		return id;
	}

	// ---- tags: facts about a blow, never a tool (COMBOS_MASTER 1.4) ------------------------------------
	static bool IsTagRaw(String id)
	{
		static const String tags[] =
		{
			// RSQ Melee
			"hit.heavy", "hit.body", "juggle", "punch.uppercut", "launch", "meteor", "wall", "shield.human",
			"bullet.punch", "butt.knockdown", "catch", "guard",
			"headlock.combo",   // Melee headlock.zs: the Headlock's third blow, a fact about it, not a tool
			// Gun Bonsai VR (every tree)
			// (fist.finisher, fist.explosive, shatter and arc went 2026-11-27 with K.O., Blast Radius, Shatter and Live
			// Wire: no mod sends them; owner: "Remove, keep Chain Gang")
			"crit", "headshot", "backstab", "combo.3", "combo.dempsey",
			"burn", "bloodrush", "berserk.earned", "lucky", "knockdown", "ram", "sever", "staff.spin",
			"boomerang", "slow.burn",
			// QuestSaber
			"stab.lunge", "impale", "crossguard", "barrage", "return.sender", "force.speed",
			"clash",            // the blade-lock shockwave's stagger (zscript.txt ClashWave); Clash Break reads this tag
			// RSQ ShieldSaw
			"cleave.saw", "spartan", "buzz.return", "rev.block", "charge", "dash.bash", "slam.saw", "reflect.saw",
			"backplate",
			// RSQ Whip (crack.stun, crack.marked and yank.heavy went 2026-11-27 with Stun Lock, Snap Kill and Heavy Haul)
			"crack", "pull.punch",
			// RSQ Grapple (scorpion went 2026-11-27 with its row)
			"torn",
			// RSQ Grenade
			"cooked", "skeet", "teeth", "airburst", "hand", "impact",
			// Distance Grab, the rig
			"heavy", "thrown", "empty", "boomerang.gun"
		};
		for (int i = 0; i < tags.Size(); i++) if (tags[i] == id) return true;
		return RS_ScoreRegistry.ToolInGroup(id, "tag");
	}

	// ---- what a tool counts as (the generic chain counts ACTIONS) ----------------------------------------
	static String PrefixRaw(String t)
	{
		int dp = t.IndexOf(".");
		return dp > 0 ? t.Left(dp) : t;
	}

	static String ActionOfRaw(String t)
	{
		String pre = PrefixRaw(t);
		if (pre == "gun" || pre == "glove" || pre == "grenade" || pre == "hook") return pre;
		if (pre == "whip") return "whip";   // the Wide Swing and the Ground Crack are the one action whip (2026-11-27)
		if (pre == "rig") return "rig.draw";
		if (t == "saber.stab") return "saber.cut";
		if (t == "shield.grind" || t == "shield.slam") return "shield.bash";
		return t;
	}

	// ---- which mod delivered it (the chain's breadth) ---------------------------------------------------
	static String ModOfRaw(String t)
	{
		String pre = PrefixRaw(t);
		if (pre == "glove" || pre == "shove" || pre == "guard" || pre == "hadouken" || pre == "swat" || pre == "taunt"
			|| pre == "pound" || pre == "clearout" || pre == "headlock" || t == "grab.hold") return "melee";
		if (pre == "saber" || pre == "force") return "saber";
		if (pre == "shield") return "shield";
		if (pre == "whip") return "whip";
		if (pre == "hook") return "hook";
		if (pre == "grab") return "grab";
		if (pre == "grenade") return "grenade";
		if (pre == "gun") return "gun";
		if (pre == "rig" || pre == "throw") return "rig";
		if (pre == "punch" || pre == "kick" || pre == "blade" || pre == "fatality") return "bd";
		if (pre == "lean") return "slowmo";
		return pre;
	}

	// ---- a guess from the damage type, which the mod's own name for the move replaces --------------------
	static bool GuessRaw(String t)
	{
		String pre = PrefixRaw(t);
		return t == "punch" || t == "kick" || t == "glove" || pre == "gun" || pre == "blade"
			|| t == "whip.crack" || t == "shield.bash" || t == "grenade.frag"
			|| t == "force.push" || t == "grab.throw" || t == "grab.keg" || t == "saber.cut";
	}

	static bool IsMeleeRaw(String t)
	{
		String pre = PrefixRaw(t);
		return pre == "saber" && t != "saber.return" && t != "saber.block" && t != "saber.parry"
			|| pre == "force" && t != "force.pull"
			|| pre == "shield" && t != "shield.block" && t != "shield.perfect" && t != "shield.return"
			|| t == "whip.crack"      // the Whip's Wide Swing (its Ground Crack, whip.ground, deals no blow)
			|| t == "hook.kick"       // the Grapple's kick (its air spike, hook.spike, is an explosion)
			|| pre == "glove" || t == "shove" || t == "guard.release" || t == "pound" || t == "clearout"
			|| t == "headlock.throw" || t == "headlock.slam" || t == "headlock.launch"
			|| t == "grab.swing" || pre == "blade" || t == "punch" || t == "kick" || t == "fatality";
	}

	// does tool t answer to pattern step g (the id part of a step: the conditions are the ledger's)
	static bool InGroupRaw(String t, String g)
	{
		if (g == "any" || t == g) return true;
		String pre = PrefixRaw(t);
		if (pre == g) return true;
		if (g == "melee") return IsMeleeRaw(t);
		if (g == "hands") return t == "kick" || t == "punch" || pre == "glove";
		if (g == "fists") return pre == "glove" || t == "shove" || pre == "guard" || t == "hadouken" || t == "swat"
			|| t == "taunt" || t == "pound" || t == "clearout" || t == "grab.hold" || pre == "headlock";
		if (g == "headlock") return t == "grab.hold" || pre == "headlock";
		if (g == "block") return t == "shield.block" || t == "shield.perfect" || t == "saber.block" || t == "saber.parry";
		if (g == "parry") return t == "saber.parry" || t == "shield.perfect";
		if (g == "return") return t == "saber.return" || t == "shield.return" || t == "hadouken" || t == "swat"
			|| t == "guard.reflect";
		if (g == "throw") return t == "saber.throw" || t == "shield.disc"
			|| t == "headlock.throw" || t == "grab.throw" || t == "grab.keg" || t == "throw.gun";
		if (g == "dodge") return t == "lean";
		if (g == "rig.draw") return pre == "rig";
		return RS_ScoreRegistry.ToolInGroup(t, g);
	}

	// ---- a pattern step: id[@slow][+cond]... -------------------------------------------------------------
	// Answers whether the ledger entry (its tool, its condition bits, its tags) satisfies the step.
	static bool StepMatches(String tool, int cond, String tags, String step)
	{
		let k = Keep();
		if (!k) return StepMatchesRaw(tool, cond, tags, step);
		int r = StepRow(k, step);
		int sb = k.sBits[r];
		if ((sb & SB_VALID) == 0) return false;
		if (!InGroup(tool, k.sId[r])) return false;
		if ((sb & SB_SLOW) != 0 && (cond & RS_ComboLedger.C_SLOW) == 0) return false;
		int need = k.sCond[r];
		if ((cond & need) != need) return false;
		int from = k.sFrom[r], count = k.sCount[r];
		for (int i = 0; i < count; i++) if (!HasTag(tags, k.sWant[from + i])) return false;
		return true;
	}
	static bool StepMatchesRaw(String tool, int cond, String tags, String step)
	{
		String id = step;
		bool wantSlow = false;
		Array<String> want;
		int at = step.IndexOf("@slow");
		if (at >= 0) { wantSlow = true; id = step.Left(at) .. step.Mid(at + 5); }
		Array<String> parts;
		id.Split(parts, "+", TOK_SKIPEMPTY);
		if (parts.Size() == 0) return false;
		id = RS_ScoreRegistry.Trim(parts[0]);
		for (int k = 1; k < parts.Size(); k++) want.Push(RS_ScoreRegistry.Trim(parts[k]));
		if (!InGroup(tool, id)) return false;
		if (wantSlow && !(cond & RS_ComboLedger.C_SLOW)) return false;
		for (int k = 0; k < want.Size(); k++)
		{
			String w = want[k];
			if (w == "air")  { if (!(cond & RS_ComboLedger.C_AIR)) return false; continue; }
			if (w == "pb")   { if (!(cond & RS_ComboLedger.C_PB)) return false; continue; }
			if (w == "head") { if (!(cond & RS_ComboLedger.C_HEAD)) return false; continue; }
			if (!HasTag(tags, w)) return false;
		}
		return true;
	}

	static bool StepIsSlow(String step) { return step.IndexOf("@slow") >= 0; }

	// is `tag` one of the comma-parted words of `tags`: read where it lies, without cutting the text into a list each time
	// (the same answer: a part matches only whole, an empty part never)
	static bool HasTag(String tags, String tag)
	{
		int n = tags.Length(), tl = tag.Length();
		if (n == 0 || tl == 0 || tl > n) return false;
		int from = 0;
		while (from < n)
		{
			int c = tags.IndexOf(",", from);
			if (c < 0) c = n;
			if (c - from == tl && tags.IndexOf(tag, from) == from) return true;
			from = c + 1;
		}
		return false;
	}

	// ---- the victim filter after a pattern ("... | champ"): the facts boost.zs reads, by name ----------------
	static bool VictimIs(Actor v, String filter)
	{
		if (!v) return false;
		if (filter == "") return true;
		return RS_Boost.VictimIs(v, filter);
	}

	// ---- BD22 VR Reloaded's guns, by inflictor and by the gun in the hand that fired (COMBOS_MASTER 1.2) --------
	// A gun outside the table (another weapon set) is plain gun; vanilla Doom's are in it so the rows read on doom2.
	static String GunClassOfRaw(String weapon)
	{
		if (weapon.Left(8) ~== "RSQ_Off_") weapon = weapon.Mid(8);   // the off-hand twins are subclasses named RSQ_Off_<Gun>
		// the weapon sets (weaponsets/: WoS_Reloaded RSQWS_, GNRC_Reloaded RSQGW_; 2026-12-05): their guns by class, so the
		// gun rows read with them as they do with BD22 VR's and vanilla's (they were plain "gun")
		if (weapon.Left(6) ~== "RSQWS_" || weapon.Left(6) ~== "RSQGW_")
		{
			String g = weapon.Mid(6);
			if (g ~== "Beretta" || g ~== "1911") return "gun.pistol";
			if (g ~== "Riotgun" || g ~== "Coachgun" || g ~== "DoubleSG") return "gun.shotgun";
			if (g ~== "MP40" || g ~== "MachineRifle" || g ~== "ARifle" || g ~== "Minigun") return "gun.rifle";
			if (g ~== "SaturnV" || g ~== "Rlauncher") return "gun.explosive";
			if (g ~== "NovaRifle" || g ~== "TITAN" || g ~== "PlasRifle" || g ~== "BFG9K") return "gun.energy";
			return "";
		}
		// Vanilla+ (weaponsets/VanillaPlus, RSVP_): its Vanilla guns (Doom's) and its Vanilla+ set
		if (weapon.Left(5) ~== "RSVP_")
		{
			String g = weapon.Mid(5);
			if (g ~== "Pistol" || g ~== "M4A3" || g ~== "Pistolet" || g ~== "PistoletBlue" || g ~== "Moonlight" || g ~== "Sunset" || g ~== "ColaRevolver") return "gun.pistol";
			if (g ~== "Shotgun" || g ~== "SuperShotgun" || g ~== "Steelgun" || g ~== "ShotgunPlus" || g ~== "SSGPlus" || g ~== "QuadSuper" || g ~== "AssaultShotgun") return "gun.shotgun";
			if (g ~== "Chaingun" || g ~== "ChaingunPlus" || g ~== "MachineGun" || g ~== "RotaryGun" || g ~== "Rifle" || g ~== "M16" || g ~== "SMG" || g ~== "Tec9") return "gun.rifle";
			if (g ~== "RocketLauncher" || g ~== "LauncherPlus" || g ~== "RPG" || g ~== "RotaryLauncher") return "gun.explosive";
			if (g ~== "PlasmaRifle" || g ~== "PlasmaPlus" || g ~== "PlasmaRifleBlue" || g ~== "PlasmaCarbine" || g ~== "Bolter" || g ~== "Railgun"
				|| g ~== "BFG9000" || g ~== "BFGPlus" || g ~== "BFG10K" || g ~== "BFGRifle" || g ~== "Unmaker") return "gun.energy";
			if (g ~== "Flamer" || g ~== "Flamethrower") return "gun.fire";
			return "";
		}
		if (weapon ~== "BrutalPistol" || weapon ~== "BrutalRevolver" || weapon ~== "Revolver" || weapon ~== "Pistol") return "gun.pistol";
		if (weapon ~== "Shot_Gun" || weapon ~== "SSG" || weapon ~== "AssaultShotgun" || weapon ~== "Shotgun" || weapon ~== "SuperShotgun") return "gun.shotgun";
		if (weapon ~== "Rifle" || weapon ~== "Machinegun" || weapon ~== "BrutalSMG" || weapon ~== "MiniGun" || weapon ~== "Sniper" || weapon ~== "Chaingun") return "gun.rifle";
		if (weapon ~== "Rocket_Launcher" || weapon ~== "GrenadeLauncher" || weapon ~== "NukeLauncher" || weapon ~== "RocketLauncher") return "gun.explosive";
		if (weapon ~== "Plasma_Gun" || weapon ~== "RailGun" || weapon ~== "BIG_FUCKING_GUN" || weapon ~== "BFG10k" || weapon ~== "Unmaker"
			|| weapon ~== "PlasmaRifle" || weapon ~== "BFG9000") return "gun.energy";
		if (weapon ~== "Flamethrower2") return "gun.fire";
		return "";
	}

	// the missiles that name their gun on their own
	static String GunClassOfMissileRaw(String icn)
	{
		// the weapon sets' own rounds (2026-12-05)
		if (icn.Left(6) ~== "RSQWS_" || icn.Left(6) ~== "RSQGW_")
		{
			String m = icn.Mid(6);
			if (m ~== "SaturnRocket" || m ~== "SaturnTracer" || m ~== "Rocket2" || m ~== "Grenade2") return "gun.explosive";
			if (m ~== "Plasma" || m ~== "PlasmaShot" || m ~== "NovaBall" || m ~== "Nova" || m ~== "HyperNova" || m ~== "RotaryPlasma") return "gun.energy";
			return "";
		}
		if (icn ~== "RSQ_M203Grenade") return "gun.explosive";
		// Vanilla+'s own rounds (weaponsets/VanillaPlus, RSVP_)
		if (icn ~== "RSVP_LauncherGrenade" || icn ~== "RSVP_HomingRocket") return "gun.explosive";
		if (icn ~== "RSVP_BolterBolt" || icn ~== "RSVP_UnmakerBolt" || icn ~== "RSVP_BFGBallHeavy") return "gun.energy";
		if (icn ~== "RSVP_FlameShot" || icn ~== "RSVP_NapalmShot") return "gun.fire";   // the Maschine Rifle's underbarrel round (WoS_Reloaded)
		if (icn.Left(6) ~== "Rocket" || icn ~== "VanillaCyberRocket" || icn ~== "ShortGrenade" || icn ~== "GrenadeMissile" || icn.Left(7) ~== "Nuclear" || icn ~== "SpawnedExplosionNuke") return "gun.explosive";
		if (icn.Left(10) ~== "PlasmaBall" || icn.Left(3) ~== "BFG" || icn.Left(7) ~== "Railgun" || icn.Left(7) ~== "Unmaker") return "gun.energy";
		if (icn.Left(12) ~== "Flamethrower" || icn.Left(7) ~== "Burning") return "gun.fire";
		return "";
	}

	static String GunClass(Actor inf, Actor src)
	{
		if (inf && inf.bMissile)
		{
			let k = Keep();
			String missileGun;
			if (k) { int gunRow = InfRow(k, inf.GetClassName()); missileGun = k.cGun[gunRow]; }   // the class's row (TOOLS AND TAGS AS NUMBERS, above)
			else { String icn = inf.GetClassName(); missileGun = GunClassOfMissileRaw(icn); }
			if (missileGun != "") return missileGun;
		}
		let p = src ? src.player : null;
		if (!p) return "gun";
		// a hitscan is this tic: the buttons say which hand (BT_OFFHANDATTACK alone: the off hand's gun)
		int b = p.cmd.buttons;
		bool off = (b & BT_OFFHANDATTACK) && !(b & BT_ATTACK);
		Weapon w = off ? p.OffhandWeapon : p.ReadyWeapon;
		if (!w) w = p.ReadyWeapon;
		String g = "";
		if (w) g = GunClassOfName(w.GetClassName());
		return g != "" ? g : "gun";
	}

	// ---- what struck, for a blow a player dealt (src) to a monster (v) ----------------------------------------
	// The melee family's facts (melee.zs, measured there), read for every blow and not only the killing one;
	// the kill reads its own tool back out of the ledger (RS_Melee.KindOf).
	static String Classify(Actor v, Actor inf, Actor src, Name dt, int flags)
	{
		// the inflictor's class row (TOOLS AND TAGS AS NUMBERS, above): which of the names below it bears, as a number
		int ik = IK_NONE, fam = 0;
		if (inf)
		{
			let k = Keep();
			if (k) { int kindRow = InfRow(k, inf.GetClassName()); int row = k.cKind[kindRow]; ik = row & IK_MAIN; fam = row & (IK_SAW | IK_AXE); }
			else return ClassifyRaw(v, inf, src, dt, flags);
		}
		int pn = src.PlayerNumber();
		if (ik == IK_DISC) return "shield.disc";
		if (ik == IK_THROWN) return "saber.throw";
		if (ik == IK_FORCE)
		{
			// the Force item: its push lands as 'Saber', its choke, slam and jump landing as 'Force' (QuestSaber
			// Push / GripTick / SlamTick / LandSlam). The choke carries DMG_NO_PAIN; the landing has the shape of a
			// landing (melee.zs LandingShape); the rest is a flung body's slam.
			if (dt != 'Force') return "force.push";
			if (flags & DMG_NO_PAIN) return "force.grip";
			if (RS_Melee.LandingShape(src, v)) return "force.jump";
			return "force.slam";
		}
		if (ik == IK_BOLT) return "saber.return";
		// RSQ Whip: its own damage type. Since 2026-11-27 the one blow it deals is the Wide Swing, from the pawn (the
		// flail, a swung monster as the inflictor, is gone)
		if (dt == 'Whip') return "whip.crack";
		// RSQ Grenade's blasts (and BD22 VR's hand grenade, which the Grenade stands down for): one throw, one tool
		if (ik == IK_GNFRAG) return "grenade.frag";
		if (ik == IK_GNCLUSTER) return "grenade.cluster";
		if (ik == IK_GNFIRE) return "grenade.fire";
		// RSQ GRAPPLE'S TWO BLOWS (2026-11-27; owner: "New rows for new moves"). The six old questions here (whipped,
		// landing, struck, hook.dealing, hooked, hooked.by) are gone: the Grapple answers only names that start "g2.".
		//   the kick: a 'Melee' blow from the pawn, which the Grapple notes on the monster's record before it lands
		//   ("g2.kicked" this tic, "g2.by" this player). Asked only for a blow that could be one.
		//   the air spike: it deals no damage itself; the blow is RSQ Grenade's explosion where it lands, by class name.
		if (dt == 'Melee' && inf == src && RS_Grapple.KickNow(v, pn)) return "hook.kick";
		if (ik == IK_NEON) return "hook.spike";
		bool shot = inf && (inf.bIsPuff || inf.bMissile);
		// A PUNCH OF RSQ MELEE'S, read first (11-09): a glove (RSQ_Glove / RSQ_GloveOff) is a Weapon dealing 'Melee' with
		// itself as the inflictor, which the thrown-gun test below also matches, so until 11-09 every glove punch was read
		// as a thrown gun and the punch rows (Shoryuken, Textbook, Knockdown...) never saw one. Since 11-09 any other
		// fist's punch (Brutal Doom's, Doom's Fist, an empty hand) lands through Melee's RSQ_GloveFist, read here the same.
		if (RS_Melee.IsGlove(inf)) return GloveKind(inf);
		// a gun thrown by hand (sheet C7): the Tactical Rig's flight, or a floor gun thrown with Distance Grab, strikes
		// as 'Melee' with the weapon itself as the inflictor -- no punch
		if (dt == 'Melee' && inf && inf != src && inf is "Weapon") return "throw.gun";
		// a live monster thrown by hand (sheet S8, B S13): out of the Headlock (RSQ Melee's own toss, or Distance Grab
		// carrying it), striking something -- or itself, its own landing -- as 'Melee' with the body as the inflictor
		if (dt == 'Melee' && inf && inf != src && inf.bIsMonster && inf.health > 0) return "headlock.throw";
		if (dt == 'Melee' && !inf && RS_Physical.AskGrab("throw.by", v) == pn) return "headlock.throw";   // its own landing, Distance Grab carrying it
		// a THROWN KEG: an explosive thrown with Distance Grab (a barrel), its blast -- or a barrel down the chain it set off
		// (Distance Grab's "throw.blast"). Until 11-09 nothing named it, so the combos Hot Seat, Aftershock and Demolition
		// (grab.keg) could never fire: the blast read as a plain grab.throw.
		if (inf && inf != src && !inf.bIsPuff && RS_Physical.AskGrab("throw.by", inf) == pn && RS_Physical.AskGrab("throw.blast", inf) == 1) return "grab.keg";
		// a thing thrown with Distance Grab (an object)
		if (inf && inf != src && !inf.bIsPuff && RS_Physical.AskGrab("throw.by", inf) == pn) return "grab.throw";
		// a shot sent back: turned by the shield (a fresh puff or missile of the shield's), or a monster's missile now
		// yours (the saber, the Force; a Hadouken or Swat is narrowed by Melee's "returned.by" when it answers)
		if (shot && inf != src && (RS_Melee.AskShield("returned", inf) >= 0 || RS_Melee.AskShield("returned", v) >= 0)) return "shield.return";
		// [11-09 melee expansion] RSQ Melee's returned BULLET is a round of its own (RSQML_Round, fired as the player's), never
		// born of a monster: it read as a gun shot. Melee names the hand that sent it back.
		if (inf && inf.bMissile && ik == IK_MLROUND)
		{
			int rb = RS_Svc.Int(RS_Svc.MELEE, "returned.by", 0, inf);
			if (rb == 0) return "hadouken";
			if (rb == 1) return "swat";
		}
		if (inf && inf.bMissile && RS_ScoreShots.BornOfMonster(inf))
		{
			int by = RS_Svc.Int(RS_Svc.MELEE, "returned.by", 0, inf);
			if (by == 0) return "hadouken";
			if (by == 1) return "swat";
			if (by == 2) return "guard.reflect";
			if (by == 3) return "swat.aside";   // [11-09] an open palm knocked it aside (Melee's plain swat): Swatted (rows_melee2.zs)
			return "saber.return";
		}
		if (dt == 'Fatality') return "fatality";
		if (dt == 'Saber') return "saber.cut";
		if (inf == src && RS_Melee.ShieldInHand(src) && (dt == 'Melee' || dt == 'Saw')) return dt == 'Saw' ? "shield.grind" : "shield.bash";
		if (dt == 'Saw' || dt == 'Cut')
		{
			if (fam == IK_SAW) return "blade.saw";
			if (fam == IK_AXE) return "blade.axe";
			return "blade";
		}
		// a missile is never a kick (BD22's Grenade Launcher's bouncing round carries DamageType Kick)
		if ((dt == 'Kick' || dt == 'HeadKick' || dt == 'Stomp') && !(inf && inf.bMissile)) return "kick";
		// (2026-11-27, rig check round 2 Score #77) Doom's chainsaw: its blow is a 'Melee' hitscan with a puff, as a punch's
		// is, so it read as a punch and Rip and Tear (blade.saw) never paid. The weapon in the hand that fired says saw.
		if (inf && inf.bIsPuff && SawInHand(src)) return "blade.saw";   // Brutal Doom 22's Chainsaw: a 'Bullet' hitscan (owner's load order, 2026-11-27 17:17)
		if (dt == 'Melee' || dt == 'ExtremePunches') return "punch";
		// a shot. Inside Quick Draw's window after a holster draw of the hand that fired, it is the draw's.
		int hand = RS_Physical.FiringHand(src);
		int t = RS_Physical.AskRig("rig.drawtic", src, hand);
		if (t >= 0 && level.maptime - t <= RS_Bonus_QuickDraw.WINDOW) return "rig.draw";
		return GunClass(inf, src);
	}

	// (2026-11-27) is the weapon in the hand that fired this tic Doom's Chainsaw (or one made from it)? By the buttons, as
	// GunClass reads the hand; a blow with no hand's button down reads the main hand's weapon.
	// the same rules read from the class's letters (used only if the keep is not there)
	static String ClassifyRaw(Actor v, Actor inf, Actor src, Name dt, int flags)
	{
		String icn = "";
		if (inf) icn = inf.GetClassName();
		int pn = src.PlayerNumber();
		if (icn ~== "SSQ_Disc") return "shield.disc";
		if (icn ~== "UBQS_Thrown") return "saber.throw";
		if (icn ~== "UBQS_Force")
		{
			// the Force item: its push lands as 'Saber', its choke, slam and jump landing as 'Force' (QuestSaber
			// Push / GripTick / SlamTick / LandSlam). The choke carries DMG_NO_PAIN; the landing has the shape of a
			// landing (melee.zs LandingShape); the rest is a flung body's slam.
			if (dt != 'Force') return "force.push";
			if (flags & DMG_NO_PAIN) return "force.grip";
			if (RS_Melee.LandingShape(src, v)) return "force.jump";
			return "force.slam";
		}
		if (icn ~== "UBQS_Bolt" || icn ~== "UBQS_RemoteBolt") return "saber.return";
		// RSQ Whip: its own damage type. Since 2026-11-27 the one blow it deals is the Wide Swing, from the pawn (the
		// flail, a swung monster as the inflictor, is gone)
		if (dt == 'Whip') return "whip.crack";
		// RSQ Grenade's blasts (and BD22 VR's hand grenade, which the Grenade stands down for): one throw, one tool
		if (icn ~== "RSQGN_Thrown" || icn ~== "RSQGN_HandBlast" || icn ~== "HandGrenade" || icn ~== "FragGrenadeExplosion") return "grenade.frag";
		if (icn ~== "RSQGN_Bomblet") return "grenade.cluster";
		if (icn ~== "RSQGN_FireField") return "grenade.fire";
		// RSQ GRAPPLE'S TWO BLOWS (2026-11-27; owner: "New rows for new moves"). The six old questions here (whipped,
		// landing, struck, hook.dealing, hooked, hooked.by) are gone: the Grapple answers only names that start "g2.".
		//   the kick: a 'Melee' blow from the pawn, which the Grapple notes on the monster's record before it lands
		//   ("g2.kicked" this tic, "g2.by" this player). Asked only for a blow that could be one.
		//   the air spike: it deals no damage itself; the blow is RSQ Grenade's explosion where it lands, by class name.
		if (dt == 'Melee' && inf == src && RS_Grapple.KickNow(v, pn)) return "hook.kick";
		if (icn ~== "RSQGN_NeonSpike") return "hook.spike";
		bool shot = inf && (inf.bIsPuff || inf.bMissile);
		// A PUNCH OF RSQ MELEE'S, read first (11-09): a glove (RSQ_Glove / RSQ_GloveOff) is a Weapon dealing 'Melee' with
		// itself as the inflictor, which the thrown-gun test below also matches, so until 11-09 every glove punch was read
		// as a thrown gun and the punch rows (Shoryuken, Textbook, Knockdown...) never saw one. Since 11-09 any other
		// fist's punch (Brutal Doom's, Doom's Fist, an empty hand) lands through Melee's RSQ_GloveFist, read here the same.
		if (RS_Melee.IsGlove(inf)) return GloveKind(inf);
		// a gun thrown by hand (sheet C7): the Tactical Rig's flight, or a floor gun thrown with Distance Grab, strikes
		// as 'Melee' with the weapon itself as the inflictor -- no punch
		if (dt == 'Melee' && inf && inf != src && inf is "Weapon") return "throw.gun";
		// a live monster thrown by hand (sheet S8, B S13): out of the Headlock (RSQ Melee's own toss, or Distance Grab
		// carrying it), striking something -- or itself, its own landing -- as 'Melee' with the body as the inflictor
		if (dt == 'Melee' && inf && inf != src && inf.bIsMonster && inf.health > 0) return "headlock.throw";
		if (dt == 'Melee' && !inf && RS_Physical.AskGrab("throw.by", v) == pn) return "headlock.throw";   // its own landing, Distance Grab carrying it
		// a THROWN KEG: an explosive thrown with Distance Grab (a barrel), its blast -- or a barrel down the chain it set off
		// (Distance Grab's "throw.blast"). Until 11-09 nothing named it, so the combos Hot Seat, Aftershock and Demolition
		// (grab.keg) could never fire: the blast read as a plain grab.throw.
		if (inf && inf != src && !inf.bIsPuff && RS_Physical.AskGrab("throw.by", inf) == pn && RS_Physical.AskGrab("throw.blast", inf) == 1) return "grab.keg";
		// a thing thrown with Distance Grab (an object)
		if (inf && inf != src && !inf.bIsPuff && RS_Physical.AskGrab("throw.by", inf) == pn) return "grab.throw";
		// a shot sent back: turned by the shield (a fresh puff or missile of the shield's), or a monster's missile now
		// yours (the saber, the Force; a Hadouken or Swat is narrowed by Melee's "returned.by" when it answers)
		if (shot && inf != src && (RS_Melee.AskShield("returned", inf) >= 0 || RS_Melee.AskShield("returned", v) >= 0)) return "shield.return";
		// [11-09 melee expansion] RSQ Melee's returned BULLET is a round of its own (RSQML_Round, fired as the player's), never
		// born of a monster: it read as a gun shot. Melee names the hand that sent it back.
		if (inf && inf.bMissile && icn ~== "RSQML_Round")
		{
			int rb = RS_Svc.Int(RS_Svc.MELEE, "returned.by", 0, inf);
			if (rb == 0) return "hadouken";
			if (rb == 1) return "swat";
		}
		if (inf && inf.bMissile && RS_ScoreShots.BornOfMonster(inf))
		{
			int by = RS_Svc.Int(RS_Svc.MELEE, "returned.by", 0, inf);
			if (by == 0) return "hadouken";
			if (by == 1) return "swat";
			if (by == 2) return "guard.reflect";
			if (by == 3) return "swat.aside";   // [11-09] an open palm knocked it aside (Melee's plain swat): Swatted (rows_melee2.zs)
			return "saber.return";
		}
		if (dt == 'Fatality') return "fatality";
		if (dt == 'Saber') return "saber.cut";
		if (inf == src && RS_Melee.ShieldInHand(src) && (dt == 'Melee' || dt == 'Saw')) return dt == 'Saw' ? "shield.grind" : "shield.bash";
		if (dt == 'Saw' || dt == 'Cut')
		{
			if (icn.Left(8) ~== "SSawPuff" || icn.Left(9) ~== "SawDamage") return "blade.saw";
			if (icn.Left(9) ~== "AxeAttack" || icn ~== "AxePuffs" || icn.Left(10) ~== "ThrowedAxe") return "blade.axe";
			return "blade";
		}
		// a missile is never a kick (BD22's Grenade Launcher's bouncing round carries DamageType Kick)
		if ((dt == 'Kick' || dt == 'HeadKick' || dt == 'Stomp') && !(inf && inf.bMissile)) return "kick";
		// (2026-11-27, rig check round 2 Score #77) Doom's chainsaw: its blow is a 'Melee' hitscan with a puff, as a punch's
		// is, so it read as a punch and Rip and Tear (blade.saw) never paid. The weapon in the hand that fired says saw.
		if (inf && inf.bIsPuff && SawInHand(src)) return "blade.saw";   // Brutal Doom 22's Chainsaw: a 'Bullet' hitscan (owner's load order, 2026-11-27 17:17)
		if (dt == 'Melee' || dt == 'ExtremePunches') return "punch";
		// a shot. Inside Quick Draw's window after a holster draw of the hand that fired, it is the draw's.
		int hand = RS_Physical.FiringHand(src);
		int t = RS_Physical.AskRig("rig.drawtic", src, hand);
		if (t >= 0 && level.maptime - t <= RS_Bonus_QuickDraw.WINDOW) return "rig.draw";
		return GunClass(inf, src);
	}

	// (2026-11-27) is the weapon in the hand that fired this tic Doom's Chainsaw (or one made from it)? By the buttons, as
	// GunClass reads the hand; a blow with no hand's button down reads the main hand's weapon.
	static bool SawInHand(Actor src)
	{
		let p = src ? src.player : null;
		if (!p) return false;
		int b = p.cmd.buttons;
		bool off = (b & BT_OFFHANDATTACK) && !(b & BT_ATTACK);
		Weapon w = off ? p.OffhandWeapon : p.ReadyWeapon;
		if (!w) w = p.ReadyWeapon;
		if (!w) return false;
		if (w is "Chainsaw") return true;
		// Brutal Doom 22's own chainsaw (actors/Weapons/Saw.dec "Chain_saw", by name: Score loads without it): A_Saw and
		// A_CustomPunch with SSawPuff puffs, the weapon the owner's game has (BD22 replaces Doom's Chainsaw pickup)
		for (class<Object> c = w.GetClass(); c; c = c.GetParentClass()) if (c.GetClassName() == 'Chain_saw') return true;
		return false;
	}

	// the glove's punch, by kind when RSQ Melee answers it (RSQML_Service "punch.kind": 0 jab, 1 hook, 2 uppercut)
	static String GloveKind(Actor glove)
	{
		int k = RS_Svc.Int(RS_Svc.MELEE, "punch.kind", 0, glove);
		if (k == 0) return "glove.jab";
		if (k == 1) return "glove.hook";
		if (k == 2) return "glove.upper";
		return "glove";
	}
}
