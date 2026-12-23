// RSQ FlashFlare -- A BURNING FLARE. One dynamic light per flare, and kept cheap (the owner, 11-03: "optimized, as much as
// possible with the dynamic light"):
//   * ONE point light per flare (A_AttachLight on the flare itself), no shadow map (LF_NOSHADOWMAP), never a spot light.
//   * The flicker is not a pulse light re-sized every frame: the size and the colour change every rsqff_flicker tics
//     (4), a random step within a few percent; while it sputters, a single bloom-and-settle (see Lamp).
//   * A HARD CAP on lit flares (rsqff_cap, 3), the held one counted: when one more is lit, the oldest
//     lying flare goes dark over half a second and burns on as flame and sparks only (RSQFF_Handler.Budget).
//   * Its radius is small-ish (rsqff_radius, 140; saegiru's pulse light was 386-392); "Subdued" doubles
//     it at half the brightness (the soft look the owner liked).
//   * The flame, sparks and smoke are particles (no actors), drawn additive and full bright.
// Saegiru's flare (GLDEFS.flares REDFLARE: colour 1 0.3 0, pulsing 386-392 every 0.1 s, raised 35 units) gave the colour
// and the raised light; the light here sits 12 units over a lying flare so the walls round it light, not only the floor.
//
// The held flare's light is RSQFF_HeldLight, kept at the drawn burning end every tic by the handler; a thrown or dropped
// flare is RSQFF_Flare and carries its own. Both are RSQFF_Burner: the burn clock, the light, the particles.

class RSQFF_Burner : Actor
{
	int burnLeft, burnTotal;   // tics
	int sput;                  // tics of sputter left after the strike
	int sputTotal;             // the sputter's length at the strike (the bloom's clock)
	int litTic;                // when it was struck (the light budget goes dark oldest first)
	bool dark;                 // the budget took its light
	int darkFade;              // tics of the fade to dark left
	bool spent;
	int flickNext;
	double flick;              // the current flicker step (x radius)
	int green;                 // the current colour step
	bool lightOn;
	bool held;                 // the flare in a hand (the budget keeps it lit first)
	bool crackle;              // its looping crackle is playing (FF13: it follows Sounds while it burns)
	// THE FIELD (field.zs, 2026-12-18): its light is RSQ Texture Lights' (worked out by the surfaces themselves); no
	// light of its own then. What was last told (the held flare tells its move every tic: FieldCarry)
	bool fieldLit;
	double fieldReach;
	Color fieldCol;
	Vector3 fieldMv;
	transient TextureID texFlame, texSpark, texSmoke;
	transient bool texReady;

	Default { +NOBLOCKMAP +DONTSPLASH +NOTELEPORT }

	static double SNum(Name n, double d) { let c = RSQFF_CvKeep.Find(n); return c ? c.GetFloat() : d; }
	static bool SFlag(Name n, bool d) { let c = RSQFF_CvKeep.Find(n); return c ? c.GetBool() : d; }

	void Ignite(int burn, int sputter)
	{
		burnTotal = max(1, burn);
		burnLeft = burnTotal;
		sput = sputter;
		sputTotal = sputter;
		litTic = level.maptime;
		flick = 1.0;
		green = 70;
		crackle = rsqff_sound;
		if (crackle) A_StartSound("rsqff/burn", CHAN_BODY, CHANF_LOOPING, 0.28, 1.4);
	}

	// carried on from another burner (the hand's light into the thrown flare)
	void TakeOver(RSQFF_Burner from)
	{
		burnTotal = from.burnTotal; burnLeft = from.burnLeft; sput = from.sput; sputTotal = from.sputTotal; litTic = from.litTic;
		dark = from.dark; darkFade = from.darkFade; flick = from.flick; green = from.green;
		crackle = rsqff_sound;
		if (crackle) A_StartSound("rsqff/burn", CHAN_BODY, CHANF_LOOPING, 0.28, 1.4);
	}

	virtual Vector3 TipOffset() { return (0, 0, 0); }
	virtual double LightZ() { return 0; }

	void GoDark()
	{
		if (dark || spent) return;
		dark = true;
		darkFade = 15;
	}

	void LightOff()
	{
		if (fieldLit) { RSQFF_Field.FlareOff(self); fieldLit = false; }
		else if (lightOn) RSQFF_FakeLights.Remove(self, 'rsqff');
		lightOn = false;
	}

