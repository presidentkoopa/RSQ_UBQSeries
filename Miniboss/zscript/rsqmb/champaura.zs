// CHAMPION AURA (owner-approved look 2026-12-14; Champion Aura, rsqmb_champ_aura, default on). A boosted legendary
// champion -- a LegenDoom (Lite) legendary that is also one of Mikk-'s Champions with its powers on (its controller set up
// and not dormant; the same champion RSQ VisualRewards' gold reads as "a legendary champion") -- stands on a pixel aura
// ring in its color, and a short pixel burst in its color goes off when its powers come on and when it uses its special
// attack (it enters its own "Missile" state, by name). Fake glow only: additive sprites, no dynamic light. Black is a
// shadow, drawn normal (lab/fx_lab/STYLE.md rule 8). Art: tools/gen_champ_aura.py (CXR1-4 the ring, CXB1-4 the burst;
// frame letter = Champions' color order).
//   One ring actor per champion, made by RSQMB_ChampAuraHandler (a look every 8 tics through Champions' controllers); it
//   follows its champion every tic (moved with interpolation from Prev), turns slowly and pulses through its four
//   drawings, and is gone when the champion dies or is removed. Farther than NEAR from every player it is hidden and
//   parked (no follow, no burst; it looks again every 8 tics). Off: every ring goes and nothing is made. Champions' own
//   colors, particles and icons are untouched.
class RSQMB_ChampAuraHandler : EventHandler
{
	Array<RSQMB_ChampAura> auras;
	// THE CHAMPIONS THAT ARE AWAKE (rebuild lane 2026-12-22). Each says so itself, once, as its powers come on
	// (champions/baseclass.txt, setup). The look below walked every thinker of the map for them, 17 times a second.
	// walked: the one walk, for a save from before this, whose champions woke without a word.
	Array<champion_BaseController> awake;
	bool walked;
	static void Woke(champion_BaseController c)
	{
		let h = RSQMB_ChampAuraHandler(RSQMB_CvKeep.Handler("RSQMB_ChampAuraHandler"));
		if (h && h.awake.Find(c) == h.awake.Size()) h.awake.Push(c);
	}

	static bool NearPlayer(Actor m, double dist)
	{
		for (int p = 0; p < MAXPLAYERS; ++p)
			if (playeringame[p] && players[p].mo && m.Distance3D(players[p].mo) <= dist) return true;
		return false;
	}

	static int ColorOf(Thinker c)
	{
		static const String names[] = { "DarkRed", "Red", "Orange", "Yellow", "DarkGreen", "Green", "Cyan", "Blue", "Indigo",
			"Violet", "Pink", "Black", "Grey", "White", "Bronze", "Silver", "Gold" };
		String cn = c.GetClassName();
		for (int i = 0; i < 17; ++i) if (cn ~== ("champion_" .. names[i] .. "Controller")) return i;
		return 13;
	}

	bool Has(Actor m)
	{
		for (int i = 0; i < auras.Size(); ++i) if (auras[i] && auras[i].champ == m) return true;
		return false;
	}

	override void WorldTick()
	{
		if (level.maptime % 2 != 1) return;   // (2026-12-16: every 2 tics, was 8, so the ring is under a risen thrall as its beam shows it)
		for (int i = auras.Size() - 1; i >= 0; --i) if (!auras[i]) auras.Delete(i);
		if (!rsqmb_champ_aura)
		{
			for (int i = 0; i < auras.Size(); ++i) if (auras[i]) auras[i].Destroy();
			auras.Clear();
			return;
		}
		Name ln = 'LDLegendaryMonsterToken', kn = 'champion_CloneToken';
		class<Inventory> ldt = ln;
		class<Inventory> clone = kn;
		if (!ldt) return;
		if (!walked)
		{
			walked = true;
			let it = ThinkerIterator.Create("champion_BaseController", Thinker.STAT_DEFAULT);
			champion_BaseController w;
			while (w = champion_BaseController(it.Next())) if (w.setup && awake.Find(w) == awake.Size()) awake.Push(w);
		}
		for (int i = 0; i < awake.Size(); ++i)
		{
			let c = awake[i];
			if (!c) { awake.Delete(i); --i; continue; }
			Actor m = c.champion;
			if (!m || m.health <= 0 || !c.setup || c.ld_dormant) continue;
			if (!m.FindInventory(ldt) || (clone && m.FindInventory(clone)) || Has(m)) continue;
			let a = RSQMB_ChampAura.Make(m, ColorOf(c));
			if (a) auras.Push(a);
		}
	}
}

class RSQMB_ChampAura : Actor
{
	const NEAR = 2048;
	const SPIN = 1.2;          // degrees a tic
	Actor champ;
	int col, age, lookAt, burstAt;
	bool parked;
	State lastSt, missile;
	SpriteID r1, r2, r3, r4;

