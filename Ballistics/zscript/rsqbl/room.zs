// RSQ Ballistics: THE ROOM ANSWERS THE FIGHT (owner 2026-12-19: "i authorize all seven of these").
//
//   FLASHES      a ricochet, a hit on metal or a machine, a lamp going out: sparks, and a flash of light on what is near.
//   LAMPS        a ricochet, a shot through cover or a monster's stray shot that lands on a lamp puts it out (a player's
//                own direct shot already does: that is the lighting's). Sparks rain from it.
//   RUBBLE       a hit knocks a chunk off the surface: it bounces, lies on the floor for a while and goes.
//   INCOMING     a monster's shot that lands near your head throws dust and grit at you, and your hands tick.
//
// THE LIGHT AND THE SMOKE ARE THE LIGHTING'S (RSQ Texture Lights FIELD, RSTL_Service, asked by name; its reply of
// 2026-12-19): "light" a light at a place for a few tics with the map's shadows, "lamp.shot".
// Never one ask a pellet (its rule): FLASH_TIC a tic.
// WITHOUT THE LIGHTING: the flash is a small dynamic light for three tics (owner 2026-12-19: "embrace dynamic lights,
// don't kill us with it": no more than FLASH_TIC a tic), no lamps.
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
// HOW IT IS KEPT CHEAP, the way RSQ Optimization keeps Brutal Doom's meat and limbs (its chunks.zs; owner 2026-12-19
// 06:50: "did you look at RSQ Optimize at all for ideas"):
//   1. SOLID. Drawn with the solid things, never sorted with the see-through ones (engine survey 17, fact 1).
//   2. PARKED. The tic it lands it is moved to statnum 26, RSQ Optimization's parked-actor list: the engine never
//      ticks it again. It is still drawn, still saved, still carried by a lift. A floor of rubble costs no script
//      and no physics at all, only its draws.
//   3. A RING, NOT A TIMER. Parked chunks never time out: they stay for the whole map, and past the limit (CHIP_LIVE x
//      Effects Amount) the oldest one goes. So the room fills up as the fight goes on, and never past what was budgeted.
class RSQBL_DebrisChunk : Actor
{
	int age, fr, bounces;
	RSQBL_Handler h;        // for the landing sounds' limit
	double spin, reach;
	Sound land;
	Default
	{
		Radius 2;
		Height 3;
		+NOBLOCKMAP;
		+NOINTERACTION;
		+NOGRAVITY;
		+NOTELEPORT;
		+DONTSPLASH;
		+NOTRIGGER;
	}
	// ITS FLIGHT IS WORKED OUT, NOT COLLIDED (RSQ Optimization's emit.zs: "a ballistic path ... clipped by ONE line
	// trace along its chord"). The engine's missile physics test every flying thing against walls and things every
	// tic. Here ONE trace when the chunk is made (Launch) says how far it can go before a wall; after that each tic is
	// an add, a fall and a look at the floor's height. It bounces once or twice off the floor, once off the wall, lands.
	void Launch(Vector3 v)
	{
		vel = v;
		double sp = v.xy.Length();
		reach = 1e9;
		if (sp > 0.1)
		{
			FLineTraceData tr;
			LineTrace(VectorAngle(v.x, v.y), 320, 0, TRF_THRUACTORS | TRF_ABSPOSITION, pos.z + 1, pos.x, pos.y, tr);
			if (tr.HitType == TRACE_HitWall) reach = max(0.0, tr.Distance - 3);
		}
	}
	override void Tick()
	{
		// (no Super.Tick: nothing of the engine's physics or state machine runs for a chunk)
		frame = fr;
		age++;
		double step = vel.xy.Length();
		if (step > reach && reach < 1e8) { vel.xy *= -0.35; reach = 1e9; }      // the wall: back off it, once
		else reach -= step;
		vel.z -= 0.8;
		SetOrigin(pos + vel, true);
		angle += spin; pitch += spin * 0.7; roll += spin * 0.4;
		double fz = CurSector.floorplane.ZAtPoint(pos.xy);
		if (pos.z > fz && age < 175) return;
		if (pos.z <= fz && bounces < 2 && vel.z < -3.5 && age < 175)
		{
			SetOrigin((pos.xy, fz), true);
			vel.z *= -0.4; vel.xy *= 0.55; spin *= 0.6; bounces++;
			if (land && h && h.HearLanding()) A_StartSound(land, CHAN_BODY, 0, 0.3, ATTN_NORM);
			return;
		}
		// it has landed: it lies flat, says so once, and is parked (never ticked again)
		SetOrigin((pos.xy, fz), false);
		vel = (0, 0, 0);
		pitch = 0; roll = 0;
		if (land && h && h.HearLanding()) A_StartSound(land, CHAN_BODY, 0, 0.4, ATTN_NORM);
		ClearInterpolation();
		ChangeStatNum(26);      // RSQ Optimization's STAT_PARKED_ACTOR
	}
	States
	{
	Spawn:
		"####" "#" -1;
		Stop;
	}
}