	// THE FIELD: the flare in a hand is placed every tic (handler.zs Keep) and has no motion of its own, so the field
	// is told how far the hand will carry it this tic and places its light every frame along that
	void FieldCarry(Vector3 mv)
	{
		if (!fieldLit || spent) return;
		if (mv.Length() > 48) mv = (0, 0, 0);      // a teleport, a new level
		fieldMv = mv;
		if (!RSQFF_Field.Flare(self, LightZ(), fieldReach, fieldCol, true, mv))
		{
			// the field stopped showing it: our own light from the next flicker step
			fieldLit = false; lightOn = false; flickNext = 0;
		}
	}

	virtual void Spend()
	{
		spent = true;
		LightOff();
		A_StopSound(CHAN_BODY);
		crackle = false;
		if (rsqff_sound) A_StartSound("rsqff/out", CHAN_BODY, 0, 0.5, 1.4);
		Smoke(6, false);   // FF11 (11-16): the burn-out puff only with Smoke on
	}

	// one burning tic
	void BurnTick()
	{
		if (spent) return;
		if (burnLeft <= 0) { Spend(); return; }
		burnLeft--;
		if (sput > 0) sput--;
		// FF13 (11-16): Sounds turned off while it burns stops the crackle, turned on starts it (checked twice a second)
		if ((level.maptime & 15) == 0)
		{
			bool want = rsqff_sound;
			if (want != crackle)
			{
				crackle = want;
				if (want) A_StartSound("rsqff/burn", CHAN_BODY, CHANF_LOOPING, 0.28, 1.4);
				else A_StopSound(CHAN_BODY);
			}
		}
		Lamp();
		if (!Unseen()) Particles();
	}
	// nobody can see it: no flame, sparks or smoke are made (RSQFF_Flare: a flare lying out of every player's sight)
	virtual bool Unseen() { return false; }

	// THE ONE LIGHT, re-set only on a flicker step (A_AttachLight replaces the light of the same name)
	void Lamp()
	{
		if (dark && darkFade <= 0) { LightOff(); return; }
		bool step = level.maptime >= flickNext;
		if (!step && darkFade <= 0) return;
		int every = sput > 0 ? 2 : clamp(int(double(rsqff_flicker)), 1, 35);
		if (step)
		{
			flickNext = level.maptime + every;
			// 2026-12-12 code read: the strike's sputter re-rolled the radius 0.25-0.95 every 2 tics for 24 tics, a ~17 Hz
			// strobe of the room's light right at the hand (the photosensitive band; owner-approved comfort fix, design/
			// COMFORT_DEFAULTS.md §1). Now a single bloom-and-settle: the light swells from half to 1.15 over the first 40%
			// of the sputter, then eases back to 1.0, where the normal few-percent flicker takes over. No bright/dark
			// alternation; the flame and sparks particles keep the strike's sputter look.
			if (sput > 0)
			{
				double t = 1.0 - sput / double(max(sput, sputTotal));
				if (t < 0.4) flick = 0.5 + 0.65 * sin(90.0 * t / 0.4);
				else flick = 1.15 - 0.15 * (1.0 - cos(90.0 * (t - 0.4) / 0.6));
			}
			else flick = clamp(flick + frandom[RSQFF_Light](-0.07, 0.07), 0.86, 1.06);
			green = clamp(green + random[RSQFF_Light](-12, 12), 45, 95);
		}
		double rad = clamp(double(rsqff_radius), 32, 600) * flick;
		double bright = 1.0;
		// the last two seconds it dies away
		int fade = 2 * TICRATE;
		if (burnLeft < fade) rad *= 0.25 + 0.75 * burnLeft / double(fade);
		if (burnLeft < fade) bright = 0.4 + 0.6 * burnLeft / double(fade);
		if (dark) { darkFade--; rad *= max(0.0, darkFade / 15.0); }
		if (rsqff_subdued) { rad *= 2; bright *= 0.5; }
		if (rad < 4) { LightOff(); return; }
		Color c = Color(255, int(255 * bright), int(green * bright), int(26 * bright));
		// THE FIELD (field.zs): RSQ Texture Lights shows the light, out to what a dynamic light of this radius lit
		// (twice its radius); it eases to each step's numbers and makes the flame's waver itself. Else our own light.
		fieldReach = rad * 2; fieldCol = c;
		if (RSQFF_Field.Flare(self, LightZ(), fieldReach, c, held, fieldMv))
		{
			if (lightOn && !fieldLit) RSQFF_FakeLights.Remove(self, 'rsqff');
			fieldLit = true;
		}
		else
		{
			fieldLit = false;
			RSQFF_FakeLights.Attach(self, 'rsqff', DynamicLight.PointLight, c, int(rad), 0, DynamicLight.LF_NOSHADOWMAP, (0, 0, LightZ()));
		}
		lightOn = true;
	}

