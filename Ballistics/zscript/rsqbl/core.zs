// RSQ Ballistics: THE HANDLER. One place that knows a shot has landed, whoever fired it and however it flew.
//
// A PLAYER'S SHOT REACHES A WALL THREE WAYS, and the event that says so differs each time (rig, 2026-12-19):
//   a hitscan            e.Thing is the player. AttackPos is where it started, DamagePosition the puff, 4 units short of
//                        the wall: the line between them is the shot's.
//   a True Bullets round the weapon sets' flying round (RSQ_PlayerRound) delivers the hitscan from 2 units short of the
//                        wall. e.Thing is the ROUND, its target the player. The puff is then BEHIND the start, so the
//                        line between the two points runs backwards, and the event's AttackAngle / AttackPitch read 0:
//                        the shot's line is the round's own angle and pitch (the sets set them to the shot's).
//   one of ours          a ricochet or a shot through cover (bounce.zs) is fired by an RSQBL_Shooter whose target is the
//                        player: it leaves its hole and dust, and never bounces or goes through cover again.
// The event carries no damage (it reads 0 on QuestZDoom 17.3): the damage, its type, the puff and the reach are taken
// in WorldHitscanPreFired, which the engine raises just before every trace, this one included.
//
// Nothing here reads a hand or a head pose to decide anything in the game: marks, throws, ricochets and shots through
// cover are worked out from the shot itself, so every machine in a net game makes the same ones.

class RSQBL_Shooter : Actor
{
	Default
	{
		Radius 1;
		Height 1;
		+NOBLOCKMAP;
		+NOGRAVITY;
		+NOINTERACTION;
	}
	States
	{
	Spawn:
		TNT1 A 2;
		Stop;
	}
}

// a place a sound comes from
class RSQBL_Ping : Actor
{
	Default
	{
		+NOBLOCKMAP;
		+NOGRAVITY;
		+NOINTERACTION;
	}
	States
	{
	Spawn:
		TNT1 A 70;
		Stop;
	}
}

class RSQBL_Handler : EventHandler
{
	RSQBL_Surfaces surf;
	int preDmg;                 // the trace about to run: its damage, type, puff and reach (WorldHitscanPreFired)
	Name preType;
	class<Actor> prePuff;
	double preDist;

	static bool IsRound(Actor a)
	{
		if (!a) return false;
		// BD22 VR's and GNRC's round, and BrutalWolf Reloaded's (2026-12-20: with that set standing down, its rounds' hits were
		// nobody's: the round is not a player, so this read them as a stranger's shot and made nothing)
		for (class<Object> c = a.GetClass(); c; c = c.GetParentClass())
		{
			Name n = c.GetClassName();
			if (n == 'RSQ_PlayerRound' || n == 'RSQBW_Round' || n == 'RSQBL_TrueBullet') return true;		// (the last: this mod's own, truebullets.zs)
		}
		return false;
	}

	static Vector3 DirOf(double ang, double pit)
	{
		double cp = cos(pit);
		return (cp * cos(ang), cp * sin(ang), -sin(pit));
	}

	// Brutal Doom's punches, kicks, axe and saw strikes are short damaging missiles: never a bullet
	static bool MeleeName(Actor a)
	{
		String cn = a.GetClassName();
		cn = cn.MakeLower();
		static const String words[] = { "kick", "fist", "punch", "melee", "strike", "axe", "saw", "dsattack", "sword", "dragonslayer", "step", "stomp", "bash", "casespawn", "casing" };
		for (int i = 0; i < words.Size(); i++)
			if (cn.IndexOf(words[i]) >= 0) return true;
		return false;
	}

	static bool Hard(Name mat)
	{
		return mat == 'metal' || mat == 'pipe' || mat == 'tech' || mat == 'screen' || mat == 'light';
	}

	static bool Wet(Name mat)
	{
		return mat == 'liquid' || mat == 'slime' || mat == 'lava';
	}

	// the normal of what a trace met, toward the side it came from; false when it met no surface
	static bool, Vector3, bool Face(FLineTraceData t)
	{
		if (t.HitType == TRACE_HitWall && t.HitLine)
		{
			Vector2 dl = t.HitLine.delta.Unit();
			Vector3 n = (dl.y, -dl.x, 0);
			if (t.LineSide == 1) n = -n;
			return true, n, false;
		}
		if (t.HitType == TRACE_HitFloor) return true, (0, 0, 1), true;
		if (t.HitType == TRACE_HitCeiling) return true, (0, 0, -1), true;
		return false, (0, 0, 0), false;
	}

	void Say(String s)
	{
		if (rsqbl_debug) Console.Printf("RSQBL t%d: %s", level.maptime, s);
	}

	override bool WorldHitscanPreFired(WorldEvent e)
	{
		if (MonsterRound(e)) return true;       // rounds.zs: a monster's hitscan flies as a real round
		preDmg = e.Damage;
		preType = e.DamageType;
		prePuff = e.AttackPuffType;
		preDist = e.AttackDistance;
		return false;       // a player's shot is never called off
	}