// a machine shorting out: thirteen frames of an electric arc, gone in half a second
class RSQBL_Arc : Actor
{
	Default
	{
		RenderStyle "AddShaded";
		Scale 0.45;
		+ROLLSPRITE;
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
	const CHIP_TIC = 6;
	const CHIP_LIVE = 200;          // at Effects Amount 1: parked chunks cost only their draw, so there may be many
	const CHIP_FAR = 1800.0;        // no chunk is made further than this from every player
	const WEAR_HITS = 6;            // hits on one 32-unit spot before it crumbles
	const INC_NEAR = 120.0;         // a monster's shot this close to your head is "at you"
	const INC_REST = 4;

	transient Service lightSvc;
	transient int lightAsk;                 // the tic + 1 the lighting was last looked for
	int flashTic, flashN;
	transient Map<int, int> flashAt;
	int landTic, landN;
	// no more than two chunks are heard landing in one tic (the lobby fight on the rig: up to five a tic, every tic)
	bool HearLanding()
	{
		if (landTic != level.maptime) { landTic = level.maptime; landN = 0; }
		return ++landN <= 2;
	}
	int chipTic, chipN, crumbleTic, arcTic, hitSndTic, hitSndN;
	transient Map<int, int> wearAt;           // a 32-unit spot -> hits taken (not saved: a load only forgets the wear)
	transient TextureID sprayTex[7], gritTex;
	Array<Actor> chipActs;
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
		return clamp(rsqbl_amount, 0.5, 2.5) * (OnQuest() ? 0.5 : 1.0);
	}

	// THE COSMETIC GATE (RSQ Optimization's emit.zs Accept): asked before anything that is only a picture is made.
	// On THIS machine, by THIS machine's eye: nothing within 16 units of the eye (a particle in your face fills the
	// lens), everything within 512, half from there to 1536, a quarter beyond. It never decides an actor: chunks,
	// second shots, flinches and rounds use the play RNG (rsqblplay) and game state only, so every machine in a net
	// game still makes the same ones whatever its own eye let it draw.
	// THE BUDGET AND THE GUARD (emit.zs PartCap, CosmeticFrame). Every particle of ours is counted until its life is
	// out; together they may hold no more than a share of the engine's particle pool (r_maxparticles, shared with every
	// other mod): 30% on PC, 12% on Quest. The guard watches real time between tics on this machine: when frames run
	// slower than a tic (under 35 a second) it lets half of the pictures through, under 25 a quarter.
	// PLATFORM is RSQ Optimization's own switch (rsqgo_platform: 0 PC, 1 Quest) when it is loaded; PC without it.
	transient int partLive, partBucket[512], partTic, partCap;
	transient double gapLast, gapEma, guardNow;
	static bool OnQuest()
	{
		let c = RSQBL_CvKeep.Find('rsqgo_platform');
		return c && c.GetInt() == 1;
	}
	// count n particles that will live `life` tics
	void Count(int n, int life)
	{
		partLive += n;
		partBucket[(level.maptime + clamp(life, 1, 500)) & 511] += n;
	}
	void BudgetTick()
	{
		int k = level.maptime & 511;
		partLive = max(0, partLive - partBucket[k]);
		partBucket[k] = 0;
		double now = MSTimeF();
		if (gapLast > 0) gapEma = gapEma * 0.9 + (now - gapLast) * 0.1;
		gapLast = now;
		bool quest = OnQuest();
		bool guard = rsqbl_guard == 1 || (rsqbl_guard == 0 && quest);
		guardNow = !guard ? 1.0 : gapEma > 40 ? 0.25 : gapEma > 31 ? 0.5 : 1.0;
		let mp = RSQBL_CvKeep.Find('r_maxparticles');
		partCap = (mp ? max(100, mp.GetInt()) : 4000) * (quest ? 12 : 30) / 100;
	}

	transient int eyeTic;
	transient Vector3 eyeAt;
	transient bool eyeOk;
	bool Seen(Vector3 at, bool always = false)
	{
		if (eyeTic != level.maptime + 1)
		{
			eyeTic = level.maptime + 1;
			let cam = players[consoleplayer].camera;
			eyeOk = cam != null;
			if (eyeOk) eyeAt = (cam.pos.xy, cam.player ? cam.player.viewz : cam.pos.z + cam.height * 0.5);
		}
		if (partCap > 0 && partLive >= partCap) return false;           // the budget is spent
		if (!eyeOk) return true;
		double d = level.Vec3Diff(eyeAt, at).Length();
		if (d < 16) return false;
		if (always) return true;
		double f = guardNow * (d < 512 ? 1.0 : d < 1536 ? 0.5 : 0.25);
		return f >= 1 || frandom[rsqblfx](0, 1) < f;
	}

