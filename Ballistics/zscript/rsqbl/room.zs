// RSQ Ballistics: THE ROOM ANSWERS THE FIGHT (owner 2026-12-19: "i authorize all seven of these").
//
//   FLASHES      a ricochet, a hit on metal or a machine, a lamp going out: sparks, and a flash of light on what is near.
//   LAMPS        a ricochet, a shot through cover or a monster's stray shot that lands on a lamp puts it out (a player's
//                own direct shot already does: that is the lighting's). Sparks rain from it.
//   GUN SMOKE    a few seconds of heavy fire leave smoke in the air where the guns are and where the rounds land.
//   RUBBLE       a hit knocks a chunk off the surface: it bounces, lies on the floor for a while and goes.
//   INCOMING     a monster's shot that lands near your head throws dust and grit at you, and your hands tick.
//
// THE LIGHT AND THE SMOKE ARE THE LIGHTING'S (RSQ Texture Lights FIELD, RSTL_Service, asked by name; its reply of
// 2026-12-19): "light" a light at a place for a few tics with the map's shadows, "lamp.shot", "smoke" into its own
// clouds. One ask a burst, never one a pellet (its rule): FLASH_TIC a tic, one smoke ask a player every SMOKE_EVERY.
// WITHOUT THE LIGHTING: the flash is a small dynamic light for three tics (owner 2026-12-19: "embrace dynamic lights,
// don't kill us with it": no more than FLASH_TIC a tic), the smoke one big thin puff of our own, no lamps.
//
// Everything is worked out from the shot and the map: the same on every machine in a net game.

// the flash without the lighting pack
class RSQBL_Glint : PointLight
{
	int age;
	override void Tick()
	{
		Super.Tick();
		if (++age > 3) Destroy();
	}
}

// A chunk of the wall: one of the owner's RS_Ballistics debris models (MODELDEF.rsqbl).
// COST (the engine survey, 17 fact 1: every translucent thing is its own sorted draw, once an eye): a chunk is drawn
// SOLID, in the batch-friendly opaque pass, until its last second, when it fades. And once it lies still it stops
// being simulated: its Tick does nothing but count (no physics, no state machine), so a floor of rubble costs a
// counter a piece.
// ITS NAME MATTERS: RSQ SlowMo gives every slowed missile a trail by its class name, and leaves alone the ones whose name
// has "debris" or "chunk" in it. Named RSQBL_Chip it got SlowMo's afterimage, which for a model with no sprite picture
// is a flat colored square: squares trailing every chunk in slow motion (the owner saw it in the headset, 12-19 05:13).
class RSQBL_DebrisChunk : Actor
{
	int age, life, fr;
	double spin;
	bool rest;
	Sound land;
	Default
	{
		Radius 2;
		Height 3;
		Speed 4;
		Gravity 0.8;
		BounceType "Doom";
		BounceFactor 0.42;
		WallBounceFactor 0.4;
		BounceCount 3;
		+MISSILE;
		+NOBLOCKMAP;
		+THRUACTORS;
		+NOTELEPORT;
		+DONTSPLASH;
		+NOTRIGGER;
		+CANNOTPUSH;
		+DROPOFF;
	}
	override void Tick()
	{
		if (rest)
		{
			if (++age > life)
			{
				if (age == life + 1) A_SetRenderStyle(1.0, STYLE_Translucent);
				alpha -= 0.04;
				if (alpha <= 0.02) Destroy();
			}
			return;
		}
		Super.Tick();
		if (bDestroyed) return;
		frame = fr;             // (a frame set once after the spawn did not stay: rig 12-19)
		age++;
		if (bMissile && age < 175) { angle += spin; pitch += spin * 0.7; roll += spin * 0.4; return; }
		// it has landed: it lies flat, says so once, and is left alone
		rest = true;
		bMissile = false;
		vel = (0, 0, 0);
		pitch = 0; roll = 0;
		if (land && pos.z <= floorz + 4) A_StartSound(land, CHAN_BODY, 0, 0.4, ATTN_NORM);
	}
	States
	{
	Spawn:
		"####" "#" 1;
		Loop;
	Death:
		"####" "#" 1;
		Loop;
	}
}