	override void WorldHitscanFired(WorldEvent e)
	{
		if (!rsqbl_on) return;
		Actor t = e.Thing;
		if (!t) return;
		int fl = e.AttackLineFlags;
		if (fl & (LAF_NOINTERACT | LAF_ISMELEEATTACK)) return;
		bool ours = t is 'RSQBL_Shooter';
		bool rnd = !ours && IsRound(t);
		Actor owner = (ours || rnd) ? t.target : t;
		if (!owner) return;
		bool byPlayer = owner.player != null;
		if (!byPlayer && !owner.bIsMonster) return;
		Vector3 dir, from;
		double near;
		if (rnd)
		{
			dir = DirOf(t.angle, t.pitch);
			from = e.AttackPos - dir * 2;
			near = 10;
		}
		else
		{
			Vector3 d = level.Vec3Diff(e.AttackPos, e.DamagePosition);
			double len = d.Length();
			if (len < 8) return;                // a haptic buzz, or a shot that started in the wall
			if (!ours && preDist > 0 && preDist <= 128) return;     // a fist's or a claw's reach
			dir = d / len;
			double back = min(12.0, len);
			from = e.DamagePosition - dir * back;
			near = back + 6;
		}
		int dmg = preDmg > 0 ? preDmg : 10;
		if (!byPlayer)
		{
			HitscanNear(owner, e.AttackPos, e.DamagePosition);
			if (!rsqbl_monsters) return;
		}
		// what it met: only a surface right where the shot stopped (a shot that stopped in a monster marks no wall behind it)
		FLineTraceData tr;
		owner.LineTrace(VectorAngle(dir.x, dir.y), 40, -asin(clamp(dir.z, -1, 1)), TRF_ABSPOSITION | TRF_THRUACTORS, from.z, from.x, from.y, tr);
		if (tr.Distance > near)
		{
			// it stopped in the air: in a monster? Which side of it (react.zs: the flinch)
			if (byPlayer && rsqbl_flinch)
			{
				FLineTraceData ta;
				owner.LineTrace(VectorAngle(dir.x, dir.y), 40, -asin(clamp(dir.z, -1, 1)), TRF_ABSPOSITION, from.z, from.x, from.y, ta);
				if (ta.HitType == TRACE_HitActor && ta.HitActor && ta.HitActor != owner) HitSide(ta.HitActor, ta.HitLocation, dir);
			}
			return;
		}
		Landed(owner, tr, dir, dmg, byPlayer && !ours, ours);
	}

	// A shot met a surface. first: a player's own shot, which may skip off or go through. ours: a ricochet or a shot
	// through cover landing (its streak is drawn by bounce.zs).
	void Landed(Actor owner, FLineTraceData tr, Vector3 dir, int dmg, bool first, bool ours = false)
	{
		bool ok, flat;
		Vector3 n;
		[ok, n, flat] = Face(tr);
		if (!ok) return;
		if (flat && tr.HitTexture == skyflatnum) return;
		if (!surf)
		{
			surf = new('RSQBL_Surfaces');
			surf.Load();
		}
		Name mat = surf.Of(tr.HitTexture, flat);
		Vector3 hp = tr.HitLocation;
		if (!Wet(mat))
		{
			if (rsqbl_holes) AddMark(hp - n * 0.4, Hard(mat) ? MK_SCAR : MK_PIT, MarkSize(dmg));
			if (rsqbl_dust) Dust(hp + n * 3, n, mat, dmg);
			Struck(owner, hp, n, mat, dmg, first, owner && !owner.player, tr.HitTexture);
			Fixture(tr);        // lamps.zs: a light fixture that is hit goes out
		}
		if (!first || Wet(mat)) return;
		if (TryRicochet(owner, hp, n, dir, mat, dmg)) return;
		if (tr.HitType == TRACE_HitWall) TryCover(owner, hp, n, dir, mat, dmg);
	}

	// What the room does when a shot lands on a dry surface (room.zs), whoever fired it and however it flew.
	// direct: a player's own first shot.
	void Struck(Actor owner, Vector3 hp, Vector3 n, Name mat, int dmg, bool direct, bool mon, TextureID skin)
	{
		if (rsqbl_debug) Say(String.Format("hit: %s (%s)", mat, skin.IsValid() ? TexMan.GetName(skin) : "no texture"));
		Chips(hp, n, mat, dmg, false, skin);
		Wear(hp, n, mat, skin);
		// the wall impact is ours (rsqbl_impacts, the service's "owns.impacts": a weapon set's own pack stands down);
		// with Wall Impacts set to Weapon Set, a loaded set's pack makes its own and we leave the grit and the sound out
		Name hitName = 'RSQ_Hit';
		class<Object> setHit = hitName;
		if (!setHit || rsqbl_impacts)
		{
			Burst(hp, n, mat, dmg);     // burst.zs: what flies off, by what was hit
			if (mat == 'pipe') After(hp, n, 1);
			else if (mat == 'tech' || mat == 'screen') After(hp, n, 2);
			HitSound(hp, mat);
		}
		if (Hard(mat) && mat != 'light' && Flash(hp + n * 5, 0xFFC878, 110, 2))
		{
			Sparks(hp + n * 2, n, 5, 2.0);
			if (mat == 'tech' || mat == 'screen') Arc(hp, n);
		}
		LampAt(hp, n, mat, direct);
		if (mon && !(owner && owner.player)) Incoming(hp, n, mat, dmg);
	}

	override void WorldThingSpawned(WorldEvent e)
	{
		if (rsqbl_on) Track(e.Thing);       // flight.zs
	}

	override void WorldTick()
	{
		if (!rsqbl_on) return;
		BudgetTick();       // room.zs: the particle budget and the frame guard
		FlightTick();       // flight.zs
		FlinchTick();       // react.zs
		ThrowTick();        // throw.zs
	}
}