	static bool CvarOn(Name n)
	{
		let c = RSQBL_CvKeep.Find(n);
		return c && c.GetFloat() > 0;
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
		if (!rsqbl_flash || !Seen(at)) return;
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
		level.SpawnParticle(p); Count(1, p.lifetime);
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
			level.SpawnParticle(p); Count(1, p.lifetime);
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
		let a = Actor.Spawn('RSQBL_Arc', at + n * 4);
		if (a) DressArc(a, 1.0);        // burst.zs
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

	// (GUN SMOKE was here: heavy fire fed the lighting's smoke clouds, or left a haze of our own. Removed 2026-12-19
	// 05:56, owner: "the smoke thing isn't working out, without volumetrics it isn't worth it".)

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
	void Wear(Vector3 hp, Vector3 n, Name mat, TextureID skin)
	{
		if (!rsqbl_chips) return;
		int key = (int(floor(hp.x / 32)) & 0x7FF) | ((int(floor(hp.y / 32)) & 0x7FF) << 11) | ((int(floor(hp.z / 32)) & 0x1FF) << 22);
		int c = wearAt.CheckKey(key) ? wearAt.Get(key) + 1 : 1;
		wearAt.Insert(key, c);
		if (c % WEAR_HITS || crumbleTic == level.maptime) return;
		crumbleTic = level.maptime;
		Chips(hp, n, mat, 60, true, skin);
		if (rsqbl_dust) Dust(hp + n * 5, n, mat, 60, true);
		Say(String.Format("crumble: the spot at %.0f %.0f %.0f has taken %d hits", hp.x, hp.y, hp.z, c));
	}

	void Chips(Vector3 hp, Vector3 n, Name mat, int dmg, bool crumble, TextureID skin)
	{
		if (!rsqbl_chips) return;
		if (chipTic != level.maptime) { chipTic = level.maptime; chipN = 0; }
		// nobody near enough to see it: nothing is made (a player's place is game state: the same on every machine)
		bool near = false;
		for (int i = 0; !near && i < MAXPLAYERS; i++)
			if (playeringame[i] && players[i].mo && level.Vec3Diff(players[i].mo.pos, hp).Length() < CHIP_FAR) near = true;
		if (!near) return;
		// small pieces, and several: a light round 1 or 2, a heavy one 2 or 3, a spot coming apart 6
		int want = crumble ? 6 : dmg >= 40 ? 3 : dmg >= 12 ? 2 : random[rsqblplay](1, 2);
		int perTic = int(CHIP_TIC * Amt()) + (crumble ? 6 : 0), live = int(CHIP_LIVE * Amt());
		for (int i = 0; i < want && chipN < perTic; i++)
		{
			for (int k = chipActs.Size() - 1; k >= 0; k--) if (!chipActs[k]) chipActs.Delete(k);
			if (chipActs.Size() >= live)
			{
				// the ring is full: the oldest chunk goes, and what it was is painted where it lay
				if (chipActs[0]) { AddRubble(chipActs[0].pos); chipActs[0].Destroy(); }
				chipActs.Delete(0);
			}
			let c = RSQBL_DebrisChunk(Actor.Spawn('RSQBL_DebrisChunk', hp + n * 3));
			if (!c) return;
			chipN++;
			chipActs.Push(c);
			Name spr; int total, small;
			[spr, total, small] = DebrisOf(DebrisKind(mat));
			if (total < 1) { c.Destroy(); return; }
			// a light round sheds a small piece; a heavy one may shed one of the big ones (rubble, a slab, a plank)
			c.sprite = Actor.GetSpriteIndex(spr);
			bool big = small < total && ((crumble && i == 0) || (dmg >= 16 && random[rsqblplay](0, 1)));
			c.fr = big ? random[rsqblplay](small, total - 1) : random[rsqblplay](0, max(0, small - 1));
			c.land = LandSound(DebrisKind(mat), big);
			c.h = self;
			// IT WEARS THE WALL IT CAME OFF: the surface's own texture is its skin (glass, bulbs and circuit boards keep theirs)
			if (skin.IsValid() && mat != 'glass' && mat != 'light' && mat != 'tech' && mat != 'screen')
				c.A_ChangeModel("", 0, "", "", 0, "", TexMan.GetName(skin));
			c.frame = c.fr;
			double sc = (dmg < 12 ? 0.8 : dmg < 40 ? 1.0 : 1.25) * frandom[rsqblplay](0.75, 1.3);
			c.scale = (sc, sc);
			c.Launch(n * frandom[rsqblplay](2.0, 5.0) + (frandom[rsqblplay](-1.6, 1.6), frandom[rsqblplay](-1.6, 1.6), frandom[rsqblplay](0.5, 3.5)));
			c.spin = frandom[rsqblplay](-28, 28);
			c.angle = frandom[rsqblplay](0, 360);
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
			level.SpawnParticle(p); Count(1, p.lifetime);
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