	void Tex()
	{
		if (texReady) return;
		texReady = true;
		texFlame = TexMan.CheckForTexture("RQFFLAM", TexMan.Type_Any);
		texSpark = TexMan.CheckForTexture("RQFSPRK", TexMan.Type_Any);
		texSmoke = TexMan.CheckForTexture("RQFSMOK", TexMan.Type_Any);
	}

	// THE FLAME AND SPARKS: particles at the burning end (no actors).
	void Particles()
	{
		Tex();
		Vector3 t = TipOffset();
		double lv = burnLeft < 2 * TICRATE ? 0.5 : 1.0;
		// the flame: a puff a tic, rising and shrinking
		A_SpawnParticleEx(0xFFFFFF, texFlame, STYLE_Add, SPF_FULLBRIGHT, 7, frandom[RSQFF_Fx](3.0, 4.5) * lv * (sput > 0 ? frandom[RSQFF_Fx](0.4, 1.3) : 1.0),
			0, t.x, t.y, t.z, frandom[RSQFF_Fx](-0.15, 0.15), frandom[RSQFF_Fx](-0.15, 0.15), frandom[RSQFF_Fx](0.25, 0.55), 0, 0, 0.02, 0.95, -1, -0.35);
		if (rsqff_sparks)
		{
			int n = sput > 0 ? 3 : (level.maptime % 3 == 0 ? 1 : 0);
			for (int i = 0; i < n; i++)
			{
				double sp = sput > 0 ? 2.2 : 1.3;
				A_SpawnParticleEx(0xFFFFFF, texSpark, STYLE_Add, SPF_FULLBRIGHT, random[RSQFF_Fx](9, 16), frandom[RSQFF_Fx](0.8, 1.4), 0, t.x, t.y, t.z,
					frandom[RSQFF_Fx](-sp, sp), frandom[RSQFF_Fx](-sp, sp), frandom[RSQFF_Fx](0.3, sp), 0, 0, -0.12, 1.0, -1, -0.03);
			}
		}
		if (rsqff_smoke && level.maptime % 4 == 0) Smoke(1, false);
	}

	void Smoke(int n, bool force)
	{
		if (!force && !rsqff_smoke) return;
		Tex();
		Vector3 t = TipOffset();
		for (int i = 0; i < n; i++)
			A_SpawnParticleEx(0xFFFFFF, texSmoke, STYLE_Translucent, 0, 40, frandom[RSQFF_Fx](3, 5), 0, t.x, t.y, t.z + 1,
				frandom[RSQFF_Fx](-0.12, 0.12), frandom[RSQFF_Fx](-0.12, 0.12), frandom[RSQFF_Fx](0.35, 0.6), 0, 0, 0, 0.35, -1, 0.25);
	}

	override void OnDestroy()
	{
		if (fieldLit) { RSQFF_Field.FlareOff(self); fieldLit = false; }
		A_StopSound(CHAN_BODY);
		Super.OnDestroy();
	}
}

// THE HELD FLARE'S LIGHT: an invisible point the handler keeps at the drawn burning end (geo.zs Tip) every tic.
class RSQFF_HeldLight : RSQFF_Burner
{
	Default { +NOINTERACTION +NOGRAVITY RenderStyle "None"; }
	override void Tick()
	{
		if (IsFrozen()) return;
		BurnTick();
	}
	override double LightZ() { return 2; }
	States { Spawn: TNT1 A -1; Stop; }
}

