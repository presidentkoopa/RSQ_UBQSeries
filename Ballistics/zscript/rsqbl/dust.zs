// RSQ Ballistics: DUST THAT HANGS. A hit on a wall, a floor or a ceiling leaves one big soft puff that drifts off the
// surface, grows and thins over three to four seconds. After a long burst the room is hazy.
//
// A puff is ONE textured engine particle: the engine flies it, grows it, fades it and removes it, with no actor and no
// script a tic. Each is one draw per eye, so there are few and they are big (the engine survey, 17 fact 1):
//   - no more than DUST_TIC new puffs a tic;
//   - a spot that got a puff in the last DUST_REST tics gets none (64-unit squares), so a held trigger on one wall
//     adds a puff every third of a second, not every round;
//   - no more than DUST_LIVE alive, counted by the tic they were made (a particle tells nobody when it goes).
// The puff takes the room's own light level: dark in a dark room. Lit by the series' lighting (its flashlight, flares
// and gun flashes) once its sprite carries the lighting lane's sprite shader: proved on the rig 2026-12-19, wired by
// the lighting lane's build (the puff already asks for it: SPF_ALLOWSHADERS).

extend class RSQBL_Handler
{
	const DUST_TIC = 3;
	const DUST_REST = 12;
	const DUST_LIVE = 90;
	const DUST_LIFE = 130;

	int dustTic, dustN;                 // this tic's count
	transient Map<int, int> dustAt;     // a 64-unit square -> the tic + 1 of its last puff (not saved: a load only forgets the rests)
	Array<int> dustBorn;                // the tic each live puff was made (oldest first)
	transient TextureID dustTex, sparkTex;

	static Color DustColor(Name mat)
	{
		switch (mat)
		{
		case 'metal':	case 'pipe':	return Color(150, 150, 158);
		case 'tech':	case 'screen':	case 'light':	return Color(140, 148, 170);
		case 'glass':	return Color(200, 215, 225);
		case 'wood':	return Color(176, 138, 92);
		case 'brick':	return Color(170, 110, 86);
		case 'marble':	case 'tile':	return Color(205, 200, 190);
		case 'dirt':	return Color(140, 112, 78);
		}
		return Color(186, 180, 168);        // plaster, concrete and anything unnamed
	}

	// force: a monster's shot at your head (room.zs Incoming): its puff is not held back by the spot's rest
	void Dust(Vector3 at, Vector3 n, Name mat, int dmg, bool force = false)
	{
		if (dustTic != level.maptime) { dustTic = level.maptime; dustN = 0; }
		if (dustN >= int(DUST_TIC * Amt()) && !force) return;
		int key = (int(floor(at.x / 64)) & 0x3FF) | ((int(floor(at.y / 64)) & 0x3FF) << 10) | ((int(floor(at.z / 64)) & 0xFF) << 20);
		if (!force && dustAt.CheckKey(key) && level.maptime + 1 - dustAt.Get(key) < DUST_REST) return;
		while (dustBorn.Size() && level.maptime - dustBorn[0] > DUST_LIFE) dustBorn.Delete(0);
		if (dustBorn.Size() >= int(DUST_LIVE * Amt())) return;
		dustAt.Insert(key, level.maptime + 1);
		dustBorn.Push(level.maptime);
		dustN++;
		if (!dustTex.IsValid()) dustTex = TexMan.CheckForTexture("RSBDA0", TexMan.Type_Sprite);
		double big = dmg < 8 ? 0.8 : dmg < 16 ? 1.0 : dmg < 40 ? 1.25 : 1.6;
		bool hard = Hard(mat);
		FSpawnParticleParams p;
		Color dc = DustColor(mat);
		p.color1 = Color((dc.r + 255) / 2, (dc.g + 255) / 2, (dc.b + 255) / 2);     // paler than the wall it came off, or it is lost against it
		p.texture = dustTex;
		p.style = STYLE_Translucent;
		p.flags = SPF_ROLL | SPF_ALLOWSHADERS;
		p.lifetime = int(DUST_LIFE * (hard ? 0.6 : 1.0)) - random[rsqblfx](0, 30);
		// with the lighting's own smoke clouds fed (room.zs), the hanging is theirs: our puff is the burst only, so the
		// two are not too much together (the lighting lane's warning, 2026-12-19)
		if (rsqbl_smoke && LightingSmokes()) p.lifetime = p.lifetime * 45 / 100;
		p.size = (hard ? 20 : 34) * big;
		p.sizestep = (hard ? 0.25 : 0.42) * big;
		p.pos = at;
		p.vel = n * frandom[rsqblfx](0.45, 0.9) + (frandom[rsqblfx](-0.15, 0.15), frandom[rsqblfx](-0.15, 0.15), frandom[rsqblfx](0.03, 0.12));
		p.accel = (0, 0, 0);
		p.startalpha = hard ? 0.40 : 0.62;
		p.fadestep = p.startalpha / p.lifetime;      // gone exactly at the end of its life
		p.startroll = frandom[rsqblfx](0, 360);
		p.rollvel = frandom[rsqblfx](-0.4, 0.4);
		p.rollacc = 0;
		level.SpawnParticle(p);
		Say(String.Format("dust: a puff at %.0f %.0f %.0f, size %.0f, %d tics, texture %d", at.x, at.y, at.z, p.size, p.lifetime, dustTex.IsValid()));
	}

	// a line of hot sparks along a ricochet's flight, gone in a quarter of a second
	void Streak(Vector3 a, Vector3 b)
	{
		Vector3 d = level.Vec3Diff(a, b);
		double len = d.Length();
		if (len < 8) return;
		if (!sparkTex.IsValid()) sparkTex = TexMan.CheckForTexture("RSBSA0", TexMan.Type_Sprite);
		int nn = clamp(int(len / 14), 2, 28);
		FSpawnParticleParams p;
		p.color1 = Color(255, 255, 255);
		p.texture = sparkTex;
		p.style = STYLE_Add;
		p.flags = SPF_FULLBRIGHT;
		p.sizestep = -0.3;
		p.vel = (0, 0, 0);
		p.accel = (0, 0, -0.02);
		p.startalpha = 1.0;
		for (int i = 1; i <= nn; i++)
		{
			p.pos = a + d * (i / double(nn + 1));
			p.lifetime = 5 + (i * 6) / nn;          // the far end lives longest, so the line reads as flying away
			p.fadestep = 1.0 / p.lifetime;
			p.size = 3.0;
			level.SpawnParticle(p);
		}
	}
}