// a machine shorting out: thirteen frames of an electric arc, gone in half a second
class RSQBL_Arc : Actor
{
	Default
	{
		RenderStyle "Add";
		Scale 0.45;
		+NOBLOCKMAP;
		+NOGRAVITY;
		+NOINTERACTION;
		+BRIGHT;
		+FORCEXYBILLBOARD;
	}
	States
	{
	Spawn:
		RQEC ABCDEFGHIJKLM 1;
		Stop;
	}
}

extend class RSQBL_Handler
{
	const FLASH_TIC = 2;            // lights a tic
	const FLASH_REST = 5;           // tics before the same 64-unit square flashes again
	const CHIP_TIC = 4;
	const CHIP_LIVE = 90;           // at Effects Amount 1 (resting chunks are solid draws and are not simulated)
	const WEAR_HITS = 6;            // hits on one 32-unit spot before it crumbles
	const CHIP_LIFE = 420;          // twelve seconds on the floor
	const SMOKE_EVERY = 12;
	const HAZE_LIVE = 10;
	const INC_NEAR = 120.0;         // a monster's shot this close to your head is "at you"
	const INC_REST = 4;

	transient Service lightSvc;
	transient int lightAsk;                 // the tic + 1 the lighting was last looked for
	int flashTic, flashN;
	transient Map<int, int> flashAt;
	int chipTic, chipN, crumbleTic, arcTic, hitSndTic, hitSndN;
	transient Map<int, int> wearAt;           // a 32-unit spot -> hits taken (not saved: a load only forgets the wear)
	transient TextureID sprayTex[7], gritTex;
	Array<Actor> chipActs;
	double gunHeat[MAXPLAYERS], hitHeat[MAXPLAYERS];
	Vector3 hitAt[MAXPLAYERS];
	int hitCol[MAXPLAYERS];
	Array<int> hazeBorn;
	int incAt[MAXPLAYERS];

	// the lighting pack's service, looked for once a second until it is found (it may load after us)
	Service Lighting()
	{
		if (lightSvc) return lightSvc;
		if (lightAsk && level.maptime + 1 - lightAsk < 35) return null;
		lightAsk = level.maptime + 1;
		let it = ServiceIterator.Find("RSTL_Service");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSTL_Service') { lightSvc = s; break; }
		return lightSvc;
	}

	// Effects Amount scales every limit here and in dust.zs: 0.5 Low, 1 Normal, 1.5 High, 2.5 Lobby Fight
	static double Amt()
	{
		return clamp(rsqbl_amount, 0.5, 2.5);
	}

	static bool CvarOn(Name n)
	{
		let c = CVar.FindCVar(n);
		return c && c.GetFloat() > 0;
	}

	// the lighting's own smoke clouds are there to feed
	bool LightingSmokes()
	{
		return Lighting() && CvarOn('rstl_smoke') && CvarOn('rstl_field') && CvarOn('rstl_on');
	}

	static int Cell64(Vector3 at)
	{
		return (int(floor(at.x / 64)) & 0x3FF) | ((int(floor(at.y / 64)) & 0x3FF) << 10) | ((int(floor(at.z / 64)) & 0xFF) << 20);
	}

	// ---- FLASHES ----
	bool Flash(Vector3 at, int col, double reach, int tics)
	{
		if (!rsqbl_flash) return false;
		if (flashTic != level.maptime) { flashTic = level.maptime; flashN = 0; }
		if (flashN >= FLASH_TIC) return false;
		int key = Cell64(at);
		if (flashAt.CheckKey(key) && level.maptime + 1 - flashAt.Get(key) < FLASH_REST) return false;
		flashAt.Insert(key, level.maptime + 1);
		flashN++;
		Service s = Lighting();
		int took = 0;
		if (s) took = s.GetInt("light", String.Format("%.1f %.1f %.1f %d", at.x, at.y, at.z, tics), col, reach);
		if (took <= 0)
		{
			let g = Actor.Spawn('RSQBL_Glint', at);
			if (g)
			{
				g.args[0] = (col >> 16) & 255; g.args[1] = (col >> 8) & 255; g.args[2] = col & 255;
				g.args[3] = int(reach * 0.6);
			}
		}
		Say(String.Format("flash: a light at %.0f %.0f %.0f, reach %.0f, %s", at.x, at.y, at.z, reach, took > 0 ? "the lighting's" : "a dynamic light of our own"));
		return true;
	}

	// Hot sparks thrown off a point. THE TRICK: one big picture of a whole spray (the owner's RS_Ballistics spark
	// sprays, seven of them) for four tics, and only a few single sparks that fall: three to seven draws where a
	// spray of single sparks was eighteen.
	void Sparks(Vector3 at, Vector3 n, int count, double speed)
	{
		if (!rsqbl_flash) return;
		if (!sparkTex.IsValid()) sparkTex = TexMan.CheckForTexture("RSBSA0", TexMan.Type_Sprite);
		int k = random[rsqblfx](0, 6);
		if (!sprayTex[k].IsValid()) sprayTex[k] = TexMan.CheckForTexture(String.Format("RQSP%c0", 65 + k), TexMan.Type_Sprite);
		FSpawnParticleParams p;
		p.color1 = Color(255, 255, 255);
		p.style = STYLE_Add;
		p.startalpha = 1.0;
		p.texture = sprayTex[k];
		p.flags = SPF_FULLBRIGHT | SPF_ROLL;
		p.lifetime = 4;
		p.fadestep = 0.22;
		p.size = 16 + count * 1.6;
		p.sizestep = 3.0;
		p.pos = at + n * 3;
		p.vel = n * 0.5;
		p.accel = (0, 0, 0);
		p.startroll = frandom[rsqblfx](0, 360);
		level.SpawnParticle(p);
		p.texture = sparkTex;
		p.flags = SPF_FULLBRIGHT;
		p.startroll = 0;
		p.accel = (0, 0, -0.45);
		p.pos = at;
		int falling = clamp(count / 3, 2, 6);
		for (int i = 0; i < falling; i++)
		{
			p.lifetime = random[rsqblfx](10, 24);
			p.fadestep = 1.0 / p.lifetime;
			p.size = frandom[rsqblfx](1.8, 3.4);
			p.sizestep = -0.05;
			p.vel = n * frandom[rsqblfx](0.4, 1.0) * speed + (frandom[rsqblfx](-1, 1), frandom[rsqblfx](-1, 1), frandom[rsqblfx](-0.4, 1.2)) * speed * 0.6;
			level.SpawnParticle(p);
		}
	}

	// a sound at a place
	void SoundAt(Vector3 at, Sound snd, double vol = 1.0)
	{
		let ping = Actor.Spawn('RSQBL_Ping', at);
		if (ping) ping.A_StartSound(snd, CHAN_AUTO, CHANF_OVERLAP, vol, ATTN_NORM);
	}

	// A machine or a screen takes a hit: it shorts out (an arc, its buzz). One every ARC_REST tics.
	void Arc(Vector3 at, Vector3 n)
	{
		if (!rsqbl_flash || level.maptime - arcTic < 8) return;
		arcTic = level.maptime;
		Actor.Spawn('RSQBL_Arc', at + n * 4);
		SoundAt(at, "rsqbl/hit_electric", 0.7);
	}

	// THE HIT'S OWN SOUND, by what it hit. The weapon sets' impact pack plays its own (WHO_OWNS_WHAT): this is for a
	// game with no such set loaded. No more than two a tic.
	void HitSound(Vector3 at, Name mat)
	{
		if (hitSndTic != level.maptime) { hitSndTic = level.maptime; hitSndN = 0; }
		if (hitSndN >= 2) return;
		hitSndN++;
		Sound snd = "rsqbl/hit_concrete";
		switch (mat)
		{
		case 'wood':	snd = "rsqbl/hit_wood"; break;
		case 'metal':	snd = "rsqbl/hit_metal"; break;
		case 'pipe':	snd = "rsqbl/hit_pipe"; break;
		case 'tech':	case 'screen':	snd = "rsqbl/hit_metalthin"; break;
		case 'glass':	case 'light':	snd = "rsqbl/glass"; break;
		}
		SoundAt(at, snd, 0.8);
	}

	// ---- LAMPS ----
	// A shot landed at hp. direct: a player's own first shot, which the lighting puts a lamp out for by itself.
	void LampAt(Vector3 hp, Vector3 n, Name mat, bool direct)
	{
		bool dead = false;
		Service s = Lighting();
		if (rsqbl_lamps && s) dead = s.GetInt("lamp.shot", String.Format("%.1f %.1f %.1f", hp.x, hp.y, hp.z)) == 1;
		if (!dead && mat != 'light') return;
		// a lamp, or a surface that is one: glass and sparks, and the flash of it going
		if (Flash(hp + n * 6, 0xD8E4FF, 220, 4))
		{
			Sparks(hp + n * 2, n, dead ? 18 : 9, 3.0);
			SoundAt(hp, dead ? "rsqbl/glass" : "rsqbl/sparks", 0.9);
		}
		if (dead) Say(String.Format("lamp: the lamp at %.0f %.0f %.0f was put out by a %s", hp.x, hp.y, hp.z, direct ? "shot" : "stray shot"));
	}

	// ---- GUN SMOKE ----
	void SmokeTick()
	{
		if (!rsqbl_smoke) return;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			if ((level.maptime + i * 3) % SMOKE_EVERY) continue;
			let mo = players[i].mo;
			// where the rounds land takes the more smoke; the gun's own hangs in front of the shooter
			bool hit = hitHeat[i] >= 90;         // two shotgun blasts, or a second of rifle fire: never one pistol round
			bool gun = !hit && gunHeat[i] >= 150;
			if (hit) Smoke(hitAt[i], clamp(hitHeat[i] / 400.0, 0.08, 0.5), hitCol[i]);
			else if (gun) Smoke(mo.pos + (cos(mo.angle) * 44, sin(mo.angle) * 44, mo.player.viewheight - 6), clamp(gunHeat[i] / 900.0, 0.06, 0.3), 0);
			if (hit) hitHeat[i] = 0; else hitHeat[i] *= 0.8;
			if (gun || hit) gunHeat[i] *= hit ? 0.5 : 0; else gunHeat[i] *= 0.8;
		}
	}

	void Smoke(Vector3 at, double amt, int col)
	{
		Service s = Lighting();
		if (LightingSmokes())
		{
			s.GetInt("smoke", String.Format("%.1f %.1f %.1f", at.x, at.y, at.z), col, amt);
			Say(String.Format("smoke: %.2f asked of the lighting at %.0f %.0f %.0f", amt, at.x, at.y, at.z));
			return;
		}
		// our own: one big thin puff that hangs for nine seconds
		while (hazeBorn.Size() && level.maptime - hazeBorn[0] > 320) hazeBorn.Delete(0);
		if (hazeBorn.Size() >= HAZE_LIVE) return;
		hazeBorn.Push(level.maptime);
		if (!dustTex.IsValid()) dustTex = TexMan.CheckForTexture("RSBDA0", TexMan.Type_Sprite);
		FSpawnParticleParams p;
		p.color1 = col ? Color(((col >> 16) & 255) / 2 + 100, ((col >> 8) & 255) / 2 + 100, (col & 255) / 2 + 100) : Color(196, 192, 186);
		p.texture = dustTex;
		p.style = STYLE_Translucent;
		p.flags = SPF_ROLL | SPF_ALLOWSHADERS;
		p.lifetime = 320;
		p.size = 70 + 120 * amt;
		p.sizestep = 0.22;
		p.pos = at;
		p.vel = (frandom[rsqblfx](-0.08, 0.08), frandom[rsqblfx](-0.08, 0.08), 0.05);
		p.accel = (0, 0, 0);
		p.startalpha = 0.12 + 0.3 * amt;
		p.fadestep = p.startalpha / p.lifetime;
		p.startroll = frandom[rsqblfx](0, 360);
		p.rollvel = frandom[rsqblfx](-0.15, 0.15);
		p.rollacc = 0;
		level.SpawnParticle(p);
		Say(String.Format("smoke: a haze of our own at %.0f %.0f %.0f, %.2f", at.x, at.y, at.z, amt));
	}

	// ---- RUBBLE ----
	// the debris models are the owner's RS_Ballistics set (debristab.zs): which of them a surface sheds
	static Name DebrisKind(Name mat)
	{
		switch (mat)
		{
		case 'brick':	return 'brick';
		case 'wood':	return 'wood';
		case 'metal':	case 'pipe':	return 'metal';
		case 'tech':	case 'screen':	return 'tech';
		case 'light':	return 'light';
		case 'glass':	return 'glass';
		case 'marble':	return 'marble';
		case 'tile':	return 'tile';
		case 'dirt':	return 'dirt';
		}
		return 'concrete';
	}

	static Sound LandSound(Name kind, bool big)
	{
		switch (kind)
		{
		case 'metal':	case 'tech':	return big ? "rsqbl/land_metalbig" : "rsqbl/land_metal";
		case 'glass':	case 'light':	case 'tile':	return "rsqbl/land_tile";
		case 'marble':	return "rsqbl/land_marble";
		case 'dirt':	return "rsqbl/land_dirt";
		}
		return big ? "rsqbl/land_rubble" : "rsqbl/land_chips";
	}

	// A SPOT THAT KEEPS BEING HIT COMES APART (the lobby's pillars): every WEAR_HITS hits on one 32-unit spot it
	// drops a big piece and a heavy burst of dust. One a tic.
	void Wear(Vector3 hp, Vector3 n, Name mat)
	{
		if (!rsqbl_chips) return;
		int key = (int(floor(hp.x / 32)) & 0x7FF) | ((int(floor(hp.y / 32)) & 0x7FF) << 11) | ((int(floor(hp.z / 32)) & 0x1FF) << 22);
		int c = wearAt.CheckKey(key) ? wearAt.Get(key) + 1 : 1;
		wearAt.Insert(key, c);
		if (c % WEAR_HITS || crumbleTic == level.maptime) return;
		crumbleTic = level.maptime;
		Chips(hp, n, mat, 60, true);
		if (rsqbl_dust) Dust(hp + n * 5, n, mat, 60, true);
		Say(String.Format("crumble: the spot at %.0f %.0f %.0f has taken %d hits", hp.x, hp.y, hp.z, c));
	}

	void Chips(Vector3 hp, Vector3 n, Name mat, int dmg, bool crumble = false)
	{
		if (!rsqbl_chips) return;
		if (chipTic != level.maptime) { chipTic = level.maptime; chipN = 0; }
		int want = crumble ? 3 : dmg >= 40 ? 2 : (dmg >= 12 || random[rsqblfx](0, 2) == 0) ? 1 : 0;
		int perTic = int(CHIP_TIC * Amt()) + (crumble ? 3 : 0), live = int(CHIP_LIVE * Amt());
		for (int i = 0; i < want && chipN < perTic; i++)
		{
			for (int k = chipActs.Size() - 1; k >= 0; k--) if (!chipActs[k]) chipActs.Delete(k);
			if (chipActs.Size() >= live) { if (chipActs[0]) chipActs[0].Destroy(); chipActs.Delete(0); }
			let c = RSQBL_DebrisChunk(Actor.Spawn('RSQBL_DebrisChunk', hp + n * 3));
			if (!c) return;
			chipN++;
			chipActs.Push(c);
			Name spr; int total, small;
			[spr, total, small] = DebrisOf(DebrisKind(mat));
			if (total < 1) { c.Destroy(); return; }
			// a light round sheds a small piece; a heavy one may shed one of the big ones (rubble, a slab, a plank)
			c.sprite = Actor.GetSpriteIndex(spr);
			bool big = small < total && ((crumble && i == 0) || (dmg >= 16 && random[rsqblfx](0, 1)));
			c.fr = big ? random[rsqblfx](small, total - 1) : random[rsqblfx](0, max(0, small - 1));
			c.land = LandSound(DebrisKind(mat), big);
			c.frame = c.fr;
			double sc = (dmg < 12 ? 0.8 : dmg < 40 ? 1.0 : 1.3) * frandom[rsqblfx](0.8, 1.25);
			c.scale = (sc, sc);
			c.vel = n * frandom[rsqblfx](2.0, 5.0) + (frandom[rsqblfx](-1.6, 1.6), frandom[rsqblfx](-1.6, 1.6), frandom[rsqblfx](0.5, 3.5));
			c.spin = frandom[rsqblfx](-28, 28);
			c.angle = frandom[rsqblfx](0, 360);
			c.life = CHIP_LIFE + random[rsqblfx](0, 105);
		}
	}

	// small grit thrown off a hit: engine particles, gone in half a second
	void Grit(Vector3 at, Vector3 n, Name mat, int count, double speed)
	{
		// NEVER A BLANK PARTICLE: QuestZDoom draws a particle with no texture as a flat square, and in slow motion a
		// spray of them hangs there as colored squares (the owner saw it in the headset, 12-19 05:13; rig spk2).
		if (!gritTex.IsValid()) gritTex = TexMan.CheckForTexture("RSBGA0", TexMan.Type_Sprite);
		Color dc = DustColor(mat);
		FSpawnParticleParams p;
		p.color1 = dc;
		p.texture = gritTex;
		p.style = STYLE_Normal;
		p.flags = 0;
		p.startalpha = 1.0;
		p.accel = (0, 0, -0.5);
		p.pos = at;
		p.sizestep = 0;
		for (int i = 0; i < count; i++)
		{
			p.lifetime = random[rsqblfx](10, 20);
			p.fadestep = 0;
			p.size = frandom[rsqblfx](1.0, 2.2);
			p.vel = n * frandom[rsqblfx](1.0, 3.0) * speed + (frandom[rsqblfx](-1.2, 1.2), frandom[rsqblfx](-1.2, 1.2), frandom[rsqblfx](0, 2.2)) * speed;
			level.SpawnParticle(p);
		}
	}

	// ---- INCOMING ----
	// a monster's shot landed at hp: is it at somebody's head?
	void Incoming(Vector3 hp, Vector3 n, Name mat, int dmg)
	{
		if (!rsqbl_incoming) return;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo || players[i].mo.health <= 0) continue;
			if (level.maptime - incAt[i] < INC_REST) continue;
			let mo = players[i].mo;
			Vector3 head = (mo.pos.xy, players[i].viewz);
			double d = level.Vec3Diff(hp, head).Length();
			if (d >= INC_NEAR) continue;
			incAt[i] = level.maptime;
			if (rsqbl_dust) Dust(hp + n * 4, n, mat, max(dmg, 40), true);
			Grit(hp + n * 2, n, mat, 8, 1.3);
			players[i].bonuscount = max(players[i].bonuscount, 3);
			Say(String.Format("incoming: a monster's shot landed %.0f units from player %d's head", d, i));
			return;
		}
	}
}