// IN THE BLOCKMAP (owner 11-06, BUGS_1.0 item 4: "Cannot target Flare with distance grab"). A Projectile is NOBLOCKMAP by
// default, and RSQ Distance Grab finds what it can take through the blockmap (cone.zs BlockThingsIterator), so a flare on
// the floor was never even seen by its cone, whatever its rule said. -NOBLOCKMAP puts it there; it is not solid, so nothing
// bumps into it. It is a missile only while it flies (Tick below), and Distance Grab takes it once it lies.
// IT HITS (item 4, fire.zs): a flying flare that strikes a monster does a little damage, and with Brutal Doom sets the kinds
// that burn on fire. SHOT OUT (item 11, "Shoot Out Flares", off): a dropped or thrown flare can be shot (SHOOTABLE, never
// auto-aimed at); any damage puts it out (Spend) and it takes none.
// THROWN, DROPPED, LYING. The flight is RSQ Grenade's (thrown.zs, the owner's RS_Grenade numbers; 11-05 05:14 "needs to
// throw like grenade does"): its gravity (0.35 of Doom's since 2026-12-07, the series' ONE STANDARD THROW, throw.zs RSQFF_Throw;
// 0.27 before, a long hang) and its lazy tumble (3.5 degrees a tic, the second axis 0.43 of it); the
// bounces stay a flare's, lighter. A projectile that bounces off floors, walls and monsters, then lies down and slides to a
// stop, still burning. A hit on the way does a little damage (fire.zs). Burnt out, it lies dark for HUSK seconds (10, fixed) and goes.
class RSQFF_Flare : RSQFF_Burner
{
	const HALF = 3.9;          // map units from the centre to the burning end (11.5 cm x 0.34; models/rsqff/flare.md3)
	const HUSK = 10;           // seconds a spent flare lies before it goes
	int age, spentAt;
	int ownerNum;
	Array<Actor> hitThisFlight;   // the monsters this flight already struck (once each; FF9: was only the last one)
	// SLOWED BY RSQ SLOWMO (2026-12-07, owner: FnF F5, "thrown flares are slowed like other slowed things"). SlowMo keeps
	// the series' own actors in real time unless it lists them, and a flare keeps its burn on its own clock, which SlowMo
	// cannot stretch from outside; so the flare slows itself, as RSQ Grenade's thrown grenade does (thrown.zs Slow): it
	// asks SlowMo for the world's speed by name (RSQSM_Service "scale", permille; no link, 1 without it) and runs its
	// flight (speed x w, gravity x w squared, its tumble and its slide), and its burn (one burn tic per tic of world time)
	// at it. SlowMo's "your own missiles slow too" (rsqsm_slow_own) off: a flare is yours and stays at full speed.
	double slowF, baseGrav, burnClk;
	// OUT OF SIGHT (owner 2026-12-23: "Yes"): a flare lying where no player has a line of sight to it burns with no flame, sparks or smoke; its
	// light stays. Looked at every 8th tic of its life; in the air or still sliding it always shows.
	bool notSeen;
	override bool Unseen()
	{
		if ((age & 7) != 0) return notSeen;
		notSeen = false;
		if (bMissile || vel.xy.Length() > 0.5) return false;
		notSeen = true;
		for (int i = 0; i < MAXPLAYERS && notSeen; i++)
			if (playeringame[i] && players[i].mo && players[i].mo.CheckSight(self, SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY)) notSeen = false;
		return notSeen;
	}
	transient Service smSvc;
	transient bool smLooked;
	double WorldW()
	{
		if (!smLooked) { smLooked = true; let it = RSQFF_Lookup.Find("RSQSM_Service"); smSvc = it.Next(); }
		if (!smSvc) return 1.0;
		let own = RSQFF_CvKeep.Find("rsqsm_slow_own");
		if (own && !own.GetBool()) return 1.0;
		int r = smSvc.GetInt("scale", "", 0, 0, null);
		return (r > 0 && r < 1000) ? clamp(r / 1000.0, 0.05, 1.0) : 1.0;
	}
	void Slow()
	{
		if (slowF <= 0) { slowF = 1.0; baseGrav = Gravity; }
		double w = WorldW();
		if (abs(w - slowF) < 0.0005) return;
		vel *= w / slowF;
		Gravity = baseGrav * w * w;
		if (RSQFF_Fire.Debug()) Console.Printf("RSQFF flare slow t%d: x%.2f (was x%.2f)", level.maptime, w, slowF);
		slowF = w;
	}