	Default
	{
		+NOINTERACTION; +NOBLOCKMAP; +NOGRAVITY; +FLATSPRITE; +BRIGHT; +NOTONAUTOMAP; +DONTSPLASH;
		RenderStyle "Add";
		Alpha 0.9;
		Radius 1; Height 1;
	}
	States { Spawn: CXR1 A -1; CXR2 A -1; CXR3 A -1; CXR4 A -1; Stop; }

	static double SizeFor(Actor m) { return clamp(m.radius / 20.0, 0.8, 2.6); }

	static RSQMB_ChampAura Make(Actor m, int col)
	{
		let a = RSQMB_ChampAura(Spawn("RSQMB_ChampAura", (m.pos.xy, m.floorz + 1), NO_REPLACE));
		if (!a) return null;
		a.champ = m;
		a.col = clamp(col, 0, 16);
		a.frame = a.col;
		a.r1 = GetSpriteIndex('CXR1'); a.r2 = GetSpriteIndex('CXR2'); a.r3 = GetSpriteIndex('CXR3'); a.r4 = GetSpriteIndex('CXR4');
		a.sprite = a.r2;
		double k = SizeFor(m);
		a.scale = (k, k);
		a.angle = frandom[RSQMBaura](0, 360);
		if (a.col == 11) a.A_SetRenderStyle(1.0, STYLE_Normal);     // Black: a shadow, not a light
		a.missile = m.FindState("Missile");
		a.lastSt = m.CurState;
		a.parked = !RSQMB_ChampAuraHandler.NearPlayer(m, NEAR);
		a.bInvisible = a.parked;
		a.lookAt = 8;
		if (!a.parked) { RSQMB_ChampBurst.Make(m, a.col); a.burstAt = 24; }     // its powers came on
		return a;
	}

	override void Tick()
	{
		if (!champ || champ.health <= 0) { Destroy(); return; }
		if (isFrozen()) return;
		age++;
		if (age >= lookAt)
		{
			lookAt = age + 8;
			bool far = !RSQMB_ChampAuraHandler.NearPlayer(champ, NEAR);
			if (far != parked)
			{
				parked = far;
				bInvisible = far;
				if (!far) SetOrigin((champ.pos.xy, champ.floorz + 1), false);    // back in range: no streak from where it was parked
			}
		}
		if (parked) { lastSt = champ.CurState; return; }
		Prev = pos;
		SetOrigin((champ.pos.xy, champ.floorz + 1), true);
		angle += SPIN;
		int ph = (age >> 2) & 3;
		sprite = ph == 0 ? r1 : (ph == 1 ? r2 : (ph == 2 ? r3 : r4));
		// THE POWER: it enters its special attack ("Missile", by name); a burst at most every 24 tics
		if (champ.CurState != lastSt)
		{
			if (missile && age >= burstAt && champ.InStateSequence(champ.CurState, missile) && !(lastSt && champ.InStateSequence(lastSt, missile)))
			{
				RSQMB_ChampBurst.Make(champ, col);
				burstAt = age + 24;
			}
			lastSt = champ.CurState;
		}
	}
}

// the burst: four drawings, 2, 3, 4 and 5 tics (STYLE.md rule 6), at the champion's middle, where it was
class RSQMB_ChampBurst : Actor
{
	int age;
	SpriteID b1, b2, b3, b4;
	Default
	{
		+NOINTERACTION; +NOBLOCKMAP; +NOGRAVITY; +BRIGHT; +NOTONAUTOMAP; +DONTSPLASH;
		RenderStyle "Add";
		Radius 1; Height 1;
	}
	States { Spawn: CXB1 A -1; CXB2 A -1; CXB3 A -1; CXB4 A -1; Stop; }

	static void Make(Actor m, int col)
	{
		let bu = RSQMB_ChampBurst(Spawn("RSQMB_ChampBurst", m.pos + (0, 0, m.height * 0.5), NO_REPLACE));
		if (!bu) return;
		bu.frame = clamp(col, 0, 16);
		bu.b1 = GetSpriteIndex('CXB1'); bu.b2 = GetSpriteIndex('CXB2'); bu.b3 = GetSpriteIndex('CXB3'); bu.b4 = GetSpriteIndex('CXB4');
		bu.sprite = bu.b1;
		double k = RSQMB_ChampAura.SizeFor(m);
		bu.scale = (k, k);
		if (col == 11) bu.A_SetRenderStyle(1.0, STYLE_Normal);
	}

	override void Tick()
	{
		if (isFrozen()) return;
		age++;
		if (age > 14) { Destroy(); return; }
		sprite = age <= 2 ? b1 : (age <= 5 ? b2 : (age <= 9 ? b3 : b4));
	}
}
