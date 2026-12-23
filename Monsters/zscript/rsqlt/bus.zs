// RSQ Monsters Tier Looks (was RSQ Monsters Tier Looks): THE RS SPRITE BUS -- a number per monster, read by its tier shader.
//
// Stock QZD 17.3 has no per-actor shader uniform. But a sprite's own geometry reaches the shader: the handler leans each
// monster it owns by (1 + code) x 0.15 degrees (+ROLLSPRITE, with +STRETCHPIXELS so its size does not change), and the
// tier shader measures that lean back from its own sprite (shaders_src/common.glsl RS_BusDecode). Codes 0..14; the side
// of the lean carries Arcade Finish and half a step more carries Channel Debug; at most 2.33 degrees about the feet.
// A monster not owned leans 0: the shared look exactly as before.
//
// One owner: this handler. The hit flash writes through it. It owns only living tier monsters (RSQ Monsters' "tier"
// 2..13) drawn plainly within BUS_RANGE of a player (the BUS_MAX nearest when BUS_MAX > 0), and takes one only while its
// frame carries a tier material (FrameTier: RSQ Monsters' painted art), so a Colourful Hell body, an EX boss or a kit
// monster with no painted art is never leaned and keeps the stencil hit flash. It lets go of a monster:
//   - when it dies (its roll and flags put back; dead frames are drawn stock anyway),
//   - when anything else changes its roll or its +ROLLSPRITE (Distance Grab, Melee, RS_Zombieman...): the other mod wins,
//     and the bus keeps its hands off that monster for BUS_YIELD tics,
//   - when it falls out of the nearest set, a switch goes off, or the map ends.
// +INTERPOLATEANGLES is held off while owned: an interpolated roll would land between two codes for a frame
// (hw_sprites.cpp:917-920 interpolates angles only with that flag).
// Every field is saved with the game; a save taken mid-flash loads mid-flash.

class RSQLT_BusMon play
{
	Actor mo;
	bool gone;              // taken out of the handler's list (its monster was removed): BusFind never answers with it
	int tier;               // 2..13 on the ladder, else 0
	int tierAt;             // the tic the tier was last asked
	bool owned;
	bool oRollSprite, oStretch, oInterp;
	double oRoll;
	double sRoll;           // the roll the bus wrote last
	int yieldUntil;         // another mod rolled it: hands off until this tic
	int phase;              // Own Clock: 0..3
	State painSt;           // Red: its Pain state, looked up once
	bool painLooked;
	bool raged;             // Red: half health or hurt into pain (RSQ Monsters' Rage rule, RS_BDTier.zs:323)
	bool wasDead, rose;     // Abyss: it died and came back (its second life)
	int lastHealth;
	int healUntil;          // Brown: a heal it gave just went out
	bool flashOn;
	int flashStart, flashKind;
	double flashZ;          // where it was hit, 0 feet .. 1 top; -1 not known
	bool wipeOn;
	int wipeStart, wipeStamp;
	int code;
	bool want;              // picked by this round of BusSelect
	transient State tellSt; // the state its attack tell was last worked out for (BusState), and the answer
	transient bool tellOn;
}