	Default
	{
		Projectile;
		-NOGRAVITY;
		Radius 2;
		Height 2;
		Mass 5;
		Speed 10;
		Damage 0;
		Gravity 0.35;		// RSQFF_Throw.FALL_GRAVITY (ONE STANDARD THROW 2026-12-07; 0.5 from 2026-11-22, 0.27 before)
		+MOVEWITHSECTOR;
		BounceType "Doom";
		BounceFactor 0.35;
		WallBounceFactor 0.3;
		+BOUNCEONACTORS;
		+ALLOWBOUNCEONACTORS;
		+CANBOUNCEWATER;
		+THRUGHOST;
		-NOBLOCKMAP;
		+NOBLOOD;
		+NOTAUTOAIMED;
		+DONTTHRUST;
		Health 5;
		BounceSound "rsqff/bounce";
	}

	// FnF's own throw (a missile): the first touch of each monster this flight, while it really flies
	override int SpecialMissileHit(Actor victim)
	{
		if (victim && victim != target && hitThisFlight.Find(victim) == hitThisFlight.Size() && victim.bSHOOTABLE && victim.bISMONSTER
			&& victim.Health > 0 && vel.Length() > 2.0)
		{
			hitThisFlight.Push(victim);
			RSQFF_Fire.Hit(self, victim, target, true, !spent);
		}
		return -1;
	}

	// SHOT OUT: any damage puts a burning flare out; it never takes any
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (bSHOOTABLE && !spent)
		{
			if (RSQFF_Fire.Debug()) Console.Printf("RSQFF shot out t%d: %s (%d %s damage)", level.maptime, inflictor ? inflictor.GetClassName() : 'nothing', damage, mod);
			Spend();
			bSHOOTABLE = false;
		}
		return 0;
	}

	// the burning end, from the centre along where the flare points
	override Vector3 TipOffset()
	{
		double cp = cos(pitch);
		return (cos(angle) * cp * HALF, sin(angle) * cp * HALF, -sin(pitch) * HALF + 0.6);
	}
	override double LightZ() { return 12; }

	override void Spend()
	{
		Super.Spend();
		spentAt = level.maptime;
		SetStateLabel("Spent");
	}

	override void Tick()
	{
		if (!IsFrozen()) Slow();
		Super.Tick();
		if (bDestroyed || IsFrozen()) return;
		age++;
		// FF1 (11-16): Sounds off silences the bounce knock too
		if (age % 16 == 1) BounceSound = rsqff_sound ? Sound("rsqff/bounce") : Sound("");
		// SHOOT OUT FLARES (rsqff_shootout): shootable while it burns, unless something holds it (pass-through)
		if (age % 8 == 1)
		{
			bool shoot = !spent && !bTHRUACTORS && rsqff_shootout;
			if (bSHOOTABLE != shoot) bSHOOTABLE = shoot;
		}
		bool grounded = pos.z <= floorz + 0.25 || bOnMobj;
		// at rest it is no longer a missile (RSQ Grenade thrown.zs: a missile that rolls into a wall would die on it)
		if (bMissile && (!bBOUNCEONWALLS || (grounded && abs(vel.z) < 0.6))) { bMissile = false; hitThisFlight.Clear(); }
		if (!grounded)
		{
			pitch += 3.5 * slowF;   // RSQ Grenade thrown.zs: about one lazy turn per two seconds
			roll += 3.5 * 0.43 * slowF;
		}
		else
		{
			// lying: the burning end a touch up, the short way round; slides to a stop
			pitch = Normalize180(pitch - Normalize180(pitch + 4) * 0.3);
			roll = 0;
			vel.x *= 1.0 - 0.2 * slowF;
			vel.y *= 1.0 - 0.2 * slowF;
			if (vel.xy.Length() < 0.12) { vel.x = 0; vel.y = 0; }
		}
		if (!spent)
		{
			burnClk += slowF;   // one burn tic per tic of the world's time (Slow)
			while (burnClk >= 1.0 && !spent) { burnClk -= 1.0; BurnTick(); }
		}
		else if (level.maptime - spentAt > HUSK * TICRATE) Destroy();
	}

	States
	{
	Spawn:
		QFFW A -1;
		Stop;
	Spent:
		QFFW B -1;
		Stop;
	Unlit:
		QFFW C -1;
		Stop;
	}
}