extend class RSQLT_Handler
{
	// (its constants and its list, bus, are in RSQLT_Handler itself: zscript/rsqlt_handler.zs)

	bool BusOn()
	{
		return rsqlt_on && rsqlt_x_bus;
	}

	static bool CustomShaders()
	{
		let c = RSQMN_CvKeep.Find('gl_customshader');
		return !c || c.GetBool();
	}

	// the tier switch of ladder tier t (2..13)
	static bool TierOn(int t)
	{
		switch (t)
		{
			case 2:  return rsqlt_t_green;
			case 3:  return rsqlt_t_blue;
			case 4:  return rsqlt_t_purple;
			case 5:  return rsqlt_t_cyan;
			case 6:  return rsqlt_t_brown;
			case 7:  return rsqlt_t_yellow;
			case 8:  return rsqlt_t_fireblu;
			case 9:  return rsqlt_t_gray;
			case 10: return rsqlt_t_red;
			case 11: return rsqlt_t_abyss;
			case 12: return rsqlt_t_black;
			case 13: return rsqlt_t_white;
		}
		return false;
	}

	// HIT AND LOOK BY POINTER (work order item 5; codereads/Monsters.md step 4). Every hit on a monster searched this list
	// of every monster for it. Now: the one found last is tried first (a blast's pellets strike the same body), then
	// the pointer its kit holds (RS_BDKit.busRef: a Brutal Doom monster's own item, the one place the engine lets a
	// monster point at something), and only then the list. An answer is used only if it still names this monster.
	private transient RSQLT_BusMon busLast;
	RSQLT_BusMon BusFind(Actor mo)
	{
		if (!mo) { for (int i = 0; i < bus.Size(); i++) if (bus[i].mo == mo) return bus[i]; return null; }
		if (busLast && busLast.mo == mo && BusHolds(busLast)) return busLast;
		let k = RS_BDKit.Of(mo);
		if (k)
		{
			let kb = RSQLT_BusMon(k.busRef);
			if (kb && kb.mo == mo && BusHolds(kb)) { busLast = kb; return kb; }
		}
		for (int i = 0; i < bus.Size(); i++) if (bus[i].mo == mo)
		{
			busLast = bus[i];
			if (k) k.busRef = bus[i];
			return bus[i];
		}
		return null;
	}
	// is this record still in the list (one taken out when its monster was removed must not be answered with: its
	// `gone` mark is set where it is taken out)
	private bool BusHolds(RSQLT_BusMon b) { return !b.gone; }

	RSQLT_BusMon BusAdd(Actor mo)
	{
		let b = BusFind(mo);
		if (b) return b;
		b = new("RSQLT_BusMon");
		b.mo = mo;
		b.phase = random[RSQLTBus](0, 3);
		b.lastHealth = mo.health;
		b.tierAt = -9999;
		b.flashZ = -1;
		b.wipeStamp = -1;
		bus.Push(b);
		return b;
	}

	int AskTier(RSQLT_BusMon b)
	{
		b.tierAt = level.maptime;
		let rs = Roster();
		int t = rs ? rs.GetInt("tier", "", 0, 0, b.mo) : 0;
		if (t < 2 || t > 13) t = 0;
		if (t != b.tier) { b.raged = false; b.painLooked = false; }
		b.tier = t;
		return t;
	}

	// ---------------------------------------------------------------- owning and letting go
	bool busAllFree;        // every monster is known released (false in a save made before this was kept: one pass frees them)
	void Own(RSQLT_BusMon b)
	{
		busAllFree = false;
		let mo = b.mo;
		b.oRollSprite = mo.bRollSprite;
		b.oStretch = mo.bStretchPixels;
		b.oInterp = mo.bInterpolateAngles;
		b.oRoll = mo.Roll;
		mo.bRollSprite = true;
		mo.bStretchPixels = true;
		mo.bInterpolateAngles = false;
		b.owned = true;
		b.code = -1;
		BusWrite(b, 0);
	}

	void Release(RSQLT_BusMon b)
	{
		if (!b.owned) return;
		b.owned = false;
		let mo = b.mo;
		if (!mo) return;
		if (mo.Roll == b.sRoll) mo.Roll = b.oRoll;
		mo.bRollSprite = b.oRollSprite;
		mo.bStretchPixels = b.oStretch;
		mo.bInterpolateAngles = b.oInterp;
	}

	// another mod changed its roll or its +ROLLSPRITE: theirs wins; give back only what was ours to change
	void Yield(RSQLT_BusMon b)
	{
		b.owned = false;
		b.yieldUntil = level.maptime + BUS_YIELD;
		let mo = b.mo;
		if (!mo) return;
		mo.bStretchPixels = b.oStretch;
		mo.bInterpolateAngles = b.oInterp;
	}

	// |lean| = (1 + code) steps, so an owned monster always leans and its side can carry a bit: the side is Arcade
	// Finish (BUS_SIGN for on), half a step more is Channel Debug. b.code keeps all three, so a switch change rewrites.
	void BusWrite(RSQLT_BusMon b, int code)
	{
		bool syn = rsqlt_x_arcade;
		bool dbg = false;   // Channel Debug removed (2026-12-15): it rode the lean and a misread turned it on
		b.code = code | (syn ? 0 : 16) | (dbg ? 32 : 0);
		double mag = (1 + code + (dbg ? 0.5 : 0.0)) * BUS_STEP;
		b.sRoll = syn ? mag * BUS_SIGN : -mag * BUS_SIGN;
		b.mo.Roll = b.sRoll;
	}

	void BusReleaseAll()
	{
		for (int i = 0; i < bus.Size(); i++) Release(bus[i]);
	}

	// ---------------------------------------------------------------- events
	// a birth, from RS_RetierHandler's one hook (work order item 5; monsters/RS_Retier.zs ONE BIRTH LISTENER)
	void MnSpawned(WorldEvent e)
	{
		let mo = e.Thing;
		if (mo && mo.bIsMonster && !mo.player) BusAdd(mo);
	}

	override void WorldThingDied(WorldEvent e)
	{
		if (!e.Thing || !e.Thing.bIsMonster) return;
		let b = BusFind(e.Thing);
		if (!b) return;
		b.wasDead = true;
		Release(b);
		b.flashOn = false;
		b.wipeOn = false;
	}

	override void WorldThingRevived(WorldEvent e)
	{
		if (!e.Thing || !e.Thing.bIsMonster) return;
		let b = BusFind(e.Thing);
		if (!b) return;
		b.raged = false;                 // a revive clears Red's rage, as RSQ Monsters does (RS_BDTier.zs WorldThingRevived)
		if (b.wasDead) { b.rose = true; b.lastHealth = e.Thing.health; }
	}

	override void WorldThingDestroyed(WorldEvent e)
	{
		// Brutal Doom destroys gore by the hundred: only a monster is looked for
		if (!e.Thing || !e.Thing.bIsMonster) return;
		for (int i = 0; i < bus.Size(); i++) if (bus[i].mo == e.Thing) { bus[i].gone = true; bus.Delete(i); break; }
	}

	// a hitscan's hit point comes after the damage in the same tic (p_map.cpp:5106): it places a flash still unplaced
	override void WorldHitscanFired(WorldEvent e)
	{
		if (busFlashTic != level.maptime) return;     // no shader flash started this tic: nothing to place
		vector3 p = e.DamagePosition;
		for (int i = 0; i < bus.Size(); i++)
		{
			let b = bus[i];
			if (!b.flashOn || b.flashStart != level.maptime || b.flashZ >= 0 || !b.mo) continue;
			let mo = b.mo;
			if ((mo.pos.xy - p.xy).Length() > mo.radius + 16) continue;
			b.flashZ = clamp((p.z - mo.pos.z) / max(mo.height, 1.0), 0.0, 1.0);
			if (b.owned) BusApply(b);
		}
	}

	// ---------------------------------------------------------------- the hit flash, through the bus
	// True when this hit is drawn by the shader (then the handler keeps only the squash). A kill never is: the
	// monster is on its death frames at once, and those are drawn stock.
	bool BusFlash(Actor mo, int kind, WorldEvent e)
	{
		if (kind == 2 || !rsqlt_x_flash || !BusOn() || !CustomShaders()) return false;
		let b = BusFind(mo);
		if (!b || !b.owned || b.tier == 0) return false;
		// only a frame the tier shader draws (RSQ Monsters' painted art, its tier row on); RSQLT_Late hands the flash to
		// the stencil if the frame drawn this tic has no tier material
		if (!ShaderDraws(mo)) return false;
		b.flashOn = true;
		b.flashStart = level.maptime;
		busFlashTic = level.maptime;
		b.flashKind = kind;
		b.flashZ = -1;
		let inf = e.Inflictor;
		if (inf && inf != e.DamageSource && inf.bMissile)
			b.flashZ = clamp((inf.pos.z + inf.height * 0.5 - mo.pos.z) / max(mo.height, 1.0), 0.0, 1.0);
		BusApply(b);
		return true;
	}

	// ---------------------------------------------------------------- the code
	int BusCode(RSQLT_BusMon b)
	{
		let mo = b.mo;
		int t = level.maptime;
		if (b.flashOn)
		{
			int s = t - b.flashStart;
			if (s > 3) b.flashOn = false;
			else
			{
				int late = s >= 2 ? 1 : 0;
				if (b.flashKind == 1) return 8 + late;
				if (b.flashZ >= 0 && b.flashZ < 0.42) return 12 + late;
				return 10 + late;
			}
		}
		if (b.wipeOn)
		{
			int s = t - b.wipeStart;
			if (s < 12) return 14;
			b.wipeOn = false;
		}
		bool st = rsqlt_x_state;
		if (b.tier == 9)
		{
			if (!st) return 0;
			int full = max(1, mo.GetSpawnHealth());
			return clamp(int((1.0 - double(mo.health) / full) * 8.0), 0, 7);
		}
		int c = rsqlt_x_clock ? b.phase : 0;
		if (st && BusState(b)) c |= 4;
		return c;
	}

	// State Looks: what "on" means for each tier
	bool BusState(RSQLT_BusMon b)
	{
		let mo = b.mo;
		switch (b.tier)
		{
			case 10:    // Red: berserk
				if (!b.raged)
				{
					if (!b.painLooked) { b.painSt = mo.FindState("Pain"); b.painLooked = true; }
					if (mo.health * 2 <= mo.GetSpawnHealth() || (b.painSt && Actor.InStateSequence(mo.CurState, b.painSt)))
						b.raged = true;
				}
				return b.raged;
			case 6:     // Brown: a heal just went out
				return b.healUntil > level.maptime;
			case 11:    // Abyss: its second life
				return b.rose;
		}
		// every other tier: the tell while it winds up an attack (Blue: the charge). The answer hangs on the state it stands
		// in alone, and it stands in one for several tics: the two walks along its attack are made when the state changes
		if (b.tellSt != mo.CurState)
		{
			b.tellSt = mo.CurState;
			b.tellOn = (mo.MissileState && Actor.InStateSequence(mo.CurState, mo.MissileState))
				|| (mo.MeleeState && Actor.InStateSequence(mo.CurState, mo.MeleeState));
		}
		return b.tellOn;
	}

	void BusApply(RSQLT_BusMon b)
	{
		let mo = b.mo;
		// someone else rolled it, or took +ROLLSPRITE away, since the bus wrote: theirs wins
		if (mo.Roll != b.sRoll || !mo.bRollSprite) { Yield(b); return; }
		int c = BusCode(b);
		int key = c | (rsqlt_x_arcade ? 0 : 16) | 0;
		if (key != b.code) BusWrite(b, c);
	}

	// Brown: an owned ally's health went up with no revive: the nearest Brown within 512 gave it
	void BusHeals(RSQLT_BusMon b)
	{
		let mo = b.mo;
		if (mo.health > b.lastHealth && b.lastHealth > 0)
		{
			RSQLT_BusMon best = null;
			double bd = 512.0;
			for (int i = 0; i < bus.Size(); i++)
			{
				let h = bus[i];
				if (!h.owned || h.tier != 6 || h.mo == mo || !h.mo) continue;
				double d = h.mo.Distance3D(mo);
				if (d < bd) { bd = d; best = h; }
			}
			if (best) best.healUntil = level.maptime + 28;
		}
		b.lastHealth = mo.health;
	}

	// Tier-up Wipe: RSQ Monsters stamps a tier change ("tier.ago", "tier.from"); a step up plays the wipe
	void BusWipeCheck(RSQLT_BusMon b)
	{
		let rs = Roster();
		if (!rs) return;
		int ago = rs.GetInt("tier.ago", "", 0, 0, b.mo);
		if (ago < 0 || ago > 8) return;
		int stamp = level.maptime - ago;
		if (stamp == b.wipeStamp) return;
		b.wipeStamp = stamp;
		int from = rs.GetInt("tier.from", "", 0, 0, b.mo);
		int now = AskTier(b);
		if (now == 0 || from >= now) return;
		b.wipeOn = true;
		b.wipeStart = level.maptime;
	}

	// ---------------------------------------------------------------- every tic
	void BusTick()
	{
		// (work order item 5) with the channel off this released every monster again every tic; a release does something
		// only to one that is held, and one is held only by Own below, so it is done once after any was held
		if (!BusOn()) { if (!busAllFree) { busAllFree = true; BusReleaseAll(); } return; }
		int t = level.maptime;
		// drop the gone
		for (int i = bus.Size() - 1; i >= 0; i--) if (!bus[i].mo) { bus[i].gone = true; bus.Delete(i); }
		if ((t & 7) == 0) BusSelect();
		bool wipes = rsqlt_x_wipe && Roster() != null;
		for (int i = 0; i < bus.Size(); i++)
		{
			let b = bus[i];
			if (!b.owned) continue;
			let mo = b.mo;
			if (mo.health <= 0) { b.wasDead = true; Release(b); continue; }
			if (b.wasDead) { b.rose = true; b.wasDead = false; }
			BusHeals(b);
			if (wipes && ((t + i) & 3) == 0) BusWipeCheck(b);
			BusApply(b);
		}
	}

	// the living tier monsters within BUS_RANGE of a player own the bus (the BUS_MAX nearest if BUS_MAX > 0); the rest let go
	void BusSelect()
	{
		int t = level.maptime;
		Array<RSQLT_BusMon> pick;
		Array<double> pd;
		for (int i = 0; i < bus.Size(); i++)
		{
			let b = bus[i];
			// WORK ONLY FOR COLORED ONES (work order item 5; codereads/Monsters.md step 2): a monster not held, whose
			// tier was asked within the last 105 tics and was none, is passed at once. Every test below is a plain
			// look that changes nothing, the tier would not be asked again yet, and "no tier" ends it: the same answer.
			if (!b.owned && b.tier == 0 && t - b.tierAt <= 105) continue;
			let mo = b.mo;
			if (!mo || mo.health <= 0 || mo.bInvisible) continue;
			if (b.yieldUntil > t) continue;
			if (!b.owned)
			{
				// another mod's roll is in use, or it is drawn other than plainly: not ours to touch
				if (mo.bRollSprite && mo.Roll != 0) continue;
				if (!Plain(mo)) continue;
			}
			double d = 1e9;
			for (int p = 0; p < MAXPLAYERS; p++)
			{
				if (!playeringame[p] || !players[p].mo) continue;
				d = min(d, mo.Distance3D(players[p].mo));
			}
			if (d > BUS_RANGE) continue;
			if (t - b.tierAt > (b.owned ? 35 : 105)) AskTier(b);
			if (b.tier == 0) continue;
			// only a monster whose frame carries a tier material is taken (no shader on it: nothing to send)
			if (!b.owned && !FrameTier(mo)) continue;
			if (BUS_MAX <= 0) { pick.Push(b); continue; }   // no cap: every one in range
			// keep the nearest BUS_MAX, sorted
			int k = pd.Size();
			while (k > 0 && pd[k - 1] > d) k--;
			if (k >= BUS_MAX) continue;
			pick.Insert(k, b);
			pd.Insert(k, d);
			if (pick.Size() > BUS_MAX) { pick.Pop(); pd.Pop(); }
		}
		for (int i = 0; i < bus.Size(); i++) bus[i].want = false;
		for (int i = 0; i < pick.Size(); i++) pick[i].want = true;
		for (int i = 0; i < bus.Size(); i++)
		{
			let b = bus[i];
			if (b.want && !b.owned) Own(b);
			else if (!b.want && b.owned) Release(b);
		}
	}
}
